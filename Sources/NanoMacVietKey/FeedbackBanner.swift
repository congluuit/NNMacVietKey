import AppKit

final class FeedbackBanner {
    private lazy var panel: NSPanel = {
        let panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 320, height: 64),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered, defer: false
        )
        panel.isReleasedWhenClosed = false
        panel.level = .statusBar
        panel.ignoresMouseEvents = true
        panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.moveToActiveSpace, .transient, .ignoresCycle, .fullScreenAuxiliary]
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = true
        return panel
    }()
    private var hideTimer: Timer?

    func show(_ message: String) {
        guard let screen = NSScreen.screens.first(where: { $0.frame.contains(NSEvent.mouseLocation) })
                ?? NSScreen.main else { return }
        hideTimer?.invalidate()

        let label = NSTextField(wrappingLabelWithString: message)
        label.font = .systemFont(ofSize: NSFont.systemFontSize)
        label.preferredMaxLayoutWidth = 284

        let box = NSBox()
        box.boxType = .custom
        box.titlePosition = .noTitle
        box.cornerRadius = 10
        box.fillColor = .windowBackgroundColor
        box.borderColor = .separatorColor
        box.borderWidth = 1
        box.contentViewMargins = NSSize(width: 16, height: 12)
        box.contentView = label

        let width: CGFloat = 320
        let height = max(52, label.fittingSize.height + 26)
        let usable = screen.visibleFrame
        panel.contentView = box
        panel.setFrame(NSRect(x: usable.maxX - width - 16, y: usable.maxY - height - 12,
                              width: width, height: height), display: true)
        panel.orderFrontRegardless()

        NSAccessibility.post(element: panel, notification: .announcementRequested, userInfo: [
            .announcement: message,
            .priority: NSAccessibilityPriorityLevel.high.rawValue,
        ])
        hideTimer = Timer.scheduledTimer(withTimeInterval: 4, repeats: false) { [weak self] _ in
            self?.panel.orderOut(nil)
        }
    }
}
