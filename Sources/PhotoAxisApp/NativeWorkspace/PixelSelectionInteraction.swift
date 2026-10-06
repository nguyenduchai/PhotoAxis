import AppKit
import PhotoAxisCore

@MainActor final class PixelSelectionInteraction {
    weak var canvas: WelcomeCanvasView?
    private weak var owner: PhotoDocument?
    private var start: Point2D?, original: PixelSelection?
    init(canvas: WelcomeCanvasView) { self.canvas = canvas }
    private func point(_ view: NSPoint, _ d: PhotoDocument) -> Point2D {
        let p = d.viewport.transform.documentPoint(fromView:.init(x:view.x,y:view.y))
        return .init(x:min(Double(d.model.canvas.width),max(0,p.x)),y:min(Double(d.model.canvas.height),max(0,p.y)))
    }
    func down(_ view: NSPoint) {
        guard let c = canvas, let d = c.document, !d.isInteractionLocked, !d.hasSession, c.presentedViewport == d.viewport else { return }
        owner = d; start = point(view,d); original = d.pixelSelection
    }
    func drag(_ view: NSPoint, shift: Bool) {
        guard let d = owner, d === canvas?.document, let a = start else { return }
        var b = point(view,d)
        if shift {
            let edge = min(abs(b.x-a.x),abs(b.y-a.y))
            b = .init(x:a.x+(b.x<a.x ? -edge:edge),y:a.y+(b.y<a.y ? -edge:edge))
        }
        let selection = PixelSelection(kind:d.activeTool == .marqueeEllipse ? .ellipse:.rectangle,x:min(a.x,b.x),y:min(a.y,b.y),width:abs(b.x-a.x),height:abs(b.y-a.y))
        d.pixelSelection = (try? selection.validate(in:d.model.canvas)) != nil ? selection:nil; d.changed?()
    }
    func up(_ view:NSPoint, shift:Bool) { drag(view,shift:shift); owner = nil; start = nil; original = nil }
    func cancel() { owner?.pixelSelection = original; owner?.changed?(); owner = nil; start = nil; original = nil }
}
