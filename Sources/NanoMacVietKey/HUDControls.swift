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
    private let slider: TwoOptionSlider

    init(onChange: @escaping (Bool) -> Void) {
        slider = TwoOptionSlider("Sáng", "Tối", label: "Giao diện", icons: ("sun", "moon"), onChange: onChange)
        super.init(frame: .zero)
        let divider = NSBox()
        divider.boxType = .separator
        let stack = NSStackView(views: [divider, slider])
        stack.orientation = .vertical
        stack.spacing = 10
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor),
            stack.topAnchor.constraint(equalTo: topAnchor),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor),
            divider.widthAnchor.constraint(equalTo: stack.widthAnchor),
            slider.widthAnchor.constraint(equalTo: stack.widthAnchor, constant: -4),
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

    private func sync() {
        slider.isSecondSelected = effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
    }
}

final class TwoOptionSlider: NSView {
    private let track = NSBox()
    private let thumb = NSBox()
    private let first = NSButton()
    private let second = NSButton()
    private let onChange: (Bool) -> Void
    private let preferredWidth: CGFloat
    private var dragOffset: CGFloat?
    private var thumbPosition: NSLayoutConstraint!

    var initialFocus: NSView { isSecondSelected ? second : first }
    var isSecondSelected = false {
        didSet { sync() }
    }
    var isEnabled = true {
        didSet {
            first.isEnabled = isEnabled
            second.isEnabled = isEnabled
            thumb.isHidden = !isEnabled
            if !isEnabled { dragOffset = nil }
            sync()
        }
    }

    init(_ firstTitle: String, _ secondTitle: String, label: String, width: CGFloat = 160,
         icons: (String, String)? = nil, onChange: @escaping (Bool) -> Void) {
        self.onChange = onChange
        preferredWidth = width
        super.init(frame: .zero)
        configure(track, color: SettingsStyle.canvas, radius: 16)
        track.borderWidth = 1
        track.borderColor = SettingsStyle.edge
        configure(thumb, color: SettingsStyle.selection, radius: 13)
        thumb.setAccessibilityElement(false)
        configure(first, title: firstTitle, label: label, icon: icons?.0, action: #selector(selectFirst))
        configure(second, title: secondTitle, label: label, icon: icons?.1, action: #selector(selectSecond))
        let choices = NSStackView(views: [first, second])
        choices.distribution = .fillEqually
        choices.spacing = 0
        choices.translatesAutoresizingMaskIntoConstraints = false
        track.addSubview(thumb)
        track.addSubview(choices)
        track.addGestureRecognizer(NSPanGestureRecognizer(target: self, action: #selector(dragSelection(_:))))

        addSubview(track)
        thumbPosition = thumb.leadingAnchor.constraint(equalTo: track.leadingAnchor, constant: 3)
        NSLayoutConstraint.activate([
            track.leadingAnchor.constraint(equalTo: leadingAnchor),
            track.trailingAnchor.constraint(equalTo: trailingAnchor),
            track.topAnchor.constraint(equalTo: topAnchor),
            track.bottomAnchor.constraint(equalTo: bottomAnchor),
            track.heightAnchor.constraint(equalToConstant: 34),
            thumbPosition,
            thumb.topAnchor.constraint(equalTo: track.topAnchor, constant: 3),
            thumb.bottomAnchor.constraint(equalTo: track.bottomAnchor, constant: -3),
            thumb.widthAnchor.constraint(equalTo: first.widthAnchor),
            choices.leadingAnchor.constraint(equalTo: track.leadingAnchor, constant: 3),
            choices.trailingAnchor.constraint(equalTo: track.trailingAnchor, constant: -3),
            choices.topAnchor.constraint(equalTo: track.topAnchor, constant: 3),
            choices.bottomAnchor.constraint(equalTo: track.bottomAnchor, constant: -3),
        ])
        sync()
    }

    required init?(coder: NSCoder) { nil }
    override var intrinsicContentSize: NSSize { NSSize(width: preferredWidth, height: 34) }

    override func layout() {
        super.layout()
        let position = dragOffset ?? thumbOffset(isSecondSelected)
        if thumbPosition.constant != position {
            thumbPosition.constant = position
        }
    }

    @objc private func selectFirst() { select(false) }
    @objc private func selectSecond() { select(true) }

    @objc private func dragSelection(_ gesture: NSPanGestureRecognizer) {
        guard isEnabled else { return }
        switch gesture.state {
        case .began, .changed:
            let offset = thumbOffset(isSecondSelected) + gesture.translation(in: track).x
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

    private func select(_ useSecond: Bool) {
        guard isEnabled else { return }
        let previousX = thumb.layer?.presentation()?.position.x ?? thumb.layer?.position.x
        dragOffset = nil
        let changed = useSecond != isSecondSelected
        isSecondSelected = useSecond
        if changed { onChange(useSecond) }
        layoutSubtreeIfNeeded()
        guard let previousX, let layer = thumb.layer, previousX != layer.position.x,
              !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else { return }
        let slide = CABasicAnimation(keyPath: "position.x")
        slide.fromValue = previousX
        slide.duration = 0.23
        slide.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        layer.add(slide, forKey: "selectionSlide")
    }

    private func sync() {
        first.state = isEnabled && !isSecondSelected ? .on : .off
        second.state = isEnabled && isSecondSelected ? .on : .off
        first.alphaValue = isSecondSelected ? 0.78 : 1
        second.alphaValue = isSecondSelected ? 1 : 0.78
        thumbPosition.constant = thumbOffset(isSecondSelected)
    }

    private func thumbOffset(_ useSecond: Bool) -> CGFloat {
        useSecond ? max(3, track.bounds.midX) : 3
    }

    private func configure(_ box: NSBox, color: NSColor, radius: CGFloat) {
        box.boxType = .custom
        box.borderWidth = 0
        box.fillColor = color
        box.cornerRadius = radius
        box.wantsLayer = true
        box.translatesAutoresizingMaskIntoConstraints = false
    }

    private func configure(_ button: NSButton, title: String, label: String, icon: String?, action: Selector) {
        button.title = title
        button.font = .systemFont(ofSize: 11, weight: .semibold)
        if let icon {
            button.image = MotionIcon.image(icon, size: 19)
            button.imagePosition = .imageLeft
            button.imageScaling = .scaleNone
        }
        button.setButtonType(.pushOnPushOff)
        button.isBordered = false
        button.target = self
        button.action = action
        button.setAccessibilityRole(.radioButton)
        button.setAccessibilityLabel("\(label), \(title)")
    }
}
