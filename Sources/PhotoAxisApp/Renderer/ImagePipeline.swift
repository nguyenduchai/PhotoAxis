import Foundation
import ImageIO
import CoreImage
import Metal
import CryptoKit
import UniformTypeIdentifiers
import PhotoAxisCore

enum ImageImportError: Error, Equatable {
    case unreadable, unsupported, multipleImages, layerLimit, sourceLimit
    case resizeRequired(width: Int, height: Int, proposedWidth: Int, proposedHeight: Int)
    var key: String {
        switch self {
        case .unreadable: "import.unreadable"
        case .unsupported: "import.unsupported"
        case .multipleImages: "import.multipleImages"
        case .layerLimit: "import.layerLimit"
        case .sourceLimit: "import.sourceLimit"
        case .resizeRequired: "import.resizeRequired"
        }
    }
}

struct EmbeddedImage: Sendable {
    let descriptor: SourceDescriptor
    let data: Data
    let name: String
    let ppi: Double
    let convertedToSDR: Bool
    let importedFormat: DocumentFileFormat?
    let importWasResized: Bool
    private let verifiedDigest: String?
    var hasVerifiedDigest: Bool { verifiedDigest == descriptor.id }
    init(descriptor: SourceDescriptor, data: Data, name: String, ppi: Double, convertedToSDR: Bool) {
        self.descriptor = descriptor; self.data = data; self.name = name; self.ppi = ppi; self.convertedToSDR = convertedToSDR; importedFormat = nil; importWasResized = false; verifiedDigest = nil
    }
    fileprivate init(validatedDescriptor descriptor: SourceDescriptor, data: Data, name: String, ppi: Double, convertedToSDR: Bool, importedFormat: DocumentFileFormat? = nil, importWasResized: Bool = false) {
        self.descriptor = descriptor; self.data = data; self.name = name; self.ppi = ppi; self.convertedToSDR = convertedToSDR; self.importedFormat = importedFormat; self.importWasResized = importWasResized; verifiedDigest = descriptor.id
    }
}

enum ImageInput: Sendable {
    case file(URL)
    case clipboard(Data, name: String)
    var name: String {
        switch self { case .file(let url): url.lastPathComponent; case .clipboard(_, let name): name }
    }
}

struct ImportBudget: Sendable {
    var remainingPixels = DocumentLimits.maximumUniqueSourcePixels
    var knownSources: Set<String> = []
    var layerCount = 0
}

/// Core Image explicitly permits concurrent rendering through one immutable
/// CIContext. Filters and pixel caches remain owned by their individual actors.
/// Sharing the context avoids retaining a second large Metal buffer pool for
/// project/recovery work. Each pipeline still has its own command queue.
final class ImageRenderResources: @unchecked Sendable {
    let context: CIContext
    let device: (any MTLDevice)?
    init() {
        let options: [CIContextOption: Any] = [.workingColorSpace: CGColorSpace(name: CGColorSpace.linearSRGB)!,
            .outputColorSpace: CGColorSpace(name: CGColorSpace.sRGB)!, .cacheIntermediates: false]
        device = MTLCreateSystemDefaultDevice()
        if let device { context = CIContext(mtlDevice: device, options: options) }
        else { context = CIContext(options: options) }
    }
}

/// Image I/O, color conversion, decoded cache and preview evaluation share one worker.
/// No NSView or mutable document crosses this boundary. Cache is at most 256 MiB;
/// temporary decode/output buffers live only for one serial operation.
actor ImagePipeline {
    nonisolated let renderResources: ImageRenderResources
    private let context: CIContext
    private let device: (any MTLDevice)?
    private let queue: (any MTLCommandQueue)?
    private var perspectiveKernel:CIWarpKernel?
    private var scanFilters: ScanFilters?
    private let srgb = CGColorSpace(name: CGColorSpace.sRGB)!
    private var cache: [String: CGImage] = [:]
    private var verifiedCacheIDs: Set<String> = []
    private var lru: [String] = []
    private(set) var cacheBytes = 0
    private(set) var normalizedDecodeCount = 0
    private(set) var importCacheHits = 0
    static let cacheLimit = 256 * 1024 * 1024
    private let decodedCacheLimit: Int
    private struct PreviewKey: Equatable { let id: String; let edge: Int }
    private var previewSources = BoundedRasterCache<PreviewKey>(limit: 64 * 1024 * 1024)
    private(set) var previewDecodeCount = 0

    private struct TypedKey: Equatable { let content: LayerContent }
    private struct ClipKey: Equatable {
        let width: Int, height: Int, maskWidth: Int, maskHeight: Int
        let polygons: [[Point2D]]
    }
    // Derived caches total 192 MiB: preview 64 + typed 24 + clip 24 + image masks 16
    // + paint masks 16 + baked paint 48.
    private var typedCache = BoundedRasterCache<TypedKey>(limit: 24 * 1024 * 1024)
    /// Viewport-only raster of committed paint strokes at a power-of-two display scale,
    /// stored as linear half float: 8-bit premultiplied sRGB visibly shifts colour in
    /// semi-transparent strokes. Exports, samples, hit tests and thumbnails keep evaluating
    /// the exact stroke graph.
    private struct BakedPaintKey: Equatable { let size: CanvasSize; let strokes: [PaintStroke]; let scale: Double; let region: CGRect }
    private var bakedPaint = BoundedRasterCache<BakedPaintKey>(limit: 48 * 1024 * 1024)
    private static let bakedPaintBytesPerPixel = 8
    private let linearSRGB = CGColorSpace(name: CGColorSpace.extendedLinearSRGB)!
    /// Working bitmap of the stroke being drawn (viewport only, ≤ 2 × 16 MiB gray).
    private let growingStroke = GrowingStrokeCache()
    nonisolated let texturePool = ViewportTexturePool()
    var growingStrokeDraws: (incremental: Int, full: Int) { (growingStroke.incrementalDraws, growingStroke.fullDraws) }
    private var clipCache = BoundedRasterCache<ClipKey>(limit: 24 * 1024 * 1024)
    private struct ImageMaskKey:Equatable { let mask:ImageLayerMask;let scale:Double }
    private var imageMasks=BoundedRasterCache<ImageMaskKey>(limit:16*1024*1024)
    private var paintMasks = BoundedRasterCache<PaintMaskKey>(limit: 16 * 1024 * 1024)
    private let usesRasterCache: Bool
    var derivedCacheBytes: Int { imageMasks.bytes + typedCache.bytes + clipCache.bytes + paintMasks.bytes + previewSources.bytes + bakedPaint.bytes }
    var rasterMisses: Int { imageMasks.misses + typedCache.misses + clipCache.misses + paintMasks.misses }
    var bakedPaintMisses: Int { bakedPaint.misses }
    init(usesRasterCache: Bool = true, decodedCacheLimit: Int = ImagePipeline.cacheLimit, renderResources: ImageRenderResources? = nil) {
        self.decodedCacheLimit = max(0, decodedCacheLimit)
        self.usesRasterCache = usesRasterCache
        let resources = renderResources ?? ImageRenderResources()
        self.renderResources = resources; context = resources.context
        device = resources.device; queue = resources.device?.makeCommandQueue()
    }

    static func reducedSize(width: Int, height: Int, pixelBudget: Int) throws -> CanvasSize {
        guard width > 0, height > 0, pixelBudget > 0 else { throw ImageImportError.sourceLimit }
        let pixels = Double(width) * Double(height)
        let ratio = min(1, min(8000 / Double(max(width, height)), sqrt(Double(min(40_000_000, pixelBudget)) / pixels)))
        return try CanvasSize(width: max(1, Int(floor(Double(width) * ratio))), height: max(1, Int(floor(Double(height) * ratio))))
    }

    func prepare(_ input: ImageInput, budget: ImportBudget, allowResize: Bool = false) throws -> EmbeddedImage {
        try Task.checkCancellation()
        guard budget.layerCount < DocumentLimits.maximumLayers else { throw ImageImportError.layerLimit }
        let source: CGImageSource
        let originalData: Data
        let isClipboard: Bool
        switch input {
        case .file(let url):
            let unsupportedExtensions: Set<String> = ["pdf", "svg", "psd", "psb", "raw", "dng", "cr2", "cr3", "nef", "arw", "raf", "orf", "rw2", "gif", "tif", "tiff", "paxis"]
            if unsupportedExtensions.contains(url.pathExtension.lowercased()) { throw ImageImportError.unsupported }
            // Probe dimensions/type from the file before reading bytes or decoding pixels.
            guard let probe = CGImageSourceCreateWithURL(url as CFURL, [kCGImageSourceShouldCache: false] as CFDictionary) else { throw ImageImportError.unreadable }
            try validateType(probe, clipboard: false)
            let header = try metadata(probe)
            let bounded = try Self.reducedSize(width: header.width, height: header.height, pixelBudget: DocumentLimits.maximumPixels)
            if bounded.width != header.width || bounded.height != header.height {
                guard allowResize else {
                    throw ImageImportError.resizeRequired(width: header.width, height: header.height,
                        proposedWidth: bounded.width, proposedHeight: bounded.height)
                }
                // A consented oversized source is downsampled from the URL; never copy
                // its full encoded payload into the document just to discard it later.
                originalData = Data(); source = probe
            } else {
                // An owned byte copy is essential: a mapped file could change underneath
                // an embedded layer if another application rewrites the original file.
                originalData = try Data(contentsOf: url)
                source = try imageSource(originalData)
            }
            isClipboard = false
        case .clipboard(let data, _): originalData = data; source = try imageSource(data); isClipboard = true
        }
        try validateType(source, clipboard: isClipboard)
        let info = try metadata(source)
        let originalID = Self.digest(originalData)
        let available = budget.knownSources.contains(originalID) ? DocumentLimits.maximumPixels : budget.remainingPixels
        let proposed = try Self.reducedSize(width: info.width, height: info.height, pixelBudget: available)
        let reduced = proposed.width != info.width || proposed.height != info.height
        if reduced && !allowResize {
            throw ImageImportError.resizeRequired(width: info.width, height: info.height, proposedWidth: proposed.width, proposedHeight: proposed.height)
        }
        try Task.checkCancellation()
        let hasGainMap = hasHDRGainMap(source)
        // Bytes are still owned/read and hashed on every import. Only identical
        // content with validated metadata may reuse the bounded normalized cache;
        // quotas and cancellation were checked before this point.
        if !reduced, !isClipboard, verifiedCacheIDs.contains(originalID), let existing = cache[originalID],
           existing.width == info.width, existing.height == info.height {
            lru.removeAll { $0 == originalID }; lru.append(originalID); importCacheHits += 1
            return EmbeddedImage(validatedDescriptor: SourceDescriptor(id: originalID, size: try CanvasSize(width: info.width, height: info.height)),
                data: originalData, name: input.name, ppi: info.ppi, convertedToSDR: info.highDepth || hasGainMap,
                importedFormat: DocumentFileFormat.forImageType(CGImageSourceGetType(source) as String?))
        }
        let decodeOptions: [CFString: Any] = [kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceShouldAllowFloat: false, kCGImageSourceDecodeRequest: kCGImageSourceDecodeToSDR]
        let decoded: CGImage?
        if reduced {
            var options = decodeOptions
            options[kCGImageSourceCreateThumbnailFromImageAlways] = true
            options[kCGImageSourceCreateThumbnailWithTransform] = true
            options[kCGImageSourceThumbnailMaxPixelSize] = max(proposed.width, proposed.height)
            decoded = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
        } else { decoded = CGImageSourceCreateImageAtIndex(source, 0, decodeOptions as CFDictionary) }
        guard let decoded, CGImageSourceGetStatusAtIndex(source, 0) == .statusComplete else { throw ImageImportError.unreadable }
        try Task.checkCancellation()
        var ci = CIImage(cgImage: decoded, options: [.colorSpace: sourceColorSpace(source, decoded: decoded)])
        if !reduced { ci = ci.oriented(forExifOrientation: Int32(info.orientation)) }
        ci = ci.transformed(by: .init(translationX: -ci.extent.minX, y: -ci.extent.minY))
        // Thumbnail rounding is validated again before any full-size RGBA allocation.
        let size = try CanvasSize(width: Int(ci.extent.width), height: Int(ci.extent.height))
        guard size.pixelCount <= available else { throw ImageImportError.sourceLimit }
        guard let normalized = context.createCGImage(ci, from: ci.extent, format: .RGBA8, colorSpace: srgb) else { throw ImageImportError.unreadable }
        let data: Data
        if reduced || isClipboard {
            let buffer = NSMutableData()
            guard let destination = CGImageDestinationCreateWithData(buffer, UTType.png.identifier as CFString, 1, nil) else { throw ImageImportError.unreadable }
            CGImageDestinationAddImage(destination, normalized, nil)
            guard CGImageDestinationFinalize(destination) else { throw ImageImportError.unreadable }
            data = buffer as Data
        } else { data = originalData }
        let id = reduced || isClipboard ? Self.digest(data) : originalID
        insert(normalized, id: id, verified: true)
        return EmbeddedImage(validatedDescriptor: SourceDescriptor(id: id, size: size), data: data,
            name: input.name, ppi: info.ppi, convertedToSDR: info.highDepth || hasGainMap,
            importedFormat: isClipboard ? .png : DocumentFileFormat.forImageType(CGImageSourceGetType(source) as String?),importWasResized:reduced)
    }

    private func sourceColorSpace(_ source: CGImageSource, decoded: CGImage) -> CGColorSpace {
        let props = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]
        if decoded.colorSpace?.model == .rgb, props?[kCGImagePropertyProfileName] == nil { return srgb }
        return decoded.colorSpace ?? srgb
    }
    private func imageSource(_ data: Data) throws -> CGImageSource {
        guard let source = CGImageSourceCreateWithData(data as CFData, [kCGImageSourceShouldCache: false] as CFDictionary) else { throw ImageImportError.unreadable }
        return source
    }
    private func validateType(_ source: CGImageSource, clipboard: Bool) throws {
        guard let type = CGImageSourceGetType(source) as String?,
              [UTType.png.identifier, UTType.jpeg.identifier, UTType.heic.identifier, UTType.heif.identifier].contains(type)
                || (clipboard && type == UTType.tiff.identifier) else { throw ImageImportError.unsupported }
        guard CGImageSourceGetCount(source) == 1 else { throw ImageImportError.multipleImages }
        let properties = CGImageSourceCopyProperties(source, nil) as? [CFString: Any]
        let png = properties?[kCGImagePropertyPNGDictionary] as? [CFString: Any]
        guard png?[kCGImagePropertyAPNGLoopCount] == nil else { throw ImageImportError.multipleImages }
    }
    private func metadata(_ source: CGImageSource) throws -> (width: Int, height: Int, orientation: Int, ppi: Double, highDepth: Bool) {
        guard let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let w = properties[kCGImagePropertyPixelWidth] as? Int, let h = properties[kCGImagePropertyPixelHeight] as? Int,
              w > 0, h > 0 else { throw ImageImportError.unreadable }
        let orientation = properties[kCGImagePropertyOrientation] as? Int ?? 1
        guard (1...8).contains(orientation) else { throw ImageImportError.unreadable }
        let rotated = (5...8).contains(orientation)
        let ppi = properties[kCGImagePropertyDPIWidth] as? Double ?? 72
        let highDepth = (properties[kCGImagePropertyDepth] as? Int ?? 8) > 8
            || (properties[kCGImagePropertyProfileName] as? String ?? "").localizedCaseInsensitiveContains("HLG")
            || (properties[kCGImagePropertyProfileName] as? String ?? "").localizedCaseInsensitiveContains("PQ")
        return (rotated ? h : w, rotated ? w : h, orientation, ppi.isFinite && ppi > 0 ? ppi : 72, highDepth)
    }
    private static let hexDigits = Array("0123456789abcdef".utf8)
    static func digest(_ data: Data) -> String {
        var hex = [UInt8](); hex.reserveCapacity(64)
        for byte in SHA256.hash(data: data) { hex.append(hexDigits[Int(byte >> 4)]); hex.append(hexDigits[Int(byte & 0x0f)]) }
        return String(decoding: hex, as: UTF8.self)
    }
    private func hasHDRGainMap(_ source: CGImageSource) -> Bool {
        var result = CGImageSourceCopyAuxiliaryDataInfoAtIndex(source,0,kCGImageAuxiliaryDataTypeHDRGainMap) != nil
        if #available(macOS 15, *) { result = result || CGImageSourceCopyAuxiliaryDataInfoAtIndex(source,0,kCGImageAuxiliaryDataTypeISOGainMap) != nil }
        return result
    }
    func validateEmbedded(_ data: Data, descriptor: SourceDescriptor, ppi: Double) throws -> EmbeddedImage {
        guard Self.digest(data) == descriptor.id else { throw ProjectError.assetMismatch }
        let source = try imageSource(data); try validateType(source, clipboard: false)
        let info = try metadata(source)
        guard try CanvasSize(width: info.width, height: info.height) == descriptor.size else { throw ProjectError.assetMismatch }
        return EmbeddedImage(validatedDescriptor: descriptor, data: data, name: descriptor.id, ppi: ppi, convertedToSDR: info.highDepth || hasHDRGainMap(source))
    }
    func projectPreview(model: PhotoDocumentModel, assets: [String:EmbeddedImage]) throws -> CGImage {
        let bounds = CGRect(x:0,y:0,width:model.canvas.width,height:model.canvas.height)
        let factor = min(1,512 / Double(max(model.canvas.width,model.canvas.height)))
        let image = try composite(model:model,assets:assets,clipSamplingScale:factor).cropped(to:bounds).transformed(by:.init(scaleX:factor,y:factor))
        let rect = CGRect(x:0,y:0,width:max(1,Int((Double(model.canvas.width)*factor).rounded(.down))),height:max(1,Int((Double(model.canvas.height)*factor).rounded(.down))))
        guard let result = context.createCGImage(image,from:rect,format:.RGBA8,colorSpace:srgb) else { throw ProjectError.invalidDocument }
        return result
    }
    private func insert(_ image: CGImage, id: String, verified: Bool) {
        if let old = cache.removeValue(forKey: id) { cacheBytes -= old.bytesPerRow * old.height }
        verifiedCacheIDs.remove(id)
        lru.removeAll { $0 == id }
        let cost = image.bytesPerRow * image.height
        while cacheBytes + cost > decodedCacheLimit, let first = lru.first { remove(first) }
        guard cost <= decodedCacheLimit else { return }
        cache[id] = image; lru.append(id); cacheBytes += cost
        if verified { verifiedCacheIDs.insert(id) }
    }
    private func remove(_ id: String) {
        if let image = cache.removeValue(forKey: id) { cacheBytes -= image.bytesPerRow * image.height }
        verifiedCacheIDs.remove(id)
        lru.removeAll { $0 == id }
    }
    func retainCache(for ids: Set<String>) { for id in Array(cache.keys) where !ids.contains(id) { remove(id) }; if ids.isEmpty { typedCache.clear(); clipCache.clear(); paintMasks.clear();imageMasks.clear(); previewSources.clear(); bakedPaint.clear(); growingStroke.clear(); context.clearCaches() } }
    func normalizedImage(_ asset: EmbeddedImage) throws -> CGImage {
        if let image = cache[asset.descriptor.id], !asset.hasVerifiedDigest || verifiedCacheIDs.contains(asset.descriptor.id) {
            lru.removeAll { $0 == asset.descriptor.id }; lru.append(asset.descriptor.id); return image
        }
        let source = try imageSource(asset.data)
        let info = try metadata(source)
        normalizedDecodeCount += 1
        guard let decoded = CGImageSourceCreateImageAtIndex(source, 0, [kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceShouldAllowFloat: false, kCGImageSourceDecodeRequest: kCGImageSourceDecodeToSDR] as CFDictionary) else { throw ImageImportError.unreadable }
        var ci = CIImage(cgImage: decoded, options: [.colorSpace: sourceColorSpace(source, decoded: decoded)]).oriented(forExifOrientation: Int32(info.orientation))
        ci = ci.transformed(by: .init(translationX: -ci.extent.minX, y: -ci.extent.minY))
        guard let image = context.createCGImage(ci, from: ci.extent, format: .RGBA8, colorSpace: srgb) else { throw ImageImportError.unreadable }
        insert(image, id: asset.descriptor.id, verified: asset.hasVerifiedDigest); return image
    }

    private func sourceImage(_ asset: EmbeddedImage, samplingScale: Double) throws -> CIImage {
        let size = asset.descriptor.size, largest = max(size.width, size.height)
        let required = max(256, Double(largest) * samplingScale)
        let edge = min(8000, Int(pow(2, ceil(log2(required)))))
        guard usesRasterCache, edge < largest else { return CIImage(cgImage: try normalizedImage(asset)) }
        let key = PreviewKey(id: asset.descriptor.id, edge: edge)
        let image: CGImage
        if let cached = previewSources.image(for: key) { image = cached }
        else {
            try Task.checkCancellation()
            let source = try imageSource(asset.data)
            guard let decoded = CGImageSourceCreateThumbnailAtIndex(source, 0, [kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true, kCGImageSourceThumbnailMaxPixelSize: edge,
                kCGImageSourceShouldCacheImmediately: true, kCGImageSourceShouldAllowFloat: false,
                kCGImageSourceDecodeRequest: kCGImageSourceDecodeToSDR] as CFDictionary) else { throw ImageImportError.unreadable }
            let ci = CIImage(cgImage: decoded, options: [.colorSpace: sourceColorSpace(source, decoded: decoded)])
            guard let normalized = context.createCGImage(ci, from: ci.extent, format: .RGBA8, colorSpace: srgb) else { throw ImageImportError.unreadable }
            image = normalized; previewDecodeCount += 1; previewSources.insert(image, for: key)
        }
        return CIImage(cgImage: image).transformed(by: .init(scaleX: Double(size.width) / Double(image.width), y: Double(size.height) / Double(image.height)))
    }

    private func viewportGraph(model: PhotoDocumentModel, assets: [String: EmbeddedImage], viewport: ViewportState, samplingScale: Double = 1, lightweightClip: Bool = false, appearance: CanvasAppearance = CanvasAppearance()) throws -> (CIImage, CGRect) {
        try Task.checkCancellation()
        guard samplingScale.isFinite, (0.25...1).contains(samplingScale) else { throw ImageImportError.unreadable }
        let w = Int((viewport.width * viewport.backingScale * samplingScale).rounded()), h = Int((viewport.height * viewport.backingScale * samplingScale).rounded())
        _ = try CanvasSize(width: w, height: h)
        let viewportRect = CGRect(x: 0, y: 0, width: w, height: h)
        let canvasRect = CGRect(x: 0, y: 0, width: model.canvas.width, height: model.canvas.height)
        let clipScale = lightweightClip ? min(1,max(1.0/64,viewport.zoom*samplingScale)) : 1
        let mapping = CGAffineTransform(a: viewport.zoom * samplingScale, b: 0, c: 0, d: viewport.zoom * samplingScale,
            tx: viewport.origin.x * viewport.backingScale * samplingScale,
            ty: ((viewport.height - viewport.origin.y) * viewport.backingScale - Double(model.canvas.height) * viewport.zoom) * samplingScale)
        // Part of the canvas (canvas pixels, Core Image orientation) the viewport shows.
        let visibleDocument = viewportRect.applying(mapping.inverted()).intersection(canvasRect)
        let composite = try composite(model:model,assets:assets,clipSamplingScale:clipScale,paintBakeScales:Self.paintBakeScales(zoom:viewport.zoom,samplingScale:samplingScale),
                                      visibleCanvas:visibleDocument.isNull ? nil : visibleDocument)
        let visibleCanvas = canvasRect.applying(mapping).intersection(viewportRect)
        let background = CIImage(color: CIColor(red:appearance.background.gray,green:appearance.background.gray,blue:appearance.background.gray)).cropped(to: viewportRect)
        let checker = CIFilter(name: "CICheckerboardGenerator", parameters: ["inputCenter": CIVector(x: 0, y: 0),
            "inputColor0": CIColor(red: 0.65, green: 0.65, blue: 0.65), "inputColor1": CIColor(red: 0.45, green: 0.45, blue: 0.45),
            "inputWidth": appearance.gridSize.points * viewport.backingScale * samplingScale, "inputSharpness": 1])!.outputImage!.cropped(to: visibleCanvas)
        let transparency = appearance.showsTransparency ? checker : CIImage(color:CIColor(red:0.55,green:0.55,blue:0.55)).cropped(to:visibleCanvas)
        let output = composite.cropped(to: canvasRect).transformed(by: mapping)
            .composited(over: transparency.composited(over: background)).cropped(to: viewportRect)
        return (output, viewportRect)
    }
    func render(model: PhotoDocumentModel, assets: [String: EmbeddedImage], viewport: ViewportState, samplingScale: Double = 1,
                lightweightClip: Bool = false, appearance: CanvasAppearance = CanvasAppearance()) throws -> CGImage {
        let (output, rect) = try viewportGraph(model: model, assets: assets, viewport: viewport, samplingScale: samplingScale, lightweightClip: lightweightClip, appearance: appearance)
        guard let frame = context.createCGImage(output, from: rect, format: .RGBA8, colorSpace: srgb) else { throw ImageImportError.unreadable }
        try Task.checkCancellation(); return frame
    }
    /// Texture is published only after GPU completion and is never modified afterwards.
    func renderTexture(model: PhotoDocumentModel, assets: [String: EmbeddedImage], viewport: ViewportState, samplingScale: Double = 1,
                       lightweightClip: Bool = false, appearance: CanvasAppearance = CanvasAppearance()) async throws -> TextureFrame {
        let (image, rect) = try viewportGraph(model: model, assets: assets, viewport: viewport, samplingScale: samplingScale, lightweightClip: lightweightClip, appearance: appearance)
        guard let device, let buffer = queue?.makeCommandBuffer() else { throw ImageImportError.unreadable }
        let texture: any MTLTexture
        if let reused = texturePool.take(width: Int(rect.width), height: Int(rect.height)) { texture = reused }
        else {
            let descriptor = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba8Unorm, width: Int(rect.width), height: Int(rect.height), mipmapped: false)
            descriptor.storageMode = .shared; descriptor.usage = [.shaderRead, .shaderWrite, .renderTarget]
            guard let made = device.makeTexture(descriptor: descriptor) else { throw ImageImportError.unreadable }
            texture = made
        }
        context.render(image, to: texture, commandBuffer: buffer, bounds: rect, colorSpace: srgb)
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            buffer.addCompletedHandler { _ in continuation.resume() }; buffer.commit()
        }
        try Task.checkCancellation()
        guard buffer.status == .completed else { throw ImageImportError.unreadable }
        return TextureFrame(texture: texture, pool: texturePool)
    }

    /// Shared image-only output for pixel validation and the future export path. No checkerboard or overlay.
    func renderDocument(model:PhotoDocumentModel, assets:[String:EmbeddedImage]) throws -> CGImage {
        let rect=CGRect(x:0,y:0,width:model.canvas.width,height:model.canvas.height)
        let image=try composite(model:model,assets:assets).cropped(to:rect)
        guard let result=context.createCGImage(image,from:rect,format:.RGBA8,colorSpace:srgb) else{throw ImageImportError.unreadable}
        return result
    }
    func cloneSnapshot(_ snapshot: ProjectSnapshot, name: String) throws -> EmbeddedImage {
        try Task.checkCancellation()
        let image = try renderDocument(model:snapshot.model,assets:snapshot.assets), buffer = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(buffer,UTType.png.identifier as CFString,1,nil) else { throw ImageImportError.unreadable }
        CGImageDestinationAddImage(destination,image,nil)
        guard CGImageDestinationFinalize(destination) else { throw ImageImportError.unreadable }
        try Task.checkCancellation()
        let data = buffer as Data
        return EmbeddedImage(validatedDescriptor:SourceDescriptor(id:Self.digest(data),size:snapshot.model.canvas),data:data,name:name,ppi:snapshot.model.ppi,convertedToSDR:false)
    }
    private func paintImage(_ paint: PaintContent, assets: [String: EmbeddedImage], scale: Double = 1) throws -> CIImage {
        var images: [String: CGImage] = [:]
        for id in paint.sourceIDs {
            guard let asset = assets[id] else { throw DocumentError.missingSource }
            images[id] = try normalizedImage(asset)
        }
        if usesRasterCache { return try PaintRasterizer.image(paint, sources: images, samplingScale: scale, maskCache: &paintMasks) }
        return try PaintRasterizer.image(paint,sources:images,samplingScale:scale)
    }
    private func paintSources(_ strokes: ArraySlice<PaintStroke>, assets: [String: EmbeddedImage]) throws -> [String: CGImage] {
        var images: [String: CGImage] = [:]
        for id in Set(strokes.compactMap(\.sourceID)) {
            guard let asset = assets[id] else { throw DocumentError.missingSource }
            images[id] = try normalizedImage(asset)
        }
        return images
    }
    /// Bake resolution follows the zoom, not the interactive sampling, so panning and the
    /// settle frame share one bake. Interactive frames may fall back to half that scale
    /// when the full one exceeds the bake budget.
    nonisolated static func paintBakeScales(zoom: Double, samplingScale: Double) -> [Double] {
        func bucket(_ value: Double) -> Double? {
            guard value.isFinite, value > 0 else { return nil }
            return min(1, pow(2, ceil(log2(max(1.0 / 64, value)))))
        }
        guard let full = bucket(zoom) else { return [] }
        guard let reduced = bucket(zoom * samplingScale), reduced < full else { return [full] }
        return [full, reduced]
    }
    /// Viewport paint: committed strokes come from one baked raster, so a frame evaluates
    /// at most the newest stroke as a live graph instead of 3–4 filters per stroke.
    private func viewportPaintImage(_ paint: PaintContent, assets: [String: EmbeddedImage], maskScale: Double, bakeScales: [Double], visible: CGRect?) throws -> CIImage {
        let canvas = CGRect(x: 0, y: 0, width: paint.size.width, height: paint.size.height)
        // Whole layer at the first scale that fits; otherwise (zoomed in on a large canvas)
        // only the visible part plus a margin, at full display scale.
        var choice: (scale: Double, region: CGRect)?
        if let scale = bakeScales.first(where: { Self.bakedPaintFits(canvas, scale: $0, limit: bakedPaint.limit) }) { choice = (scale, canvas) }
        else if let visible, let scale = bakeScales.first,
                let region = Self.bakeRegion(visible: visible, canvas: canvas, scale: scale, limit: bakedPaint.limit) { choice = (scale, region) }
        guard paint.strokes.count >= 2, let choice,
              let baked = try bakedPaintImage(paint.strokes.dropLast(), size: paint.size, assets: assets, scale: choice.scale, region: choice.region) else {
            return try PaintRasterizer.image(paint, sources: paintSources(paint.strokes[...], assets: assets), samplingScale: maskScale,
                                             maskCache: &paintMasks, growing: growingStroke)
        }
        let last = paint.strokes.suffix(1)
        return try PaintRasterizer.image(PaintContent(size: paint.size, strokes: Array(last)), sources: paintSources(last, assets: assets),
                                         samplingScale: maskScale, maskCache: &paintMasks, base: baked, growing: growingStroke)
    }
    private static func bakedPaintPixels(_ region: CGRect, scale: Double) -> (Int, Int) {
        (max(1, Int(ceil(region.width * scale))), max(1, Int(ceil(region.height * scale))))
    }
    private static func bakedPaintFits(_ region: CGRect, scale: Double, limit: Int) -> Bool {
        let (width, height) = bakedPaintPixels(region, scale: scale); return width * height * bakedPaintBytesPerPixel <= limit
    }
    /// Visible canvas rect grown by 25 % and snapped to a 256 px grid, so small pans reuse
    /// the same bake; without the margin if that is what fits the budget.
    nonisolated static func bakeRegion(visible: CGRect, canvas: CGRect, scale: Double, limit: Int) -> CGRect? {
        guard !visible.isNull, !visible.isEmpty else { return nil }
        for margin in [0.25, 0.0] {
            let grown = visible.insetBy(dx: -visible.width * margin, dy: -visible.height * margin)
            let snapped = CGRect(x: floor(grown.minX / 256) * 256, y: floor(grown.minY / 256) * 256,
                                 width: 0, height: 0).union(CGRect(x: ceil(grown.maxX / 256) * 256, y: ceil(grown.maxY / 256) * 256, width: 0, height: 0))
            let region = snapped.intersection(canvas)
            if !region.isNull, !region.isEmpty, bakedPaintFits(region, scale: scale, limit: limit) { return region }
        }
        return nil
    }
    /// Reuses the bake of a shorter prefix when one exists (the usual case right after a
    /// stroke is committed), so a new stroke costs one stroke, not the whole layer.
    private func bakedPaintImage(_ strokes: ArraySlice<PaintStroke>, size: CanvasSize, assets: [String: EmbeddedImage], scale: Double, region: CGRect) throws -> CIImage? {
        let (width, height) = Self.bakedPaintPixels(region, scale: scale)
        guard Self.bakedPaintFits(region, scale: scale, limit: bakedPaint.limit) else { return nil }
        func upscaled(_ image: CGImage) -> CIImage {
            CIImage(cgImage: image).transformed(by: .init(scaleX: region.width / Double(width), y: region.height / Double(height)))
                .transformed(by: .init(translationX: region.minX, y: region.minY)).cropped(to: region)
        }
        let all = Array(strokes)
        if let hit = bakedPaint.image(for: BakedPaintKey(size: size, strokes: all, scale: scale, region: region)) { return upscaled(hit) }
        var base: CIImage?, start = 0
        for back in 1...min(4, all.count) {
            if let hit = bakedPaint.image(for: BakedPaintKey(size: size, strokes: Array(all.dropLast(back)), scale: scale, region: region)) {
                base = upscaled(hit); start = all.count - back; break
            }
        }
        let rest = strokes.suffix(all.count - start)
        let graph = try PaintRasterizer.image(PaintContent(size: size, strokes: Array(rest)), sources: paintSources(rest, assets: assets),
                                              samplingScale: scale, maskCache: &paintMasks, base: base)
        let output = graph.transformed(by: .init(translationX: -region.minX, y: -region.minY))
            .transformed(by: .init(scaleX: Double(width) / region.width, y: Double(height) / region.height))
        try Task.checkCancellation()
        guard let raster = context.createCGImage(output, from: CGRect(x: 0, y: 0, width: width, height: height), format: .RGBAh, colorSpace: linearSRGB) else { throw ImageImportError.unreadable }
        bakedPaint.insert(raster, for: BakedPaintKey(size: size, strokes: all, scale: scale, region: region))
        return upscaled(raster)
    }
    /// Shares the full layer graph; preview only changes the evaluation extent.
    func exportImage(snapshot: ProjectSnapshot, options: ExportOptions, previewEdge: Int? = nil) throws -> CGImage {
        try options.validate(); try Task.checkCancellation()
        let model = snapshot.model
        var width = options.size.width, height = options.size.height
        if let previewEdge {
            let factor = min(1,Double(previewEdge)/Double(max(width,height)))
            width = max(1,Int((Double(width)*factor).rounded())); height = max(1,Int((Double(height)*factor).rounded()))
        }
        let rect = CGRect(x:0,y:0,width:width,height:height)
        let previewScale = previewEdge == nil ? 1 : min(1, min(Double(width)/Double(model.canvas.width), Double(height)/Double(model.canvas.height)))
        var image = try composite(model:model,assets:snapshot.assets,clipSamplingScale:previewScale)
            .cropped(to:CGRect(x:0,y:0,width:model.canvas.width,height:model.canvas.height))
            .transformed(by:.init(scaleX:Double(width)/Double(model.canvas.width),y:Double(height)/Double(model.canvas.height)))
        if options.format == .jpeg || !options.transparency {
            let matte = CIImage(color:CIColor(cgColor:ContentRasterizer.color(options.matte))).cropped(to:rect)
            image = image.composited(over:matte)
        }
        guard let result = context.createCGImage(image,from:rect,format:.RGBA8,colorSpace:srgb) else { throw ImageImportError.unreadable }
        try Task.checkCancellation(); return result
    }
    private func typedImage(_ content: LayerContent) throws -> CGImage {
        let key = TypedKey(content: content)
        if usesRasterCache, let cached = typedCache.image(for: key) { return cached }
        let image: CGImage
        switch content {
        case .text(let text): image = try ContentRasterizer.textImage(text)
        case .shape(let shape): image = try ContentRasterizer.shapeImage(shape)
        default: throw ImageImportError.unreadable
        }
        if usesRasterCache { typedCache.insert(image, for: key) }; return image
    }
    /// Top-left document ROI. Evaluate the same graph at full sampling, without
    /// allocating the rest of the canvas. Filters retain their dependency halo.
    func renderRegion(model: PhotoDocumentModel, assets: [String: EmbeddedImage], region: EvidenceRegion) throws -> CGImage {
        try Task.checkCancellation(); try region.validate(in: model.canvas)
        let rect = CGRect(x: region.x, y: model.canvas.height - region.y - region.height, width: region.width, height: region.height)
        let image = try composite(model: model, assets: assets)
        guard let result = context.createCGImage(image, from: rect, format: .RGBA8, colorSpace: srgb) else { throw ImageImportError.unreadable }
        try Task.checkCancellation(); return result
    }
    private func composite(model:PhotoDocumentModel,assets:[String:EmbeddedImage],clipSamplingScale:Double = 1,paintBakeScales:[Double] = [],visibleCanvas:CGRect? = nil) throws -> CIImage {
        // A document with no visible retained pixels is still a finite, fully
        // transparent canvas. CIImage.empty() cannot create an output CGImage.
        var composite = CIImage(color:CIColor(red:0,green:0,blue:0,alpha:0))
            .cropped(to:CGRect(x:0,y:0,width:model.canvas.width,height:model.canvas.height))
        for layer in model.layers where layer.isVisible {
            try Task.checkCancellation()
            // Fully discarded layers keep their typed source for Undo/editing,
            // but need no text/shape bitmap allocation on subsequent renders.
            guard layer.opacity > 0, layer.clip.allSatisfy({ $0.count >= 3 }) else { continue }
            var local: CIImage
            switch layer.content {
            case .image(let id):
                guard let asset = assets[id] else { throw DocumentError.missingSource }
                local = try AdjustmentFilters.apply(layer.adjustments,to:try sourceImage(asset, samplingScale: clipSamplingScale))
            case .shape(let shape):
                if shape.kind == .rectangle && shape.strokeWidth==0 {
                    local=CIImage(color:CIColor(red:shape.fill.red,green:shape.fill.green,blue:shape.fill.blue,alpha:shape.fill.alpha)).cropped(to:CGRect(x:0,y:0,width:shape.size.width,height:shape.size.height))
                }else{local=CIImage(cgImage:try typedImage(.shape(shape)))}
            case .text(let text): local=CIImage(cgImage:try typedImage(.text(text)))
            case .paint(let paint):
                if !paintBakeScales.isEmpty, usesRasterCache {
                    // Region bakes need layer pixels = canvas pixels (untransformed, canvas-sized paint layer).
                    let visible = layer.transform == .identity && paint.size == model.canvas ? visibleCanvas : nil
                    local = try viewportPaintImage(paint,assets:assets,maskScale:clipSamplingScale,bakeScales:paintBakeScales,visible:visible)
                }
                else { local = try paintImage(paint,assets:assets,scale:clipSamplingScale) }
            }
            var retainedMask: CIImage?
            if !layer.clip.isEmpty {
                let width=Int(local.extent.width),height=Int(local.extent.height)
                _=try CanvasSize(width:width,height:height)
                let maskWidth = max(1,Int(ceil(Double(width)*clipSamplingScale))), maskHeight = max(1,Int(ceil(Double(height)*clipSamplingScale)))
                let key = ClipKey(width: width, height: height, maskWidth: maskWidth, maskHeight: maskHeight, polygons: layer.clip)
                let image: CGImage
                if usesRasterCache, let cached = clipCache.image(for: key) { image = cached }
                else {
                    guard let mask=CGContext(data:nil,width:maskWidth,height:maskHeight,bitsPerComponent:8,bytesPerRow:maskWidth,space:CGColorSpaceCreateDeviceGray(),bitmapInfo:0) else {throw ImageImportError.unreadable}
                    mask.scaleBy(x:Double(maskWidth)/Double(width),y:Double(maskHeight)/Double(height))
                    for polygon in layer.clip {
                        mask.beginPath();mask.move(to:CGPoint(x:polygon[0].x,y:Double(height)-polygon[0].y))
                        for p in polygon.dropFirst(){mask.addLine(to:CGPoint(x:p.x,y:Double(height)-p.y))}
                        mask.closePath();mask.clip()
                    }
                    mask.setFillColor(gray:1,alpha:1);mask.fill(CGRect(x:0,y:0,width:width,height:height))
                    guard let made=mask.makeImage() else{throw ImageImportError.unreadable}
                    image = made; if usesRasterCache { clipCache.insert(image, for: key) }
                }
                let clipMask = CIImage(cgImage:image).transformed(by:.init(scaleX:Double(width)/Double(maskWidth),y:Double(height)/Double(maskHeight)))
                retainedMask = clipMask
                local=local.applyingFilter("CIBlendWithMask",parameters:["inputBackgroundImage":CIImage.empty(),"inputMaskImage":clipMask])
            }
            if let settings = layer.scan, settings.enabled {
                if scanFilters == nil { scanFilters = try ScanFilters() }
                local = try scanFilters!.apply(settings, to: local)
                // Mask before sampling and afterwards: bow correction cannot
                // resurrect source pixels excluded by a previous crop.
                if let mask = retainedMask { local = local.applyingFilter("CIBlendWithMask", parameters: ["inputBackgroundImage": CIImage.empty(), "inputMaskImage": mask]) }
            }
            local = try applyImageMask(layer.mask,to:local,scale:clipSamplingScale)
            let size=try model.localSize(of:layer)
            let mapped:CIImage
            let c=layer.transform.coefficients
            if c[0]==1,c[1]==0,c[3]==0,c[4]==1,c[6]==0,c[7]==0,c[8]==1,c[2].rounded()==c[2],c[5].rounded()==c[5] {
                // Whole-pixel translation (an unscaled layer): a plain offset needs no resampling.
                mapped=local.transformed(by:CGAffineTransform(translationX:c[2],y:Double(model.canvas.height)-c[5]-Double(size.height)))
            } else if (try? LayerGeometry.bounds(size:size,transform:layer.transform)) != nil {
                func corner(_ x:Double,_ y:Double)throws->CIVector {
                    let point=try layer.transform.applying(to:.init(x:x,y:y))
                    return CIVector(x:point.x,y:Double(model.canvas.height)-point.y)
                }
                mapped=local.applyingFilter("CIPerspectiveTransform",parameters:[
                    "inputTopLeft":try corner(0,0),"inputTopRight":try corner(Double(size.width),0),
                    "inputBottomRight":try corner(Double(size.width),Double(size.height)),"inputBottomLeft":try corner(0,Double(size.height))])
            } else {
                // A valid crop may leave a pole only in discarded source pixels.
                // Sample backward into the immutable clipped source, bounded by the canvas.
                if perspectiveKernel==nil {
                    guard let url=Bundle.main.url(forResource:"Perspective",withExtension:"metallib") else {throw ImageImportError.unreadable}
                    perspectiveKernel=try CIWarpKernel(functionName:"photoAxisPerspective",fromMetalLibraryData:Data(contentsOf:url))
                }
                let matrix=try layer.transform.inverted().coefficients,scale=matrix.map{abs($0)}.max()!,m=matrix.map{$0/scale}
                let extent=CGRect(x:0,y:0,width:model.canvas.width,height:model.canvas.height),sourceExtent=local.extent
                let args:[Any]=[CIVector(x:m[0],y:m[1],z:m[2]),CIVector(x:m[3],y:m[4],z:m[5]),CIVector(x:m[6],y:m[7],z:m[8]),Double(model.canvas.height),Double(size.height)]
                let outputHeight=Double(model.canvas.height),inputHeight=Double(size.height)
                guard let image=perspectiveKernel?.apply(extent:extent,roiCallback:{_,rect in Self.perspectiveROI(rect,m:m,outputHeight:outputHeight,inputHeight:inputHeight,source:sourceExtent)},image:local,arguments:args) else {throw ImageImportError.unreadable}
                mapped=image
            }
            // Full opacity needs no colour-matrix pass.
            let visible=layer.opacity >= 1 ? mapped : mapped.applyingFilter("CIColorMatrix",parameters:["inputAVector":CIVector(x:0,y:0,z:0,w:layer.opacity)])
            composite = visible.composited(over: composite)
        }
        return composite
    }

    /// Source region read by `photoAxisPerspective` for a destination tile. A projective map
    /// sends the tile to the convex hull of its corners only while the denominator keeps one
    /// sign over the tile; otherwise (pole inside or too close) fall back to the full source.
    nonisolated static func perspectiveROI(_ rect: CGRect, m: [Double], outputHeight: Double, inputHeight: Double, source: CGRect) -> CGRect {
        guard m.count == 9, !rect.isEmpty, !rect.isInfinite else { return source }
        var xs: [Double] = [], ys: [Double] = [], signs: Set<Bool> = []
        for (dx, dy) in [(rect.minX, rect.minY), (rect.maxX, rect.minY), (rect.minX, rect.maxY), (rect.maxX, rect.maxY)] {
            let px = dx, py = outputHeight - dy
            let w = m[6]*px + m[7]*py + m[8], scale = abs(m[6]*px) + abs(m[7]*py) + abs(m[8])
            guard abs(w) > 1e-6 * max(scale, 1e-12) else { return source }
            signs.insert(w > 0)
            let sx = (m[0]*px + m[1]*py + m[2]) / w, sy = (m[3]*px + m[4]*py + m[5]) / w
            guard sx.isFinite, sy.isFinite else { return source }
            xs.append(sx); ys.append(inputHeight - sy)
        }
        guard signs.count == 1 else { return source }
        let hull = CGRect(x: xs.min()!, y: ys.min()!, width: xs.max()! - xs.min()!, height: ys.max()! - ys.min()!)
        return hull.insetBy(dx: -2, dy: -2).intersection(source)
    }
    func thumbnail(layer: PhotoLayer, assets: [String: EmbeddedImage]) throws -> CGImage? {
        var ci: CIImage
        switch layer.content {
        case .image(let id):
            // A 64 px thumbnail only needs a small decode (power-of-two preview, ≥ 256 px edge).
            guard let asset = assets[id] else { return nil }
            ci = try AdjustmentFilters.apply(layer.adjustments,to:try sourceImage(asset,samplingScale:min(1,256/Double(max(asset.descriptor.size.width,asset.descriptor.size.height)))))
        case .shape(let shape): ci=CIImage(cgImage:try typedImage(.shape(shape)))
        case .text(let text): ci=CIImage(cgImage:try typedImage(.text(text)))
        case .paint(let paint): ci = try paintImage(paint,assets:assets,scale:min(1,64/Double(max(paint.size.width,paint.size.height))))
        }
        if let settings = layer.scan, settings.enabled {
            if scanFilters == nil { scanFilters = try ScanFilters() }
            ci = try scanFilters!.apply(settings, to: ci)
        }
        ci=try applyImageMask(layer.mask,to:ci,scale:min(1,64/max(ci.extent.width,ci.extent.height)))
        let factor = min(1, 64 / max(ci.extent.width, ci.extent.height))
        let small = ci.transformed(by: .init(scaleX: factor, y: factor))
        return context.createCGImage(small, from: small.extent, format: .RGBA8, colorSpace: srgb)
    }

    private func imageMask(_ mask:ImageLayerMask,scale:Double=1) throws -> CIImage {
        let scale=min(1,max(1.0/64,scale)),key=ImageMaskKey(mask:mask,scale:scale)
        if usesRasterCache,let cached=imageMasks.image(for:key) {
            return CIImage(cgImage:cached).clampedToExtent().transformed(by:.init(scaleX:Double(mask.size.width)/Double(cached.width),y:Double(mask.size.height)/Double(cached.height))).cropped(to:CGRect(x:0,y:0,width:mask.size.width,height:mask.size.height))
        }
        let w=max(1,Int(ceil(Double(mask.size.width)*scale))),h=max(1,Int(ceil(Double(mask.size.height)*scale)))
        let image=try ImageMaskRasterizer.image(mask,scale:scale).clampedToExtent().transformed(by:.init(scaleX:Double(w)/Double(mask.size.width),y:Double(h)/Double(mask.size.height)))
        guard let raster=context.createCGImage(image,from:CGRect(x:0,y:0,width:w,height:h),format:.L8,colorSpace:CGColorSpace(name:CGColorSpace.linearGray)) else { throw ImageImportError.unreadable }
        if usesRasterCache { imageMasks.insert(raster,for:key) }
        return CIImage(cgImage:raster).clampedToExtent().transformed(by:.init(scaleX:Double(mask.size.width)/Double(w),y:Double(mask.size.height)/Double(h))).cropped(to:CGRect(x:0,y:0,width:mask.size.width,height:mask.size.height))
    }
    private func applyImageMask(_ mask:ImageLayerMask?,to image:CIImage,scale:Double=1) throws -> CIImage {
        guard let mask,mask.enabled else { return image }
        let gray=try imageMask(mask,scale:scale).clampedToExtent()
        return image.applyingFilter("CIBlendWithMask",parameters:["inputBackgroundImage":CIImage(color:CIColor(red:0,green:0,blue:0,alpha:0)).cropped(to:image.extent),"inputMaskImage":gray]).cropped(to:image.extent)
    }
    func maskThumbnail(_ mask: ImageLayerMask) throws -> CGImage? {
        let scale=min(1,36/Double(max(mask.size.width,mask.size.height)))
        let image=try imageMask(mask,scale:scale).transformed(by:.init(scaleX:scale,y:scale))
        return context.createCGImage(image,from:image.extent,format:.RGBA8,colorSpace:srgb)
    }
    /// Exact normalized source alpha, evaluated on the image worker, not the UI thread.
    func hitTest(model: PhotoDocumentModel, assets: [String: EmbeddedImage], point: Point2D) throws -> UUID? {
        for layer in model.layers.reversed() where layer.isVisible && !layer.isLocked && layer.opacity > 0 {
            try Task.checkCancellation()
            guard let local = try? layer.transform.inverted().applying(to: point) else { continue }
            guard LayerGeometry.contains(local: local, size: try model.localSize(of: layer), clips: layer.clip) else { continue }
            let image:CGImage
            if let mask=layer.mask,mask.enabled {
                // One pixel of the mask graph; a full-size raster of a large mask exceeds its cache
                // and was rebuilt on every click.
                let gray=try ImageMaskRasterizer.image(mask,scale:1)
                let rect=CGRect(x:floor(local.x),y:Double(mask.size.height)-floor(local.y)-1,width:1,height:1)
                var rgba=[UInt8](repeating:0,count:4)
                rgba.withUnsafeMutableBytes { context.render(gray,toBitmap:$0.baseAddress!,rowBytes:4,bounds:rect,format:.RGBA8,colorSpace:srgb) }
                if rgba[0] == 0 { continue }
            }
            var samplePoint = local
            switch layer.content {
            case .image(let id):
                guard let asset=assets[id] else{continue};image=try normalizedImage(asset)
                if let scan = layer.scan, scan.enabled, scan.curveX != 0 || scan.curveY != 0 {
                    let w = Double(image.width), h = Double(image.height), u = local.x/w, v = (h-local.y)/h
                    samplePoint = Point2D(x: local.x+scan.curveX*w*0.12*4*v*(1-v)*sin(.pi*u),
                                          y: local.y-scan.curveY*h*0.12*4*u*(1-u)*sin(.pi*v))
                    guard LayerGeometry.contains(local:samplePoint,size:try model.localSize(of:layer),clips:layer.clip) else { continue }
                }
            case .shape(let shape):image=try typedImage(.shape(shape))
            case .text(let text):image=try typedImage(.text(text))
            case .paint(let paint):
                let rect = CGRect(x:floor(local.x),y:Double(paint.size.height)-floor(local.y)-1,width:1,height:1)
                guard let pixel = context.createCGImage(try paintImage(paint,assets:assets),from:rect,format:.RGBA8,colorSpace:srgb) else { continue }
                image = pixel; samplePoint = Point2D(x:0,y:0)
            }
            do {
                guard let pixel = image.cropping(to: CGRect(x: floor(samplePoint.x),y: floor(samplePoint.y),width: 1,height: 1)) else { continue }
                var rgba = [UInt8](repeating: 0, count: 4)
                rgba.withUnsafeMutableBytes { bytes in
                    let context = CGContext(data: bytes.baseAddress, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                        space: srgb, bitmapInfo: CGBitmapInfo.byteOrder32Big.rawValue | CGImageAlphaInfo.premultipliedLast.rawValue)
                    context?.draw(pixel, in: CGRect(x: 0,y: 0,width: 1,height: 1))
                }
                if rgba[3] > 0 { return layer.id }
            }
        }
        return nil
    }
    /// Sample the committed/presented composite in encoded sRGB; no canvas chrome.
    func sample(model:PhotoDocumentModel,assets:[String:EmbeddedImage],point:Point2D, sampleSize:Int = 1)throws->RGBAColor {
        guard point.x.isFinite,point.y.isFinite,point.x>=0,point.y>=0,point.x<Double(model.canvas.width),point.y<Double(model.canvas.height) else{throw DocumentError.invalidValue}
        guard [1,3,5].contains(sampleSize) else { throw DocumentError.invalidValue }
        let radius = sampleSize/2
        let x = max(0,Int(floor(point.x))-radius), y = max(0,Int(floor(point.y))-radius)
        let w = min(model.canvas.width,Int(floor(point.x))+radius+1)-x, h = min(model.canvas.height,Int(floor(point.y))+radius+1)-y
        let rect = CGRect(x:x,y:model.canvas.height-y-h,width:w,height:h)
        var rgba = [UInt8](repeating:0,count:w*h*4)
        let image = try composite(model:model,assets:assets)
        rgba.withUnsafeMutableBytes { context.render(image,toBitmap:$0.baseAddress!,rowBytes:w*4,bounds:rect,format:.RGBA8,colorSpace:srgb) }
        var values = [Double](repeating:0,count:4)
        for i in stride(from:0,to:rgba.count,by:4) { for c in 0..<4 { values[c] += Double(rgba[i+c])/255 } }
        guard values[3] > 0 else { return .clear }
        return RGBAColor(red:min(1,values[0]/values[3]),green:min(1,values[1]/values[3]),blue:min(1,values[2]/values[3]),alpha:values[3]/Double(w*h))
    }

    /// A bounded source histogram; unaffected by adjustment gestures and canvas navigation.
    func sourceHistogram(_ asset: EmbeddedImage) throws -> [Int] {
        let scale = min(1,512.0/Double(max(asset.descriptor.size.width,asset.descriptor.size.height)))
        let ci = try sourceImage(asset,samplingScale:scale).transformed(by:.init(scaleX:scale,y:scale))
        let extent = ci.extent.integral, w = Int(extent.width), h = Int(extent.height)
        guard w > 0, h > 0, w*h <= 1_048_576 else { throw DocumentError.resourceLimit }
        var data = [UInt8](repeating:0,count:w*h*4), bins = [Int](repeating:0,count:256)
        data.withUnsafeMutableBytes { context.render(ci,toBitmap:$0.baseAddress!,rowBytes:w*4,bounds:extent,format:.RGBA8,colorSpace:srgb) }
        for i in stride(from:0,to:data.count,by:4) {
            if i % 16384 == 0 { try Task.checkCancellation() }
            let a = Double(data[i+3]); guard a > 0 else { continue }
            let value = (0.2126*Double(data[i])+0.7152*Double(data[i+1])+0.0722*Double(data[i+2]))*255/a
            bins[min(255,max(0,Int(value.rounded())))] += 1
        }
        return bins
    }

}
