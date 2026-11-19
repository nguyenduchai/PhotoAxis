import AppKit
import CoreImage
import XCTest
import PhotoAxisCore
@testable import PhotoAxis

/// Correctness guards for the 13/11/2026 render optimisations: soft dabs bounded to their
/// radius, viewport paint bake, and bounded ROI for scan curve / perspective kernels.
@MainActor final class RenderOptimizationTests: XCTestCase {
    func bytes(_ image: CGImage) throws -> [UInt8] { try PerformanceRegressionTests().pixels(image) }
    /// (maximum, mean) absolute 8-bit channel difference.
    func difference(_ a: CGImage, _ b: CGImage) throws -> (Int, Double) {
        let (maximum, mean, _) = try differenceStats(a, b); return (maximum, mean)
    }
    /// Adds the fraction of pixels whose largest channel difference exceeds 16.
    func differenceStats(_ a: CGImage, _ b: CGImage) throws -> (Int, Double, Double) {
        XCTAssertEqual(a.width, b.width); XCTAssertEqual(a.height, b.height)
        let x = try bytes(a), y = try bytes(b); var maximum = 0, total = 0, large = 0
        for i in stride(from: 0, to: min(x.count, y.count), by: 4) {
            var pixel = 0
            for c in 0..<4 { let d = abs(Int(x[i+c]) - Int(y[i+c])); pixel = max(pixel, d); total += d }
            maximum = max(maximum, pixel); if pixel > 16 { large += 1 }
        }
        return (maximum, Double(total) / Double(max(1, x.count)), Double(large) / Double(max(1, x.count / 4)))
    }
    func source(_ pipeline: ImagePipeline, size: CanvasSize) async throws -> EmbeddedImage {
        let c = try ContentRasterizer.context(size)
        for x in stride(from: 0, to: size.width, by: 16) {
            c.setFillColor(CGColor(red: Double(x) / Double(size.width), green: 0.6, blue: 0.3, alpha: 1))
            c.fill(CGRect(x: x, y: 0, width: 16, height: size.height))
        }
        return try await pipeline.prepare(.clipboard(ImageFiles.pngBytes(XCTUnwrap(c.makeImage()), ppi: 72), name: "Source"), budget: ImportBudget())
    }
    func strokes(_ size: CanvasSize, count: Int) -> [PaintStroke] {
        (0..<count).map { n in
            let y = 30 + Double(n * 37 % max(1, size.height - 60)), x = 20 + Double(n * 53 % max(1, size.width - 260))
            let kind: PaintStroke.Kind = n % 5 == 4 ? .erase : .brush
            return PaintStroke(kind: kind, points: (0..<12).map { Point2D(x: x + Double($0) * 18, y: y + 14 * sin(Double($0) / 2)) },
                               diameter: 10 + Double(n % 4) * 9, hardness: [1, 0.8, 0.4, 0][n % 4], opacity: [1, 0.7, 0.5][n % 3],
                               color: RGBAColor(red: Double(n % 3) / 2, green: 0.2, blue: 1 - Double(n % 3) / 2))
        }
    }
    func model(_ asset: EmbeddedImage, size: CanvasSize, strokes: [PaintStroke]) throws -> PhotoDocumentModel {
        var model = try PhotoDocumentModel(name: "Bake", canvas: size, ppi: 72)
        _ = try model.place(asset.descriptor, name: "Base", above: nil)
        _ = try model.insertContent(.paint(PaintContent(size: size, strokes: strokes)), name: "Paint", transform: .identity, above: model.layers.last?.id)
        return model
    }
    func viewport(_ size: CanvasSize, zoom: Double? = nil) -> ViewportState {
        var v = ViewportState(); v.resize(width: 900, height: 600, backingScale: 2, canvas: size); v.fit(size)
        if let zoom { v.setZoom(zoom) }
        return v
    }

    /// A soft dab must not touch pixels beyond its radius (it used to repaint the whole ROI).
    func testSoftDabStaysInsideItsRadius() throws {
        let size = try CanvasSize(width: 400, height: 120)
        let stroke = PaintStroke(points: [.init(x: 60, y: 60), .init(x: 340, y: 60)], diameter: 40, hardness: 0.3, opacity: 1, color: .black)
        let image = try PaintLiveTests().render(PaintContent(size: size, strokes: [stroke]))
        for x in [10, 200, 390] { XCTAssertEqual(try PaintLiveTests().pixel(image, x, 10)[3], 0, accuracy: 1.0 / 255) }
        XCTAssertGreaterThan(try PaintLiveTests().pixel(image, 200, 60)[3], 0.9)
        XCTAssertGreaterThan(try PaintLiveTests().pixel(image, 200, 75)[3], 0.05)
    }

    /// Display-only bake must match the exact live graph: at full bake scale within half-float
    /// noise; at a reduced power-of-two scale only thin-stroke resampling may differ (the live
    /// graph point-samples a full-resolution layer when zoomed out and can skip a 3 px stroke).
    func testViewportPaintBakeMatchesLiveGraph() async throws {
        for (size, zoom, maximumAllowed) in [(try CanvasSize(width: 480, height: 320), Optional<Double>.none, 32), (try CanvasSize(width: 1800, height: 1200), Optional(0.3), 96)] {
            let baked = ImagePipeline(), live = ImagePipeline(usesRasterCache: false)
            let asset = try await source(baked, size: size)
            let m = try model(asset, size: size, strokes: strokes(size, count: 24)), assets = [asset.descriptor.id: asset], v = viewport(size, zoom: zoom)
            let a = try await baked.render(model: m, assets: assets, viewport: v), b = try await live.render(model: m, assets: assets, viewport: v)
            let (maximum, mean, large) = try differenceStats(a, b)
            XCTAssertLessThan(mean, 0.3, "mean diff at \(size.width)x\(size.height)"); XCTAssertLessThanOrEqual(maximum, maximumAllowed)
            XCTAssertLessThan(large, 0.001, "pixels differing by more than 16 at \(size.width)x\(size.height)")
            let misses = await baked.bakedPaintMisses; XCTAssertGreaterThan(misses, 0, "bake path was not exercised")
            // Exports never use the bake.
            let exportA = try await baked.renderDocument(model: m, assets: assets), exportB = try await live.renderDocument(model: m, assets: assets)
            XCTAssertEqual(try bytes(exportA), try bytes(exportB))
        }
    }

    /// Zoomed in on a canvas too large for a whole-layer bake, only the visible part (plus a
    /// snapped margin) is baked; the frame still matches the exact live graph.
    func testRegionBakeAtFullZoomMatchesLiveGraph() async throws {
        let size = try CanvasSize(width: 4000, height: 3000)
        let baked = ImagePipeline(), live = ImagePipeline(usesRasterCache: false)
        let asset = try await source(baked, size: size)
        let m = try model(asset, size: size, strokes: strokes(size, count: 40)), assets = [asset.descriptor.id: asset]
        var v = viewport(size, zoom: 1); v.pan(x: -300, y: -200)
        let a = try await baked.render(model: m, assets: assets, viewport: v), b = try await live.render(model: m, assets: assets, viewport: v)
        let (maximum, mean, large) = try differenceStats(a, b)
        XCTAssertLessThan(mean, 0.3); XCTAssertLessThanOrEqual(maximum, 32); XCTAssertLessThan(large, 0.001)
        let misses = await baked.bakedPaintMisses; XCTAssertGreaterThan(misses, 0, "region bake path was not exercised")
        let canvas = CGRect(x: 0, y: 0, width: 4000, height: 3000)
        let region = try XCTUnwrap(ImagePipeline.bakeRegion(visible: CGRect(x: 300, y: 260, width: 1800, height: 1200), canvas: canvas, scale: 1, limit: 48 * 1024 * 1024))
        XCTAssertTrue(region.contains(CGRect(x: 300, y: 260, width: 1800, height: 1200)))
        XCTAssertEqual(region.minX.truncatingRemainder(dividingBy: 256), 0); XCTAssertEqual(region.minY.truncatingRemainder(dividingBy: 256), 0)
        XCTAssertTrue(canvas.contains(region))
        XCTAssertNil(ImagePipeline.bakeRegion(visible: canvas, canvas: canvas, scale: 1, limit: 48 * 1024 * 1024), "a whole 12 MP canvas exceeds the bake budget")
    }

    /// Reusing the bake of N strokes for N+1 must give the same frame as baking N+1 fresh.
    func testIncrementalBakeMatchesFreshBake() async throws {
        let size = try CanvasSize(width: 900, height: 600), all = strokes(size, count: 30)
        let incremental = ImagePipeline(), fresh = ImagePipeline()
        let asset = try await source(incremental, size: size), assets = [asset.descriptor.id: asset], v = viewport(size)
        for n in 26...30 { _ = try await incremental.render(model: model(asset, size: size, strokes: Array(all.prefix(n))), assets: assets, viewport: v) }
        let final = try model(asset, size: size, strokes: all)
        let a = try await incremental.render(model: final, assets: assets, viewport: v), b = try await fresh.render(model: final, assets: assets, viewport: v)
        let (maximum, mean) = try difference(a, b)
        XCTAssertLessThanOrEqual(maximum, 2); XCTAssertLessThan(mean, 0.05)
        let cache = await incremental.derivedCacheBytes; XCTAssertLessThanOrEqual(cache, 192 * 1024 * 1024)
        await incremental.retainCache(for: []); let cleared = await incremental.derivedCacheBytes; XCTAssertEqual(cleared, 0)
    }

    /// Incremental dab generation must reproduce `PaintStroke.samples()` exactly.
    func testIncrementalSamplesConcatenateToFullSamples() {
        let stroke = PaintStroke(points: [.init(x: 3, y: 4), .init(x: 90, y: 17.5), .init(x: 91, y: 17.5), .init(x: 10, y: 80), .init(x: 10, y: 80)], diameter: 13)
        for split in 1..<stroke.points.count {
            var prefix = stroke; prefix.points = Array(stroke.points.prefix(split))
            let combined = PaintRasterizer.samples(prefix, from: 0) + PaintRasterizer.samples(stroke, from: split - 1, includingFirst: false)
            XCTAssertEqual(combined, stroke.samples(), "split \(split)")
        }
        XCTAssertEqual(PaintRasterizer.samples(stroke, from: 0), stroke.samples())
    }

    /// A stroke grown point by point through viewport renders (interactive and settle) must
    /// look like the exact live graph of the final stroke, and must reuse its bitmap.
    func testGrowingStrokeMatchesFullRaster() async throws {
        let size = try CanvasSize(width: 1200, height: 800)
        let growing = ImagePipeline(), live = ImagePipeline(usesRasterCache: false)
        let asset = try await source(growing, size: size), assets = [asset.descriptor.id: asset], v = viewport(size, zoom: 0.5)
        let points = (0..<160).map { Point2D(x: 100 + Double($0) * 6, y: 400 + 160 * sin(Double($0) / 14)) }
        for hardness in [1.0, 0.35] {
            var final: PhotoDocumentModel?
            for n in stride(from: 2, through: points.count, by: 3) {
                let stroke = PaintStroke(points: Array(points.prefix(n)), diameter: 24, hardness: hardness, opacity: 0.8, color: .black)
                let m = try model(asset, size: size, strokes: [stroke]); final = m
                _ = try await growing.render(model: m, assets: assets, viewport: v, samplingScale: 0.5, lightweightClip: true)
                if n % 30 == 2 { _ = try await growing.render(model: m, assets: assets, viewport: v) }
            }
            let m = try XCTUnwrap(final)
            for interactive in [true, false] {
                let a = try await growing.render(model: m, assets: assets, viewport: v, samplingScale: interactive ? 0.5 : 1, lightweightClip: interactive)
                let b = try await live.render(model: m, assets: assets, viewport: v, samplingScale: interactive ? 0.5 : 1, lightweightClip: interactive)
                let (maximum, mean, large) = try differenceStats(a, b)
                XCTAssertLessThan(mean, 0.2, "hardness \(hardness) interactive \(interactive)"); XCTAssertLessThan(large, 0.001)
                XCTAssertLessThanOrEqual(maximum, interactive ? 64 : 8, "hardness \(hardness) interactive \(interactive)")
            }
        }
        let draws = await growing.growingStrokeDraws
        XCTAssertGreaterThan(draws.incremental, draws.full * 4, "growing bitmap was not reused: \(draws)")
    }

    /// Every destination point in a tile must sample inside the ROI returned for that tile.
    func testPerspectiveROIContainsAllSampledPoints() throws {
        let source = CGRect(x: 0, y: 0, width: 800, height: 600)
        let matrices: [[Double]] = [[1, 0, 0, 0, 1, 0, 0, 0, 1], [0.9, 0.12, -20, -0.05, 1.1, 15, 0.0004, -0.0002, 1],
                                    [1.2, -0.3, 40, 0.2, 0.8, -10, -0.0006, 0.0005, 1.1]]
        for m in matrices {
            for tile in [CGRect(x: 0, y: 0, width: 128, height: 128), CGRect(x: 300, y: 200, width: 200, height: 90), CGRect(x: 700, y: 500, width: 100, height: 100)] {
                let roi = ImagePipeline.perspectiveROI(tile, m: m, outputHeight: 600, inputHeight: 600, source: source)
                for i in 0...8 { for j in 0...8 {
                    let dx = tile.minX + tile.width * Double(i) / 8, dy = tile.minY + tile.height * Double(j) / 8
                    let px = dx, py = 600 - dy, w = m[6]*px + m[7]*py + m[8]
                    let sx = (m[0]*px + m[1]*py + m[2]) / w, sy = 600 - (m[3]*px + m[4]*py + m[5]) / w
                    guard source.contains(CGPoint(x: sx, y: sy)) else { continue }
                    XCTAssertTrue(roi.insetBy(dx: -0.001, dy: -0.001).contains(CGPoint(x: sx, y: sy)), "\(m) \(tile) (\(sx),\(sy)) outside \(roi)")
                } }
            }
        }
        // A pole inside the tile falls back to the whole source.
        let pole: [Double] = [1, 0, 0, 0, 1, 0, 0.01, 0, -1]
        XCTAssertEqual(ImagePipeline.perspectiveROI(CGRect(x: 50, y: 0, width: 100, height: 100), m: pole, outputHeight: 600, inputHeight: 600, source: source), source)
    }

    /// A bounded curve ROI must not change any rendered pixel: a region render (ROI-limited)
    /// equals the same region cropped from the full document render.
    func testScanCurveRegionMatchesFullRender() async throws {
        let p = ImagePipeline(), size = try CanvasSize(width: 640, height: 480)
        let asset = try await source(p, size: size)
        var m = try PhotoDocumentModel(name: "Curve", canvas: size, ppi: 72)
        let id = try m.place(asset.descriptor, name: "Page", above: nil)
        var scan = ScanSettings(); scan.curveX = 0.4; scan.curveY = -0.25
        try m.setScan(id, scan)
        let assets = [asset.descriptor.id: asset]
        let whole = try await p.renderDocument(model: m, assets: assets)
        for region in [EvidenceRegion(x: 0, y: 0, width: 120, height: 90), EvidenceRegion(x: 250, y: 180, width: 140, height: 120), EvidenceRegion(x: 520, y: 380, width: 120, height: 100)] {
            let expected = try XCTUnwrap(whole.cropping(to: CGRect(x: region.x, y: region.y, width: region.width, height: region.height)))
            let actual = try await p.renderRegion(model: m, assets: assets, region: region)
            let (maximum, _) = try difference(actual, expected)
            XCTAssertLessThanOrEqual(maximum, 1, "region \(region)")
        }
    }
}
