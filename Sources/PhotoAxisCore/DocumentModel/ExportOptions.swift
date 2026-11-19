import Foundation

public enum ExportFormat: String, CaseIterable, Sendable {
    case png, jpeg, heic
    /// JPEG and HEIC take a quality setting; PNG is lossless.
    public var isLossy: Bool { self != .png }
    /// HEIC and PNG keep transparency; JPEG is always flattened on the matte.
    public var supportsTransparency: Bool { self != .jpeg }
    public var fileExtension: String { switch self { case .png: "png"; case .jpeg: "jpg"; case .heic: "heic" } }
    public var title: String { switch self { case .png: "PNG"; case .jpeg: "JPEG"; case .heic: "HEIC" } }
}

public struct ExportOptions: Equatable, Sendable {
    public var format: ExportFormat = .png
    public var size: CanvasSize
    public var ppi: Double
    public var transparency = true
    public var quality = 90
    public var matte = RGBAColor.white
    public init(size: CanvasSize, ppi: Double) { self.size = size; self.ppi = ppi }
    public func validate() throws {
        guard ppi.isFinite, ppi > 0, (1...100).contains(quality), matte.isValid, matte.alpha == 1 else { throw DocumentError.invalidValue }
    }
}

public enum QuickExportPreset: String, CaseIterable, Sendable {
    case webJPEG, originalPNG, printPNG
    public var localizationKey: String { "export.preset." + rawValue }
    public func options(canvas: CanvasSize, ppi: Double) throws -> ExportOptions {
        var options = ExportOptions(size:canvas,ppi:ppi)
        if self == .webJPEG {
            let scale = min(1,2048.0/Double(max(canvas.width,canvas.height)))
            options.size = try CanvasSize(width:max(1,Int((Double(canvas.width)*scale).rounded())),height:max(1,Int((Double(canvas.height)*scale).rounded())))
            options.format = .jpeg; options.quality = 85; options.transparency = false
        } else if self == .printPNG { options.ppi = 300 }
        try options.validate(); return options
    }
}
