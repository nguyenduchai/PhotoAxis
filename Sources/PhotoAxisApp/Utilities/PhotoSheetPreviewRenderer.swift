import Foundation
import ImageIO
import CoreGraphics
import PhotoAxisCore

/// Preview-only thumbnails; the 300 PPI export still reads the original sanitized
/// entry. Actor serialization bounds work when a cancelled page is finishing.
actor PhotoSheetPreviewRenderer {
    private struct Key: Equatable { let id: UUID; let edge: Int }
    private var cache = BoundedRasterCache<Key>(limit: 64 * 1024 * 1024)
    var cacheBytes: Int { cache.bytes }
    var decodeCount: Int { cache.misses }
    func page(entries: [PhotoSheetEntry], settings: PhotoSheetSettings, index: Int, language: String) throws -> CGImage {
        try Task.checkCancellation(); try PhotoSheetEngine.validate(entries, settings: settings)
        let start = index * settings.perPage
        guard start >= 0, start < entries.count else { throw DocumentError.invalidValue }
        let size = PhotoSheetEngine.pageSize(settings), edge = Int(ceil(max(size.width, size.height) * 90 / 72))
        var images: [UUID: CGImage] = [:]
        for entry in entries[start..<min(entries.count, start + settings.perPage)] {
            try Task.checkCancellation(); let key = Key(id: entry.id, edge: edge)
            if let image = cache.image(for: key) { images[entry.id] = image; continue }
            guard let source = CGImageSourceCreateWithData(entry.data as CFData, nil), CGImageSourceGetCount(source) == 1,
                  let props = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
                  props[kCGImagePropertyPixelWidth] as? Int == entry.pixels.width,
                  props[kCGImagePropertyPixelHeight] as? Int == entry.pixels.height,
                  let image = CGImageSourceCreateThumbnailAtIndex(source, 0, [kCGImageSourceCreateThumbnailFromImageAlways: true,
                      kCGImageSourceThumbnailMaxPixelSize: edge, kCGImageSourceShouldCacheImmediately: true] as CFDictionary) else { throw ImageImportError.unreadable }
            images[entry.id] = image; cache.insert(image, for: key)
        }
        try Task.checkCancellation()
        return try PhotoSheetEngine.page(entries: entries, settings: settings, index: index, dpi: 90, language: language, previewImages: images)
    }
}
