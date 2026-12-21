import AppKit
import CryptoKit
import ImageIO

/// The Control Deck widgets' side on a Mac (/api/controls/state and /api/controls/command/<kind>), in the shape the .NET
/// agent answers: Music and Spotify as players (position, shuffle, repeat, a sleep timer), lock and display off, sleep,
/// restart and shut down behind a held button, and the shortcuts for the app dock. Main thread, except where it says.
final class Deck {
    private var cache: (at: Date, players: [[String: Any]])?
    private var sleep: [String: Double] = [:] // player → when it pauses, in ms since 1970
    private var armed: [String: (action: String, at: Date)] = [:] // power confirmations
    private var talk: [String: (device: String, started: Date, until: Date)] = [:] // push to talk: the microphones held open
    private var talkWasMuted: [String: Bool] = [:] // each held microphone's mute before the first hold
    private var panicMics: Set<String> = [] // the microphones panic muted, for "Unmute microphones"
    private static let powers = ["sleep", "restart", "shutdown"]
    static var allowPower: Bool { UserDefaults.standard.bool(forKey: "allowPower") }

    func state() -> [String: Any] {
        let running = NSWorkspace.shared.runningApplications.compactMap(\.bundleURL)
        let shortcuts = Config.shortcuts().compactMap { s -> [String: Any]? in
            guard let id = s["id"] as? String, let cmd = s["cmd"] as? String else { return nil }
            var item: [String: Any] = ["id": id, "name": s["label"] as? String ?? id, "kind": cmd.hasPrefix("builtin:") ? "shortcut" : "app", "available": true]
            if let app = ShortcutIcons.app(s), running.contains(app) { item["state"] = "Running" }
            return item
        }
        return ["platform": "macos", "audio": ["available": true, "devices": Devices.list(), "sessions": [Any]()], "media": players(), "monitors": Displays.list(), "powerPlans": [Any](), "midi": [Any](), "actions": [Any](),
                "shortcuts": shortcuts, "profiles": [Any](), "allowListening": false, "allowPower": Self.allowPower, "ducking": false,
                "micsToUnmute": panicMics.count, "sleep": sleep.map { ["id": $0.key, "at": $0.value] }]
    }

    /// Answers with the .NET agent's DeckResult: ok, and an error or a lease.
    func command(_ kind: String, _ q: [String: String], _ done: @escaping ([String: Any]) -> Void) {
        let id = q["id"] ?? "", value = q["value"].flatMap { Int($0) }
        func answer(_ ok: Bool, _ error: String = "This control is unavailable on the selected device") { done(ok ? ["ok": true] : ["ok": false, "error": error]) }
        switch kind {
        case "media":
            guard let body = Self.mediaScript(id, q["op"] ?? "", value) else { return answer(false) }
            var error: NSDictionary?
            NSAppleScript(source: "with timeout of 2 seconds\ntell application \"\(id)\"\n\(body)\nend tell\nend timeout")?.executeAndReturnError(&error)
            cache = nil
            answer(error == nil)
        case "sleep":
            guard Media.running().contains(where: { $0.name == id }), let value, (0...720).contains(value) else { return answer(false) }
            guard value > 0 else { sleep[id] = nil; return answer(true) }
            let at = (Date().timeIntervalSince1970 + Double(value * 60)) * 1000
            sleep[id] = at
            // shortcut: pauses at the end, with no fade over the last 30 s as on Windows; fade with "sound volume" if missed
            DispatchQueue.main.asyncAfter(deadline: .now() + .seconds(value * 60)) { [weak self] in
                guard let self, self.sleep[id] == at else { return }
                self.sleep[id] = nil
                _ = Media.script(id, "pause")
            }
            answer(true)
        case "lock", "monitor-off": answer(Shortcuts.builtin(kind) == true)
        case "device":
            if let muted = q["muted"] { return answer(Devices.setMuted(id, muted == "true")) }
            guard q["op"] == nil || q["op"] == "", let value else { return answer(false) } // no left and right channels here
            answer(Devices.setVolume(id, value))
        case "default": answer(Devices.makeDefault(id))
        case "brightness": answer(value.map { Displays.set(id, $0) } ?? false)
        case "panic":
            // every output and microphone that can be muted; the microphones are remembered for "Unmute microphones"
            var ok = true
            for d in Devices.list() where d["muted"] as? Bool == false {
                let did = d["id"] as! String
                if Devices.setMuted(did, true) { if d["direction"] as? String == "input" { panicMics.insert(did) } } else if d["canControl"] as? Bool == true { ok = false }
            }
            answer(ok)
        case "mics-on":
            panicMics = panicMics.filter { !Devices.setMuted($0, false) }
            answer(panicMics.isEmpty)
        case "ptt":
            var lease: String?
            let ok = pushToTalk(id, q["op"] ?? "", q["lease"]) { lease = $0 }
            if ok, let lease { done(["ok": true, "lease": lease]) } else { answer(ok, "No microphone is available") }
        case "power-arm":
            guard Self.allowPower, Self.powers.contains(id) else { return answer(false, "Enable power controls in desktop settings") }
            armed = armed.filter { Date().timeIntervalSince($0.value.at) <= 6 }
            guard armed.count < 64 else { return answer(false) }
            let lease = UUID().uuidString
            armed[lease] = (id, Date())
            done(["ok": true, "lease": lease])
        case "power":
            guard Self.allowPower, let lease = q["lease"], let a = armed.removeValue(forKey: lease), a.action == id,
                  (1.5...6).contains(Date().timeIntervalSince(a.at)) else { return answer(false, "Hold the power button to confirm") }
            DispatchQueue.global().async { answer(Self.power(id)) }
        case "action":
            guard id.hasPrefix("shortcut:"), let s = Config.shortcuts().first(where: { $0["id"] as? String == String(id.dropFirst(9)) }) else {
                return answer(false, "Choose a configured control in desktop settings")
            }
            // the app dock brings a running app forward instead of asking it for a new window
            if q["op"] == "focus", let url = ShortcutIcons.app(s), let app = NSWorkspace.shared.runningApplications.first(where: { $0.bundleURL == url }) {
                return answer(app.activate())
            }
            DispatchQueue.global().async { let error = Shortcuts.execute(String(id.dropFirst(9))); answer(error == nil, error ?? "") }
        default: answer(false, "Unknown control action")
        }
    }

    /// Push to talk: "begin" unmutes the microphone for a lease of 3 s, "renew" extends it (60 s at most), "end" or the
    /// lease running out puts back the mute it had. False when it failed; a new lease goes to `lease` instead.
    private func pushToTalk(_ device: String, _ op: String, _ id: String?, lease: (String) -> Void) -> Bool {
        sweep()
        switch op {
        case "begin":
            guard device.hasPrefix("in:"), talk.count < 32 else { return false }
            if talkWasMuted[device] == nil { guard let muted = Devices.muted(device) else { return false }; talkWasMuted[device] = muted }
            guard Devices.setMuted(device, false) else { restore(device); return false }
            let new = UUID().uuidString
            talk[new] = (device, Date(), Date().addingTimeInterval(3))
            DispatchQueue.main.asyncAfter(deadline: .now() + 3.2) { self.sweep() }
            lease(new)
            return true
        case "renew":
            guard let id, let held = talk[id], Date().timeIntervalSince(held.started) < 60 else { return false }
            talk[id]?.until = min(Date().addingTimeInterval(3), held.started.addingTimeInterval(60))
            DispatchQueue.main.asyncAfter(deadline: .now() + 3.2) { self.sweep() }
            return true
        case "end":
            guard let id, let held = talk.removeValue(forKey: id) else { return false }
            restore(held.device)
            return true
        default: return false
        }
    }
    private func sweep() {
        for (id, held) in talk where held.until <= Date() { talk[id] = nil; restore(held.device) }
    }
    /// The microphone's own mute again, once no hold has it open.
    private func restore(_ device: String) {
        guard !talk.values.contains(where: { $0.device == device }), let muted = talkWasMuted[device] else { return }
        if Devices.setMuted(device, muted) { talkWasMuted[device] = nil }
    }

    /// The AppleScript for a player's command; nil for an unknown player, command or value.
    static func mediaScript(_ app: String, _ op: String, _ value: Int?) -> String? {
        guard ["Music", "Spotify"].contains(app) else { return nil }
        let music = app == "Music"
        switch (op, value) {
        case ("playpause", _): return "playpause"
        case ("next", _): return "next track"
        case ("prev", _): return "previous track"
        case ("seek", let v?) where v >= 0: return "set player position to \(Double(v) / 1000)"
        case ("shuffle", let v?) where v == 0 || v == 1: return "set \(music ? "shuffle enabled" : "shuffling") to \(v == 1)"
        case ("repeat", let v?) where (0...2).contains(v): return music ? "set song repeat to \(["off", "one", "all"][v])" : "set repeating to \(v != 0)"
        default: return nil
        }
    }

    /// Music and Spotify while open, read at most once a second: what the media widgets of the deck show.
    private func players() -> [[String: Any]] {
        if let cache, Date().timeIntervalSince(cache.at) < 1 { return cache.players }
        let sep = "(character id 31)"
        let list = Media.running().map { app -> [String: Any] in
            let music = app.name == "Music"
            // Spotify gives the length in milliseconds, Music in seconds; Spotify repeats only the whole list
            let out = Media.script(app.name, "if player state is stopped then return \"\"\nset t to current track\nreturn (name of t) & \(sep) & (player state as text) & \(sep) & ((player position * 1000) as integer) & \(sep) & (((duration of t) \(music ? "* 1000" : "* 1")) as integer) & \(sep) & (\(music ? "shuffle enabled" : "shuffling") as text) & \(sep) & (\(music ? "song repeat" : "repeating") as text)")
            return Self.player(out ?? "", app.name)
        }
        cache = (Date(), list)
        return list
    }

    static func player(_ out: String, _ app: String) -> [String: Any] {
        let f = out.components(separatedBy: "\u{1f}")
        guard f.count == 6 else {
            return ["id": app, "name": app, "title": "", "playing": false, "position": 0, "duration": 0, "canSeek": false, "canShuffle": false,
                    "canRepeat": false, "shuffle": false, "repeat": "None"]
        }
        let repeatMode = ["one": "Track", "all": "List", "true": "List"][f[5]] ?? "None"
        return ["id": app, "name": app, "title": f[0], "playing": f[1] == "playing", "position": Int(f[2]) ?? 0, "duration": Int(f[3]) ?? 0,
                "canSeek": true, "canShuffle": true, "canRepeat": true, "shuffle": f[4] == "true", "repeat": repeatMode]
    }

    /// Off the main thread. Restart and shut down go through System Events, which asks for the Automation permission once.
    private static func power(_ action: String) -> Bool {
        switch action {
        case "sleep": return (try? run("/usr/bin/pmset", ["sleepnow"])) != nil
        case "restart", "shutdown":
            return (try? run("/usr/bin/osascript", ["-e", "tell application \"System Events\" to \(action == "restart" ? "restart" : "shut down")"])) != nil
        default: return false
        }
    }
}

/// The Command widget: its shell command (set on this Mac, never sent to the phone) runs at most once per its interval,
/// and only while a phone asks; the phone gets the last output. Thread-safe.
final class Commands {
    private let lock = NSLock()
    private var results: [String: (command: String, at: Date, result: [String: Any])] = [:]
    private var running = Set<String>()
    static let maxOutput = 4000

    /// nil when no enabled page has this Command widget.
    func get(page: String, widget: String, screen: Screen, force: Bool) -> [String: Any]? {
        guard let o = Self.options(page, widget, screen) else { return nil }
        let command = Self.command(o), key = page + "/" + widget
        let interval = min(86400, max(5, (o["interval"] as? NSNumber)?.doubleValue ?? 30))
        lock.lock(); defer { lock.unlock() }
        var kept = results[key].flatMap { $0.command == command ? $0 : nil }
        if kept == nil { results[key] = nil }
        if (force || kept.map { Date().timeIntervalSince($0.at) >= interval } ?? true), !command.isEmpty, running.insert(key).inserted {
            DispatchQueue.global().async {
                let result = Self.run(command)
                self.lock.lock(); defer { self.lock.unlock() }
                self.running.remove(key)
                // a command changed or removed meanwhile does not get this output
                if let now = Self.options(page, widget, screen), Self.command(now) == command { self.results[key] = (command, Date(), result) }
            }
        }
        kept = results[key]
        var out = kept?.result ?? ["output": command.isEmpty ? "(no command)" : "", "at": 0, "ok": true, "durationMs": 0]
        out["running"] = running.contains(key)
        return out
    }

    private static func options(_ page: String, _ widget: String, _ screen: Screen) -> [String: Any]? {
        let p = Config.pages(Config.json() ?? [:], screen).first { $0["id"] as? String == page && $0["enabled"] as? Bool != false }
        let w = (p?["widgets"] as? [[String: Any]])?.first { $0["id"] as? String == widget && $0["type"] as? String == "command" }
        return w.map { $0["options"] as? [String: Any] ?? [:] }
    }
    private static func command(_ o: [String: Any]) -> String {
        let unix = (o["commandUnix"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return unix.isEmpty ? (o["command"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines) : unix
    }

    /// A login shell, so the user's PATH (brew, docker…) is there; 20 s at most.
    private static func run(_ command: String) -> [String: Any] {
        let start = Date(), p = Process(), out = Pipe(), err = Pipe()
        p.executableURL = URL(fileURLWithPath: "/bin/zsh")
        p.arguments = ["-lc", command]
        p.currentDirectoryURL = FileManager.default.homeDirectoryForCurrentUser
        p.standardOutput = out
        p.standardError = err
        p.standardInput = FileHandle.nullDevice
        func done(_ output: String, _ ok: Bool) -> [String: Any] {
            ["output": truncate(output), "at": Int(Date().timeIntervalSince1970 * 1000), "ok": ok, "durationMs": Date().timeIntervalSince(start) * 1000]
        }
        do { try p.run() } catch { return done(error.localizedDescription, false) }
        let killer = DispatchWorkItem { if p.isRunning { p.terminate() } }
        DispatchQueue.global().asyncAfter(deadline: .now() + 20, execute: killer)
        // read both while it runs: a full pipe would stop it; a background child holding the pipe is not waited for
        var o = Data(), e = Data()
        let group = DispatchGroup()
        DispatchQueue.global().async(group: group) { o = out.fileHandleForReading.readDataToEndOfFile() }
        DispatchQueue.global().async(group: group) { e = err.fileHandleForReading.readDataToEndOfFile() }
        p.waitUntilExit()
        killer.cancel()
        if p.terminationReason == .uncaughtSignal && Date().timeIntervalSince(start) >= 20 { return done("timed out after 20 s", false) }
        _ = group.wait(timeout: .now() + 1)
        let text = String(decoding: o.prefix(64 * 1024), as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
        let error = String(decoding: e.prefix(64 * 1024), as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
        return done(text.isEmpty ? error : text, p.terminationStatus == 0)
    }
    static func truncate(_ s: String) -> String { s.count <= maxOutput ? s : String(s.prefix(maxOutput)) + "…" }
}

/// The Docker widget: `docker ps -a` (or Podman) at most every 4 s and `stats` every 15 s, only while a phone asks.
/// Start, stop and restart only when a Docker widget on an enabled page allows it ("control").
final class Docker {
    private let lock = NSLock()
    private var snap: (at: Date, body: [String: Any])?
    private var stats: (at: Date, rows: [String: (cpu: Double, mem: String)]) = (.distantPast, [:])
    private static let cli: String? = ["docker", "podman"].lazy.compactMap { name in
        ["/usr/local/bin", "/opt/homebrew/bin", "/usr/bin", "/Applications/Docker.app/Contents/Resources/bin"].map { $0 + "/" + name }
            .first { FileManager.default.isExecutableFile(atPath: $0) }
    }.first

    /// Off the main thread.
    func snapshot() -> [String: Any] {
        lock.lock(); defer { lock.unlock() }
        if let snap, Date().timeIntervalSince(snap.at) < 4 { return snap.body }
        let now = Int(Date().timeIntervalSince1970 * 1000)
        guard let cli = Self.cli else { return ["available": false, "error": "Docker is not installed (no docker or podman command found)", "containers": [Any](), "updated": now] }
        let format = cli.hasSuffix("podman") ? "json" : "{{json .}}"
        let body: [String: Any]
        do {
            let out = try Self.exec(cli, ["ps", "-a", "--format", format])
            if Date().timeIntervalSince(stats.at) > 15 {
                stats.at = Date() // before the call: a slow stats does not hold every later poll
                if let s = try? Self.exec(cli, ["stats", "--no-stream", "--format", format]) { stats.rows = Self.parseStats(s) }
            }
            body = ["available": true, "containers": Self.parse(out, stats.rows), "updated": now]
        } catch { body = ["available": true, "error": "\(error)", "containers": (snap?.body["containers"] as? [Any]) ?? [], "updated": now] }
        snap = (Date(), body)
        return body
    }

    /// nil when it worked, else the reason.
    func act(_ id: String, _ action: String, allowed: () -> Bool) -> String? {
        guard allowed() else { return "starting and stopping containers is turned off in the widget's settings" }
        guard ["start", "stop", "restart"].contains(action) else { return "unknown action" }
        guard let cli = Self.cli else { return "no docker or podman command found" }
        let known = (snapshot()["containers"] as? [[String: Any]] ?? []).contains { $0["id"] as? String == id }
        guard known else { return "unknown container" }
        lock.lock(); snap = nil; stats.at = .distantPast; lock.unlock()
        do { _ = try Self.exec(cli, [action, id]); return nil } catch { return "docker \(action) failed" }
    }

    /// One JSON object per line (Docker) or one array (Podman).
    private static func objects(_ raw: String) -> [[String: Any]] {
        let t = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if t.hasPrefix("[") { return (try? JSONSerialization.jsonObject(with: Data(t.utf8))) as? [[String: Any]] ?? [] }
        return t.split(separator: "\n").compactMap { (try? JSONSerialization.jsonObject(with: Data($0.utf8))) as? [String: Any] }
    }
    static func parse(_ raw: String, _ stats: [String: (cpu: Double, mem: String)] = [:]) -> [[String: Any]] {
        let list = objects(raw).compactMap { j -> [String: Any]? in
            guard let full = (j["ID"] ?? j["Id"] ?? j["id"]) as? String, !full.isEmpty, j["IsInfra"] as? Bool != true else { return nil }
            let id = String(full.prefix(12))
            let names = j["Names"] as? [String] ?? (j["Names"] as? String).map { [$0] } ?? []
            let labels = (j["Labels"] as? String).map { $0.split(separator: ",").map(String.init) } ?? (j["Labels"] as? [String: String])?.map { "\($0.key)=\($0.value)" } ?? []
            let project = labels.first { $0.hasPrefix("com.docker.compose.project=") || $0.hasPrefix("io.podman.compose.project=") }?.split(separator: "=", maxSplits: 1).last.map(String.init)
            var c: [String: Any] = ["id": id, "name": (names.first ?? id).trimmingCharacters(in: CharacterSet(charactersIn: "/")),
                                    "image": j["Image"] as? String ?? "", "state": (j["State"] as? String ?? "").lowercased(), "status": j["Status"] as? String ?? ""]
            if let project, !project.isEmpty { c["project"] = project }
            if let s = stats[id] { c["cpu"] = s.cpu; if !s.mem.isEmpty { c["mem"] = s.mem } }
            return c
        }
        return list.sorted {
            let a = $0["state"] as? String == "running", b = $1["state"] as? String == "running"
            return a != b ? a : ($0["name"] as! String).localizedCaseInsensitiveCompare($1["name"] as! String) == .orderedAscending
        }
    }
    static func parseStats(_ raw: String) -> [String: (cpu: Double, mem: String)] {
        var out: [String: (cpu: Double, mem: String)] = [:]
        for j in objects(raw) {
            guard let id = (j["ID"] ?? j["id"] ?? j["ContainerID"] ?? j["Container"]) as? String, !id.isEmpty else { continue }
            let cpu = Double(((j["CPUPerc"] ?? j["cpu_percent"]) as? String ?? "").replacingOccurrences(of: "%", with: "").trimmingCharacters(in: .whitespaces)) ?? 0
            let mem = ((j["MemUsage"] ?? j["mem_usage"]) as? String ?? "").split(separator: "/").first.map { $0.trimmingCharacters(in: .whitespaces) } ?? ""
            out[String(id.prefix(12))] = (cpu, mem == "--" || mem == "0B" ? "" : mem)
        }
        return out
    }
    /// The helpers Docker Desktop and Podman call live in Homebrew's folders, which an app started from Finder lacks.
    private static let path: Void = {
        let now = ProcessInfo.processInfo.environment["PATH"] ?? "/usr/bin:/bin:/usr/sbin:/sbin"
        if !now.contains("/opt/homebrew/bin") { setenv("PATH", now + ":/opt/homebrew/bin:/usr/local/bin", 1) } // once, before any child
    }()
    private static func exec(_ cli: String, _ args: [String]) throws -> String {
        _ = path
        return try run(cli, args, timeout: 20)
    }
}

/// The GitHub widget: pull requests and notifications through the GitHub CLI (gh) and its own sign-in, every 3 minutes,
/// only while a GitHub widget is on a page. Never blocks: the work feed gets the last reading.
enum GitHub {
    private static let lock = NSLock()
    nonisolated(unsafe) private static var last: [String: Any]?, at = Date.distantPast, busy = false // under `lock`
    private static let gh = ["/opt/homebrew/bin/gh", "/usr/local/bin/gh", "/usr/bin/gh"].first { FileManager.default.isExecutableFile(atPath: $0) }
    private static let query = """
        query { viewer { login pullRequests(states: OPEN, first: 8, orderBy: {field: UPDATED_AT, direction: DESC}) { nodes {
          number title isDraft reviewDecision updatedAt repository { nameWithOwner } commits(last: 1) { nodes { commit { statusCheckRollup { state } } } } } } }
          search(query: "is:pr is:open archived:false review-requested:@me", type: ISSUE, first: 8) { nodes {
          ... on PullRequest { number title isDraft updatedAt author { login } repository { nameWithOwner } } } } }
        """

    static func snapshot(shown: Bool) -> Any {
        lock.lock(); defer { lock.unlock() }
        if shown, !busy, Date().timeIntervalSince(at) > 180 {
            busy = true
            at = Date()
            DispatchQueue.global().async {
                let next = fetch()
                lock.lock(); last = next; busy = false; lock.unlock()
            }
        }
        return shown ? last ?? NSNull() : NSNull()
    }

    private static func fetch() -> [String: Any] {
        guard let gh else { return ["notifications": 0, "reviewRequests": [Any](), "myPrs": [Any](), "error": "gh: the GitHub CLI is not installed"] }
        do {
            let data = try JSONSerialization.jsonObject(with: Data(try run(gh, ["api", "graphql", "-f", "query=" + query], timeout: 20).utf8)) as? [String: Any]
            let notifications = (try? JSONSerialization.jsonObject(with: Data(try run(gh, ["api", "notifications?per_page=50"], timeout: 20).utf8)) as? [Any])?.count ?? 0
            var out = parse(data?["data"] as? [String: Any] ?? [:])
            out["notifications"] = notifications
            out["updatedAt"] = Int(Date().timeIntervalSince1970 * 1000)
            return out
        } catch {
            var kept = last ?? ["notifications": 0, "reviewRequests": [Any](), "myPrs": [Any]()]
            kept["error"] = "\(error)"
            return kept
        }
    }

    static func parse(_ data: [String: Any]) -> [String: Any] {
        func pr(_ n: [String: Any], author: String?, ci: String?, review: String?) -> [String: Any]? {
            guard let number = n["number"] as? Int else { return nil }
            var p: [String: Any] = ["repo": (n["repository"] as? [String: Any])?["nameWithOwner"] as? String ?? "", "number": number,
                                    "title": n["title"] as? String ?? "", "draft": n["isDraft"] as? Bool ?? false,
                                    "updated": Int(((n["updatedAt"] as? String).flatMap { ISO8601DateFormatter().date(from: $0) }?.timeIntervalSince1970 ?? 0) * 1000)]
            p["author"] = author; p["ci"] = ci; p["review"] = review
            return p
        }
        let viewer = data["viewer"] as? [String: Any] ?? [:]
        let mine = ((viewer["pullRequests"] as? [String: Any])?["nodes"] as? [[String: Any]] ?? []).compactMap { n in
            let commit = (((n["commits"] as? [String: Any])?["nodes"] as? [[String: Any]])?.first?["commit"] as? [String: Any])
            return pr(n, author: nil, ci: (commit?["statusCheckRollup"] as? [String: Any])?["state"] as? String, review: n["reviewDecision"] as? String)
        }
        let reviews = ((data["search"] as? [String: Any])?["nodes"] as? [[String: Any]] ?? []).compactMap {
            pr($0, author: ($0["author"] as? [String: Any])?["login"] as? String, ci: nil, review: nil)
        }
        var out: [String: Any] = ["reviewRequests": reviews, "myPrs": mine]
        out["user"] = viewer["login"] as? String
        return out
    }
}

/// The Photos widget: the pictures in the folder chosen in the settings, by opaque id (the phone never sees a path),
/// each sent as a JPEG of at most 1600 px. Only while a Photos widget is on a page. Thread-safe.
final class Photos {
    private let lock = NSLock()
    private var listed: (folder: String, at: Date, paths: [String: URL], ids: [String])?
    private let salt = UUID().uuidString // ids change with each launch: they cannot be matched to a file elsewhere
    static let kinds: Set<String> = ["jpg", "jpeg", "png", "heic", "webp", "gif"]
    static var folder: String { UserDefaults.standard.string(forKey: "photosFolder") ?? "" }

    func list(_ folder: String = Photos.folder) -> [String: Any] {
        guard !folder.isEmpty else { return ["ids": [String]()] }
        lock.lock(); defer { lock.unlock() }
        if let listed, listed.folder == folder, Date().timeIntervalSince(listed.at) < 600 { return ["ids": listed.ids] }
        guard let files = FileManager.default.enumerator(at: URL(fileURLWithPath: folder), includingPropertiesForKeys: [.isSymbolicLinkKey, .isRegularFileKey],
                                                         options: [.skipsHiddenFiles, .skipsPackageDescendants]) else { return ["ids": [String](), "error": "The photo folder cannot be read"] }
        var paths: [String: URL] = [:], ids: [String] = []
        for case let url as URL in files where Self.kinds.contains(url.pathExtension.lowercased()) {
            let v = try? url.resourceValues(forKeys: [.isSymbolicLinkKey, .isRegularFileKey])
            guard v?.isSymbolicLink != true, v?.isRegularFile == true else { continue }
            let id = String(SHA256.hash(data: Data((salt + url.path).utf8)).map { String(format: "%02x", $0) }.joined().prefix(16))
            paths[id] = url
            ids.append(id)
            if ids.count >= 5000 { break }
        }
        listed = (folder, Date(), paths, ids)
        return ["ids": ids]
    }

    func jpeg(_ id: String) -> Data? {
        lock.lock(); let url = listed?.paths[id]; lock.unlock()
        guard let url, let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let image = CGImageSourceCreateThumbnailAtIndex(source, 0, [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceThumbnailMaxPixelSize: 1600,
                                                                         kCGImageSourceCreateThumbnailWithTransform: true] as CFDictionary) else { return nil }
        let out = NSMutableData()
        guard let dest = CGImageDestinationCreateWithData(out, "public.jpeg" as CFString, 1, nil) else { return nil }
        CGImageDestinationAddImage(dest, image, [kCGImageDestinationLossyCompressionQuality: 0.85] as CFDictionary)
        return CGImageDestinationFinalize(dest) ? out as Data : nil
    }
}

/// The News feeds widget: the RSS and Atom feeds listed in the settings, read every 15 minutes while a feeds widget is
/// on a page. Opening a headline on the Mac needs the widget's "open" option, and only an http(s) link opens.
final class Feeds {
    private let lock = NSLock()
    private var items: [[String: Any]] = [], links: [String: URL] = [:], errors: [String] = [], at = Date.distantPast, busy = false
    static var sources: [String] {
        (UserDefaults.standard.string(forKey: "feeds") ?? "").split(whereSeparator: \.isNewline).map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
    }

    func snapshot(canOpen: Bool) -> [String: Any] {
        lock.lock(); defer { lock.unlock() }
        if !busy, Date().timeIntervalSince(at) > 900 {
            busy = true
            at = Date()
            DispatchQueue.global().async { self.refresh(Self.sources) }
        }
        return ["items": items, "updated": Int(at.timeIntervalSince1970 * 1000), "errors": errors, "canOpen": canOpen]
    }
    /// Forgets the headlines, so the next request reads the feeds again (the list changed).
    func reset() { lock.lock(); at = .distantPast; lock.unlock() }

    func open(_ id: String) -> String? {
        lock.lock(); let link = links[id]; lock.unlock()
        guard let link else { return "That headline is no longer in the list" }
        return NSWorkspace.shared.open(link) ? nil : "Could not open it on the computer"
    }

    private func refresh(_ sources: [String]) {
        var all: [(item: [String: Any], link: URL?)] = [], errors: [String] = []
        for source in sources.prefix(30) {
            guard let url = URL(string: source), ["http", "https"].contains(url.scheme) else { errors.append("\(source): not an http(s) address"); continue }
            var request = URLRequest(url: url, timeoutInterval: 20)
            request.setValue("PhoneBox", forHTTPHeaderField: "User-Agent")
            var data: Data?
            let done = DispatchSemaphore(value: 0)
            URLSession.shared.dataTask(with: request) { d, r, _ in data = (r as? HTTPURLResponse)?.statusCode == 200 ? d : nil; done.signal() }.resume()
            done.wait()
            guard let data, let feed = FeedParser.parse(data) else { errors.append("\(url.host ?? source): not an RSS or Atom feed"); continue }
            let name = feed.title.isEmpty ? url.host ?? "Feed" : feed.title
            all += feed.items.prefix(50).map { i in
                let link = i.link.flatMap { URL(string: $0, relativeTo: url)?.absoluteURL }.flatMap { ["http", "https"].contains($0.scheme) ? $0 : nil }
                let id = String(SHA256.hash(data: Data((source + (i.link ?? i.title)).utf8)).map { String(format: "%02x", $0) }.joined().prefix(16))
                return (["id": id, "title": i.title, "source": name, "published": Int((i.date?.timeIntervalSince1970 ?? 0) * 1000), "openable": link != nil, "category": ""], link)
            }
        }
        // newest first; undated items after the dated ones, in feed order
        let sorted = all.enumerated().sorted { ($0.element.item["published"] as! Int, -$0.offset) > ($1.element.item["published"] as! Int, -$1.offset) }.map(\.element).prefix(200)
        lock.lock()
        items = sorted.map(\.item)
        links = Dictionary(sorted.compactMap { e in e.link.map { (e.item["id"] as! String, $0) } }, uniquingKeysWith: { a, _ in a })
        self.errors = errors
        busy = false
        lock.unlock()
    }
}

/// RSS 2.0, RSS 1.0 and Atom: the feed's title and its items' title, link and date.
final class FeedParser: NSObject, XMLParserDelegate {
    struct Item { var title = "", link: String?, date: Date? }
    private var title = "", items: [Item] = [], current: Item?, text = "", depth = 0, ok = false

    static func parse(_ data: Data) -> (title: String, items: [Item])? {
        let p = FeedParser(), x = XMLParser(data: data)
        x.delegate = p
        x.shouldResolveExternalEntities = false
        return x.parse() && p.ok ? (p.title, p.items) : nil
    }
    func parser(_ parser: XMLParser, didStartElement name: String, namespaceURI: String?, qualifiedName: String?, attributes: [String: String] = [:]) {
        if ["rss", "feed", "rdf:RDF"].contains(name) { ok = true }
        if name == "item" || name == "entry" { current = Item() }
        // Atom: the alternate link (or the first one) is the article
        if name == "link", current != nil, let href = attributes["href"], attributes["rel"] == nil || attributes["rel"] == "alternate", current?.link == nil { current?.link = href }
        text = ""
    }
    func parser(_ parser: XMLParser, foundCharacters string: String) { text += string }
    func parser(_ parser: XMLParser, foundCDATA block: Data) { text += String(decoding: block, as: UTF8.self) }
    func parser(_ parser: XMLParser, didEndElement name: String, namespaceURI: String?, qualifiedName: String?) {
        let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        defer { text = "" }
        guard current != nil else { if name == "title", title.isEmpty { title = value }; return }
        switch name {
        case "title": current?.title = value
        case "link" where !value.isEmpty && current?.link == nil: current?.link = value
        case "pubDate", "published", "updated", "dc:date": if current?.date == nil { current?.date = Self.date(value) }
        case "item", "entry": if let c = current, !c.title.isEmpty { items.append(c) }; current = nil
        default: break
        }
    }
    static func date(_ s: String) -> Date? {
        if let d = ISO8601DateFormatter().date(from: s) { return d }
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        for format in ["EEE, dd MMM yyyy HH:mm:ss Z", "EEE, dd MMM yyyy HH:mm:ss zzz", "dd MMM yyyy HH:mm:ss Z", "EEE, dd MMM yyyy HH:mm Z"] {
            f.dateFormat = format
            if let d = f.date(from: s) { return d }
        }
        return nil
    }
}
