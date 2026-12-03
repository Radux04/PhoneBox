import Foundation
import CryptoKit
import Security

enum Paths {
    /// Separate from the .NET agent's "PhoneBox" folder, so neither touches the other's files.
    static let dir: URL = {
        let url = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("PhoneBox Native")
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        return url
    }()
    static let config = dir.appendingPathComponent("config.json")
}

struct Failure: Error, CustomStringConvertible { let description: String; init(_ text: String) { description = text } }

/// Runs a program without a shell and kills it at the deadline.
@discardableResult
func run(_ path: String, _ args: [String], timeout: TimeInterval = 8) throws -> String {
    let process = Process(), pipe = Pipe()
    process.executableURL = URL(fileURLWithPath: path)
    process.arguments = args
    process.standardOutput = pipe
    process.standardError = FileHandle.nullDevice
    process.standardInput = FileHandle.nullDevice
    try process.run()
    let killer = DispatchWorkItem { if process.isRunning { kill(process.processIdentifier, SIGKILL) } }
    DispatchQueue.global().asyncAfter(deadline: .now() + timeout, execute: killer)
    let data = pipe.fileHandleForReading.readDataToEndOfFile()
    process.waitUntilExit()
    killer.cancel()
    guard process.terminationStatus == 0 else { throw Failure("\((path as NSString).lastPathComponent): exit \(process.terminationStatus)") }
    return String(decoding: data, as: UTF8.self)
}

/// The self-signed certificate the phone pins. Created once; the files are readable by the owner only.
struct Identity {
    let sec: sec_identity_t
    let pin: String

    static func load() throws -> Identity {
        let p12 = Paths.dir.appendingPathComponent("usb-cert.p12")
        if !FileManager.default.fileExists(atPath: p12.path) { try create(p12) }
        var items: CFArray?
        // the file's permissions protect it; PKCS#12 import needs a non-empty password
        let options: [CFString: Any] = [kSecImportExportPassphrase: "phonebox", kSecImportToMemoryOnly: true]
        let status = SecPKCS12Import(try Data(contentsOf: p12) as CFData, options as CFDictionary, &items)
        guard status == errSecSuccess, let first = (items as? [[CFString: Any]])?.first, let raw = first[kSecImportItemIdentity] else {
            throw Failure("certificate import failed (\(status))")
        }
        let identity = raw as! SecIdentity
        var cert: SecCertificate?
        guard SecIdentityCopyCertificate(identity, &cert) == errSecSuccess, let cert, let sec = sec_identity_create(identity) else {
            throw Failure("certificate not readable")
        }
        let digest = SHA256.hash(data: SecCertificateCopyData(cert) as Data)
        return Identity(sec: sec, pin: digest.map { String(format: "%02x", $0) }.joined())
    }

    private static func create(_ p12: URL) throws {
        let key = Paths.dir.appendingPathComponent("tmp-key.pem"), cert = Paths.dir.appendingPathComponent("tmp-cert.pem")
        let made = Paths.dir.appendingPathComponent("tmp.p12")
        defer { for f in [key, cert, made] { try? FileManager.default.removeItem(at: f) } }
        let old = umask(0o077)
        defer { umask(old) }
        let openssl = "/usr/bin/openssl"
        try run(openssl, ["ecparam", "-name", "prime256v1", "-genkey", "-noout", "-out", key.path])
        try run(openssl, ["req", "-x509", "-new", "-sha256", "-key", key.path, "-out", cert.path, "-days", "7300", "-subj", "/CN=PhoneBox"])
        try run(openssl, ["pkcs12", "-export", "-inkey", key.path, "-in", cert.path, "-out", made.path, "-passout", "pass:phonebox"])
        try FileManager.default.moveItem(at: made, to: p12)
    }
}
