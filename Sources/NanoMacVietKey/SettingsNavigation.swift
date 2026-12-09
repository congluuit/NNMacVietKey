import AppKit

final class SettingsNavigation: NSViewController, NSTableViewDataSource, NSTableViewDelegate {
    private let pages: [(String, NSView)]
    private let table = NSTableView()
    private let body = NSView()
    private var currentPage: NSView?

    init(pages: [(String, NSView)]) {
        self.pages = pages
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
        table.rowHeight = 31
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
        for child in [icon, title, scroll] {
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
            scroll.bottomAnchor.constraint(equalTo: sidebar.bottomAnchor, constant: -12),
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
        let label = NSTextField(labelWithString: pages[row].0)
        label.font = .systemFont(ofSize: 13, weight: .medium)
        label.textColor = .labelColor
        label.translatesAutoresizingMaskIntoConstraints = false
        let cell = NSTableCellView()
        cell.addSubview(label)
        NSLayoutConstraint.activate([
            label.leadingAnchor.constraint(equalTo: cell.leadingAnchor),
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
        let (title, page) = pages[index]
        guard currentPage !== page else { return }
        body.subviews.forEach { $0.removeFromSuperview() }
        currentPage = page
        let heading = NSTextField(labelWithString: title)
        heading.font = .systemFont(ofSize: 25, weight: .semibold)
        heading.textColor = SettingsStyle.accent
        let divider = NSBox()
        divider.boxType = .custom
        divider.borderWidth = 0
        divider.fillColor = SettingsStyle.violet
        for child in [heading, divider, page] {
            child.translatesAutoresizingMaskIntoConstraints = false
            body.addSubview(child)
        }
        NSLayoutConstraint.activate([
            heading.leadingAnchor.constraint(equalTo: body.leadingAnchor, constant: 24),
            heading.topAnchor.constraint(equalTo: body.topAnchor, constant: 22),
            divider.leadingAnchor.constraint(equalTo: heading.leadingAnchor),
            divider.trailingAnchor.constraint(equalTo: body.trailingAnchor, constant: -24),
            divider.topAnchor.constraint(equalTo: heading.bottomAnchor, constant: 14),
            divider.heightAnchor.constraint(equalToConstant: 1),
            page.leadingAnchor.constraint(equalTo: body.leadingAnchor),
            page.trailingAnchor.constraint(equalTo: body.trailingAnchor),
            page.topAnchor.constraint(equalTo: divider.bottomAnchor),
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
