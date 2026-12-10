import ApplicationServices
import AppKit
import Carbon
import NanoCore

final class KeyboardObserver {
    private let finder: FinderCutController
    private let didToggle: () -> Void
    private let didEnterSecureInput: () -> Void
    private var gesture = CtrlShiftGesture()
    private var tap: CFMachPort?
    private var source: CFRunLoopSource?
    private var allowsFinderInterception = false
    private var shortcutEnabled = false
    private var secureInput = false
    private var allowsEnglishInterception = false
    private let englishComposition = DirectComposition()
    private var englishField: AXUIElement?
    private var capturedEnglishKeys: Set<Int64> = []

    init(finder: FinderCutController, didToggle: @escaping () -> Void,
         didEnterSecureInput: @escaping () -> Void) {
        self.finder = finder
        self.didToggle = didToggle
        self.didEnterSecureInput = didEnterSecureInput
    }

    var canObserveKeyboard: Bool { tap != nil || CGPreflightListenEventAccess() }
    var canControlFinder: Bool { AXIsProcessTrusted() && CGPreflightPostEventAccess() }
    var isObservingKeyboard: Bool { tap.map { CGEvent.tapIsEnabled(tap: $0) } ?? false }
    var isInterceptingForFinder: Bool { allowsFinderInterception && isObservingKeyboard }
    var isFollowingEnglishLayout: Bool { allowsEnglishInterception && isObservingKeyboard && !secureInput }

    func refresh(shortcutEnabled: Bool, followsEnglishLayout: Bool) {
        checkSecureInput()
        if self.shortcutEnabled != shortcutEnabled {
            resetGesture()
            self.shortcutEnabled = shortcutEnabled
        }
        let shouldInterceptFinder = finder.enabled && canControlFinder
        let shouldFollowEnglish = followsEnglishLayout && AXIsProcessTrusted()
        let needsInterception = shouldInterceptFinder || shouldFollowEnglish
        guard shortcutEnabled || needsInterception else {
            stop()
            return
        }
        if tap != nil, shouldInterceptFinder == allowsFinderInterception,
           shouldFollowEnglish == allowsEnglishInterception {
            if let tap, !secureInput && !isObservingKeyboard {
                resetGesture()
                CGEvent.tapEnable(tap: tap, enable: true)
            }
            return
        }

        stop()
        let canListen = CGPreflightListenEventAccess()
        guard !secureInput, needsInterception || canListen else { return }
        let eventTypes: [CGEventType] = [
            .flagsChanged, .keyDown, .keyUp, .leftMouseDown, .rightMouseDown, .otherMouseDown,
            .leftMouseUp, .rightMouseUp, .otherMouseUp,
        ]
        let mask = eventTypes.reduce(CGEventMask(0)) { $0 | (1 << $1.rawValue) }
        let callback: CGEventTapCallBack = { _, type, event, context in
            guard let context else { return Unmanaged.passUnretained(event) }
            let observer = Unmanaged<KeyboardObserver>.fromOpaque(context).takeUnretainedValue()
            return observer.receive(event, type: type) ? nil : Unmanaged.passUnretained(event)
        }
        allowsFinderInterception = shouldInterceptFinder
        allowsEnglishInterception = shouldFollowEnglish
        tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap, place: .tailAppendEventTap,
            options: needsInterception ? .defaultTap : .listenOnly,
            eventsOfInterest: mask, callback: callback,
            userInfo: Unmanaged.passUnretained(self).toOpaque()
        )
        if tap == nil, needsInterception {
            allowsFinderInterception = false
            allowsEnglishInterception = false
            if shortcutEnabled, canListen {
                tap = CGEvent.tapCreate(
                    tap: .cgSessionEventTap, place: .tailAppendEventTap, options: .listenOnly,
                    eventsOfInterest: mask, callback: callback,
                    userInfo: Unmanaged.passUnretained(self).toOpaque()
                )
            }
        }
        guard let tap else { return }
        let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        self.source = source
        resetGesture()
        CGEvent.tapEnable(tap: tap, enable: true)
    }

    func stop() {
        if let tap {
            CGEvent.tapEnable(tap: tap, enable: false)
            CFMachPortInvalidate(tap)
        }
        if let source {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
        }
        source = nil
        tap = nil
        allowsFinderInterception = false
        allowsEnglishInterception = false
        resetEnglishComposition()
        capturedEnglishKeys.removeAll()
        finder.reset()
        gesture.reset()
    }

    func resetGesture() {
        let flags = CGEventSource.flagsState(.combinedSessionState)
        if !flags.intersection([.maskControl, .maskShift]).isEmpty {
            gesture.requireRelease()
        } else {
            gesture.reset()
        }
    }

    private func checkSecureInput() {
        let current = IsSecureEventInputEnabled()
        if current != secureInput {
            resetGesture()
        }
        if current && !secureInput {
            finder.reset()
            resetEnglishComposition()
            capturedEnglishKeys.removeAll()
            didEnterSecureInput()
        }
        secureInput = current
    }

    private func receive(_ event: CGEvent, type: CGEventType) -> Bool {
        checkSecureInput()
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            resetGesture()
            finder.reset()
            resetEnglishComposition()
            capturedEnglishKeys.removeAll()
            if let tap {
                CGEvent.tapEnable(tap: tap, enable: true)
            }
            return false
        }
        guard !secureInput else { return false }
        if shortcutEnabled && type == .flagsChanged {
            let key = event.getIntegerValueField(.keyboardEventKeycode)
            let chordKeys = [kVK_Control, kVK_RightControl, kVK_Shift, kVK_RightShift]
            let mouseHeld = [CGMouseButton.left, .right, .center].contains {
                CGEventSource.buttonState(.combinedSessionState, button: $0)
            }
            if gesture.modifiersChanged(modifiers(from: event.flags),
                                        isChordKey: !mouseHeld && chordKeys.contains(Int(key))) {
                didToggle()
            }
        } else if shortcutEnabled {
            gesture.interrupt()
        }
        if allowsFinderInterception && finder.handle(event: event, type: type) {
            resetEnglishComposition()
            return true
        }
        return allowsEnglishInterception && handleEnglishLayout(event, type: type)
    }

    func resetEnglishComposition() {
        englishComposition.reset()
        englishField = nil
    }

    private func handleEnglishLayout(_ event: CGEvent, type: CGEventType) -> Bool {
        let key = event.getIntegerValueField(.keyboardEventKeycode)
        if type == .keyUp { return capturedEnglishKeys.remove(key) != nil }
        if type == .flagsChanged { return false }
        guard type == .keyDown, InputSource.currentRoute == .englishLayout,
              let keyEvent = NSEvent(cgEvent: event), keyEvent.isPlainKey,
              let field = AccessibleTextClient.focused(), field.isEditable else {
            resetEnglishComposition()
            return false
        }
        if englishField.map({ CFEqual($0, field.element) }) != true {
            resetEnglishComposition()
            englishField = field.element
        }
        let settings = AppSettings.shared
        let handled = englishComposition.handle(
            keyEvent, client: field, settings: settings.typing(for: field.bundleID),
            allowsSuggestion: settings.compatibilityEnabled && field.supportsAutocomplete
        )
        if handled { capturedEnglishKeys.insert(key) }
        return handled
    }

    private func modifiers(from flags: CGEventFlags) -> CtrlShiftGesture.Modifiers {
        let flagsByModifier: [(CGEventFlags, CtrlShiftGesture.Modifiers)] = [
            (.maskControl, .control), (.maskShift, .shift), (.maskAlternate, .option),
            (.maskCommand, .command), (.maskSecondaryFn, .function),
        ]
        return flagsByModifier.reduce(into: []) { modifiers, item in
            if flags.contains(item.0) {
                modifiers.insert(item.1)
            }
        }
    }
}
