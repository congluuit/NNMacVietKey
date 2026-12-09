import AppKit

enum SettingsStyle {
    static let canvas = color(dark: (0.028, 0.046, 0.086), light: (0.88, 0.94, 0.97))
    static let surface = color(dark: (0.059, 0.087, 0.136), light: (0.967, 0.985, 0.99))
    static let edge = color(dark: (0.19, 0.32, 0.43), light: (0.61, 0.73, 0.79))
    static let activeEdge = color(dark: (0.21, 0.57, 0.57), light: (0.31, 0.61, 0.62))
    static let selection = color(dark: (0.10, 0.23, 0.29), light: (0.77, 0.91, 0.92))
    static let accent = color(dark: (0.35, 0.96, 0.87), light: (0.01, 0.35, 0.38))
    static let violet = color(dark: (0.67, 0.61, 1), light: (0.36, 0.23, 0.63))
    static let console = color(dark: (0.017, 0.028, 0.05), light: (0.91, 0.969, 0.967))

    private static func color(dark: (CGFloat, CGFloat, CGFloat), light: (CGFloat, CGFloat, CGFloat)) -> NSColor {
        NSColor(name: nil) { appearance in
            let value = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? dark : light
            return NSColor(srgbRed: value.0, green: value.1, blue: value.2, alpha: 1)
        }
    }
}

final class SettingsSurface: NSView {
    private let color: NSColor

    init(_ color: NSColor) {
        self.color = color
        super.init(frame: .zero)
        wantsLayer = true
    }

    required init?(coder: NSCoder) { nil }
    override var wantsUpdateLayer: Bool { true }

    override func updateLayer() {
        effectiveAppearance.performAsCurrentDrawingAppearance {
            layer?.backgroundColor = color.cgColor
        }
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        needsDisplay = true
    }
}

final class SettingsToggleRow: NSView {
    let control = SettingsSwitch()
    private let preferredHeight: CGFloat

    init(_ title: String, detail: String? = nil, target: AnyObject, action: Selector) {
        preferredHeight = detail == nil ? 43 : 52
        super.init(frame: .zero)
        let name = NSTextField(labelWithString: title)
        name.font = .systemFont(ofSize: 13, weight: .medium)
        let labels = NSStackView(views: [name])
        labels.orientation = .vertical
        labels.alignment = .leading
        labels.spacing = 3
        if let detail {
            let caption = NSTextField(wrappingLabelWithString: detail)
            caption.font = .systemFont(ofSize: 11)
            caption.textColor = .secondaryLabelColor
            labels.addArrangedSubview(caption)
            caption.widthAnchor.constraint(lessThanOrEqualTo: labels.widthAnchor).isActive = true
        }

        control.target = target
        control.action = action
        control.setAccessibilityLabel(title)
        control.setAccessibilityHelp(detail)
        control.setContentHuggingPriority(.required, for: .horizontal)
        control.setContentCompressionResistancePriority(.required, for: .horizontal)
        let surface = NSBox()
        surface.boxType = .custom
        surface.borderWidth = 1
        surface.borderColor = SettingsStyle.edge
        surface.fillColor = SettingsStyle.surface
        surface.cornerRadius = 8
        control.didChangeState = { [weak surface] state in
            surface?.borderColor = state == .on ? SettingsStyle.activeEdge : SettingsStyle.edge
        }
        surface.translatesAutoresizingMaskIntoConstraints = false
        labels.translatesAutoresizingMaskIntoConstraints = false
        control.translatesAutoresizingMaskIntoConstraints = false
        addSubview(surface)
        addSubview(labels)
        addSubview(control)
        NSLayoutConstraint.activate([
            surface.leadingAnchor.constraint(equalTo: leadingAnchor),
            surface.trailingAnchor.constraint(equalTo: trailingAnchor),
            surface.topAnchor.constraint(equalTo: topAnchor),
            surface.bottomAnchor.constraint(equalTo: bottomAnchor),
            labels.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 12),
            labels.trailingAnchor.constraint(lessThanOrEqualTo: control.leadingAnchor, constant: -14),
            labels.centerYAnchor.constraint(equalTo: centerYAnchor),
            control.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -12),
            control.centerYAnchor.constraint(equalTo: centerYAnchor),
            heightAnchor.constraint(greaterThanOrEqualTo: labels.heightAnchor, constant: 16),
            heightAnchor.constraint(greaterThanOrEqualToConstant: 39),
        ])
    }

    required init?(coder: NSCoder) { nil }
    override var intrinsicContentSize: NSSize { NSSize(width: NSView.noIntrinsicMetric, height: preferredHeight) }
}

final class SettingsSwitch: NSSwitch {
    var didChangeState: ((NSControl.StateValue) -> Void)?

    override var state: NSControl.StateValue {
        didSet { didChangeState?(state) }
    }
}
