import AppKit
import Carbon

protocol CompositionTextClient {
    func markedRange() -> NSRange
    func selectedRange() -> NSRange
    func setMarkedText(_ text: String, caret: Int)
    func insertText(_ text: String)
}

final class EditorComposition {
    private var session = TypingSession()
    private var ownership: MarkedTextOwnership?
    private var abandonedMark = false
    private var capitalization = SentenceCapitalization()

    var hasWord: Bool { ownership != nil }

    @discardableResult
    func handle(_ event: NSEvent, client: any CompositionTextClient, settings: TypingConfiguration) -> Bool {
        let marked = activeMark(in: client)
        if abandonedMark {
            if marked.location == NSNotFound,
               client.selectedRange().location != NSNotFound || isWordBoundary(event) {
                abandonedMark = false
            }
            return false
        }
        guard settings.isVietnamese || hasWord else {
            capitalization.reset()
            return false
        }

        let selected = client.selectedRange()
        if hasWord && !checkOwnership(marked: marked, selected: selected) {
            clear()
            capitalization.reset()
        }
        if !hasWord && marked.location != NSNotFound {
            return false
        }

        let uppercase = settings.capitalizesSentences && selected.length == 0 &&
            capitalization.shouldCapitalize(event)
        let input = uppercase ? event.uppercasedLetter() ?? event : event
        capitalization.observe(event)
        guard let edit = session.edit(for: input, settings: settings) else {
            if hasWord && settings.isVietnamese, let separator = inlineSeparator(event) {
                let expansion = separator == " "
                    ? session.replacementKey.flatMap { settings.replacements[$0] } : nil
                commitOwnedWord(in: client, replacement: expansion, suffix: separator)
                return true
            }
            if hasWord {
                commitOwnedWord(in: client)
            }
            return false
        }

        if !hasWord {
            ownership = MarkedTextOwnership(selection: selected)
        }
        if edit.isEmpty {
            clear()
        }
        client.setMarkedText(edit, caret: edit.utf16.count)
        return true
    }

    func finish(in client: any CompositionTextClient) {
        capitalization.reset()
        guard hasWord else { return }
        if checkOwnership(marked: activeMark(in: client), selected: client.selectedRange()) {
            commitOwnedWord(in: client)
        } else {
            clear()
        }
    }

    func abandon() {
        abandonedMark = abandonedMark || hasWord
        clear()
        capitalization.reset()
    }

    private func clear() {
        ownership = nil
        session.reset()
    }

    private func activeMark(in client: any CompositionTextClient) -> NSRange {
        let range = client.markedRange()
        // AppKit may report an empty marked range at the caret when no text is marked.
        return range.length == 0 ? NSRange(location: NSNotFound, length: 0) : range
    }

    private func checkOwnership(marked: NSRange, selected: NSRange) -> Bool {
        ownership?.stillOwns(marked: marked, selected: selected, textLength: session.text.utf16.count) == true
    }

    private func commitOwnedWord(in client: any CompositionTextClient, replacement: String? = nil,
                                 suffix: String = "") {
        let text = replacement ?? session.text
        // A native commit can synchronously call back into InputMethodKit.
        clear()
        if !text.isEmpty {
            client.insertText(text + suffix)
        }
    }

    private func isWordBoundary(_ event: NSEvent) -> Bool {
        guard isUnmodifiedTextKey(event) else { return false }
        return [kVK_Return, kVK_ANSI_KeypadEnter, kVK_Tab].contains(Int(event.keyCode)) ||
            inlineSeparator(event) != nil
    }

    private func isUnmodifiedTextKey(_ event: NSEvent) -> Bool {
        event.type == .keyDown && event.modifierFlags.intersection([.command, .control, .option, .function]).isEmpty
    }

    private func inlineSeparator(_ event: NSEvent) -> String? {
        guard isUnmodifiedTextKey(event),
              let characters = event.characters, characters.unicodeScalars.count == 1,
              let scalar = characters.unicodeScalars.first,
              (32...47).contains(scalar.value) || (58...64).contains(scalar.value) ||
              (91...96).contains(scalar.value) || (123...126).contains(scalar.value) else { return nil }
        return characters
    }
}
