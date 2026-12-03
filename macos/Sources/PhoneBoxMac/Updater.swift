import AppKit
import CryptoKit

/// Updates from this repository's "mac-v…" releases. A package is installed only when the release key signed it for exactly
/// the version offered, so neither the network nor a changed release file can put other code here.
final class Updater {
    static let publicKey = "m+8pGIjULVU7q+tuACxjPRCrgzHgLGRHCtGHj7b3cuE="
    private static let api = "https://api.github.com/repos/Radux04/PhoneBox/releases?per_page=30"
    private static let downloads = "https://github.com/Radux04/PhoneBox/releases/download/"
    struct Offer: Equatable { let version: String, zip: URL, signature: URL }

    private let session = URLSession(configuration: .ephemeral)
    private var busy = false, timer: Timer? // main thread
    var onStatus: (String) -> Void = { _ in }
    static var automatic: Bool { UserDefaults.standard.bool(forKey: "autoUpdate") }
    static var current: String { Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0" }

    /// A minute after the start, then every 6 hours, only while switched on.
    func start() {
        let tick: () -> Void = { if Self.automatic { Task { @MainActor in self.check(quiet: true) } } }
        DispatchQueue.main.asyncAfter(deadline: .now() + 60, execute: tick)
        timer = Timer.scheduledTimer(withTimeInterval: 6 * 3600, repeats: true) { _ in tick() }
    }

    @MainActor func check(quiet: Bool) {
        if busy { return }
        busy = true
        if !quiet { onStatus("Cerco aggiornamenti…") }
        Task { @MainActor in
            defer { busy = false }
            do {
                let list = try await get(URL(string: Self.api)!, limit: 2_000_000)
                guard let offer = Self.offer(list, current: Self.current) else { return onStatus(quiet ? "" : "PhoneBox \(Self.current) è aggiornato") }
                onStatus("Scarico la versione \(offer.version)…")
                let signature = try await get(offer.signature, limit: 1000), zip = try await get(offer.zip, limit: 100_000_000)
                guard Self.verify(zip, signature: signature, version: offer.version, key: Self.publicKey) else { throw Failure("firma del pacchetto non valida") }
                let version = offer.version
                try await Task.detached { try Self.install(zip, version) }.value
                // off meanwhile: the new version starts with the next launch
                if quiet && !Self.automatic { return onStatus("Versione \(version) pronta al prossimo avvio") }
                try Self.relaunch()
            } catch { onStatus("Aggiornamento: \(error is Failure ? "\(error)" : error.localizedDescription)") }
        }
    }

    private func get(_ url: URL, limit: Int) async throws -> Data {
        let (data, response) = try await session.data(for: URLRequest(url: url, timeoutInterval: 60))
        guard let code = (response as? HTTPURLResponse)?.statusCode, code == 200 else { throw Failure("GitHub non ha risposto come previsto") }
        guard data.count <= limit else { throw Failure("file troppo grande") }
        return data
    }

    static func parts(_ version: String) -> [Int]? {
        let p = version.split(separator: ".", omittingEmptySubsequences: false).map { $0.count < 7 && $0.allSatisfy { ("0"..."9").contains($0) } ? Int($0) : nil }
        return p.count == 3 && !p.contains(nil) ? p.compactMap { $0 } : nil
    }
    /// The newest complete release above the current version; drafts and other tags do not count.
    static func offer(_ data: Data, current: String) -> Offer? {
        guard let now = parts(current) else { return nil }
        let list = (try? JSONSerialization.jsonObject(with: data) as? [[String: Any]]) ?? []
        let found = list.compactMap { r -> (v: [Int], offer: Offer)? in
            guard r["draft"] as? Bool != true, let tag = r["tag_name"] as? String, tag.hasPrefix("mac-v") else { return nil }
            let version = String(tag.dropFirst(5)), name = "PhoneBox-Native-\(version)-macos.zip"
            guard let v = parts(version), now.lexicographicallyPrecedes(v) else { return nil }
            func asset(_ wanted: String) -> URL? {
                let link = (r["assets"] as? [[String: Any]])?.first { $0["name"] as? String == wanted }?["browser_download_url"] as? String
                return link.flatMap { $0.hasPrefix(downloads) ? URL(string: $0) : nil }
            }
            guard let zip = asset(name), let signature = asset(name + ".sig") else { return nil }
            return (v, Offer(version: version, zip: zip, signature: signature))
        }
        return found.max { $0.v.lexicographicallyPrecedes($1.v) }?.offer
    }

    /// What the key signs: the version too, so an old package cannot be offered as a new one.
    static func message(_ zip: Data, _ version: String) -> Data { Data("PhoneBox Native \(version)\n".utf8) + Data(SHA256.hash(data: zip)) }
    static func verify(_ zip: Data, signature: Data, version: String, key: String) -> Bool {
        guard let raw = Data(base64Encoded: key), let key = try? Curve25519.Signing.PublicKey(rawRepresentation: raw),
              let signature = Data(base64Encoded: String(decoding: signature, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)) else { return false }
        return key.isValidSignature(signature, for: message(zip, version))
    }

    private static func install(_ zip: Data, _ version: String) throws {
        let fm = FileManager.default, app = Bundle.main.bundleURL
        guard app.pathExtension == "app", !app.path.contains("/AppTranslocation/"), fm.isWritableFile(atPath: app.deletingLastPathComponent().path) else {
            throw Failure("sposta PhoneBox Native in una cartella in cui puoi scrivere, per esempio Applicazioni, e riaprilo")
        }
        // next to the app: a swap is one step only within a volume
        let temp = try fm.url(for: .itemReplacementDirectory, in: .userDomainMask, appropriateFor: app, create: true)
        defer { try? fm.removeItem(at: temp) }
        let file = temp.appendingPathComponent("update.zip")
        try zip.write(to: file)
        try run("/usr/bin/ditto", ["-x", "-k", file.path, temp.path], timeout: 120)
        let new = temp.appendingPathComponent("PhoneBox Native.app")
        try run("/usr/bin/codesign", ["--verify", "--deep", "--strict", new.path], timeout: 60)
        guard let info = NSDictionary(contentsOf: new.appendingPathComponent("Contents/Info.plist")),
              info["CFBundleIdentifier"] as? String == Bundle.main.bundleIdentifier, info["CFBundleShortVersionString"] as? String == version else {
            throw Failure("il pacchetto non è PhoneBox Native \(version)")
        }
        try run(new.appendingPathComponent("Contents/MacOS/PhoneBoxMac").path, ["--self-test"], timeout: 30) // it runs on this Mac
        _ = try fm.replaceItemAt(app, withItemAt: new)
    }

    @MainActor private static func relaunch() throws {
        // waits for this process to end, so the new one finds the ports free; the path is an argument, never shell text
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/bin/sh")
        p.arguments = ["-c", "while kill -0 \"$1\" 2>/dev/null; do sleep 0.2; done; exec /usr/bin/open \"$2\"", "sh", String(ProcessInfo.processInfo.processIdentifier), Bundle.main.bundlePath]
        try p.run()
        NSApp.terminate(nil)
    }
}
