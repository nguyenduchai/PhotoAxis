import AppKit
import XCTest
import ViePhotoCore
@testable import ViePhoto

@MainActor final class SettingsRedesignTests: XCTestCase {
    private func fixture() -> (WorkspacePreferences, UserDefaults, String) {
        let name = "ViePhoto.Settings19." + UUID().uuidString
        let domain = UserDefaults(suiteName: name)!
        return (WorkspacePreferences(defaults: domain), domain, name)
    }
    func testNewPreferencesPersistAndCorruptValuesFallBackWithoutChangingLegacyData() {
        let (p,d,name) = fixture(); defer { d.removePersistentDomain(forName: name) }
        p.files = FilePreferences(recoverySeconds: 30, exportJPEG: true, jpegQuality: 74, linkExportDimensions: false)
        p.language = .vietnamese; p.showsTooltips = false; p.initialZoom = .actual; p.previewPreference = .smooth
        p.printDefaults = PrintDefaults(paper: 2, landscape: true, marginMM: 12.5, gapMM: 4)
        let restored = WorkspacePreferences(defaults: UserDefaults(suiteName: name)!)
        XCTAssertEqual(restored.files, p.files); XCTAssertEqual(restored.language, .vietnamese)
        XCTAssertFalse(restored.showsTooltips); XCTAssertEqual(restored.initialZoom, .actual); XCTAssertEqual(restored.previewPreference, .smooth); XCTAssertEqual(restored.printDefaults, p.printDefaults)
        d.set("unknown", forKey: WorkspacePreferences.zoomKey); d.set("unknown", forKey: WorkspacePreferences.previewKey); d.set(Data("{}".utf8), forKey: WorkspacePreferences.printKey)
        XCTAssertEqual(p.initialZoom, .fit); XCTAssertEqual(p.previewPreference, .automatic); XCTAssertEqual(p.printDefaults, PrintDefaults()); XCTAssertEqual(p.files, restored.files)
    }
    func testSearchIsAccentInsensitiveBilingualAndDoesNotModifyPreferences() {
        let (p,d,name) = fixture(); defer { d.removePersistentDomain(forName: name) }
        p.files.exportJPEG = true; p.printDefaults.paper = 2
        let settings = SettingsWindowController(preferences: p, localization: L10n(choice: .vietnamese)); defer { settings.close() }
        let before = d.dictionaryRepresentation()
        for query in ["phuc hoi", "phục hồi", "recovery", "dark", "thước", "THUOC"] {
            settings.searchField.stringValue = query; settings.searchChanged(); XCTAssertGreaterThan(settings.visibleEntryCount, 0, query)
        }
        settings.searchField.stringValue = "no-matching-option"; settings.searchChanged(); XCTAssertEqual(settings.visibleEntryCount, 0)
        settings.searchField.stringValue = ""; settings.searchChanged(); XCTAssertGreaterThan(settings.visibleEntryCount, 0)
        XCTAssertEqual(d.dictionaryRepresentation() as NSDictionary, before as NSDictionary)
    }
    func testPrintValidationAndSectionResetPreserveOtherGroups() {
        let (p,d,name) = fixture(); defer { d.removePersistentDomain(forName: name) }
        p.files.recoverySeconds = 60; p.initialZoom = .actual; p.showsTooltips = false; p.previewPreference = .smooth
        let s = SettingsWindowController(preferences: p, localization: L10n(choice: .english)); defer { s.close() }
        s.printPaper.selectItem(at: 2); s.printOrientation.selectItem(at: 1); s.printMargin.stringValue = DocumentNumber.format(12.5, language: Locale.current.identifier); s.printGap.stringValue = "4"; s.changePrint()
        XCTAssertEqual(p.printDefaults, PrintDefaults(paper: 2, landscape: true, marginMM: 12.5, gapMM: 4))
        for invalid in ["-1", "51", "NaN", ""] { s.printMargin.stringValue = invalid; s.changePrint(); XCTAssertEqual(p.printDefaults.marginMM, 12.5); XCTAssertFalse(s.printValidation.isHidden) }
        s.selectCategory(SettingsCategory.output.rawValue); s.resetSection()
        XCTAssertEqual(p.printDefaults, PrintDefaults()); XCTAssertEqual(p.files.recoverySeconds, 60); XCTAssertEqual(p.initialZoom, .actual); XCTAssertFalse(p.showsTooltips); XCTAssertEqual(p.previewPreference, .smooth)
        s.selectCategory(SettingsCategory.files.rawValue); s.resetSection(); XCTAssertEqual(p.initialZoom, .fit); XCTAssertEqual(p.files.recoverySeconds, 10); XCTAssertEqual(p.previewPreference, .smooth)
    }
    func testNewPrintDialogUsesDefaultsAndLeavesExistingDialogAndDocumentUnchanged() throws {
        let model = try PhotoDocumentModel(name: "Print defaults", canvas: CanvasSize(width: 354, height: 472), ppi: 300)
        let document = PhotoDocument(model: model), snapshot = document.snapshot()
        let first = PrintController(snapshot: snapshot, localization: L10n(choice: .english))
        let next = PrintController(snapshot: snapshot, localization: L10n(choice: .english), defaults: PrintDefaults(paper: 1, landscape: true, marginMM: 8, gapMM: 5))
        defer { first.cancel(); first.close(); next.cancel(); next.close() }
        XCTAssertEqual(first.paper.indexOfSelectedItem, 0); XCTAssertEqual(try first.settings().marginMM, 10)
        XCTAssertEqual(next.paper.indexOfSelectedItem, 1); XCTAssertEqual(next.orientation.indexOfSelectedItem, 1)
        XCTAssertEqual(try next.settings().marginMM, 8); XCTAssertEqual(try next.settings().gapMM, 5); XCTAssertEqual(try next.settings().sizing, .actual)
        XCTAssertEqual(document.model, model); XCTAssertEqual(document.history.stateID, snapshot.stateID)
    }
    func testInitialZoomOnlyAppliesToNewTabsAndOnceAfterViewportIsSized() throws {
        let (p,d,name) = fixture(); defer { d.removePersistentDomain(forName: name) }
        let coordinator = DocumentCoordinator(localization: L10n(choice: .english), preferences: p)
        let canvas = WelcomeCanvasView(localization: L10n(choice: .english)); canvas.frame = NSRect(x: 0, y: 0, width: 640, height: 480)
        try coordinator.create(name: "First", size: CanvasSize(width: 1000, height: 800), ppi: 72, background: .transparent)
        let first = coordinator.active!; canvas.display(first, pipeline: coordinator.pipeline)
        XCTAssertTrue(first.viewport.fitsCanvas); let before = first.viewport
        p.initialZoom = .actual
        canvas.display(first, pipeline: coordinator.pipeline); XCTAssertEqual(first.viewport, before)
        try coordinator.create(name: "Second", size: CanvasSize(width: 1000, height: 800), ppi: 72, background: .transparent)
        let next = coordinator.active!; canvas.display(next, pipeline: coordinator.pipeline)
        XCTAssertEqual(next.viewport.zoom, 1); XCTAssertFalse(next.viewport.fitsCanvas); XCTAssertNil(next.initialZoom)
        next.viewport.setZoom(2); canvas.display(next, pipeline: coordinator.pipeline); XCTAssertEqual(next.viewport.zoom, 2)
        XCTAssertEqual(first.viewport, before)
    }
    func testTooltipsToggleLiveSurvivesToolRefreshAndKeepsAccessibleNamesAndHistory() throws {
        let (p,d,name) = fixture(); defer { d.removePersistentDomain(forName: name) }
        let host = WorkspaceWindowController(preferences: p, localization: L10n(choice: .english), restoreFrame: false); defer { host.close() }
        let coordinator = DocumentCoordinator(localization: L10n(choice: .english), preferences: p)
        try coordinator.create(name: "Tips", size: CanvasSize(width: 64, height: 32), ppi: 72, background: .transparent)
        let document = coordinator.active!, before = document.snapshot()
        host.workspaceView.refreshDocuments(coordinator)
        let button = try XCTUnwrap(host.workspaceView.tools.subviews.first { $0.identifier?.rawValue == "tool.brush" } as? NSButton)
        let accessible = button.accessibilityLabel(); XCTAssertNotNil(button.toolTip)
        p.showsTooltips = false; host.reloadLayout(); host.workspaceView.refreshDocuments(coordinator)
        XCTAssertNil(button.toolTip); XCTAssertEqual(button.accessibilityLabel(), accessible); XCTAssertTrue(button.isEnabled)
        p.showsTooltips = true; host.reloadLayout(); XCTAssertNotNil(button.toolTip)
        XCTAssertEqual(document.model, before.model); XCTAssertEqual(document.history.stateID, before.stateID)
    }
    func testWelcomeArtworkFollowsAppearanceAndNeverCoversOpenDocuments() throws {
        let view = WelcomeArtworkView(); view.frame = NSRect(x: 0, y: 0, width: 600, height: 400)
        var brightness: [CGFloat] = []
        for name in [NSAppearance.Name.darkAqua, .aqua] {
            view.appearance = NSAppearance(named: name)
            let rep = try XCTUnwrap(view.bitmapImageRepForCachingDisplay(in: view.bounds)); view.cacheDisplay(in: view.bounds, to: rep)
            let color = try XCTUnwrap(rep.colorAt(x: 300, y: 200)?.usingColorSpace(.genericGray)); brightness.append(color.whiteComponent)
        }
        XCTAssertLessThan(brightness[0], 0.2); XCTAssertGreaterThan(brightness[1], 0.8)
        let canvas = WelcomeCanvasView(localization: L10n(choice: .english)), pipeline = ImagePipeline()
        canvas.frame = view.frame; canvas.display(nil, pipeline: pipeline); XCTAssertTrue(canvas.welcomeArtwork.isHidden, "the home page replaces the in-canvas welcome")
        let document = try PhotoDocument(model: PhotoDocumentModel(name: "Open", canvas: CanvasSize(width: 64, height: 32), ppi: 72))
        let before = document.model; canvas.display(document, pipeline: pipeline); XCTAssertTrue(canvas.welcomeArtwork.isHidden); XCTAssertEqual(document.model, before)
    }
}
