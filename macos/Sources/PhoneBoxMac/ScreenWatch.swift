import AppKit

/// Knows when this Mac's screen is off: the Mac or its displays sleep, the screen saver runs, or the session is locked. Started on the main thread.
final class ScreenWatch {
    enum Part { case system, displays, saver, locked }
    /// Written on the main thread, read by the server's queue: a Bool that is a second late does no harm.
    nonisolated(unsafe) static private(set) var off = false
    private var asleep = Set<Part>()
    private var tokens: [NSObjectProtocol] = []

    func start() {
        if CGDisplayIsAsleep(CGMainDisplayID()) != 0 { set(.displays, true) }
        // absent unless locked
        if (CGSessionCopyCurrentDictionary() as? [String: Any])?["CGSSessionScreenIsLocked"] as? Bool == true { set(.locked, true) }
        let work = NSWorkspace.shared.notificationCenter, all = DistributedNotificationCenter.default()
        func on(_ center: NotificationCenter, _ name: String, _ part: Part, _ off: Bool) {
            tokens.append(center.addObserver(forName: Notification.Name(name), object: nil, queue: .main) { [weak self] _ in self?.set(part, off) })
        }
        on(work, NSWorkspace.screensDidSleepNotification.rawValue, .displays, true)
        on(work, NSWorkspace.screensDidWakeNotification.rawValue, .displays, false)
        on(work, NSWorkspace.willSleepNotification.rawValue, .system, true)
        on(work, NSWorkspace.didWakeNotification.rawValue, .system, false)
        on(all, "com.apple.screensaver.didstart", .saver, true)
        on(all, "com.apple.screensaver.didstop", .saver, false)
        on(all, "com.apple.screenIsLocked", .locked, true)
        on(all, "com.apple.screenIsUnlocked", .locked, false)
        on(all, "com.apple.screenIsUnlocked", .saver, false)
    }

    func set(_ part: Part, _ off: Bool) {
        if off { asleep.insert(part) } else { asleep.remove(part) }
        Self.off = !asleep.isEmpty
        // macOS sleeps once this returns: the stream, which sends once a second on its own queue, says goodbye first
        if part == .system, off, UserDefaults.standard.bool(forKey: "followScreen") { Thread.sleep(forTimeInterval: 1.3) }
    }
}
