import AppKit

enum MotionIcon {
    static func image(_ name: String, size: CGFloat) -> NSImage? {
        guard let file = Bundle.main.url(forResource: name, withExtension: "png", subdirectory: "MotionIcons"),
              let image = NSImage(contentsOf: file) else { return nil }
        image.size = NSSize(width: size, height: size)
        return image
    }

    static func imageView(_ name: String, size: CGFloat) -> NSImageView {
        let view = NSImageView(image: image(name, size: size) ?? NSImage(size: .zero))
        view.imageScaling = .scaleProportionallyDown
        view.setAccessibilityElement(false)
        view.widthAnchor.constraint(equalToConstant: size).isActive = true
        view.heightAnchor.constraint(equalToConstant: size).isActive = true
        return view
    }
}

final class HUDFrame: NSView {
    private static let artwork: NSImage? = Bundle.main.url(forResource: "hud-frame", withExtension: "png", subdirectory: "HUD")
        .flatMap(NSImage.init(contentsOf:))

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setAccessibilityElement(false)
    }

    required init?(coder: NSCoder) { nil }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        guard let artwork = Self.artwork else { return }
        let sourceWidths = [artwork.size.width * 0.12, artwork.size.width * 0.74, artwork.size.width * 0.14]
        let scale = min(bounds.height / artwork.size.height, bounds.width / artwork.size.width)
        let left = sourceWidths[0] * scale
        let right = sourceWidths[2] * scale
        let targetWidths = [left, bounds.width - left - right, right]
        var sourceX: CGFloat = 0
        var targetX: CGFloat = 0
        for (sourceWidth, targetWidth) in zip(sourceWidths, targetWidths) {
            let source = NSRect(x: sourceX, y: 0, width: sourceWidth, height: artwork.size.height)
            let target = NSRect(x: targetX, y: 0, width: targetWidth, height: bounds.height)
            artwork.draw(in: target, from: source, operation: .sourceOver, fraction: 0.85,
                         respectFlipped: true, hints: [.interpolation: NSImageInterpolation.high])
            sourceX += sourceWidth
            targetX += targetWidth
        }
    }
}

final class AppearanceToggle: NSView {
    private let control = NSSwitch()
    private let onChange: (Bool) -> Void

    init(onChange: @escaping (Bool) -> Void) {
        self.onChange = onChange
        super.init(frame: .zero)
        let border = NSBox()
        border.boxType = .separator
        control.target = self
        control.action = #selector(changeAppearance)
        control.setAccessibilityLabel("Giao diện tối")
        control.setAccessibilityHelp("Bật để dùng giao diện tối, tắt để dùng giao diện sáng.")
        control.setContentHuggingPriority(.required, for: .horizontal)
        control.setContentCompressionResistancePriority(.required, for: .horizontal)
        let light = Self.modeLabel("Sáng", icon: "sun")
        let dark = Self.modeLabel("Tối", icon: "moon")
        let options = NSStackView(views: [light, control, dark])
        options.alignment = .centerY
        options.spacing = 7
        light.widthAnchor.constraint(equalTo: dark.widthAnchor).isActive = true
        let stack = NSStackView(views: [border, options])
        stack.orientation = .vertical
        stack.spacing = 10
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor),
            stack.topAnchor.constraint(equalTo: topAnchor),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor),
            border.widthAnchor.constraint(equalTo: stack.widthAnchor),
            options.widthAnchor.constraint(equalTo: stack.widthAnchor),
            options.heightAnchor.constraint(equalToConstant: 33),
        ])
    }

    required init?(coder: NSCoder) { nil }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        sync()
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        sync()
    }

    @objc private func changeAppearance() {
        onChange(control.state == .on)
        sync()
    }

    private func sync() {
        let isDark = effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        control.state = isDark ? .on : .off
    }

    private static func modeLabel(_ title: String, icon: String) -> NSStackView {
        let text = NSTextField(labelWithString: title)
        text.font = .systemFont(ofSize: 11, weight: .medium)
        text.setAccessibilityElement(false)
        let label = NSStackView(views: [MotionIcon.imageView(icon, size: 19), text])
        label.alignment = .centerY
        label.spacing = 3
        return label
    }
}
