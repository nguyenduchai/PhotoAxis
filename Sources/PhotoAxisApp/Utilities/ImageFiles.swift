import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers
import PhotoAxisCore

/// Errors of the OCR / privacy / sheet utilities.
enum UtilityError: Error, Equatable {
    case ocrUnavailable, ocrBusy, invalidRegion, protectedDestination, integrity
    var localizationKey: String { "utility.error." + String(describing: self) }
}

/// Fresh, metadata-clean output files for the utilities (privacy patches, sheets, OCR text).
enum ImageFiles {
    static func write(_ bytes: Data, to url: URL) async throws {
        let task = Task.detached(priority: .utility) { try AtomicFile.write(to: url) { try $0.write(contentsOf: bytes) } }
        try await withTaskCancellationHandler(operation: { try await task.value }, onCancel: { task.cancel() })
    }
    /// PNG from new pixels with an explicit sRGB ICC profile; refuses any GPS or
    /// non-generated EXIF field.
    static func pngBytes(_ image: CGImage, ppi: Double) throws -> Data {
        let data = NSMutableData()
        guard let encoder = CGImageDestinationCreateWithData(data, UTType.png.identifier as CFString, 1, nil) else { throw ImageImportError.unreadable }
        CGImageDestinationAddImage(encoder, image, [kCGImagePropertyDPIWidth: ppi, kCGImagePropertyDPIHeight: ppi, kCGImagePropertyOrientation: 1] as CFDictionary)
        guard CGImageDestinationFinalize(encoder) else { throw ImageImportError.unreadable }
        let bytes = try ICCEmbedding.attachSRGB(to: data as Data, format: .png)
        guard let probe = CGImageSourceCreateWithData(bytes as CFData, nil), CGImageSourceGetCount(probe) == 1,
              let props = CGImageSourceCopyPropertiesAtIndex(probe, 0, nil) as? [CFString: Any],
              props[kCGImagePropertyGPSDictionary] == nil else { throw UtilityError.integrity }
        // Image I/O synthesizes an EXIF color-space/dimension dictionary even
        // from fresh pixels. Accept only those generated, non-source fields.
        let exif = props[kCGImagePropertyExifDictionary] as? [CFString: Any] ?? [:]
        let allowed: Set<CFString> = [kCGImagePropertyExifColorSpace, kCGImagePropertyExifPixelXDimension, kCGImagePropertyExifPixelYDimension]
        guard Set(exif.keys).isSubset(of: allowed), (exif[kCGImagePropertyExifPixelXDimension] as? Int ?? image.width) == image.width,
              (exif[kCGImagePropertyExifPixelYDimension] as? Int ?? image.height) == image.height else { throw UtilityError.integrity }
        return bytes
    }
}
