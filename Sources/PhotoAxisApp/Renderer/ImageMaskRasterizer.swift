import CoreImage
import PhotoAxisCore

enum ImageMaskRasterizer {
    static func image(_ mask: ImageLayerMask, scale: Double = 1) throws -> CIImage {
        try mask.validate()
        let rect=CGRect(x:0,y:0,width:mask.size.width,height:mask.size.height)
        let strokes=try PaintRasterizer.image(PaintContent(size:mask.size,strokes:mask.strokes),sources:[:],samplingScale:scale)
        var image=strokes.composited(over:CIImage(color:CIColor(red:1,green:1,blue:1)).cropped(to:rect)).cropped(to:rect)
        if mask.inverted { image=image.applyingFilter("CIColorInvert") }
        return image
    }
}
