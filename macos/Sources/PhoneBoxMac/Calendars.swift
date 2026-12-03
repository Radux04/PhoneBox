import AppKit
import EventKit

/// The next two weeks from the Mac's Calendar, only while switched on and allowed in System Settings.
final class Calendars {
    private let store = EKEventStore()
    static var on: Bool { UserDefaults.standard.bool(forKey: "calendar") }

    func request(_ done: @escaping (Bool) -> Void) { store.requestFullAccessToEvents { ok, _ in DispatchQueue.main.async { done(ok) } } }

    func snapshot() -> [String: Any] {
        var events: [[String: Any]] = [], errors: [String] = []
        if Self.on {
            if EKEventStore.authorizationStatus(for: .event) == .fullAccess {
                let start = Calendar.current.startOfDay(for: Date())
                let found = store.events(matching: store.predicateForEvents(withStart: start, end: start.addingTimeInterval(14 * 86400), calendars: nil))
                events = found.filter { $0.endDate > Date() || $0.isAllDay }.sorted { $0.startDate < $1.startDate }.prefix(100).map { e in
                    var o: [String: Any] = ["title": e.title ?? "", "allDay": e.isAllDay, "calendar": e.calendar?.title ?? "", "color": Self.hex(e.calendar?.color),
                                            "start": Self.millis(e.startDate, e.isAllDay, false), "end": Self.millis(e.endDate, e.isAllDay, true)]
                    if let l = e.location, !l.isEmpty { o["location"] = l }
                    return o
                }
            } else { errors = ["Calendar access is not allowed"] }
        }
        return ["events": events, "updated": Int(Date().timeIntervalSince1970 * 1000), "errors": errors]
    }
    /// All-day: the UTC midnight of that date, the end exclusive, as the panel expects.
    static func millis(_ date: Date, _ allDay: Bool, _ end: Bool, calendar: Calendar = .current) -> Int {
        guard allDay else { return Int(date.timeIntervalSince1970 * 1000) }
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(identifier: "UTC")!
        let day = utc.date(from: calendar.dateComponents([.year, .month, .day], from: date))!
        // EventKit ends an all-day event at 23:59:59 of its last day
        return Int(day.timeIntervalSince1970 * 1000) + (end ? 86_400_000 : 0)
    }
    private static func hex(_ color: NSColor?) -> String {
        guard let c = color?.usingColorSpace(.sRGB) else { return "#2dd4bf" }
        return String(format: "#%02x%02x%02x", Int(c.redComponent * 255), Int(c.greenComponent * 255), Int(c.blueComponent * 255))
    }
}
