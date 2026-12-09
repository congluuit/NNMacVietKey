import AppKit

final class SettingsNavigation: NSViewController, NSTableViewDataSource, NSTableViewDelegate {
    private let pages: [(title: String, icon: String, content: NSView)]
    private let footer: NSView
    private let table = NSTableView()
    private let body = NSView()
    private var currentPage: NSView?

    init(pages: [(String, String, NSView)], footer: NSView) {
        self.pages = pages
        self.footer = footer
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { nil }

    override func loadView() {
        let root = SettingsSurface(SettingsStyle.canvas)
        let sidebar = SettingsSurface(SettingsStyle.surface)
        let icon = NSImageView(image: NSApp.applicationIconImage)
        icon.imageScaling = .scaleProportionallyDown
        icon.setAccessibilityElement(false)
        let title = NSTextField(labelWithString: "NANO MacVietKey")
        title.font = .systemFont(ofSize: 13, weight: .semibold)
        let column = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("settings"))
        table.addTableColumn(column)
        table.style = .sourceList
        table.selectionHighlightStyle = .regular
        table.headerView = nil
        table.backgroundColor = .clear
        table.rowHeight = 42
        table.columnAutoresizingStyle = .lastColumnOnlyAutoresizingStyle
        table.allowsEmptySelection = false
        table.setAccessibilityLabel("Mục cài đặt")
        table.dataSource = self
        table.delegate = self
        let scroll = NSScrollView()
        scroll.drawsBackground = false
        scroll.documentView = table
        let divider = NSBox()
        divider.boxType = .separator
        for child in [sidebar, divider, body] {
            child.translatesAutoresizingMaskIntoConstraints = false
            root.addSubview(child)
        }
        for child in [icon, title, scroll, footer] {
            child.translatesAutoresizingMaskIntoConstraints = false
            sidebar.addSubview(child)
        }
        NSLayoutConstraint.activate([
            sidebar.leadingAnchor.constraint(equalTo: root.leadingAnchor),
            sidebar.widthAnchor.constraint(equalToConstant: 196),
            sidebar.topAnchor.constraint(equalTo: root.topAnchor),
            sidebar.bottomAnchor.constraint(equalTo: root.bottomAnchor),
            icon.leadingAnchor.constraint(equalTo: sidebar.leadingAnchor, constant: 15),
            icon.topAnchor.constraint(equalTo: sidebar.topAnchor, constant: 18),
            icon.widthAnchor.constraint(equalToConstant: 32),
            icon.heightAnchor.constraint(equalTo: icon.widthAnchor),
            title.leadingAnchor.constraint(equalTo: icon.trailingAnchor, constant: 8),
            title.centerYAnchor.constraint(equalTo: icon.centerYAnchor),
            scroll.leadingAnchor.constraint(equalTo: sidebar.leadingAnchor, constant: 7),
            scroll.trailingAnchor.constraint(equalTo: sidebar.trailingAnchor, constant: -7),
            scroll.topAnchor.constraint(equalTo: icon.bottomAnchor, constant: 16),
            scroll.bottomAnchor.constraint(equalTo: footer.topAnchor, constant: -12),
            footer.leadingAnchor.constraint(equalTo: sidebar.leadingAnchor, constant: 12),
            footer.trailingAnchor.constraint(equalTo: sidebar.trailingAnchor, constant: -12),
            footer.bottomAnchor.constraint(equalTo: sidebar.bottomAnchor, constant: -16),
            divider.leadingAnchor.constraint(equalTo: sidebar.trailingAnchor),
            divider.widthAnchor.constraint(equalToConstant: 1),
            divider.topAnchor.constraint(equalTo: root.topAnchor),
            divider.bottomAnchor.constraint(equalTo: root.bottomAnchor),
            body.leadingAnchor.constraint(equalTo: divider.trailingAnchor),
            body.trailingAnchor.constraint(equalTo: root.trailingAnchor),
            body.topAnchor.constraint(equalTo: root.topAnchor),
            body.bottomAnchor.constraint(equalTo: root.bottomAnchor),
        ])
        view = root
        select(0)
    }

    func select(_ index: Int) {
        _ = view
        guard pages.indices.contains(index) else { return }
        table.selectRowIndexes(IndexSet(integer: index), byExtendingSelection: false)
        display(index)
    }

    func numberOfRows(in tableView: NSTableView) -> Int { pages.count }

    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        let label = NSTextField(labelWithString: pages[row].title)
        label.font = .systemFont(ofSize: 13, weight: .medium)
        label.textColor = .labelColor
        label.translatesAutoresizingMaskIntoConstraints = false
        let cell = NSTableCellView()
        let icon = MotionIcon.imageView(pages[row].icon, size: 24)
        icon.translatesAutoresizingMaskIntoConstraints = false
        cell.addSubview(icon)
        cell.addSubview(label)
        NSLayoutConstraint.activate([
            icon.leadingAnchor.constraint(equalTo: cell.leadingAnchor),
            icon.centerYAnchor.constraint(equalTo: cell.centerYAnchor),
            label.leadingAnchor.constraint(equalTo: icon.trailingAnchor, constant: 8),
            label.trailingAnchor.constraint(lessThanOrEqualTo: cell.trailingAnchor),
            label.centerYAnchor.constraint(equalTo: cell.centerYAnchor),
        ])
        return cell
    }

    func tableView(_ tableView: NSTableView, rowViewForRow row: Int) -> NSTableRowView? {
        SettingsNavigationRow()
    }

    func tableViewSelectionDidChange(_ notification: Notification) {
        guard pages.indices.contains(table.selectedRow) else { return }
        display(table.selectedRow)
    }

    private func display(_ index: Int) {
        let (title, image, page) = pages[index]
        guard currentPage !== page else { return }
        body.subviews.forEach { $0.removeFromSuperview() }
        currentPage = page
        let heading = NSTextField(labelWithString: title)
        heading.font = .monospacedSystemFont(ofSize: 24, weight: .semibold)
        heading.textColor = SettingsStyle.accent
        let icon = MotionIcon.imageView(image, size: 34)
        let header = NSStackView(views: [icon, heading])
        header.spacing = 12
        header.alignment = .centerY
        let frame = HUDFrame()
        for child in [frame, header, page] {
            child.translatesAutoresizingMaskIntoConstraints = false
            body.addSubview(child)
        }
        NSLayoutConstraint.activate([
            frame.leadingAnchor.constraint(equalTo: body.leadingAnchor, constant: 24),
            frame.trailingAnchor.constraint(equalTo: body.trailingAnchor, constant: -24),
            frame.topAnchor.constraint(equalTo: body.topAnchor, constant: 16),
            frame.heightAnchor.constraint(equalToConstant: 57),
            header.leadingAnchor.constraint(equalTo: frame.leadingAnchor, constant: 17),
            header.trailingAnchor.constraint(lessThanOrEqualTo: frame.trailingAnchor, constant: -12),
            header.centerYAnchor.constraint(equalTo: frame.centerYAnchor),
            page.leadingAnchor.constraint(equalTo: body.leadingAnchor),
            page.trailingAnchor.constraint(equalTo: body.trailingAnchor),
            page.topAnchor.constraint(equalTo: frame.bottomAnchor),
            page.bottomAnchor.constraint(equalTo: body.bottomAnchor),
        ])
    }
}

private final class SettingsNavigationRow: NSTableRowView {
    override func drawSelection(in dirtyRect: NSRect) {
        SettingsStyle.selection.setFill()
        NSBezierPath(roundedRect: bounds.insetBy(dx: 2, dy: 1), xRadius: 6, yRadius: 6).fill()
    }
}
