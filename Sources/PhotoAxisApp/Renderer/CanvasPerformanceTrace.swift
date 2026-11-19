import Foundation
import Metal
import CoreGraphics

enum CanvasFrame: @unchecked Sendable { case bitmap(CGImage), texture(TextureFrame) }

/// A presented viewport texture. When the last reference goes away the texture goes back
/// to its pool, which only reuses it after later frames have replaced it on screen.
final class TextureFrame: @unchecked Sendable {
    let texture: any MTLTexture
    private let pool: ViewportTexturePool?
    init(texture: any MTLTexture, pool: ViewportTexturePool? = nil) { self.texture = texture; self.pool = pool }
    deinit { pool?.recycle(texture) }
}

/// Reuses viewport-sized textures instead of allocating one per frame (≈11 MB at Retina).
/// Released textures wait in FIFO order and are handed out only once `delay` newer ones
/// are queued behind them, so a frame still being read by a presentation command buffer
/// is never overwritten.
final class ViewportTexturePool: @unchecked Sendable {
    private let lock = NSLock()
    private var released: [any MTLTexture] = []
    private let delay: Int, capacity: Int
    private(set) var reuses = 0
    init(delay: Int = 2, capacity: Int = 4) { self.delay = delay; self.capacity = capacity }
    func recycle(_ texture: any MTLTexture) {
        lock.lock(); defer { lock.unlock() }
        released.append(texture); if released.count > capacity { released.removeFirst() }
    }
    func take(width: Int, height: Int) -> (any MTLTexture)? {
        lock.lock(); defer { lock.unlock() }
        guard released.count > delay, let index = released.prefix(released.count - delay).firstIndex(where: { $0.width == width && $0.height == height }) else { return nil }
        reuses += 1; return released.remove(at: index)
    }
}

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
