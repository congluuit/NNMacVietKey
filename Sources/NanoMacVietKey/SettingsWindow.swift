import AppKit
import Carbon
import ServiceManagement
import UniformTypeIdentifiers
import VietnameseCore

final class SettingsWindow: NSWindowController {
    private let settings: AppSettings
    private lazy var method = TwoOptionSlider("Telex", "VNI", label: "Kiểu gõ") { [weak self] usesVNI in
        self?.changeMethod(usesVNI: usesVNI)
    }
    private lazy var toneStyle = TwoOptionSlider("Mới · hoà", "Cũ · hòa", label: "Cách đặt dấu") { [weak self] usesOldStyle in
        self?.changeToneStyle(usesOldStyle: usesOldStyle)
    }
    private let sourceStatus = NSTextField(wrappingLabelWithString: "")
    private let activateSource = NSButton(title: "Chọn NANO làm nguồn nhập", target: nil, action: nil)
    private lazy var launchAtLogin = SettingsToggleRow("Tự mở khi đăng nhập macOS", target: self,
                                                       action: #selector(changeLoginItem(_:)))
    private lazy var selectAtStartup = SettingsToggleRow("Chọn NANO khi khởi động", target: self,
                                                        action: #selector(changeStartupSource(_:)))
    private let loginItemStatus = NSTextField(wrappingLabelWithString: "")
    private let openLoginItems = NSButton(title: "Mở Mục đăng nhập", target: nil, action: nil)
    private lazy var vietnameseMode = SettingsToggleRow("Bộ gõ tiếng Việt", target: self, action: #selector(changeVietnameseMode))
    private lazy var restore = SettingsToggleRow("Tự khôi phục tiếng Anh", detail: "Giữ các từ như text, expect và user.",
                                                target: self, action: #selector(changeRestore))
    private lazy var quickTelex = SettingsToggleRow("Telex nhanh", detail: "Gõ cc, gg, kk hoặc nn để viết ch, gi, kh hoặc ng.",
                                                   target: self, action: #selector(changeQuickTelex))
    private lazy var shortcut = SettingsToggleRow("Phím tắt Ctrl + Shift", detail: "Nhấn rồi nhả để chuyển Việt/Anh.",
                                                  target: self, action: #selector(changeShortcut))
    private lazy var remembersLanguage = SettingsToggleRow("Nhớ Việt/Anh theo từng ứng dụng", target: self,
                                                           action: #selector(changeRememberedModes))
    private lazy var capitalizes = SettingsToggleRow("Viết hoa đầu câu", detail: "Sau dấu chấm, chấm hỏi, chấm than hoặc Enter.",
                                                    target: self, action: #selector(changeCapitalization))
    private lazy var followsSource = SettingsToggleRow("Tự động theo nguồn nhập", detail: "Dùng với bàn phím tiếng Anh. Tạm dừng khi chuyển sang bộ gõ khác.",
                                                      target: self, action: #selector(changeSourceFollowing))
    private lazy var compatibility = SettingsToggleRow("Tương thích ô tìm kiếm và autocomplete", detail: "Áp dụng theo ứng dụng và vùng chữ đã xác nhận.",
                                                       target: self, action: #selector(changeCompatibility))
    private let routeStatus = NSTextField(wrappingLabelWithString: "")
    private let routeKeyboardPermission = NSButton(title: "Cấp quyền giám sát bàn phím", target: nil, action: nil)
    private let routeAccessibilityPermission = NSButton(title: "Cấp quyền trợ năng", target: nil, action: nil)
    private lazy var theme = AppearanceToggle { [weak self] dark in
        self?.settings.appearance = dark ? "dark" : "light"
        self?.applyAppearance()
    }
    private let applicationModes = NSPopUpButton()
    private lazy var applicationMode = TwoOptionSlider("Việt", "Anh", label: "Ngôn ngữ của ứng dụng",
                                                      width: 124) { [weak self] usesEnglish in
        self?.changeApplicationMode(usesEnglish: usesEnglish)
    }
    private lazy var applicationDefault = TwoOptionSlider("Tiếng Việt", "Tiếng Anh",
                                                         label: "Ngôn ngữ mặc định") { [weak self] usesEnglish in
        self?.changeDefaultLanguage(usesEnglish: usesEnglish)
    }
    private let forgetApplication = NSButton(title: "Dùng chế độ mặc định", target: nil, action: nil)
    private let appModeHint = NSTextField(wrappingLabelWithString: "")
    private lazy var autoUpdate = SettingsToggleRow("Tự động tải và cài bản ổn định", target: self,
                                                   action: #selector(changeAutoUpdate))
    private let updateStatus = NSTextField(wrappingLabelWithString: "")
    private let updateButton = NSButton(title: "Kiểm tra cập nhật", target: nil, action: nil)
    private let sampleHint = NSTextField(labelWithString: "")
    private let shortcutStatus = NSTextField(wrappingLabelWithString: "")
    private let finderStatus = NSTextField(wrappingLabelWithString: "")
    private let keyboardPermission = NSButton(title: "Cấp quyền giám sát bàn phím", target: nil, action: nil)
    private let finderKeyboardPermission = NSButton(title: "Cấp quyền giám sát bàn phím", target: nil, action: nil)
    private let finderPermission = NSButton(title: "Cấp quyền trợ năng", target: nil, action: nil)
    private let revealInputMethod = NSButton(title: "Hiện bộ gõ trong Finder", target: nil, action: nil)
    private lazy var finderCut = SettingsToggleRow("Command + X trong Finder", target: self, action: #selector(changeFinderCut))
    private let sample = TypingSample()
    private let didChangeSettings: () -> Void
    private let didChangeFinder: () -> Void
    private let requestKeyboardPermission: () -> Void
    private let requestFinderPermission: () -> Void
    private let selectInputSource: () -> Void
    private let replacements: ReplacementSettingsView
    private let updater: ReleaseUpdater?
    private let toggleLanguage: (() -> Void)?

    init(settings: AppSettings, didChangeSettings: @escaping () -> Void,
         didChangeFinder: @escaping () -> Void, requestKeyboardPermission: @escaping () -> Void,
         requestFinderPermission: @escaping () -> Void, selectInputSource: @escaping () -> Void,
         updater: ReleaseUpdater? = nil, toggleLanguage: (() -> Void)? = nil) {
        self.settings = settings
        self.didChangeSettings = didChangeSettings
        self.didChangeFinder = didChangeFinder
        self.requestKeyboardPermission = requestKeyboardPermission
        self.requestFinderPermission = requestFinderPermission
        self.selectInputSource = selectInputSource
        self.updater = updater
        self.toggleLanguage = toggleLanguage
        replacements = ReplacementSettingsView(settings: settings, didChangeSettings: didChangeSettings, frame: .zero)

        let frame = NSRect(x: 0, y: 0, width: 820, height: 650)
        let window = NSWindow(contentRect: frame, styleMask: [.titled, .closable], backing: .buffered, defer: false)
        window.title = "Cài đặt NANO MacVietKey"
        window.isReleasedWhenClosed = false
        window.center()
        super.init(window: window)
        applyAppearance()
        window.contentViewController = makeTabs()
        window.initialFirstResponder = method.initialFocus
        window.setContentSize(frame.size)
        window.setFrameAutosaveName("NanoSettingsWindowCyber")
        updater?.didChange = { [weak self] status in self?.displayUpdate(status) }
    }

    required init?(coder: NSCoder) {
        nil
    }

    func updatePermissions(nanoSelected: Bool, keyboardAuthorized: Bool, keyboardAvailable: Bool,
                           finderAuthorized: Bool, finderAvailable: Bool, finderEnabled: Bool,
                           vietnamese: Bool? = nil, followsEnglish: Bool = false) {
        let active = nanoSelected || followsEnglish
        let enabled = vietnamese ?? settings.isVietnamese
        vietnameseMode.control.state = enabled ? .on : .off
        activateSource.isHidden = active
        sourceStatus.stringValue = active
            ? (nanoSelected ? "Nguồn nhập NANO đang hoạt động." : "NANO đang chạy cùng bàn phím tiếng Anh.")
            : "Chưa chọn nguồn nhập NANO. Ô gõ thử vẫn dùng được bên dưới."
        routeStatus.stringValue = followsEnglish
            ? "Đang theo bàn phím tiếng Anh trong các ô nhập hỗ trợ Trợ năng."
            : (nanoSelected ? "Đang gõ qua nguồn nhập NANO." : "NANO đang tạm dừng theo nguồn nhập hiện tại.")
        routeKeyboardPermission.isHidden = !settings.followsInputSource || keyboardAuthorized
        routeAccessibilityPermission.isHidden = !settings.followsInputSource || finderAuthorized
        if !settings.keyboardShortcutEnabled {
            shortcutStatus.stringValue = ""
        } else if !active {
            shortcutStatus.stringValue = ""
        } else if keyboardAvailable {
            shortcutStatus.stringValue = ""
        } else if keyboardAuthorized {
            shortcutStatus.stringValue = "Nếu vừa cấp quyền giám sát bàn phím, hãy mở lại NANO. Bạn vẫn có thể đổi VI/EN từ thanh menu."
        } else {
            shortcutStatus.stringValue = "Cấp quyền giám sát bàn phím để dùng Ctrl + Shift. Bạn vẫn có thể đổi VI/EN từ thanh menu."
        }
        shortcutStatus.isHidden = !active || !settings.keyboardShortcutEnabled || keyboardAvailable
        keyboardPermission.isHidden = !active || keyboardAuthorized || !settings.keyboardShortcutEnabled
        finderKeyboardPermission.isHidden = !finderEnabled || !finderAuthorized || finderAvailable || keyboardAuthorized
        finderPermission.isHidden = !finderEnabled || finderAuthorized
        revealInputMethod.isHidden = !finderEnabled || finderAvailable
        if !finderEnabled {
            finderStatus.stringValue = "Phím tắt đang tắt."
        } else if finderAvailable {
            finderStatus.stringValue = "Phím tắt đang hoạt động trong cửa sổ Finder."
        } else if !finderAuthorized {
            finderStatus.stringValue = "Cấp quyền Trợ năng cho bộ gõ NANO trong Input Methods rồi mở lại NANO."
        } else if !keyboardAuthorized {
            finderStatus.stringValue = "macOS chưa cho NANO nhận phím. Thử cấp quyền Giám sát bàn phím rồi mở lại NANO."
        } else {
            finderStatus.stringValue = "NANO chưa nhận được phím Finder. Hãy mở lại bộ gõ."
        }
    }

    func finishSample() {
        sample.finish()
    }

    func reloadControls() {
        selectAtStartup.control.state = settings.selectsSourceAtStartup ? .on : .off
        reloadLoginItem()
        method.isSecondSelected = settings.method == .vni
        toneStyle.isSecondSelected = settings.toneStyle == .traditional
        restore.control.state = settings.restoresForeignWords ? .on : .off
        quickTelex.control.state = settings.quickTelex ? .on : .off
        quickTelex.control.isEnabled = settings.method == .telex
        shortcut.control.state = settings.keyboardShortcutEnabled ? .on : .off
        remembersLanguage.control.state = settings.remembersLanguage ? .on : .off
        finderCut.control.state = settings.finderCutEnabled ? .on : .off
        capitalizes.control.state = settings.capitalizesSentences ? .on : .off
        followsSource.control.state = settings.followsInputSource ? .on : .off
        compatibility.control.state = settings.compatibilityEnabled ? .on : .off
        sampleHint.stringValue = settings.method == .telex
            ? "Gõ tieengs Vieetj để thử “tiếng Việt”." : "Gõ tie6ng1 Vie6t5 để thử “tiếng Việt”."
        replacements.reloadToggle()
        reloadApplications()
    }

    func reloadLoginItem() {
        guard Bundle.main.bundleIdentifier == InputSource.bundleID else { return }
        let status = SMAppService.mainApp.status
        launchAtLogin.control.state = status == .enabled || status == .requiresApproval ? .on : .off
        openLoginItems.isHidden = status != .requiresApproval
        loginItemStatus.isHidden = status != .requiresApproval
        loginItemStatus.stringValue = "Bật NANO trong Mục đăng nhập để macOS cho phép tự mở."
    }

    @objc private func changeLoginItem(_ sender: NSSwitch) {
        do {
            if sender.state == .on {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            reloadLoginItem()
        } catch {
            reloadLoginItem()
            loginItemStatus.stringValue = "macOS chưa lưu được mục đăng nhập. \(error.localizedDescription)"
            loginItemStatus.isHidden = false
            openLoginItems.isHidden = false
        }
    }

    @objc private func changeStartupSource(_ sender: NSSwitch) {
        settings.selectsSourceAtStartup = sender.state == .on
        if settings.selectsSourceAtStartup { selectInputSource() }
    }

    @objc private func showLoginItems() {
        SMAppService.openSystemSettingsLoginItems()
    }

    func setFinderChangeInProgress(_ inProgress: Bool) {
        finderCut.control.isEnabled = !inProgress
    }

    func show() {
        showWindow(nil)
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }

    func selectTab(_ index: Int) {
        (window?.contentViewController as? SettingsNavigation)?.select(index)
    }

    private func makeTabs() -> SettingsNavigation {
        let pages = [("Gõ tiếng Việt", "keyboard", typingPage()), ("Gõ tắt", "clipboard", replacements as NSView),
                     ("Finder", "folder", finderPage()), ("Theo ứng dụng", "monitor", applicationsPage()),
                     ("Cập nhật", "download", updatePage()), ("Tương thích", "sliders", compatibilityPage())]
        vietnameseMode.control.state = settings.isVietnamese ? .on : .off
        reloadControls()
        return SettingsNavigation(pages: pages, footer: theme)
    }

    private func typingPage() -> NSView {
        activateSource.target = self
        activateSource.action = #selector(activateNano)
        keyboardPermission.target = self
        keyboardPermission.action = #selector(askForKeyboardPermission)
        openLoginItems.target = self
        openLoginItems.action = #selector(showLoginItems)
        let isInputMethod = Bundle.main.bundleIdentifier == InputSource.bundleID
        launchAtLogin.isHidden = !isInputMethod
        loginItemStatus.isHidden = true
        openLoginItems.isHidden = true

        let options = NSGridView(views: [
            [label("Kiểu gõ"), method], [label("Cách đặt dấu"), toneStyle],
        ])
        options.columnSpacing = 16
        options.rowSpacing = 9
        options.column(at: 0).xPlacement = .leading
        options.column(at: 1).xPlacement = .trailing
        options.yPlacement = .center

        let area = NSScrollView()
        area.borderType = .noBorder
        area.hasVerticalScroller = true
        sample.frame.size = NSSize(width: 520, height: 68)
        sample.isRichText = false
        sample.isAutomaticSpellingCorrectionEnabled = false
        sample.isContinuousSpellCheckingEnabled = false
        sample.isAutomaticTextReplacementEnabled = false
        sample.isAutomaticQuoteSubstitutionEnabled = false
        sample.isAutomaticDashSubstitutionEnabled = false
        sample.isHorizontallyResizable = false
        sample.isVerticallyResizable = true
        sample.autoresizingMask = [.width]
        sample.textContainer?.widthTracksTextView = true
        sample.textContainerInset = NSSize(width: 8, height: 6)
        sample.font = .monospacedSystemFont(ofSize: 14, weight: .regular)
        sample.backgroundColor = SettingsStyle.console
        sample.textColor = SettingsStyle.accent
        sample.insertionPointColor = SettingsStyle.accent
        sample.setAccessibilityLabel("Gõ thử")
        area.documentView = sample
        let console = HUDFrame()
        area.translatesAutoresizingMaskIntoConstraints = false
        console.addSubview(area)
        NSLayoutConstraint.activate([
            console.heightAnchor.constraint(equalToConstant: 78),
            area.leadingAnchor.constraint(equalTo: console.leadingAnchor, constant: 8),
            area.trailingAnchor.constraint(equalTo: console.trailingAnchor, constant: -8),
            area.topAnchor.constraint(equalTo: console.topAnchor, constant: 6),
            area.bottomAnchor.constraint(equalTo: console.bottomAnchor, constant: -6),
        ])

        let sampleTitle = label("Gõ thử")
        sampleTitle.font = .monospacedSystemFont(ofSize: 13, weight: .semibold)
        sampleTitle.textColor = SettingsStyle.accent
        sourceStatus.font = .monospacedSystemFont(ofSize: 12, weight: .medium)
        sourceStatus.textColor = SettingsStyle.accent
        let escapeHelp = NSTextField(labelWithString: "Nhấn Esc trong lúc gõ để trả từ về chuỗi phím ban đầu.")
        let body = layout(
            [sourceStatus, activateSource, launchAtLogin, loginItemStatus, openLoginItems, selectAtStartup,
             options, vietnameseMode, restore, quickTelex, capitalizes, shortcut,
             shortcutStatus, keyboardPermission,
             sampleTitle, sampleHint, console, escapeHelp],
            expand: [sourceStatus, launchAtLogin, loginItemStatus, selectAtStartup, vietnameseMode, restore,
                     quickTelex, capitalizes, shortcut, shortcutStatus, console]
        )
        body.setCustomSpacing(4, after: sampleTitle)
        return page(containing: body)
    }

    private func applicationsPage() -> NSView {
        applicationModes.target = self
        applicationModes.action = #selector(selectApplicationMode)
        applicationModes.setAccessibilityLabel("Ứng dụng đã lưu")
        forgetApplication.target = self
        forgetApplication.action = #selector(resetApplicationMode)
        let choices = NSStackView(views: [applicationModes, applicationMode, forgetApplication])
        let defaultRow = NSStackView(views: [label("Ngôn ngữ mặc định"), applicationDefault])
        let addApplication = NSButton(title: "Chọn ứng dụng…", target: self, action: #selector(addApplicationMode))
        let hint = detail("Đổi VI/EN khi một ứng dụng đang mở. NANO sẽ dùng lại lựa chọn đó khi bạn quay lại ứng dụng.")
        let body = layout([remembersLanguage, hint, defaultRow, label("Ứng dụng đã lưu"), choices, addApplication, appModeHint],
                          expand: [remembersLanguage, hint, appModeHint])
        body.setCustomSpacing(18, after: hint)
        return page(containing: body)
    }

    private func updatePage() -> NSView {
        autoUpdate.control.state = settings.automaticallyUpdates ? .on : .off
        autoUpdate.control.isEnabled = updater != nil
        updateButton.target = self
        updateButton.action = #selector(checkForUpdates)
        let releases = NSButton(title: "Mở GitHub Releases", target: self, action: #selector(openReleases))
        let hint = detail("NANO kiểm tra chữ ký gói tải về và chờ bạn ngừng gõ trước khi tự khởi động lại.")
        let buttons = NSStackView(views: [updateButton, releases])
        let body = layout([label("NANO MacVietKey \(ReleaseUpdater.version)"), autoUpdate, hint, updateStatus, buttons],
                          expand: [autoUpdate, hint, updateStatus])
        body.setCustomSpacing(16, after: hint)
        displayUpdate(updater?.status ?? .failed("Mở Cài đặt từ thanh menu NANO để kiểm tra cập nhật."))
        return page(containing: body)
    }

    private func detail(_ string: String) -> NSTextField {
        let field = NSTextField(wrappingLabelWithString: string)
        field.textColor = .secondaryLabelColor
        return field
    }

    private func compatibilityPage() -> NSView {
        routeKeyboardPermission.target = self
        routeKeyboardPermission.action = #selector(askForKeyboardPermission)
        routeAccessibilityPermission.target = self
        routeAccessibilityPermission.action = #selector(askForFinderPermission)
        let coverage = detail("Chrome, Arc, Spotlight và JetBrains dùng cách chèn phù hợp khi ô nhập trả về vùng chữ. Claude Code dùng đường gõ của ứng dụng terminal đang chạy.")
        let body = layout([followsSource, routeStatus, routeKeyboardPermission, routeAccessibilityPermission,
                           compatibility, coverage],
                          expand: [followsSource, routeStatus, compatibility, coverage])
        return page(containing: body)
    }

    private func reloadApplications() {
        applicationDefault.isSecondSelected = !settings.isVietnamese
        let selection = applicationModes.selectedItem?.representedObject as? String
        applicationModes.removeAllItems()
        for id in settings.applicationLanguages.keys.sorted() {
            let path = NSWorkspace.shared.urlForApplication(withBundleIdentifier: id)
            let name = path?.deletingPathExtension().lastPathComponent ?? id
            let item = NSMenuItem(title: name, action: nil, keyEquivalent: "")
            item.representedObject = id
            item.toolTip = id
            applicationModes.menu?.addItem(item)
            if id == selection { applicationModes.select(item) }
        }
        if applicationModes.numberOfItems == 0 {
            applicationModes.addItem(withTitle: "Chưa có")
        } else if applicationModes.indexOfSelectedItem < 0 {
            applicationModes.selectItem(at: 0)
        }
        selectApplicationMode()
    }

    private func displayUpdate(_ status: ReleaseUpdater.Status) {
        updateButton.title = "Kiểm tra cập nhật"
        updateButton.isEnabled = updater != nil
        switch status {
        case .ready: updateStatus.stringValue = "Nguồn cập nhật: GitHub Releases."
        case .checking:
            updateStatus.stringValue = "Đang kiểm tra bản phát hành…"
            updateButton.isEnabled = false
        case .current: updateStatus.stringValue = "Bạn đang dùng bản ổn định mới nhất."
        case .available(let version):
            updateStatus.stringValue = "Đã tải và xác minh bản \(version)."
            updateButton.title = "Cài và mở lại NANO"
        case .installing:
            updateStatus.stringValue = "Đang cập nhật…"
            updateButton.isEnabled = false
        case .failed(let message): updateStatus.stringValue = message
        }
    }

    private func finderPage() -> NSView {
        finderPermission.target = self
        finderPermission.action = #selector(askForFinderPermission)
        finderKeyboardPermission.target = self
        finderKeyboardPermission.action = #selector(askForKeyboardPermission)

        let howTo = NSTextField(wrappingLabelWithString:
            "Chọn tệp, nhấn Command + X, rồi mở thư mục đích và nhấn Command + V."
        )
        revealInputMethod.target = self
        revealInputMethod.action = #selector(revealInstalledInputMethod)
        let body = layout([finderCut, howTo, finderStatus, finderKeyboardPermission, finderPermission, revealInputMethod],
                          expand: [finderCut, howTo, finderStatus])
        body.setCustomSpacing(20, after: howTo)
        return page(containing: body)
    }

    private func label(_ title: String) -> NSTextField {
        let label = NSTextField(labelWithString: title)
        label.font = .systemFont(ofSize: NSFont.systemFontSize, weight: .medium)
        return label
    }

    private func layout(_ views: [NSView], expand: [NSView]) -> NSStackView {
        let stack = NSStackView(views: views)
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 8
        stack.translatesAutoresizingMaskIntoConstraints = false
        for view in expand {
            view.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true
        }
        return stack
    }

    private func page(containing body: NSStackView) -> NSView {
        let page = NSScrollView()
        page.drawsBackground = false
        page.hasVerticalScroller = true
        page.autohidesScrollers = true
        let document = SettingsDocumentView()
        document.translatesAutoresizingMaskIntoConstraints = false
        page.documentView = document
        document.addSubview(body)
        NSLayoutConstraint.activate([
            document.leadingAnchor.constraint(equalTo: page.contentView.leadingAnchor),
            document.topAnchor.constraint(equalTo: page.contentView.topAnchor),
            document.widthAnchor.constraint(equalTo: page.contentView.widthAnchor),
            body.leadingAnchor.constraint(equalTo: document.leadingAnchor, constant: 24),
            body.trailingAnchor.constraint(equalTo: document.trailingAnchor, constant: -24),
            body.topAnchor.constraint(equalTo: document.topAnchor, constant: 22),
            body.bottomAnchor.constraint(equalTo: document.bottomAnchor, constant: -20),
        ])
        return page
    }

    private func changeMethod(usesVNI: Bool) {
        didChangeSettings()
        settings.method = usesVNI ? .vni : .telex
        reloadControls()
    }

    private func changeToneStyle(usesOldStyle: Bool) {
        didChangeSettings()
        settings.toneStyle = usesOldStyle ? .traditional : .modern
    }

    @objc private func changeFinderCut() {
        settings.finderCutEnabled = finderCut.control.state == .on
        didChangeFinder()
    }

    @objc private func activateNano() {
        selectInputSource()
    }

    @objc private func changeRestore() {
        didChangeSettings()
        settings.restoresForeignWords = restore.control.state == .on
    }

    @objc private func changeQuickTelex() {
        didChangeSettings()
        settings.quickTelex = quickTelex.control.state == .on
    }

    @objc private func changeShortcut() {
        settings.keyboardShortcutEnabled = shortcut.control.state == .on
        didChangeSettings()
    }

    @objc private func changeRememberedModes() {
        didChangeSettings()
        settings.remembersLanguage = remembersLanguage.control.state == .on
        reloadApplications()
        didChangeSettings()
    }

    @objc private func selectApplicationMode() {
        let id = applicationModes.selectedItem?.representedObject as? String
        let language = id.flatMap { settings.applicationLanguages[$0] }
        applicationModes.isEnabled = language != nil
        applicationMode.isEnabled = language != nil
        forgetApplication.isEnabled = language != nil
        applicationMode.isSecondSelected = language == false
        appModeHint.stringValue = settings.remembersLanguage
            ? "Mặc định cho ứng dụng mới: \(settings.isVietnamese ? "tiếng Việt" : "tiếng Anh")."
            : "NANO đang dùng chung một chế độ cho mọi ứng dụng."
    }

    private func changeApplicationMode(usesEnglish: Bool) {
        guard let id = applicationModes.selectedItem?.representedObject as? String else { return }
        didChangeSettings()
        settings.applicationLanguages[id] = !usesEnglish
        didChangeSettings()
    }

    private func changeDefaultLanguage(usesEnglish: Bool) {
        didChangeSettings()
        settings.isVietnamese = !usesEnglish
        selectApplicationMode()
        didChangeSettings()
    }

    @objc private func addApplicationMode() {
        guard let window else { return }
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.applicationBundle]
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.beginSheetModal(for: window) { [weak self] result in
            guard result == .OK, let self, let url = panel.url,
                  let id = Bundle(url: url)?.bundleIdentifier else { return }
            if self.settings.applicationLanguages[id] == nil {
                self.settings.applicationLanguages[id] = self.settings.isVietnamese
            }
            self.reloadApplications()
            let item = self.applicationModes.itemArray.first { ($0.representedObject as? String) == id }
            self.applicationModes.select(item)
            self.selectApplicationMode()
        }
    }

    @objc private func resetApplicationMode() {
        guard let id = applicationModes.selectedItem?.representedObject as? String else { return }
        didChangeSettings()
        settings.applicationLanguages.removeValue(forKey: id)
        reloadApplications()
        didChangeSettings()
    }

    @objc private func changeAutoUpdate() {
        settings.automaticallyUpdates = autoUpdate.control.state == .on
        if settings.automaticallyUpdates { updater?.check() }
    }

    @objc private func changeVietnameseMode() {
        if let toggleLanguage {
            toggleLanguage()
        } else {
            didChangeSettings()
            settings.isVietnamese = vietnameseMode.control.state == .on
        }
    }

    @objc private func changeCapitalization() {
        didChangeSettings()
        settings.capitalizesSentences = capitalizes.control.state == .on
    }

    @objc private func changeCompatibility() {
        didChangeSettings()
        settings.compatibilityEnabled = compatibility.control.state == .on
    }

    @objc private func changeSourceFollowing() {
        settings.followsInputSource = followsSource.control.state == .on
        didChangeSettings()
    }

    private func applyAppearance() {
        switch settings.appearance {
        case "light": window?.appearance = NSAppearance(named: .aqua)
        case "dark": window?.appearance = NSAppearance(named: .darkAqua)
        default: window?.appearance = nil
        }
    }

    @objc private func checkForUpdates() {
        guard let updater else { return }
        if case .available = updater.status {
            if !updater.install(manual: true) {
                updateStatus.stringValue = "Hoàn tất lượt gõ hoặc lượt cắt tệp hiện tại rồi thử lại."
            }
        } else {
            updater.check(manual: true)
        }
    }

    @objc private func openReleases() {
        NSWorkspace.shared.open(ReleaseUpdater.repository.appendingPathComponent("releases"))
    }

    @objc private func askForKeyboardPermission() {
        requestKeyboardPermission()
    }

    @objc private func askForFinderPermission() {
        requestFinderPermission()
    }

    @objc private func revealInstalledInputMethod() {
        let url = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Input Methods/NANO MacVietKey.app")
        NSWorkspace.shared.activateFileViewerSelecting([url])
    }
}

private final class SettingsDocumentView: NSView {
    override var isFlipped: Bool { true }
}

private final class TypingSample: NSTextView {
    private let composition = EditorComposition()
    private let nativeReplacement = NSRange(location: NSNotFound, length: 0)

    override func keyDown(with event: NSEvent) {
        if IsSecureEventInputEnabled() {
            composition.abandon()
            super.keyDown(with: event)
            return
        }
        var settings = AppSettings.shared.typing
        settings.isVietnamese = true
        if composition.handle(event, client: SampleEditor(view: self), settings: settings) {
            return
        }
        if event.modifierFlags.intersection([.command, .control, .option, .function]).isEmpty,
           let typed = event.characters, !typed.isEmpty,
           typed.unicodeScalars.allSatisfy({ (32...126).contains($0.value) }) {
            insertText(typed, replacementRange: nativeReplacement)
        } else {
            super.keyDown(with: event)
        }
    }

    override func mouseDown(with event: NSEvent) {
        finish()
        super.mouseDown(with: event)
    }

    override func resignFirstResponder() -> Bool {
        finish()
        return super.resignFirstResponder()
    }

    func finish() {
        composition.finish(in: SampleEditor(view: self))
    }
}

private struct SampleEditor: CompositionTextClient {
    let view: NSTextView
    private let activeMark = NSRange(location: NSNotFound, length: 0)

    func markedRange() -> NSRange { view.markedRange() }
    func selectedRange() -> NSRange { view.selectedRange() }

    func setMarkedText(_ text: String, caret: Int) {
        view.setMarkedText(text, selectedRange: NSRange(location: caret, length: 0), replacementRange: activeMark)
    }

    func insertText(_ text: String) {
        view.insertText(text, replacementRange: activeMark)
    }
}
