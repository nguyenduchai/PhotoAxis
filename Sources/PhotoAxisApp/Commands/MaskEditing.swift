import AppKit
import PhotoAxisCore

extension PhotoDocument {
    func createMask() throws {
        guard resolveSession(),let id=selectedLayerID,selectedLayer?.mask == nil else { throw DocumentError.activeSession }
        let size=try model.localSize(of:model.layer(id)!)
        try perform(.mask) { try $0.setMask(id,ImageLayerMask(size:size)) }
        selectMaskForPainting()
    }
    func selectMaskForPainting() {
        guard let layer=selectedLayer,layer.mask != nil,!layer.isLocked else { return }
        maskEditingLayerID=layer.id;activeTool = .brush;foreground = .black;changed?()
    }
    func changeMask(_ operation: Int) throws {
        guard resolveSession(),let id=selectedLayerID,var mask=selectedLayer?.mask else { throw DocumentError.activeSession }
        if operation == 0 { mask.inverted.toggle() }
        if operation == 1 { mask.enabled.toggle() }
        try perform(.mask) { try $0.setMask(id,operation == 2 ? nil:mask) }
        if operation == 2 { maskEditingLayerID=nil };changed?()
    }
    private func maskPoint(_ p: Point2D,layer:PhotoLayer) throws -> Point2D {
        let local=try layer.transform.inverted().applying(to:p),size=try model.localSize(of:layer),mask=layer.mask!
        let x=local.x*Double(mask.size.width)/Double(size.width),y=local.y*Double(mask.size.height)/Double(size.height)
        guard (0...Double(mask.size.width)).contains(x),(0...Double(mask.size.height)).contains(y) else { throw DocumentError.invalidValue }
        return .init(x:x,y:y)
    }
    func startMaskPaint(at p:Point2D) throws {
        guard let layer=selectedLayer,var mask=layer.mask else { throw DocumentError.invalidValue }
        let point=try maskPoint(p,layer:layer)
        let size=try model.localSize(of:layer)
        var selection=pixelSelection
        if selection != nil {
            let scaling=try ProjectiveTransform([Double(size.width)/Double(mask.size.width),0,0,0,Double(size.height)/Double(mask.size.height),0,0,0,1])
            selection?.mapping=try scaling.followed(by:layer.transform).coefficients
        }
        let inverse=try layer.transform.inverted(),offset=try inverse.applying(to:.init(x:p.x+1,y:p.y)),base=try inverse.applying(to:p)
        let scale=hypot(offset.x-base.x,offset.y-base.y)*Double(mask.size.width)/Double(size.width)
        // Tẩy reveals the mask; Brush uses foreground luminance (D/X provide black/white).
        var gray=activeTool == .eraser ? 1:0.2126*foreground.red+0.7152*foreground.green+0.0722*foreground.blue
        if mask.inverted { gray=1-gray }
        let stroke=PaintStroke(points:[point],diameter:min(1000,max(1,brushSettings.diameter*scale)),hardness:brushSettings.hardness,opacity:brushSettings.opacity,color:.init(red:gray,green:gray,blue:gray),selection:selection)
        mask.strokes.append(stroke);var candidate=model;try candidate.setMask(layer.id,mask)
        paintSession=PaintSession(original:model,previousSelection:selectedLayerID,source:nil,command:.mask,stroke:stroke,candidate:candidate,layerID:layer.id,isMask:true)
        changed?()
    }
    func extendMaskPaint(to p:Point2D,state:inout PaintSession) throws {
        let layer=state.original.layer(state.layerID)!,point=try maskPoint(p,layer:layer)
        if let last=state.stroke.points.last,hypot(point.x-last.x,point.y-last.y) < 0.25 { return }
        var stroke=state.stroke;stroke.points.append(point)
        var mask=layer.mask!;mask.strokes.append(stroke)
        var candidate=state.original;try candidate.setMask(layer.id,mask)
        state.stroke=stroke;state.candidate=candidate
    }
}
