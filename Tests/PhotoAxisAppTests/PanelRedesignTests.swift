import AppKit
import XCTest
import PhotoAxisCore
@testable import PhotoAxis

/// Wave 2 (13/11/2026): properties above an always-visible Layers | History list, equal
/// mode buttons, no placeholder controls, colour popover, accent selection, theme-aware
/// canvas background and an explicit alert when output waits for a utility preview.
@MainActor final class PanelRedesignTests: XCTestCase {
    private func waitFor(_ predicate: () -> Bool) async throws {
        for _ in 0..<300 { if predicate() { return }; try await Task.sleep(for: .milliseconds(20)) }
        XCTFail("Timed out")
    }
    private func host(_ language: InterfaceLanguage = .vietnamese) -> (WorkspaceWindowController, UserDefaults, String) {
        let suite = "PanelRedesign-" + UUID().uuidString, defaults = UserDefaults(suiteName: suite)!
        let host = WorkspaceWindowController(preferences: WorkspacePreferences(defaults: defaults), localization: L10n(choice: language), restoreFrame: false)
        host.showWindow(nil); host.window!.setFrame(NSRect(x: 30, y: 30, width: 1280, height: 800), display: true)
        return (host, defaults, suite)
    }

    func testWelcomeHidesDocumentChromeAndSessionButtonsAppearOnlyInSessions() async throws {
        let (d, p) = try await PaintLiveTests().fixture(), c = DocumentCoordinator(localization: L10n(choice: .vietnamese), pipeline: p)
        let (host, defaults, suite) = self.host()
        defer { host.workspaceView.canvas.display(nil, pipeline: p); host.close(); defaults.removePersistentDomain(forName: suite) }
        let root = host.workspaceView
        c.changed = { [weak root, weak c] in if let c { root?.refreshDocuments(c) } }
        root.refreshDocuments(c); host.reloadLayout()
        // No document: no rulers, no empty tab strip, no tool options, no Apply/Cancel.
        XCTAssertTrue(root.horizontalRuler.isHidden); XCTAssertTrue(root.rulerCorner.isHidden); XCTAssertTrue(root.tabBar.isHidden)
        XCTAssertEqual(root.optionsBar.toolLabel.stringValue, ""); XCTAssertTrue(root.optionsBar.applyButton.isHidden)
        XCTAssertEqual(root.canvas.frame.minY, 36)
        try c.add(d); host.reloadLayout()
        XCTAssertFalse(root.horizontalRuler.isHidden); XCTAssertFalse(root.tabBar.isHidden); XCTAssertGreaterThan(root.canvas.frame.minY, 36)
        XCTAssertTrue(root.optionsBar.applyButton.isHidden); XCTAssertTrue(root.optionsBar.cancelButton.isHidden)
        try d.beginSession(.opacity)
        XCTAssertFalse(root.optionsBar.applyButton.isHidden); XCTAssertFalse(root.optionsBar.cancelButton.isHidden)
        d.cancelSession()
        XCTAssertTrue(root.optionsBar.applyButton.isHidden)
        c.remove(d.model.id)
    }

    func testPropertiesAndLayersShareThePanelAndSplitterIsBounded() async throws {
        let (d, p) = try await PaintLiveTests().fixture(), c = DocumentCoordinator(localization: L10n(choice: .english), pipeline: p)
        try c.add(d)
        let (host, defaults, suite) = self.host(.english)
        defer { host.workspaceView.canvas.display(nil, pipeline: p); host.close(); c.remove(d.model.id); defaults.removePersistentDomain(forName: suite) }
        let root = host.workspaceView, sidebar = root.sidebar
        root.refreshDocuments(c); host.reloadLayout()
        XCTAssertFalse(sidebar.adjustmentControls.isHidden); XCTAssertFalse(sidebar.layerList.isHidden)
        XCTAssertTrue(sidebar.pageHelp.isHidden); XCTAssertFalse(sidebar.pageHelp.stringValue.isEmpty)
        // Equal mode buttons in one row, collapse button in the same header row.
        let widths = Set(sidebar.pageButtons.map { Int($0.frame.width.rounded()) }), rows = Set(sidebar.pageButtons.map { Int($0.frame.minY) })
        XCTAssertEqual(widths.count, 1); XCTAssertEqual(rows.count, 1); XCTAssertEqual(Double(sidebar.collapseButton.frame.midY), Double(sidebar.pageButtons[0].frame.midY), accuracy: 1)
        // No disabled blend-mode placeholder anywhere in the panel.
        func views(_ view: NSView) -> [NSView] { [view] + view.subviews.flatMap(views) }
        XCTAssertFalse(views(sidebar).contains { ($0 as? NSPopUpButton)?.accessibilityLabel() == L10n(choice: .english).text("layer.blendMode") })
        let before = sidebar.listFraction
        sidebar.splitter.moved?(10); XCTAssertEqual(sidebar.listFraction, 0.75, accuracy: 0.001)
        sidebar.splitter.moved?(10_000); XCTAssertEqual(sidebar.listFraction, 0.2, accuracy: 0.001)
        sidebar.layoutSubtreeIfNeeded()
        XCTAssertGreaterThanOrEqual(sidebar.layerList.frame.height, 60, "list keeps a usable height")
        XCTAssertNotEqual(before, sidebar.listFraction)
        for width in [260.0, 420] {
            var layout = host.preferences.layout; layout.panelWidth = width; host.preferences.layout = layout; host.reloadLayout()
            for button in sidebar.pageButtons { XCTAssertTrue(sidebar.bounds.contains(button.frame)) }
            XCTAssertTrue(sidebar.bounds.contains(sidebar.collapseButton.frame))
        }
        // Colour popover from the tools rail hosts the colour controls.
        root.tools.colorsButton.performClick(nil)
        try await waitFor { root.colorPopover.isShown }
        XCTAssertTrue(sidebar.colorControls.window === root.colorPopover.contentViewController?.view.window)
        XCTAssertTrue(sidebar.colorControls.superview!.bounds.contains(sidebar.colorControls.frame))
        root.colorPopover.performClose(nil)
    }

    /// The default Layers/History height follows the rows it shows; Properties gets the rest.
    func testDefaultListHeightFitsItsRowsUntilTheUserDragsTheSplitter() {
        // 1100×700 window: edit body ≈ 590 pt. One layer → two rows, not 42 % of the body.
        XCTAssertEqual(SidebarView.fittedListHeight(layers: 1, body: 590, fraction: 0.42), 184)
        XCTAssertEqual(SidebarView.fittedListHeight(layers: 0, body: 590, fraction: 0.42), 184)
        // Many layers are capped by the share; a tall body never drops below 160 pt.
        XCTAssertEqual(SidebarView.fittedListHeight(layers: 12, body: 590, fraction: 0.42), 590 * 0.42, accuracy: 0.001)
        XCTAssertEqual(SidebarView.fittedListHeight(layers: 1, body: 380, fraction: 0.42), 160)
        let sidebar = SidebarView(localization: L10n(choice: .english))
        sidebar.frame = NSRect(x: 0, y: 0, width: 300, height: 640); sidebar.layoutSubtreeIfNeeded()
        let fitted = sidebar.splitter.frame.midY
        XCTAssertFalse(sidebar.listSizedByUser)
        sidebar.splitter.moved?(300); sidebar.layoutSubtreeIfNeeded()
        XCTAssertTrue(sidebar.listSizedByUser); XCTAssertNotEqual(sidebar.splitter.frame.midY, fitted)
    }

    func testSelectedWorkspaceButtonUsesAccentTint() {
        let button = WorkspaceButton(title: "Hand", symbol: "hand.raised")
        XCTAssertEqual(button.contentTintColor, WorkspaceStyle.text)
        button.state = .on; XCTAssertEqual(button.contentTintColor, .controlAccentColor)
        button.state = .off; XCTAssertEqual(button.contentTintColor, WorkspaceStyle.text)
    }

    func testCanvasBackgroundFollowsThemeUnlessChosenExplicitly() {
        XCTAssertEqual(CanvasAppearance().background, .automatic)
        XCTAssertEqual(CanvasAppearance().resolved(dark: true).background, .dark)
        XCTAssertEqual(CanvasAppearance().resolved(dark: false).background, .light)
        let medium = CanvasAppearance(background: .medium, gridSize: .small, showsTransparency: false)
        XCTAssertEqual(medium.resolved(dark: true), medium); XCTAssertEqual(medium.resolved(dark: false), medium)
        let canvas = WelcomeCanvasView(localization: L10n(choice: .english))
        canvas.appearance = NSAppearance(named: .darkAqua); XCTAssertEqual(canvas.resolvedAppearance.background, .dark)
        canvas.appearance = NSAppearance(named: .aqua); XCTAssertEqual(canvas.resolvedAppearance.background, .light)
        // Stored choices from earlier builds still decode.
        let legacy = try? JSONDecoder().decode(CanvasAppearance.self, from: Data(#"{"background":"light","gridSize":"medium","showsTransparency":true}"#.utf8))
        XCTAssertEqual(legacy?.background, .light)
    }

    func testOutputWaitingForPreviewShowsAlertAndCanDiscardPreview() async throws {
        let loc = L10n(choice: .vietnamese)
        let (d, p) = try await PaintLiveTests().fixture(), c = DocumentCoordinator(localization: loc, pipeline: p)
        try c.add(d)
        let (host, defaults, suite) = self.host()
        let utilities = DocumentUtilitiesController(coordinator: c, localization: loc), root = host.workspaceView
        defer { utilities.cancelPrivacy(); root.dismissPresentation(); host.close(); c.remove(d.model.id); defaults.removePersistentDomain(forName: suite) }
        utilities.attach(to: root); root.refreshDocuments(c)
        var proceeded = 0
        utilities.whenOutputReady(in: host.window) { proceeded += 1 }
        XCTAssertEqual(proceeded, 1, "no pending preview: output runs immediately")
        root.sidebar.pageButtons[3].performClick(nil)
        try await waitFor { root.presentation is UtilityCanvasView }
        let picker = try XCTUnwrap(root.presentation as? UtilityCanvasView), region = EvidenceRegion(x: 4, y: 5, width: 20, height: 12)
        picker.regions = [region]; picker.selectionChanged?([region])
        XCTAssertTrue(utilities.hasUncommittedImagePreview)
        let before = d.snapshot()
        utilities.whenOutputReady(in: host.window) { proceeded += 1 }
        XCTAssertEqual(proceeded, 1); XCTAssertNotNil(utilities.outputAlert, "blocked output explains itself in a sheet")
        XCTAssertEqual(utilities.outputAlert?.buttons.map(\.title), [loc.text("utility.discardPreviewContinue"), loc.text("utility.returnToPreview")])
        if let sheet = host.window?.attachedSheet { host.window?.endSheet(sheet, returnCode: .alertSecondButtonReturn) }
        try await waitFor { utilities.outputAlert == nil }
        XCTAssertEqual(proceeded, 1); XCTAssertTrue(utilities.hasUncommittedImagePreview, "Go Back keeps the preview")
        utilities.discardUncommittedPreview()
        XCTAssertFalse(utilities.hasUncommittedImagePreview); XCTAssertEqual(d.model, before.model); XCTAssertEqual(d.history.stateID, before.stateID)
    }
}
