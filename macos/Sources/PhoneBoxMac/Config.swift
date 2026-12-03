import Foundation

/// The layout and shortcuts in config.json, re-read on every use. The version is the file's modification time.
enum Config {
    static let lock = NSRecursiveLock()

    static func prepare() throws {
        guard !FileManager.default.fileExists(atPath: Paths.config.path) else { return }
        guard let bundled = Bundle.main.url(forResource: "config", withExtension: "json") else { throw Failure("config.json is missing from the app") }
        try FileManager.default.copyItem(at: bundled, to: Paths.config)
    }
    static var version: String {
        let date = (try? FileManager.default.attributesOfItem(atPath: Paths.config.path)[.modificationDate]) as? Date
        return String(Int((date?.timeIntervalSince1970 ?? 0) * 1000))
    }
    static func json() -> [String: Any]? {
        (try? Data(contentsOf: Paths.config)).flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] }
    }
    /// Changes the file in one step; nothing is written when it is not valid JSON (a hand edit in progress).
    static func update(_ change: (inout [String: Any]) throws -> Void) throws {
        lock.lock(); defer { lock.unlock() }
        guard var config = json() else { throw Failure("config.json non è JSON valido") }
        try change(&config)
        try JSONSerialization.data(withJSONObject: config, options: [.prettyPrinted, .sortedKeys]).write(to: Paths.config, options: .atomic)
    }

    /// An iPad without pages of its own shows the phone's.
    static func key(_ screen: Screen, _ config: [String: Any]) -> String { config[screen.key] is [[String: Any]] ? screen.key : Screen.phone.key }
    static func pages(_ config: [String: Any], _ screen: Screen = .phone) -> [[String: Any]] { config[key(screen, config)] as? [[String: Any]] ?? [] }
    /// The pages with one moved up (-1) or down (1); the same list at either end.
    static func moved(_ pages: [[String: Any]], _ id: String, _ by: Int) -> [[String: Any]] {
        var out = pages
        guard let i = pages.firstIndex(where: { $0["id"] as? String == id }), pages.indices.contains(i + by) else { return pages }
        out.swapAt(i, i + by)
        return out
    }
    static func widgets(_ config: [String: Any], _ screen: Screen) -> [[String: Any]] {
        pages(config, screen).filter { $0["enabled"] as? Bool != false }.flatMap { $0["widgets"] as? [[String: Any]] ?? [] }
    }
    static func allowKill(_ screen: Screen) -> Bool {
        widgets(json() ?? [:], screen).contains { $0["type"] as? String == "processes" && ($0["options"] as? [String: Any])?["allowKill"] as? Bool == true }
    }
    static func shows(_ type: String, _ config: [String: Any], _ screen: Screen) -> Bool { widgets(config, screen).contains { $0["type"] as? String == type } }
    static func shortcuts() -> [[String: Any]] { json()?["shortcuts"] as? [[String: Any]] ?? [] }

    /// What the phone gets: commands and their arguments stay here.
    static func forPhone(_ config: [String: Any], _ screen: Screen = .phone) -> [String: Any] {
        var out: [String: Any] = [:]
        for key in ["weather", "codexBar", "night", "display", "charge", "bridge"] { if let v = config[key] { out[key] = v } }
        if key(screen, config) != Screen.phone.key {
            var display = out["display"] as? [String: Any] ?? [:]
            display["tabletRows"] = true
            out["display"] = display
        }
        out["cameras"] = [Any]()
        out["rules"] = [Any]()
        out["shortcuts"] = (config["shortcuts"] as? [[String: Any]] ?? []).map { s in
            var face = s.filter { ["id", "label", "icon", "color", "iconSize"].contains($0.key) }
            face["iconRev"] = ShortcutIcons.revision(s)
            return face
        }
        out["pages"] = pages(config, screen).map { page in
            var page = page
            page["widgets"] = (page["widgets"] as? [[String: Any]] ?? []).map { w in
                var w = w
                w["options"] = (w["options"] as? [String: Any] ?? [:]).filter { !$0.key.lowercased().hasPrefix("command") }
                // the panel shows "End" unless it is off; ending needs an explicit "allowKill": true
                if w["type"] as? String == "processes", var o = w["options"] as? [String: Any], o["allowKill"] == nil { o["allowKill"] = false; w["options"] = o }
                return w
            }
            return page
        }
        return out
    }

    /// The phone's only write: the text of a Note widget.
    static func setNote(page: String, widget: String, text: String?, version expected: String?, screen: Screen = .phone) -> (Int, [String: Any]) {
        guard let text, text.utf16.count <= 500 else { return (400, ["error": "text expected, at most 500 characters"]) }
        lock.lock(); defer { lock.unlock() }
        if let expected, expected != version { return (409, ["error": "the settings changed"]) }
        var found = false
        do {
            try update { config in
                var all = pages(config, screen)
                for p in all.indices where all[p]["id"] as? String == page {
                    var list = all[p]["widgets"] as? [[String: Any]] ?? []
                    for w in list.indices where list[w]["id"] as? String == widget && list[w]["type"] as? String == "note" {
                        var options = list[w]["options"] as? [String: Any] ?? [:]
                        options["text"] = text
                        list[w]["options"] = options
                        found = true
                    }
                    all[p]["widgets"] = list
                }
                if !found { throw Failure("widget not found") }
                config[key(screen, config)] = all
            }
        } catch { return found ? (500, ["error": "could not save"]) : (404, ["error": "widget not found"]) }
        return (200, ["version": version])
    }
}

/// Bundled page templates (the .NET agent's templates.json, copied by build-app.sh).
enum Templates {
    /// Templates whose widgets this app can feed.
    static let supported: Set<String> = ["home", "system", "procs", "deck", "music", "clock", "focus", "world", "ambient", "daily", "calm", "nightstand", "markets", "feeds", "ai", "work", "status", "planner"]
    static let all: [[String: Any]] = {
        guard let url = Bundle.main.url(forResource: "templates", withExtension: "json"), let data = try? Data(contentsOf: url),
              let list = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] else { return [] }
        return list.filter { supported.contains($0["id"] as? String ?? "") }
    }()
    static func page(_ id: String) -> [String: Any]? {
        guard var t = all.first(where: { $0["id"] as? String == id }) else { return nil }
        t["desc"] = nil
        t["id"] = "\(id)-\(UUID().uuidString.prefix(6).lowercased())"
        t["enabled"] = true
        t["widgets"] = (t["widgets"] as? [[String: Any]] ?? []).enumerated().map { i, w in
            var w = w
            w["id"] = "w\(i + 1)"
            if w["options"] == nil { w["options"] = [String: Any]() }
            return w
        }
        return t
    }
}
