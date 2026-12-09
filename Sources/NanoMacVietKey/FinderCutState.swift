import Foundation

struct FinderCutState {
    enum Phase: Equatable {
        case idle
        case waiting
        case ready
    }

    struct FileURLs: Equatable {
        private let paths: Set<Data>

        var count: Int { paths.count }

        init?(_ urls: [URL]) {
            guard !urls.isEmpty else { return nil }
            var paths: Set<Data> = []
            for url in urls {
                guard let path = Self.localPath(url), paths.insert(path).inserted else { return nil }
            }
            self.paths = paths
        }

        private static func localPath(_ url: URL) -> Data? {
            guard url.isFileURL,
                  url.baseURL == nil,
                  !(url as NSURL).isFileReferenceURL(),
                  let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
                  components.host.map({ $0.isEmpty || $0.lowercased() == "localhost" }) ?? true,
                  components.user == nil, components.password == nil, components.port == nil,
                  components.query == nil, components.fragment == nil,
                  !components.percentEncodedPath.localizedCaseInsensitiveContains("%2f") else { return nil }

            let path = url.path
            guard path.hasPrefix("/"), !path.utf8.contains(0) else { return nil }

            // Compare paths byte for byte, including on volumes with case-sensitive names.
            // Dot segments could point through a symlink and change the path's meaning.
            let segments = path.split(separator: "/", omittingEmptySubsequences: false)
            guard !segments.contains("."), !segments.contains("..") else { return nil }
            return Data(path.utf8)
        }
    }

    private(set) var phase: Phase = .idle
    private(set) var requestID: UInt64 = 0
    private var expectedFiles: FileURLs?
    private var clipboardGeneration: Int?

    @discardableResult
    mutating func begin(_ files: FileURLs) -> UInt64 {
        reset()
        expectedFiles = files
        phase = .waiting
        return requestID
    }

    mutating func recordClipboardBaseline(_ generation: Int, for id: UInt64) {
        guard id == requestID, phase == .waiting, clipboardGeneration == nil else { return }
        clipboardGeneration = generation
    }

    @discardableResult
    mutating func confirm(_ files: FileURLs?, generation: Int, for id: UInt64) -> Bool {
        guard id == requestID, phase == .waiting,
              let baseline = clipboardGeneration, generation != baseline,
              let files, files == expectedFiles else { return false }
        clipboardGeneration = generation
        phase = .ready
        return true
    }

    mutating func consume(_ files: FileURLs?, generation: Int, for id: UInt64) -> Bool {
        guard id == requestID, phase == .ready else { return false }
        let matches = files != nil && files == expectedFiles && isReady(at: generation, for: id)
        reset()
        return matches
    }

    func isReady(at generation: Int, for id: UInt64) -> Bool {
        id == requestID && phase == .ready && generation == clipboardGeneration
    }

    mutating func reset() {
        requestID &+= 1
        expectedFiles = nil
        clipboardGeneration = nil
        phase = .idle
    }
}
