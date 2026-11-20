import AppKit
import XCTest
import ViePhotoCore
@testable import ViePhoto

/// Home page (19/11/2026): start actions, Quick Create, Recent and Utilities replace the
/// tools rail and inspector while no document is open.
@MainActor final class HomePageTests: XCTestCase {
    private func defaults() -> (UserDefaults, String) {
        let suite = "HomePage-" + UUID().uuidString; return (UserDefaults(suiteName: suite)!, suite)
    }
    private func fixture(_ name: String) -> URL { Bundle(for: Self.self).resourceURL!.appendingPathComponent("P02/" + name) }
    private func waitFor(_ predicate: () -> Bool) async throws {
        for _ in 0..<300 { if predicate() { return }; try await Task.sleep(for: .milliseconds(20)) }
        XCTFail("Timed out")
    }

    func testRecentListIsNewestFirstDeduplicatedBoundedAndSkipsMissingFiles() throws {
        let (store, suite) = defaults(); defer { store.removePersistentDomain(forName: suite) }
        let recents = RecentDocuments(defaults: store)
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("HomeRecent-" + UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true); defer { try? FileManager.default.removeItem(at: folder) }
        let urls = (0..<14).map { folder.appendingPathComponent("anh-\($0).png") }
        for url in urls { try Data([1]).write(to: url) }
        for (index, url) in urls.enumerated() { recents.note(url, date: Date(timeIntervalSince1970: Double(index))) }
        XCTAssertEqual(recents.entries.count, RecentDocuments.limit)
        XCTAssertEqual(recents.entries.first?.url.lastPathComponent, "anh-13.png")
        recents.note(urls[5]); XCTAssertEqual(recents.entries.first?.url.lastPathComponent, "anh-5.png")
        XCTAssertEqual(recents.entries.filter { $0.url.lastPathComponent == "anh-5.png" }.count, 1)
        try FileManager.default.removeItem(at: urls[13])
        XCTAssertFalse(recents.available().contains { $0.url.lastPathComponent == "anh-13.png" })
        recents.clear(); XCTAssertTrue(recents.entries.isEmpty)
        store.set(Data("not json".utf8), forKey: RecentDocuments.key); XCTAssertTrue(recents.entries.isEmpty)
    }

    func testHomeReplacesRailAndInspectorUntilADocumentOpens() async throws {
        let (store, suite) = defaults(); defer { store.removePersistentDomain(forName: suite) }
        let (d, p) = try await PaintLiveTests().fixture(), c = DocumentCoordinator(localization: L10n(choice: .vietnamese), pipeline: p)
        let host = WorkspaceWindowController(preferences: WorkspacePreferences(defaults: store), localization: L10n(choice: .vietnamese), restoreFrame: false)
        defer { host.workspaceView.canvas.display(nil, pipeline: p); host.close(); c.remove(d.model.id) }
        host.showWindow(nil); host.window!.setFrame(NSRect(x: 30, y: 30, width: 1280, height: 800), display: true)
        let root = host.workspaceView
        root.refreshDocuments(c); host.reloadLayout()
        XCTAssertFalse(root.home.isHidden); XCTAssertTrue(root.railGlass.isHidden); XCTAssertTrue(root.inspectorGlass.isHidden)
        XCTAssertFalse(root.home.emptyRecents.isHidden, "first launch: the empty Recent card")
        // Balanced: the start panel and the right column share top and bottom; nothing leaves the window.
        let home = root.home
        XCTAssertEqual(home.startGlass.frame.minY, home.presetCards[0].frame.minY - 36)
        XCTAssertEqual(home.startGlass.frame.maxY, home.utilityCards[0].frame.maxY, accuracy: 0.5)
        for view in [home.startGlass] + home.presetCards + home.utilityCards { XCTAssertTrue(home.bounds.contains(view.frame), "\(view.identifier?.rawValue ?? "") \(view.frame)") }
        XCTAssertEqual(home.presetCards.last!.frame.maxX, home.utilityCards.last!.frame.maxX, accuracy: 0.5)
        try c.add(d); root.refreshDocuments(c); host.reloadLayout()
        XCTAssertTrue(root.home.isHidden); XCTAssertFalse(root.railGlass.isHidden); XCTAssertFalse(root.inspectorGlass.isHidden)
        c.remove(d.model.id); root.refreshDocuments(c); host.reloadLayout()
        XCTAssertFalse(root.home.isHidden)
    }

    func testHomeActionsRouteToCreateOpenRecentAndUtilities() throws {
        let (store, suite) = defaults(); defer { store.removePersistentDomain(forName: suite) }
        let recents = RecentDocuments(defaults: store), home = HomeView(localization: L10n(choice: .english), recents: recents)
        home.frame = NSRect(x: 0, y: 0, width: 1512, height: 944); home.layoutSubtreeIfNeeded()
        var presets: [HomeView.Preset] = [], newCount = 0, opened: [[URL]] = [], pages: [Int] = [], openCount = 0, pasteCount = 0
        home.createPreset = { presets.append($0) }; home.newDocument = { newCount += 1 }; home.openURLs = { opened.append($0) }
        home.openUtility = { pages.append($0) }; home.openFiles = { openCount += 1 }; home.paste = { pasteCount += 1 }
        for card in home.presetCards { card.performClick(nil) }
        XCTAssertEqual(presets.map { [$0.width, $0.height] }, [[1080, 1080], [1920, 1080], [1080, 1920], [2480, 3508]])
        XCTAssertEqual(presets.last?.ppi, 300); XCTAssertEqual(newCount, 1, "Custom opens the New Document sheet")
        home.customSizeLink.performClick(nil); home.newButton.performClick(nil); home.openButton.performClick(nil); home.pasteButton.performClick(nil)
        XCTAssertEqual(newCount, 3); XCTAssertEqual(openCount, 1); XCTAssertEqual(pasteCount, 1)
        for card in home.utilityCards { card.performClick(nil) }
        XCTAssertEqual(pages, HomeView.utilityPages)
        // Recent: an existing file opens; one deleted since is removed instead of failing.
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("HomeOpen-" + UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true); defer { try? FileManager.default.removeItem(at: folder) }
        let kept = folder.appendingPathComponent("giu.png"), gone = folder.appendingPathComponent("mat.png")
        try FileManager.default.copyItem(at: fixture("grid-corners.png"), to: kept); try FileManager.default.copyItem(at: kept, to: gone)
        recents.note(gone); recents.note(kept)
        XCTAssertTrue(home.emptyRecents.isHidden); XCTAssertFalse(home.recentCards[0].isHidden); XCTAssertFalse(home.recentCards[1].isHidden)
        XCTAssertTrue(home.recentCards[2].isHidden)
        home.recentCards[0].performClick(nil); XCTAssertEqual(opened.last?.first?.lastPathComponent, "giu.png")
        try FileManager.default.removeItem(at: gone)
        home.recentCards[1].performClick(nil)
        XCTAssertEqual(opened.count, 1); XCTAssertFalse(recents.entries.contains { $0.path.hasSuffix("mat.png") })
        home.clearRecentsLink.performClick(nil); XCTAssertTrue(recents.entries.isEmpty); XCTAssertFalse(home.emptyRecents.isHidden)
        // Narrow window: utility tiles stack their text instead of truncating; still one row.
        home.frame = NSRect(x: 0, y: 0, width: 1100, height: 700); home.layoutSubtreeIfNeeded()
        XCTAssertEqual(Set(home.utilityCards.map { $0.frame.minY }).count, 1)
        XCTAssertLessThanOrEqual(home.utilityCards[0].frame.maxY, home.bounds.height - 40)
    }

    func testOpeningAndSavingFilesRecordsThemAsRecent() async throws {
        let (store, suite) = defaults(); defer { store.removePersistentDomain(forName: suite) }
        let coordinator = DocumentCoordinator(localization: L10n(choice: .english)), recents = RecentDocuments(defaults: store)
        coordinator.recents = recents
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("HomeImport-" + UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true); defer { try? FileManager.default.removeItem(at: folder) }
        let image = folder.appendingPathComponent("anh.png"); try FileManager.default.copyItem(at: fixture("grid-corners.png"), to: image)
        coordinator.startImport([.file(image)], into: nil)
        try await waitFor { !coordinator.isImporting && coordinator.active != nil }
        defer { if let id = coordinator.activeID { coordinator.remove(id) } }
        XCTAssertEqual(recents.entries.first?.path, image.resolvingSymlinksInPath().path)
        let project = folder.appendingPathComponent("du-an.paxis")
        let saved = await coordinator.save(coordinator.active!, saveAs: true, destination: project)
        XCTAssertTrue(saved); XCTAssertEqual(recents.entries.first?.path, project.resolvingSymlinksInPath().path)
        XCTAssertNotNil(RecentThumbnail.image(for: project), "project thumbnail from its checked preview")
        XCTAssertNotNil(RecentThumbnail.image(for: image))
        XCTAssertTrue(RecentThumbnail.kind(for: image, projectLabel: "Project").hasPrefix("PNG · "))
    }
}

/// Rename to ViePhoto (19/11/2026): old preferences and recovery move once, nothing is lost.
@MainActor final class LegacyMigrationTests: XCTestCase {
    func testPreferencesAndSupportFolderMoveOnceWithoutOverwriting() throws {
        let legacy = "LegacyPhotoAxis-" + UUID().uuidString, current = "ViePhotoNew-" + UUID().uuidString
        let old = UserDefaults(suiteName: legacy)!, new = UserDefaults(suiteName: current)!
        defer { old.removePersistentDomain(forName: legacy); new.removePersistentDomain(forName: current) }
        old.set("vi", forKey: "interface.language"); old.set(true, forKey: "tools.tooltips.v1"); old.set("frame", forKey: "NSWindow Frame PhotoAxis.Workspace")
        new.set("en", forKey: "interface.language")
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("Migration-" + UUID().uuidString)
        try FileManager.default.createDirectory(at: root.appendingPathComponent(legacy).appendingPathComponent("Recovery"), withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let result = LegacyMigration.run(defaults: new, legacyDomain: legacy, bundleID: current, supportRoot: root)
        XCTAssertEqual(result.copiedKeys, 1); XCTAssertTrue(result.movedSupport)
        XCTAssertEqual(new.string(forKey: "interface.language"), "en", "a value the new app already has wins")
        XCTAssertTrue(new.bool(forKey: "tools.tooltips.v1")); XCTAssertNil(new.object(forKey: "NSWindow Frame PhotoAxis.Workspace"))
        XCTAssertTrue(FileManager.default.fileExists(atPath: root.appendingPathComponent(current).appendingPathComponent("Recovery").path))
        XCTAssertEqual(old.string(forKey: "interface.language"), "vi", "the old domain is left in place")
        XCTAssertEqual(LegacyMigration.run(defaults: new, legacyDomain: legacy, bundleID: current, supportRoot: root).copiedKeys, 0, "runs once")
    }
}
