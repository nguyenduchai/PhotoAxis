import CoreGraphics

/// Worker-owned LRU. Only derived pixels live here; eviction never changes a document.
struct BoundedRasterCache<Key: Equatable> {
    private var entries: [(key: Key, image: CGImage)] = []
    let limit: Int
    private(set) var bytes = 0
    private(set) var misses = 0
    // Explicit: older Swift compilers (Xcode 16) make the memberwise init private here.
    init(limit: Int) { self.limit = limit }
    mutating func image(for key: Key) -> CGImage? {
        guard let index = entries.firstIndex(where: { $0.key == key }) else { misses += 1; return nil }
        let entry = entries.remove(at: index); entries.append(entry); return entry.image
    }
    mutating func insert(_ image: CGImage, for key: Key) {
        let cost = image.bytesPerRow * image.height
        guard cost <= limit else { return }
        if let index = entries.firstIndex(where: { $0.key == key }) {
            let old = entries.remove(at: index); bytes -= old.image.bytesPerRow * old.image.height
        }
        while bytes + cost > limit || entries.count >= 512 {
            let old = entries.removeFirst(); bytes -= old.image.bytesPerRow * old.image.height
        }
        entries.append((key, image)); bytes += cost
    }
    mutating func clear() { entries.removeAll(); bytes = 0 }
}
