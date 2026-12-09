import AppKit

/// The Control Deck widgets' side on a Mac (/api/controls/state and /api/controls/command/<kind>), in the shape the .NET
/// agent answers: Music and Spotify as players (position, shuffle, repeat, a sleep timer), lock and display off, sleep,
/// restart and shut down behind a held button, and the shortcuts for the app dock. Main thread, except where it says.
final class Deck {
    private var cache: (at: Date, players: [[String: Any]])?
    private var sleep: [String: Double] = [:] // player → when it pauses, in ms since 1970
    private var armed: [String: (action: String, at: Date)] = [:] // power confirmations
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
        return ["platform": "macos", "media": players(), "monitors": [Any](), "powerPlans": [Any](), "midi": [Any](), "actions": [Any](),
                "shortcuts": shortcuts, "profiles": [Any](), "allowListening": false, "allowPower": Self.allowPower, "ducking": false,
                "micsToUnmute": 0, "sleep": sleep.map { ["id": $0.key, "at": $0.value] }]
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
