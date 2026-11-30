import AppKit

/// Flipped container for the children of a glass surface (top-left origin, like the panels).
@MainActor final class GlassContent: NSView {
    override var isFlipped: Bool { true }
}

/// A floating Liquid Glass surface over the canvas. macOS 26 and later use the system glass
/// (`NSGlassEffectView`); earlier systems get a within-window blur with the same shape,
/// hairline and shadow, so the layout and spacing are identical on every supported macOS.
@MainActor final class GlassSurface: NSView {
    /// Children go here; it always fills the surface.
    let content = GlassContent()
    var cornerRadius: CGFloat { didSet { if cornerRadius != oldValue { applyShape() } } }
    /// Tinted ("prominent") glass for the one primary action of a surface.
    var tint: NSColor? { didSet { applyShape() } }
    private let effect: NSView

    // System glass needs the macOS 26 SDK (Swift 6.2, Xcode 26+). Older toolchains (CI on
    // Xcode 16) build the blur fallback only.
    static var usesSystemGlass: Bool {
        #if compiler(>=6.2)
        if #available(macOS 26.0, *) { return true }
        #endif
        return false
    }

    init(cornerRadius: CGFloat, identifier: String? = nil) {
        self.cornerRadius = cornerRadius
        var system: NSView?
        #if compiler(>=6.2)
        if #available(macOS 26.0, *) {
            let glass = NSGlassEffectView()
            glass.style = .regular
            glass.contentView = content
            system = glass
        }
        #endif
        if let system { effect = system } else {
            let blur = NSVisualEffectView()
            blur.material = .popover; blur.blendingMode = .withinWindow; blur.state = .active
            blur.wantsLayer = true
            blur.addSubview(content)
            effect = blur
        }
        super.init(frame: .zero)
        wantsLayer = true
        layer?.masksToBounds = false
        content.autoresizingMask = [.width, .height]
        addSubview(effect)
        if let identifier { self.identifier = .init(identifier) }
        applyShape()
    }
    required init?(coder: NSCoder) { fatalError("Use init(cornerRadius:)") }

    override var isFlipped: Bool { true }
    override func layout() {
        super.layout()
        effect.frame = bounds
        content.frame = effect.bounds
    }
    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        applyShape()
    }
    private func applyShape() {
        #if compiler(>=6.2)
        if #available(macOS 26.0, *), let glass = effect as? NSGlassEffectView {
            glass.cornerRadius = cornerRadius
            glass.tintColor = tint
            return
        }
        #endif
        content.wantsLayer = true
        effectiveAppearance.performAsCurrentDrawingAppearance {
            content.layer?.backgroundColor = tint?.withAlphaComponent(0.28).cgColor
        }
        // Fallback: same silhouette as the system glass — rounded blur, hairline, soft shadow.
        effect.layer?.cornerRadius = cornerRadius
        effect.layer?.cornerCurve = .continuous
        effect.layer?.masksToBounds = true
        effect.layer?.borderWidth = 0.5
        effectiveAppearance.performAsCurrentDrawingAppearance {
            effect.layer?.borderColor = NSColor.separatorColor.cgColor
        }
        layer?.shadowColor = NSColor.black.cgColor
        layer?.shadowOpacity = 0.16
        layer?.shadowRadius = 14
        layer?.shadowOffset = CGSize(width: 0, height: -4)
    }
}

/// The empty titlebar strip over the full-bleed canvas: drags the window and answers a
/// double-click the way the system titlebar does.
@MainActor final class WindowDragStrip: NSView {
    override var mouseDownCanMoveWindow: Bool { true }
    override func mouseDown(with event: NSEvent) {
        guard event.clickCount < 2 else {
            switch UserDefaults.standard.string(forKey: "AppleActionOnDoubleClick") {
            case "Minimize": window?.performMiniaturize(nil)
            case "None": break
            default: window?.performZoom(nil)
            }
            return
        }
        window?.performDrag(with: event)
    }
}
