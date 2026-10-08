import AppKit
import CoreImage
import Metal
import XCTest
import PhotoAxisCore
@testable import PhotoAxis

final class PresentationMeasurementTests: XCTestCase {
    private func sample(_ request: Double, _ presented: Double, interactive: Bool = true) -> CanvasPerformanceTrace.Sample {
        .init(requestTime: request, presentedTime: presented, inputTime: nil, interactive: interactive)
    }
    func testWarmupSettleAndDuplicateRedrawDoNotInflateInteractiveFPS() {
        let result = NativePresentationMetrics(samples: [
            sample(0.8, 1.02), // warmup request, presented during the measured run
            sample(1.1, 1.12), sample(1.1, 1.18), // redraw of the same input
            sample(1.2, 1.23), sample(1.3, 1.35, interactive: false),
            sample(1.9, 2.02) // late completion is latency evidence, not a frame in the active interval
        ], windows: [[1, 2]])
        XCTAssertEqual(result.samples.map(\.requestTime), [1.1, 1.2, 1.9])
        XCTAssertEqual(result.samples.first?.presentedTime, 1.12)
        XCTAssertEqual(result.duplicateCount, 1)
        XCTAssertEqual(result.framesPerSecond, [2])
    }
    func testNoDrawablesAndMissingRunRemainVisibleAsZeroFrames() {
        let empty = NativePresentationMetrics(samples: [], windows: [[1, 2], [3, 4]])
        XCTAssertTrue(empty.samples.isEmpty); XCTAssertEqual(empty.framesPerSecond, [0, 0])
        let partial = NativePresentationMetrics(samples: [sample(1.1, 1.15)], windows: [[1, 2], [3, 4]])
        XCTAssertEqual(partial.framesPerSecond, [1, 0])
    }
    func testInvalidTimingAndPausesCannotBecomePerformanceSamples() {
        let result = NativePresentationMetrics(samples: [sample(.nan, 1.2), sample(1.1, .infinity),
            sample(1.2, 1.1), sample(2.5, 2.6), sample(3.1, 3.15)],
            windows: [[1, 2], [2, 2], [.nan, 3], [3, 4]])
        XCTAssertEqual(result.samples.map(\.requestTime), [3.1])
        XCTAssertEqual(result.framesPerSecond, [0, 1])
    }
}

@MainActor final class PerformanceRegressionTests: XCTestCase {
    func pixels(_ image: CGImage) throws -> [UInt8] {
        let c = try ContentRasterizer.context(CanvasSize(width: image.width, height: image.height))
        c.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        return Array(UnsafeBufferPointer(start: c.data!.assumingMemoryBound(to: UInt8.self), count: c.bytesPerRow * image.height))
    }
    func fixture(_ pipeline: ImagePipeline) async throws -> (PhotoDocumentModel, [String: EmbeddedImage]) {
        let size = try CanvasSize(width: 240, height: 160), c = try ContentRasterizer.context(size)
        c.setFillColor(ContentRasterizer.color(.white)); c.fill(CGRect(x: 0, y: 0, width: 240, height: 160))
        c.setFillColor(ContentRasterizer.color(.black)); c.fill(CGRect(x: 10, y: 20, width: 60, height: 30))
        let asset = try await pipeline.prepare(.clipboard(InvestigationSharing.pngBytes(XCTUnwrap(c.makeImage()), ppi: 72), name: "Fixture"), budget: ImportBudget())
        var model = try PhotoDocumentModel(name: "Performance", canvas: size, ppi: 72)
        _ = try model.place(asset.descriptor, name: "Source", above: nil)
        _ = try model.insertContent(.text(ContentRasterizer.measured(TextContent(text: "Tiếng Việt", fontName: "Helvetica", fontSize: 22, color: .black))), name: "Text", transform: LayerGeometry.translation(x: 85, y: 25), above: model.layers.last?.id)
        _ = try model.appendPaint(PaintStroke(points: [.init(x: 40, y: 100), .init(x: 190, y: 105)], diameter: 18, hardness: 0.4, opacity: 0.6), selectedID: nil, source: nil, name: "Paint")
        return (model, [asset.descriptor.id: asset])
    }
    func testCachedRasterMatchesUncachedAcrossCropPerspectiveEditAndUndoSnapshots() async throws {
        let cached = ImagePipeline(), reference = ImagePipeline(usesRasterCache: false)
        let (original, assets) = try await fixture(cached)
        var edited = original; try edited.crop(to: .init(x: 8, y: 12, width: 220, height: 138))
        var warped = edited
        try warped.perspectiveCrop(PerspectiveQuad([.init(x: 4,y: 3),.init(x: 210,y: 5),.init(x: 212,y: 133),.init(x: 6,y: 130)]), output: edited.canvas)
        for model in [original, edited, warped, original] {
            let actual = try await cached.renderDocument(model: model, assets: assets)
            let expected = try await reference.renderDocument(model: model, assets: assets)
            XCTAssertEqual(try pixels(actual), try pixels(expected))
        }
        let bytes = await cached.derivedCacheBytes; XCTAssertLessThanOrEqual(bytes, 192 * 1024 * 1024)
        await cached.retainCache(for: []); let cleared = await cached.derivedCacheBytes; XCTAssertEqual(cleared, 0)
    }
    func testOCRRegionIsIdenticalToCroppingFullComposite() async throws {
        let p = ImagePipeline(); let (model, assets) = try await fixture(p)
        let region = EvidenceRegion(x: 7, y: 19, width: 133, height: 77)
        let whole = try await p.renderDocument(model: model, assets: assets)
        let expected = try XCTUnwrap(whole.cropping(to: CGRect(x: region.x, y: region.y, width: region.width, height: region.height)))
        let actual = try await p.renderRegion(model: model, assets: assets, region: region)
        XCTAssertEqual(try pixels(actual), try pixels(expected))
    }
    func testPreviewProfilesReduceInteractivePixelsAndKeepSettledOutputIdentical() async throws {
        let pipeline = ImagePipeline(); let (model, assets) = try await fixture(pipeline)
        var viewport = ViewportState(); viewport.resize(width: 1200, height: 800, backingScale: 2, canvas: model.canvas)
        var timings: [PreviewPreference: [Double]] = [.automatic: [], .smooth: []]
        var pixelCounts: [PreviewPreference: Int] = [:]
        let original = try await pipeline.render(model: model, assets: assets, viewport: viewport)
        for round in 0..<12 {
            for profile in (round % 2 == 0 ? [PreviewPreference.automatic, .smooth] : [.smooth, .automatic]) {
                let start = ProcessInfo.processInfo.systemUptime
                let image = try await pipeline.render(model: model, assets: assets, viewport: viewport, samplingScale: profile.samplingScale(backingScale: 2), lightweightClip: true)
                if round > 1 { timings[profile]!.append((ProcessInfo.processInfo.systemUptime - start) * 1000) }
                pixelCounts[profile] = image.width * image.height
            }
        }
        XCTAssertEqual(Double(pixelCounts[.smooth]!) / Double(pixelCounts[.automatic]!), 0.5625, accuracy: 0.001)
        let settled = try await pipeline.render(model: model, assets: assets, viewport: viewport)
        XCTAssertEqual(try pixels(settled), try pixels(original)); XCTAssertEqual(settled.width, 2400); XCTAssertEqual(settled.height, 1600)
        let medians = timings.mapValues { values in values.sorted()[values.count / 2] }
        print("SETTINGS_PREVIEW autoMedianMs=\(medians[.automatic]!) smoothMedianMs=\(medians[.smooth]!) autoPixels=\(pixelCounts[.automatic]!) smoothPixels=\(pixelCounts[.smooth]!)")
    }
    func testSharedRenderResourcesKeepConcurrentWorkersAndCacheClearsPixelCorrect() async throws {
        let p = ImagePipeline(), coordinator = DocumentCoordinator(localization: L10n(choice: .vietnamese), pipeline: p)
        let (model, assets) = try await fixture(p)
        let expected = try await p.renderDocument(model: model, assets: assets)
        let roi = EvidenceRegion(x: 7, y: 19, width: 133, height: 77)
        let cropped = try XCTUnwrap(expected.cropping(to: CGRect(x: roi.x, y: roi.y, width: roi.width, height: roi.height)))
        XCTAssertTrue(coordinator.utilityPipeline.renderResources === p.renderResources)
        XCTAssertTrue(coordinator.backgroundPipeline.renderResources === p.renderResources)
        for _ in 0..<8 {
            async let canvas = p.renderDocument(model: model, assets: assets)
            async let utility = coordinator.utilityPipeline.renderRegion(model: model, assets: assets, region: roi)
            async let background = coordinator.backgroundPipeline.renderDocument(model: model, assets: assets)
            async let clear: Void = coordinator.utilityPipeline.retainCache(for: [])
            let (a, b, c, _) = try await (canvas, utility, background, clear)
            XCTAssertEqual(try pixels(a), try pixels(expected))
            XCTAssertEqual(try pixels(b), try pixels(cropped))
            XCTAssertEqual(try pixels(c), try pixels(expected))
        }
    }
    func testCompletedStrokeMasksAreReusedAndLiveStrokeInvalidatesOnlyItself() throws {
        let size = try CanvasSize(width: 240, height: 160)
        var paint = PaintContent(size: size, strokes: (0..<12).map { PaintStroke(points: [.init(x: 20, y: Double(20 + $0*8))], diameter: 10, hardness: 0.2) })
        var cache = BoundedRasterCache<PaintMaskKey>(limit: 1024 * 1024)
        _ = try PaintRasterizer.image(paint, sources: [:], samplingScale: 1, maskCache: &cache)
        let before = cache.misses
        paint.strokes[11].points.append(.init(x: 35,y: 108))
        let image = try PaintRasterizer.image(paint, sources: [:], samplingScale: 1, maskCache: &cache)
        XCTAssertEqual(cache.misses - before, 1)
        let reference = try PaintRasterizer.image(paint, sources: [:])
        let context = CIContext()
        XCTAssertEqual(try pixels(XCTUnwrap(context.createCGImage(image, from: image.extent))), try pixels(XCTUnwrap(context.createCGImage(reference, from: reference.extent))))
    }
    func testLRUEvictionIsBoundedAndOversizedEntryDoesNotEvictUsefulImage() throws {
        let c = try ContentRasterizer.context(CanvasSize(width: 10, height: 10)), image = try XCTUnwrap(c.makeImage())
        var cache = BoundedRasterCache<Int>(limit: 800)
        cache.insert(image, for: 1); cache.insert(image, for: 2); _ = cache.image(for: 1); cache.insert(image, for: 3)
        XCTAssertNil(cache.image(for: 2)); XCTAssertNotNil(cache.image(for: 1)); XCTAssertEqual(cache.bytes, 800)
        let large = try ContentRasterizer.context(CanvasSize(width: 30,height: 30)).makeImage()!
        cache.insert(large, for: 4); XCTAssertNotNil(cache.image(for: 1)); XCTAssertLessThanOrEqual(cache.bytes, 800)
    }
    func testLatestQueueKeepsOneRunningAndNewestPendingAndPresentsIntermediateFrame() async throws {
        let entered = expectation(description: "Entered"), completed = expectation(description: "Final"), release = DispatchSemaphore(value: 0)
        var delivered: [Int] = []
        let queue = LatestWorkQueue<Int, Int>(operation: { input in
            if input == 0 { entered.fulfill(); await withCheckedContinuation { continuation in DispatchQueue.global().async { release.wait(); continuation.resume() } } }; return input
        }, completion: { _, result in
            if case .success(let input) = result { delivered.append(input); if input == 1000 { completed.fulfill() } }
        })
        queue.submit(0); await fulfillment(of: [entered], timeout: 3)
        for i in 1...1000 { queue.submit(i) }; release.signal()
        await fulfillment(of: [completed], timeout: 3)
        XCTAssertEqual(delivered, [0, 1000]); XCTAssertEqual(queue.replacedInputs, 999)
    }
    func testCancelledQueueCannotPublishAnOldEpochAndCanRestart() async throws {
        let entered = expectation(description: "Entered"), completed = expectation(description: "Restarted"), release = DispatchSemaphore(value: 0)
        var delivered: [Int] = []
        let queue = LatestWorkQueue<Int, Int>(operation: { input in
            if input == 1 { entered.fulfill(); await withCheckedContinuation { continuation in DispatchQueue.global().async { release.wait(); continuation.resume() } } }; return input
        }, completion: { _, result in if case .success(let input) = result { delivered.append(input); completed.fulfill() } })
        queue.submit(1); await fulfillment(of: [entered], timeout: 3); queue.cancel(); queue.submit(2); release.signal()
        await fulfillment(of: [completed], timeout: 3); XCTAssertEqual(delivered, [2])
    }
    func testPrivacyCacheReusesUnchangedRegionsAndNeverReusesAnotherSource() async throws {
        let p = ImagePipeline(); let (model, assets) = try await fixture(p), engine = PrivacyEngine()
        let image = try await p.renderDocument(model: model, assets: assets), a = EvidenceRegion(x: 10,y: 20,width: 60,height: 30)
        let first = try await engine.preview(image: image, modelSize: model.canvas, regions: [a], style: .blur, strength: 70)
        let before = await engine.previewPatchCount
        let second = try await engine.preview(image: image, modelSize: model.canvas, regions: [a], style: .blur, strength: 70)
        let after = await engine.previewPatchCount; XCTAssertEqual(after, before); XCTAssertEqual(try pixels(first), try pixels(second))
        let other = try ContentRasterizer.context(model.canvas).makeImage()!
        _ = try await engine.preview(image: other, modelSize: model.canvas, regions: [a], style: .blur, strength: 70)
        let final = await engine.previewPatchCount; XCTAssertEqual(final, after + 1)
    }
    func testSheetCaptionChangesReuseImagesButExportRemainsFullResolution() async throws {
        let p = ImagePipeline(); let (model, assets) = try await fixture(p)
        let image = try await p.renderDocument(model: model, assets: assets)
        var entries = [PhotoSheetEntry(name: "Fixture", pixels: model.canvas, data: try InvestigationSharing.pngBytes(image, ppi: 72))]
        let renderer = PhotoSheetPreviewRenderer(), settings = PhotoSheetSettings()
        _ = try await renderer.page(entries: entries, settings: settings, index: 0, language: "vi")
        let count = await renderer.decodeCount; entries[0].caption = "Chú thích được cập nhật"
        _ = try await renderer.page(entries: entries, settings: settings, index: 0, language: "vi")
        let updated = await renderer.decodeCount; XCTAssertEqual(count, updated)
        let export = try PhotoSheetEngine.page(entries: entries, settings: settings, index: 0, dpi: 300, language: "vi")
        XCTAssertEqual(export.width, 2480); XCTAssertEqual(export.height, 3508)
    }
    func testGPUTextureMatchesBitmapIncludingTransparencyAndViewportOrientation() async throws {
        let p = ImagePipeline(); let (model, assets) = try await fixture(p)
        var view = ViewportState(); view.resize(width: 300,height: 220,backingScale: 1,canvas: model.canvas); view.fit(model.canvas)
        let bitmap = try await p.render(model: model, assets: assets, viewport: view)
        let frame = try await p.renderTexture(model: model, assets: assets, viewport: view)
        let image = try XCTUnwrap(CIImage(mtlTexture: frame.texture, options: [.colorSpace: ContentRasterizer.srgb]))
        let readback = try XCTUnwrap(CIContext().createCGImage(image, from: image.extent, format: .RGBA8, colorSpace: ContentRasterizer.srgb))
        let a = try pixels(bitmap), b = try pixels(readback)
        XCTAssertEqual(a.count, b.count)
        XCTAssertLessThanOrEqual(zip(a,b).map { abs(Int($0)-Int($1)) }.max()!, 1)
    }
    func testValidatedAssetCannotBeForgedAndSaveStillRejectsUntrustedBytes() async throws {
        let p = ImagePipeline(); let (model, assets) = try await fixture(p)
        let asset = try XCTUnwrap(assets.values.first); XCTAssertTrue(asset.hasVerifiedDigest)
        let changed = EmbeddedImage(descriptor: asset.descriptor, data: Data("Forged".utf8), name: asset.name, ppi: asset.ppi, convertedToSDR: false)
        XCTAssertFalse(changed.hasVerifiedDigest)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".paxis")
        defer { try? FileManager.default.removeItem(at: url) }
        do { try await ProjectStore(pipeline: p).save(ProjectSnapshot(model: model, assets: [asset.descriptor.id: changed], stateID: UUID()), to: url); XCTFail("Forged source accepted") }
        catch { XCTAssertEqual(error as? ProjectError, .assetMismatch) }
        XCTAssertFalse(FileManager.default.fileExists(atPath: url.path))
    }
}
