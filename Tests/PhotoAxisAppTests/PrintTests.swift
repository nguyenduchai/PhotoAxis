import AppKit
import XCTest
import PhotoAxisCore
@testable import PhotoAxis

@MainActor final class PrintTests: XCTestCase {
    private func image() throws -> CGImage {
        let c = try ContentRasterizer.context(CanvasSize(width: 60, height: 80))
        c.setFillColor(ContentRasterizer.color(.white)); c.fill(CGRect(x: 0, y: 0, width: 60, height: 80))
        c.setFillColor(ContentRasterizer.color(RGBAColor(red: 1, green: 0, blue: 0))); c.fill(CGRect(x: 0, y: 40, width: 60, height: 40))
        c.setFillColor(ContentRasterizer.color(RGBAColor(red: 0, green: 0, blue: 1))); c.fill(CGRect(x: 0, y: 0, width: 60, height: 40))
        return try XCTUnwrap(c.makeImage())
    }
    private func inspectPDF(_ data: Data) throws -> (CGRect, CGImage) {
        let pdf = try XCTUnwrap(CGPDFDocument(CGDataProvider(data: data as CFData)!)), page = try XCTUnwrap(pdf.page(at: 1))
        XCTAssertEqual(pdf.numberOfPages, 1); let box = page.getBoxRect(.mediaBox)
        let c = try ContentRasterizer.context(CanvasSize(width: Int(box.width.rounded()), height: Int(box.height.rounded())))
        c.drawPDFPage(page); return (box, try XCTUnwrap(c.makeImage()))
    }
    private func pixel(_ image: CGImage, _ x: Int, _ y: Int) throws -> NSColor {
        try XCTUnwrap(NSBitmapImageRep(cgImage: image).colorAt(x: x, y: y)?.usingColorSpace(.sRGB))
    }
    func testActualSizeUsesPPIAndCentersEightIDPhotosWithoutOverlap() throws {
        var settings = PhotoPrintSettings(); settings.sizing = .actual; settings.imagesPerPage = 8
        let result = try PhotoPrintLayout.make(pixels: CanvasSize(width: 354, height: 472), ppi: 300, paper: PhotoPrintPaper.a4.size, settings: settings)
        XCTAssertEqual(result.images.count, 8); XCTAssertGreaterThanOrEqual(result.capacity, 8)
        XCTAssertEqual(result.images[0].width, 84.96, accuracy: 0.000001); XCTAssertEqual(result.images[0].height, 113.28, accuracy: 0.000001)
        XCTAssertEqual(result.effectivePPI, 300, accuracy: 0.000001)
        for (i, rect) in result.images.enumerated() { XCTAssertTrue(result.printable.contains(rect)); for other in result.images.dropFirst(i + 1) { XCTAssertFalse(rect.intersects(other)) } }
        let union = result.images.reduce(CGRect.null) { $0.union($1) }
        XCTAssertEqual(union.midX, result.printable.midX, accuracy: 0.000001); XCTAssertEqual(union.midY, result.printable.midY, accuracy: 0.000001)
    }
    func testFitRetainsAspectRatioAcrossPapersOrientationsAnd100Copies() throws {
        let pixels = try CanvasSize(width: 6000, height: 4000)
        for value in PhotoPrintPaper.allCases { for landscape in [false, true] { for count in [1, 6, 100] {
            let paper = landscape ? CGSize(width: value.size.height, height: value.size.width) : value.size
            var s = PhotoPrintSettings(); s.imagesPerPage = count
            let layout = try PhotoPrintLayout.make(pixels: pixels, ppi: 72, paper: paper, settings: s)
            XCTAssertEqual(layout.images.count, count)
            for rect in layout.images { XCTAssertTrue(layout.printable.insetBy(dx: -0.00001, dy: -0.00001).contains(rect)); XCTAssertEqual(rect.width / rect.height, 1.5, accuracy: 0.000001) }
        } } }
    }
    func testCustomWidthPreservesHeightAndNeverMutatesPixels() throws {
        var s = PhotoPrintSettings(); s.sizing = .width; s.widthCM = 4
        let layout = try PhotoPrintLayout.make(pixels: CanvasSize(width: 600, height: 900), ppi: 96, paper: PhotoPrintPaper.a4.size, settings: s)
        XCTAssertEqual(layout.images[0].width / 72 * 2.54, 4, accuracy: 0.000001)
        XCTAssertEqual(layout.images[0].height / 72 * 2.54, 6, accuracy: 0.000001)
        XCTAssertEqual(layout.effectivePPI, 381, accuracy: 0.000001)
    }
    func testPhysicalSizeAndOverfullSheetRejectInsteadOfShrinkingOrClipping() throws {
        var s = PhotoPrintSettings(); s.sizing = .actual
        XCTAssertThrowsError(try PhotoPrintLayout.make(pixels: CanvasSize(width: 6000, height: 4000), ppi: 72, paper: PhotoPrintPaper.a4.size, settings: s))
        s.imagesPerPage = 100
        XCTAssertThrowsError(try PhotoPrintLayout.make(pixels: CanvasSize(width: 472, height: 709), ppi: 300, paper: PhotoPrintPaper.a4.size, settings: s))
        s.imagesPerPage = 1; s.marginMM = 50
        XCTAssertThrowsError(try PhotoPrintLayout.make(pixels: CanvasSize(width: 60, height: 80), ppi: 300, paper: PhotoPrintPaper.photo.size, settings: s))
    }
    func testPrinterBoundsAreIntersectedAndCropMarksReserveInkSpace() throws {
        var s = PhotoPrintSettings(); s.cropMarks = true; s.marginMM = 0; s.imagesPerPage = 6
        let hardware = CGRect(x: 12, y: 17, width: 270, height: 390)
        let layout = try PhotoPrintLayout.make(pixels: CanvasSize(width: 600, height: 800), ppi: 300, paper: CGSize(width: 300, height: 420), hardware: hardware, settings: s)
        XCTAssertEqual(layout.printable, hardware)
        for rect in layout.images { XCTAssertTrue(hardware.contains(rect.insetBy(dx: -4.5, dy: -4.5))) }
        XCTAssertThrowsError(try PhotoPrintLayout.make(pixels: CanvasSize(width: 354, height: 472), ppi: 300, paper: PhotoPrintPaper.a4.size, hardware: CGRect(x: 0, y: 0, width: 50, height: 50), settings: PhotoPrintSettings(sizing: .actual)))
    }
    func testInvalidAndExtremeInputsFailSafelyWithoutIntegerOverflow() throws {
        let pixels = try CanvasSize(width: 60, height: 80)
        for ppi in [0.0, -1, .nan, .infinity] { XCTAssertThrowsError(try PhotoPrintLayout.make(pixels: pixels, ppi: ppi, paper: PhotoPrintPaper.a4.size, settings: PhotoPrintSettings())) }
        for width in [-1.0, .nan, .infinity] { XCTAssertThrowsError(try PhotoPrintLayout.make(pixels: pixels, ppi: 300, paper: CGSize(width: width, height: 800), settings: PhotoPrintSettings())) }
        for count in [0, 101, Int.max] { var s = PhotoPrintSettings(); s.imagesPerPage = count; XCTAssertThrowsError(try s.validate()) }
        for value in [-1.0, .nan, .infinity, 51] { var s = PhotoPrintSettings(); s.marginMM = value; XCTAssertThrowsError(try s.validate()) }
        let tiny = try PhotoPrintLayout.make(pixels: pixels, ppi: 1e300, paper: PhotoPrintPaper.a4.size, settings: PhotoPrintSettings(sizing: .actual, gapMM: 0))
        XCTAssertEqual(tiny.capacity, 100); XCTAssertTrue(tiny.effectivePPI.isFinite)
    }
    func testPDFHasPhysicalPaperSizeUprightImageAndWhiteMargins() throws {
        let layout = try PhotoPrintLayout.make(pixels: CanvasSize(width: 60, height: 80), ppi: 72, paper: CGSize(width: 300, height: 420), settings: PhotoPrintSettings(sizing: .width, widthCM: 4))
        let (box, output) = try inspectPDF(layout.pdf(image()))
        XCTAssertEqual(box.size, CGSize(width: 300, height: 420))
        let rect = layout.images[0], top = try pixel(output, Int(rect.midX), Int(420 - rect.maxY + rect.height / 4)), bottom = try pixel(output, Int(rect.midX), Int(420 - rect.minY - rect.height / 4))
        XCTAssertGreaterThan(top.redComponent, 0.98); XCTAssertLessThan(top.blueComponent, 0.02)
        XCTAssertGreaterThan(bottom.blueComponent, 0.98); XCTAssertLessThan(bottom.redComponent, 0.02)
        let white = try pixel(output, 3, 3); XCTAssertEqual(white.redComponent, 1, accuracy: 0.001); XCTAssertEqual(white.alphaComponent, 1, accuracy: 0.001)
    }
    func testNativePrintOperationPDFMatchesLayoutWithoutSecondScaling() throws {
        let layout = try PhotoPrintLayout.make(pixels: CanvasSize(width: 60, height: 80), ppi: 72, paper: PhotoPrintPaper.a4.size, settings: PhotoPrintSettings(sizing: .width, widthCM: 3, imagesPerPage: 8))
        let view = PhotoPrintView(image: try image(), layout: layout), info = NSPrintInfo(dictionary: [:])
        info.orientation = .portrait; info.paperSize = layout.paper; info.scalingFactor = 1
        info.leftMargin = 0; info.rightMargin = 0; info.topMargin = 0; info.bottomMargin = 0
        info.isHorizontallyCentered = false; info.isVerticallyCentered = false; info.horizontalPagination = .clip; info.verticalPagination = .clip
        let data = NSMutableData(), operation = NSPrintOperation.pdfOperation(with: view, inside: view.bounds, to: data, printInfo: info)
        operation.showsPrintPanel = false; operation.showsProgressPanel = false
        XCTAssertTrue(operation.run()); let (box, output) = try inspectPDF(data as Data)
        XCTAssertEqual(box.width, layout.paper.width, accuracy: 0.01); XCTAssertEqual(box.height, layout.paper.height, accuracy: 0.01)
        for rect in layout.images {
            let color = try pixel(output, Int(rect.midX), Int(box.height - rect.maxY + rect.height / 4))
            XCTAssertGreaterThan(color.redComponent, 0.98); XCTAssertLessThan(color.blueComponent, 0.02)
        }
    }
    func testPrinterOperationSaveDestinationRetainsActualSizeAndPosition() throws {
        let layout = try PhotoPrintLayout.make(pixels: CanvasSize(width: 60, height: 80), ppi: 72, paper: PhotoPrintPaper.a4.size, settings: PhotoPrintSettings(sizing: .width, widthCM: 3))
        let view = PhotoPrintView(image: try image(), layout: layout), info = NSPrintInfo(dictionary: [:])
        info.orientation = .portrait; info.paperSize = layout.paper; info.scalingFactor = 1
        info.leftMargin = 0; info.rightMargin = 0; info.topMargin = 0; info.bottomMargin = 0
        info.horizontalPagination = .clip; info.verticalPagination = .clip; info.isHorizontallyCentered = false; info.isVerticallyCentered = false
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("PhotoAxis-print-" + UUID().uuidString + ".pdf")
        defer { try? FileManager.default.removeItem(at: url) }
        info.jobDisposition = .save; info.dictionary()[NSPrintInfo.AttributeKey.jobSavingURL] = url
        let operation = NSPrintOperation(view: view, printInfo: info); operation.showsPrintPanel = false; operation.showsProgressPanel = false
        XCTAssertTrue(operation.run()); let (box, output) = try inspectPDF(Data(contentsOf: url))
        // The current native printer driver rounds media boxes to whole points.
        // Keep the independent ink-size/position oracle below; dedicated PDF remains fractional.
        XCTAssertEqual(box.width, layout.paper.width, accuracy: 0.51); XCTAssertEqual(box.height, layout.paper.height, accuracy: 0.51)
        let rect = layout.images[0], color = try pixel(output, Int(rect.midX), Int(box.height - rect.maxY + rect.height / 4))
        XCTAssertGreaterThan(color.redComponent, 0.98)
        // Independent row scan measures the actual ink width in the printer PDF.
        let y = Int(box.height - rect.maxY + rect.height / 4)
        let ink = try (0..<output.width).filter { try pixel(output, $0, y).blueComponent < 0.1 }
        XCTAssertEqual(Double(ink.count), 3 * 72 / 2.54, accuracy: 2)
        XCTAssertEqual(Double(try XCTUnwrap(ink.first)), rect.minX, accuracy: 2)
    }
    func testRepeatedPDFReusesImagePayloadAndPrintGuidesDoNotAppear() throws {
        let pixels = try CanvasSize(width: 60, height: 80), image = try image()
        let single = try PhotoPrintLayout.make(pixels: pixels, ppi: 300, paper: PhotoPrintPaper.a4.size, settings: PhotoPrintSettings())
        let repeated = try PhotoPrintLayout.make(pixels: pixels, ppi: 300, paper: PhotoPrintPaper.a4.size, settings: PhotoPrintSettings(imagesPerPage: 100))
        let one = try single.pdf(image), many = try repeated.pdf(image)
        XCTAssertLessThan(many.count, one.count * 15, "Do not embed 100 duplicate full-resolution rasters")
        let (_, output) = try inspectPDF(many), color = try pixel(output, 28, 28)
        XCTAssertEqual(color.redComponent, 1, accuracy: 0.001); XCTAssertEqual(color.blueComponent, 1, accuracy: 0.001)
    }
    func testPDFOutputCancellationCreatesNoFile() async throws {
        let image = try image(), layout = try PhotoPrintLayout.make(pixels: CanvasSize(width: 60, height: 80), ppi: 300, paper: PhotoPrintPaper.a4.size, settings: PhotoPrintSettings())
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("PhotoAxis-cancel-print-" + UUID().uuidString + ".pdf")
        let writer = PhotoPrintOutput(), job = Task { try await Task.sleep(for: .milliseconds(30)); try await writer.write(image, layout: layout, to: url) }
        job.cancel(); do { try await job.value; XCTFail("Cancelled PDF was written") } catch is CancellationError {}
        XCTAssertFalse(FileManager.default.fileExists(atPath: url.path))
    }
    func testPhotoSheetPrintsAllPagesThroughNativePDFOperation() throws {
        let data = try InvestigationSharing.pngBytes(image(), ppi: 300)
        let pixels = try CanvasSize(width: 60, height: 80)
        let entries = (1...3).map { PhotoSheetEntry(name: "Synthetic \($0)", pixels: pixels, data: data, caption: "Caption \($0)") }
        var settings = PhotoSheetSettings(); settings.perPage = 1; settings.title = "Print fixture"
        let bytes = try PhotoSheetEngine.pdf(entries: entries, settings: settings, language: "en")
        let printing = try PhotoSheetPrinting(data: bytes, settings: settings, title: settings.title)
        XCTAssertEqual(printing.document.pageCount, 3)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("PhotoAxis-print-sheet-" + UUID().uuidString + ".pdf")
        defer { try? FileManager.default.removeItem(at: url) }
        printing.operation.printInfo.jobDisposition = .save
        printing.operation.printInfo.dictionary()[NSPrintInfo.AttributeKey.jobSavingURL] = url
        printing.operation.showsPrintPanel = false; printing.operation.showsProgressPanel = false
        XCTAssertTrue(printing.operation.run())
        let pdf = try XCTUnwrap(CGPDFDocument(url as CFURL)); XCTAssertEqual(pdf.numberOfPages, 3)
        for page in 1...3 {
            let box = try XCTUnwrap(pdf.page(at: page)).getBoxRect(.mediaBox)
            XCTAssertEqual(box.width, 595.276, accuracy: 0.51); XCTAssertEqual(box.height, 841.89, accuracy: 0.51)
        }
    }
    func testMalformedPhotoSheetPDFCannotStartPrinting() throws {
        XCTAssertThrowsError(try PhotoSheetPrinting(data: Data(), settings: PhotoSheetSettings(), title: "Invalid"))
    }
    func testPhotoSheetCompletionDistinguishesSavedPDFPrinterSubmissionAndCancellation() throws {
        let bytes = try InvestigationSharing.pngBytes(image(), ppi: 300)
        let entry = PhotoSheetEntry(name: "Status fixture", pixels: try CanvasSize(width: 60, height: 80), data: bytes)
        let settings = PhotoSheetSettings()
        let printing = try PhotoSheetPrinting(data: PhotoSheetEngine.pdf(entries: [entry], settings: settings, language: "en"), settings: settings, title: "Status")
        XCTAssertEqual(printing.completionMessageKey(success: true), "print.sent")
        printing.operation.printInfo.jobDisposition = .save
        XCTAssertEqual(printing.completionMessageKey(success: true), "print.savedNativePDF")
        XCTAssertEqual(printing.completionMessageKey(success: false), "print.notSent")
    }
    func testNativeScaleOrMultipleLogicalPagesCannotChangeIDPhotoDimensions() throws {
        let info = NSPrintInfo(dictionary: [:])
        info.scalingFactor = 1; info.dictionary()[NSPrintInfo.AttributeKey.pagesAcross] = 1; info.dictionary()[NSPrintInfo.AttributeKey.pagesDown] = 1
        XCTAssertNoThrow(try PhotoPrintLayout.validateNativeSettings(info))
        info.scalingFactor = 0.5; XCTAssertThrowsError(try PhotoPrintLayout.validateNativeSettings(info))
        info.scalingFactor = 1
        for key in [NSPrintInfo.AttributeKey.pagesAcross, .pagesDown] {
            info.dictionary()[key] = 2; XCTAssertThrowsError(try PhotoPrintLayout.validateNativeSettings(info)); info.dictionary()[key] = 1
        }
    }
    func testOnlyVisibleCompositeIsPrintedAndSnapshotDoesNotChange() async throws {
        let doc = PhotoDocument(model: try PhotoDocumentModel(name: "Print privacy fixture", canvas: CanvasSize(width: 60, height: 80), ppi: 300), localization: L10n(choice: .english))
        let original = ImagePipeline.digest(try InvestigationSharing.pngBytes(image(), ppi: 300))
        let asset = EmbeddedImage(descriptor: .init(id: original, size: doc.model.canvas), data: try InvestigationSharing.pngBytes(image(), ppi: 300), name: "Original hidden.png", ppi: 300, convertedToSDR: false)
        try doc.place(asset, recordHistory: false)
        try doc.perform(.visibility) { try $0.setVisibility(doc.selectedLayerID!, false) }
        let before = doc.snapshot(), pipeline = ImagePipeline()
        let composite = try await pipeline.exportImage(snapshot: before, options: ExportOptions(size: before.model.canvas, ppi: 300))
        let layout = try PhotoPrintLayout.make(pixels: before.model.canvas, ppi: 300, paper: CGSize(width: 300, height: 420), settings: PhotoPrintSettings())
        let (_, output) = try inspectPDF(layout.pdf(composite)); let color = try pixel(output, 150, 210)
        XCTAssertEqual(color.redComponent, 1, accuracy: 0.001); XCTAssertEqual(color.blueComponent, 1, accuracy: 0.001)
        XCTAssertEqual(doc.snapshot().model, before.model); XCTAssertEqual(doc.assets.mapValues(\.data), before.assets.mapValues(\.data)); XCTAssertEqual(doc.history.stateID, before.stateID)
    }
    func testPrintSheetDefaultsToPhysicalIDSizeAndCachesLayoutPreview() async throws {
        let model = try PhotoDocumentModel(name: "3×4", canvas: CanvasSize(width: 354, height: 472), ppi: 300)
        let doc = PhotoDocument(model: model, localization: L10n(choice: .vietnamese)), sheet = PrintController(snapshot: doc.snapshot(), localization: L10n(choice: .vietnamese))
        defer { sheet.cancel(); sheet.close() }
        for _ in 0..<400 { if sheet.preview.image != nil { break }; try await Task.sleep(for: .milliseconds(10)) }
        XCTAssertNotNil(sheet.preview.image); XCTAssertEqual(sheet.sizing.indexOfSelectedItem, 1)
        let original = try XCTUnwrap(sheet.preview.image)
        sheet.countField.stringValue = "8"; sheet.validateAndPreview()
        XCTAssertTrue(sheet.preview.image === original); XCTAssertEqual(sheet.preview.layout?.images.count, 8)
        XCTAssertTrue(sheet.printButton.isEnabled); XCTAssertTrue(sheet.pdfButton.isEnabled)
        sheet.countField.stringValue = "100"; sheet.validateAndPreview(); XCTAssertFalse(sheet.printButton.isEnabled)
        sheet.countField.stringValue = "8"; sheet.orientation.selectItem(at: 1); sheet.layoutChanged()
        XCTAssertGreaterThan(sheet.printInfo.paperSize.width, sheet.printInfo.paperSize.height)
        XCTAssertEqual(doc.snapshot().model, model)
    }
    func testInvalidCustomWidthDoesNotTrapInactiveSizingModes() async throws {
        let doc = PhotoDocument(model: try PhotoDocumentModel(name: "Sizing validation", canvas: CanvasSize(width: 354, height: 472), ppi: 300), localization: L10n(choice: .english))
        let sheet = PrintController(snapshot: doc.snapshot(), localization: L10n(choice: .english))
        defer { sheet.cancel(); sheet.close() }
        for _ in 0..<400 { if sheet.preview.image != nil { break }; try await Task.sleep(for: .milliseconds(10)) }
        XCTAssertNotNil(sheet.preview.image)
        for invalid in ["", "invalid", "-3", "101"] {
            sheet.sizing.selectItem(at: 2); sheet.widthField.stringValue = invalid; sheet.layoutChanged()
            XCTAssertFalse(sheet.pdfButton.isEnabled)
            for index in [0, 1] {
                sheet.sizing.selectItem(at: index); sheet.layoutChanged()
                XCTAssertFalse(sheet.widthField.isEnabled)
                XCTAssertTrue(sheet.pdfButton.isEnabled, "An inactive width must not block fit/actual: \(invalid)")
                XCTAssertNotNil(sheet.preview.layout)
            }
            sheet.sizing.selectItem(at: 2); sheet.layoutChanged()
            XCTAssertFalse(sheet.pdfButton.isEnabled, "Custom mode must still validate its own input")
        }
    }
    func testCropMarkSpacingIncreaseIsVisibleInBothLanguages() async throws {
        for language in [InterfaceLanguage.vietnamese, .english] {
            let loc = L10n(choice: language)
            let doc = PhotoDocument(model: try PhotoDocumentModel(name: "Spacing", canvas: CanvasSize(width: 354, height: 472), ppi: 300), localization: loc)
            let sheet = PrintController(snapshot: doc.snapshot(), localization: loc)
            defer { sheet.cancel(); sheet.close() }
            for _ in 0..<400 { if sheet.preview.image != nil { break }; try await Task.sleep(for: .milliseconds(10)) }
            sheet.countField.stringValue = "8"; sheet.gapField.stringValue = "0"; sheet.marks.state = .on; sheet.layoutChanged()
            XCTAssertTrue(sheet.pdfButton.isEnabled)
            XCTAssertTrue(sheet.notice.stringValue.contains("3.53"), "Show the actual enlarged gap instead of silently ignoring 0 mm")
            sheet.marks.state = .off; sheet.layoutChanged()
            XCTAssertFalse(sheet.notice.stringValue.contains("3.53"))
        }
    }
}
