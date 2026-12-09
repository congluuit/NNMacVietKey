import AppKit
import QuartzCore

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
    private let light = NSButton(title: "Sáng", target: nil, action: nil)
    private let dark = NSButton(title: "Tối", target: nil, action: nil)
    private let onChange: (Bool) -> Void
    private let pulse = CASpringAnimation(keyPath: "transform.scale")

    init(onChange: @escaping (Bool) -> Void) {
        self.onChange = onChange
        super.init(frame: .zero)
        let border = NSBox()
        border.boxType = .separator
        for (button, icon, action) in [(light, "sun", #selector(selectLight)), (dark, "moon", #selector(selectDark))] {
            button.setButtonType(.pushOnPushOff)
            button.bezelStyle = .regularSquare
            button.image = MotionIcon.image(icon, size: 19)
            button.imagePosition = .imageLeft
            button.imageScaling = .scaleNone
            button.target = self
            button.action = action
            button.wantsLayer = true
            button.setAccessibilityLabel("Giao diện \(button.title.lowercased())")
        }
        let options = NSStackView(views: [light, dark])
        options.distribution = .fillEqually
        options.spacing = 4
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
        pulse.fromValue = 0.92
        pulse.toValue = 1
        pulse.damping = 17
        pulse.stiffness = 290
        pulse.duration = 0.28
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

    @objc private func selectLight() { select(false, button: light) }
    @objc private func selectDark() { select(true, button: dark) }

    private func select(_ isDark: Bool, button: NSButton) {
        onChange(isDark)
        sync()
        if !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion {
            button.layer?.add(pulse, forKey: "themeFeedback")
        }
    }

    private func sync() {
        let isDark = effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        light.state = isDark ? .off : .on
        dark.state = isDark ? .on : .off
    }
}
