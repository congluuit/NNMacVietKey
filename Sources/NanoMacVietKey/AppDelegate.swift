import ApplicationServices
import AppKit
import Carbon
import InputMethodKit
import VietnameseCore

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let settings = AppSettings.shared
    private var server: IMKServer?
    private let banner = FeedbackBanner()
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private var settingsWindow: SettingsWindow?
    private var didFinishLaunching = false
    private var settingsRequestedOnLaunch = false
    private var isSleeping = false
    private var languageRevision = 0
    private var lastExternalApplication: String?

    private lazy var finder = FinderCutController { [weak self] message in
        self?.banner.show(message)
    }
    private lazy var keyboard = KeyboardObserver(
        finder: finder,
        didToggle: { [weak self] in self?.toggleLanguageFromShortcut() },
        didEnterSecureInput: { NanoInputController.forgetActiveComposition() }
    )
    private lazy var updater = ReleaseUpdater { [weak self] in
        guard let self else { return false }
        return !self.isSleeping && !IsSecureEventInputEnabled() &&
            !self.finder.hasPendingCut && !NanoInputController.isComposing
    }

    func applicationWillFinishLaunching(_ notification: Notification) {
        if let name = Bundle.main.object(forInfoDictionaryKey: "InputMethodConnectionName") as? String,
           let bundleID = Bundle.main.bundleIdentifier {
            server = IMKServer(name: name, bundleIdentifier: bundleID)
        }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        rememberForegroundApplication()
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu
        updateStatusMenu(menu, includeQuit: true)
        makeEditMenu()
        updateMenu()
        finder.enabled = settings.finderCutEnabled
        refreshPermissions()

        let workspace = NSWorkspace.shared.notificationCenter
        workspace.addObserver(self, selector: #selector(foregroundChanged(_:)),
                              name: NSWorkspace.didActivateApplicationNotification, object: nil)
        for name in [NSWorkspace.willSleepNotification, NSWorkspace.sessionDidResignActiveNotification] {
            workspace.addObserver(self, selector: #selector(willSleep(_:)), name: name, object: nil)
        }
        for name in [NSWorkspace.didWakeNotification, NSWorkspace.sessionDidBecomeActiveNotification] {
            workspace.addObserver(self, selector: #selector(didWake(_:)), name: name, object: nil)
        }
        DistributedNotificationCenter.default().addObserver(
            self, selector: #selector(inputSourceDidChange(_:)), name: InputSource.selectionDidChange, object: nil
        )
        didFinishLaunching = true
        if settings.selectsSourceAtStartup {
            _ = InputSource.select()
            refreshPermissions()
            updateMenu()
        }
        updater.start()
        if settingsRequestedOnLaunch {
            showSettings()
        }
        if CommandLine.arguments.contains("--setup-permissions") {
            DispatchQueue.main.async { [weak self] in
                self?.requestSetupPermissions()
            }
        }
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        guard urls.contains(InputSource.settingsURL) else { return }
        if didFinishLaunching {
            showSettings()
        } else {
            settingsRequestedOnLaunch = true
        }
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        refreshPermissions()
        settingsWindow?.reloadLoginItem()
    }

    func applicationWillTerminate(_ notification: Notification) {
        finishComposition()
        keyboard.stop()
        NSWorkspace.shared.notificationCenter.removeObserver(self)
        DistributedNotificationCenter.default().removeObserver(self)
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        refreshPermissions()
        updateMenu()
        updateStatusMenu(menu, includeQuit: true)
    }

    func inputMethodMenu() -> NSMenu {
        let menu = NSMenu()
        updateStatusMenu(menu, includeQuit: false)
        return menu
    }

    private func updateStatusMenu(_ menu: NSMenu, includeQuit: Bool) {
        menu.removeAllItems()
        let sourceSelected = InputSource.isSelected || keyboard.isFollowingEnglishLayout
        menu.addItem(withTitle: "NANO MacVietKey", action: nil, keyEquivalent: "")
        if !sourceSelected {
            addItem("Chọn NANO làm nguồn nhập…", to: menu, action: #selector(selectInputSource))
        }
        let languageAction = currentLanguage ? "Đổi sang tiếng Anh" : "Đổi sang tiếng Việt"
        addItem(languageAction, to: menu, action: #selector(toggleLanguage))
        menu.addItem(.separator())
        for (title, method) in [("Telex", InputMethod.telex), ("VNI", .vni)] {
            let item = addItem(title, to: menu, action: #selector(selectMethod(_:)))
            item.representedObject = method.rawValue
            item.state = settings.method == method ? .on : .off
        }
        addItem("Tự khôi phục từ tiếng Anh", to: menu, action: #selector(toggleRestore)).state =
            settings.restoresForeignWords ? .on : .off
        addItem("Gõ tắt", to: menu, action: #selector(toggleReplacements)).state =
            settings.replacementsEnabled ? .on : .off
        addItem("Quản lý gõ tắt…", to: menu, action: #selector(showReplacements))
        menu.addItem(.separator())
        addItem("Command + X trong Finder", to: menu, action: #selector(toggleFinder)).state =
            settings.finderCutEnabled ? .on : .off
        if settings.finderCutEnabled && !keyboard.isInterceptingForFinder {
            addItem("Thiết lập quyền cho Finder…", to: menu, action: #selector(showFinderSettings))
        }
        menu.addItem(.separator())
        addItem("Cài đặt…", to: menu, action: #selector(showSettings))
        addItem("Cập nhật…", to: menu, action: #selector(showUpdateSettings))
        if includeQuit {
            menu.addItem(withTitle: "Thoát NANO MacVietKey", action: #selector(NSApplication.terminate(_:)),
                         keyEquivalent: "").target = NSApp
        }
    }

    @discardableResult
    private func addItem(_ title: String, to menu: NSMenu, action: Selector) -> NSMenuItem {
        let item = menu.addItem(withTitle: title, action: action, keyEquivalent: "")
        item.target = self
        return item
    }

    private func makeEditMenu() {
        let mainMenu = NSMenu()
        let editItem = NSMenuItem()
        let edit = NSMenu(title: "Sửa")
        edit.addItem(withTitle: "Cắt", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        edit.addItem(withTitle: "Sao chép", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: "Dán", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        edit.addItem(withTitle: "Chọn tất cả", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        mainMenu.addItem(editItem)
        mainMenu.setSubmenu(edit, for: editItem)
        NSApp.mainMenu = mainMenu
    }

    private func updateMenu() {
        let vietnamese = currentLanguage
        let selected = InputSource.isSelected || keyboard.isFollowingEnglishLayout
        let language = selected ? (vietnamese ? "tiếng Việt" : "tiếng Anh") : "tạm dừng theo nguồn nhập"
        statusItem.button?.title = selected ? (vietnamese ? "VI" : "EN") : "NANO"
        statusItem.button?.font = .monospacedSystemFont(ofSize: 12, weight: .semibold)
        statusItem.button?.toolTip = "NANO MacVietKey, \(language)"
        statusItem.button?.setAccessibilityLabel("NANO MacVietKey, \(language)")
    }

    private func refreshPermissions() {
        guard !isSleeping else { return }
        let route = InputSource.currentRoute
        let nanoSelected = route == .nano
        let followsEnglish = settings.followsInputSource && route == .englishLayout
        keyboard.refresh(shortcutEnabled: (nanoSelected || followsEnglish) && settings.keyboardShortcutEnabled,
                         followsEnglishLayout: followsEnglish)
        settingsWindow?.updatePermissions(
            nanoSelected: nanoSelected,
            keyboardAuthorized: keyboard.canObserveKeyboard,
            keyboardAvailable: keyboard.isObservingKeyboard,
            finderAuthorized: keyboard.canControlFinder,
            finderAvailable: keyboard.isInterceptingForFinder,
            finderEnabled: settings.finderCutEnabled,
            vietnamese: currentLanguage,
            followsEnglish: keyboard.isFollowingEnglishLayout
        )
    }

    private func finishComposition() {
        NanoInputController.finishActiveComposition()
        settingsWindow?.finishSample()
    }

    @objc private func toggleLanguage() {
        finishComposition()
        keyboard.resetEnglishComposition()
        languageRevision &+= 1
        settings.setLanguage(!currentLanguage, for: lastExternalApplication)
        updateMenu()
        refreshPermissions()
        settingsWindow?.reloadControls()
    }

    @objc private func selectInputSource() {
        if InputSource.select() {
            settings.setLanguage(true, for: lastExternalApplication)
            refreshPermissions()
            updateMenu()
        } else {
            InputSource.openKeyboardSettings()
        }
    }

    @objc private func selectMethod(_ item: NSMenuItem) {
        guard let raw = item.representedObject as? String, let method = InputMethod(rawValue: raw) else { return }
        finishComposition()
        settings.method = method
        settingsWindow?.reloadControls()
    }

    @objc private func toggleRestore() {
        finishComposition()
        settings.restoresForeignWords.toggle()
        settingsWindow?.reloadControls()
    }

    @objc private func toggleReplacements() {
        finishComposition()
        settings.replacementsEnabled.toggle()
        settingsWindow?.reloadControls()
    }

    @objc private func toggleFinder() {
        settings.finderCutEnabled.toggle()
        updateFinder()
        settingsWindow?.reloadControls()
        if settings.finderCutEnabled && !keyboard.isInterceptingForFinder {
            showFinderSettings()
        }
    }

    private func toggleLanguageFromShortcut() {
        guard InputSource.isSelected || keyboard.isFollowingEnglishLayout else { return }
        languageRevision &+= 1
        let revision = languageRevision
        rememberForegroundApplication()
        keyboard.resetEnglishComposition()
        settings.setLanguage(!currentLanguage, for: lastExternalApplication)
        DispatchQueue.main.async { [weak self] in
            guard let self, self.languageRevision == revision else { return }
            if !self.currentLanguage {
                self.finishComposition()
            }
            self.updateMenu()
            self.refreshPermissions()
            self.settingsWindow?.reloadControls()
        }
    }

    @objc private func showSettings() {
        if settingsWindow == nil {
            settingsWindow = SettingsWindow(
                settings: settings,
                didChangeSettings: { [weak self] in self?.typingSettingsDidChange() },
                didChangeFinder: { [weak self] in self?.updateFinder() },
                requestKeyboardPermission: { [weak self] in self?.requestKeyboardPermission() },
                requestFinderPermission: { [weak self] in self?.requestFinderPermission() },
                selectInputSource: { [weak self] in self?.selectInputSource() },
                updater: updater,
                toggleLanguage: { [weak self] in self?.toggleLanguage() }
            )
        }
        settingsWindow?.reloadControls()
        refreshPermissions()
        settingsWindow?.show()
    }

    @objc private func showReplacements() {
        showSettings()
        settingsWindow?.selectTab(1)
    }

    @objc private func showFinderSettings() {
        showSettings()
        settingsWindow?.selectTab(2)
    }

    @objc private func showUpdateSettings() {
        showSettings()
        settingsWindow?.selectTab(4)
    }

    private var currentLanguage: Bool {
        settings.language(for: lastExternalApplication)
    }

    private func typingSettingsDidChange() {
        finishComposition()
        keyboard.resetEnglishComposition()
        refreshPermissions()
        updateMenu()
    }

    private func rememberForegroundApplication() {
        guard let id = NSWorkspace.shared.frontmostApplication?.bundleIdentifier,
              id != InputSource.bundleID, id != SettingsLauncher.bundleID else { return }
        lastExternalApplication = id
    }

    @objc private func foregroundChanged(_ notification: Notification) {
        rememberForegroundApplication()
        keyboard.resetEnglishComposition()
        refreshPermissions()
        updateMenu()
    }

    private func updateFinder() {
        finder.enabled = settings.finderCutEnabled
        refreshPermissions()
    }

    private func requestKeyboardPermission() {
        if !CGRequestListenEventAccess() {
            openPrivacySettings("Privacy_ListenEvent")
        }
        checkRequestedPermissions()
    }

    private func requestFinderPermission() {
        if !AXIsProcessTrusted() {
            let options = ["AXTrustedCheckOptionPrompt": true] as CFDictionary
            if !AXIsProcessTrustedWithOptions(options) {
                openPrivacySettings("Privacy_Accessibility")
            }
        } else if !CGRequestPostEventAccess() {
            openPrivacySettings("Privacy_Accessibility")
        }
        checkRequestedPermissions()
    }

    private func openPrivacySettings(_ pane: String) {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?\(pane)") {
            NSWorkspace.shared.open(url)
        }
    }

    private func requestSetupPermissions() {
        if settings.finderCutEnabled && !keyboard.canControlFinder {
            requestFinderPermission()
        } else if !keyboard.canObserveKeyboard {
            requestKeyboardPermission()
        }
    }

    private func checkRequestedPermissions() {
        refreshPermissions()
        for interval in [1.0, 3.0, 8.0] {
            DispatchQueue.main.asyncAfter(deadline: .now() + interval) { [weak self] in
                self?.refreshPermissions()
            }
        }
    }

    @objc private func inputSourceDidChange(_ notification: Notification) {
        keyboard.resetEnglishComposition()
        refreshPermissions()
        updateMenu()
    }

    @objc private func willSleep(_ notification: Notification) {
        finishComposition()
        isSleeping = true
        keyboard.stop()
    }

    @objc private func didWake(_ notification: Notification) {
        isSleeping = false
        refreshPermissions()
    }
}
