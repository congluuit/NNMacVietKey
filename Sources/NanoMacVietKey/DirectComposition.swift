import AppKit
import Carbon

protocol DirectTextClient {
    func selectedRange() -> NSRange?
    func text(in range: NSRange) -> String?
    func replace(_ range: NSRange, with text: String) -> Bool
}

final class DirectComposition {
    private var session = TypingSession()
    private var wordStart: Int?
    private var capitalization = SentenceCapitalization()

    var hasWord: Bool { wordStart != nil }

    func handle(_ event: NSEvent, client: DirectTextClient, settings: TypingConfiguration,
                allowsSuggestion: Bool) -> Bool {
        guard settings.isVietnamese, let selection = client.selectedRange(),
              selection.location < NSNotFound - selection.length else {
            reset()
            return false
        }

        var previous = session.text
        var range = selection
        if let start = wordStart {
            let owned = NSRange(location: start, length: previous.utf16.count)
            if NSMaxRange(owned) == selection.location,
               (selection.length == 0 || allowsSuggestion),
               client.text(in: owned) == previous {
                range = NSRange(location: start, length: owned.length + selection.length)
            } else {
                reset()
                previous = ""
            }
        }

        let shouldCapitalize = settings.capitalizesSentences && capitalization.shouldCapitalize(event)
        let input = shouldCapitalize ? event.uppercasedLetter() ?? event : event
        guard let composed = session.edit(for: input, settings: settings) else {
            let expansion = event.isPlainSpace && !previous.isEmpty
                ? session.replacementKey.flatMap { settings.replacements[$0] } : nil
            session.reset()
            wordStart = nil
            capitalization.observe(event)
            guard let expansion else { return false }
            return client.replace(range, with: expansion + " ")
        }

        capitalization.observe(event)
        let ordinaryAppend = composed == previous + (event.characters ?? "")
        let ordinaryDelete = event.keyCode == kVK_Delete && selection.length == 0 &&
            composed == String(previous.dropLast())
        if ordinaryAppend || ordinaryDelete {
            wordStart = composed.isEmpty ? nil : range.location
            return false
        }

        guard client.replace(range, with: composed) else {
            reset()
            return false
        }
        wordStart = composed.isEmpty ? nil : range.location
        return true
    }

    func reset() {
        session.reset()
        wordStart = nil
        capitalization.reset()
    }
}

struct SentenceCapitalization {
    private var boundary = false
    private var pending = false

    func shouldCapitalize(_ event: NSEvent) -> Bool {
        pending && event.isPlainKey && event.characters?.range(of: "^[a-z]$", options: .regularExpression) != nil
    }

    mutating func observe(_ event: NSEvent) {
        guard event.isPlainKey else { reset(); return }
        if [kVK_Return, kVK_ANSI_KeypadEnter].contains(Int(event.keyCode)) {
            boundary = true
            pending = true
        } else if let text = event.characters, [".", "!", "?"].contains(text) {
            boundary = true
            pending = false
        } else if event.isPlainSpace {
            pending = boundary
        } else {
            reset()
        }
    }

    mutating func reset() {
        boundary = false
        pending = false
    }
}

extension NSEvent {
    var isPlainKey: Bool {
        type == .keyDown && modifierFlags.intersection([.command, .control, .option, .function]).isEmpty
    }

    var isPlainSpace: Bool { isPlainKey && characters == " " }

    func uppercasedLetter() -> NSEvent? {
        guard let text = characters?.uppercased() else { return nil }
        return .keyEvent(with: .keyDown, location: locationInWindow, modifierFlags: modifierFlags,
                         timestamp: timestamp, windowNumber: windowNumber, context: nil, characters: text,
                         charactersIgnoringModifiers: text, isARepeat: isARepeat, keyCode: keyCode)
    }
}
