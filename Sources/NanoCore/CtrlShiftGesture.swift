public struct CtrlShiftGesture {
    public struct Modifiers: OptionSet, Sendable {
        public let rawValue: UInt8

        public init(rawValue: UInt8) {
            self.rawValue = rawValue
        }

        public static let control = Modifiers(rawValue: 1 << 0)
        public static let shift = Modifiers(rawValue: 1 << 1)
        public static let option = Modifiers(rawValue: 1 << 2)
        public static let command = Modifiers(rawValue: 1 << 3)
        public static let function = Modifiers(rawValue: 1 << 4)
    }

    private static let chord: Modifiers = [.control, .shift]
    private var held: Modifiers = []
    private var sawChord = false
    private var cancelled = false
    private var awaitingRelease = false

    public init() {}

    public mutating func modifiersChanged(_ modifiers: Modifiers, isChordKey: Bool = true) -> Bool {
        if awaitingRelease {
            if modifiers.isEmpty {
                awaitingRelease = false
            }
            return false
        }
        if !isChordKey || !modifiers.subtracting(Self.chord).isEmpty {
            cancelled = true
        }
        if modifiers == Self.chord {
            if sawChord && held != Self.chord {
                cancelled = true
            }
            sawChord = true
        }
        held = modifiers
        guard modifiers.isEmpty else { return false }
        let shouldToggle = sawChord && !cancelled
        sawChord = false
        cancelled = false
        return shouldToggle
    }

    public mutating func interrupt() {
        if !held.isEmpty {
            cancelled = true
        }
    }

    public mutating func reset() {
        held = []
        sawChord = false
        cancelled = false
        awaitingRelease = false
    }

    public mutating func requireRelease() {
        reset()
        awaitingRelease = true
    }
}
