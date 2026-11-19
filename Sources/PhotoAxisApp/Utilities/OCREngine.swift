import Foundation
import Vision
import CoreGraphics
import PhotoAxisCore

/// Only cancel crosses threads; request configuration/results stay on its worker.
final class VisionRequestCancellation: @unchecked Sendable {
    let request: VNRequest
    init(_ request: VNRequest) { self.request = request }
    func cancel() { request.cancel() }
}

/// Vietnamese text recognition for the OCR utility. Runs on a worker; no network or
/// generative model.
enum OCREngine {
    struct RecognizedText: Sendable {
        let language: String
        let revision: Int
        let sourceSize: CanvasSize
        let region: EvidenceRegion
        /// In reading order: rows top to bottom, segments left to right within a row.
        let lines: [EvidenceOCRLine]
        /// Rows on separate lines; segments that share a row (label/value, table cells)
        /// are separated by a tab instead of being split onto lines of their own.
        var text: String { OCREngine.rows(lines).map { $0.map(\.text).joined(separator: "\t") }.joined(separator: "\n") }
        /// Lines Vision itself rates below 0.5; the user should review them.
        var lowConfidenceCount: Int { lines.filter { $0.confidence < 0.5 }.count }
    }
    static func vietnameseLanguage(supported: [String]) throws -> String {
        guard let language = supported.first(where: { $0.hasPrefix("vi-") }) else { throw UtilityError.ocrUnavailable }
        return language
    }
    static func ocrLanguage() throws -> String {
        let request = VNRecognizeTextRequest(); request.revision = VNRecognizeTextRequestRevision3; request.recognitionLevel = .accurate
        return try vietnameseLanguage(supported: request.supportedRecognitionLanguages())
    }
    /// Keep text recognition independent of a stalled Neural Engine model loader.
    /// Only assign devices reported as valid by this request (macOS 14+).
    @discardableResult static func configureTextCompute(_ request: VNRecognizeTextRequest) throws -> Int {
        var count = 0
        for (stage, devices) in try request.supportedComputeStageDevices {
            if let cpu = devices.first(where: { if case .cpu = $0 { return true }; return false }) {
                request.setComputeDevice(cpu, for: stage); count += 1
            }
        }
        return count
    }
    /// Groups lines into visual rows. A line joins a row when the two overlap vertically
    /// by at least half of the shorter height, so a 1 px baseline jitter no longer swaps
    /// left and right segments (a strict `y` sort did). Rows are top to bottom, each row
    /// left to right. Multi-column page layouts are read row by row, as forms are.
    static func rows(_ lines: [EvidenceOCRLine]) -> [[EvidenceOCRLine]] {
        var rows: [(top: Int, bottom: Int, lines: [EvidenceOCRLine])] = []
        for line in lines.sorted(by: { $0.region.y == $1.region.y ? $0.region.x < $1.region.x : $0.region.y < $1.region.y }) {
            let top = line.region.y, bottom = line.region.y + line.region.height
            if let index = rows.lastIndex(where: { row in
                let overlap = min(row.bottom, bottom) - max(row.top, top)
                return Double(overlap) >= 0.5 * Double(max(1, min(row.bottom - row.top, bottom - top)))
            }) {
                rows[index].lines.append(line); rows[index].top = min(rows[index].top, top); rows[index].bottom = max(rows[index].bottom, bottom)
            } else { rows.append((top, bottom, [line])) }
        }
        return rows.sorted { $0.top < $1.top }.map { $0.lines.sorted { $0.region.x < $1.region.x } }
    }
    static func recognizeText(image: CGImage, region: EvidenceRegion, cancellation: OCRCancellation? = nil) throws -> RecognizedText {
        let size = try CanvasSize(width: image.width, height: image.height); try region.validate(in: size)
        guard let crop = image.cropping(to: CGRect(x: region.x, y: region.y, width: region.width, height: region.height)) else { throw UtilityError.invalidRegion }
        let request = VNRecognizeTextRequest(); request.revision = VNRecognizeTextRequestRevision3; request.recognitionLevel = .accurate
        let handle = VisionRequestCancellation(request)
        cancellation?.install { handle.cancel() }
        try cancellation?.check()
        let language = try vietnameseLanguage(supported: request.supportedRecognitionLanguages())
        request.recognitionLanguages = [language]; request.usesLanguageCorrection = false; request.automaticallyDetectsLanguage = false
        try configureTextCompute(request)
        try Task.checkCancellation(); try cancellation?.check()
        try VNImageRequestHandler(cgImage: crop, options: [:]).perform([request])
        try Task.checkCancellation(); try cancellation?.check()
        let lines = (request.results ?? []).compactMap { observation -> EvidenceOCRLine? in
            guard let candidate = observation.topCandidates(1).first, !candidate.string.isEmpty else { return nil }
            let box = observation.boundingBox
            let x = max(0, min(region.width - 1, Int(floor(box.minX * Double(region.width)))))
            let y = max(0, min(region.height - 1, Int(floor((1 - box.maxY) * Double(region.height)))))
            let right = max(x + 1, min(region.width, Int(ceil(box.maxX * Double(region.width)))))
            let bottom = max(y + 1, min(region.height, Int(ceil((1 - box.minY) * Double(region.height)))))
            return EvidenceOCRLine(text: candidate.string, confidence: Double(candidate.confidence), region: EvidenceRegion(x: region.x + x, y: region.y + y, width: right - x, height: bottom - y))
        }
        return RecognizedText(language: language, revision: request.revision, sourceSize: size, region: region, lines: rows(lines).flatMap { $0 })
    }
}
