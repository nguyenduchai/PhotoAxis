import AppKit
import CoreImage
@testable import PhotoAxis

/// Assertions inspect the real completed GPU texture, preserving the former pixel
/// and orientation checks without adding CPU readback to production rendering.
@MainActor extension MetalPresentationView {
    private static let readbackContext = CIContext(options: [.cacheIntermediates: false])
    var frameWidth: Int? { texture?.texture.width ?? image?.width }
    var evaluatedImage: CGImage? {
        if let image { return image }
        guard let texture, let ci = CIImage(mtlTexture: texture.texture, options: [.colorSpace: colorspace!]) else { return nil }
        return Self.readbackContext.createCGImage(ci, from: ci.extent, format: .RGBA8, colorSpace: colorspace)
    }
}
