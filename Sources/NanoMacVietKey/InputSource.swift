import Carbon
import Foundation
import AppKit

enum InputSource {
    enum Route: Equatable {
        case nano, englishLayout, other
    }
    static let bundleID = "vn.nano.inputmethod.MacVietKey"
    static let settingsURL = URL(string: "nano-macvietkey://settings")!
    static let connectionName = bundleID + "_Connection"
    static let selectionDidChange = Notification.Name(kTISNotifySelectedKeyboardInputSourceChanged as String)

    static var isSelected: Bool { currentRoute == .nano }

    static var currentRoute: Route {
        guard let source = TISCopyCurrentKeyboardInputSource()?.takeRetainedValue() else { return .other }
        func property(_ key: CFString) -> String? {
            TISGetInputSourceProperty(source, key).map {
                Unmanaged<CFString>.fromOpaque($0).takeUnretainedValue() as String
            }
        }
        if property(kTISPropertyBundleID) == bundleID { return .nano }
        guard property(kTISPropertyInputSourceType) == kTISTypeKeyboardLayout as String,
              let value = TISGetInputSourceProperty(source, kTISPropertyInputSourceLanguages),
              let languages = Unmanaged<CFArray>.fromOpaque(value).takeUnretainedValue() as? [String],
              languages.contains(where: { $0 == "en" || $0.hasPrefix("en-") }),
              let capable = TISGetInputSourceProperty(source, kTISPropertyInputSourceIsASCIICapable),
              CFBooleanGetValue(Unmanaged<CFBoolean>.fromOpaque(capable).takeUnretainedValue()) else { return .other }
        return .englishLayout
    }

    static var isRegistered: Bool {
        registeredSource != nil
    }

    static func select() -> Bool {
        if isSelected { return true }
        if registeredSource == nil {
            guard Bundle.main.bundleIdentifier == bundleID,
                  TISRegisterInputSource(Bundle.main.bundleURL as CFURL) == noErr else { return false }
        }
        guard let source = registeredSource else { return false }
        let enabled = TISGetInputSourceProperty(source, kTISPropertyInputSourceIsEnabled).map {
            CFBooleanGetValue(Unmanaged<CFBoolean>.fromOpaque($0).takeUnretainedValue())
        } == true
        guard enabled || TISEnableInputSource(source) == noErr else { return false }
        _ = TISSelectInputSource(source)
        return isSelected
    }

    static func openKeyboardSettings() {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.Keyboard-Settings.extension")!)
    }

    private static var registeredSource: TISInputSource? {
        let filter = [kTISPropertyInputSourceID as String: bundleID] as CFDictionary
        return (TISCreateInputSourceList(filter, true)?.takeRetainedValue() as? [TISInputSource])?.first
    }
}
