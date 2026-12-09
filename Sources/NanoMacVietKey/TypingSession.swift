import AppKit
import Carbon
import VietnameseCore

struct TypingConfiguration {
    var isVietnamese = true
    var method = InputMethod.telex
    var toneStyle = ToneStyle.modern
    var restoresForeignWords = true
    var quickTelex = false
    var capitalizesSentences = false
    var replacements: [String: String] = [:]
}

struct TypingSession {
    private var composer = VietnameseComposer()
    var text: String { composer.text }
    var replacementKey: String? { composer.replacementKey }

    mutating func edit(for event: NSEvent, settings: TypingConfiguration) -> String? {
        guard event.type == .keyDown, settings.isVietnamese,
              event.modifierFlags.intersection([.command, .control, .option, .function]).isEmpty else {
            return nil
        }
        if composer.method != settings.method || composer.toneStyle != settings.toneStyle ||
            composer.restoresForeignWords != settings.restoresForeignWords || composer.quickTelex != settings.quickTelex {
            guard text.isEmpty else { return nil }
            composer = VietnameseComposer(method: settings.method, toneStyle: settings.toneStyle,
                                          restoresForeignWords: settings.restoresForeignWords, quickTelex: settings.quickTelex)
        }
        if event.keyCode == kVK_Delete {
            guard !text.isEmpty, !event.modifierFlags.contains(.shift) else { return nil }
            composer.deleteBackward()
            return text
        }
        if event.keyCode == kVK_Escape {
            guard !event.modifierFlags.contains(.shift), composer.restoreLiteral() else { return nil }
            return text
        }
        guard let characters = event.characters, characters.unicodeScalars.count == 1,
              let value = characters.unicodeScalars.first?.value, let character = characters.first,
              (65...90).contains(value) || (97...122).contains(value) ||
                (settings.method == .vni && !text.isEmpty && (48...57).contains(value)),
              text.utf16.count < 64 else { return nil }
        composer.append(character)
        return text
    }

    mutating func reset() {
        composer.reset()
    }
}
