import AppKit
import UniformTypeIdentifiers

final class ReplacementSettingsView: NSView {
    private let settings: AppSettings
    private let didChangeSettings: () -> Void
    private lazy var enabled = SettingsToggleRow("Bật gõ tắt", target: self, action: #selector(toggle))
    private let entries = NSPopUpButton()
    private let abbreviation = NSTextField()
    private let phrase = NSTextField()
    private let feedback = NSTextField(wrappingLabelWithString: "")
    private let remove = NSButton(title: "Xóa mục", target: nil, action: nil)

    init(settings: AppSettings, didChangeSettings: @escaping () -> Void, frame: NSRect) {
        self.settings = settings
        self.didChangeSettings = didChangeSettings
        super.init(frame: frame)

        let hint = NSTextField(wrappingLabelWithString:
            "Ví dụ, lưu “dc” thành “địa chỉ”, rồi gõ dc và nhấn dấu cách trong chế độ tiếng Việt."
        )
        entries.target = self
        entries.action = #selector(selectEntry)
        entries.setAccessibilityLabel("Mục gõ tắt đã lưu")
        abbreviation.setAccessibilityLabel("Chữ viết tắt")
        phrase.setAccessibilityLabel("Nội dung thay thế")
        abbreviation.placeholderString = "dc"
        phrase.placeholderString = "địa chỉ"
        abbreviation.isAutomaticTextCompletionEnabled = false
        let form = NSGridView(views: [
            [NSTextField(labelWithString: "Mục gõ tắt"), entries],
            [NSTextField(labelWithString: "Chữ viết tắt"), abbreviation],
            [NSTextField(labelWithString: "Nội dung"), phrase],
        ])
        form.column(at: 0).xPlacement = .leading
        form.column(at: 0).width = 127
        form.column(at: 1).xPlacement = .fill
        form.columnSpacing = 16
        form.rowSpacing = 12
        form.yPlacement = .center

        let save = NSButton(title: "Lưu mục", target: self, action: #selector(saveEntry))
        remove.target = self
        remove.action = #selector(removeEntry)
        let buttons = NSStackView(views: [save, remove])
        buttons.spacing = 8
        let importButton = NSButton(title: "Nhập JSON…", target: self, action: #selector(importReplacements))
        let exportButton = NSButton(title: "Xuất JSON…", target: self, action: #selector(exportReplacements))
        let fileButtons = NSStackView(views: [importButton, exportButton])
        let divider = NSBox()
        divider.boxType = .separator
        let stack = NSStackView(views: [enabled, hint, form, buttons, divider, fileButtons, feedback])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 24),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -24),
            stack.topAnchor.constraint(equalTo: topAnchor, constant: 22),
            stack.bottomAnchor.constraint(lessThanOrEqualTo: bottomAnchor, constant: -20),
            form.widthAnchor.constraint(equalTo: stack.widthAnchor),
            enabled.widthAnchor.constraint(equalTo: stack.widthAnchor),
            divider.widthAnchor.constraint(equalTo: stack.widthAnchor),
            feedback.widthAnchor.constraint(equalTo: stack.widthAnchor),
            hint.widthAnchor.constraint(equalTo: stack.widthAnchor),
        ])
        reloadToggle()
        reloadEntries()
    }

    required init?(coder: NSCoder) { nil }

    func reloadToggle() {
        enabled.control.state = settings.replacementsEnabled ? .on : .off
    }

    private func reloadEntries(selecting key: String? = nil) {
        entries.removeAllItems()
        entries.addItem(withTitle: "Thêm mục mới")
        entries.addItems(withTitles: settings.replacements.keys.sorted())
        if let key {
            entries.selectItem(withTitle: key)
        }
        selectEntry()
    }

    private var selectedKey: String? {
        entries.indexOfSelectedItem > 0 ? entries.titleOfSelectedItem : nil
    }

    @objc private func selectEntry() {
        let key = selectedKey
        abbreviation.stringValue = key ?? ""
        abbreviation.isEditable = key == nil
        phrase.stringValue = key.flatMap { settings.replacements[$0] } ?? ""
        remove.isEnabled = key != nil
        feedback.stringValue = ""
    }

    @objc private func toggle() {
        didChangeSettings()
        settings.replacementsEnabled = enabled.control.state == .on
    }

    @objc private func saveEntry() {
        let key = abbreviation.stringValue.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let value = phrase.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard Self.isValid(key) else {
            feedback.stringValue = "Nhập từ 1 đến 32 chữ cái từ A đến Z cho chữ viết tắt."
            return
        }
        guard !value.isEmpty else {
            feedback.stringValue = "Nhập nội dung thay thế."
            return
        }
        if selectedKey == nil, settings.replacements[key] != nil {
            feedback.stringValue = "Chữ viết tắt này đã có. Chọn mục đã lưu để sửa nội dung."
            return
        }
        didChangeSettings()
        settings.replacements[key] = value
        reloadEntries(selecting: key)
        feedback.stringValue = "Đã lưu “\(key)”."
    }

    @objc private func removeEntry() {
        guard let key = selectedKey else { return }
        didChangeSettings()
        settings.replacements.removeValue(forKey: key)
        reloadEntries()
        feedback.stringValue = "Đã xóa “\(key)”."
    }

    private static func isValid(_ abbreviation: String) -> Bool {
        (1...32).contains(abbreviation.utf16.count) &&
            abbreviation.unicodeScalars.allSatisfy { (97...122).contains($0.value) }
    }

    @objc private func importReplacements() {
        guard let window else { return }
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json]
        panel.message = "Nhập thêm các mục gõ tắt. Mục trùng sẽ giữ nội dung đang dùng."
        panel.beginSheetModal(for: window) { [weak self] result in
            guard result == .OK, let self, let file = panel.url else { return }
            do {
                let size = try file.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
                guard (1...2_000_000).contains(size) else {
                    self.feedback.stringValue = "Chọn tệp JSON có nội dung và dung lượng tối đa 2 MB."
                    return
                }
                let data = try Data(contentsOf: file)
                let entries = try JSONDecoder().decode([String: String].self, from: data)
                guard entries.allSatisfy({ Self.isValid($0.key) && !$0.value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) else {
                    self.feedback.stringValue = "Tệp có chữ viết tắt hoặc nội dung thay thế không hợp lệ."
                    return
                }
                self.didChangeSettings()
                let before = self.settings.replacements.count
                self.settings.replacements.merge(entries) { current, _ in current }
                let added = self.settings.replacements.count - before
                self.reloadEntries()
                self.feedback.stringValue = "Đã nhập \(added) mục. Giữ nguyên \(entries.count - added) mục trùng."
            } catch {
                self.feedback.stringValue = "Không đọc được danh sách gõ tắt từ tệp JSON."
            }
        }
    }

    @objc private func exportReplacements() {
        guard let window else { return }
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json]
        panel.nameFieldStringValue = "nano-go-tat.json"
        panel.beginSheetModal(for: window) { [weak self] result in
            guard result == .OK, let self, let file = panel.url else { return }
            do {
                let encoder = JSONEncoder()
                encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
                try encoder.encode(self.settings.replacements).write(to: file, options: .atomic)
                self.feedback.stringValue = "Đã xuất \(self.settings.replacements.count) mục."
            } catch {
                self.feedback.stringValue = "Không lưu được tệp gõ tắt."
            }
        }
    }
}
