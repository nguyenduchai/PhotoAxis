import AppKit

/// Theme-aware launch artwork, drawn only while the canvas has no document.
/// No bitmap decoding, animation, network request or document pixels are involved.
@MainActor
final class WelcomeArtworkView: NSView {
    override var isFlipped: Bool { true }
    override func hitTest(_ point: NSPoint) -> NSView? { nil }
    override func viewDidChangeEffectiveAppearance() { super.viewDidChangeEffectiveAppearance(); needsDisplay = true }
    override func draw(_ dirtyRect: NSRect) {
        let dark = effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        let top = dark ? NSColor(calibratedRed: 0.075, green: 0.09, blue: 0.12, alpha: 1) : NSColor(calibratedRed: 0.94, green: 0.96, blue: 0.98, alpha: 1)
        let bottom = dark ? NSColor(calibratedRed: 0.14, green: 0.15, blue: 0.17, alpha: 1) : NSColor(calibratedRed: 0.88, green: 0.91, blue: 0.95, alpha: 1)
        NSGradient(starting: top, ending: bottom)?.draw(in: bounds, angle: 90)
        let grid = NSBezierPath(); grid.lineWidth = 0.5
        for x in stride(from: CGFloat(0), through: bounds.width, by: 48) { grid.move(to: .init(x: x, y: 0)); grid.line(to: .init(x: x, y: bounds.height)) }
        for y in stride(from: CGFloat(0), through: bounds.height, by: 48) { grid.move(to: .init(x: 0, y: y)); grid.line(to: .init(x: bounds.width, y: y)) }
        (dark ? NSColor.white : NSColor.black).withAlphaComponent(dark ? 0.025 : 0.018).setStroke(); grid.stroke()
        // Quiet photographic frames occupy the edges, leaving the welcome text clear.
        for (center, size, angle) in [(NSPoint(x: bounds.width * 0.10, y: bounds.height * 0.82), CGSize(width: 250, height: 185), CGFloat(-14)),
                                     (NSPoint(x: bounds.width * 0.91, y: bounds.height * 0.16), CGSize(width: 220, height: 160), CGFloat(12))] {
            NSGraphicsContext.saveGraphicsState()
            let transform = NSAffineTransform(); transform.translateX(by: center.x, yBy: center.y); transform.rotate(byDegrees: angle); transform.concat()
            let frame = NSRect(x: -size.width / 2, y: -size.height / 2, width: size.width, height: size.height)
            let path = NSBezierPath(roundedRect: frame, xRadius: 12, yRadius: 12)
            (dark ? NSColor.white : NSColor.black).withAlphaComponent(dark ? 0.018 : 0.025).setFill(); path.fill()
            (dark ? NSColor.white : NSColor.black).withAlphaComponent(dark ? 0.07 : 0.09).setStroke(); path.lineWidth = 1; path.stroke()
            let inset = NSBezierPath(roundedRect: frame.insetBy(dx: 12, dy: 12), xRadius: 5, yRadius: 5); inset.stroke()
            NSGraphicsContext.restoreGraphicsState()
        }
    }
}
