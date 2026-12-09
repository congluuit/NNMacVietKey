import CryptoKit
import Foundation

struct Manifest: Codable {
    let version: String
    let sha256: String
    let bytes: Int
}

let arguments = Array(CommandLine.arguments.dropFirst())
if arguments == ["keygen"] {
    print(Curve25519.Signing.PrivateKey().rawRepresentation.base64EncodedString())
    exit(EXIT_SUCCESS)
}

guard let rawKey = ProcessInfo.processInfo.environment["NANO_UPDATE_SIGNING_KEY"],
      let keyData = Data(base64Encoded: rawKey.trimmingCharacters(in: .whitespacesAndNewlines)) else {
    FileHandle.standardError.write(Data("NANO_UPDATE_SIGNING_KEY is required.\n".utf8))
    exit(EXIT_FAILURE)
}
let key = try Curve25519.Signing.PrivateKey(rawRepresentation: keyData)
if arguments == ["public-key"] {
    print(key.publicKey.rawRepresentation.base64EncodedString())
    exit(EXIT_SUCCESS)
}

guard arguments.count == 3, arguments[0] == "sign",
      arguments[1].range(of: #"^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$"#, options: .regularExpression) != nil else {
    FileHandle.standardError.write(Data("Usage: sign-update.swift sign VERSION ARCHIVE\n".utf8))
    exit(EXIT_FAILURE)
}
let archive = URL(fileURLWithPath: arguments[2])
let bytes = try Data(contentsOf: archive, options: .mappedIfSafe)
let hash = SHA256.hash(data: bytes).map { String(format: "%02x", $0) }.joined()
let manifest = try JSONEncoder().encode(Manifest(version: arguments[1], sha256: hash, bytes: bytes.count))
let directory = archive.deletingLastPathComponent()
try manifest.write(to: directory.appendingPathComponent("nano-update.json"), options: .atomic)
try key.signature(for: manifest).write(to: directory.appendingPathComponent("nano-update.sig"), options: .atomic)
