import AppKit
import Carbon

final class FinderCutController {
    private static let eventMarker: Int64 = 0x4E4D564B46494E44
    private static let shortcutModifiers: CGEventFlags = [
        .maskCommand, .maskAlternate, .maskControl, .maskShift, .maskSecondaryFn
    ]

    private let feedback: (String) -> Void
    private var state = FinderCutState()
    private var capturedKeys: Set<CGKeyCode> = []
    private var sourcePID: pid_t?
    private var pasteQueued = false
    var hasPendingCut: Bool { state.phase != .idle }

    var enabled = false {
        didSet {
            if !enabled { reset() }
        }
    }

    init(feedback: @escaping (String) -> Void) {
        self.feedback = feedback
    }

    func reset() {
        cancelCut()
        capturedKeys.removeAll()
    }

    func handle(event: CGEvent, type: CGEventType) -> Bool {
        guard enabled, event.getIntegerValueField(.eventSourceUserData) != Self.eventMarker,
              type == .keyDown || type == .keyUp else { return false }
        let key = CGKeyCode(event.getIntegerValueField(.keyboardEventKeycode))
        if type == .keyUp { return capturedKeys.remove(key) != nil }

        let modifiers = event.flags.intersection(Self.shortcutModifiers)
        if key == kVK_Escape {
            cancelCut()
            return false
        }
        if event.getIntegerValueField(.keyboardEventAutorepeat) != 0 {
            return capturedKeys.contains(key)
        }
        guard modifiers == .maskCommand, let shortcut = Self.shortcutKey(for: event) else { return false }

        switch shortcut {
        case "c":
            cancelCut()
            return false
        case "x":
            cancelCut()
            let reader = FinderFileView.Reader()
            guard !IsSecureEventInputEnabled(),
                  let view = FinderFileView.focused(using: reader, needsDirectory: false),
                  let selection = view.selection(using: reader) else { return false }
            if case .files(let files) = selection {
                let id = state.begin(files)
                sourcePID = view.pid
                DispatchQueue.main.async { [weak self] in
                    self?.copy(files, in: view, for: id)
                }
            } else {
                let id = state.requestID
                DispatchQueue.main.async { [weak self] in
                    guard let self, self.enabled, self.state.requestID == id,
                          FinderFileView.frontmostPID == view.pid else { return }
                    self.feedback("Hãy chọn tệp hoặc thư mục trước.")
                }
            }
        case "v":
            guard state.phase != .idle, !IsSecureEventInputEnabled(),
                  let view = FinderFileView.focused(using: .init(), needsDirectory: state.phase == .ready),
                  view.pid == sourcePID else { return false }
            let id = state.requestID
            if state.phase == .waiting {
                DispatchQueue.main.async { [weak self] in
                    guard let self, self.enabled, self.state.requestID == id,
                          FinderFileView.frontmostPID == view.pid else { return }
                    self.feedback("Chưa sẵn sàng. Hãy nhấn lại Command + V.")
                }
            } else if !pasteQueued {
                pasteQueued = true
                DispatchQueue.main.async { [weak self] in
                    self?.paste(key: key, in: view, for: id)
                }
            }
        default:
            return false
        }

        capturedKeys.insert(key)
        return true
    }

    private func cancelCut() {
        state.reset()
        sourcePID = nil
        pasteQueued = false
    }

    private func copy(_ files: FinderCutState.FileURLs, in view: FinderFileView, for id: UInt64) {
        guard state.requestID == id, state.phase == .waiting else { return }
        let reader = FinderFileView.Reader()
        guard !IsSecureEventInputEnabled(),
              let current = FinderFileView.focused(using: reader, needsDirectory: false),
              current.matches(view), current.selection(using: reader) == .files(files),
              let copy = Self.makeKeystroke(key: CGKeyCode(kVK_ANSI_C), flags: .maskCommand, character: "c") else {
            cancelCut()
            return
        }

        let baseline = NSPasteboard.general.changeCount
        state.recordClipboardBaseline(baseline, for: id)
        guard Self.post(copy, to: view.pid) else {
            cancelCut()
            return
        }

        confirmCopy(files, baseline: baseline, for: id, until: .now() + .milliseconds(500))
    }

    private func confirmCopy(_ files: FinderCutState.FileURLs, baseline: Int, for id: UInt64,
                             until deadline: DispatchTime) {
        guard state.requestID == id, state.phase == .waiting else { return }
        guard DispatchTime.now() < deadline, !IsSecureEventInputEnabled() else {
            let showFeedback = !IsSecureEventInputEnabled() && FinderFileView.frontmostPID == sourcePID
            cancelCut()
            if showFeedback { feedback("Không xác nhận được các mục đã chọn để di chuyển.") }
            return
        }

        let clipboard = NSPasteboard.general
        let generation = clipboard.changeCount
        if generation != baseline, let contents = Self.fileURLs(on: clipboard, generation: generation),
           state.confirm(contents, generation: generation, for: id) {
            if FinderFileView.frontmostPID == sourcePID {
                feedback("Đã chọn \(files.count) mục để di chuyển. Nhấn Command + V ở thư mục đích.")
            }
            return
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + .milliseconds(20)) { [weak self] in
            self?.confirmCopy(files, baseline: baseline, for: id, until: deadline)
        }
    }

    private func paste(key: CGKeyCode, in view: FinderFileView, for id: UInt64) {
        guard state.requestID == id, state.phase == .ready else { return }
        let clipboard = NSPasteboard.general
        let generation = clipboard.changeCount
        let files = state.isReady(at: generation, for: id)
            ? Self.fileURLs(on: clipboard, generation: generation) : nil

        guard !IsSecureEventInputEnabled(),
              let current = FinderFileView.focused(using: .init(), needsDirectory: true),
              current.matches(view) else {
            pasteQueued = false
            return
        }

        let matches = state.consume(files, generation: generation, for: id)
        sourcePID = nil
        pasteQueued = false
        if matches,
           let move = Self.makeKeystroke(key: key, flags: [.maskCommand, .maskAlternate], character: "v"),
           clipboard.changeCount == generation {
            _ = Self.post(move, to: view.pid)
        } else if let normalPaste = Self.makeKeystroke(key: key, flags: .maskCommand, character: "v") {
            _ = Self.post(normalPaste, to: view.pid)
        }
    }

    private static func fileURLs(on clipboard: NSPasteboard, generation: Int) -> FinderCutState.FileURLs? {
        if #available(macOS 15.4, *), clipboard.accessBehavior == .alwaysDeny { return nil }
        guard let items = clipboard.pasteboardItems, !items.isEmpty else { return nil }
        var urls: [URL] = []
        for item in items {
            guard let string = item.string(forType: .fileURL), let url = URL(string: string) else { return nil }
            urls.append(url)
        }
        guard clipboard.changeCount == generation else { return nil }
        return FinderCutState.FileURLs(urls)
    }

    private static func shortcutKey(for event: CGEvent) -> String? {
        NSEvent(cgEvent: event)?.charactersIgnoringModifiers?.lowercased()
    }

    private static func makeKeystroke(key: CGKeyCode, flags: CGEventFlags, character: String) -> [CGEvent]? {
        guard let source = CGEventSource(stateID: .privateState),
              let down = CGEvent(keyboardEventSource: source, virtualKey: key, keyDown: true),
              let up = CGEvent(keyboardEventSource: source, virtualKey: key, keyDown: false) else { return nil }
        for event in [down, up] {
            event.flags = flags
            event.setIntegerValueField(.eventSourceUserData, value: eventMarker)
        }
        guard shortcutKey(for: down) == character else { return nil }
        return [down, up]
    }

    @discardableResult
    private static func post(_ events: [CGEvent], to pid: pid_t) -> Bool {
        guard FinderFileView.frontmostPID == pid, !IsSecureEventInputEnabled() else { return false }
        for event in events { event.postToPid(pid) }
        return true
    }
}
