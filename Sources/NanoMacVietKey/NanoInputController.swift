import AppKit
import Carbon
import InputMethodKit

@objc(NanoInputController)
final class NanoInputController: IMKInputController {
    private static weak var composingController: NanoInputController?
    private let composition = EditorComposition()
    private let direct = DirectComposition()
    private var isApplyingEdit = false
    static var isComposing: Bool { composingController != nil }

    static func finishActiveComposition() {
        guard let controller = composingController else { return }
        controller.commitComposition(controller.client())
    }

    static func forgetActiveComposition() {
        composingController?.composition.abandon()
        composingController?.direct.reset()
        composingController = nil
    }

    override func recognizedEvents(_ sender: Any!) -> Int {
        Int(NSEvent.EventTypeMask.keyDown.rawValue)
    }

    override func menu() -> NSMenu! {
        (NSApp.delegate as? AppDelegate)?.inputMethodMenu()
    }

    override func handle(_ event: NSEvent!, client sender: Any!) -> Bool {
        guard let client = sender as? IMKTextInput else { return false }
        guard !isSecure(client) else {
            Self.forgetActiveComposition()
            composition.abandon()
            return false
        }
        let editor = InputMethodEditor(client: client)
        guard let event else {
            finish(in: editor)
            return false
        }

        let settings = AppSettings.shared
        let application = client.bundleIdentifier()
        let typing = settings.typing(for: application)
        let handled: Bool
        let directEditor = DirectInputMethodEditor(editor: editor)
        // Codex can report a marked range after the composer has cleared it.
        let requiresDirectEditing = Compatibility.requiresDirectEditing(application)
        isApplyingEdit = true
        defer { isApplyingEdit = false }
        if settings.compatibilityEnabled, Compatibility.usesNativeDirectEditing(application),
           !composition.hasWord,
           requiresDirectEditing || (editor.markedRange().length == 0 && (direct.hasWord || directEditor.canReadText)) {
            handled = direct.handle(event, client: directEditor, settings: typing,
                                    allowsSuggestion: !requiresDirectEditing && !Compatibility.isTerminal(application))
        } else {
            direct.reset()
            handled = composition.handle(event, client: editor, settings: typing)
        }
        if composition.hasWord || direct.hasWord {
            Self.composingController = self
        } else {
            relinquishActiveComposition()
        }
        return handled
    }

    override func commitComposition(_ sender: Any!) {
        guard !isApplyingEdit else { return }
        guard let client = sender as? IMKTextInput, !isSecure(client) else {
            composition.abandon()
            direct.reset()
            relinquishActiveComposition()
            return
        }
        finish(in: InputMethodEditor(client: client))
    }

    override func deactivateServer(_ sender: Any!) {
        commitComposition(sender)
        super.deactivateServer(sender)
    }

    private func isSecure(_ client: IMKTextInput) -> Bool {
        IsSecureEventInputEnabled() || client.bundleIdentifier() == "com.apple.SecurityAgent"
    }

    private func finish(in editor: InputMethodEditor) {
        direct.reset()
        composition.finish(in: editor)
        relinquishActiveComposition()
    }

    private func relinquishActiveComposition() {
        if Self.composingController === self {
            Self.composingController = nil
        }
    }
}

private struct InputMethodEditor: CompositionTextClient {
    let client: IMKTextInput
    private let activeMark = NSRange(location: NSNotFound, length: 0)

    func markedRange() -> NSRange {
        let range = client.markedRange()
        return range.location == NSNotFound ? activeMark : range
    }
    func selectedRange() -> NSRange { client.selectedRange() }

    func setMarkedText(_ text: String, caret: Int) {
        // An implicit replacement keeps all edits inside the client's own marked text.
        client.setMarkedText(text, selectionRange: NSRange(location: caret, length: 0), replacementRange: activeMark)
    }

    func insertText(_ text: String) {
        client.insertText(text, replacementRange: activeMark)
    }
}

private struct DirectInputMethodEditor: DirectTextClient {
    let editor: InputMethodEditor

    var canReadText: Bool {
        guard let selection = selectedRange() else { return false }
        let index = max(0, selection.location - 1)
        let length = selection.location == 0 ? 0 : 1
        return text(in: NSRange(location: index, length: length))?.utf16.count == length
    }

    func selectedRange() -> NSRange? {
        let range = editor.selectedRange()
        return range.location == NSNotFound ? nil : range
    }

    func text(in range: NSRange) -> String? {
        editor.client.attributedSubstring(from: range)?.string
    }

    func replace(_ range: NSRange, with text: String) -> Bool {
        editor.client.insertText(text, replacementRange: range)
        return true
    }
}
