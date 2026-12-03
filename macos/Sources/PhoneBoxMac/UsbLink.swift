import Foundation

/// Keeps "adb reverse tcp:8765" pointing at the server on each attached phone and exchanges the app's key and the
/// certificate's fingerprint through the app's DUMP-guarded provider, as the .NET agent's UsbLink does.
final class UsbLink {
    static let package = "net.oxog.phonebox.deskpanel"
    private let keys: Keys, pin: String, port: UInt16
    private let queue = DispatchQueue(label: "usb")
    private var keyAt: [String: Date] = [:]
    private var ours: Set<String> = []
    private var stopped = false
    var onStatus: (String) -> Void = { _ in }

    init(keys: Keys, pin: String, port: UInt16) { self.keys = keys; self.pin = pin; self.port = port }

    static func findAdb() -> String? {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        return ["/opt/homebrew/bin/adb", "/usr/local/bin/adb", "\(home)/Library/Android/sdk/platform-tools/adb"]
            .first { FileManager.default.isExecutableFile(atPath: $0) }
    }

    /// Serials in "adb devices" output with their state.
    static func devices(_ output: String) -> [(serial: String, state: String)] {
        output.split(separator: "\n").dropFirst().compactMap {
            let f = $0.split(separator: "\t")
            return f.count == 2 ? (String(f[0]), f[1].trimmingCharacters(in: .whitespaces)) : nil
        }
    }

    static func parseKey(_ output: String) -> String? {
        output.firstMatch(of: #/\bkey=([A-Za-z0-9_-]{32,128})\s*$/#.anchorsMatchLineEndings()).map { String($0.1) }
    }

    /// Another app could have claimed the provider's name; its package listing settles who owns it.
    static func ownsProvider(_ dump: String) -> Bool {
        dump.firstMatch(of: #/^\s*\[net\.oxog\.phonebox\.deskpanel\.usb\]:\s*\r?\n\s*Provider\{[0-9a-f]+ net\.oxog\.phonebox\.deskpanel\/(?:\.|net\.oxog\.phonebox\.deskpanel\.)UsbKeyProvider\}/#.anchorsMatchLineEndings()) != nil
    }

    func start() { queue.async { self.round() } }

    private func round() {
        if stopped { return }
        do { onStatus(try ensure()) } catch { onStatus("adb: \(error)") }
        queue.asyncAfter(deadline: .now() + 4) { self.round() }
    }

    private func ensure() throws -> String {
        guard let adb = Self.findAdb() else { return "adb non trovato" }
        let all = Self.devices(try run(adb, ["devices"]))
        let ready = all.filter { $0.state == "device" }.map(\.serial)
        keys.retain(Set(ready))
        ours.formIntersection(ready)
        keyAt = keyAt.filter { ready.contains($0.key) }
        if ready.isEmpty { return all.contains { $0.state == "unauthorized" } ? "Consenti il debug USB sul telefono" : "Nessun telefono" }
        let unknown = keys.takeUnknown()
        var connected = 0
        for serial in ready {
            // a cleared app has a new key and no pin, and can't say so: asked again now and then
            let age = Date().timeIntervalSince(keyAt[serial] ?? .distantPast)
            if age > 120 || (age > 30 && (unknown || !keys.has(serial))) {
                keyAt[serial] = Date()
                try? exchange(adb, serial)
            }
            if !keys.has(serial) { continue }
            let target = "tcp:\(port)"
            if !Self.hasRule(try run(adb, ["-s", serial, "reverse", "--list"]), target) {
                try run(adb, ["-s", serial, "reverse", "tcp:8765", target])
            }
            ours.insert(serial)
            connected += 1
        }
        return connected > 0 ? "Telefono collegato via USB" : "Installa o aggiorna PhoneBox sul telefono"
    }

    static func hasRule(_ list: String, _ target: String) -> Bool { list.split(separator: "\n").contains { $0.hasSuffix("tcp:8765 \(target)") } }

    private func exchange(_ adb: String, _ serial: String) throws {
        guard Self.ownsProvider(try run(adb, ["-s", serial, "shell", "dumpsys", "package", Self.package])) else { return }
        let uri = "content://\(Self.package).usb/"
        guard let key = Self.parseKey(try run(adb, ["-s", serial, "shell", "content", "query", "--uri", uri + "key"])) else { return }
        try run(adb, ["-s", serial, "shell", "content", "insert", "--uri", uri + "pin", "--bind", "fp:s:\(pin)"])
        keys.set(serial, key)
    }

    /// A rule left behind points at a closed port and can hang the adb server, so it comes off before the app ends.
    func stop() {
        queue.sync {
            stopped = true
            guard let adb = Self.findAdb() else { return }
            for serial in ours {
                guard let list = try? run(adb, ["-s", serial, "reverse", "--list"], timeout: 2), Self.hasRule(list, "tcp:\(port)") else { continue }
                _ = try? run(adb, ["-s", serial, "reverse", "--remove", "tcp:8765"], timeout: 2)
            }
            ours.removeAll()
        }
    }
}
