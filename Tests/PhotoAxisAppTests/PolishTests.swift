import AppKit
import ImageIO
import XCTest
import PhotoAxisCore
@testable import PhotoAxis

/// Wave 4 (13/11/2026): standard zoom steps, HEIC export with a size estimate, reusable
/// viewport textures, whole-pixel translation without resampling, grouped adjustments.
@MainActor final class PolishTests: XCTestCase {
    func testZoomStepsAndRoundedDisplay() {
        XCTAssertEqual(ViewportState.zoomStep(from: 1, up: true), 1.5)
        XCTAssertEqual(ViewportState.zoomStep(from: 1, up: false), 2.0 / 3, accuracy: 1e-9)
        XCTAssertEqual(ViewportState.zoomStep(from: 2.1594, up: true), 3)   // fit zoom goes to the next step
        XCTAssertEqual(ViewportState.zoomStep(from: 2.1594, up: false), 2)
        XCTAssertEqual(ViewportState.zoomStep(from: 16, up: true), 16); XCTAssertEqual(ViewportState.zoomStep(from: 0.05, up: false), 0.05)
        XCTAssertEqual(ViewportState.displayPercent(2.1594), 216); XCTAssertEqual(ViewportState.displayPercent(0.0625), 6.3)
        XCTAssertEqual(ViewportState.zoomSteps, ViewportState.zoomSteps.sorted())
    }

    func testHEICExportKeepsSizeAndAlphaAndEstimateIsPlausible() async throws {
        let (d, p) = try await PaintLiveTests().fixture()
        var options = ExportOptions(size: d.model.canvas, ppi: 144); options.format = .heic; options.quality = 80
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("photoaxis-export-\(UUID().uuidString).heic")
        defer { try? FileManager.default.removeItem(at: url) }
        try await ExportStore(pipeline: p).write(d.snapshot(), options: options, to: url)
        let source = try XCTUnwrap(CGImageSourceCreateWithURL(url as CFURL, nil))
        XCTAssertEqual(CGImageSourceGetType(source) as String?, "public.heic")
        let props = try XCTUnwrap(CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any])
        XCTAssertEqual(props[kCGImagePropertyPixelWidth] as? Int, d.model.canvas.width); XCTAssertNil(props[kCGImagePropertyGPSDictionary])
        XCTAssertTrue(ExportFormat.heic.supportsTransparency); XCTAssertTrue(ExportFormat.heic.isLossy); XCTAssertEqual(ExportFormat.heic.fileExtension, "heic")
        let preview = try await p.exportImage(snapshot: d.snapshot(), options: options, previewEdge: 512)
        let estimate = try XCTUnwrap(ExportController.estimatedBytes(preview: preview, options: options))
        let actual = try XCTUnwrap((try FileManager.default.attributesOfItem(atPath: url.path))[.size] as? Int)
        XCTAssertGreaterThan(estimate, 0); XCTAssertLessThan(Double(max(estimate, actual)) / Double(min(estimate, actual)), 8, "estimate \(estimate) vs actual \(actual)")
        // The dialog offers all three formats and only enables quality for lossy ones.
        let sheet = ExportController(snapshot: d.snapshot(), pipeline: p, localization: L10n(choice: .english))
        XCTAssertEqual(sheet.format.itemTitles, ["PNG", "JPEG", "HEIC"])
        sheet.format.selectItem(at: 2); sheet.optionsChanged(); XCTAssertTrue(sheet.qualityField.isEnabled); XCTAssertTrue(sheet.alpha.isEnabled)
        XCTAssertEqual(try sheet.validated().format, .heic)
        sheet.format.selectItem(at: 0); sheet.optionsChanged(); XCTAssertFalse(sheet.qualityField.isEnabled)
        sheet.cancel()
    }

    func testViewportTexturesAreReusedOnlyAfterNewerFrames() async throws {
        let (d, p) = try await PaintLiveTests().fixture()
        var v = ViewportState(); v.resize(width: 400, height: 300, backingScale: 2, canvas: d.model.canvas); v.fit(d.model.canvas)
        var frames: [TextureFrame] = []
        for n in 0..<6 {
            var view = v; view.pan(x: Double(n), y: 0)
            frames.append(try await p.renderTexture(model: d.model, assets: d.assets, viewport: view))
            if frames.count > 1 { frames.removeFirst() }   // the view keeps only the latest frame
        }
        XCTAssertGreaterThan(p.texturePool.reuses, 0)
        // A live frame is never handed out again.
        let held = try await p.renderTexture(model: d.model, assets: d.assets, viewport: v)
        let other = try await p.renderTexture(model: d.model, assets: d.assets, viewport: v)
        XCTAssertFalse(held.texture === other.texture)
        let pool = ViewportTexturePool(delay: 2), device = try XCTUnwrap(MTLCreateSystemDefaultDevice())
        let descriptor = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba8Unorm, width: 8, height: 8, mipmapped: false)
        let textures = (0..<3).compactMap { _ in device.makeTexture(descriptor: descriptor) }
        pool.recycle(textures[0]); pool.recycle(textures[1]); XCTAssertNil(pool.take(width: 8, height: 8), "needs `delay` newer frames")
        pool.recycle(textures[2]); XCTAssertTrue(pool.take(width: 8, height: 8) === textures[0]); XCTAssertNil(pool.take(width: 9, height: 8))
    }

    func testWholePixelTranslationMatchesUncachedAndLandsOnPixels() async throws {
        let (d, p) = try await PaintLiveTests().fixture(), reference = ImagePipeline(usesRasterCache: false)
        var model = d.model
        let shape = ShapeContent(kind: .ellipse, size: try CanvasSize(width: 40, height: 30), fill: RGBAColor(red: 1, green: 0, blue: 0))
        let id = try model.insertContent(.shape(shape), name: "Dot", transform: LayerGeometry.translation(x: 20, y: 10), above: model.layers.last?.id)
        XCTAssertNotNil(model.layer(id))
        let a = try await p.renderDocument(model: model, assets: d.assets), b = try await reference.renderDocument(model: model, assets: d.assets)
        XCTAssertEqual(try PerformanceRegressionTests().pixels(a), try PerformanceRegressionTests().pixels(b))
        let centre = try ExportTests().rgba(a, 40, 25), outside = try ExportTests().rgba(a, 18, 25)
        XCTAssertEqual(centre[0], 1, accuracy: 0.01); XCTAssertLessThan(centre[1], 0.05)
        XCTAssertGreaterThan(abs(outside[0] - centre[0]) + abs(outside[1] - centre[1]), 0.1, "pixels left of the shape are untouched")
    }

    func testAdjustmentGroupsCollapseAndCurveCarriesHistogram() async throws {
        let (d, p) = try await PaintLiveTests().fixture()
        let controls = AdjustmentControlsView(localization: L10n(choice: .vietnamese))
        controls.frame = NSRect(x: 0, y: 0, width: 280, height: 600)
        controls.refresh(d, pipeline: p); controls.layoutSubtreeIfNeeded()
        XCTAssertEqual(controls.sections.count, 4); XCTAssertTrue(controls.histogram.isHidden)
        for _ in 0..<200 { if controls.curve.histogram.count == 256 { break }; try await Task.sleep(for: .milliseconds(10)) }
        XCTAssertEqual(controls.curve.histogram.count, 256, "histogram is drawn inside the curve")
        let gamma = controls.sliders[5]
        XCTAssertFalse(gamma.superview!.isHidden)
        controls.sections[0].performClick(nil); controls.layoutSubtreeIfNeeded()
        XCTAssertFalse(controls.sections[0].expanded); XCTAssertTrue(gamma.superview!.isHidden); XCTAssertTrue(controls.curve.isHidden)
        controls.sections[0].performClick(nil); controls.layoutSubtreeIfNeeded()
        XCTAssertFalse(gamma.superview!.isHidden); XCTAssertGreaterThan(controls.curve.frame.height, 100)
    }
}
