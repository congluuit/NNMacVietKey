import AppKit
import ApplicationServices

enum Compatibility {
    static func usesNativeDirectEditing(_ bundleID: String?) -> Bool {
        guard let id = bundleID?.lowercased() else { return false }
        return requiresDirectEditing(id) || id.hasPrefix("com.google.chrome") || id == "company.thebrowser.browser" ||
            usesDirectEditing(bundleID: id, role: nil, subrole: nil, roleDescription: nil) || isTerminal(id)
    }

    static func requiresDirectEditing(_ bundleID: String?) -> Bool {
        bundleID?.caseInsensitiveCompare("com.openai.codex") == .orderedSame
    }

    static func usesDirectEditing(bundleID: String?, role: String?, subrole: String?,
                                  roleDescription: String?, identifier: String? = nil) -> Bool {
        guard let bundleID else { return false }
        let id = bundleID.lowercased()
        if id == "com.apple.spotlight" { return true }
        if id.hasPrefix("com.jetbrains.") || id == "com.google.android.studio" { return true }
        if id == "com.anthropic.claudefordesktop" || id == "com.anthropic.claudecode" { return true }
        let browser = id == "company.thebrowser.browser" || id.hasPrefix("com.google.chrome") ||
            id == "com.apple.safari" || id.hasPrefix("org.mozilla.firefox") || id.hasPrefix("com.microsoft.edgemac")
        guard browser else { return false }
        return role == kAXComboBoxRole || subrole == kAXSearchFieldSubrole ||
            (id.hasPrefix("com.google.chrome") && identifier == "view_1012") ||
            (role == kAXTextFieldRole && roleDescription?.localizedCaseInsensitiveContains("search") == true) ||
            (id == "company.thebrowser.browser" && role == kAXTextFieldRole)
    }

    static func isTerminal(_ bundleID: String?) -> Bool {
        guard let id = bundleID?.lowercased() else { return false }
        return ["com.apple.terminal", "com.googlecode.iterm2", "com.mitchellh.ghostty",
                "dev.warp.warp-stable", "org.alacritty", "net.kovidgoyal.kitty", "com.github.wez.wezterm"].contains(id)
    }
}

struct AccessibleTextClient: DirectTextClient {
    let element: AXUIElement
    let bundleID: String?
    let role: String
    let subrole: String?
    let roleDescription: String?
    let identifier: String?

    var supportsAutocomplete: Bool {
        Compatibility.usesDirectEditing(bundleID: bundleID, role: role, subrole: subrole,
                                        roleDescription: roleDescription, identifier: identifier)
    }

    static func focused() -> Self? {
        guard AXIsProcessTrusted() else { return nil }
        let system = AXUIElementCreateSystemWide()
        AXUIElementSetMessagingTimeout(system, 0.025)
        guard let element = value(system, kAXFocusedUIElementAttribute),
              CFGetTypeID(element) == AXUIElementGetTypeID() else { return nil }
        let field = unsafeBitCast(element, to: AXUIElement.self)
        AXUIElementSetMessagingTimeout(field, 0.025)
        guard let role = value(field, kAXRoleAttribute) as? String,
              [kAXTextFieldRole, kAXTextAreaRole, kAXComboBoxRole].contains(role) else { return nil }
        let subrole = value(field, kAXSubroleAttribute) as? String
        guard subrole != kAXSecureTextFieldSubrole else { return nil }
        var pid: pid_t = 0
        guard AXUIElementGetPid(field, &pid) == .success else { return nil }
        let id = NSRunningApplication(processIdentifier: pid)?.bundleIdentifier
        guard id != nil, id != InputSource.bundleID, id != SettingsLauncher.bundleID,
              id != "com.apple.SecurityAgent" else { return nil }
        return Self(element: field, bundleID: id, role: role, subrole: subrole,
                    roleDescription: value(field, kAXDescriptionAttribute) as? String ??
                        value(field, kAXRoleDescriptionAttribute) as? String,
                    identifier: value(field, "AXDOMIdentifier") as? String ??
                        value(field, kAXIdentifierAttribute) as? String)
    }

    var isEditable: Bool {
        Self.canSet(element, kAXSelectedTextAttribute) && Self.canSet(element, kAXSelectedTextRangeAttribute)
    }

    func selectedRange() -> NSRange? {
        guard let value = Self.value(element, kAXSelectedTextRangeAttribute), CFGetTypeID(value) == AXValueGetTypeID() else {
            return nil
        }
        var range = CFRange()
        guard AXValueGetValue(unsafeBitCast(value, to: AXValue.self), .cfRange, &range),
              range.location >= 0, range.length >= 0 else { return nil }
        return NSRange(location: range.location, length: range.length)
    }

    func text(in range: NSRange) -> String? {
        var axRange = CFRange(location: range.location, length: range.length)
        guard let value = AXValueCreate(.cfRange, &axRange) else { return nil }
        var result: CFTypeRef?
        if AXUIElementCopyParameterizedAttributeValue(element, kAXStringForRangeParameterizedAttribute as CFString,
                                                      value, &result) == .success {
            return result as? String
        }
        // Some single-line controls expose only AXValue.
        guard role != kAXTextAreaRole, let value = Self.value(element, kAXValueAttribute) as? String,
              let bounds = Range(range, in: value) else { return nil }
        return String(value[bounds])
    }

    func replace(_ range: NSRange, with text: String) -> Bool {
        guard let old = selectedRange(), Self.canSet(element, kAXSelectedTextAttribute),
              let focused = Self.focused(), CFEqual(focused.element, element),
              setSelection(range) else { return false }
        if AXUIElementSetAttributeValue(element, kAXSelectedTextAttribute as CFString, text as CFString) == .success {
            return true
        }
        _ = setSelection(old)
        return false
    }

    private func setSelection(_ selection: NSRange) -> Bool {
        var range = CFRange(location: selection.location, length: selection.length)
        guard let value = AXValueCreate(.cfRange, &range) else { return false }
        return AXUIElementSetAttributeValue(element, kAXSelectedTextRangeAttribute as CFString, value) == .success
    }

    private static func value(_ field: AXUIElement, _ attribute: String) -> CFTypeRef? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(field, attribute as CFString, &value) == .success else { return nil }
        return value
    }

    private static func canSet(_ field: AXUIElement, _ attribute: String) -> Bool {
        var settable: DarwinBoolean = false
        return AXUIElementIsAttributeSettable(field, attribute as CFString, &settable) == .success && settable.boolValue
    }
}
