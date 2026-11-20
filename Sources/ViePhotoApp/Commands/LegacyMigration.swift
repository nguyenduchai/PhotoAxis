import Foundation

/// One-time move of PhotoAxis data to ViePhoto (renamed 19/11/2026 with a new bundle
/// identifier). Preferences the new app has not set yet are copied from the old domain, and
/// the old Application Support folder (Recovery) is moved when the new one does not exist.
/// The old preferences domain is left in place.
enum LegacyMigration {
    static let legacyBundleID = "local.photoaxis.development"
    static let doneKey = "migration.photoaxis.v1"
    static var applicationSupport: URL { FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0] }

    @discardableResult
    static func run(defaults: UserDefaults = .standard, legacyDomain: String = legacyBundleID, bundleID: String? = Bundle.main.bundleIdentifier,
                    supportRoot: URL = applicationSupport, fileManager: FileManager = .default) -> (copiedKeys: Int, movedSupport: Bool) {
        guard let bundleID, bundleID != legacyDomain, !defaults.bool(forKey: doneKey) else { return (0, false) }
        var copied = 0
        if let old = defaults.persistentDomain(forName: legacyDomain) {
            // Window frames and system keys belong to the old window/app; app settings carry over.
            for (key, value) in old where !key.hasPrefix("NS") && !key.hasPrefix("Apple") && defaults.object(forKey: key) == nil {
                defaults.set(value, forKey: key); copied += 1
            }
        }
        var moved = false
        let oldFolder = supportRoot.appendingPathComponent(legacyDomain, isDirectory: true)
        let newFolder = supportRoot.appendingPathComponent(bundleID, isDirectory: true)
        if fileManager.fileExists(atPath: oldFolder.path), !fileManager.fileExists(atPath: newFolder.path) {
            moved = (try? fileManager.moveItem(at: oldFolder, to: newFolder)) != nil
        }
        defaults.set(true, forKey: doneKey)
        return (copied, moved)
    }
}
