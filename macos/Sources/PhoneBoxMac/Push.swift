import Foundation

/// Values pushed in through the webhook paths, and the short queue of events for the phone. In memory only.
/// shortcut: values are lost when the app restarts, save them to a file when someone relies on them.
final class Push {
    private let lock = NSLock()
    private var items: [String: [String: Any]] = [:]
    private var events: [[String: Any]] = []
    private var seqNo = 0
    private var versionNo = Int(Date().timeIntervalSince1970 * 1000)

    private static var now: Int { Int(Date().timeIntervalSince1970 * 1000) }
    var seq: Int { lock.lock(); defer { lock.unlock() }; return seqNo }
    var version: Int { lock.lock(); defer { lock.unlock() }; purge(); return versionNo }
    var snapshot: [String: Any] { lock.lock(); defer { lock.unlock() }; purge(); return ["version": versionNo, "items": items] }

    private func purge() {
        let dead = items.filter { ($0.value["expiresAt"] as? Int).map { $0 <= Self.now } ?? false }.map(\.key)
        guard !dead.isEmpty else { return }
        for key in dead { items[key] = nil }
        change(["remove": dead])
    }
    private func change(_ payload: [String: Any]) {
        let base = versionNo
        versionNo = max(Self.now, base + 1)
        _ = add("push", payload.merging(["baseVersion": base, "version": versionNo]) { a, _ in a })
    }
    private func add(_ kind: String, _ data: Any) -> [String: Any] {
        seqNo += 1
        let e: [String: Any] = ["seq": seqNo, "kind": kind, "data": data, "at": Self.now]
        events.append(e)
        if events.count > 50 { events.remove(at: events.firstIndex { $0["kind"] as? String == "push" } ?? 0) }
        return e
    }
    func emit(_ kind: String, _ data: Any) -> [String: Any] { lock.lock(); defer { lock.unlock() }; return add(kind, data) }
    func since(_ seq: Int) -> [[String: Any]] {
        lock.lock(); defer { lock.unlock() }
        return events.filter { ($0["seq"] as! Int) > seq && ($0["at"] as! Int) > Self.now - 60_000 }
    }
    func set(_ key: String, _ data: Any, ttl: Int?) -> String? {
        guard key.wholeMatch(of: #/[A-Za-z0-9_.\-]{1,64}/#) != nil else { return "key must be 1-64 characters: letters, digits, '.', '_' or '-'" }
        lock.lock(); defer { lock.unlock() }
        purge()
        if items[key] == nil && items.count >= 200 { return "too many keys" }
        var item: [String: Any] = ["data": data, "at": Self.now]
        if let ttl = ttl ?? (data as? [String: Any])?["ttl"] as? Int, ttl > 0, ttl < 100_000_000 { item["expiresAt"] = Self.now + ttl * 1000 }
        items[key] = item
        change(["key": key, "item": item])
        return nil
    }
    func remove(_ key: String) -> Bool {
        lock.lock(); defer { lock.unlock() }
        guard items.removeValue(forKey: key) != nil else { return false }
        change(["key": key, "item": NSNull()])
        return true
    }
}
