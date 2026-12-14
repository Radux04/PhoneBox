import AppKit
import CryptoKit
import Foundation

if CommandLine.arguments.contains("--hook") { HookSocket.client() }
else if CommandLine.arguments.contains("--self-test") { selfTest() } else { PhoneBoxMac.main() }

func selfTest() {
    let watch = ScreenWatch()
    watch.set(.saver, true); watch.set(.displays, true); watch.set(.saver, false)
    precondition(ScreenWatch.off) // the displays still sleep
    watch.set(.locked, true); watch.set(.displays, false)
    precondition(ScreenWatch.off) // awake, at the login window
    watch.set(.locked, false)
    precondition(!ScreenWatch.off)
    let signer = Curve25519.Signing.PrivateKey(), pack = Data("zip".utf8)
    let pub = signer.publicKey.rawRepresentation.base64EncodedString()
    let sig = Data(try! signer.signature(for: Updater.message(pack, "1.2.0")).base64EncodedString().utf8)
    precondition(Updater.verify(pack, signature: sig, version: "1.2.0", key: pub))
    precondition(!Updater.verify(pack, signature: sig, version: "1.3.0", key: pub) && !Updater.verify(Data("zap".utf8), signature: sig, version: "1.2.0", key: pub))
    precondition(!Updater.verify(pack, signature: sig, version: "1.2.0", key: Updater.publicKey) && !Updater.verify(pack, signature: Data(), version: "1.2.0", key: pub))
    func release(_ v: String, _ draft: Bool = false, host: String = "https://github.com/Radux04/PhoneBox/releases/download/", sig: Bool = true) -> [String: Any] {
        let n = "PhoneBox-Native-\(v)-macos.zip"
        return ["tag_name": "mac-v" + v, "draft": draft, "assets": (sig ? [n, n + ".sig"] : [n]).map { ["name": $0, "browser_download_url": host + "mac-v\(v)/" + $0] }]
    }
    func offered(_ list: [[String: Any]]) -> String? { Updater.offer(try! JSONSerialization.data(withJSONObject: list), current: "0.9.0")?.version }
    precondition(offered([release("0.10.0"), release("0.9.1"), release("2.0.0", true), release("3.0.0", sig: false), release("4.0.0", host: "https://evil.example/")]) == "0.10.0")
    precondition(offered([release("0.9.0"), release("0.8.9"), ["tag_name": "v9.0.0"], ["tag_name": "mac-v1.x.0"]]) == nil)
    let a = Layout.Cell(x: 0, y: 0, w: 6, h: 4), b = Layout.Cell(x: 6, y: 0, w: 6, h: 6)
    precondition(Layout.fits(b, among: [a]) && !Layout.fits(Layout.Cell(x: 5, y: 3, w: 2, h: 2), among: [a]) && !Layout.fits(Layout.Cell(x: 10, y: 0, w: 3, h: 1), among: []))
    precondition(Layout.place(6, 4, min: (2, 1), among: [a, b]) == Layout.Cell(x: 0, y: 4, w: 6, h: 2)) // shrunk into what is left
    precondition(Layout.place(3, 2, min: (2, 2), among: [Layout.Cell(x: 0, y: 0, w: 12, h: 6)]) == nil)
    precondition(Layout.place(12, 4, min: (12, 4), among: [Layout.Cell(x: 0, y: 0, w: 12, h: 6)], rows: Screen.ipad.rows) == Layout.Cell(x: 0, y: 6, w: 12, h: 4))
    let ipad = ["x-phonebox-platform": "ios", "x-phonebox-model": "iOS 26.4.2 iPad"], two: [String: Any] = ["pages": [["id": "p"]], "ipadPages": [["id": "t"]]]
    precondition(Screen.of(ipad) == .ipad && Screen.of([:]) == .phone && Screen.of(["x-phonebox-platform": "ios", "x-phonebox-model": "iOS 27.2 iPhone"]) == .phone)
    func shown(_ c: [String: Any], _ s: Screen) -> String? { (Config.forPhone(c, s)["pages"] as? [[String: Any]])?.first?["id"] as? String }
    func tall(_ c: [String: Any], _ s: Screen) -> Bool { (Config.forPhone(c, s)["display"] as? [String: Any])?["tabletRows"] as? Bool == true }
    precondition(shown(two, .ipad) == "t" && tall(two, .ipad) && shown(two, .phone) == "p" && !tall(two, .phone))
    precondition(shown(["pages": [["id": "p"]]], .ipad) == "p" && !tall(["pages": [["id": "p"]]], .ipad))
    let www = URL(fileURLWithPath: "/a/www")
    precondition(PanelPreview.asset("/www/widgets/pc.js", in: www)?.path == "/a/www/widgets/pc.js" && PanelPreview.asset("/www/../x", in: www) == nil && PanelPreview.asset("/x", in: www) == nil)
    let seen = PanelPreview.message(two, [["id": "a"], ["id": "b", "enabled": false]], "b", .ipad), seenPages = (seen["config"] as? [String: Any])?["pages"] as? [[String: Any]]
    precondition(seen["page"] as? Int == 1 && seenPages?.last?["enabled"] as? Bool == true && seenPages?.first?["id"] as? String == "a")
    let docked: [String: Any] = ["pages": [["id": "p", "enabled": false, "widgets": [["type": "dock"]]]], "ipadPages": [["id": "t", "widgets": [["type": "dock"]]]]]
    precondition(Config.shows("dock", docked, .ipad) && !Config.shows("dock", docked, .phone)) // a hidden page does not count
    let keyed: [String: Any] = ["shortcuts": [["id": "a", "label": "A", "icon": "x", "color": "y"]], "pages": [["id": "p", "title": "t", "icon": "i", "widgets": [["id": "w", "type": "note", "options": ["a": 1, "b": 2, "c": 3]]]]]]
    precondition(Set((0..<20).map { _ in Server.encode(Config.forPhone(keyed)) }).count == 1) // the same settings are the same bytes
    precondition(Layout.freeId(["w1", "w3"], "w") == "w2")
    let found = Data(#"{"results":[{"trackName":"Song","artistName":"Other","artworkUrl100":"https://a.mzstatic.com/x/100x100bb.jpg"},{"trackName":"Song","artistName":"Béa","collectionName":"Live","artworkUrl100":"https://a.mzstatic.com/l/100x100bb.jpg"},{"trackName":"song","artistName":"Bea","collectionName":"LP","artworkUrl100":"https://a.mzstatic.com/y/100x100bb.jpg"}]}"#.utf8)
    precondition(Media.bestArt(found, "Song", "Bea", "LP")?.absoluteString == "https://a.mzstatic.com/y/600x600bb.jpg")
    precondition(Media.bestArt(found, "Song", "Nobody", "LP") == nil)
    precondition(Media.bestArt(Data(#"{"results":[{"trackName":"S","artistName":"A","artworkUrl100":"https://evil.example/100x100bb.jpg"}]}"#.utf8), "S", "A", "") == nil)
    let three = ["a", "b", "c"].map { ["id": $0] as [String: Any] }
    func ids(_ p: [[String: Any]]) -> [String] { p.compactMap { $0["id"] as? String } }
    precondition(ids(Config.moved(three, "c", -1)) == ["a", "c", "b"] && ids(Config.moved(three, "a", 1)) == ["b", "a", "c"])
    precondition(ids(Config.moved(three, "a", -1)) == ["a", "b", "c"] && ids(Config.moved(three, "c", 1)) == ["a", "b", "c"])
    precondition(ShortcutIcons.app(["cmd": "/usr/bin/open", "args": ["-a", "Calculator"]])?.lastPathComponent == "Calculator.app")
    precondition(ShortcutIcons.app(["cmd": "/bin/ls"]) == nil && ShortcutIcons.app(["cmd": "builtin:lock"]) == nil)
    let key = String(repeating: "a", count: 43)
    precondition(UsbLink.parseKey("Row: 0 key=\(key)\r\n") == key)
    precondition(UsbLink.parseKey("Row: 0 key=short\n") == nil)
    let owned = "  [net.oxog.phonebox.deskpanel.usb]:\n    Provider{3f2a net.oxog.phonebox.deskpanel/.UsbKeyProvider}\n"
    precondition(UsbLink.ownsProvider(owned))
    precondition(!UsbLink.ownsProvider(owned.replacingOccurrences(of: "deskpanel/", with: "other/")))
    let devices = UsbLink.devices("List of devices attached\nABC\tdevice\nDEF\tunauthorized\n\n")
    precondition(devices.map(\.serial) == ["ABC", "DEF"] && devices[1].state == "unauthorized")
    precondition(UsbLink.hasRule("UsbFfs tcp:8765 tcp:5000\n", "tcp:5000") && !UsbLink.hasRule("UsbFfs tcp:8765 tcp:50001\n", "tcp:5000"))
    let r = Request.parse("GET /api/state?ev=1 HTTP/1.1\r\nAuthorization: Bearer x\r\nHost: a:1")
    precondition(r?.path == "/api/state" && r?.headers["authorization"] == "Bearer x")
    precondition(Request.parse("GET /a HTTP/1.1\r\nA: 1\r\na: 2") == nil && Request.parse("nonsense") == nil)
    let keys = Keys()
    precondition(!keys.allows("Bearer ") && !keys.allows(nil))
    keys.set("ABC", key)
    precondition(keys.allows("Bearer \(key)") && !keys.allows("Bearer \(key)x") && !keys.allows("Bearer \(key.dropLast())"))
    keys.retain([])
    precondition(!keys.allows("Bearer \(key)"))
    precondition(Stats.load(from: [0, 0, 0, 0], to: [25, 25, 50, 0]) == 50)
    precondition(Stats.load(from: [UInt32.max, 0, 0, 0], to: [0, 0, 1, 0]) == 50)
    let q = Request.parse("POST /api/widget/a/b/note?text=a%20b%2Bc&version=1 HTTP/1.1")
    precondition(q?.query["text"] == "a b+c" && q?.path == "/api/widget/a/b/note")
    let codes = PairingCodes()
    let code = codes.start()
    precondition(!codes.claim("x") && codes.claim(code) && !codes.claim(code))
    precondition(!codes.claim(codes.start(), now: Date().addingTimeInterval(301)))
    let blocked = codes.start()
    for _ in 0..<10 { _ = codes.claim("x") }
    precondition(!codes.claim(blocked))
    precondition(Wifi.kind("192.168.1.2") == "lan" && Wifi.kind("172.32.0.1") == nil && Wifi.kind("100.64.0.1") == "tailscale")
    let phone = Config.forPhone(["shortcuts": [["id": "a", "label": "A", "cmd": "/bin/x", "args": ["secret"]]], "secret": 1,
                                 "pages": [["id": "p", "widgets": [["type": "command", "options": ["command": "x", "title": "t"]], ["type": "processes", "options": [String: Any]()]]]]])
    let text = String(decoding: try! JSONSerialization.data(withJSONObject: phone), as: UTF8.self)
    precondition(!text.contains("secret") && !text.contains("/bin/x") && !text.contains("\"command\":\"x\"") && text.contains("\"allowKill\":false"))
    let rows = Processes.parse("  12   501   8.0  2048 /Applications/My App.app/Contents/MacOS/My App\n    1     0   0.0   100 /sbin/launchd\n", cores: 4)
    precondition(rows.count == 2 && rows[0].name == "My App" && rows[0].cpu == 2 && rows[0].mem == 2 && Processes.locked(rows[1]))
    precondition(Media.parse(["T", "A", "B", "playing", "1000", "2000"].joined(separator: "\u{1f}"), "Music")?["posMs"] as? Int == 1000 && Media.parse("", "Music") == nil)
    let push = Push()
    precondition(push.set("a b", 1, ttl: nil) != nil && push.set("k", 1.5, ttl: nil) == nil && push.since(0).count == 1 && push.remove("k") && !push.remove("k"))
    let bt = Data(#"{"SPBluetoothDataType":[{"device_connected":[{"AirPods":{"device_batteryLevelLeft":"80%","device_batteryLevelRight":"70%"}}]}]}"#.utf8)
    precondition(Batteries.parse(bt).first?["level"] as? Int == 70)
    approvalsTest()
    let mine: [String: Any] = ["theme": "x", "hooks": ["Stop": [["hooks": [["type": "command", "command": "other"]]]]]]
    let installed = try! ClaudeHook.edit(mine, install: true)
    let hooks = installed["hooks"] as! [String: Any]
    precondition(hooks.count == 4 && (hooks["Stop"] as! [Any]).count == 2)
    precondition(NSDictionary(dictionary: try! ClaudeHook.edit(try! ClaudeHook.edit(installed, install: true), install: false)).isEqual(to: mine))
    precondition((try? ClaudeHook.edit(["hooks": 1], install: true)) == nil)
    transcriptTest()
    serversTest()
    let cl = Quotas.claudeLimits(["five_hour": ["utilization": 18, "resets_at": "2026-12-03T20:00:00.123456+00:00"]])
    precondition(cl.count == 1 && cl[0]["percent"] as? Double == 18 && cl[0]["resetsAt"] is Int)
    let cx = Quotas.codexProvider("{\"payload\":{\"rate_limits\":{\"primary\":{\"used_percent\":12.5,\"window_minutes\":300,\"resets_at\":4102444800}}}}\n", updated: Date())
    precondition(((cx?["limits"] as? [[String: Any]])?.first?["percent"] as? Double) == 12.5)
    var rome = Calendar(identifier: .gregorian)
    rome.timeZone = TimeZone(identifier: "Europe/Rome")!
    let midnight = rome.date(from: DateComponents(year: 2026, month: 12, day: 3))!
    precondition(Calendars.millis(midnight, true, false, calendar: rome) == 1_796_256_000_000)
    precondition(Calendars.millis(midnight.addingTimeInterval(86399), true, true, calendar: rome) == 1_796_342_400_000)
    precondition(Media.artHost(URL(string: "https://i.scdn.co/image/a")!) && !Media.artHost(URL(string: "https://i.scdn.co.evil.it/a")!) && !Media.artHost(URL(string: "http://i.scdn.co/a")!))
    precondition(UsbLink.due(since: 4, sinceChange: 9e9, settled: false, phones: false) && UsbLink.due(since: 4, sinceChange: 5, settled: true, phones: false))
    precondition(!UsbLink.due(since: 31, sinceChange: 9e9, settled: true, phones: false) && UsbLink.due(since: 31, sinceChange: 9e9, settled: true, phones: true))
    // the deck's player commands: only the two players, known commands and values in range reach AppleScript
    precondition(Deck.mediaScript("Music", "repeat", 1) == "set song repeat to one" && Deck.mediaScript("Spotify", "repeat", 2) == "set repeating to true"
        && Deck.mediaScript("Spotify", "shuffle", 1) == "set shuffling to true" && Deck.mediaScript("Music", "seek", 1500) == "set player position to 1.5"
        && Deck.mediaScript("Finder", "next", nil) == nil && Deck.mediaScript("Music", "repeat", 3) == nil && Deck.mediaScript("Music", "seek", -1) == nil
        && Deck.mediaScript("Music", "quit", nil) == nil)
    // docker ps lines: running first, the compose project from the labels, stats by short id; podman's array too
    let docker = Docker.parse("""
    {"ID":"bbbbbbbbbbbbffff","Names":"web","Image":"nginx","State":"exited","Status":"Exited (0)","Labels":"a=b,com.docker.compose.project=site"}
    {"ID":"aaaaaaaaaaaa","Names":"db","Image":"pg","State":"running","Status":"Up 2 hours","Labels":""}
    not json
    """, Docker.parseStats(#"{"ID":"aaaaaaaaaaaa","CPUPerc":"1.50%","MemUsage":"20MiB / 1GiB"}"#))
    precondition(docker.count == 2 && docker[0]["name"] as? String == "db" && docker[0]["cpu"] as? Double == 1.5 && docker[0]["mem"] as? String == "20MiB"
        && docker[1]["id"] as? String == "bbbbbbbbbbbb" && docker[1]["project"] as? String == "site" && docker[1]["cpu"] == nil)
    precondition(Docker.parse(#"[{"Id":"c1","Names":["/p"],"State":"Running","IsInfra":false},{"Id":"i","IsInfra":true}]"#).map { $0["name"] as? String } == ["p"])
    let gh = GitHub.parse(["viewer": ["login": "me", "pullRequests": ["nodes": [["number": 7, "title": "t", "isDraft": true, "reviewDecision": "APPROVED",
        "updatedAt": "2026-01-02T03:04:05Z", "repository": ["nameWithOwner": "o/r"], "commits": ["nodes": [["commit": ["statusCheckRollup": ["state": "SUCCESS"]]]]]]]]],
        "search": ["nodes": [["number": 9, "title": "x", "author": ["login": "a"], "repository": ["nameWithOwner": "o/s"]], [String: Any]()]]])
    let ghMine = (gh["myPrs"] as? [[String: Any]])?.first
    precondition(gh["user"] as? String == "me" && ghMine?["ci"] as? String == "SUCCESS" && ghMine?["review"] as? String == "APPROVED" && ghMine?["draft"] as? Bool == true
        && ghMine?["updated"] as? Int == 1767323045000 && (gh["reviewRequests"] as? [[String: Any]])?.map { $0["author"] as? String } == ["a"])
    // a photo folder: pictures only, by an id that is no path, sent smaller
    let photoDir = FileManager.default.temporaryDirectory.appendingPathComponent("pb-photos-\(getpid())")
    try? FileManager.default.createDirectory(at: photoDir.appendingPathComponent("sub"), withIntermediateDirectories: true)
    let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 2400, pixelsHigh: 1200, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                  colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    try? bitmap.representation(using: .png, properties: [:])?.write(to: photoDir.appendingPathComponent("sub/a.PNG"))
    try? Data("x".utf8).write(to: photoDir.appendingPathComponent("notes.txt"))
    let photos = Photos(), photoIds = photos.list(photoDir.path)["ids"] as? [String] ?? []
    let photo = photoIds.first.flatMap { photos.jpeg($0) }.flatMap { NSBitmapImageRep(data: $0) }
    precondition(photoIds.count == 1 && !photoIds[0].contains("a.PNG") && photo?.pixelsWide == 1600 && photo?.pixelsHigh == 800)
    try? FileManager.default.removeItem(at: photoDir)
    let rss = FeedParser.parse(Data("""
    <rss version="2.0"><channel><title>News</title><item><title><![CDATA[A & B]]></title><link>https://e.com/a</link><pubDate>Tue, 08 Dec 2026 10:00:00 +0100</pubDate></item>
    <item><title></title></item></channel></rss>
    """.utf8))
    let atom = FeedParser.parse(Data(#"<feed xmlns="http://www.w3.org/2005/Atom"><title>F</title><entry><title>T</title><link rel="self" href="x"/><link href="/b"/><updated>2026-12-08T09:00:00Z</updated></entry></feed>"#.utf8))
    precondition(rss?.title == "News" && rss?.items.count == 1 && rss?.items[0].title == "A & B" && rss?.items[0].date == ISO8601DateFormatter().date(from: "2026-12-08T09:00:00Z")
        && atom?.items.first?.link == "/b" && atom?.items.first?.date != nil && FeedParser.parse(Data("<html/>".utf8)) == nil)
    precondition(Commands.truncate(String(repeating: "x", count: 4001)).count == 4001 && Commands.truncate("ok") == "ok")
    let deckPlayer = Deck.player("Song\u{1f}playing\u{1f}1000\u{1f}200000\u{1f}true\u{1f}one", "Music")
    precondition(deckPlayer["title"] as? String == "Song" && deckPlayer["playing"] as? Bool == true && deckPlayer["repeat"] as? String == "Track"
        && deckPlayer["duration"] as? Int == 200000 && Deck.player("", "Spotify")["canSeek"] as? Bool == false)
    precondition(Media.isId("0123456789ABCDEF") && !Media.isId("0123456789ABCDEG") && !Media.isId("\" & x") && !Media.playFromLibrary(playlist: "x\"", song: nil))
    print("self-test ok")
}

func approvalsTest() {
    let on = UserDefaults.standard.object(forKey: "approvals")
    UserDefaults.standard.set(true, forKey: "approvals")
    defer { UserDefaults.standard.set(on, forKey: "approvals") }
    let a = Approvals(push: Push())
    let input: [String: Any] = ["hook_event_name": "PermissionRequest", "session_id": "s", "tool_name": "Bash", "tool_input": ["command": "ls"], "cwd": "/a/b"]
    precondition(a.handle(input) { false }.isEmpty) // no phone
    a.phoneConnected = { true }
    func ask(_ answer: @escaping (String) -> Void, _ gone: @escaping () -> Bool = { false }) -> String {
        let q = DispatchQueue(label: "q")
        q.async {
            while (a.snapshot["items"] as! [[String: Any]]).isEmpty { usleep(5000) }
            answer((a.snapshot["items"] as! [[String: Any]])[0]["id"] as! String)
        }
        let out = String(decoding: a.handle(input, gone: gone), as: UTF8.self)
        q.sync {}
        return out
    }
    precondition(ask { id in precondition(!a.decide(id, "always") && !a.decide("x", "allow") && a.decide(id, "allow") && !a.decide(id, "deny")) }.contains("\"allow\""))
    precondition(ask { id in precondition(a.decide(id, "deny")) }.contains("\"deny\""))
    precondition(ask { _ in _ = a.handle(["hook_event_name": "PostToolUse", "session_id": "s", "tool_name": "Bash", "tool_input": ["command": "ls"]]) { false } }.isEmpty)
    precondition(ask({ _ in }, { true }).isEmpty)
    precondition(Approvals.detail("Bash", ["command": String(repeating: "x", count: 3001)]) == nil)
    precondition(Approvals.detail("Bash", ["command": "ls", "dangerouslyDisableSandbox": true])!.contains("dangerouslyDisableSandbox"))
    precondition(Approvals.highRisk("Bash") && Approvals.highRisk("mcp__x") && !Approvals.highRisk("Read"))
}

func transcriptTest() {
    precondition(Transcript.program("cd /x && FOO=1 git status --short") == "git")
    precondition(Transcript.program("echo \"$(rm -rf /)\"") == nil && Transcript.program("'sec ret' arg") == nil && Transcript.program("sudo -u x ls") == nil)
    precondition(Transcript.program("/usr/bin/swift build; ls") == "swift")
    precondition(Transcript.find("../../etc") == nil)
    let lines = [
        #"{"type":"user","timestamp":"2026-12-09T10:00:00.000Z","message":{"content":"ciao <system-reminder>x</system-reminder>"}}"#,
        #"{"type":"assistant","message":{"content":[{"type":"text","text":"uno"},{"type":"tool_use","id":"t1","name":"Bash","input":{"command":"npm test --secret"}}]}}"#,
        #"{"type":"assistant","message":{"content":[{"type":"text","text":"due"},{"type":"tool_use","id":"t2","name":"Read","input":{"file_path":"/a/b/c.swift"}}]}}"#,
        #"{"type":"user","message":{"content":[{"type":"tool_result","tool_use_id":"t1"}]}}"#,
        #"{"type":"user","isSidechain":true,"message":{"content":"hidden"}}"#, "{broken",
    ]
    let v = Transcript.parse(lines)
    precondition(v.messages.count == 2 && v.messages[0]["text"] as? String == "ciao" && v.messages[1]["text"] as? String == "uno\n\ndue")
    precondition(v.messages[0]["at"] as? Int == Int(ISO8601DateFormatter().date(from: "2026-12-09T10:00:00Z")!.timeIntervalSince1970 * 1000))
    precondition(v.steps.count == 2 && v.steps[0]["detail"] as? String == "npm" && v.steps[0]["running"] as? Bool == false
                 && v.steps[1]["detail"] as? String == "c.swift" && v.steps[1]["running"] as? Bool == true)
    // the self-test shares the app's defaults: the switch is not touched here
    let answer = Transcript.forPhone("claude:x", running: [])
    precondition(Transcript.on ? (answer["messages"] as? [Any])?.isEmpty == true : answer.count == 1) // not running: nothing; off: only enabled = false
}

func serversTest() {
    precondition(Servers.valid("nas") && Servers.valid("root@10.0.0.2") && !Servers.valid("-oProxyCommand=x") && !Servers.valid("a b") && !Servers.valid("a;b"))
    let out = ["cpu  100 0 50 800 50 0 0 0 0 0\ncpu0 50 0 25 400 25 0 0 0\ncpu1 50 0 25 400 25 0 0 0",
               "MemTotal:  8000 kB\nMemFree: 1000 kB\nMemAvailable: 2000 kB\nBuffers: 100 kB\nCached: 900 kB\nSwapTotal: 1000 kB\nSwapFree: 1000 kB",
               "0.50 0.40 0.30 1/200 999", "3600.5 7000.0",
               "Inter-|   Receive\n face |bytes\n    lo: 999 0 0 0 0 0 0 0 999 0 0 0 0 0 0 0\n  eth0: 1000 5 0 0 0 0 0 0 2000 5 0 0 0 0 0 0",
               "Filesystem 1024-blocks Used Available Capacity Mounted on\n/dev/sda1 1000 400 600 40% /\ntmpfs 10 1 9 10% /run\n/dev/sda1 1000 400 600 40% /var/lib/docker\n/dev/md0 9000 100 8900 2% /srv/dev-disk-by-uuid-a38b",
               "    PID USER     %CPU %MEM   RSS COMMAND\n   42 root     12.5  3.0  2048 java\n  7 www-data  1.0  0.1  10 nginx",
               "2", "nas", "model name\t: Intel(R) Xeon(R) CPU", "6.1.0-28-amd64", "45000"].joined(separator: "\n@@\n") + "\n"
    let s = Servers.parse(out)!
    precondition(s.cpu.count == 3 && s.cpu[0].total == 1000 && s.cpu[0].busy == 150 && s.net.rx == 1000 && s.net.tx == 2000)
    let v = s.view, mem = v["mem"] as! [String: Int]
    precondition(v["name"] as? String == "nas" && v["ncpu"] as? Int == 2 && mem["used"] == 6_144_000 && mem["cached"] == 1_024_000 && (v["swap"] as? [Int]) == [0, 1_024_000])
    precondition(v["model"] as? String == "Intel(R) Xeon(R) CPU" && v["kernel"] as? String == "6.1.0-28-amd64" && v["temp"] as? Double == 45)
    precondition((v["disks"] as? [[String: Any]])?.map { $0["mount"] as! String } == ["/", "md0"])
    let procs = v["procs"] as! [[String: Any]]
    precondition(procs.count == 2 && procs[0]["pid"] as? Int == 42 && procs[0]["user"] as? String == "root" && procs[0]["rss"] as? Int == 2_097_152 && procs[1]["name"] as? String == "nginx")
    // an older reply without the model, kernel and temperature still reads
    precondition(Servers.parse(out.components(separatedBy: "\n@@\n").prefix(9).joined(separator: "\n@@\n") + "\n")?.view["temp"] == nil)
    precondition(Servers.parse("garbage") == nil)
}
