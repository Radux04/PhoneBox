using System.Net;
using System.Net.Http.Headers;
using System.Security.Cryptography;
using System.Text;
using System.Text.Json;
using System.Text.Json.Nodes;

namespace PhoneBox.Agent;

/// <summary>Spotify PKCE and refresh credentials remain on this computer. There is no browser login during polling.</summary>
public sealed class SpotifyControl : IDisposable
{
    private sealed record Token(string ClientId, string Access, string Refresh, long Expires);
    private sealed record Pending(string State, string Verifier, string ClientId, long Expires);
    private readonly ConfigStore _config;
    private readonly AgentEndpoint _endpoint;
    private readonly HttpClient _http;
    private readonly SemaphoreSlim _tokenGate = new(1, 1), _readGate = new(1, 1);
    private readonly Lock _gate = new();
    /// <summary>A published snapshot with the settings and credential generation it was read with.</summary>
    // Context: the playlist or album playing, kept on the computer to play a queued track inside it (#441); not sent to the phone
    private sealed record SnapshotEntry(JsonObject Value, (string ClientId, string ManualToken) Auth, long Generation, long ReadAt, string? Context = null);
    private Pending? _pending;
    private Token? _token;
    private bool _tokenIsManual; // _token came from the manual token in settings, not from the credential file
    private volatile SnapshotEntry? _snapshot;
    // Advanced (under _gate) when the account changes on this computer: connect or disconnect. Answers to requests
    // sent with an older generation must not be published or restore a rate limit. Settings changes (client id,
    // manual token) are caught by comparing CurrentAuth() instead.
    private long _generation;
    private long _retryAt;
    private (string ClientId, string ManualToken) CurrentAuth() { var c = _config.Get().Controls; return (c.SpotifyClientId ?? "", c.SpotifyToken ?? ""); }
    private string CredentialPath => _config.Path + ".spotify.json";
    public string RedirectUri => $"http://127.0.0.1:{_endpoint.Port}/api/controls/spotify/callback";

    public SpotifyControl(ConfigStore config, AgentEndpoint endpoint) : this(config, endpoint,
        new HttpClient(new HttpClientHandler { AllowAutoRedirect = false }) { Timeout = TimeSpan.FromSeconds(8) }) { }
    internal SpotifyControl(ConfigStore config, AgentEndpoint endpoint, HttpClient http) { _config = config; _endpoint = endpoint; _http = http; }
    private static long Now => DateTimeOffset.UtcNow.ToUnixTimeMilliseconds();
    private static string Base64(byte[] bytes) => Convert.ToBase64String(bytes).TrimEnd('=').Replace('+', '-').Replace('/', '_');
    public string Begin()
    {
        var client = _config.Get().Controls.SpotifyClientId;
        if (string.IsNullOrWhiteSpace(client) || client.Length > 128) throw new InvalidOperationException("Save a Spotify Client ID in desktop settings first");
        var pending = new Pending(Base64(RandomNumberGenerator.GetBytes(32)), Base64(RandomNumberGenerator.GetBytes(64)), client, Now + 600_000);
        lock (_gate) _pending = pending;
        var query = new Dictionary<string, string>
        {
            ["client_id"] = client, ["response_type"] = "code", ["redirect_uri"] = RedirectUri, ["state"] = pending.State,
            ["code_challenge_method"] = "S256", ["code_challenge"] = Base64(SHA256.HashData(Encoding.ASCII.GetBytes(pending.Verifier))),
            ["scope"] = "user-read-playback-state user-read-currently-playing user-modify-playback-state user-library-modify user-library-read playlist-read-private playlist-read-collaborative playlist-modify-public playlist-modify-private",
        };
        return "https://accounts.spotify.com/authorize?" + string.Join('&', query.Select(p => Uri.EscapeDataString(p.Key) + "=" + Uri.EscapeDataString(p.Value)));
    }
    public bool HasPendingState(string? state)
    {
        lock (_gate) return !string.IsNullOrEmpty(state) && _pending is { } pending && pending.Expires > Now
            && CryptographicOperations.FixedTimeEquals(Encoding.UTF8.GetBytes(state), Encoding.UTF8.GetBytes(pending.State));
    }
    public async Task<bool> Complete(string state, string code, CancellationToken ct)
    {
        Pending pending;
        lock (_gate) { if (!HasPendingState(state) || code.Length is 0 or > 4096) return false; pending = _pending!; _pending = null; }
        if (pending.ClientId != _config.Get().Controls.SpotifyClientId) return false;
        await _tokenGate.WaitAsync(ct);
        try
        {
            var token = await TokenRequest(new() { ["client_id"] = pending.ClientId, ["grant_type"] = "authorization_code",
                ["code"] = code, ["redirect_uri"] = RedirectUri, ["code_verifier"] = pending.Verifier }, pending.ClientId, "", ct);
            Save(token); NewGeneration(); return true;
        }
        finally { _tokenGate.Release(); }
    }

    /// <summary>The account changed: drop the snapshot and the rate limit that belong to the previous one.</summary>
    private void NewGeneration()
    {
        lock (_gate) { Interlocked.Increment(ref _generation); _snapshot = null; Interlocked.Exchange(ref _retryAt, 0); }
    }
    private async Task<Token> TokenRequest(Dictionary<string, string> fields, string client, string oldRefresh, CancellationToken ct)
    {
        using var request = new HttpRequestMessage(HttpMethod.Post, "https://accounts.spotify.com/api/token") { Content = new FormUrlEncodedContent(fields) };
        using var response = await _http.SendAsync(request, ct);
        if (!response.IsSuccessStatusCode) throw new IOException("Spotify authorization failed; reconnect from desktop settings");
        using var doc = JsonDocument.Parse(await response.Content.ReadAsStringAsync(ct));
        var root = doc.RootElement;
        var access = root.GetProperty("access_token").GetString();
        if (string.IsNullOrWhiteSpace(access)) throw new IOException("Spotify returned no access token");
        var refresh = root.TryGetProperty("refresh_token", out var r) && r.ValueKind == JsonValueKind.String && r.GetString() is { Length: > 0 } nextRefresh ? nextRefresh : oldRefresh;
        var seconds = root.TryGetProperty("expires_in", out var e) && e.TryGetInt32(out var value) ? Math.Clamp(value, 30, 86400) : 3600;
        return new(client, access, refresh, Now + seconds * 1000L);
    }
    private void Save(Token token)
    {
        var temporary = CredentialPath + "." + Guid.NewGuid().ToString("N") + ".tmp";
        Directory.CreateDirectory(Path.GetDirectoryName(CredentialPath)!);
        var options = new FileStreamOptions { Mode = FileMode.CreateNew, Access = FileAccess.Write, Share = FileShare.None };
        if (!OperatingSystem.IsWindows()) options.UnixCreateMode = UnixFileMode.UserRead | UnixFileMode.UserWrite;
        try
        {
            using (var file = new FileStream(temporary, options)) { JsonSerializer.Serialize(file, token); file.Flush(flushToDisk: true); }
            File.Move(temporary, CredentialPath, overwrite: true); _token = token; _tokenIsManual = false;
        }
        finally { if (File.Exists(temporary)) File.Delete(temporary); }
    }
    public async Task Disconnect(CancellationToken ct)
    {
        await _tokenGate.WaitAsync(ct);
        try { lock (_gate) _pending = null; Save(new(_config.Get().Controls.SpotifyClientId ?? "", "", "", 0)); NewGeneration(); }
        finally { _tokenGate.Release(); }
    }
    private async Task<string?> Access(bool force, CancellationToken ct)
    {
        await _tokenGate.WaitAsync(ct);
        try
        {
            var controls = _config.Get().Controls;
            var client = controls.SpotifyClientId ?? "";
            var manual = controls.SpotifyToken ?? "";
            if (_token is null && File.Exists(CredentialPath))
                try { _token = JsonSerializer.Deserialize<Token>(File.ReadAllText(CredentialPath)); _tokenIsManual = false; } catch (JsonException) { }
            if (_token is { } wrong && wrong.ClientId != client) DropToken();
            // A token taken from the manual setting follows it, whether or not a credential file exists (a file
            // for another client is set aside above but not deleted). A persisted disconnect is not a manual token.
            if (_tokenIsManual && _token is { } cur && cur.Access != manual) DropToken();
            if (_token is null && manual.Length > 0)
            {
                _token = new(client, manual, controls.SpotifyRefreshToken ?? "", 0);
                _tokenIsManual = true;
            }
            if (_token is null) return null;
            if (string.IsNullOrEmpty(_token.Access) && string.IsNullOrEmpty(_token.Refresh)) return null;
            if (!force && (_token.Expires == 0 || _token.Expires - Now > 60_000)) return _token.Access;
            if (_token.Refresh.Length == 0 || client.Length == 0) return null;
            var refreshed = await TokenRequest(new() { ["grant_type"] = "refresh_token", ["refresh_token"] = _token.Refresh,
                ["client_id"] = client }, client, _token.Refresh, ct);
            Save(refreshed); return refreshed.Access;
        }
        finally { _tokenGate.Release(); }
    }
    /// <summary>
    /// Forgets the token in memory (called with the token gate held). Only a settings change gets here, and a
    /// snapshot compares the settings it was read with, so the generation stays.
    /// </summary>
    private void DropToken() { _token = null; _tokenIsManual = false; }
    private async Task<JsonNode?> Request(HttpMethod method, string path, JsonNode? body, CancellationToken ct)
    {
        if (Interlocked.Read(ref _retryAt) > Now) throw new IOException("Spotify is rate limited; try again later");
        for (var attempt = 0; attempt < 2; attempt++)
        {
            var access = await Access(attempt > 0, ct) ?? throw new IOException("Connect Spotify in desktop settings");
            var generation = Interlocked.Read(ref _generation);
            using var request = new HttpRequestMessage(method, "https://api.spotify.com/v1/" + path);
            request.Headers.Authorization = new AuthenticationHeaderValue("Bearer", access);
            if (body is not null) request.Content = new StringContent(body.ToJsonString(), Encoding.UTF8, "application/json");
            using var response = await _http.SendAsync(request, ct);
            if (response.StatusCode == HttpStatusCode.Unauthorized && attempt == 0) continue;
            if ((int)response.StatusCode == 429)
            {
                // a limit on the previous account must not block the one connected since this request was sent
                var until = Now + (long)Math.Clamp(response.Headers.RetryAfter?.Delta?.TotalMilliseconds ?? 30000, 1000, 300000);
                lock (_gate) if (Interlocked.Read(ref _generation) == generation) Interlocked.Exchange(ref _retryAt, until);
                throw new IOException("Spotify is rate limited; try again later");
            }
            if (!response.IsSuccessStatusCode) throw new IOException($"Spotify returned HTTP {(int)response.StatusCode}; check account permissions and the active player");
            // a command's answer is not read: shuffle and repeat answer 200 with a bare text id, which is not JSON
            if (response.StatusCode == HttpStatusCode.NoContent || method != HttpMethod.Get) return null;
            var text = await response.Content.ReadAsStringAsync(ct);
            return string.IsNullOrWhiteSpace(text) ? null : JsonNode.Parse(text);
        }
        throw new IOException("Reconnect Spotify in desktop settings");
    }
    /// <summary>The published snapshot if it is fresh and was read with these settings and the current account.</summary>
    private JsonObject? Cached((string ClientId, string ManualToken) auth)
    {
        // one reference for the check and the value, so a concurrent publish cannot pair one account's data with another's key
        var entry = _snapshot;
        return entry is not null && entry.Auth == auth && entry.Generation == Interlocked.Read(ref _generation) && Now - entry.ReadAt < 5000
            ? entry.Value : null;
    }
    public async Task<JsonObject> Snapshot(CancellationToken ct)
    {
        if (Cached(CurrentAuth()) is { } fast) return fast;
        await _readGate.WaitAsync(ct);
        try
        {
            // Both requests must describe one account. A connect, disconnect or settings change while they run
            // discards the result; read once more, then report the change instead of mixing the two.
            for (var attempt = 0; ; attempt++)
            {
                var auth = CurrentAuth();
                if (Cached(auth) is { } cached) return cached;
                var generation = Interlocked.Read(ref _generation);
                JsonObject value;
                string? context = null;
                try
                {
                    // episodes too: without additional_types an episode that is playing comes back empty. The player (not only
                    // currently-playing) also says shuffle, Smart Shuffle and repeat, for the media widget's Spotify picker.
                    var playing = await Request(HttpMethod.Get, "me/player?additional_types=track,episode", null, ct);
                    var queue = await Request(HttpMethod.Get, "me/player/queue?additional_types=track,episode", null, ct);
                    value = new() { ["connected"] = true, ["current"] = TrackOf(playing?["item"]), ["playing"] = playing?["is_playing"]?.DeepClone(),
                        ["shuffle"] = playing?["shuffle_state"]?.DeepClone(), ["smartShuffle"] = playing?["smart_shuffle"]?.DeepClone(),
                        ["repeat"] = playing?["repeat_state"]?.DeepClone(),
                        ["queue"] = new JsonArray((queue?["queue"] as JsonArray ?? []).Take(30).Select(TrackOf).ToArray()) };
                    context = ContextUri(playing?["context"]?["uri"]);
                }
                catch (OperationCanceledException) when (ct.IsCancellationRequested) { throw; }
                catch (Exception ex) when (ex is IOException or HttpRequestException or JsonException or OperationCanceledException)
                { value = new() { ["connected"] = false, ["error"] = ex is IOException ? ex.Message : "Spotify is unavailable" }; }
                var unchanged = CurrentAuth() == auth;
                lock (_gate)
                {
                    if (unchanged && Interlocked.Read(ref _generation) == generation)
                    {
                        _snapshot = new(value, auth, generation, Now, context);
                        return value;
                    }
                }
                if (attempt > 0) return new() { ["connected"] = false, ["error"] = "The Spotify account changed; try again" };
            }
        }
        finally { _readGate.Release(); }
    }
    /// <summary>
    /// What the phone gets for a track or an episode: its URI (to play it by id), name, artist or show, and a small cover
    /// from Spotify's own image server, the smallest one at least 64 px wide. Nothing else from Spotify's answer is passed on.
    /// </summary>
    internal static JsonObject? TrackOf(JsonNode? item)
    {
        if (item is null) return null;
        var artist = item["artists"] is JsonArray artists
            ? string.Join(", ", artists.Select(a => a?["name"]?.GetValue<string>() ?? "").Where(n => n.Length > 0))
            : item["show"]?["name"]?.GetValue<string>() ?? "";
        var images = (item["album"]?["images"] ?? item["images"]) as JsonArray ?? [];
        var cover = images
            .Select(i => (Url: i?["url"]?.GetValue<string>(), Width: i?["width"]?.GetValue<int?>() ?? 0))
            .Where(i => CoverUrl(i.Url))
            .OrderBy(i => i.Width >= 64 ? i.Width : int.MaxValue).Select(i => i.Url).FirstOrDefault();
        return new JsonObject { ["id"] = item["uri"]?.DeepClone(), ["name"] = item["name"]?.DeepClone(), ["artist"] = artist, ["image"] = cover };
    }

    /// <summary>Only covers on Spotify's image servers reach the phone, which loads them itself: albums on i.scdn.co,
    /// playlists as a four-cover mosaic or an uploaded picture on Spotify's image CDN.</summary>
    internal static bool CoverUrl(string? url) => url is not null && url.Length <= 200
        && System.Text.RegularExpressions.Regex.IsMatch(url,
            @"\Ahttps://(?:i\.scdn\.co/image/|mosaic\.scdn\.co/[0-9]{2,4}/|image-cdn-[a-z]{2}\.spotifycdn\.com/image/)[A-Za-z0-9]+\z");

    /// <summary>The playing context when a track can be started inside it: Spotify takes an offset only in a playlist or an album.</summary>
    internal static string? ContextUri(JsonNode? uri) =>
        uri is JsonValue v && v.TryGetValue<string>(out var s) && PlaybackUri(s) && (s.StartsWith("spotify:playlist:") || s.StartsWith("spotify:album:")) ? s : null;

    internal static bool PlaybackUri(string value) => System.Text.RegularExpressions.Regex.IsMatch(value,
        @"\Aspotify:(?:track|episode|playlist|album):[A-Za-z0-9]{22}\z");
    public async Task<DeckResult> Act(string action, string? id, CancellationToken ct)
    {
        try
        {
            if (action == "favorite")
            {
                var state = await Snapshot(ct); var uri = state["current"]?["id"]?.GetValue<string>();
                if (uri is null || !PlaybackUri(uri)) return new(false, "No Spotify item is playing");
                await Request(HttpMethod.Put, "me/library?uris=" + Uri.EscapeDataString(uri), null, ct);
            }
            else if (action == "play-queued")
            {
                var state = await Snapshot(ct);
                if (id is null || !PlaybackUri(id) || (state["queue"] as JsonArray)?.Any(t => t?["id"]?.GetValue<string>() == id) != true) return new(false, "That queue item is no longer available");
                // the context of the same snapshot the queue was checked against, not of one a refresh put in its place
                var entry = _snapshot;
                await PlayIn(ReferenceEquals(entry?.Value, state) ? entry.Context : null, id, ct);
            }
            else if (action == "playlist")
            {
                var configured = _config.Get().Controls.Actions.FirstOrDefault(a => a.Id == id && a.Kind == "playlist");
                if (configured is null) return new(false, "Configure a Spotify playlist URI on the computer");
                if (!configured.Enabled) return new(false, "Control is disabled");
                if (!PlaybackUri(configured.Target)) return new(false, "Configure a Spotify playlist URI on the computer");
                var body = configured.Target.StartsWith("spotify:track:", StringComparison.Ordinal) || configured.Target.StartsWith("spotify:episode:", StringComparison.Ordinal)
                    ? new JsonObject { ["uris"] = new JsonArray(configured.Target) }
                    : new JsonObject { ["context_uri"] = configured.Target };
                await Request(HttpMethod.Put, "me/player/play" + DeviceQuery(), body, ct);
            }
            // the player's modes; Smart Shuffle has no Web API switch: shuffle "false" turns it off, only Spotify itself turns it on
            else if (action == "shuffle" && id is "true" or "false")
            {
                if (!await SetShuffle(id == "true", ct)) return new(false, "Spotify did not change shuffle; try again");
            }
            else if (action == "shuffle" && id == "smart")
            {
                if (await SmartShuffle(ct) is { } refused) return new(false, refused);
            }
            else if (action == "repeat" && id is "off" or "context" or "track")
                await Request(HttpMethod.Put, "me/player/repeat?state=" + id + DeviceQuery('&'), null, ct);
            else return new(false, "Unknown Spotify control");
            _snapshot = null; return new(true);
        }
        catch (OperationCanceledException) when (ct.IsCancellationRequested) { throw; }
        catch (Exception ex) when (ex is IOException or HttpRequestException or JsonException or OperationCanceledException)
        { return new(false, ex is IOException ? ex.Message : "Spotify is unavailable"); }
    }
    /// <summary>
    /// Plays a track or an episode, inside a playlist or album when one is given, so the tracks after it keep coming from there (#441).
    /// A track that isn't part of it may be refused, or accepted without anything playing: either way it then plays on its own.
    /// </summary>
    private async Task PlayIn(string? context, string id, CancellationToken ct)
    {
        if (context is not null && id.StartsWith("spotify:track:", StringComparison.Ordinal))
        {
            try
            {
                await Request(HttpMethod.Put, "me/player/play" + DeviceQuery(),
                    new JsonObject { ["context_uri"] = context, ["offset"] = new JsonObject { ["uri"] = id } }, ct);
                if (await Playing(id, ct)) return;
            }
            catch (IOException ex) when (ex.Message.StartsWith("Spotify returned HTTP", StringComparison.Ordinal)) { }
        }
        await Request(HttpMethod.Put, "me/player/play" + DeviceQuery(), new JsonObject { ["uris"] = new JsonArray(id) }, ct);
    }

    /// <summary>
    /// The phone's picker: the account's playlists, one playlist's tracks, or a track search. Rows have the shape of
    /// <see cref="TrackOf"/>; only items that can be played by URI are kept (local files and removed tracks are not).
    /// </summary>
    // shortcut: first 50 playlists, no paging of the playlist list; add offset paging if an account outgrows it
    public async Task<JsonObject> Library(string? playlist, string? q, int page, CancellationToken ct)
    {
        try
        {
            var text = q?.Trim() ?? "";
            if (text.Length > 100) text = text[..100];
            if (!string.IsNullOrEmpty(playlist))
            {
                if (!IsPlaylist(playlist)) return new() { ["error"] = "Unknown Spotify playlist" };
                if (text.Length > 0)
                {
                    // a search inside the playlist looks at all of its songs, not only the page on screen
                    var all = await AllItems(playlist, ct);
                    var compare = System.Globalization.CultureInfo.InvariantCulture.CompareInfo;
                    const System.Globalization.CompareOptions loose = System.Globalization.CompareOptions.IgnoreCase | System.Globalization.CompareOptions.IgnoreNonSpace;
                    var hits = all.Where(r => compare.IndexOf(r?["name"]?.GetValue<string>() ?? "", text, loose) >= 0
                        || compare.IndexOf(r?["artist"]?.GetValue<string>() ?? "", text, loose) >= 0).Take(PageSize).Select(r => r?.DeepClone());
                    return new() { ["songs"] = new JsonArray(hits.ToArray()) };
                }
                page = Math.Clamp(page, 0, 1000);
                var items = await Request(HttpMethod.Get, $"playlists/{PlaylistId(playlist)}/items?limit={PageSize}&offset={page * PageSize}&additional_types=track,episode", null, ct);
                return new() { ["songs"] = ItemRows(items), ["total"] = items?["total"]?.DeepClone(), ["page"] = page, ["pageSize"] = PageSize };
            }
            if (text.Length > 0)
            {
                // Spotify caps a search at 10 results since February 2026
                var found = await Request(HttpMethod.Get, "search?type=track&limit=10&q=" + Uri.EscapeDataString(text), null, ct);
                return new() { ["songs"] = Rows(found?["tracks"]?["items"] as JsonArray ?? []) };
            }
            var lists = await Request(HttpMethod.Get, "me/playlists?limit=50", null, ct);
            return new() { ["playlists"] = Rows(lists?["items"] as JsonArray ?? []) };
        }
        catch (OperationCanceledException) when (ct.IsCancellationRequested) { throw; }
        catch (Exception ex) when (ex is IOException or HttpRequestException or JsonException or OperationCanceledException or InvalidOperationException)
        { return new() { ["error"] = ex is IOException ? ex.Message : "Spotify is unavailable" }; }
    }

    /// <summary>Songs on one page of the picker: Spotify's own maximum for a playlist read.</summary>
    internal const int PageSize = 100;
    // shortcut: a playlist is read up to 5000 songs for search and the heart's check; raise MaxSongs for longer ones
    private const int MaxSongs = 5000;
    private (string Playlist, long ReadAt, JsonArray Rows)? _allItems; // one playlist's songs, for a minute
    private string? _userId;

    private static JsonArray Rows(IEnumerable<JsonNode?> items) => new(items.Select(TrackOf)
        .Where(r => r?["id"] is JsonValue v && v.TryGetValue<string>(out var s) && PlaybackUri(s)).ToArray<JsonNode?>());
    private static JsonArray ItemRows(JsonNode? page) => Rows((page?["items"] as JsonArray ?? []).Select(i => i?["item"] ?? i?["track"]));
    private static bool IsPlaylist(string uri) => PlaybackUri(uri) && uri.StartsWith("spotify:playlist:", StringComparison.Ordinal);
    private static string PlaylistId(string uri) => uri["spotify:playlist:".Length..];

    /// <summary>All the playable songs of a playlist (up to <see cref="MaxSongs"/>), read page by page and kept for a minute.</summary>
    private async Task<JsonArray> AllItems(string playlist, CancellationToken ct)
    {
        if (_allItems is { } kept && kept.Playlist == playlist && Now - kept.ReadAt < 60_000) return kept.Rows;
        var rows = new JsonArray();
        for (var offset = 0; offset < MaxSongs; offset += PageSize)
        {
            var page = await Request(HttpMethod.Get, $"playlists/{PlaylistId(playlist)}/items?limit={PageSize}&offset={offset}&additional_types=track,episode", null, ct);
            foreach (var row in ItemRows(page)) rows.Add(row?.DeepClone());
            if (offset + PageSize >= (page?["total"]?.GetValue<int>() ?? 0)) break;
        }
        _allItems = (playlist, Now, rows);
        return rows;
    }

    private async Task<bool> InPlaylist(string playlist, string id, CancellationToken ct) =>
        (await AllItems(playlist, ct)).Any(r => r?["id"]?.GetValue<string>() == id);

    /// <summary>
    /// The song playing (from the state the panel already reads) and whether the heart is full, as in Spotify: the song is
    /// in Liked Songs or already in the playlist playing. A Smart Shuffle suggestion is in neither, so its heart is empty.
    /// Asked by the media widget when the song changes, not with every state read. Liked is null when it can't be told.
    /// </summary>
    public async Task<JsonObject> LikedState(CancellationToken ct)
    {
        var state = await Snapshot(ct);
        if (state["current"]?["id"]?.GetValue<string>() is not { } id || !PlaybackUri(id))
            return new() { ["connected"] = state["connected"]?.DeepClone(), ["error"] = state["error"]?.DeepClone() };
        bool? liked = null;
        try { liked = (await Request(HttpMethod.Get, "me/library/contains?uris=" + Uri.EscapeDataString(id), null, ct) as JsonArray)?.FirstOrDefault()?.GetValue<bool>(); }
        catch (IOException ex) when (ex.Message.StartsWith("Spotify returned HTTP", StringComparison.Ordinal)) { }
        if (liked != true && _snapshot is { } entry && ReferenceEquals(entry.Value, state) && entry.Context is { } context && IsPlaylist(context))
        {
            try { if (await InPlaylist(context, id, ct)) liked = true; }
            catch (Exception ex) when (ex is IOException or HttpRequestException or JsonException) { }
        }
        return new() { ["connected"] = true, ["id"] = id, ["name"] = state["current"]?["name"]?.DeepClone(), ["liked"] = liked };
    }

    /// <summary>The playlist the song plays in, when it is the account's own or a collaborative one; null otherwise.</summary>
    private async Task<(string Uri, JsonNode? Name)?> OwnPlaylistPlaying(string id, CancellationToken ct)
    {
        var player = await Request(HttpMethod.Get, "me/player?additional_types=track,episode", null, ct);
        var context = player?["item"]?["uri"]?.GetValue<string>() == id ? player?["context"]?["uri"]?.GetValue<string>() : null;
        if (context is null || !IsPlaylist(context)) return null;
        var list = await Request(HttpMethod.Get, $"playlists/{PlaylistId(context)}?fields=name,collaborative,owner(id)", null, ct);
        _userId ??= (await Request(HttpMethod.Get, "me", null, ct))?["id"]?.GetValue<string>();
        var mine = list?["owner"]?["id"]?.GetValue<string>() is { } owner && owner == _userId || list?["collaborative"]?.GetValue<bool>() == true;
        return mine ? (context, list?["name"]?.DeepClone()) : null;
    }

    /// <summary>
    /// The heart, as in Spotify: on, the song goes to Liked Songs and, when it plays inside a playlist of the account's own
    /// (or a collaborative one) that doesn't have it yet, a Smart Shuffle suggestion say, to that playlist too. Off, it
    /// leaves Liked Songs and that playlist. The answer names the playlist it was added to or removed from.
    /// </summary>
    public async Task<JsonObject> Like(string? id, bool on, CancellationToken ct)
    {
        if (id is null || !PlaybackUri(id) || !(id.StartsWith("spotify:track:", StringComparison.Ordinal) || id.StartsWith("spotify:episode:", StringComparison.Ordinal)))
            return new() { ["ok"] = false, ["error"] = "Unknown Spotify item" };
        try
        {
            _snapshot = null;
            await Request(on ? HttpMethod.Put : HttpMethod.Delete, "me/library?uris=" + Uri.EscapeDataString(id), null, ct);
            var result = new JsonObject { ["ok"] = true, ["liked"] = on };
            if (await OwnPlaylistPlaying(id, ct) is not { } own || await InPlaylist(own.Uri, id, ct) == on) return result;
            if (on) await Request(HttpMethod.Post, $"playlists/{PlaylistId(own.Uri)}/items", new JsonObject { ["uris"] = new JsonArray(id) }, ct);
            else await Request(HttpMethod.Delete, $"playlists/{PlaylistId(own.Uri)}/items",
                new JsonObject { ["items"] = new JsonArray(new JsonObject { ["uri"] = id }) }, ct);
            _allItems = null; // the playlist changed: read it again next time
            result["playlist"] = own.Name;
            return result;
        }
        catch (OperationCanceledException) when (ct.IsCancellationRequested) { throw; }
        catch (Exception ex) when (ex is IOException or HttpRequestException or JsonException or OperationCanceledException or InvalidOperationException)
        { return new() { ["ok"] = false, ["error"] = ex is IOException ? ex.Message : "Spotify is unavailable" }; }
    }

    /// <summary>Plays what the picker chose: a song (inside its playlist when one is given), or a whole playlist, shuffled or in order.</summary>
    public async Task<DeckResult> PlayFromLibrary(string? playlist, string? song, bool shuffle, CancellationToken ct)
    {
        var list = string.IsNullOrEmpty(playlist) ? null : playlist;
        var track = string.IsNullOrEmpty(song) ? null : song;
        var listOk = list is null || (PlaybackUri(list) && list.StartsWith("spotify:playlist:", StringComparison.Ordinal));
        var trackOk = track is null || (PlaybackUri(track) && (track.StartsWith("spotify:track:", StringComparison.Ordinal) || track.StartsWith("spotify:episode:", StringComparison.Ordinal)));
        if ((list is null && track is null) || !listOk || !trackOk) return new(false, "Unknown Spotify item");
        try
        {
            if (track is not null) await PlayIn(list, track, ct);
            else
            {
                // the Shuffle and Play buttons set the player's shuffle mode first; a player that refuses it still plays
                try { await SetShuffle(shuffle, ct); }
                catch (IOException ex) when (ex.Message.StartsWith("Spotify returned HTTP", StringComparison.Ordinal)) { }
                await Request(HttpMethod.Put, "me/player/play" + DeviceQuery(), new JsonObject { ["context_uri"] = list }, ct);
            }
            _snapshot = null; return new(true);
        }
        catch (OperationCanceledException) when (ct.IsCancellationRequested) { throw; }
        catch (Exception ex) when (ex is IOException or HttpRequestException or JsonException or OperationCanceledException)
        { return new(false, ex is IOException ? ex.Message : "Spotify is unavailable"); }
    }

    /// <summary>How long to wait between looks at what plays after a play request.</summary>
    internal TimeSpan PlayCheckDelay { get; init; } = TimeSpan.FromMilliseconds(300);

    /// <summary>Whether the track started: Spotify answers 204 to a context offset it can't find and then plays nothing
    /// (#441), so the answer alone doesn't say. A few short looks, about a second in all.</summary>
    private async Task<bool> Playing(string id, CancellationToken ct)
    {
        for (var look = 0; look < 4; look++)
        {
            await Task.Delay(PlayCheckDelay, ct);
            var now = await Request(HttpMethod.Get, "me/player/currently-playing?additional_types=track,episode", null, ct);
            // a track relinked to another market's copy names the one asked for in linked_from
            if (now?["item"] is { } item && (item["uri"]?.GetValue<string>() == id || item["linked_from"]?["uri"]?.GetValue<string>() == id)) return true;
        }
        return false;
    }
    /// <summary>
    /// Turns shuffle on or off and checks it took: Spotify can answer 200 and leave shuffle as it was (seen right after Smart
    /// Shuffle was turned off), so it looks a few times, about a second, and asks once more.
    /// </summary>
    private async Task<bool> SetShuffle(bool on, CancellationToken ct)
    {
        for (var attempt = 0; attempt < 2; attempt++)
        {
            await Request(HttpMethod.Put, "me/player/shuffle?state=" + (on ? "true" : "false") + DeviceQuery('&'), null, ct);
            for (var look = 0; look < 4; look++)
            {
                await Task.Delay(PlayCheckDelay, ct);
                if ((await Request(HttpMethod.Get, "me/player", null, ct))?["shuffle_state"]?.GetValue<bool>() == on) return true;
            }
        }
        return false;
    }
    /// <summary>Presses the shuffle button of Spotify's desktop app once; false when there is none to press.</summary>
#if WINDOWS
    internal Func<bool> PressDesktopShuffle { get; set; } = SpotifyDesktop.PressShuffle;
#else
    internal Func<bool> PressDesktopShuffle { get; set; } = () => false;
#endif

    /// <summary>
    /// Turns Smart Shuffle on, which the Web API cannot: through the desktop app's shuffle button, which goes shuffle, Smart
    /// Shuffle, off. One press from shuffle, two from off; then it looks that it took. Null when on, else why not.
    /// </summary>
    private async Task<string?> SmartShuffle(CancellationToken ct)
    {
        var state = await Request(HttpMethod.Get, "me/player", null, ct);
        if (state is null) return "No Spotify player is active";
        if (state["smart_shuffle"]?.GetValue<bool>() == true) return null;
        var presses = state["shuffle_state"]?.GetValue<bool>() == true ? 1 : 2;
        for (var press = 0; press < presses; press++)
        {
            if (press > 0) await Task.Delay(PlayCheckDelay, ct); // the app relabels the button after a press
            // UI Automation calls block: off the request's thread
            if (!await Task.Run(PressDesktopShuffle, ct)) return "Open Spotify on the computer with its accessibility on to use Smart Shuffle";
        }
        for (var look = 0; look < 4; look++)
        {
            await Task.Delay(PlayCheckDelay, ct);
            if ((await Request(HttpMethod.Get, "me/player", null, ct))?["smart_shuffle"]?.GetValue<bool>() == true) return null;
        }
        return "Spotify did not turn on Smart Shuffle";
    }
    private string DeviceQuery(char separator = '?') => _config.Get().Controls.SpotifyDevice is { Length: > 0 } id ? separator + "device_id=" + Uri.EscapeDataString(id) : "";
    public void Dispose() { _http.Dispose(); _tokenGate.Dispose(); _readGate.Dispose(); }
}
