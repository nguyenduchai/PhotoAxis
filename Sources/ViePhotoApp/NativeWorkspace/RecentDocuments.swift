import AppKit
import ImageIO
import ViePhotoCore

/// Recently opened or saved files for the home page, newest first. Only paths on this Mac
/// are kept, in the app's own preferences; missing files are skipped when shown.
@MainActor final class RecentDocuments {
    struct Entry: Codable, Equatable, Sendable {
        let path: String
        let date: Date
        var url: URL { URL(fileURLWithPath: path) }
    }
    static let key = "files.recent.v1"
    static let limit = 12
    private let defaults: UserDefaults
    var changed: (() -> Void)?

    init(defaults: UserDefaults = .standard) { self.defaults = defaults }

    var entries: [Entry] {
        guard let data = defaults.data(forKey: Self.key), let decoded = try? JSONDecoder().decode([Entry].self, from: data) else { return [] }
        return Array(decoded.filter { $0.path.hasPrefix("/") }.prefix(Self.limit))
    }
    /// Entries whose file still exists (moved or deleted files are not offered).
    func available(fileManager: FileManager = .default) -> [Entry] {
        entries.filter { fileManager.fileExists(atPath: $0.path) }
    }
    func note(_ url: URL, date: Date = Date()) {
        guard url.isFileURL else { return }
        let path = url.resolvingSymlinksInPath().standardizedFileURL.path
        var list = entries.filter { $0.path != path }
        list.insert(Entry(path: path, date: date), at: 0)
        save(Array(list.prefix(Self.limit)))
    }
    func remove(_ path: String) { save(entries.filter { $0.path != path }) }
    func clear() { save([]) }
    private func save(_ list: [Entry]) {
        if let data = try? JSONEncoder().encode(list) { defaults.set(data, forKey: Self.key) }
        changed?()
    }
}

/// Small upright thumbnails and one-line details for Recent cards. Images are read with
/// ImageIO (no full decode); projects use only their checked `preview.png`.
enum RecentThumbnail {
    static func image(for url: URL, maxPixel: Int = 480) -> CGImage? {
        if DocumentFileFormat.forExtension(url.pathExtension) == .project {
            guard let data = try? BoundedZIP.readPreview(url: url) else { return nil }
            return thumbnail(CGImageSourceCreateWithData(data as CFData, nil), maxPixel: maxPixel)
        }
        return thumbnail(CGImageSourceCreateWithURL(url as CFURL, nil), maxPixel: maxPixel)
    }
    private static func thumbnail(_ source: CGImageSource?, maxPixel: Int) -> CGImage? {
        guard let source else { return nil }
        let options: [CFString: Any] = [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true,
                                        kCGImageSourceThumbnailMaxPixelSize: maxPixel, kCGImageSourceShouldCacheImmediately: true]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    }
    /// "JPEG · 4000 × 3000" for images (from metadata only); the project label for projects.
    static func kind(for url: URL, projectLabel: String) -> String {
        let ext = url.pathExtension.lowercased()
        if DocumentFileFormat.forExtension(ext) == .project { return projectLabel }
        let format = ext == "jpg" ? "JPEG" : ext.uppercased()
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let width = properties[kCGImagePropertyPixelWidth] as? Int, let height = properties[kCGImagePropertyPixelHeight] as? Int else { return format }
        let rotated = (properties[kCGImagePropertyOrientation] as? Int).map { (5...8).contains($0) } ?? false
        return "\(format) · \(rotated ? height : width) × \(rotated ? width : height)"
    }
    /// "Hôm nay" / "Hôm qua" / a short date: the day is enough to find a file on a card.
    static func date(_ date: Date, language: String) -> String {
        let formatter = DateFormatter(); formatter.locale = Locale(identifier: language)
        formatter.doesRelativeDateFormatting = true; formatter.dateStyle = .short; formatter.timeStyle = .none
        return formatter.string(from: date)
    }
}
