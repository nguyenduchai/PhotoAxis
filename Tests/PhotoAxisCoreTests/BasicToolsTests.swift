import XCTest
@testable import PhotoAxisCore

final class BasicToolsTests: XCTestCase {
    let size = try! CanvasSize(width:640,height:480)
    func testLevelsBackwardDecodeValidationAndSchemaFive() throws {
        let legacy = Data("{\"enabled\":true,\"exposure\":0,\"brightness\":0,\"contrast\":0,\"saturation\":0}".utf8)
        XCTAssertEqual(try JSONDecoder().decode(ImageAdjustments.self,from:legacy),ImageAdjustments())
        var m = try PhotoDocumentModel(name:"Levels",canvas:size,ppi:72)
        let id = try m.place(.init(id:String(repeating:"a",count:64),size:size),name:"Ảnh",above:nil)
        XCTAssertEqual(ProjectSchema(m).formatVersion,1)
        var a = ImageAdjustments(); a.blackPoint = 25; a.gamma = 1.3; a.whitePoint = 230
        try m.setAdjustments(id,a); let schema = ProjectSchema(m)
        XCTAssertEqual(schema.formatVersion,5); XCTAssertEqual(try ProjectSchema.decode(schema.encoded()).model(),m)
        var old = schema; old.formatVersion = 4; XCTAssertThrowsError(try old.model())
        for value in [25.0,0,Double.nan] {
            var bad = a; bad.whitePoint = value; let before = m
            XCTAssertThrowsError(try m.setAdjustments(id,bad)); XCTAssertEqual(m,before)
        }
    }
    func testSelectionGeometryBoundsAndSchemaProtection() throws {
        let s = PixelSelection(kind:.ellipse,x:20,y:40,width:100,height:80); try s.validate(in:size)
        XCTAssertTrue(s.contains(.init(x:70,y:80))); XCTAssertFalse(s.contains(.init(x:21,y:41)))
        XCTAssertFalse(s.contains(.init(x:200,y:80)))
        var bad = s; bad.width = .infinity; XCTAssertThrowsError(try bad.validate(in:size))
        bad = s; bad.x = 620; XCTAssertThrowsError(try bad.validate(in:size))
        var m = try PhotoDocumentModel(name:"Selection",canvas:size,ppi:72)
        let stroke = PaintStroke(points:[.init(x:50,y:50)],diameter:100,selection:s)
        _ = try m.appendPaint(stroke,selectedID:nil,source:nil,name:"Vẽ")
        let schema = ProjectSchema(m); XCTAssertEqual(schema.formatVersion,5)
        XCTAssertEqual(try ProjectSchema.decode(schema.encoded()).model(),m)
        var old = schema; old.formatVersion = 4; XCTAssertThrowsError(try old.model())
    }
    func testEraseCannotCreateLayerOrEditLockedHiddenTransformedImage() throws {
        var m = try PhotoDocumentModel(name:"Erase",canvas:size,ppi:72)
        let erase = PaintStroke(kind:.erase,points:[.init(x:40,y:50)],diameter:30)
        let empty = m; XCTAssertThrowsError(try m.appendPaint(erase,selectedID:nil,source:nil,name:"Erase")); XCTAssertEqual(m,empty)
        let id = try m.appendPaint(PaintStroke(points:erase.points,diameter:40),selectedID:nil,source:nil,name:"Paint")
        let before = m; _ = try m.appendPaint(erase,selectedID:id,source:nil,name:"Erase")
        XCTAssertEqual(m.layers.count,1); XCTAssertEqual(ProjectSchema(m).formatVersion,5)
        m = before; try m.setLock(id,true); let locked = m
        XCTAssertThrowsError(try m.appendPaint(erase,selectedID:id,source:nil,name:"Erase")); XCTAssertEqual(m,locked)
        m = before; try m.setVisibility(id,false); XCTAssertThrowsError(try m.appendPaint(erase,selectedID:id,source:nil,name:"Erase"))
        m = before; try m.setTransform(id,LayerGeometry.translation(x:10,y:0)); let shifted = m
        XCTAssertThrowsError(try m.appendPaint(erase,selectedID:id,source:nil,name:"Erase")); XCTAssertEqual(m,shifted)
    }
    func testGuidesSnapNearestEdgeCenterAndIgnoreBeyondTolerance() throws {
        let b = LayerBounds(x:25,y:45,width:100,height:80)
        let snap = GuideSnap.translation(bounds:b,canvas:size,dx:-22,dy:157,tolerance:6)
        XCTAssertEqual(snap.dx,-25); XCTAssertEqual(snap.vertical,0)
        XCTAssertEqual(snap.dy,155); XCTAssertEqual(snap.horizontal,240)
        let free = GuideSnap.translation(bounds:b,canvas:size,dx:20,dy:20,tolerance:1)
        XCTAssertEqual(free.dx,20); XCTAssertNil(free.vertical); XCTAssertNil(free.horizontal)
    }
    func testQuickExportDoesNotUpscaleAndPrintKeepsPixels() throws {
        let large = try CanvasSize(width:6000,height:4000)
        let web = try QuickExportPreset.webJPEG.options(canvas:large,ppi:96)
        XCTAssertEqual(web.size.width,2048); XCTAssertEqual(web.size.height,1365); XCTAssertEqual(web.format,.jpeg); XCTAssertEqual(web.quality,85); XCTAssertFalse(web.transparency)
        XCTAssertEqual(try QuickExportPreset.webJPEG.options(canvas:size,ppi:72).size,size)
        let print = try QuickExportPreset.printPNG.options(canvas:large,ppi:72)
        XCTAssertEqual(print.size,large); XCTAssertEqual(print.ppi,300); XCTAssertEqual(print.format,.png)
        XCTAssertEqual(try QuickExportPreset.originalPNG.options(canvas:size,ppi:144).ppi,144)
    }
}
