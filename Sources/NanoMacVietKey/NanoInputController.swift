import AppKit
import Carbon
import InputMethodKit

@objc(NanoInputController)
final class NanoInputController: IMKInputController {
    private static weak var composingController: NanoInputController?
    private let composition = EditorComposition()
    static var isComposing: Bool { composingController != nil }

    static func finishActiveComposition() {
        guard let controller = composingController else { return }
        controller.commitComposition(controller.client())
    }

    static func forgetActiveComposition() {
        composingController?.composition.abandon()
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

        let handled = composition.handle(event, client: editor,
                                         settings: AppSettings.shared.typing(for: client.bundleIdentifier()))
        if composition.hasWord {
            Self.composingController = self
        } else {
            relinquishActiveComposition()
        }
        return handled
    }

    override func commitComposition(_ sender: Any!) {
        guard let client = sender as? IMKTextInput, !isSecure(client) else {
            composition.abandon()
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

    func markedRange() -> NSRange { client.markedRange() }
    func selectedRange() -> NSRange { client.selectedRange() }

    func setMarkedText(_ text: String, caret: Int) {
        // An implicit replacement keeps all edits inside the client's own marked text.
        client.setMarkedText(text, selectionRange: NSRange(location: caret, length: 0), replacementRange: activeMark)
    }

    func insertText(_ text: String) {
        client.insertText(text, replacementRange: activeMark)
    }
}
