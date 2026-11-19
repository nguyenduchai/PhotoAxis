import CoreImage
import CoreGraphics
import PhotoAxisCore

struct PaintMaskKey: Equatable {
    let stroke: PaintStroke
    let size: CanvasSize
    let width: Int, height: Int
}

/// Mask bitmap of the stroke being drawn. Appending points only rasterizes the dabs of
/// the new segments; `.lighten` (max) is order independent, so the bitmap equals a full
/// redraw of the same allocation. Viewport only; up to four entries (one per paint layer
/// and scale) and 32 Mpx in total.
final class GrowingStrokeCache {
    fileprivate final class Entry {
        let size: CanvasSize, scale: Double, diameter: Double, hardness: Double
        let box: LayerBounds, width: Int, height: Int, context: CGContext
        var points: [Point2D]
        init(size: CanvasSize, scale: Double, diameter: Double, hardness: Double, box: LayerBounds, width: Int, height: Int, context: CGContext, points: [Point2D]) {
            self.size = size; self.scale = scale; self.diameter = diameter; self.hardness = hardness
            self.box = box; self.width = width; self.height = height; self.context = context; self.points = points
        }
    }
    fileprivate var entries: [Entry] = []
    /// Largest single allocation (8-bit gray); bigger strokes use the ordinary path.
    static let pixelLimit = 16 * 1024 * 1024
    static let totalPixelLimit = 32 * 1024 * 1024, entryLimit = 4
    private(set) var incrementalDraws = 0, fullDraws = 0
    func clear() { entries.removeAll() }
    fileprivate func note(incremental: Bool) { if incremental { incrementalDraws += 1 } else { fullDraws += 1 } }
}

enum PaintRasterizer {
    /// Only allocate the stroke's bounded ROI, with reduced sampling during pointer interaction.
    /// A grayscale union mask applies opacity once per stroke, avoiding dark dab overlaps.
    static func image(_ paint: PaintContent, sources: [String: CGImage], samplingScale: Double = 1) throws -> CIImage {
        var cache = BoundedRasterCache<PaintMaskKey>(limit: 0)
        return try image(paint, sources: sources, samplingScale: samplingScale, maskCache: &cache)
    }
    /// `base` is an already-composited image of earlier strokes (viewport bake); strokes,
    /// including erase, are applied over it exactly as they would be over their predecessors.
    /// `growing` lets the last stroke reuse the bitmap of its previous, shorter version.
    static func image(_ paint: PaintContent, sources: [String: CGImage], samplingScale: Double,
                      maskCache: inout BoundedRasterCache<PaintMaskKey>, base: CIImage? = nil,
                      growing: GrowingStrokeCache? = nil) throws -> CIImage {
        try paint.validate()
        let canvas = CGRect(x:0,y:0,width:paint.size.width,height:paint.size.height)
        var output = base?.cropped(to:canvas) ?? CIImage(color:CIColor(red:0,green:0,blue:0,alpha:0)).cropped(to:canvas)
        let scale = min(1,max(1.0/64,samplingScale))
        for (strokeIndex, stroke) in paint.strokes.enumerated() where stroke.opacity > 0 {
            try Task.checkCancellation()
            var box = stroke.bounds(in:paint.size)
            var w = max(1,Int(ceil(box.width*scale))), h = max(1,Int(ceil(box.height*scale)))
            let bitmap: CGImage
            let key = PaintMaskKey(stroke: stroke, size: paint.size, width: w, height: h)
            if let cached = maskCache.image(for: key) { bitmap = cached }
            else if let growing, strokeIndex == paint.strokes.count - 1,
               let grown = try growingMask(stroke, size: paint.size, scale: scale, cache: growing) {
                (bitmap, box, w, h) = grown
            } else {
                let mask = try maskContext(width: w, height: h, box: box)
                try drawDabs(samples(stroke, from: 0), stroke: stroke, box: box, into: mask)
                guard let made = mask.makeImage() else { throw ImageImportError.unreadable }
                bitmap = made; maskCache.insert(bitmap, for: key)
            }
            var regionMask = CIImage(cgImage:bitmap).transformed(by:CGAffineTransform(scaleX:box.width/Double(w),y:box.height/Double(h)))
                .transformed(by:CGAffineTransform(translationX:box.x,y:Double(paint.size.height)-box.y-box.height))
            if let selection=stroke.selection {
                let clip=try SelectionRasterizer.image(selection,size:paint.size,box:box,scale:scale)
                regionMask=regionMask.applyingFilter("CIMultiplyCompositing",parameters:["inputBackgroundImage":clip]).cropped(to:regionMask.extent)
            }
            if stroke.kind == .erase {
                let weighted = regionMask.applyingFilter("CIColorMatrix",parameters:[
                    "inputRVector":CIVector(x:stroke.opacity,y:0,z:0,w:0),
                    "inputGVector":CIVector(x:0,y:stroke.opacity,z:0,w:0),
                    "inputBVector":CIVector(x:0,y:0,z:stroke.opacity,w:0)])
                output = CIImage(color:CIColor(red:0,green:0,blue:0,alpha:0)).cropped(to:canvas)
                    .applyingFilter("CIBlendWithMask",parameters:["inputBackgroundImage":output,"inputMaskImage":weighted]).cropped(to:canvas)
                continue
            }
            let ink: CIImage
            switch stroke.kind {
            case .brush, .erase: ink = CIImage(color:CIColor(cgColor:ContentRasterizer.color(stroke.color))).cropped(to:canvas)
            case .clone:
                guard let id = stroke.sourceID, let source = sources[id], let offset = stroke.sourceOffset else { throw DocumentError.missingSource }
                ink = CIImage(cgImage:source).transformed(by:CGAffineTransform(translationX:-offset.x,y:Double(paint.size.height-source.height)+offset.y)).cropped(to:canvas)
            }
            let visible = ink.applyingFilter("CIBlendWithMask",parameters:["inputBackgroundImage":CIImage(color:CIColor(red:0,green:0,blue:0,alpha:0)).cropped(to:regionMask.extent),"inputMaskImage":regionMask])
                .applyingFilter("CIColorMatrix",parameters:["inputAVector":CIVector(x:0,y:0,z:0,w:stroke.opacity)]).cropped(to:regionMask.extent)
            output = visible.composited(over:output).cropped(to:canvas)
        }
        return output
    }

    private static let gray = CGColorSpace(name:CGColorSpace.linearGray)!

    /// Gray context whose user space is the box in top-left document pixels (y flipped).
    private static func maskContext(width: Int, height: Int, box: LayerBounds) throws -> CGContext {
        guard let mask = CGContext(data:nil,width:width,height:height,bitsPerComponent:8,bytesPerRow:width,space:gray,bitmapInfo:0) else { throw ImageImportError.unreadable }
        mask.scaleBy(x:Double(width)/box.width,y:Double(height)/box.height)
        mask.setBlendMode(.lighten); mask.setFillColor(gray:1,alpha:1)
        return mask
    }

    /// Dab centres of the segments starting at point `start`; the first point itself is
    /// included only for a full draw. Same arithmetic as `PaintStroke.samples()`, so
    /// `samples(prefix, from: 0) + samples(stroke, from: prefix.count - 1, includingFirst: false)`
    /// equals `stroke.samples()`.
    static func samples(_ stroke: PaintStroke, from start: Int, includingFirst: Bool = true) -> [Point2D] {
        let points = stroke.points
        guard let first = points.first, stroke.sampleCount <= 65_536 else { return [] }
        var output: [Point2D] = start == 0 && includingFirst ? [first] : []
        guard points.count > 1, start < points.count - 1 else { return output }
        for index in max(0, start)..<(points.count - 1) {
            let a = points[index], b = points[index + 1]
            let count = max(1,Int(ceil(hypot(b.x-a.x,b.y-a.y)/stroke.spacing)))
            for i in 1...count { let t = Double(i)/Double(count); output.append(Point2D(x:a.x+(b.x-a.x)*t,y:a.y+(b.y-a.y)*t)) }
        }
        return output
    }

    private static func drawDabs(_ samples: [Point2D], stroke: PaintStroke, box: LayerBounds, into mask: CGContext) throws {
        let radius = stroke.diameter/2
        let gradient = CGGradient(colorsSpace:gray,colors:[CGColor(gray:1,alpha:1),CGColor(gray:0,alpha:1)] as CFArray,locations:[0,1])!
        for (index,p) in samples.enumerated() {
            if index % 128 == 0 { try Task.checkCancellation() }
            let center = CGPoint(x:p.x-box.x,y:box.height-(p.y-box.y))
            let dab = CGRect(x:center.x-radius,y:center.y-radius,width:radius*2,height:radius*2)
            if stroke.hardness >= 0.999 {
                mask.fillEllipse(in:dab)
            } else {
                // Core Graphics evaluates a radial shading over the whole clip, so an
                // unclipped dab costs the full mask area. The end colour is 0, a no-op under
                // `.lighten`, so clipping to the dab square leaves every pixel unchanged.
                mask.saveGState(); mask.clip(to:dab.insetBy(dx:-1,dy:-1))
                mask.drawRadialGradient(gradient,startCenter:center,startRadius:radius*stroke.hardness,
                                        endCenter:center,endRadius:radius,options:[.drawsBeforeStartLocation])
                mask.restoreGState()
            }
        }
    }

    /// Returns the mask for the stroke being drawn, drawing only new dabs when the cached
    /// bitmap holds a prefix of this stroke and still contains its bounds.
    private static func growingMask(_ stroke: PaintStroke, size: CanvasSize, scale: Double, cache: GrowingStrokeCache) throws -> (CGImage, LayerBounds, Int, Int)? {
        let bounds = stroke.bounds(in:size)
        func contains(_ outer: LayerBounds, _ inner: LayerBounds) -> Bool {
            inner.x >= outer.x && inner.y >= outer.y && inner.x + inner.width <= outer.x + outer.width && inner.y + inner.height <= outer.y + outer.height
        }
        // A cancelled incremental draw leaves `points` unchanged; redrawing a dab is a no-op
        // under `.lighten`, so the next call simply repeats it.
        if let entry = cache.entries.first(where: { $0.size == size && $0.scale == scale && $0.diameter == stroke.diameter && $0.hardness == stroke.hardness
                                                    && $0.points.count <= stroke.points.count && stroke.points.starts(with: $0.points) && contains($0.box, bounds) }) {
            if entry.points.count < stroke.points.count {
                try drawDabs(samples(stroke, from: entry.points.count - 1, includingFirst: false), stroke: stroke, box: entry.box, into: entry.context)
                entry.points = stroke.points
            }
            cache.note(incremental: true)
            guard let image = entry.context.makeImage() else { throw ImageImportError.unreadable }
            return (image, entry.box, entry.width, entry.height)
        }
        // Allocate with headroom so the stroke can keep growing; reallocation grows geometrically.
        let margin = max(128, stroke.diameter * 2, max(bounds.width, bounds.height) * 0.5)
        let left = max(0, floor(bounds.x - margin)), top = max(0, floor(bounds.y - margin))
        let right = min(Double(size.width), ceil(bounds.x + bounds.width + margin)), bottom = min(Double(size.height), ceil(bounds.y + bounds.height + margin))
        let box = LayerBounds(x: left, y: top, width: max(1, right - left), height: max(1, bottom - top))
        let w = max(1, Int(ceil(box.width * scale))), h = max(1, Int(ceil(box.height * scale)))
        guard w * h <= GrowingStrokeCache.pixelLimit else { return nil }
        let context = try maskContext(width: w, height: h, box: box)
        try drawDabs(samples(stroke, from: 0), stroke: stroke, box: box, into: context)
        // Replace a stale version of this stroke (same prefix start) or the oldest entries.
        cache.entries.removeAll { $0.size == size && $0.scale == scale && $0.points.first == stroke.points.first }
        cache.entries.append(.init(size: size, scale: scale, diameter: stroke.diameter, hardness: stroke.hardness, box: box, width: w, height: h, context: context, points: stroke.points))
        while cache.entries.count > GrowingStrokeCache.entryLimit || cache.entries.reduce(0, { $0 + $1.width * $1.height }) > GrowingStrokeCache.totalPixelLimit {
            cache.entries.removeFirst()
        }
        cache.note(incremental: false)
        guard let image = context.makeImage() else { throw ImageImportError.unreadable }
        return (image, box, w, h)
    }
}
