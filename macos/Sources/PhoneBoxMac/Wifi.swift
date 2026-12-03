import Foundation
import Security

func randomToken(_ bytes: Int) -> String {
    var data = [UInt8](repeating: 0, count: bytes)
    precondition(SecRandomCopyBytes(kSecRandomDefault, bytes, &data) == errSecSuccess)
    return Data(data).base64EncodedString().replacingOccurrences(of: "+", with: "-").replacingOccurrences(of: "/", with: "_").replacingOccurrences(of: "=", with: "")
}

func sameBytes(_ a: String, _ b: String) -> Bool {
    let given = Array(a.utf8), expected = Array(b.utf8)
    var diff = UInt8(given.count == expected.count ? 0 : 1)
    for i in expected.indices { diff |= expected[i] ^ (i < given.count ? given[i] : 0) }
    return diff == 0
}

/// Wi-Fi access: off by default. The paired key lives in its own owner-only file, never in config.json.
enum Wifi {
    static let port: UInt16 = 8766
    private static let file = Paths.dir.appendingPathComponent("wifi-token")
    static var enabled: Bool {
        get { UserDefaults.standard.bool(forKey: "wifi") }
        set { UserDefaults.standard.set(newValue, forKey: "wifi") }
    }
    static let token: String = {
        if let t = try? String(contentsOf: file, encoding: .utf8), t.count >= 32 { return t }
        let t = randomToken(32)
        FileManager.default.createFile(atPath: file.path, contents: Data(t.utf8), attributes: [.posixPermissions: 0o600])
        return t
    }()

    /// Private LAN IPv4 addresses first, then Tailscale's.
    static func addresses() -> [String] {
        var list: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&list) == 0 else { return [] }
        defer { freeifaddrs(list) }
        var lan: [String] = [], tail: [String] = []
        var next = list
        while let item = next?.pointee {
            next = item.ifa_next
            guard let addr = item.ifa_addr, addr.pointee.sa_family == UInt8(AF_INET), item.ifa_flags & UInt32(IFF_UP) != 0, item.ifa_flags & UInt32(IFF_LOOPBACK) == 0 else { continue }
            var host = [CChar](repeating: 0, count: Int(NI_MAXHOST))
            guard getnameinfo(addr, socklen_t(addr.pointee.sa_len), &host, socklen_t(host.count), nil, 0, NI_NUMERICHOST) == 0 else { continue }
            let ip = String(cString: host), name = String(cString: item.ifa_name)
            switch kind(ip) {
            case "lan" where name.hasPrefix("en"): lan.append(ip)
            case "tailscale": tail.append(ip)
            default: break
            }
        }
        return lan + tail
    }
    static func kind(_ ip: String) -> String? {
        let b = ip.split(separator: ".").compactMap { UInt8($0) }
        guard b.count == 4 else { return nil }
        if b[0] == 100 && (64...127).contains(b[1]) { return "tailscale" }
        return b[0] == 10 || (b[0] == 172 && (16...31).contains(b[1])) || (b[0] == 192 && b[1] == 168) ? "lan" : nil
    }
    /// Everything is in the fragment, which browsers never send to a server.
    static func link(pc: String, pin: String, code: String) -> String {
        let name = pc.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "Mac"
        return "https://ersinkoc.github.io/phonebox/pair/#v=1&pc=\(name)&fp=\(pin)&port=\(port)&h=\(addresses().joined(separator: ","))&c=\(code)"
    }
}

/// One-time pairing codes: 5 minutes, one phone, dropped after 10 wrong tries.
final class PairingCodes {
    private let lock = NSLock()
    private var code: String?, expires = Date.distantPast, failures = 0

    func start() -> String {
        lock.lock(); defer { lock.unlock() }
        let c = randomToken(16)
        (code, expires, failures) = (c, Date().addingTimeInterval(300), 0)
        return c
    }
    func cancel() { lock.lock(); code = nil; lock.unlock() }
    func claim(_ given: String, now: Date = Date()) -> Bool {
        lock.lock(); defer { lock.unlock() }
        guard let expected = code else { return false }
        if now > expires { code = nil; return false }
        guard sameBytes(given, expected) else {
            failures += 1
            if failures >= 10 { code = nil }
            return false
        }
        code = nil
        return true
    }
}
