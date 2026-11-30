import AppKit

enum WorkspaceStyle {
    private static func gray(_ name: String, dark: CGFloat, light: CGFloat) -> NSColor {
        NSColor(name:NSColor.Name("ViePhoto."+name),dynamicProvider: { appearance in
            NSColor(white:appearance.bestMatch(from:[.darkAqua,.aqua]) == .darkAqua ? dark:light,alpha:1)
        })
    }
    static let canvas = gray("canvas",dark:30/255,light:0.78)
    static let panel = gray("panel",dark:43/255,light:0.91)
    static let toolbar = gray("toolbar",dark:50/255,light:0.96)
    static let control = gray("control",dark:60/255,light:0.82)
    static let divider = gray("divider",dark:69/255,light:0.68)
    static let text = gray("text",dark:217/255,light:0.12)
    static let settings = gray("settings", dark: 37/255, light: 0.98)
    static let settingsSidebar = gray("settingsSidebar", dark: 32/255, light: 0.94)
    /// Icon colour of a selected tool/mode: the accent, lightened in Dark Mode so it stands
    /// out from its own accent-tinted fill on dark glass.
    static let selectedTint = NSColor(name: NSColor.Name("ViePhoto.selectedTint"), dynamicProvider: { appearance in
        appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            ? (NSColor.controlAccentColor.blended(withFraction: 0.45, of: .white) ?? .controlAccentColor) : .controlAccentColor
    })

    /// Type scale for workspace chrome. Rulers use 9 pt digits; Settings/Welcome page titles
    /// are display sizes outside this scale.
    enum TextSize {
        static let caption: CGFloat = 10   // secondary hints, units, field captions
        static let small: CGFloat = 11     // controls and option bars
        static let body: CGFloat = 12      // panel text, messages
        static let heading: CGFloat = 13   // panel and section headings (semibold)
    }
    /// Spacing on a 4 pt grid and the two control heights used by panels.
    enum Metric {
        static let controlSmall: CGFloat = 22, control: CGFloat = 28
        static let margin: CGFloat = 12, gap: CGFloat = 8, tightGap: CGFloat = 4
    }
    /// Label/control form: the label column sizes to the longest label in either language,
    /// controls share one width, rows are evenly spaced. Replaces hand-placed frames.
    @MainActor static func formGrid(_ rows: [(String, NSView)], controlWidth: CGFloat, rowSpacing: CGFloat = 13) -> NSGridView {
        let grid = NSGridView(views: rows.map { title, control -> [NSView] in
            let label = Self.label(title, size: TextSize.body); label.lineBreakMode = .byWordWrapping; label.maximumNumberOfLines = 2
            control.translatesAutoresizingMaskIntoConstraints = false
            control.widthAnchor.constraint(equalToConstant: controlWidth).isActive = true
            control.heightAnchor.constraint(greaterThanOrEqualToConstant: Metric.controlSmall).isActive = true
            return [label, control]
        })
        grid.rowSpacing = rowSpacing; grid.columnSpacing = Metric.margin; grid.yPlacement = .center
        grid.column(at: 0).xPlacement = .leading; grid.column(at: 1).xPlacement = .trailing
        return grid
    }
    @MainActor static func label(_ text: String, size: CGFloat = 12, secondary: Bool = false) -> NSTextField {
        let label = NSTextField(labelWithString: text)
        label.font = .systemFont(ofSize: size)
        label.textColor = secondary ? .secondaryLabelColor : Self.text
        label.lineBreakMode = .byTruncatingTail
        label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        return label
    }
}

@MainActor
class SurfaceView: NSView {
    override var isFlipped: Bool { true }
    var surfaceColor: NSColor { didSet { refreshSurface() } }
    var surfaceBorderColor: NSColor? { didSet { refreshSurface() } }
    init(color: NSColor = WorkspaceStyle.panel) {
        surfaceColor = color
        super.init(frame: .zero)
        wantsLayer = true
        refreshSurface()
    }
    required init?(coder: NSCoder) { fatalError("Use init(color:)") }
    private func refreshSurface() {
        effectiveAppearance.performAsCurrentDrawingAppearance {
            layer?.backgroundColor = surfaceColor.cgColor
            layer?.borderColor = surfaceBorderColor?.cgColor
        }
        needsDisplay = true
    }
    override func viewDidChangeEffectiveAppearance() { super.viewDidChangeEffectiveAppearance(); refreshSurface() }
}

@MainActor
class WorkspaceButton: NSButton {
    private var hover = false
    private var tracking: NSTrackingArea?
    /// Shape of the hover/selected fill: 4 pt by default; a large value gives circles (tool
    /// rail) and pills (tabs, mode switcher) on the glass surfaces.
    var cornerRadius: CGFloat = 4 { didSet { needsDisplay = true } }
    /// Tabs keep their title in the label colour when selected; tools tint their icon.
    var tintsWhenSelected = true

    init(title: String = "", symbol: String? = nil, target: AnyObject? = nil, action: Selector? = nil) {
        super.init(frame: .zero)
        self.title = title
        self.target = target
        self.action = action
        isBordered = false
        bezelStyle = .regularSquare
        font = .systemFont(ofSize: 11)
        contentTintColor = WorkspaceStyle.text
        focusRingType = .exterior
        setButtonType(.momentaryPushIn)
        if let symbol {
            image = NSImage(systemSymbolName: symbol, accessibilityDescription: title)
            imagePosition = .imageOnly
        }
        setAccessibilityLabel(title)
    }
    required init?(coder: NSCoder) { fatalError("Use init(title:)") }

    override func updateTrackingAreas() {
        if let tracking { removeTrackingArea(tracking) }
        tracking = NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeInActiveApp, .inVisibleRect], owner: self)
        addTrackingArea(tracking!)
        super.updateTrackingAreas()
    }
    override func mouseEntered(with event: NSEvent) { hover = true; needsDisplay = true }
    override func mouseExited(with event: NSEvent) { hover = false; needsDisplay = true }
    /// The active tool must read at a glance in both themes: an accent-tinted fill and
    /// icon (a neutral gray fill was darker than an idle hover in Dark Mode, 1.1:1).
    override var state: NSControl.StateValue {
        didSet { if state != oldValue { contentTintColor = state == .on && tintsWhenSelected ? WorkspaceStyle.selectedTint : WorkspaceStyle.text; needsDisplay = true } }
    }
    override func draw(_ dirtyRect: NSRect) {
        let rect = bounds.insetBy(dx: 1, dy: 1), radius = min(cornerRadius, rect.height / 2, rect.width / 2)
        let shape = NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)
        if state == .on {
            NSColor.controlAccentColor.withAlphaComponent(0.22).setFill(); shape.fill()
            NSColor.controlAccentColor.withAlphaComponent(0.35).setStroke(); shape.lineWidth = 1; shape.stroke()
        } else if isEnabled && (hover || isHighlighted) {
            // Translucent so the hover reads on glass as well as on solid panels.
            NSColor.labelColor.withAlphaComponent(hover && isHighlighted ? 0.14 : 0.08).setFill(); shape.fill()
        }
        super.draw(dirtyRect)
    }
    override var focusRingMaskBounds: NSRect { bounds.insetBy(dx: 2, dy: 2) }
    override func drawFocusRingMask() { let r = min(cornerRadius, focusRingMaskBounds.height / 2); NSBezierPath(roundedRect: focusRingMaskBounds, xRadius: r, yRadius: r).fill() }
}

@MainActor
final class ToolGroupButton: WorkspaceButton {
    var flyout: NSMenu?
    override func mouseDown(with event: NSEvent) { showFlyout() }
    override func rightMouseDown(with event: NSEvent) { showFlyout() }
    override func performClick(_ sender: Any?) { showFlyout() }
    override func accessibilityPerformPress() -> Bool { showFlyout(); return true }
    private func showFlyout() { flyout?.popUp(positioning: nil, at: NSPoint(x: bounds.maxX, y: bounds.maxY), in: self) }
}

@MainActor
final class SidebarDivider: NSControl {
    var resize: ((CGFloat) -> Void)?
    var currentWidth: CGFloat = 300
    override var acceptsFirstResponder: Bool { true }
    override func becomeFirstResponder() -> Bool { needsDisplay = true; return true }
    override func resignFirstResponder() -> Bool { needsDisplay = true; return true }

    override func resetCursorRects() { addCursorRect(bounds, cursor: .resizeLeftRight) }
    override func draw(_ dirtyRect: NSRect) {
        // The inspector floats as glass: the handle is invisible until focused or hovered.
        if window?.firstResponder === self {
            NSColor.keyboardFocusIndicatorColor.setStroke()
            NSBezierPath(rect: bounds.insetBy(dx: 0.5, dy: 0.5)).stroke()
        }
    }
    override func mouseDown(with event: NSEvent) { window?.makeFirstResponder(self) }
    override func mouseDragged(with event: NSEvent) {
        guard let parent = superview else { return }
        let position = parent.convert(event.locationInWindow, from: nil)
        resize?(parent.bounds.maxX - position.x)
    }
    override func keyDown(with event: NSEvent) {
        if event.keyCode == 123 { resize?(currentWidth + 8) }
        else if event.keyCode == 124 { resize?(currentWidth - 8) }
        else { super.keyDown(with: event) }
    }
    override func accessibilityRole() -> NSAccessibility.Role? { .splitter }
    override func accessibilityValue() -> Any? { currentWidth }
    override func accessibilityPerformIncrement() -> Bool { resize?(currentWidth + 8); return true }
    override func accessibilityPerformDecrement() -> Bool { resize?(currentWidth - 8); return true }
}
