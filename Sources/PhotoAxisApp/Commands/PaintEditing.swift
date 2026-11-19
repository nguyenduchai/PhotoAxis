import AppKit
import PhotoAxisCore

struct BrushSettings: Codable, Equatable, Sendable {
    var diameter = 40.0
    var hardness = 0.8
    var opacity = 1.0
    var aligned = true
    func validated() -> Self {
        var value = self
        value.diameter = diameter.isFinite ? min(1000,max(1,diameter)) : 40
        value.hardness = hardness.isFinite ? min(1,max(0,hardness)) : 0.8
        value.opacity = opacity.isFinite ? min(1,max(0,opacity)) : 1
        return value
    }
}
struct PaintSession {
    let original: PhotoDocumentModel
    let previousSelection: UUID?
    let source: EmbeddedImage?
    let command: DocumentCommand
    var stroke: PaintStroke
    var candidate: PhotoDocumentModel
    var layerID: UUID
    var isMask = false
}

extension PhotoDocument {
    var canPaint: Bool {
        guard !isInteractionLocked, !hasSession || paintSession != nil else { return false }
        if let layer=selectedLayer,maskEditingLayerID == layer.id,layer.mask != nil {
            return !layer.isLocked && layer.isVisible && layer.mask?.enabled == true && activeTool != .cloneStamp
        }
        if activeTool == .eraser {
            guard let layer = selectedLayer, case .paint(let paint) = layer.content else { return false }
            return !layer.isLocked && layer.isVisible && layer.transform == .identity && paint.size == model.canvas
        }
        if let layer = selectedLayer, case .paint = layer.content { return !layer.isLocked && layer.isVisible }
        return model.layers.count < DocumentLimits.maximumLayers
    }
    func startPaint(at point: Point2D, source: EmbeddedImage? = nil, offset: Point2D? = nil) throws {
        guard canPaint, !hasSession else { throw DocumentError.activeSession }
        if maskEditingLayerID == selectedLayerID,selectedLayer?.mask != nil { try startMaskPaint(at:point);return }
        let kind: PaintStroke.Kind = activeTool == .eraser ? .erase : activeTool == .cloneStamp ? .clone : .brush
        let stroke = PaintStroke(kind:kind,points:[point],diameter:brushSettings.diameter,hardness:brushSettings.hardness,
                                 opacity:brushSettings.opacity,color:foreground,sourceID:source?.descriptor.id,sourceOffset:offset,selection:pixelSelection)
        var candidate = model
        let id = try candidate.appendPaint(stroke,selectedID:selectedLayerID,source:source?.descriptor,name:localization.text("paint.layer"))
        paintSession = PaintSession(original:model,previousSelection:selectedLayerID,source:source,command:kind == .erase ? .eraser : kind == .brush ? .brush:.cloneStamp,
                                    stroke:stroke,candidate:candidate,layerID:id)
        if let source { retainPaintAsset(source) }
        selectedLayerID = id; changed?()
    }
    func extendPaint(to point: Point2D) throws {
        guard var state = paintSession else { throw DocumentError.activeSession }
        if state.isMask { try extendMaskPaint(to:point,state:&state);paintSession=state;notifyCanvas();return }
        if let last = state.stroke.points.last, hypot(last.x-point.x,last.y-point.y) < 0.25 { return }
        var stroke = state.stroke; stroke.points.append(point)
        var candidate = state.original
        let id = try candidate.appendPaint(stroke,selectedID:state.previousSelection,source:state.source?.descriptor,name:localization.text("paint.layer"))
        if id != state.layerID, let content = candidate.layer(id)?.content {
            candidate = state.candidate; try candidate.setContent(state.layerID,content)
        }
        state.stroke = stroke; state.candidate = candidate; paintSession = state; notifyCanvas()
    }
    func finishPaint() {
        guard let state = paintSession else { return }
        if commit(state.candidate,command:state.command) { paintSession = nil }; changed?()
    }
}
