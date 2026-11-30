import Foundation

/// Rectangle in top-left pixels of the committed canvas (never a UI zoom). Used by OCR
/// regions, privacy patches and the ID photo guide. (Name kept from the former
/// investigation model for source/format compatibility.)
public struct EvidenceRegion: Codable, Equatable, Sendable {
    public var x, y, width, height: Int
    public init(x: Int, y: Int, width: Int, height: Int) { self.x = x; self.y = y; self.width = width; self.height = height }
    public func validate(in canvas: CanvasSize) throws {
        guard x >= 0, y >= 0, width > 0, height > 0, x <= canvas.width, y <= canvas.height,
              width <= canvas.width - x, height <= canvas.height - y else { throw DocumentError.invalidValue }
    }
}

/// One recognised text line with Vision's confidence and its region.
public struct EvidenceOCRLine: Codable, Equatable, Sendable {
    public let text: String
    public let confidence: Double
    public let region: EvidenceRegion
    public init(text: String, confidence: Double, region: EvidenceRegion) { self.text = text; self.confidence = confidence; self.region = region }
}

/// Case link stored by projects written with the former investigation feature. Read only
/// so those files still open (as ordinary documents); never written.
public struct LegacyCaseLink: Codable, Equatable, Sendable {
    public let caseID, itemID: UUID
    public init(caseID: UUID, itemID: UUID) { self.caseID = caseID; self.itemID = itemID }
}
