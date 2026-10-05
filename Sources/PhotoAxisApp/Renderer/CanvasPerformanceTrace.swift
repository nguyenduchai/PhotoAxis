import Foundation
import Metal
import CoreGraphics

enum CanvasFrame: @unchecked Sendable { case bitmap(CGImage), texture(TextureFrame) }

struct TextureFrame: @unchecked Sendable { let texture: any MTLTexture }

/// Opt-in local QA evidence only; no network, document content, or user identifiers.
actor CanvasPerformanceTrace {
    static let shared = CanvasPerformanceTrace()
    struct Sample: Codable, Sendable {
        let requestTime: Double, presentedTime: Double
        let inputTime: Double?
        let interactive: Bool
    }
    private var samples: [Sample] = []
    private var lastWrite = 0.0
    private let destination = ProcessInfo.processInfo.environment["PHOTOAXIS_PERFORMANCE_TRACE"].map { URL(fileURLWithPath: $0) }
    func record(_ sample: Sample) {
        guard let destination, sample.presentedTime > sample.requestTime else { return }
        samples.append(sample); if samples.count > 2000 { samples.removeFirst(samples.count - 2000) }
        if sample.presentedTime - lastWrite >= 1 {
            lastWrite = sample.presentedTime
            do { try JSONEncoder().encode(samples).write(to: destination, options: .atomic) } catch { /* QA filesystem failure cannot interrupt an edit. */ }
        }
    }
}
