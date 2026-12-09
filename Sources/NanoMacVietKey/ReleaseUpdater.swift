import AppKit
import CryptoKit

struct ReleaseManifest: Decodable {
    let version: String
    let sha256: String
    let bytes: Int

    static func authenticated(_ data: Data, signature: Data, publicKey: Data) throws -> Self {
        let key = try Curve25519.Signing.PublicKey(rawRepresentation: publicKey)
        guard key.isValidSignature(signature, for: data) else { throw UpdateError.signature }
        let manifest = try JSONDecoder().decode(Self.self, from: data)
        guard Self.isStableVersion(manifest.version),
              (1...128_000_000).contains(manifest.bytes),
              manifest.sha256.range(of: #"^[a-f0-9]{64}$"#, options: .regularExpression) != nil else {
            throw UpdateError.manifest
        }
        return manifest
    }

    static func isStableVersion(_ value: String) -> Bool {
        value.range(of: #"^(0|[1-9][0-9]{0,5})\.(0|[1-9][0-9]{0,5})\.(0|[1-9][0-9]{0,5})$"#,
                    options: .regularExpression) != nil
    }

    func matches(_ archive: Data) -> Bool {
        archive.count == bytes && SHA256.hash(data: archive).map { String(format: "%02x", $0) }.joined() == sha256
    }
}

private enum UpdateError: LocalizedError {
    case signature, manifest, download, archive, installation

    var errorDescription: String? {
        switch self {
        case .signature: return "Chữ ký bản cập nhật không hợp lệ."
        case .manifest: return "Thông tin bản phát hành không hợp lệ."
        case .download: return "Không tải được tệp cập nhật từ GitHub."
        case .archive: return "Gói tải về không khớp với bản phát hành đã ký."
        case .installation: return "Không thể thay thế hai ứng dụng NANO đã cài."
        }
    }
}

final class ReleaseUpdater {
    static let repository = URL(string: "https://github.com/congluuit/NNMacVietKey")!
    static let publicKey = Data(base64Encoded: "tDlmMFhDfM6GqVtvVp/zq7LfK5Bk61bmV/JOoLxqYHs=")!
    static let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0.0.0"
    static let name = "NANO MacVietKey.app"

    enum Status: Equatable {
        case ready, checking, current, available(String), installing, failed(String)
    }

    private(set) var status = Status.ready {
        didSet { didChange?(status) }
    }
    var didChange: ((Status) -> Void)?
    private var checks: Timer?
    private var idleTimer: Timer?
    private var pending: (directory: URL, version: String)?
    private let settings = AppSettings.shared
    private let canRestart: () -> Bool
    private let failureFile = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("NANO-MacVietKey/update-failure")

    init(canRestart: @escaping () -> Bool) {
        self.canRestart = canRestart
    }

    func start() {
        guard checks == nil else { return }
        checks = Timer.scheduledTimer(withTimeInterval: 4 * 60 * 60, repeats: true) { [weak self] _ in
            self?.check()
        }
        if let lastFailure = try? String(contentsOf: failureFile, encoding: .utf8) {
            status = .failed(lastFailure.trimmingCharacters(in: .whitespacesAndNewlines))
            try? FileManager.default.removeItem(at: failureFile)
        } else {
            DispatchQueue.main.asyncAfter(deadline: .now() + 30) { [weak self] in self?.check() }
        }
        idleTimer = Timer.scheduledTimer(withTimeInterval: 10, repeats: true) { [weak self] _ in
            guard let self, self.settings.automaticallyUpdates, self.pending != nil,
                  CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: .keyDown) > 30,
                  CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: .leftMouseDown) > 30,
                  CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: .rightMouseDown) > 30 else { return }
            self.install()
        }
    }

    func check(manual: Bool = false) {
        guard manual || settings.automaticallyUpdates else { return }
        guard status != .checking, status != .installing, pending == nil else { return }
        status = .checking
        Task { @MainActor in
            do {
                guard let candidate = try await Self.fetch(after: Self.version) else {
                    status = .current
                    return
                }
                pending = candidate
                status = .available(candidate.version)
            } catch {
                status = .failed(error.localizedDescription)
            }
        }
    }

    @discardableResult
    func install(manual: Bool = false) -> Bool {
        guard status != .installing, let pending else { return false }
        guard (manual || settings.automaticallyUpdates), canRestart() else { return false }
        guard manual || !NSApp.windows.contains(where: \.isVisible) else { return false }
        do {
            let home = FileManager.default.homeDirectoryForCurrentUser
            let input = home.appendingPathComponent("Library/Input Methods/\(Self.name)")
            let launcher = [URL(fileURLWithPath: "/Applications"), home.appendingPathComponent("Applications")]
                .map { $0.appendingPathComponent(Self.name) }
                .first { Bundle(url: $0)?.bundleIdentifier == SettingsLauncher.bundleID }
            guard Bundle.main.bundleURL.resolvingSymlinksInPath() == input.resolvingSymlinksInPath(),
                  let launcher, let helper = Bundle.main.url(forResource: "install-bundles", withExtension: "sh"),
                  FileManager.default.isWritableFile(atPath: launcher.deletingLastPathComponent().path) else {
                throw UpdateError.installation
            }
            let stagedHelper = pending.directory.appendingPathComponent("install-bundles.sh")
            if !FileManager.default.fileExists(atPath: stagedHelper.path) {
                try FileManager.default.copyItem(at: helper, to: stagedHelper)
            }
            try FileManager.default.createDirectory(at: failureFile.deletingLastPathComponent(),
                                                    withIntermediateDirectories: true)

            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/bin/bash")
            process.arguments = [stagedHelper.path, pending.directory.appendingPathComponent("payload").path,
                                 input.path, launcher.path, String(ProcessInfo.processInfo.processIdentifier),
                                 pending.version, failureFile.path]
            try process.run()
            status = .installing
            NSApp.terminate(nil)
            return true
        } catch {
            try? FileManager.default.removeItem(at: pending.directory)
            self.pending = nil
            status = .failed(error.localizedDescription)
            return true
        }
    }

    static func fetch(after installedVersion: String) async throws -> (directory: URL, version: String)? {
        let base = repository.appendingPathComponent("releases/latest/download")
        async let manifestData = read(base.appendingPathComponent("nano-update.json"), maxBytes: 8192)
        async let signature = read(base.appendingPathComponent("nano-update.sig"), maxBytes: 64)
        let manifest = try await ReleaseManifest.authenticated(manifestData, signature: signature, publicKey: publicKey)
        guard ReleaseManifest.isStableVersion(installedVersion),
              manifest.version.compare(installedVersion, options: .numeric) == .orderedDescending else { return nil }

        let tag = repository.appendingPathComponent("releases/download/v\(manifest.version)")
        #if arch(arm64)
        let asset = "NANO-MacVietKey-arm64.zip"
        #else
        let asset = "NANO-MacVietKey-arm64.zip"
        throw UpdateError.installation
        #endif
        let (file, response) = try await URLSession.shared.download(from: tag.appendingPathComponent(asset))
        defer { try? FileManager.default.removeItem(at: file) }
        try requireOK(response)
        let fileSize = try file.resourceValues(forKeys: [.fileSizeKey]).fileSize
        guard fileSize == manifest.bytes,
              try manifest.matches(Data(contentsOf: file, options: .mappedIfSafe)) else { throw UpdateError.archive }

        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("nano-update-\(UUID())")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false,
                                                attributes: [.posixPermissions: 0o700])
        let payload = directory.appendingPathComponent("payload")
        do {
            let extract = Process()
            extract.executableURL = URL(fileURLWithPath: "/usr/bin/ditto")
            extract.arguments = ["-x", "-k", file.path, payload.path]
            try extract.run()
            extract.waitUntilExit()
            guard extract.terminationStatus == 0 else { throw UpdateError.archive }
            return (directory, manifest.version)
        } catch {
            try? FileManager.default.removeItem(at: directory)
            throw error
        }
    }

    private static func read(_ url: URL, maxBytes: Int) async throws -> Data {
        let (bytes, response) = try await URLSession.shared.bytes(from: url)
        try requireOK(response)
        var data = Data()
        for try await byte in bytes {
            guard data.count < maxBytes else { throw UpdateError.download }
            data.append(byte)
        }
        return data
    }

    private static func requireOK(_ response: URLResponse) throws {
        guard let response = response as? HTTPURLResponse, response.statusCode == 200,
              response.url?.scheme == "https" else { throw UpdateError.download }
    }
}
