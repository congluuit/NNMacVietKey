import AppKit
import ApplicationServices

final class SettingsLauncher: NSObject, NSApplicationDelegate {
    static let bundleID = "vn.nano.MacVietKey.Launcher"

    private let settings = AppSettings.shared
    private var settingsWindow: SettingsWindow?
    private var inputMethod: Bundle?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let libraries = FileManager.default.urls(for: .libraryDirectory, in: [.userDomainMask, .localDomainMask])
        inputMethod = libraries.lazy.compactMap {
            Bundle(url: $0.appendingPathComponent("Input Methods/NANO MacVietKey.app"))
        }.first { $0.bundleIdentifier == InputSource.bundleID }

        guard let inputMethod else {
            reportError("Cài bộ gõ vào thư mục ~/Library/Input Methods rồi mở NANO MacVietKey lại.")
            NSApp.terminate(nil)
            return
        }

        if inputMethod.object(forInfoDictionaryKey: "CFBundleURLTypes") != nil {
            openSettings(in: inputMethod)
        } else {
            makeAppMenu()
            showSettings()
            DistributedNotificationCenter.default().addObserver(
                self, selector: #selector(inputSourceDidChange(_:)), name: InputSource.selectionDidChange,
                object: nil, suspensionBehavior: .deliverImmediately
            )
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        settingsWindow?.show()
        refresh()
        return false
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        settingsWindow?.reloadControls()
        refresh()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }

    func applicationWillTerminate(_ notification: Notification) {
        DistributedNotificationCenter.default().removeObserver(self)
    }

    @objc private func inputSourceDidChange(_ notification: Notification) {
        refresh()
    }

    private func openSettings(in inputMethod: Bundle) {
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = false
        NSWorkspace.shared.open([InputSource.settingsURL], withApplicationAt: inputMethod.bundleURL,
                                configuration: configuration) { [weak self] _, error in
            DispatchQueue.main.async {
                if let error {
                    self?.reportError(error.localizedDescription)
                }
                NSApp.terminate(nil)
            }
        }
    }

    private func makeAppMenu() {
        let mainMenu = NSMenu()
        let appMenu = NSMenu()
        let appItem = NSMenuItem()
        appItem.submenu = appMenu
        appMenu.addItem(withTitle: "Cài đặt…", action: #selector(showSettings), keyEquivalent: ",").target = self
        appMenu.addItem(withTitle: "Thoát NANO MacVietKey", action: #selector(NSApplication.terminate(_:)),
                        keyEquivalent: "q").target = NSApp
        mainMenu.addItem(appItem)
        NSApp.mainMenu = mainMenu
    }

    @objc private func showSettings() {
        if settingsWindow == nil {
            settingsWindow = SettingsWindow(
                settings: settings,
                didChangeSettings: { [weak self] in self?.settingsWindow?.finishSample() },
                didChangeFinder: { [weak self] in self?.restartInputMethod() },
                requestKeyboardPermission: { Self.openPrivacySettings("Privacy_ListenEvent") },
                requestFinderPermission: { Self.openPrivacySettings("Privacy_Accessibility") },
                selectInputSource: { InputSource.openKeyboardSettings() }
            )
        }
        settingsWindow?.show()
        refresh()
    }

    private func refresh() {
        guard settingsWindow?.window?.isVisible == true else { return }
        let pid = NSRunningApplication.runningApplications(withBundleIdentifier: InputSource.bundleID).first?.processIdentifier
        let tap = Self.keyboardTap(processIdentifier: pid)
        let canObserve = tap != nil
        let canIntercept = tap?.options == .defaultTap
        settingsWindow?.updatePermissions(
            nanoSelected: InputSource.isSelected,
            keyboardAuthorized: canObserve,
            keyboardAvailable: tap?.enabled == true,
            finderAuthorized: canIntercept,
            finderAvailable: canIntercept && tap?.enabled == true,
            finderEnabled: settings.finderCutEnabled
        )
    }

    private static func keyboardTap(processIdentifier: pid_t?) -> CGEventTapInformation? {
        guard let processIdentifier else { return nil }
        var count: UInt32 = 0
        guard CGGetEventTapList(0, nil, &count) == .success, count > 0 else { return nil }
        var taps = Array(repeating: CGEventTapInformation(), count: Int(count))
        guard CGGetEventTapList(count, &taps, &count) == .success else { return nil }
        return taps.prefix(Int(count)).first { $0.tappingProcess == processIdentifier }
    }

    private static func openPrivacySettings(_ pane: String) {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?\(pane)") {
            NSWorkspace.shared.open(url)
        }
    }

    private func restartInputMethod() {
        guard let inputMethod else { return }
        CFPreferencesAppSynchronize(InputSource.bundleID as CFString)
        let running = NSRunningApplication.runningApplications(withBundleIdentifier: InputSource.bundleID).first
        if let running, !running.terminate() {
            reportError("Thoát rồi mở lại bộ gõ NANO MacVietKey để áp dụng tùy chọn Finder.")
            return
        }
        settingsWindow?.setFinderChangeInProgress(true)
        Task { @MainActor [weak self] in
            defer { self?.settingsWindow?.setFinderChangeInProgress(false) }
            for _ in 0..<20 {
                guard running?.isTerminated == false else { break }
                try? await Task.sleep(nanoseconds: 100_000_000)
            }
            guard running?.isTerminated != false else {
                self?.reportError("Thoát rồi mở lại bộ gõ NANO MacVietKey để áp dụng tùy chọn Finder.")
                return
            }
            let configuration = NSWorkspace.OpenConfiguration()
            configuration.activates = false
            do {
                _ = try await NSWorkspace.shared.openApplication(at: inputMethod.bundleURL, configuration: configuration)
                self?.refresh()
            } catch {
                self?.reportError(error.localizedDescription)
            }
        }
    }

    private func reportError(_ message: String) {
        let alert = NSAlert()
        alert.messageText = "Cài đặt NANO MacVietKey"
        alert.informativeText = message
        alert.runModal()
    }
}
