import AppKit
import PhotoAxisCore

@MainActor final class PixelSelectionInteraction {
    weak var canvas: WelcomeCanvasView?
    private weak var owner: PhotoDocument?
    private var start: Point2D?, original: PixelSelection?
    init(canvas: WelcomeCanvasView) { self.canvas=canvas }
    var hasActiveGesture: Bool { start != nil || owner?.polygonDraft.isEmpty == false }
    private func point(_ view:NSPoint,_ d:PhotoDocument) -> Point2D {
        let p=d.viewport.transform.documentPoint(fromView:.init(x:view.x,y:view.y))
        return .init(x:min(Double(d.model.canvas.width),max(0,p.x)),y:min(Double(d.model.canvas.height),max(0,p.y)))
    }
    func down(_ view:NSPoint) {
        guard let c=canvas,let d=c.document,!d.isInteractionLocked,!d.hasSession,c.presentedViewport == d.viewport else { return }
        if d.activeTool == .polygonSelection {
            if owner == nil || d.polygonDraft.isEmpty { owner=d;original=d.pixelSelection }
            let p=point(view,d)
            if d.polygonDraft.count >= 3, let first=d.polygonDraft.first,hypot(p.x-first.x,p.y-first.y)*d.viewport.zoom/d.viewport.backingScale < 7 { closePolygon();return }
            guard d.polygonDraft.count < 256 else { NSSound.beep();return }
            d.polygonDraft.append(p);d.changed?();return
        }
        owner=d;start=point(view,d);original=d.pixelSelection
    }
    private func apply(_ selection:PixelSelection,to d:PhotoDocument) throws {
        var next=selection
        if var old=original,d.selectionOperation != .replace { try old.combine(selection,operation:d.selectionOperation);next=old }
        next.feather=d.selectionFeather;try next.validate(in:d.model.canvas);d.pixelSelection=next;d.changed?()
    }
    func closePolygon() {
        guard let d=owner ?? canvas?.document,d.activeTool == .polygonSelection else { return }
        do { try apply(PixelSelection.polygon(d.polygonDraft),to:d);d.polygonDraft=[];owner=nil;original=nil }
        catch { NSSound.beep() };d.changed?()
    }
    func drag(_ view:NSPoint,shift:Bool) {
        guard let d=owner,d === canvas?.document,d.activeTool != .polygonSelection,let a=start else { return }
        var b=point(view,d)
        if shift { let edge=min(abs(b.x-a.x),abs(b.y-a.y));b = .init(x:a.x+(b.x<a.x ? -edge:edge),y:a.y+(b.y<a.y ? -edge:edge)) }
        let s=PixelSelection(kind:d.activeTool == .marqueeEllipse ? .ellipse:.rectangle,x:min(a.x,b.x),y:min(a.y,b.y),width:abs(b.x-a.x),height:abs(b.y-a.y))
        do { try apply(s,to:d) } catch { d.pixelSelection=original;d.changed?() }
    }
    func up(_ view:NSPoint,shift:Bool) {
        guard canvas?.document?.activeTool != .polygonSelection else { return }
        drag(view,shift:shift);owner=nil;start=nil;original=nil
    }
    func cancel() {
        if let owner { if owner.activeTool != .polygonSelection || !owner.polygonDraft.isEmpty { owner.pixelSelection=original };owner.polygonDraft=[];owner.changed?() }
        owner=nil;start=nil;original=nil
    }
}
