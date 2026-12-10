import Foundation
import VietnameseCore

final class AppSettings {
    static let shared = AppSettings()

    private let defaults: UserDefaults

    private init() {
        if Bundle.main.bundleIdentifier == SettingsLauncher.bundleID,
           let sharedDefaults = UserDefaults(suiteName: InputSource.bundleID) {
            defaults = sharedDefaults
        } else {
            defaults = .standard
        }
    }

    var isVietnamese: Bool {
        get { defaults.object(forKey: "vietnamese") as? Bool ?? true }
        set { defaults.set(newValue, forKey: "vietnamese") }
    }

    var method: InputMethod {
        get { InputMethod(rawValue: defaults.string(forKey: "inputMethod") ?? "") ?? .telex }
        set { defaults.set(newValue.rawValue, forKey: "inputMethod") }
    }

    var toneStyle: ToneStyle {
        get { ToneStyle(rawValue: defaults.string(forKey: "toneStyle") ?? "") ?? .modern }
        set { defaults.set(newValue.rawValue, forKey: "toneStyle") }
    }

    var finderCutEnabled: Bool {
        get { defaults.bool(forKey: "finderCutEnabled") }
        set { defaults.set(newValue, forKey: "finderCutEnabled") }
    }

    var selectsSourceAtStartup: Bool {
        get { defaults.bool(forKey: "selectsSourceAtStartup") }
        set { defaults.set(newValue, forKey: "selectsSourceAtStartup") }
    }

    var restoresForeignWords: Bool {
        get { defaults.object(forKey: "restoresForeignWords") as? Bool ?? true }
        set { defaults.set(newValue, forKey: "restoresForeignWords") }
    }

    var replacementsEnabled: Bool {
        get { defaults.object(forKey: "replacementsEnabled") as? Bool ?? true }
        set { defaults.set(newValue, forKey: "replacementsEnabled") }
    }

    var replacements: [String: String] {
        get { defaults.dictionary(forKey: "replacements") as? [String: String] ?? [:] }
        set { defaults.set(newValue, forKey: "replacements") }
    }

    var quickTelex: Bool {
        get { defaults.bool(forKey: "quickTelex") }
        set { defaults.set(newValue, forKey: "quickTelex") }
    }

    var keyboardShortcutEnabled: Bool {
        get { defaults.object(forKey: "keyboardShortcutEnabled") as? Bool ?? true }
        set { defaults.set(newValue, forKey: "keyboardShortcutEnabled") }
    }

    var remembersLanguage: Bool {
        get { defaults.bool(forKey: "remembersLanguage") }
        set { defaults.set(newValue, forKey: "remembersLanguage") }
    }

    var followsInputSource: Bool {
        get { defaults.bool(forKey: "followsInputSource") }
        set { defaults.set(newValue, forKey: "followsInputSource") }
    }

    var compatibilityEnabled: Bool {
        get { defaults.object(forKey: "compatibilityEnabled") as? Bool ?? true }
        set { defaults.set(newValue, forKey: "compatibilityEnabled") }
    }

    var capitalizesSentences: Bool {
        get { defaults.bool(forKey: "capitalizesSentences") }
        set { defaults.set(newValue, forKey: "capitalizesSentences") }
    }

    var appearance: String {
        get { defaults.string(forKey: "appearance") ?? "system" }
        set { defaults.set(newValue, forKey: "appearance") }
    }

    var applicationLanguages: [String: Bool] {
        get { defaults.dictionary(forKey: "applicationLanguages") as? [String: Bool] ?? [:] }
        set { defaults.set(newValue, forKey: "applicationLanguages") }
    }

    func language(for application: String?) -> Bool {
        guard remembersLanguage, let application else { return isVietnamese }
        return applicationLanguages[application] ?? isVietnamese
    }

    func setLanguage(_ vietnamese: Bool, for application: String?) {
        if remembersLanguage, let application {
            applicationLanguages[application] = vietnamese
        } else {
            isVietnamese = vietnamese
        }
    }

    var automaticallyUpdates: Bool {
        get { defaults.object(forKey: "automaticallyUpdates") as? Bool ?? true }
        set { defaults.set(newValue, forKey: "automaticallyUpdates") }
    }

    var typing: TypingConfiguration {
        typing(for: nil)
    }

    func typing(for application: String?) -> TypingConfiguration {
        TypingConfiguration(isVietnamese: language(for: application), method: method, toneStyle: toneStyle,
                            restoresForeignWords: restoresForeignWords,
                            quickTelex: quickTelex,
                            capitalizesSentences: capitalizesSentences,
                            replacements: replacementsEnabled ? replacements : [:])
    }
}
