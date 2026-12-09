import AppKit
import Carbon
import UniformTypeIdentifiers
import VietnameseCore

final class SettingsWindow: NSWindowController {
    private let settings: AppSettings
    private let method = NSPopUpButton(frame: .zero, pullsDown: false)
    private let toneStyle = NSPopUpButton(frame: .zero, pullsDown: false)
    private let sourceStatus = NSTextField(wrappingLabelWithString: "")
    private let activateSource = NSButton(title: "Chọn NANO làm nguồn nhập", target: nil, action: nil)
    private let restore = NSButton(checkboxWithTitle: "Tự khôi phục từ tiếng Anh", target: nil, action: nil)
    private let quickTelex = NSButton(checkboxWithTitle: "Telex nhanh", target: nil, action: nil)
    private let shortcut = NSButton(checkboxWithTitle: "Dùng Ctrl + Shift để chuyển Việt/Anh", target: nil, action: nil)
    private let remembersLanguage = NSButton(checkboxWithTitle: "Nhớ Việt/Anh theo từng ứng dụng", target: nil, action: nil)
    private let applicationModes = NSPopUpButton()
    private let applicationMode = NSPopUpButton()
    private let applicationDefault = NSPopUpButton()
    private let forgetApplication = NSButton(title: "Dùng chế độ mặc định", target: nil, action: nil)
    private let appModeHint = NSTextField(wrappingLabelWithString: "")
    private let autoUpdate = NSButton(checkboxWithTitle: "Tự động tải và cài bản ổn định", target: nil, action: nil)
    private let updateStatus = NSTextField(wrappingLabelWithString: "")
    private let updateButton = NSButton(title: "Kiểm tra cập nhật", target: nil, action: nil)
    private let sampleHint = NSTextField(labelWithString: "")
    private let shortcutStatus = NSTextField(wrappingLabelWithString: "")
    private let finderStatus = NSTextField(wrappingLabelWithString: "")
    private let keyboardPermission = NSButton(title: "Cấp quyền giám sát bàn phím", target: nil, action: nil)
    private let finderKeyboardPermission = NSButton(title: "Cấp quyền giám sát bàn phím", target: nil, action: nil)
    private let finderPermission = NSButton(title: "Cấp quyền trợ năng", target: nil, action: nil)
    private let finderCut = NSButton(
        checkboxWithTitle: "Dùng Command + X để di chuyển tệp trong Finder",
        target: nil, action: nil
    )
    private let sample = TypingSample()
    private let didChangeSettings: () -> Void
    private let didChangeFinder: () -> Void
    private let requestKeyboardPermission: () -> Void
    private let requestFinderPermission: () -> Void
    private let selectInputSource: () -> Void
    private let replacements: ReplacementSettingsView
    private let updater: ReleaseUpdater?

    init(settings: AppSettings, didChangeSettings: @escaping () -> Void,
         didChangeFinder: @escaping () -> Void, requestKeyboardPermission: @escaping () -> Void,
         requestFinderPermission: @escaping () -> Void, selectInputSource: @escaping () -> Void,
         updater: ReleaseUpdater? = nil) {
        self.settings = settings
        self.didChangeSettings = didChangeSettings
        self.didChangeFinder = didChangeFinder
        self.requestKeyboardPermission = requestKeyboardPermission
        self.requestFinderPermission = requestFinderPermission
        self.selectInputSource = selectInputSource
        self.updater = updater
        replacements = ReplacementSettingsView(settings: settings, didChangeSettings: didChangeSettings, frame: .zero)

        let frame = NSRect(x: 0, y: 0, width: 800, height: 560)
        let window = NSWindow(contentRect: frame, styleMask: [.titled, .closable], backing: .buffered, defer: false)
        window.title = "Cài đặt NANO MacVietKey"
        window.appearance = NSAppearance(named: .darkAqua)
        window.isReleasedWhenClosed = false
        window.center()
        super.init(window: window)
        window.contentViewController = makeTabs()
        window.initialFirstResponder = method
        window.setContentSize(frame.size)
        window.setFrameAutosaveName("NanoSettingsWindow03")
        updater?.didChange = { [weak self] status in self?.displayUpdate(status) }
    }

    required init?(coder: NSCoder) {
        nil
    }

    func updatePermissions(nanoSelected: Bool, keyboardAuthorized: Bool, keyboardAvailable: Bool,
                           finderAuthorized: Bool, finderAvailable: Bool, finderEnabled: Bool,
                           vietnamese: Bool? = nil) {
        activateSource.isHidden = nanoSelected
        sourceStatus.stringValue = nanoSelected
            ? "Nguồn nhập NANO đang dùng. Chế độ \((vietnamese ?? settings.isVietnamese) ? "tiếng Việt" : "tiếng Anh")."
            : "Chưa chọn nguồn nhập NANO. Ô gõ thử vẫn dùng được bên dưới."
        if !settings.keyboardShortcutEnabled {
            shortcutStatus.stringValue = ""
        } else if !nanoSelected {
            shortcutStatus.stringValue = ""
        } else if keyboardAvailable {
            shortcutStatus.stringValue = "Nhấn rồi nhả Ctrl và Shift để chuyển giữa tiếng Việt và tiếng Anh."
        } else if keyboardAuthorized {
            shortcutStatus.stringValue = "Nếu vừa cấp quyền giám sát bàn phím, hãy mở lại NANO. Bạn vẫn có thể đổi VI/EN từ thanh menu."
        } else {
            shortcutStatus.stringValue = "Cấp quyền giám sát bàn phím để dùng Ctrl + Shift. Bạn vẫn có thể đổi VI/EN từ thanh menu."
        }
        shortcutStatus.isHidden = !nanoSelected || !settings.keyboardShortcutEnabled
        keyboardPermission.isHidden = !nanoSelected || keyboardAuthorized || !settings.keyboardShortcutEnabled
        finderKeyboardPermission.isHidden = !finderEnabled || keyboardAuthorized
        finderPermission.isHidden = !finderEnabled || finderAuthorized
        if finderEnabled {
            finderStatus.stringValue = finderAvailable
                ? "Phím tắt đang hoạt động trong cửa sổ Finder."
                : "Finder cần quyền trợ năng và giám sát bàn phím để dùng phím tắt. Nếu đã cấp quyền, hãy mở lại NANO."
        } else {
            finderStatus.stringValue = "Phím tắt đang tắt."
        }
    }

    func finishSample() {
        sample.finish()
    }

    func reloadControls() {
        method.selectItem(at: settings.method == .telex ? 0 : 1)
        toneStyle.selectItem(at: settings.toneStyle == .modern ? 0 : 1)
        restore.state = settings.restoresForeignWords ? .on : .off
        quickTelex.state = settings.quickTelex ? .on : .off
        quickTelex.isEnabled = settings.method == .telex
        shortcut.state = settings.keyboardShortcutEnabled ? .on : .off
        remembersLanguage.state = settings.remembersLanguage ? .on : .off
        finderCut.state = settings.finderCutEnabled ? .on : .off
        sampleHint.stringValue = settings.method == .telex
            ? "Gõ tieengs Vieetj để thử “tiếng Việt”." : "Gõ tie6ng1 Vie6t5 để thử “tiếng Việt”."
        replacements.reloadToggle()
        reloadApplications()
    }

    func setFinderChangeInProgress(_ inProgress: Bool) {
        finderCut.isEnabled = !inProgress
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
        let pages = [("Gõ tiếng Việt", typingPage()), ("Gõ tắt", replacements as NSView),
                     ("Finder", finderPage()), ("Theo ứng dụng", applicationsPage()), ("Cập nhật", updatePage())]
        reloadControls()
        return SettingsNavigation(pages: pages)
    }

    private func typingPage() -> NSView {
        activateSource.target = self
        activateSource.action = #selector(activateNano)
        restore.target = self
        restore.action = #selector(changeRestore)
        quickTelex.target = self
        quickTelex.action = #selector(changeQuickTelex)
        shortcut.target = self
        shortcut.action = #selector(changeShortcut)
        method.addItems(withTitles: ["Telex", "VNI"])
        method.selectItem(at: settings.method == .telex ? 0 : 1)
        method.setAccessibilityLabel("Kiểu gõ")
        method.target = self
        method.action = #selector(changeMethod)

        toneStyle.addItems(withTitles: ["Dấu mới (hoà)", "Dấu cũ (hòa)"])
        toneStyle.selectItem(at: settings.toneStyle == .modern ? 0 : 1)
        toneStyle.setAccessibilityLabel("Cách đặt dấu")
        toneStyle.target = self
        toneStyle.action = #selector(changeToneStyle)

        keyboardPermission.target = self
        keyboardPermission.action = #selector(askForKeyboardPermission)

        let options = NSGridView(views: [
            [label("Kiểu gõ"), method], [label("Cách đặt dấu"), toneStyle],
        ])
        options.columnSpacing = 16
        options.rowSpacing = 9
        options.column(at: 0).xPlacement = .leading
        options.column(at: 1).xPlacement = .trailing
        options.yPlacement = .center

        let area = NSScrollView()
        area.borderType = .bezelBorder
        area.hasVerticalScroller = true
        area.heightAnchor.constraint(equalToConstant: 70).isActive = true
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
        sample.backgroundColor = NSColor(srgbRed: 0.035, green: 0.055, blue: 0.09, alpha: 1)
        sample.textColor = NSColor(srgbRed: 0.76, green: 1, blue: 0.92, alpha: 1)
        sample.insertionPointColor = sample.textColor ?? .labelColor
        sample.setAccessibilityLabel("Gõ thử")
        area.documentView = sample

        let sampleTitle = label("Gõ thử")
        let escapeHelp = NSTextField(labelWithString: "Nhấn Esc trong lúc gõ để trả từ về chuỗi phím ban đầu.")
        let quickHint = detail("Gõ cc, gg, kk, nn, pp, qq hoặc tt ở đầu từ để viết ch, gi, kh, ng, ph, qu hoặc th.")
        let body = layout(
            [sourceStatus, activateSource, options, restore, quickTelex, quickHint, shortcut, shortcutStatus, keyboardPermission,
             sampleTitle, sampleHint, area, escapeHelp],
            expand: [sourceStatus, quickHint, shortcutStatus, area]
        )
        body.setCustomSpacing(14, after: quickHint)
        body.setCustomSpacing(4, after: sampleTitle)
        return page(containing: body)
    }

    private func applicationsPage() -> NSView {
        remembersLanguage.target = self
        remembersLanguage.action = #selector(changeRememberedModes)
        applicationModes.target = self
        applicationModes.action = #selector(selectApplicationMode)
        applicationModes.setAccessibilityLabel("Ứng dụng đã lưu")
        applicationMode.addItems(withTitles: ["Tiếng Việt", "Tiếng Anh"])
        applicationMode.target = self
        applicationMode.action = #selector(changeApplicationMode)
        applicationMode.setAccessibilityLabel("Ngôn ngữ của ứng dụng")
        applicationDefault.addItems(withTitles: ["Tiếng Việt", "Tiếng Anh"])
        applicationDefault.target = self
        applicationDefault.action = #selector(changeDefaultLanguage)
        applicationDefault.setAccessibilityLabel("Ngôn ngữ mặc định")
        forgetApplication.target = self
        forgetApplication.action = #selector(resetApplicationMode)
        let choices = NSStackView(views: [applicationModes, applicationMode, forgetApplication])
        let defaultRow = NSStackView(views: [label("Ngôn ngữ mặc định"), applicationDefault])
        let addApplication = NSButton(title: "Chọn ứng dụng…", target: self, action: #selector(addApplicationMode))
        let hint = detail("Đổi VI/EN khi một ứng dụng đang mở. NANO sẽ dùng lại lựa chọn đó khi bạn quay lại ứng dụng.")
        let body = layout([remembersLanguage, hint, defaultRow, label("Ứng dụng đã lưu"), choices, addApplication, appModeHint],
                          expand: [hint, appModeHint])
        body.setCustomSpacing(18, after: hint)
        return page(containing: body)
    }

    private func updatePage() -> NSView {
        autoUpdate.target = self
        autoUpdate.action = #selector(changeAutoUpdate)
        autoUpdate.state = settings.automaticallyUpdates ? .on : .off
        autoUpdate.isEnabled = updater != nil
        updateButton.target = self
        updateButton.action = #selector(checkForUpdates)
        let releases = NSButton(title: "Mở GitHub Releases", target: self, action: #selector(openReleases))
        let hint = detail("NANO kiểm tra chữ ký gói tải về và chờ bạn ngừng gõ trước khi tự khởi động lại.")
        let buttons = NSStackView(views: [updateButton, releases])
        let body = layout([label("NANO MacVietKey \(ReleaseUpdater.version)"), autoUpdate, hint, updateStatus, buttons],
                          expand: [hint, updateStatus])
        body.setCustomSpacing(16, after: hint)
        displayUpdate(updater?.status ?? .failed("Mở Cài đặt từ thanh menu NANO để kiểm tra cập nhật."))
        return page(containing: body)
    }

    private func detail(_ string: String) -> NSTextField {
        let field = NSTextField(wrappingLabelWithString: string)
        field.textColor = .secondaryLabelColor
        return field
    }

    private func reloadApplications() {
        applicationDefault.selectItem(at: settings.isVietnamese ? 0 : 1)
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
        finderCut.state = settings.finderCutEnabled ? .on : .off
        finderCut.target = self
        finderCut.action = #selector(changeFinderCut)
        finderPermission.target = self
        finderPermission.action = #selector(askForFinderPermission)
        finderKeyboardPermission.target = self
        finderKeyboardPermission.action = #selector(askForKeyboardPermission)

        let howTo = NSTextField(wrappingLabelWithString:
            "Chọn tệp, nhấn Command + X, rồi mở thư mục đích và nhấn Command + V."
        )
        let body = layout([finderCut, howTo, finderStatus, finderKeyboardPermission, finderPermission],
                          expand: [howTo, finderStatus])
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
        let page = NSView()
        page.addSubview(body)
        NSLayoutConstraint.activate([
            body.leadingAnchor.constraint(equalTo: page.leadingAnchor, constant: 24),
            body.trailingAnchor.constraint(equalTo: page.trailingAnchor, constant: -24),
            body.topAnchor.constraint(equalTo: page.topAnchor, constant: 22),
            body.bottomAnchor.constraint(lessThanOrEqualTo: page.bottomAnchor, constant: -20),
        ])
        return page
    }

    @objc private func changeMethod() {
        didChangeSettings()
        settings.method = method.indexOfSelectedItem == 0 ? .telex : .vni
        reloadControls()
    }

    @objc private func changeToneStyle() {
        didChangeSettings()
        settings.toneStyle = toneStyle.indexOfSelectedItem == 0 ? .modern : .traditional
    }

    @objc private func changeFinderCut() {
        settings.finderCutEnabled = finderCut.state == .on
        didChangeFinder()
    }

    @objc private func activateNano() {
        selectInputSource()
    }

    @objc private func changeRestore() {
        didChangeSettings()
        settings.restoresForeignWords = restore.state == .on
    }

    @objc private func changeQuickTelex() {
        didChangeSettings()
        settings.quickTelex = quickTelex.state == .on
    }

    @objc private func changeShortcut() {
        settings.keyboardShortcutEnabled = shortcut.state == .on
        didChangeSettings()
    }

    @objc private func changeRememberedModes() {
        didChangeSettings()
        settings.remembersLanguage = remembersLanguage.state == .on
        reloadApplications()
        didChangeSettings()
    }

    @objc private func selectApplicationMode() {
        let id = applicationModes.selectedItem?.representedObject as? String
        let language = id.flatMap { settings.applicationLanguages[$0] }
        applicationModes.isEnabled = language != nil
        applicationMode.isEnabled = language != nil
        forgetApplication.isEnabled = language != nil
        applicationMode.selectItem(at: language == false ? 1 : 0)
        appModeHint.stringValue = settings.remembersLanguage
            ? "Mặc định cho ứng dụng mới: \(settings.isVietnamese ? "tiếng Việt" : "tiếng Anh")."
            : "NANO đang dùng chung một chế độ cho mọi ứng dụng."
    }

    @objc private func changeApplicationMode() {
        guard let id = applicationModes.selectedItem?.representedObject as? String else { return }
        didChangeSettings()
        settings.applicationLanguages[id] = applicationMode.indexOfSelectedItem == 0
        didChangeSettings()
    }

    @objc private func changeDefaultLanguage() {
        didChangeSettings()
        settings.isVietnamese = applicationDefault.indexOfSelectedItem == 0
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
        settings.automaticallyUpdates = autoUpdate.state == .on
        if settings.automaticallyUpdates { updater?.check() }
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
