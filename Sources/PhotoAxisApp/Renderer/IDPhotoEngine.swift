import Foundation
import CoreGraphics
import CoreVideo
import Vision
import Accelerate
import PhotoAxisCore

enum IDPhotoError: Error, Equatable { case noSubject, unavailable }

/// One serial worker and one source. Preview RGBA/mask <=1024 px, full buffers only on Apply.
/// Integer premultiplied-alpha compositing leaves every fully retained subject pixel unchanged.
actor IDPhotoEngine {
    private var source: CGImage?, small: CGImage?
    private var smallPixels: Data?, fullPixels: Data?, smallMask: Data?, fullMask: Data?
    private(set) var segmentationCount = 0
    var segmentation: (@Sendable (CGImage) throws -> Data)?
    func setSegmentation(_ value: (@Sendable (CGImage) throws -> Data)?) { segmentation = value }
    func clear() { source = nil; small = nil; smallPixels = nil; fullPixels = nil; smallMask = nil; fullMask = nil }
    static func pixels(_ image: CGImage) throws -> Data {
        let size = try CanvasSize(width: image.width, height: image.height), context = try ContentRasterizer.context(size)
        context.setBlendMode(.copy); context.interpolationQuality = .none
        context.draw(image, in: CGRect(x: 0, y: 0, width: size.width, height: size.height))
        return Data(bytes: context.data!, count: context.bytesPerRow * size.height)
    }
    static func image(_ pixels: Data, size: CanvasSize) throws -> CGImage {
        guard pixels.count == size.pixelCount * 4, let provider = CGDataProvider(data: pixels as CFData),
              let image = CGImage(width: size.width, height: size.height, bitsPerComponent: 8, bitsPerPixel: 32,
                bytesPerRow: size.width*4, space: ContentRasterizer.srgb,
                bitmapInfo: CGBitmapInfo(rawValue: CGBitmapInfo.byteOrder32Big.rawValue | CGImageAlphaInfo.premultipliedLast.rawValue),
                provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent) else { throw ImageImportError.unreadable }
        return image
    }
    private static func automaticMask(_ image: CGImage) throws -> Data {
        let request = VNGenerateForegroundInstanceMaskRequest()
        let handler = VNImageRequestHandler(cgImage: image, options: [:])
        do { try handler.perform([request]) } catch { throw IDPhotoError.unavailable }
        try Task.checkCancellation()
        guard let observation = request.results?.first, !observation.allInstances.isEmpty else { throw IDPhotoError.noSubject }
        let buffer = try observation.generateScaledMaskForImage(forInstances: observation.allInstances, from: handler)
        guard CVPixelBufferGetWidth(buffer) == image.width, CVPixelBufferGetHeight(buffer) == image.height,
              CVPixelBufferGetPixelFormatType(buffer) == kCVPixelFormatType_OneComponent32Float else { throw IDPhotoError.unavailable }
        CVPixelBufferLockBaseAddress(buffer, .readOnly); defer { CVPixelBufferUnlockBaseAddress(buffer, .readOnly) }
        guard let base = CVPixelBufferGetBaseAddress(buffer) else { throw IDPhotoError.unavailable }
        let stride = CVPixelBufferGetBytesPerRow(buffer)
        return try maskBytes(width: image.width, height: image.height) { y in
            UnsafeBufferPointer(start: base.advanced(by: y*stride).assumingMemoryBound(to: Float.self), count: image.width)
        }
    }
    /// Float mask rows (0…1) to 8-bit: vectorised per row (clip, ×255, round half away from
    /// zero = `rounded()` for non-negative values). A row with a non-finite value takes the
    /// scalar path so NaN/∞ still map to 0, exactly as before.
    static func maskBytes(width: Int, height: Int, row: (Int) -> UnsafeBufferPointer<Float>) throws -> Data {
        var mask = Data(count: width * height), scaled = [Float](repeating: 0, count: width)
        try mask.withUnsafeMutableBytes { (out: UnsafeMutableRawBufferPointer) in
            let bytes = out.bindMemory(to: UInt8.self)
            for y in 0..<height {
                if y % 64 == 0 { try Task.checkCancellation() }
                let source = row(y)
                if vDSP.sum(source).isFinite {
                    vDSP.clip(source, to: 0...1, result: &scaled)
                    vDSP.multiply(255, scaled, result: &scaled); vDSP.add(0.5, scaled, result: &scaled)
                    let target = UnsafeMutableBufferPointer(rebasing: bytes[(y*width)..<((y+1)*width)])
                    var destination = target
                    vDSP.convertElements(of: scaled, to: &destination, rounding: .towardZero)
                } else {
                    for x in 0..<width { let value = source[x]; bytes[y*width+x] = value.isFinite ? UInt8((min(1,max(0,value))*255).rounded()) : 0 }
                }
            }
        }
        return mask
    }
    private func raster(_ image: CGImage, preview: Bool) throws -> (CGImage, Data) {
        _ = try CanvasSize(width: image.width, height: image.height)
        if source !== image { clear(); source = image }
        if preview, max(image.width,image.height) > 1024 {
            if small == nil {
                let scale = 1024.0 / Double(max(image.width,image.height))
                let size = try CanvasSize(width:max(1,Int((Double(image.width)*scale).rounded())), height:max(1,Int((Double(image.height)*scale).rounded())))
                let c = try ContentRasterizer.context(size); c.interpolationQuality = .high
                c.draw(image,in:CGRect(x:0,y:0,width:size.width,height:size.height)); small = c.makeImage()
            }
            guard let small else { throw ImageImportError.unreadable }
            if smallPixels == nil { smallPixels = try Self.pixels(small) }
            return (small,smallPixels!)
        }
        if fullPixels == nil { fullPixels = try Self.pixels(image) }
        return (image,fullPixels!)
    }
    func render(_ image: CGImage, settings: IDPhotoSettings, preview: Bool = true) throws -> CGImage {
        try settings.validate(); try Task.checkCancellation()
        let (raster,pixels) = try raster(image,preview:preview), useSmall = raster !== image
        var mask: Data?
        if settings.method == .automatic {
            mask = useSmall ? smallMask : fullMask
            if mask == nil {
                segmentationCount += 1
                mask = try segmentation?(raster) ?? Self.automaticMask(raster)
                guard mask!.count == raster.width*raster.height else { throw IDPhotoError.unavailable }
                try Task.checkCancellation()
                if useSmall { smallMask = mask } else { fullMask = mask }
            }
        }
        let result = try Self.composite(pixels, size: CanvasSize(width:raster.width,height:raster.height), mask:mask,settings:settings)
        return try Self.image(result,size:CanvasSize(width:raster.width,height:raster.height))
    }
    static func composite(_ pixels: Data, size: CanvasSize, mask: Data?, settings: IDPhotoSettings) throws -> Data {
        try settings.validate()
        guard pixels.count == size.pixelCount*4, mask == nil || mask!.count == size.pixelCount,
              settings.method != .automatic || mask != nil else { throw DocumentError.invalidValue }
        let key = settings.key, matte = settings.matte
        let keyMax = max(key.red,key.green,key.blue)
        guard settings.method == .automatic || keyMax > 0.02 else { throw DocumentError.invalidValue }
        let kr = key.red/max(0.02,keyMax), kg = key.green/max(0.02,keyMax), kb = key.blue/max(0.02,keyMax)
        let bg = [matte.red,matte.green,matte.blue].map { Int(($0*255).rounded()) }
        let spillChannel = kg > kr && kg > kb ? 1 : kb > kr && kb > kg ? 2 : -1
        var output = Data(count: pixels.count)
        try output.withUnsafeMutableBytes { (out: UnsafeMutableRawBufferPointer) in
            try pixels.withUnsafeBytes { (input: UnsafeRawBufferPointer) in
                let run: (UnsafeRawBufferPointer?) throws -> Void = { alphaMask in
                    for y in 0..<size.height {
                        if y % 64 == 0 { try Task.checkCancellation() }
                        for x in 0..<size.width {
                            let p = y*size.width+x, o = p*4, oldAlpha = Int(input[o+3])
                            var keep = 255
                            if let alphaMask { keep = Int(alphaMask[p]) }
                            else if oldAlpha > 0 {
                                let r = Double(input[o])/Double(oldAlpha), g = Double(input[o+1])/Double(oldAlpha), b = Double(input[o+2])/Double(oldAlpha)
                                let peak = max(r,g,b)
                                if peak > 0.02 {
                                    let distance = sqrt(pow(r/peak-kr,2)+pow(g/peak-kg,2)+pow(b/peak-kb,2))/sqrt(3)
                                    let t = min(1,max(0,(distance-settings.tolerance)/settings.softness))
                                    keep = Int((t*t*(3-2*t)*255).rounded())
                                }
                            }
                            let alpha = (oldAlpha*keep+127)/255
                            for c in 0..<3 {
                                var channel = Int(input[o+c])
                                if settings.method != .automatic, c == spillChannel, keep > 0, keep < 255, settings.spill > 0 {
                                    let others = max(Int(input[o+(c+1)%3]),Int(input[o+(c+2)%3]))
                                    channel -= Int((Double(max(0,channel-others))*settings.spill*(1-Double(keep)/255)).rounded())
                                }
                                let foreground = (channel*keep+127)/255
                                out[o+c] = UInt8(min(255,foreground+(matte.alpha == 0 ? 0 : (bg[c]*(255-alpha)+127)/255)))
                            }
                            out[o+3] = UInt8(matte.alpha == 0 ? alpha : 255)
                        }
                    }
                }
                if let mask { try mask.withUnsafeBytes { try run($0) } } else { try run(nil) }
            }
        }
        return output
    }
    func asset(_ image: CGImage, settings: IDPhotoSettings, ppi: Double, name: String) throws -> EmbeddedImage {
        let output = try render(image,settings:settings,preview:false)
        let data = try ImageFiles.pngBytes(output,ppi:ppi)
        return EmbeddedImage(descriptor:SourceDescriptor(id:ImagePipeline.digest(data),size:try CanvasSize(width:output.width,height:output.height)),data:data,name:name,ppi:ppi,convertedToSDR:false)
    }
    func sample(_ image: CGImage, point: Point2D) throws -> RGBAColor {
        guard point.x.isFinite, point.y.isFinite, point.x >= 0, point.y >= 0, point.x < Double(image.width), point.y < Double(image.height) else { throw DocumentError.invalidValue }
        let (_,data) = try raster(image,preview:false), offset = (Int(point.y)*image.width+Int(point.x))*4
        let a = Double(data[offset+3]); guard a > 0 else { throw DocumentError.invalidValue }
        return RGBAColor(red:Double(data[offset])/a,green:Double(data[offset+1])/a,blue:Double(data[offset+2])/a)
    }
}
