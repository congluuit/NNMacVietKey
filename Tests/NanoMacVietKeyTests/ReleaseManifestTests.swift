import CryptoKit
import XCTest
@testable import NanoMacVietKey

final class ReleaseManifestTests: XCTestCase {
    func testSignatureAndArchiveHashAreBothRequired() throws {
        let archive = Data("test archive".utf8)
        let hash = SHA256.hash(data: archive).map { String(format: "%02x", $0) }.joined()
        let manifest = Data("""
            {"version":"0.3.0","sha256":"\(hash)","bytes":\(archive.count)}
            """.utf8)
        let key = Curve25519.Signing.PrivateKey()
        let signature = try key.signature(for: manifest)
        let verified = try ReleaseManifest.authenticated(manifest, signature: signature,
                                                          publicKey: key.publicKey.rawRepresentation)
        XCTAssertEqual(verified.version, "0.3.0")
        XCTAssertTrue(verified.matches(archive))
        XCTAssertFalse(verified.matches(Data("bad archive!".utf8)))
        XCTAssertThrowsError(try ReleaseManifest.authenticated(manifest + Data([32]), signature: signature,
                                                               publicKey: key.publicKey.rawRepresentation))
        XCTAssertFalse(ReleaseManifest.isStableVersion("0.3.0-beta.1"))
        XCTAssertFalse(ReleaseManifest.isStableVersion("0.3.0/../../"))
    }
}
