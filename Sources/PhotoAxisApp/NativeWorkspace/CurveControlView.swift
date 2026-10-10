import AppKit

/// Five fixed input anchors keep the composite curve simple and predictable.
@MainActor final class CurveControlView: NSView {
    var values=[0.0,0.25,0.5,0.75,1.0] { didSet { needsDisplay=true } }
    var editable=true
    var begin:(()->Void)?,change:(([Double])->Void)?,end:(()->Void)?
    private var anchor:Int?
    override var isFlipped:Bool { true }
    override func draw(_ rect:NSRect) {
        NSColor.controlBackgroundColor.setFill();bounds.fill()
        let grid=NSBezierPath();grid.lineWidth=0.5
        for i in 0...4 { let t=CGFloat(i)/4;grid.move(to:.init(x:8+t*(bounds.width-16),y:8));grid.line(to:.init(x:8+t*(bounds.width-16),y:bounds.height-8));grid.move(to:.init(x:8,y:8+t*(bounds.height-16)));grid.line(to:.init(x:bounds.width-8,y:8+t*(bounds.height-16))) }
        NSColor.separatorColor.setStroke();grid.stroke()
        let path=NSBezierPath()
        for i in 0..<5 {
            let p=NSPoint(x:8+Double(i)/4*(bounds.width-16),y:8+(1-values[i])*(bounds.height-16))
            if i == 0 { path.move(to:p) } else { path.line(to:p) }
            NSColor.controlAccentColor.setFill();NSBezierPath(ovalIn:.init(x:p.x-3,y:p.y-3,width:6,height:6)).fill()
        }
        NSColor.controlAccentColor.setStroke();path.lineWidth=1.5;path.stroke()
    }
    override func mouseDown(with event:NSEvent) {
        guard editable else { return };let p=convert(event.locationInWindow,from:nil)
        anchor=min(4,max(0,Int(((p.x-8)/(bounds.width-16)*4).rounded())));begin?();update(event)
    }
    override func mouseDragged(with event:NSEvent) { update(event) }
    override func mouseUp(with event:NSEvent) { guard anchor != nil else { return };update(event);anchor=nil;end?() }
    private func update(_ event:NSEvent) { guard let anchor else { return };let p=convert(event.locationInWindow,from:nil);values[anchor]=min(1,max(0,1-(p.y-8)/(bounds.height-16)));change?(values) }
}
