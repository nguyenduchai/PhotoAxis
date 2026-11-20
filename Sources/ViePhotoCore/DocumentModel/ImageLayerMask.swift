import Foundation

/// Editable metadata only. Mask raster is generated on a worker with a bounded cache.
public struct ImageLayerMask: Codable, Equatable, Sendable {
    public var size: CanvasSize
    public var enabled = true
    public var inverted = false
    public var strokes: [PaintStroke] = []
    public init(size: CanvasSize) { self.size=size }
    public var metadataBytes: Int { PaintContent(size:size,strokes:strokes).metadataBytes }
    public func validate() throws {
        guard strokes.allSatisfy({ $0.kind == .brush && $0.sourceID == nil && $0.color.red == $0.color.green && $0.color.green == $0.color.blue && $0.color.alpha == 1 }) else { throw DocumentError.invalidValue }
        try PaintContent(size:size,strokes:strokes).validate()
    }
}
public extension PhotoDocumentModel {
    mutating func setMask(_ id: UUID, _ mask: ImageLayerMask?) throws {
        guard let i=layers.firstIndex(where:{$0.id==id}) else { throw DocumentError.missingLayer }
        guard !layers[i].isLocked else { throw DocumentError.lockedLayer }
        guard case .image=layers[i].content else { throw DocumentError.invalidValue }
        try mask?.validate()
        if let mask { guard mask.size == (try localSize(of:layers[i])) else { throw DocumentError.invalidValue } }
        var next=self;next.layers[i].mask=mask;try next.validateMaskBudget()
        if layers[i].mask != mask { self=next;revision &+= 1 }
    }
    func validateMaskBudget() throws {
        let masks=layers.compactMap(\.mask)
        guard masks.reduce(0,{$0+$1.size.pixelCount}) <= DocumentLimits.maximumUniqueSourcePixels,
              masks.reduce(0,{$0+$1.strokes.reduce(0,{$0+$1.points.count})}) <= 262_144,
              masks.reduce(0,{$0+PaintContent(size:$1.size,strokes:$1.strokes).workPixels}) <= DocumentLimits.maximumUniqueSourcePixels else { throw DocumentError.resourceLimit }
    }
}
