import Foundation

/// Stored UI units, independent of Core Image and UI language.
public struct ImageAdjustments: Codable, Equatable, Sendable {
    public var enabled = true
    public var exposure = 0.0
    public var brightness = 0.0
    public var contrast = 0.0
    public var saturation = 0.0
    public var blackPoint = 0.0
    public var gamma = 1.0
    public var whitePoint = 255.0
    public init() {}
    private enum CodingKeys: String, CodingKey { case enabled, exposure, brightness, contrast, saturation, blackPoint, gamma, whitePoint }
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy:CodingKeys.self)
        enabled = try c.decodeIfPresent(Bool.self,forKey:.enabled) ?? true
        exposure = try c.decodeIfPresent(Double.self,forKey:.exposure) ?? 0
        brightness = try c.decodeIfPresent(Double.self,forKey:.brightness) ?? 0
        contrast = try c.decodeIfPresent(Double.self,forKey:.contrast) ?? 0
        saturation = try c.decodeIfPresent(Double.self,forKey:.saturation) ?? 0
        blackPoint = try c.decodeIfPresent(Double.self,forKey:.blackPoint) ?? 0
        gamma = try c.decodeIfPresent(Double.self,forKey:.gamma) ?? 1
        whitePoint = try c.decodeIfPresent(Double.self,forKey:.whitePoint) ?? 255
        try validate()
    }
    public var hasLevels: Bool { blackPoint != 0 || gamma != 1 || whitePoint != 255 }
    public var isNeutral: Bool { exposure == 0 && brightness == 0 && contrast == 0 && saturation == 0 && !hasLevels }
    public func validate() throws {
        guard blackPoint.isFinite, whitePoint.isFinite, gamma.isFinite, (0...254).contains(blackPoint),
              (1...255).contains(whitePoint), blackPoint < whitePoint, (0.1...10).contains(gamma), exposure.isFinite, (-4...4).contains(exposure),
              [brightness,contrast,saturation].allSatisfy({ $0.isFinite && (-100...100).contains($0) }) else {
            throw DocumentError.invalidValue
        }
    }
    public subscript(field: ImageAdjustmentField) -> Double {
        get { switch field { case .exposure:exposure; case .brightness:brightness; case .contrast:contrast; case .saturation:saturation; case .blackPoint:blackPoint; case .gamma:gamma; case .whitePoint:whitePoint } }
        set { switch field { case .exposure:exposure=newValue; case .brightness:brightness=newValue; case .contrast:contrast=newValue; case .saturation:saturation=newValue; case .blackPoint:blackPoint=newValue; case .gamma:gamma=newValue; case .whitePoint:whitePoint=newValue } }
    }
}

public enum ImageAdjustmentField: String, CaseIterable, Sendable {
    case exposure, brightness, contrast, saturation, blackPoint, gamma, whitePoint
    public var range: ClosedRange<Double> { switch self { case .exposure: -4...4; case .blackPoint: 0...254; case .whitePoint: 1...255; case .gamma: 0.1...10; default: -100...100 } }
    public var localizationKey: String { "adjustment." + rawValue }
}

public extension PhotoDocumentModel {
    mutating func setAdjustments(_ id: UUID, _ adjustments: ImageAdjustments) throws {
        guard let index=layers.firstIndex(where:{$0.id==id}) else {throw DocumentError.missingLayer}
        guard !layers[index].isLocked else {throw DocumentError.lockedLayer}
        guard case .image=layers[index].content else {throw DocumentError.invalidValue}
        try adjustments.validate()
        if layers[index].adjustments != adjustments {layers[index].adjustments=adjustments;revision &+= 1}
    }
}
