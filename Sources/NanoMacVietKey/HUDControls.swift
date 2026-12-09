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
    private let track = NSBox()
    private let thumb = NSBox()
    private let light = NSButton()
    private let dark = NSButton()
    private let onChange: (Bool) -> Void
    private var isDark: Bool?
    private var dragOffset: CGFloat?
    private var thumbPosition: NSLayoutConstraint!

    init(onChange: @escaping (Bool) -> Void) {
        self.onChange = onChange
        super.init(frame: .zero)
        let divider = NSBox()
        divider.boxType = .separator
        configure(track, color: SettingsStyle.canvas, radius: 16)
        configure(thumb, color: SettingsStyle.selection, radius: 13)
        thumb.setAccessibilityElement(false)
        configure(light, title: "Sáng", icon: "sun", action: #selector(selectLight))
        configure(dark, title: "Tối", icon: "moon", action: #selector(selectDark))
        let choices = NSStackView(views: [light, dark])
        choices.distribution = .fillEqually
        choices.spacing = 0
        choices.translatesAutoresizingMaskIntoConstraints = false
        track.addSubview(thumb)
        track.addSubview(choices)
        track.addGestureRecognizer(NSPanGestureRecognizer(target: self, action: #selector(dragTheme(_:))))

        for view in [divider, track] {
            view.translatesAutoresizingMaskIntoConstraints = false
            addSubview(view)
        }
        thumbPosition = thumb.leadingAnchor.constraint(equalTo: track.leadingAnchor, constant: 3)
        NSLayoutConstraint.activate([
            divider.leadingAnchor.constraint(equalTo: leadingAnchor),
            divider.trailingAnchor.constraint(equalTo: trailingAnchor),
            divider.topAnchor.constraint(equalTo: topAnchor),
            track.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 2),
            track.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -2),
            track.topAnchor.constraint(equalTo: divider.bottomAnchor, constant: 10),
            track.bottomAnchor.constraint(equalTo: bottomAnchor),
            track.heightAnchor.constraint(equalToConstant: 34),
            thumbPosition,
            thumb.topAnchor.constraint(equalTo: track.topAnchor, constant: 3),
            thumb.bottomAnchor.constraint(equalTo: track.bottomAnchor, constant: -3),
            thumb.widthAnchor.constraint(equalTo: light.widthAnchor),
            choices.leadingAnchor.constraint(equalTo: track.leadingAnchor, constant: 3),
            choices.trailingAnchor.constraint(equalTo: track.trailingAnchor, constant: -3),
            choices.topAnchor.constraint(equalTo: track.topAnchor, constant: 3),
            choices.bottomAnchor.constraint(equalTo: track.bottomAnchor, constant: -3),
        ])
    }

    required init?(coder: NSCoder) { nil }

    override func layout() {
        super.layout()
        let position = dragOffset ?? thumbOffset(isDark == true)
        if thumbPosition.constant != position {
            thumbPosition.constant = position
        }
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        sync()
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        sync()
    }

    @objc private func selectLight() { select(false) }
    @objc private func selectDark() { select(true) }

    @objc private func dragTheme(_ gesture: NSPanGestureRecognizer) {
        switch gesture.state {
        case .began, .changed:
            let offset = thumbOffset(isDark == true) + gesture.translation(in: track).x
            dragOffset = min(max(offset, 3), thumbOffset(true))
            thumbPosition.constant = dragOffset ?? 3
            layoutSubtreeIfNeeded()
        case .ended:
            select(gesture.location(in: track).x >= track.bounds.midX)
        case .cancelled, .failed:
            dragOffset = nil
            sync()
        default:
            break
        }
    }

    private func select(_ darkMode: Bool) {
        let previousX = thumb.layer?.presentation()?.position.x ?? thumb.layer?.position.x
        dragOffset = nil
        onChange(darkMode)
        sync()
        layoutSubtreeIfNeeded()
        guard let previousX, let layer = thumb.layer, previousX != layer.position.x,
              !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else { return }
        let slide = CABasicAnimation(keyPath: "position.x")
        slide.fromValue = previousX
        slide.duration = 0.23
        slide.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        layer.add(slide, forKey: "themeSlide")
    }

    private func sync() {
        let darkMode = effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        isDark = darkMode
        light.state = darkMode ? .off : .on
        dark.state = darkMode ? .on : .off
        light.alphaValue = darkMode ? 0.78 : 1
        dark.alphaValue = darkMode ? 1 : 0.78
        thumbPosition.constant = thumbOffset(darkMode)
    }

    private func thumbOffset(_ darkMode: Bool) -> CGFloat {
        darkMode ? max(3, track.bounds.midX) : 3
    }

    private func configure(_ box: NSBox, color: NSColor, radius: CGFloat) {
        box.boxType = .custom
        box.borderWidth = 0
        box.fillColor = color
        box.cornerRadius = radius
        box.wantsLayer = true
        box.translatesAutoresizingMaskIntoConstraints = false
    }

    private func configure(_ button: NSButton, title: String, icon: String, action: Selector) {
        button.title = title
        button.font = .systemFont(ofSize: 11, weight: .semibold)
        button.image = MotionIcon.image(icon, size: 19)
        button.imagePosition = .imageLeft
        button.imageScaling = .scaleNone
        button.setButtonType(.pushOnPushOff)
        button.isBordered = false
        button.target = self
        button.action = action
        button.setAccessibilityRole(.radioButton)
        button.setAccessibilityLabel("Giao diện \(title.lowercased())")
    }
}
