using System.Net;
using System.Text;
using System.Text.Json;
using System.Text.Json.Nodes;
using Microsoft.AspNetCore.WebUtilities;
using PhoneBox.Agent;
using Xunit;

public sealed class SpotifyControlTests
{
    private sealed class Handler(Func<HttpRequestMessage, Task<HttpResponseMessage>> respond) : HttpMessageHandler
    {
        protected override Task<HttpResponseMessage> SendAsync(HttpRequestMessage request, CancellationToken ct) => respond(request);
    }
    private sealed class Fixture : IDisposable
    {
        public readonly string DirectoryPath = Path.Combine(Path.GetTempPath(), "phonebox-spotify-" + Guid.NewGuid().ToString("N"));
        public ConfigStore Config { get; }
        public Fixture(bool manual = false)
        {
            Directory.CreateDirectory(DirectoryPath);
            var path = Path.Combine(DirectoryPath,"config.json");
            File.WriteAllText(path, JsonSerializer.Serialize(new { controls = new { spotifyClientId = "test-client", spotifyToken = manual ? "manual-token" : null } }));
            Config = new ConfigStore(path);
        }
        public SpotifyControl Create(Func<HttpRequestMessage, Task<HttpResponseMessage>> handler) => new(Config,new AgentEndpoint(19885),new HttpClient(new Handler(handler))) { PlayCheckDelay = TimeSpan.Zero };
        public void Dispose() => Directory.Delete(DirectoryPath, true);
    }
    private static HttpResponseMessage Json(string json, HttpStatusCode status = HttpStatusCode.OK) => new(status) {Content=new StringContent(json,Encoding.UTF8,"application/json")};

    [Fact]
    public void TracksCarryTheSmallestUsableCoverFromSpotifysImageServer()
    {
        var track = SpotifyControl.TrackOf(JsonNode.Parse("""
            {"uri":"spotify:track:0000000000000000000001","name":"Song","artists":[{"name":"A"},{"name":"B"}],
             "album":{"images":[{"url":"https://i.scdn.co/image/big640","width":640},{"url":"https://i.scdn.co/image/mid300","width":300},
                                {"url":"https://i.scdn.co/image/tiny32","width":32}]},"external_urls":{"spotify":"https://open.spotify.com/x"}}
            """))!;
        Assert.Equal("A, B", track["artist"]!.GetValue<string>());
        Assert.Equal("https://i.scdn.co/image/mid300", track["image"]!.GetValue<string>());
        Assert.Null(track["external_urls"]); // only id, name, artist and cover reach the phone
    }

    [Fact]
    public async Task ThePlayingEpisodeAndQueuedEpisodesAreAskedFor()
    {
        using var fixture = new Fixture(manual: true);
        var asked = new List<string>();
        using var spotify = fixture.Create(r =>
        {
            asked.Add(r.RequestUri!.PathAndQuery);
            return Task.FromResult(r.RequestUri!.AbsolutePath.EndsWith("/queue")
                ? Json("""{"queue":[]}""")
                : Json("""{"is_playing":true,"item":{"uri":"spotify:episode:0000000000000000000002","name":"Ep","show":{"name":"Show"},"images":[]}}"""));
        });
        var snap = await spotify.Snapshot(default);
        Assert.Equal("Ep", snap["current"]!["name"]!.GetValue<string>());
        Assert.All(asked, path => Assert.Contains("additional_types=track,episode", path));
    }

    [Fact]
    public void CoversFromAnyOtherHostAreDropped()
    {
        var track = SpotifyControl.TrackOf(JsonNode.Parse("""
            {"uri":"spotify:track:0000000000000000000001","name":"Song","artists":[],
             "album":{"images":[{"url":"https://evil.example/i.scdn.co/image/x","width":300},{"url":"http://i.scdn.co/image/abc","width":300},
                                {"url":"https://i.scdn.co/image/abc?x=1","width":300}]}}
            """))!;
        Assert.Null(track["image"]);
    }

    [Fact]
    public void EpisodesUseTheShowNameAndTheirOwnImages()
    {
        var episode = SpotifyControl.TrackOf(JsonNode.Parse("""
            {"uri":"spotify:episode:0000000000000000000002","name":"Ep 1","show":{"name":"The Show"},
             "images":[{"url":"https://i.scdn.co/image/ep64","width":64}]}
            """))!;
        Assert.Equal("The Show", episode["artist"]!.GetValue<string>());
        Assert.Equal("https://i.scdn.co/image/ep64", episode["image"]!.GetValue<string>());
    }

    [Fact]
    public async Task PkceUsesSingleUseStateAndDoesNotWriteTokensIntoSettings()
    {
        using var fixture = new Fixture(); var calls = 0; string? tokenBody = null;
        using var spotify = fixture.Create(async r=> { calls++; Assert.Equal("accounts.spotify.com",r.RequestUri!.Host); tokenBody=await r.Content!.ReadAsStringAsync();return Json("""{"access_token":"secret-access","refresh_token":"secret-refresh","expires_in":3600}"""); });
        var query = QueryHelpers.ParseQuery(new Uri(spotify.Begin()).Query);
        Assert.Equal("S256",query["code_challenge_method"]); Assert.Equal(43,query["code_challenge"].ToString().Length);
        Assert.Equal("http://127.0.0.1:19885/api/controls/spotify/callback",query["redirect_uri"]);
        var state=query["state"].ToString();
        Assert.False(await spotify.Complete("wrong-state","code",default)); Assert.Equal(0,calls);
        Assert.True(await spotify.Complete(state,"code",default));
        Assert.Contains("code_verifier=",tokenBody); Assert.False(spotify.HasPendingState(state));
        Assert.False(await spotify.Complete(state,"code",default)); Assert.Equal(1,calls);
        Assert.DoesNotContain("secret-access",File.ReadAllText(fixture.Config.Path));
        Assert.DoesNotContain("secret-refresh",JsonSerializer.Serialize(fixture.Config.Get().ToPublic()));
    }

    [Fact]
    public async Task StartingAnotherSignInInvalidatesThePreviousState()
    {
        using var fixture=new Fixture();using var spotify=fixture.Create(_=>throw new Exception("No token exchange expected"));
        var first=QueryHelpers.ParseQuery(new Uri(spotify.Begin()).Query)["state"].ToString();
        var second=QueryHelpers.ParseQuery(new Uri(spotify.Begin()).Query)["state"].ToString();
        Assert.False(spotify.HasPendingState(first));Assert.True(spotify.HasPendingState(second));
        await spotify.Disconnect(default);Assert.False(spotify.HasPendingState(second));
    }

    [Fact]
    public async Task DisconnectPersistsAcrossRestartAndDisablesManualTokenFallback()
    {
        using var fixture=new Fixture(manual:true);var calls=0;
        Task<HttpResponseMessage> Handler(HttpRequestMessage r){calls++;return Task.FromResult(Json("{}"));}
        using(var spotify=fixture.Create(Handler))await spotify.Disconnect(default);
        using(var restarted=fixture.Create(Handler))Assert.False((await restarted.Snapshot(default))["connected"]!.GetValue<bool>());
        Assert.Equal(0,calls);
    }

    [Fact]
    public async Task QueueCommandsRejectUnobservedItemsAndSaveUsesCurrentItem()
    {
        using var fixture=new Fixture(manual:true);var paths=new List<string>();
        using var spotify=fixture.Create(r=>{
            paths.Add(r.Method+" "+r.RequestUri!.PathAndQuery);
            return Task.FromResult(r.Method==HttpMethod.Put?new HttpResponseMessage(HttpStatusCode.NoContent):Json(r.RequestUri.AbsolutePath.EndsWith("queue")
                ? """{"queue":[{"uri":"spotify:track:abcdefghijklmnopqrstuv","name":"Queued","artists":[]}]}"""
                : """{"item":{"uri":"spotify:track:1234567890123456789012","name":"Current","artists":[]},"is_playing":true}"""));
        });
        Assert.False((await spotify.Act("play-queued","spotify:track:0000000000000000000000",default)).Ok);
        Assert.DoesNotContain(paths,p=>p.StartsWith("PUT"));
        Assert.True((await spotify.Act("favorite",null,default)).Ok);
        Assert.Contains(paths,p=>p.StartsWith("PUT /v1/me/library?uris=spotify%3Atrack%3A1234567890123456789012"));
    }

    [Theory]
    [InlineData("https://mosaic.scdn.co/300/ab67616d00001e02047b0f218d8143ec85f56c52", true)]
    [InlineData("https://image-cdn-fa.spotifycdn.com/image/ab67706c0000da84d7489340c96cfa9b56259481", true)]
    [InlineData("https://mosaic.scdn.co/300/../x", false)]
    [InlineData("https://image-cdn-fa.spotifycdn.com.evil.example/image/abc", false)]
    public void PlaylistCoversComeFromSpotifyImageServersOnly(string url, bool ok) => Assert.Equal(ok, SpotifyControl.CoverUrl(url));

    [Fact]
    public async Task ThePickerListsPlayableTracksAndPlaysOnlyValidItems()
    {
        using var fixture=new Fixture(manual:true);var paths=new List<string>();
        var shuffled=false;var shufflePuts=0;
        using var spotify=fixture.Create(r=>{
            var path=r.RequestUri!.PathAndQuery;
            paths.Add(r.Method+" "+path);
            // like Spotify after Smart Shuffle was turned off: the first shuffle request is answered but not applied
            if(r.Method==HttpMethod.Put&&path.StartsWith("/v1/me/player/shuffle")&&++shufflePuts>1)shuffled=path.Contains("state=true");
            if(r.Method==HttpMethod.Get&&r.RequestUri.AbsolutePath=="/v1/me/player")return Task.FromResult(Json("{\"shuffle_state\":"+(shuffled?"true":"false")+"}"));
            // shuffle and repeat answer 200 with a bare text id, not JSON
            return Task.FromResult(r.Method==HttpMethod.Put?new HttpResponseMessage(HttpStatusCode.OK){Content=new StringContent("VW8ICGe5sZ1MzQuYJnXrMAHC20")}:Json(
                """{"items":[{"item":{"uri":"spotify:track:abcdefghijklmnopqrstuv","name":"Song","artists":[{"name":"A"}]}},{"item":{"uri":"spotify:local:x:y:z:1","name":"Local"}},{"item":null}]}"""));
        });
        var songs=(await spotify.Library("spotify:playlist:37i9dQZF1DXcBWIGoYBM5M",null,0,default))["songs"]!.AsArray();
        Assert.Equal("spotify:track:abcdefghijklmnopqrstuv",(string?)Assert.Single(songs)!["id"]);
        Assert.Contains(paths,p=>p.StartsWith("GET /v1/playlists/37i9dQZF1DXcBWIGoYBM5M/items"));
        Assert.NotNull((await spotify.Library("../me",null,0,default))["error"]);
        paths.Clear();
        Assert.False((await spotify.PlayFromLibrary(null,null,false,default)).Ok);
        Assert.False((await spotify.PlayFromLibrary("spotify:album:4aawyAB9vmqN3uQ7FjRGTy",null,false,default)).Ok);
        Assert.False((await spotify.PlayFromLibrary(null,"spotify:playlist:37i9dQZF1DXcBWIGoYBM5M",false,default)).Ok);
        Assert.Empty(paths);
        Assert.True((await spotify.PlayFromLibrary("spotify:playlist:37i9dQZF1DXcBWIGoYBM5M",null,true,default)).Ok);
        Assert.True(shuffled); // asked again after the ignored request
        Assert.Equal(2,paths.Count(p=>p=="PUT /v1/me/player/shuffle?state=true"));
        Assert.Equal("PUT /v1/me/player/play",paths[^1]);
        paths.Clear();
        Assert.False((await spotify.Act("repeat","all",default)).Ok);
        Assert.False((await spotify.Act("shuffle","maybe",default)).Ok);
        Assert.Empty(paths);
        Assert.True((await spotify.Act("repeat","track",default)).Ok);
        Assert.True((await spotify.Act("shuffle","false",default)).Ok);
        Assert.False(shuffled);
        Assert.Equal(["PUT /v1/me/player/repeat?state=track","PUT /v1/me/player/shuffle?state=false","GET /v1/me/player"],paths);
    }

    [Theory]
    [InlineData("me", false, true)]    // the account's own playlist, without the song: added
    [InlineData("me", true, false)]    // already in it: not twice
    [InlineData("other", false, false)] // someone else's playlist: Liked Songs only
    public async Task TheHeartLikesTheSongAndAddsItToTheOwnPlaylistPlaying(string owner, bool alreadyThere, bool added)
    {
        const string list = "spotify:playlist:37i9dQZF1DXcBWIGoYBM5M", song = "spotify:track:abcdefghijklmnopqrstuv";
        using var fixture=new Fixture(manual:true);var calls=new List<string>();
        // 150 songs over two pages; the heart's song is on the second page when it is already there
        string Page(int offset)=>"{\"total\":150,\"items\":["+string.Join(",",Enumerable.Range(offset,Math.Min(100,150-offset)).Select(i=>
            "{\"item\":{\"uri\":\""+(alreadyThere&&i==120?song:$"spotify:track:{i:D22}")+"\",\"name\":\"Song "+i+"\",\"artists\":[{\"name\":\"Artista "+i+"\"}]}}"))+"]}";
        using var spotify=fixture.Create(r=>{
            var path=r.RequestUri!.PathAndQuery;calls.Add(r.Method+" "+path);
            if(r.Method!=HttpMethod.Get)return Task.FromResult(new HttpResponseMessage(r.Method==HttpMethod.Post?HttpStatusCode.Created:HttpStatusCode.OK));
            if(path.Contains("/items?"))return Task.FromResult(Json(Page(path.Contains("offset=100")?100:0)));
            if(path.StartsWith("/v1/me/player"))return Task.FromResult(Json("{\"item\":{\"uri\":\""+song+"\"},\"context\":{\"uri\":\""+list+"\"}}"));
            if(path.StartsWith("/v1/playlists/"))return Task.FromResult(Json("{\"name\":\"Spaka\",\"collaborative\":false,\"owner\":{\"id\":\""+owner+"\"}}"));
            return Task.FromResult(Json("{\"id\":\"me\"}"));
        });
        // a page of the picker, and a search over the whole playlist (the match is on the second page)
        var second=await spotify.Library(list,null,1,default);
        Assert.Equal(50,second["songs"]!.AsArray().Count);Assert.Equal(150,(int)second["total"]!);
        Assert.Equal("Song 142",(string?)Assert.Single((await spotify.Library(list,"song 142",0,default))["songs"]!.AsArray())!["name"]);
        // the heart is full for a song already in the playlist playing, empty (unknown here) for a new one
        Assert.Equal(alreadyThere?true:null,(bool?)(await spotify.LikedState(default))["liked"]);
        var res=await spotify.Like(song,true,default);
        Assert.True((bool)res["ok"]!);
        Assert.Contains(calls,c=>c.StartsWith("PUT /v1/me/library?uris=spotify%3Atrack%3A"));
        Assert.Equal(added,calls.Contains($"POST /v1/playlists/{list[17..]}/items"));
        Assert.Equal(added?"Spaka":null,(string?)res["playlist"]); // named only when the playlist changed
        Assert.True((bool)(await spotify.Like(song,false,default))["ok"]!);
        Assert.Contains(calls,c=>c.StartsWith("DELETE /v1/me/library?uris="));
        // off leaves the own playlist too, when the song is in it
        Assert.Equal(owner=="me"&&alreadyThere,calls.Contains($"DELETE /v1/playlists/{list[17..]}/items"));
        Assert.False((bool)(await spotify.Like("spotify:playlist:37i9dQZF1DXcBWIGoYBM5M",true,default))["ok"]!);
    }

    [Theory]
    [InlineData(false, 2)] // off: shuffle, then Smart Shuffle
    [InlineData(true, 1)]  // shuffle: Smart Shuffle
    public async Task SmartShufflePressesTheDesktopButtonThroughItsCycle(bool shuffledAtStart, int presses)
    {
        using var fixture=new Fixture(manual:true);
        var step=shuffledAtStart?1:0; // the app's cycle: 0 off, 1 shuffle, 2 Smart Shuffle
        using var spotify=fixture.Create(r=>Task.FromResult(Json("{\"shuffle_state\":"+(step>0?"true":"false")+",\"smart_shuffle\":"+(step==2?"true":"false")+"}")));
        var pressed=0;
        spotify.PressDesktopShuffle=()=>{pressed++;step=(step+1)%3;return true;};
        Assert.True((await spotify.Act("shuffle","smart",default)).Ok);
        Assert.Equal(presses,pressed);
        Assert.Equal(2,step);
        spotify.PressDesktopShuffle=()=>false; // Spotify not open with its accessibility on
        step=1;
        Assert.False((await spotify.Act("shuffle","smart",default)).Ok);
    }

    [Theory]
    [InlineData("spotify:playlist:37i9dQZF1DXcBWIGoYBM5M", 204, true, true)]   // inside the playlist: the rest of it follows
    [InlineData("spotify:playlist:37i9dQZF1DXcBWIGoYBM5M", 204, false, false)] // accepted, but nothing plays (a suggested or
                                                                               // hand-queued track, #441): on its own
    [InlineData("spotify:album:4aawyAB9vmqN3uQ7FjRGTy", 404, false, false)]    // refused (queued by hand): on its own
    [InlineData("spotify:artist:0OdUWJ0sBjDrqHygGUXeCF", 204, true, false)]    // no offset in an artist context: on its own
    [InlineData(null, 204, true, false)]                                       // nothing playing from a context
    public async Task A_queued_track_plays_inside_the_playlist_or_album_playing(string? context, int contextAnswer, bool contextPlays, bool inContext)
    {
        const string queued = "spotify:track:abcdefghijklmnopqrstuv";
        using var fixture = new Fixture(manual: true); var plays = new List<string>();
        var current = "spotify:track:1234567890123456789012";
        using var spotify = fixture.Create(async r =>
        {
            if (r.Method == HttpMethod.Put)
            {
                var body = await r.Content!.ReadAsStringAsync();
                plays.Add(body);
                var viaContext = body.Contains("context_uri");
                if (viaContext && contextAnswer != 204) return new HttpResponseMessage((HttpStatusCode)contextAnswer);
                // Spotify answers 204 to a context offset it can't find, and then plays nothing
                current = !viaContext || contextPlays ? queued : "";
                return new HttpResponseMessage(HttpStatusCode.NoContent);
            }
            return Json(r.RequestUri!.AbsolutePath.EndsWith("queue")
                ? "{\"queue\":[{\"uri\":\"" + queued + "\",\"name\":\"Queued\",\"artists\":[]}]}"
                : current.Length == 0 ? "{\"item\":null,\"is_playing\":false}"
                : "{\"item\":{\"uri\":\"" + current + "\",\"name\":\"Current\",\"artists\":[]},\"is_playing\":true"
                  + (context is null ? "" : ",\"context\":{\"type\":\"x\",\"uri\":\"" + context + "\"}") + "}");
        });
        Assert.True((await spotify.Act("play-queued", queued, default)).Ok);
        var last = JsonNode.Parse(plays[^1])!;
        if (inContext)
        {
            Assert.Single(plays);
            Assert.Equal(context, (string?)last["context_uri"]);
            Assert.Equal(queued, (string?)last["offset"]!["uri"]);
        }
        else Assert.Equal(queued, (string?)last["uris"]![0]);
        Assert.Equal(queued, current);
        // the context stays on the computer
        Assert.DoesNotContain("context", (await spotify.Snapshot(default)).ToJsonString());
    }

    [Fact]
    public async Task RateLimitSuppressesRepeatedHttpRequests()
    {
        using var fixture=new Fixture(manual:true);var calls=0;
        using var spotify=fixture.Create(_=>{calls++;var r=Json("{}",HttpStatusCode.TooManyRequests);r.Headers.RetryAfter=new(TimeSpan.FromSeconds(30));return Task.FromResult(r);});
        Assert.False((await spotify.Snapshot(default))["connected"]!.GetValue<bool>());
        Assert.False((await spotify.Act("favorite",null,default)).Ok);
        Assert.Equal(1,calls);
    }

    [Theory]
    [InlineData("spotify:track:1234567890123456789012",true)]
    [InlineData("https://example.com/",false)]
    [InlineData("spotify:playlist:../../token",false)]
    public void PlaybackTargetsAreSpotifyUrisOnly(string uri,bool valid)=>Assert.Equal(valid,SpotifyControl.PlaybackUri(uri));

    [Fact]
    public async Task ClientChangesInvalidateSnapshotReconnectClearsRateLimitAndEmptyRefreshPreservesToken()
    {
        using var fixture = new Fixture(manual: true);
        var rateLimit = false;
        var tokenCalls = 0;
        using var spotify = fixture.Create(req =>
        {
            if (req.RequestUri!.Host == "accounts.spotify.com")
            {
                tokenCalls++;
                return Task.FromResult(tokenCalls == 1
                    ? Json("""{"access_token":"a1","refresh_token":"keep-refresh","expires_in":30}""")
                    : Json("""{"access_token":"a2","refresh_token":"","expires_in":30}"""));
            }
            if (rateLimit)
            {
                var r429 = Json("{}", HttpStatusCode.TooManyRequests);
                r429.Headers.RetryAfter = new(TimeSpan.FromSeconds(120));
                return Task.FromResult(r429);
            }
            return Task.FromResult(req.RequestUri.AbsolutePath.EndsWith("/queue")
                ? Json("""{"queue":[]}""")
                : Json("""{"is_playing":true,"item":{"uri":"spotify:track:1111111111111111111111","name":"Song","artists":[]}}"""));
        });

        Assert.True((await spotify.Snapshot(default))["connected"]!.GetValue<bool>());

        // Changing clientId invalidates cached snapshot immediately
        File.WriteAllText(fixture.Config.Path, JsonSerializer.Serialize(new { controls = new { spotifyClientId = "other-client" } }));
        File.SetLastWriteTimeUtc(fixture.Config.Path, DateTime.UtcNow.AddMinutes(1));
        Assert.False((await spotify.Snapshot(default))["connected"]!.GetValue<bool>());

        // Rate limit lockout is cleared on PKCE Complete, and empty refresh_token="" preserves keep-refresh across refreshes
        File.WriteAllText(fixture.Config.Path, JsonSerializer.Serialize(new { controls = new { spotifyClientId = "pkce-client", spotifyToken = "temp-tok" } }));
        File.SetLastWriteTimeUtc(fixture.Config.Path, DateTime.UtcNow.AddMinutes(2));
        rateLimit = true;
        Assert.False((await spotify.Snapshot(default))["connected"]!.GetValue<bool>());
        rateLimit = false;
        await spotify.Disconnect(default);
        File.WriteAllText(fixture.Config.Path, JsonSerializer.Serialize(new { controls = new { spotifyClientId = "pkce-client" } }));
        File.SetLastWriteTimeUtc(fixture.Config.Path, DateTime.UtcNow.AddMinutes(3));
        var state = QueryHelpers.ParseQuery(new Uri(spotify.Begin()).Query)["state"].ToString();
        Assert.True(await spotify.Complete(state, "code", default));
        Assert.True((await spotify.Snapshot(default))["connected"]!.GetValue<bool>());
        Assert.Equal(3, tokenCalls); // 1 Complete + 2 refreshes (proving second refresh kept "keep-refresh")
    }
}
