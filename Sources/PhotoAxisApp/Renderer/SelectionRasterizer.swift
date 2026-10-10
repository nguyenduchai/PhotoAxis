import CoreImage
import CoreGraphics
import PhotoAxisCore

enum SelectionRasterizer {
    /// ROI plus feather halo. Paths are rasterized on the image worker, never a canvas-size CPU loop.
    static func image(_ s: PixelSelection, size: CanvasSize, box: LayerBounds, scale: Double) throws -> CIImage {
        try s.validate(in:size)
        let inverse=try s.mapping.map { try ProjectiveTransform($0).inverted() }
        let radius=min(1600,s.feather * (inverse.map { hypot($0.coefficients[0],$0.coefficients[3])/max(1e-8,abs($0.coefficients[8])) } ?? 1))
        let pad=ceil(radius*3)+2
        let x=max(0,box.x-pad),y=max(0,box.y-pad),right=min(Double(size.width),box.x+box.width+pad),bottom=min(Double(size.height),box.y+box.height+pad)
        let width=max(1,right-x),height=max(1,bottom-y),w=max(1,Int(ceil(width*scale))),h=max(1,Int(ceil(height*scale)))
        _=try CanvasSize(width:w,height:h)
        guard let c=CGContext(data:nil,width:w,height:h,bitsPerComponent:8,bytesPerRow:w,space:CGColorSpace(name:CGColorSpace.linearGray)!,bitmapInfo:0) else { throw ImageImportError.unreadable }
        c.scaleBy(x:Double(w)/width,y:Double(h)/height)
        c.setFillColor(gray:0,alpha:1);c.fill(CGRect(x:0,y:0,width:width,height:height))
        c.setBlendMode(.copy)
        for r in s.allRegions {
            try Task.checkCancellation()
            let points=try r.outline().map { try inverse?.applying(to:$0) ?? $0 }
            c.beginPath();c.move(to:CGPoint(x:points[0].x-x,y:height-(points[0].y-y)))
            for p in points.dropFirst() { c.addLine(to:CGPoint(x:p.x-x,y:height-(p.y-y))) }
            c.closePath();c.setFillColor(gray:r.subtract ? 0:1,alpha:1);c.drawPath(using:.eoFill)
        }
        guard let cg=c.makeImage() else { throw ImageImportError.unreadable }
        var image=CIImage(cgImage:cg).transformed(by:.init(scaleX:width/Double(w),y:height/Double(h)))
            .transformed(by:.init(translationX:x,y:Double(size.height)-y-height))
        if s.inverted { image=image.applyingFilter("CIColorInvert") }
        if radius > 0 { image=image.clampedToExtent().applyingFilter("CIGaussianBlur",parameters:["inputRadius":radius]).cropped(to:image.extent) }
        return image
    }
}
