import Foundation

public enum InputMethod: String, CaseIterable, Sendable {
    case telex
    case vni
}

public enum ToneStyle: String, CaseIterable, Sendable {
    case modern
    case traditional
}

public struct VietnameseComposer {
    private enum Tone: UnicodeScalar {
        case acute = "\u{0301}"
        case grave = "\u{0300}"
        case hook = "\u{0309}"
        case tilde = "\u{0303}"
        case dot = "\u{0323}"
    }

    private struct Letter {
        let original: Character
        let base: Character
        var shaped: Character?

        init(_ original: Character) {
            self.original = original
            base = original.lowercased().first ?? original
        }

        var rendered: Character {
            guard let shaped else { return original }
            return original.isUppercase ? (shaped.uppercased().first ?? shaped) : shaped
        }
    }

    private static let vowels: Set<Character> = ["a", "e", "i", "o", "u", "y"]
    private static let onsets: Set<String> = [
        "", "b", "c", "ch", "d", "đ", "g", "gh", "gi", "h", "k", "kh", "l", "m",
        "n", "ng", "ngh", "nh", "p", "ph", "q", "qu", "r", "s", "t", "th", "tr", "v", "x",
    ]
    private static let codas: Set<String> = ["", "c", "ch", "m", "n", "ng", "nh", "p", "t"]
    private static let telexTones: [Character: Tone] = ["s": .acute, "f": .grave, "r": .hook, "x": .tilde, "j": .dot]
    private static let vniTones: [Character: Tone] = ["1": .acute, "2": .grave, "3": .hook, "4": .tilde, "5": .dot]
    private static let circumflexes: [Character: Character] = ["a": "â", "e": "ê", "o": "ô"]
    private static let quickOnsets: [Character: Character] = [
        "c": "h", "g": "i", "k": "h", "n": "g", "p": "h", "q": "u", "t": "h",
    ]

    public let method: InputMethod
    public let toneStyle: ToneStyle
    public let restoresForeignWords: Bool
    public let quickTelex: Bool
    private var letters: [Letter] = []
    private var tone: Tone?
    private var suppressedHorn = false
    private var rawKeys: [Character]? = []
    private var keepsLiteral = false

    public init(method: InputMethod = .telex, toneStyle: ToneStyle = .modern, restoresForeignWords: Bool = true,
                quickTelex: Bool = false) {
        self.method = method
        self.toneStyle = toneStyle
        self.restoresForeignWords = restoresForeignWords
        self.quickTelex = quickTelex
    }

    public var text: String {
        literalText ?? composedText
    }

    public var replacementKey: String? {
        keepsLiteral ? nil : rawKeys.map { String($0).lowercased() }
    }

    /// Displays the original keys and keeps subsequent keys literal until the token is reset.
    public mutating func restoreLiteral() -> Bool {
        guard let rawKeys, literalText == nil, String(rawKeys) != composedText else { return false }
        keepsLiteral = true
        return true
    }

    private var composedText: String {
        var rendered = letters.map(\.rendered)
        if let index = openUoIndex {
            rendered[index] = letters[index].original
        }
        if let tone, let index = toneIndex {
            let accented = String(rendered[index]) + String(tone.rawValue)
            rendered[index] = accented.precomposedStringWithCanonicalMapping.first ?? rendered[index]
        }
        return String(rendered)
    }

    private var openUoIndex: Int? {
        guard let first = letters.indices.dropLast().last,
              letters[first].shaped == "ư", letters.last?.shaped == "ơ" else { return nil }
        // Open syllables such as huơ, khuơ, and thuở retain the original u.
        // Keep the underlying pair so adding a coda can still produce ương.
        let onset = String(letters[..<first].map(\.base))
        return ["h", "kh", "th"].contains(onset) ? first : nil
    }

    private var literalText: String? {
        guard let rawKeys else { return nil }
        if keepsLiteral { return String(rawKeys) }
        guard restoresForeignWords, rawKeys.count > letters.count else { return nil }

        let raw = String(rawKeys)
        if EnglishSpelling.recognizes(raw) { return raw }

        // An early modifier may have applied before the rest of a foreign word was typed.
        let hasAccent = tone != nil || letters.contains { $0.shaped != nil }
        return hasAccent && !vowelIndices.isEmpty && !canMarkTone ? raw : nil
    }

    public mutating func append(_ character: Character) {
        if keepsLiteral {
            rawKeys?.append(character)
            return
        }
        // Modifier keys can keep changing one vowel without growing the displayed token.
        if rawKeys?.count == 128 { rawKeys = nil }
        rawKeys?.append(character)

        let key = character.lowercased().first ?? character
        if quickTelex, method == .telex, letters.count == 1, letters[0].base == key,
           let second = Self.quickOnsets[key] {
            letters.append(Letter(character.isUppercase ? Character(second.uppercased()) : second))
            return
        }
        if let newTone = (method == .telex ? Self.telexTones : Self.vniTones)[key], canMarkTone {
            if tone == newTone {
                tone = nil
                letters.append(Letter(character))
            } else {
                tone = newTone
            }
            return
        }
        if (method == .telex && key == "z") || (method == .vni && key == "0") {
            let hasShape = method == .telex && letters.contains { $0.shaped != nil }
            if tone != nil || hasShape {
                tone = nil
                if hasShape {
                    for index in letters.indices {
                        letters[index].shaped = nil
                    }
                }
                return
            }
        }
        if applyShape(for: key, literal: character) {
            return
        }
        letters.append(Letter(character))
        completeHornBeforeCoda()
    }

    public mutating func deleteBackward() {
        if literalText != nil {
            _ = rawKeys?.popLast()
            if rawKeys?.isEmpty == true {
                reset()
            } else {
                keepsLiteral = true
            }
            return
        }

        let hasOneKeyPerLetter = rawKeys?.count == letters.count
        let removedIndex = letters.indices.last
        if removedIndex == toneIndex {
            tone = nil
        }
        _ = letters.popLast()
        suppressedHorn = false
        if hasOneKeyPerLetter {
            _ = rawKeys?.popLast()
        } else if tone == nil && !letters.contains(where: { $0.shaped != nil }) {
            rawKeys = letters.map(\.original)
        } else {
            // Backspace removes the visible letter and preserves the remaining marks.
            // The original modifier keys no longer necessarily describe that spelling.
            rawKeys = nil
        }
    }

    public mutating func reset() {
        letters.removeAll(keepingCapacity: true)
        tone = nil
        suppressedHorn = false
        rawKeys = []
        keepsLiteral = false
    }

    private var vowelIndices: [Int] {
        var indices = letters.indices.filter { Self.vowels.contains(letters[$0].base) }
        if indices.count > 1, indices[0] == 1 {
            if (letters[0].base == "q" && letters[1].base == "u") ||
                (letters[0].base == "g" && letters[1].base == "i") {
                indices.removeFirst()
            }
        }
        return indices
    }

    private var canMarkTone: Bool {
        let indices = vowelIndices
        guard let first = indices.first, let last = indices.last, indices.count <= 3,
              last - first + 1 == indices.count else { return false }
        let onset = String(letters[..<first].map { $0.shaped ?? $0.base })
        let coda = String(letters[(last + 1)...].map(\.base))
        return Self.onsets.contains(onset) && Self.codas.contains(coda)
    }

    private var toneIndex: Int? {
        let indices = vowelIndices
        guard let first = indices.first, let last = indices.last else { return nil }
        if let priority = indices.last(where: { ["ă", "â", "ê", "ô", "ơ"].contains(letters[$0].shaped) }) {
            return priority
        }
        if indices.count == 3 {
            return indices[1]
        }
        if indices.count == 2 {
            let pair = String(indices.map { letters[$0].base })
            if last < letters.count - 1 || (toneStyle == .modern && ["oa", "oe", "uy"].contains(pair)) {
                return last
            }
        }
        return first
    }

    private mutating func applyShape(for key: Character, literal: Character) -> Bool {
        if (method == .telex && key == "d") || (method == .vni && key == "9") {
            guard letters.first?.base == "d",
                  letters.count == 1 || (canMarkTone && vowelIndices.first == 1) else { return false }
            return setShape("đ", at: [0], literal: literal)
        }
        guard canMarkTone else { return false }
        let indices = vowelIndices
        if method == .telex, let circumflex = Self.circumflexes[key],
           let index = indices.last(where: { letters[$0].base == key }) {
            return setShape(circumflex, at: [index], literal: literal)
        }
        if method == .vni && key == "6",
           let index = indices.last(where: { ["a", "e", "o"].contains(letters[$0].base) }),
           let circumflex = Self.circumflexes[letters[index].base] {
            return setShape(circumflex, at: [index], literal: literal)
        }
        if (method == .telex && key == "w") || (method == .vni && key == "7") {
            let hornTargets = indices.filter { ["o", "u"].contains(letters[$0].base) }
            if var index = hornTargets.last {
                if index > 0 && letters[index].base == "u" && hornTargets.contains(index - 1) {
                    index -= 1
                }
                let shape: Character = letters[index].base == "o" ? "ơ" : "ư"
                if index > 0 && letters[index].base == "o" && hornTargets.contains(index - 1) &&
                    letters[index - 1].base == "u" && !suppressedHorn {
                    return setHornPair(at: index, literal: literal)
                }
                return setShape(shape, at: [index], literal: literal)
            }
        }
        if (method == .telex && key == "w") || (method == .vni && key == "8"),
           let index = indices.last(where: { letters[$0].base == "a" }) {
            return setShape("ă", at: [index], literal: literal)
        }
        return false
    }

    private mutating func completeHornBeforeCoda() {
        let vowels = vowelIndices
        guard vowels.count >= 2, let last = vowels.last, last < letters.count - 1,
              canMarkTone, !suppressedHorn, letters[last].base == "o",
              letters[last].shaped == nil, letters[last - 1].shaped == "ư" else { return }
        letters[last].shaped = "ơ"
    }

    private mutating func setShape(_ shape: Character, at indices: [Int], literal: Character) -> Bool {
        if indices.allSatisfy({ letters[$0].shaped == shape }) {
            for index in indices {
                letters[index].shaped = nil
            }
            letters.append(Letter(literal))
        } else {
            for index in indices {
                letters[index].shaped = shape
            }
        }
        return true
    }

    private mutating func setHornPair(at index: Int, literal: Character) -> Bool {
        if letters[index].shaped == "ơ" {
            letters[index - 1].shaped = nil
            letters[index].shaped = nil
            letters.append(Letter(literal))
            suppressedHorn = true
        } else {
            letters[index - 1].shaped = "ư"
            letters[index].shaped = "ơ"
        }
        return true
    }
}
