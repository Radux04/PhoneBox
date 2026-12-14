import Foundation

/// Bundled widget catalog (the .NET agent's widgets.json, copied by build-app.sh): only what this app can feed.
enum Catalog {
    private static let supported: Set<String> = [
        "dock", "clock", "analog", "worldclock", "calendar", "agenda", "nextup", "progress", "countdown", "pomodoro", "focushistory", "timer", "water-intake",
        "stopwatch", "wordclock", "weather", "forecast", "sun", "air", "moon", "stat", "gauge", "chart", "meters", "topprocs", "processes", "media",
        "volume", "shortcuts", "button", "quotas", "quotaring", "sessions", "note", "checklist", "counter", "breathe", "quote", "label", "battery",
        "batteries", "pcswitch", "push", "inbox", "hackernews", "exchange", "crypto", "chargecare", "pagebuttons", "stack", "prayer-times", "device-volume", "microphone", "audio-inputs", "audio-outputs",
        "panic-mute", "push-to-talk", "onair", "meeting-status", "brightness",
        "media-sources", "media-remote", "media-seek", "media-modes", "media-sleep", "system-keys", "power-controls", "app-dock", "image", "apps", "command", "docker", "github", "photos", "feeds", "servers",
    ]
    /// Only this app feeds it, so it is not in the shared catalog.
    private static let dock: [String: Any] = ["type": "dock", "category": "Computer", "name": "Dock", "icon": "🧩", "desc": "Le app aperte sul Mac: toccane una per portarla davanti.",
                                              "w": 12, "h": 2, "minW": 1, "minH": 1]
    private static let every: [[String: Any]] = {
        guard let url = Bundle.main.url(forResource: "widgets", withExtension: "json"), let data = try? Data(contentsOf: url) else { return [] }
        // the shared catalog also lists it now (the .NET agent feeds it on Windows): this app's own entry, in Italian, wins
        let shared = ((try? JSONSerialization.jsonObject(with: data) as? [[String: Any]]) ?? []).filter { $0["type"] as? String != "dock" }
        return shared + [dock]
    }()
    static let all = every.filter { supported.contains($0["type"] as? String ?? "") }
    static let categories: [String] = all.reduce(into: []) { if let c = $1["category"] as? String, !$0.contains(c) { $0.append(c) } }
    /// Also the widgets this app cannot feed: a page may already hold one.
    static func entry(_ type: String) -> [String: Any]? { every.first { $0["type"] as? String == type } }
    static func minimum(_ type: String) -> (w: Int, h: Int) {
        let e = entry(type)
        return (e?["minW"] as? Int ?? 1, e?["minH"] as? Int ?? 1)
    }
    static func defaults(_ type: String) -> [String: Any] {
        var out: [String: Any] = [:]
        for o in entry(type)?["options"] as? [[String: Any]] ?? [] { if let k = o["key"] as? String, let d = o["default"] { out[k] = d } }
        if type == "processes" { out["allowKill"] = false } // ending apps from the phone is only ever an explicit choice
        return out
    }
}

/// A kind of screen with pages of its own.
enum Screen: String, CaseIterable {
    case phone, ipad
    /// Where its pages are in config.json.
    var key: String { self == .phone ? "pages" : "ipadPages" }
    /// shortcut: 10 rows is what grid.js gives a 4:3 iPad, ask the panel when other tablets join.
    var rows: Int { self == .phone ? 6 : 10 }
    /// The panel's size on the device, and its page area without the padding.
    var viewport: CGSize { self == .phone ? CGSize(width: 780, height: 360) : CGSize(width: 1080, height: 810) }
    /// The page's padding in style.css: an iPad has the strip for the dots at the top.
    var padding: (top: CGFloat, bottom: CGFloat) { self == .phone ? (10, 17) : (40, 14) }
    var aspect: CGFloat { (viewport.width - 28) / (viewport.height - padding.top - padding.bottom) }
    var name: String { self == .phone ? "Telefono 12×6" : "iPad 12×10" }
    /// The iOS app sends its model, like "iOS 26.4.2 iPad".
    static func of(_ headers: [String: String]) -> Screen {
        headers["x-phonebox-platform"] == "ios" && headers["x-phonebox-model"]?.hasSuffix("iPad") == true ? .ipad : .phone
    }
}

/// The page grid, landscape only. shortcut: no upright layout, add it when someone holds the panel upright.
enum Layout {
    static let cols = 12
    struct Cell: Equatable {
        var x, y, w, h: Int
        func overlaps(_ o: Cell) -> Bool { x < o.x + o.w && o.x < x + w && y < o.y + o.h && o.y < y + h }
    }
    static func cell(_ w: [String: Any]) -> Cell { Cell(x: w["x"] as? Int ?? 0, y: w["y"] as? Int ?? 0, w: w["w"] as? Int ?? 1, h: w["h"] as? Int ?? 1) }
    static func fits(_ c: Cell, among others: [Cell], rows: Int = Screen.phone.rows) -> Bool {
        c.x >= 0 && c.y >= 0 && c.w > 0 && c.h > 0 && c.x + c.w <= cols && c.y + c.h <= rows && !others.contains { $0.overlaps(c) }
    }
    /// The first free place in reading order at the wanted size, else at the largest smaller one down to the minimum.
    static func place(_ w: Int, _ h: Int, min m: (w: Int, h: Int), among others: [Cell], rows: Int = Screen.phone.rows) -> Cell? {
        let sizes = (min(m.h, h)...h).flatMap { hh in (min(m.w, w)...w).map { (w: $0, h: hh) } }.sorted { ($0.w * $0.h, $0.w) > ($1.w * $1.h, $1.w) }
        for s in sizes {
            for y in 0..<rows { for x in 0..<cols {
                let c = Cell(x: x, y: y, w: s.w, h: s.h)
                if fits(c, among: others, rows: rows) { return c }
            } }
        }
        return nil
    }
    static func freeId(_ taken: [String], _ prefix: String) -> String { (1...).lazy.map { "\(prefix)\($0)" }.first { !taken.contains($0) }! }
}
