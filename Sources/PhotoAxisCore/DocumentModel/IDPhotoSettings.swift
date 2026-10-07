import Foundation

public struct IDPhotoSettings: Equatable, Sendable {
    public enum Method: String, CaseIterable, Sendable { case automatic, green, blue, custom }
    public enum Background: String, CaseIterable, Sendable { case transparent, blue, white, custom }
    public var method: Method = .automatic
    public var background: Background = .blue
    public var tolerance = 0.24
    public var softness = 0.10
    public var spill = 0.0
    public var keyColor = RGBAColor(red: 0, green: 1, blue: 0)
    public var backgroundColor = RGBAColor(red: 70.0/255, green: 153.0/255, blue: 229.0/255)
    public init() {}
    public var matte: RGBAColor {
        switch background {
        case .transparent: .clear
        case .blue: RGBAColor(red: 70.0/255, green: 153.0/255, blue: 229.0/255)
        case .white: .white
        case .custom: backgroundColor
        }
    }
    public var key: RGBAColor {
        switch method {
        case .automatic, .green: RGBAColor(red: 0, green: 1, blue: 0)
        case .blue: RGBAColor(red: 0, green: 0, blue: 1)
        case .custom: keyColor
        }
    }
    public func validate() throws {
        guard tolerance.isFinite, (0.01...0.80).contains(tolerance), softness.isFinite, (0.01...0.40).contains(softness),
              spill.isFinite, (0...1).contains(spill), keyColor.isValid, backgroundColor.isValid,
              keyColor.alpha == 1, backgroundColor.alpha == 1 else { throw DocumentError.invalidValue }
    }
}

public enum IDPhotoSize: String, CaseIterable, Sendable {
    case threeByFour, fourBySix
    public var pixels: CanvasSize { try! CanvasSize(width: self == .threeByFour ? 354 : 472, height: self == .threeByFour ? 472 : 709) }
}

public extension PhotoDocumentModel {
    /// Isolate local pixels through the same adjustment/clip/Scan graph as the canvas.
    func imageRasterModel(_ id: UUID) throws -> PhotoDocumentModel {
        guard let layer = layer(id), case .image = layer.content else { throw DocumentError.invalidValue }
        var result = self; result.canvas = try localSize(of: layer); result.layers = [layer]
        result.layers[0].transform = .identity; result.layers[0].opacity = 1; result.layers[0].isVisible = true
        return result
    }
    /// Keep the immutable original and its transform/clip; publish one derived image above it.
    @discardableResult mutating func insertCutout(_ source: SourceDescriptor, replacing id: UUID, name: String) throws -> UUID {
        guard let original = layer(id), case .image = original.content, original.isVisible, !original.isLocked,
              source.size == (try localSize(of: original)) else { throw DocumentError.invalidValue }
        var next = self
        let newID = try next.place(source, name: name, above: id)
        let index = next.layers.firstIndex { $0.id == newID }!
        next.layers[index].transform = original.transform
        // A new opaque matte must not expand an existing crop. Reapplying a clip is
        // idempotent; Scan/adjustments are baked and must not be reapplied.
        next.layers[index].clip = original.clip
        next.layers[index].opacity = original.opacity
        try next.setVisibility(id, false)
        self = next; return newID
    }
}
