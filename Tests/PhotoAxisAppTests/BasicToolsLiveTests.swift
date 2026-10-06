import AppKit
import CoreImage
import ImageIO
import XCTest
import PhotoAxisCore
@testable import PhotoAxis

@MainActor final class BasicToolsLiveTests: XCTestCase {
    func testEraserOpacitySelectionAndUntouchedOutsidePixels() throws {
        let size = try CanvasSize(width:120,height:100), helpers = PaintLiveTests()
        let paint = PaintStroke(points:[.init(x:20,y:50),.init(x:100,y:50)],diameter:50,color:.white)
        let selection = PixelSelection(kind:.rectangle,x:50,y:30,width:30,height:40)
        let erase = PaintStroke(kind:.erase,points:[.init(x:20,y:50),.init(x:100,y:50)],diameter:40,opacity:0.5,selection:selection)
        let before = try helpers.render(PaintContent(size:size,strokes:[paint]))
        let after = try helpers.render(PaintContent(size:size,strokes:[paint,erase]))
        XCTAssertEqual(try helpers.pixel(after,60,50)[3],0.5,accuracy:1.0/255)
        for (x,y) in [(35,50),(90,50),(60,27),(60,73),(5,5)] {
            XCTAssertEqual(try helpers.pixel(before,x,y),try helpers.pixel(after,x,y))
        }
        let ellipse = PixelSelection(kind:.ellipse,x:40,y:30,width:40,height:40)
        var clipped = erase; clipped.opacity = 1; clipped.selection = ellipse; clipped.diameter = 90
        let oval = try helpers.render(PaintContent(size:size,strokes:[paint,clipped]))
        XCTAssertEqual(try helpers.pixel(oval,60,50)[3],0); XCTAssertGreaterThan(try helpers.pixel(oval,42,32)[3],0.99)
    }
    func testBrushSelectionPersistsAfterDeselectSaveRecoveryAndUndoErase() async throws {
        let (d,p) = try await PaintLiveTests().fixture(), bytes = d.assets.mapValues(\.data)
        let original = d.model
        d.pixelSelection = PixelSelection(kind:.ellipse,x:40,y:40,width:60,height:60)
        d.activeTool = .brush; d.brushSettings.diameter = 140; d.brushSettings.hardness = 1; d.foreground = .white
        try d.startPaint(at:.init(x:70,y:70)); d.finishPaint(); d.pixelSelection = nil
        let painted = d.model
        d.activeTool = .eraser; d.brushSettings.diameter = 20
        try d.startPaint(at:.init(x:70,y:70)); try d.extendPaint(to:.init(x:75,y:70)); d.finishPaint()
        XCTAssertEqual(d.history.entries.count,2); XCTAssertEqual(d.history.entries.last?.command,.eraser)
        let erased = d.model; d.undoManager?.undo(); XCTAssertEqual(d.model,painted); d.undoManager?.redo(); XCTAssertEqual(d.model,erased)
        XCTAssertEqual(d.assets.mapValues(\.data),bytes)
        let root = try PaintLiveTests().root(), store = ProjectStore(pipeline:p), url = root.appendingPathComponent("Tools.paxis")
        try await store.save(d.snapshot(),to:url); let opened = try await store.open(url)
        XCTAssertEqual(opened.model,erased); XCTAssertEqual(opened.assets.mapValues(\.data),bytes)
        let before = try await p.renderDocument(model:d.model,assets:d.assets), after = try await p.renderDocument(model:opened.model,assets:opened.assets)
        XCTAssertEqual(before.dataProvider?.data as Data?,after.dataProvider?.data as Data?)
        let recovery = RecoveryStore(root:root.appendingPathComponent("recovery"),pipeline:p)
        _ = try await recovery.write(d.snapshot()); let entries = try await recovery.list()
        let recovered = try await recovery.open(XCTUnwrap(entries.first)); XCTAssertEqual(recovered.model,erased)
        d.undoManager?.undo(); d.undoManager?.undo(); XCTAssertEqual(d.model,original)
    }
    func testLevelsEncodedSRGBOracleBypassAndAlpha() async throws {
        let helpers = ImageAdjustmentTests(), (d,p) = try await helpers.fixture("alpha-edges.png"), id = d.selectedLayerID!
        let original = try await p.renderDocument(model:d.model,assets:d.assets)
        var settings = ImageAdjustments(); settings.blackPoint = 30; settings.whitePoint = 220; settings.gamma = 1.4
        try d.applyAdjustments(settings)
        let adjusted = try await p.renderDocument(model:d.model,assets:d.assets)
        var checked = 0
        for y in stride(from:5,to:480,by:23) { for x in stride(from:5,to:640,by:23) {
            let a = try helpers.rgba(original,x,y), b = try helpers.rgba(adjusted,x,y)
            XCTAssertEqual(a[3],b[3],accuracy:1.0/255)
            if a[3] > 0.95 { for c in 0..<3 {
                let value = pow(min(1,max(0,(a[c]*255-30)/190)),1/1.4)
                XCTAssertEqual(b[c],value,accuracy:3.0/255)
            }; checked += 1 }
        } }; XCTAssertGreaterThan(checked,50)
        try d.setAdjustmentsEnabled(false)
        let bypass = try await p.renderDocument(model:d.model,assets:d.assets)
        XCTAssertEqual(bypass.dataProvider?.data as Data?,original.dataProvider?.data as Data?)
        d.selectLayer(id); try d.previewAdjustment(.gamma,value:2); XCTAssertTrue(d.hasAdjustmentSession); d.cancelSession()
        XCTAssertEqual(d.model.layer(id)?.adjustments.gamma,1.4)
    }
    func testPresetPersistenceFilteringCopyApplyUndoAndLock() async throws {
        let suite = "Tools-"+UUID().uuidString, defaults = UserDefaults(suiteName:suite)!
        defer { defaults.removePersistentDomain(forName:suite) }
        let prefs = WorkspacePreferences(defaults:defaults); var a = ImageAdjustments(); a.gamma = 1.7; a.blackPoint = 20
        prefs.adjustmentPresets = [.init(name:"Scan sáng",settings:a)]; prefs.copiedAdjustments = a
        let reopened = WorkspacePreferences(defaults:defaults)
        XCTAssertEqual(reopened.adjustmentPresets.first?.settings,a); XCTAssertEqual(reopened.copiedAdjustments,a)
        let (d,_) = try await PaintLiveTests().fixture(), before = d.model
        try d.applyAdjustments(XCTUnwrap(reopened.copiedAdjustments)); XCTAssertEqual(d.history.entries.count,1)
        d.undoManager?.undo(); XCTAssertEqual(d.model,before); d.undoManager?.redo()
        let id = d.selectedLayerID!; try d.perform(.lock) { try $0.setLock(id,true) }
        XCTAssertThrowsError(try d.applyAdjustments(a))
        prefs.rememberColor(.white); prefs.rememberColor(.black); prefs.rememberColor(.white)
        XCTAssertEqual(prefs.recentColors,[.white,.black])
        defaults.set(Data("[{\"name\":\"Bad\",\"settings\":{\"gamma\":0}}]".utf8),forKey:"adjustment.presets.v1")
        XCTAssertTrue(reopened.adjustmentPresets.isEmpty)
    }
    func testHistogramBoundsAndAverageEyedropper() async throws {
        let (d,p) = try await PaintLiveTests().fixture(), asset = try XCTUnwrap(d.assets.values.first)
        let bins = try await p.sourceHistogram(asset); XCTAssertEqual(bins.count,256); XCTAssertGreaterThan(bins.reduce(0,+),1000); XCTAssertLessThanOrEqual(bins.reduce(0,+),512*512)
        for size in [1,3,5] {
            let sample = try await p.sample(model:d.model,assets:d.assets,point:.init(x:100,y:100),sampleSize:size)
            var expected = [Double](repeating:0,count:4)
            for y in (100-size/2)...(100+size/2) { for x in (100-size/2)...(100+size/2) {
                let color = try await p.sample(model:d.model,assets:d.assets,point:.init(x:Double(x),y:Double(y)))
                for (i,value) in [color.red*color.alpha,color.green*color.alpha,color.blue*color.alpha,color.alpha].enumerated() { expected[i] += value }
            } }
            XCTAssertEqual(sample.red,expected[0]/expected[3],accuracy:1.0/255); XCTAssertEqual(sample.alpha,expected[3]/Double(size*size),accuracy:1.0/255)
        }
        _ = try await p.sample(model:d.model,assets:d.assets,point:.init(x:0,y:0),sampleSize:5)
        do { _ = try await p.sample(model:d.model,assets:d.assets,point:.init(x:0,y:0),sampleSize:7); XCTFail("Unbounded sample") } catch {}
    }
    func testQuickExportControllerPrintMetadataAndDimensions() async throws {
        let (d,p) = try await PaintLiveTests().fixture(), sheet = ExportController(snapshot:d.snapshot(),pipeline:p,localization:L10n(choice:.vietnamese))
        sheet.usePreset(.webJPEG); let web = try sheet.validated(); XCTAssertEqual(web.quality,85); XCTAssertEqual(web.format,.jpeg)
        sheet.usePreset(.printPNG); let print = try sheet.validated(); XCTAssertEqual(print.size,d.model.canvas); XCTAssertEqual(print.ppi,300)
        let url = try PaintLiveTests().root().appendingPathComponent("print.png")
        try await ExportStore(pipeline:p).write(d.snapshot(),options:print,to:url)
        let source = try XCTUnwrap(CGImageSourceCreateWithURL(url as CFURL,nil)), props = try XCTUnwrap(CGImageSourceCopyPropertiesAtIndex(source,0,nil) as? [String:Any])
        XCTAssertEqual(props[kCGImagePropertyPixelWidth as String] as? Int,d.model.canvas.width)
        XCTAssertEqual(props[kCGImagePropertyDPIWidth as String] as? Double ?? 0,300,accuracy:0.1)
        sheet.cancel()
    }
}
