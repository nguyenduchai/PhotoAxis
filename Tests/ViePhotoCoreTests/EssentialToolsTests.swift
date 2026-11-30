import XCTest
@testable import ViePhotoCore

final class EssentialToolsTests:XCTestCase {
    let size=try! CanvasSize(width:640,height:480)
    func model() throws -> (PhotoDocumentModel,UUID) {
        var m=try PhotoDocumentModel(name:"Thiết yếu",canvas:size,ppi:300)
        let id=try m.place(.init(id:String(repeating:"a",count:64),size:size),name:"Ảnh",above:nil);return(m,id)
    }
    func triangle() throws -> PixelSelection { try .polygon([.init(x:20,y:20),.init(x:160,y:20),.init(x:20,y:160)]) }
    func testPolygonAddSubtractInvertAndBoundedFeather() throws {
        var s=try triangle();try s.validate(in:size)
        XCTAssertTrue(s.contains(.init(x:40,y:40)));XCTAssertFalse(s.contains(.init(x:140,y:140)))
        try s.combine(.init(kind:.rectangle,x:200,y:20,width:30,height:30),operation:.add)
        try s.combine(.init(kind:.ellipse,x:30,y:30,width:30,height:30),operation:.subtract)
        XCTAssertFalse(s.contains(.init(x:45,y:45)));XCTAssertTrue(s.contains(.init(x:210,y:30)))
        s.inverted=true;XCTAssertTrue(s.contains(.init(x:45,y:45)));XCTAssertFalse(s.contains(.init(x:210,y:30)))
        try s.combine(.init(kind:.rectangle,x:205,y:25,width:10,height:10),operation:.add)
        XCTAssertTrue(s.contains(.init(x:210,y:30)))
        s.feather=50;try s.validate(in:size);s.feather=51;XCTAssertThrowsError(try s.validate(in:size))
    }
    func testSelectionRejectsBadGeometryLimitsAndOldDecode() throws {
        for points in [[Point2D(x:0,y:0)], [.init(x:0,y:0),.init(x:1,y:1),.init(x:2,y:2)], [.init(x:-1,y:0),.init(x:10,y:0),.init(x:0,y:10)]] {
            XCTAssertThrowsError(try PixelSelection.polygon(points).validate(in:size))
        }
        var s=try triangle();s.regions=Array(repeating:s.allRegions[0],count:32);XCTAssertThrowsError(try s.validate(in:size))
        s=try triangle();s.mapping=[1,2];XCTAssertThrowsError(try s.validate(in:size))
        let old=try JSONDecoder().decode(PixelSelection.self,from:Data("{\"kind\":\"ellipse\",\"x\":0,\"y\":0,\"width\":100,\"height\":100}".utf8))
        XCTAssertFalse(old.isExtended);try old.validate(in:size)
    }
    func testSchemaSixRoundTripAndDowngradeRejectionForMaskCurveAndPolygon() throws {
        var (m,id)=try model();let plain=m
        XCTAssertEqual(ProjectSchema(m).formatVersion,1)
        try m.setMask(id,.init(size:size));var a=ImageAdjustments();a.curve=[0,0.2,0.6,0.8,1];a.temperature=30;a.sharpenAmount=50;try m.setAdjustments(id,a)
        _=try m.appendPaint(.init(points:[.init(x:80,y:60)],diameter:20,selection:triangle()),selectedID:nil,source:nil,name:"Cọ")
        let schema=ProjectSchema(m);XCTAssertEqual(schema.formatVersion,6);XCTAssertEqual(try ProjectSchema.decode(schema.encoded()).model(),m)
        for version in 1...5 { var old=schema;old.formatVersion=version;XCTAssertThrowsError(try old.model()) }
        XCTAssertEqual(try ProjectSchema.decode(ProjectSchema(plain).encoded()).model(),plain)
    }
    func testMaskOnlyImageDuplicateQuotaAndHistoryMetadata() throws {
        var (m,id)=try model();var mask=ImageLayerMask(size:size)
        mask.strokes=[.init(points:[.init(x:50,y:50)],diameter:40,color:.black)]
        try m.setMask(id,mask);let copied=try m.duplicate(id,name:"Bản sao");XCTAssertEqual(m.layer(copied)?.mask,mask)
        let shape=try m.insertContent(.shape(.init(kind:.rectangle,size:size,fill:.white)),name:"Nền",transform:.identity,above:nil)
        XCTAssertThrowsError(try m.setMask(shape,mask))
        try m.setLock(id,true);let locked=m;XCTAssertThrowsError(try m.setMask(id,nil));XCTAssertEqual(m,locked)
        var bad=mask;bad.strokes[0].color = .init(red:1,green:0,blue:0);XCTAssertThrowsError(try bad.validate())
        var history=DocumentHistory(model:locked);try m.setMask(copied,nil);XCTAssertTrue(history.record(m,command:.mask,sourceBytes:[:]));XCTAssertGreaterThan(history.retainedBytes,1000)
        var (large,largeID)=try model();var hugeMask=ImageLayerMask(size:try CanvasSize(width:8000,height:5000))
        XCTAssertThrowsError(try large.setMask(largeID,hugeMask))
        hugeMask=ImageLayerMask(size:size);hugeMask.strokes=Array(repeating:mask.strokes[0],count:513);XCTAssertThrowsError(try hugeMask.validate())
    }
    func testMaskFullSizeQuotaRejectsDuplicateBeforeMutation() throws {
        let large=try CanvasSize(width:8000,height:5000)
        var m=try PhotoDocumentModel(name:"Quota",canvas:size,ppi:72)
        let id=try m.place(.init(id:String(repeating:"b",count:64),size:large),name:"40MP",above:nil)
        try m.setMask(id,ImageLayerMask(size:large))
        _=try m.duplicate(id,name:"2");_=try m.duplicate(id,name:"3")
        let before=m;XCTAssertThrowsError(try m.duplicate(id,name:"4"));XCTAssertEqual(m,before)
    }
    func testEssentialAdjustmentDefaultsBoundsAndInvalidAtomicity() throws {
        var (m,id)=try model();let neutral=ImageAdjustments()
        XCTAssertFalse(neutral.hasEssential);XCTAssertTrue(neutral.isNeutral)
        let old=try JSONDecoder().decode(ImageAdjustments.self,from:Data("{}".utf8));XCTAssertEqual(old,neutral)
        // Files written before build 31 may carry sharpen radius/threshold: still open, keys ignored.
        var legacy=try JSONDecoder().decode(ImageAdjustments.self,from:Data(#"{"sharpenAmount":40,"sharpenRadius":3,"sharpenThreshold":5}"#.utf8))
        XCTAssertEqual(legacy.sharpenAmount,40);legacy.sharpenAmount=0;XCTAssertEqual(legacy,neutral)
        XCTAssertFalse(String(decoding:try JSONEncoder().encode(neutral),as:UTF8.self).contains("sharpenRadius"))
        for field in [ImageAdjustmentField.temperature,.tint,.sharpenAmount] {
            for invalid in [Double.nan,.infinity,field.range.upperBound+1,field.range.lowerBound-1] {
                var a=neutral;a[field]=invalid;let before=m;XCTAssertThrowsError(try m.setAdjustments(id,a));XCTAssertEqual(m,before)
            }
        }
        var a=neutral;a.curve=[0,0.5,1];XCTAssertThrowsError(try a.validate())
        a.curve=[0,0.25,.nan,0.75,1];XCTAssertThrowsError(try a.validate())
    }
}
