import AppKit
import ImageIO
import UniformTypeIdentifiers
import XCTest
import PhotoAxisCore
@testable import PhotoAxis

/// Same fixtures and Release measurement harness before/after opening changes.
/// Reports worker/tab-ready time, never claims desktop presentation or cold-disk time.
@MainActor final class OpenFileBenchmarkTests: XCTestCase {
    private var root: URL {
        (0..<5).reduce(Bundle.main.bundleURL) { value,_ in value.deletingLastPathComponent() }
            .appendingPathComponent("open-file-20261012/measurements")
    }
    private func now() -> Double { ProcessInfo.processInfo.systemUptime }
    private func stats(_ samples: [Double]) -> [String: Any] {
        let sorted = samples.sorted()
        return ["samplesSeconds":samples,"medianSeconds":sorted[sorted.count/2],"maximumSeconds":sorted.last!]
    }
    private func noisyPNG() throws -> URL {
        let url = root.appendingPathComponent("noise-24MP.png")
        if FileManager.default.fileExists(atPath:url.path) { return url }
        try autoreleasepool {
            let context = try ContentRasterizer.context(CanvasSize(width:6000,height:4000))
            let bytes = context.data!.assumingMemoryBound(to:UInt8.self)
            var state: UInt64 = 12345
            for y in 0..<4000 { for x in 0..<6000 {
                state = state &* 6364136223846793005 &+ 1442695040888963407
                let i = y*context.bytesPerRow+x*4
                bytes[i] = UInt8((state>>32)&255); bytes[i+1] = UInt8((state>>40)&255)
                bytes[i+2] = UInt8((state>>48)&255); bytes[i+3] = 255
            } }
            let data = NSMutableData(), destination = try XCTUnwrap(CGImageDestinationCreateWithData(data,UTType.png.identifier as CFString,1,nil))
            CGImageDestinationAddImage(destination,try XCTUnwrap(context.makeImage()),nil)
            XCTAssertTrue(CGImageDestinationFinalize(destination));try (data as Data).write(to:url)
        }
        return url
    }
    private func heavyProject() throws -> URL {
        let url = root.appendingPathComponent("paint-131072-points.paxis")
        if FileManager.default.fileExists(atPath:url.path) { return url }
        let size = try CanvasSize(width:512,height:512)
        var model = try PhotoDocumentModel(name:"Kiểm mở dự án",canvas:size,ppi:144)
        let points = (0..<4096).map { Point2D(x:128+Double($0%256)/256,y:128+Double($0/256)/16) }
        let strokes = (0..<8).map { _ in PaintStroke(points:points,diameter:1) }
        for index in 0..<4 {
            _ = try model.insertContent(.paint(PaintContent(size:size,strokes:strokes)),name:"Cọ \(index)",transform:.identity,above:nil)
        }
        let c = try ContentRasterizer.context(size), preview = NSMutableData()
        let destination = try XCTUnwrap(CGImageDestinationCreateWithData(preview,UTType.png.identifier as CFString,1,nil))
        CGImageDestinationAddImage(destination,try XCTUnwrap(c.makeImage()),nil);XCTAssertTrue(CGImageDestinationFinalize(destination))
        var archive = Data();try BoundedZIP.write([("document.json",try ProjectSchema(model).encoded()),("preview.png",preview as Data)]) { archive.append($0) }
        try archive.write(to:url);return url
    }
    func testMeasureOpenWorkersRepeatedImportAndProject() async throws {
        guard ProcessInfo.processInfo.environment["PHOTOAXIS_BENCHMARK"] == "1" else { throw XCTSkip("Opt-in Release open-file measurement") }
        try FileManager.default.createDirectory(at:root,withIntermediateDirectories:true)
        let jpeg = try BenchmarkTests().jpeg(CanvasSize(width:6000,height:4000),seed:0)
        let png = try noisyPNG(), project = try heavyProject()
        var measurements: [String: Any] = [:]
        for (name,url) in [("jpeg24MP",jpeg),("noisyPNG24MP",png)] {
            let resources = ImageRenderResources()
            let warm = ImagePipeline(renderResources:resources);_ = try await warm.prepare(.file(url),budget:ImportBudget());await warm.retainCache(for:[])
            var prepareTimes:[Double] = [], usableTimes:[Double] = [], repeatedTimes:[Double] = []
            for _ in 0..<5 {
                let p = ImagePipeline(renderResources:resources), start = now()
                let asset = try await p.prepare(.file(url),budget:ImportBudget());prepareTimes.append(now()-start)
                var model = try PhotoDocumentModel(name:"Open benchmark",canvas:asset.descriptor.size,ppi:asset.ppi)
                _ = try model.place(asset.descriptor,name:asset.name,above:nil)
                var viewport = ViewportState();viewport.resize(width:1000,height:680,backingScale:2,canvas:model.canvas);viewport.fit(model.canvas)
                let frame = try await p.render(model:model,assets:[asset.descriptor.id:asset],viewport:viewport)
                XCTAssertEqual(frame.width,2000);usableTimes.append(now()-start)
                let repeatStart = now(), repeated = try await p.prepare(.file(url),budget:ImportBudget(knownSources:[asset.descriptor.id]))
                repeatedTimes.append(now()-repeatStart);XCTAssertEqual(repeated.descriptor,asset.descriptor);XCTAssertEqual(repeated.data,asset.data)
                await p.retainCache(for:[])
            }
            measurements[name] = ["prepare":stats(prepareTimes),"throughUsableViewportBitmap":stats(usableTimes),"repeatedSameSource":stats(repeatedTimes),"encodedBytes":try Data(contentsOf:url).count,"fixtureSHA256":ImagePipeline.digest(try Data(contentsOf:url))]
        }
        let p = ImagePipeline(), store = ProjectStore(pipeline:p);_ = try await store.open(project)
        var projectTimes:[Double] = []
        for _ in 0..<5 {
            let start = now(), snapshot = try await store.open(project);projectTimes.append(now()-start)
            let count = snapshot.model.layers.reduce(0) { total,layer in
                if case .paint(let paint) = layer.content { return total+paint.strokes.reduce(0) { $0+$1.points.count } };return total
            }
            XCTAssertEqual(count,131072)
        }
        measurements["project131072Points"] = ["validatedProjectOpen":stats(projectTimes),"encodedBytes":try Data(contentsOf:project).count,"fixtureSHA256":ImagePipeline.digest(try Data(contentsOf:project))]
        var ready:[Double] = [], callbacks:[Int] = []
        for round in 0..<5 {
            let c = DocumentCoordinator(localization:L10n(choice:.vietnamese),recoveryRoot:root.appendingPathComponent("recovery-\(round)"))
            var count = 0;c.changed = { count += 1 };let start = now();c.startImport([.file(jpeg)],into:nil)
            while c.isImporting { try await Task.sleep(for:.milliseconds(1)) }
            ready.append(now()-start);callbacks.append(count);XCTAssertEqual(c.documents.count,1);XCTAssertFalse(c.active!.isDocumentEdited)
            c.remove(c.activeID!)
        }
        measurements["coordinatorJPEG24MP"] = ["tabReadyExcludingDesktopPresentation":stats(ready),"workspaceChangedCallbacks":callbacks]
        measurements["scope"] = "Release arm64; 5 measured runs, warm filesystem/GPU after warm-up; same immutable synthetic fixtures. No file-dialog latency, physical presentation, cold-disk or target-machine qualification."
        try JSONSerialization.data(withJSONObject:measurements,options:[.prettyPrinted,.sortedKeys]).write(to:root.appendingPathComponent("open-results.json"))
        print("OPEN_FILE_BENCHMARK \(root.appendingPathComponent("open-results.json").path)")
    }
}
