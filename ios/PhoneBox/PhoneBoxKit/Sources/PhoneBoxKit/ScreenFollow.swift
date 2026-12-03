import Foundation

/// Follows the computer's screen from its /api/state answers. iOS cannot light a locked device, so this only turns it off.
public struct ScreenFollow {
    public private(set) var dark = false
    /// The panel may keep the device from locking itself: only while the computer says its screen is on.
    public private(set) var holdsAwake = false
    private var was: Bool?

    public init() {}

    /// `state` is nil when the computer did not answer. Without "screenOff" the computer does not use this.
    public mutating func update(_ state: Data?) {
        guard let state else { holdsAwake = false; return }
        let body = try? JSONSerialization.jsonObject(with: state) as? [String: Any]
        let off = body?["screenOff"] as? Bool
        if off == true {
            if was == false { dark = true } // not a panel opened while the computer already sleeps
        } else {
            dark = false
        }
        holdsAwake = off == false
        was = off
    }

    /// The user touched the dark panel or unlocked the device: show it, and let it lock again by itself.
    public mutating func uncover() { dark = false }
}
