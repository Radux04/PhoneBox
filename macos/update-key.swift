// swift update-key.swift new FILE            makes the release key (owner only, never in the repository), prints the public key
// swift update-key.swift sign FILE VERSION ZIP   prints the signature the app checks (see Updater.message)
import CryptoKit
import Foundation

let a = CommandLine.arguments
func stop(_ text: String) -> Never { FileHandle.standardError.write(Data((text + "\n").utf8)); exit(1) }
switch a.count > 2 ? a[1] : "" {
case "new":
    let key = Curve25519.Signing.PrivateKey()
    let fd = open(a[2], O_WRONLY | O_CREAT | O_EXCL, 0o600)
    guard fd >= 0 else { stop("\(a[2]) exists or cannot be written") }
    FileHandle(fileDescriptor: fd).write(Data(key.rawRepresentation.base64EncodedString().utf8))
    print(key.publicKey.rawRepresentation.base64EncodedString())
case "sign" where a.count == 5:
    guard let text = try? String(contentsOfFile: a[2], encoding: .utf8), let raw = Data(base64Encoded: text.trimmingCharacters(in: .whitespacesAndNewlines)),
          let key = try? Curve25519.Signing.PrivateKey(rawRepresentation: raw), let zip = FileManager.default.contents(atPath: a[4]) else { stop("cannot read the key or the zip") }
    let message = Data("PhoneBox Native \(a[3])\n".utf8) + Data(SHA256.hash(data: zip))
    print(try key.signature(for: message).base64EncodedString())
default: stop("usage: new FILE | sign FILE VERSION ZIP")
}
