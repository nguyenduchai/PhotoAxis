import AppKit
import XCTest
import PhotoAxisCore
@testable import PhotoAxis

/// Wave 3 (13/11/2026): OCR reading order and scope control, main actions, privacy and
/// ID photo panels that only show controls that apply, presentations without rulers.
@MainActor final class UtilityRefinementTests: XCTestCase {
    private func line(_ text: String, x: Int, y: Int, w: Int = 80, h: Int = 20, confidence: Double = 0.9) -> EvidenceOCRLine {
        EvidenceOCRLine(text: text, confidence: confidence, region: EvidenceRegion(x: x, y: y, width: w, height: h))
    }
    private func waitFor(_ predicate: () -> Bool) async throws {
        for _ in 0..<300 { if predicate() { return }; try await Task.sleep(for: .milliseconds(20)) }
        XCTFail("Timed out")
    }
    private func views(_ view: NSView) -> [NSView] { [view] + view.subviews.flatMap(views) }

    func testOCRRowsToleratesBaselineJitterAndKeepsRowsApart() {
        // "Họ tên:" sits 1 px lower than its value; a strict y sort put the value first.
        let label = line("Họ tên:", x: 10, y: 41), value = line("NGUYỄN VĂN A", x: 120, y: 40, w: 160)
        let next = line("Ngày sinh:", x: 10, y: 70), date = line("01/01/1990", x: 120, y: 72)
        let title = line("CĂN CƯỚC", x: 60, y: 5, w: 200, h: 24)
        let rows = OCREngine.rows([date, value, next, title, label])
        XCTAssertEqual(rows.map { $0.map(\.text) }, [["CĂN CƯỚC"], ["Họ tên:", "NGUYỄN VĂN A"], ["Ngày sinh:", "01/01/1990"]])
        let result = OCREngine.RecognizedText(language: "vi-VN", revision: 3, sourceSize: try! CanvasSize(width: 300, height: 100), region: EvidenceRegion(x: 0, y: 0, width: 300, height: 100),
                                             lines: rows.flatMap { $0 } + [line("mờ", x: 10, y: 95, h: 4, confidence: 0.2)])
        XCTAssertTrue(result.text.hasPrefix("CĂN CƯỚC\nHọ tên:\tNGUYỄN VĂN A\nNgày sinh:\t01/01/1990"))
        XCTAssertEqual(result.lowConfidenceCount, 1)
        // Stacked lines that only touch are separate rows.
        XCTAssertEqual(OCREngine.rows([line("a", x: 0, y: 0), line("b", x: 0, y: 19)]).count, 2)
    }

    /// The vectorised mask conversion equals the scalar formula, including NaN/∞ rows.
    func testVectorisedMaskBytesMatchScalarFormula() throws {
        let width = 37, height = 5
        var rows: [[Float]] = (0..<height).map { y in (0..<width).map { x in Float(x) / Float(width - 1) * 1.2 - 0.1 + Float(y) * 0.003 } }
        rows[1][3] = 0.5 / 255; rows[1][4] = 1.5 / 255; rows[1][5] = 254.5 / 255
        rows[2][7] = .nan; rows[3][0] = .infinity; rows[4][9] = -.infinity
        let flat = rows.flatMap { $0 }
        let mask = try flat.withUnsafeBufferPointer { buffer in
            try IDPhotoEngine.maskBytes(width: width, height: height) { y in UnsafeBufferPointer(rebasing: buffer[(y * width)..<((y + 1) * width)]) }
        }
        for y in 0..<height { for x in 0..<width {
            let value = rows[y][x], expected: UInt8 = value.isFinite ? UInt8((min(1, max(0, value)) * 255).rounded()) : 0
            XCTAssertEqual(mask[y * width + x], expected, "(\(x),\(y)) value \(value)")
        } }
    }

    /// 1100×700 review (13/11/2026): English labels are longer than Vietnamese ones in a few
    /// two-button rows; at the narrowest panel no visible utility button may be truncated.
    func testUtilityButtonsFitTheNarrowestPanel() async throws {
        for language in [InterfaceLanguage.english, .vietnamese] { try await checkButtonsFit(language) }
    }
    private func checkButtonsFit(_ language: InterfaceLanguage) async throws {
        let loc = L10n(choice: language)
        let (d, p) = try await PaintLiveTests().fixture(), c = DocumentCoordinator(localization: loc, pipeline: p)
        try c.add(d)
        let suite = "UtilityFit-" + UUID().uuidString, defaults = UserDefaults(suiteName: suite)!
        let preferences = WorkspacePreferences(defaults: defaults); var layout = preferences.layout; layout.panelWidth = 260; preferences.layout = layout
        let host = WorkspaceWindowController(preferences: preferences, localization: loc, restoreFrame: false)
        let utilities = DocumentUtilitiesController(coordinator: c, localization: loc), root = host.workspaceView
        defer { utilities.cancelPrivacy(); root.dismissPresentation(); host.close(); c.remove(d.model.id); defaults.removePersistentDomain(forName: suite) }
        host.showWindow(nil); host.window!.setFrame(NSRect(x: 40, y: 40, width: 1100, height: 700), display: true)
        utilities.attach(to: root); root.refreshDocuments(c); host.reloadLayout()
        for page in 1..<root.sidebar.pageButtons.count {
            root.sidebar.pageButtons[page].performClick(nil); host.reloadLayout(); root.layoutSubtreeIfNeeded()
            for panel in [utilities.ocrPanel, utilities.sheetPanel, utilities.privacyPanel, utilities.idPhoto.panel] where panel.window != nil && !panel.isHiddenOrHasHiddenAncestor {
                panel.layoutSubtreeIfNeeded()
                for button in views(panel).compactMap({ $0 as? NSButton }) where !button.isHiddenOrHasHiddenAncestor && !button.title.isEmpty && button.frame.width > 0 {
                    let text = button.attributedTitle.size().width, room = button.cell!.titleRect(forBounds: button.bounds).width
                    XCTAssertLessThanOrEqual(text, room + 0.5, "\(language) page \(page): “\(button.title)” is truncated")
                }
            }
        }
    }

    /// Photo sheet review (19/11/2026): list rows show name + caption (or size) centred in the
    /// row, and editing the caption updates that row.
    func testPhotoListRowsShowCaptionOrSizeAndFollowCaptionEdits() async throws {
        let loc = L10n(choice: .vietnamese)
        let (d, p) = try await PaintLiveTests().fixture(), c = DocumentCoordinator(localization: loc, pipeline: p)
        try c.add(d); defer { c.remove(d.model.id) }
        let utilities = DocumentUtilitiesController(coordinator: c, localization: loc)
        let size = try CanvasSize(width: 80, height: 40), context = try ContentRasterizer.context(size)
        context.setFillColor(ContentRasterizer.color(.white)); context.fill(CGRect(x: 0, y: 0, width: 80, height: 40))
        let data = try ImageFiles.pngBytes(XCTUnwrap(context.makeImage()), ppi: 72)
        try utilities.appendPhoto(PhotoSheetEntry(name: "a.png", pixels: size, data: data))
        try utilities.appendPhoto(PhotoSheetEntry(name: "b.png", pixels: size, data: data, caption: "Chú thích B"))
        let table = utilities.photos; table.frame = NSRect(x: 0, y: 0, width: 260, height: 120)
        func detail(_ row: Int) throws -> String {
            let cell = try XCTUnwrap(utilities.tableView(table, viewFor: table.tableColumns.first, row: row))
            return try XCTUnwrap(views(cell).compactMap { $0 as? NSTextField }.first { $0.accessibilityIdentifier() == "sheet.photo.\(row).detail" }).stringValue
        }
        XCTAssertEqual(try detail(0), "80 × 40 px"); XCTAssertEqual(try detail(1), "Chú thích B")
        table.selectRowIndexes(IndexSet(integer: 0), byExtendingSelection: false)
        utilities.caption.stringValue = "Mới"; utilities.controlTextDidChange(Notification(name: NSControl.textDidChangeNotification, object: utilities.caption))
        XCTAssertEqual(utilities.entries[0].caption, "Mới"); XCTAssertEqual(try detail(0), "Mới")
        // The page draws each photo on its caption edge, not centred above a gap.
        let cell = CGRect(x: 30, y: 300, width: 260, height: 200)
        XCTAssertEqual(PhotoSheetEngine.imageRect(source: try CanvasSize(width: 1600, height: 1000), cell: cell).minY, cell.minY)
    }

    func testUtilityPanelsShowMainActionScopeAndOnlyApplicableControls() async throws {
        let loc = L10n(choice: .vietnamese)
        let (d, p) = try await PaintLiveTests().fixture(), c = DocumentCoordinator(localization: loc, pipeline: p)
        try c.add(d)
        let suite = "UtilityRefinement-" + UUID().uuidString, defaults = UserDefaults(suiteName: suite)!
        let host = WorkspaceWindowController(preferences: WorkspacePreferences(defaults: defaults), localization: loc, restoreFrame: false)
        let utilities = DocumentUtilitiesController(coordinator: c, localization: loc), root = host.workspaceView
        defer { utilities.cancelPrivacy(); root.dismissPresentation(); host.close(); c.remove(d.model.id); defaults.removePersistentDomain(forName: suite) }
        host.showWindow(nil); utilities.attach(to: root); root.refreshDocuments(c); host.reloadLayout()
        // OCR: one scope control instead of two look-alike buttons; recognise is the main action.
        XCTAssertEqual(utilities.ocrScope.segmentCount, 2); XCTAssertEqual(utilities.ocrScope.selectedSegment, 0)
        let buttons = views(utilities.ocrPanel).compactMap { $0 as? NSButton }
        XCTAssertNil(buttons.first { $0.accessibilityIdentifier() == "ocr.wholeImage" })
        XCTAssertEqual(buttons.first { $0.accessibilityIdentifier() == "ocr.run" }?.bezelColor, .controlAccentColor)
        // Privacy: Cover has no strength, so the slider is hidden rather than disabled.
        root.sidebar.pageButtons[3].performClick(nil)
        try await waitFor { root.presentation is UtilityCanvasView }
        XCTAssertTrue(root.horizontalRuler.isHidden, "rulers do not measure a utility preview"); XCTAssertTrue(root.optionsBar.toolLabel.isHidden)
        utilities.privacyMode.selectItem(at: PrivacyStyle.allCases.firstIndex(of: .cover)!); utilities.privacyOptionsChanged(); utilities.synchronizeActiveDocument()
        XCTAssertTrue(utilities.strength.isHidden)
        utilities.privacyMode.selectItem(at: PrivacyStyle.allCases.firstIndex(of: .blur)!); utilities.privacyOptionsChanged(); utilities.synchronizeActiveDocument()
        XCTAssertFalse(utilities.strength.isHidden)
        XCTAssertNotNil(views(utilities.privacyPanel).compactMap { $0 as? NSTextField }.first { $0.textColor == .systemOrange }, "sharing warning is a callout")
        root.sidebar.pageButtons[0].performClick(nil); root.dismissPresentation(); host.reloadLayout()
        XCTAssertFalse(root.horizontalRuler.isHidden); XCTAssertFalse(root.optionsBar.toolLabel.isHidden)
        // ID photo: automatic hides key colour and thresholds; green key shows the thresholds.
        let id = utilities.idPhoto
        id.method.selectItem(at: 0); id.synchronize()
        XCTAssertTrue(id.keyColor.isHidden); XCTAssertTrue(id.tolerance.isHidden)
        id.method.selectItem(at: IDPhotoSettings.Method.allCases.firstIndex(of: .green)!); id.synchronize()
        XCTAssertFalse(id.tolerance.isHidden); XCTAssertTrue(id.keyColor.isHidden)
        id.method.selectItem(at: 3); id.synchronize(); XCTAssertFalse(id.keyColor.isHidden)
        XCTAssertEqual(id.apply.bezelColor, .controlAccentColor)
    }
}
