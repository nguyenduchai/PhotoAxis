import AppKit
import ImageIO
import XCTest
import PhotoAxisCore
@testable import PhotoAxis

@MainActor final class IDPhotoTests: XCTestCase {
    private let loc = L10n(choice:.vietnamese)
    private func picture(_ width:Int = 64,_ height:Int = 80) throws -> CGImage {
        let size = try CanvasSize(width:width,height:height)
        var bytes = Data(count:size.pixelCount*4)
        for y in 0..<height { for x in 0..<width {
            let i=(y*width+x)*4, subject = x >= width/4 && x < width*3/4 && y >= height/4
            bytes[i]=subject ? 192:0; bytes[i+1]=subject ? 110:220; bytes[i+2]=subject ? 60:0; bytes[i+3]=255
        } }
        return try IDPhotoEngine.image(bytes,size:size)
    }
    private func asset(_ image:CGImage) throws -> EmbeddedImage {
        let data = try InvestigationSharing.pngBytes(image,ppi:72)
        return .init(descriptor:.init(id:ImagePipeline.digest(data),size:try CanvasSize(width:image.width,height:image.height)),data:data,name:"Synthetic green portrait",ppi:72,convertedToSDR:false)
    }
    private func fixture() throws -> (DocumentCoordinator,PhotoDocument,CGImage) {
        let image=try picture(), coordinator=DocumentCoordinator(localization:loc)
        let doc=PhotoDocument(model:try PhotoDocumentModel(name:"Ảnh tổng hợp",canvas:CanvasSize(width:image.width,height:image.height),ppi:72),localization:loc)
        try doc.place(asset(image),recordHistory:false);try coordinator.add(doc);return(coordinator,doc,image)
    }
    private func waitFor(_ predicate:()->Bool) async throws {
        for _ in 0..<600 { if predicate(){return};try await Task.sleep(for:.milliseconds(10)) }
        XCTFail("ID photo operation did not settle")
    }
    func testGreenBlueAndSampledKeyRemoveDifferentBrightnessWithoutChangingSubject() throws {
        let size=try CanvasSize(width:4,height:1), input=Data([0,255,0,255, 0,55,0,255, 192,110,60,255, 0,0,0,255])
        var settings=IDPhotoSettings();settings.method = .green;settings.background = .transparent
        let result=try IDPhotoEngine.composite(input,size:size,mask:nil,settings:settings)
        XCTAssertEqual(result,Data([0,0,0,0, 0,0,0,0, 192,110,60,255, 0,0,0,255]))
        settings.method = .blue
        XCTAssertEqual(try IDPhotoEngine.composite(Data([0,0,140,255, 0,0,12,255, 192,110,60,255, 0,0,0,255]),size:size,mask:nil,settings:settings),result)
        settings.method = .custom;settings.keyColor=RGBAColor(red:0.5,green:0,blue:1)
        XCTAssertEqual(try IDPhotoEngine.composite(Data([100,0,200,255, 25,0,50,255, 192,110,60,255, 0,0,0,255]),size:size,mask:nil,settings:settings),result)
    }
    func testAutomaticMaskIntegerAlphaOraclePreservesFullyRetainedRGBA() throws {
        let size=try CanvasSize(width:4,height:1), input=Data([190,110,60,255, 90,50,30,128, 0,255,0,255, 0,0,0,0])
        var s=IDPhotoSettings();s.background = .transparent
        XCTAssertEqual(try IDPhotoEngine.composite(input,size:size,mask:Data([255,255,128,255]),settings:s),Data([190,110,60,255, 90,50,30,128, 0,128,0,128, 0,0,0,0]))
        s.background = .white
        XCTAssertEqual(try IDPhotoEngine.composite(input,size:size,mask:Data([255,255,128,255]),settings:s),Data([190,110,60,255, 217,177,157,255, 127,255,127,255, 255,255,255,255]))
        s.background = .blue
        XCTAssertEqual(Array(try IDPhotoEngine.composite(input,size:size,mask:Data([255,0,0,0]),settings:s).suffix(4)),[70,153,229,255])
    }
    func testManualSoftEdgeAndDespillOnlyChangePartiallyRetainedPixels() throws {
        let size=try CanvasSize(width:3,height:1), input=Data([0,240,0,255, 110,220,100,255, 190,110,60,255])
        var s=IDPhotoSettings();s.method = .green;s.background = .transparent;s.tolerance=0.3;s.softness=0.2
        let before=try IDPhotoEngine.composite(input,size:size,mask:nil,settings:s)
        XCTAssertGreaterThan(before[7],0);XCTAssertLessThan(before[7],255)
        s.spill=1;let after=try IDPhotoEngine.composite(input,size:size,mask:nil,settings:s)
        XCTAssertLessThan(after[5],before[5]);XCTAssertEqual(after[7],before[7]);XCTAssertEqual(Array(after.suffix(4)),Array(input.suffix(4)))
    }
    func testRejectsMalformedMasksInvalidSettingsAndCancelledWork() async throws {
        let size=try CanvasSize(width:1,height:1), input=Data([1,2,3,255]);var s=IDPhotoSettings()
        XCTAssertThrowsError(try IDPhotoEngine.composite(input,size:size,mask:nil,settings:s))
        XCTAssertThrowsError(try IDPhotoEngine.composite(input,size:size,mask:Data(),settings:s))
        for value in [Double.nan,.infinity,-0.1,0.9] { s.tolerance=value;XCTAssertThrowsError(try s.validate()) }
        s=IDPhotoSettings();s.method = .custom;s.keyColor = .black
        XCTAssertThrowsError(try IDPhotoEngine.composite(input,size:size,mask:nil,settings:s))
        let engine=IDPhotoEngine(), image=try picture(), job=Task { try await Task.sleep(for:.milliseconds(50));return try await engine.render(image,settings:IDPhotoSettings()) }
        job.cancel();do { _=try await job.value;XCTFail("Cancelled work succeeded") }catch is CancellationError {}
    }
    func testTopLeftSamplingAndPreviewDownscaleUseCorrectDimensions() async throws {
        let engine=IDPhotoEngine(),image=try IDPhotoEngine.image(Data([255,0,0,255,0,255,0,255,0,0,255,255,80,40,20,128]),size:CanvasSize(width:2,height:2))
        let topLeft=try await engine.sample(image,point:.init(x:0,y:0));XCTAssertEqual(topLeft,RGBAColor(red:1,green:0,blue:0))
        let bottomRight=try await engine.sample(image,point:.init(x:1,y:1));XCTAssertEqual(bottomRight.red,80.0/128,accuracy:0.01)
        do { _=try await engine.sample(image,point:.init(x:2,y:0));XCTFail("Outside sample accepted") }catch {}
        var s=IDPhotoSettings();s.method = .green
        let preview=try await engine.render(picture(1600,1200),settings:s);XCTAssertEqual(preview.width,1024);XCTAssertEqual(preview.height,768)
    }
    func testAutomaticCachesSegmentationAcrossBackgroundChangesAndApply() async throws {
        let engine=IDPhotoEngine(),image=try picture()
        await engine.setSegmentation { Data(repeating:255,count:$0.width*$0.height) }
        var s=IDPhotoSettings();_=try await engine.render(image,settings:s);s.background = .white;_=try await engine.render(image,settings:s)
        let output=try await engine.asset(image,settings:s,ppi:300,name:"Cutout")
        let count=await engine.segmentationCount;XCTAssertEqual(count,1)
        XCTAssertEqual(output.ppi,300)
        await engine.clear();_=try await engine.render(image,settings:s);let next=await engine.segmentationCount;XCTAssertEqual(next,2)
    }
    func testCutoutCommitsOneUndoKeepsOriginalTransformOpacityAndProjectBytes() async throws {
        let (coordinator,doc,image)=try fixture(),old=doc.selectedLayerID!
        try doc.perform(.move) { try $0.setTransform(old,ProjectiveTransform([1,0,3,0,1,5,0,0,1]));try $0.setOpacity(old,0.75) }
        let before=doc.snapshot(),count=doc.history.entries.count
        var s=IDPhotoSettings();s.method = .green;s.background = .transparent
        let output=try await IDPhotoEngine().asset(image,settings:s,ppi:72,name:"Đã tách nền")
        try doc.applyCutout(output,layerID:old,expectedState:before.stateID)
        XCTAssertEqual(doc.history.entries.count,count+1);XCTAssertFalse(doc.model.layer(old)!.isVisible)
        XCTAssertEqual(doc.selectedLayer!.transform,before.model.layer(old)!.transform);XCTAssertEqual(doc.selectedLayer!.opacity,0.75)
        for (id,asset) in before.assets {XCTAssertEqual(doc.assets[id]?.data,asset.data)}
        let after=doc.model;doc.undoManager?.undo();XCTAssertEqual(doc.model,before.model);doc.undoManager?.redo();XCTAssertEqual(doc.model,after)
        let root=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString);try FileManager.default.createDirectory(at:root,withIntermediateDirectories:true);defer{try? FileManager.default.removeItem(at:root)}
        let url=root.appendingPathComponent("cutout.paxis");try await coordinator.projectStore.save(doc.snapshot(),to:url)
        let loaded=try await coordinator.projectStore.open(url);XCTAssertEqual(loaded.model,doc.model);XCTAssertEqual(loaded.assets.mapValues(\.data),doc.assets.mapValues(\.data))
        let reopened=try await coordinator.pipeline.renderDocument(model:loaded.model,assets:loaded.assets),rendered=try await coordinator.pipeline.renderDocument(model:doc.model,assets:doc.assets)
        XCTAssertEqual(try IDPhotoEngine.pixels(reopened),try IDPhotoEngine.pixels(rendered))
    }
    func testCutoutCannotExpandExistingCropOrDoubleApplyAdjustments() async throws {
        let (coordinator,doc,_)=try fixture(),id=doc.selectedLayerID!
        try doc.perform(.crop){try $0.crop(to:.init(x:0,y:0,width:32,height:80))}
        try doc.perform(.canvasSize){try $0.canvasSize(CanvasSize(width:64,height:80),anchorX:0,anchorY:0)}
        var adjustments=ImageAdjustments();adjustments.brightness=20
        try doc.perform(.adjustments){try $0.setAdjustments(id,adjustments)}
        let before=doc.snapshot(),raster=try await coordinator.pipeline.renderDocument(model:doc.model.imageRasterModel(id),assets:doc.assets)
        var s=IDPhotoSettings();s.method = .green;s.background = .white
        let output=try await IDPhotoEngine().asset(raster,settings:s,ppi:72,name:"Cutout");try doc.applyCutout(output,layerID:id,expectedState:before.stateID)
        XCTAssertEqual(doc.selectedLayer!.clip,before.model.layer(id)!.clip);XCTAssertNil(doc.selectedLayer!.scan)
        let pixels=try IDPhotoEngine.pixels(await coordinator.pipeline.renderDocument(model:doc.model,assets:doc.assets))
        let expected=try IDPhotoEngine.pixels(await IDPhotoEngine().render(raster,settings:s,preview:false))
        for y in 0..<80 {for x in 0..<32 {let i=(y*64+x)*4;XCTAssertEqual(Array(pixels[i..<i+4]),Array(expected[i..<i+4]))}}
        for y in 0..<80 {for x in 32..<64 {XCTAssertEqual(pixels[(y*64+x)*4+3],0)}}
    }
    func testQuotaLockAndStaleStateRejectAtomically() async throws {
        let (_,doc,image)=try fixture(),id=doc.selectedLayerID!,before=doc.snapshot();var s=IDPhotoSettings();s.method = .green
        let output=try await IDPhotoEngine().asset(image,settings:s,ppi:72,name:"Cutout")
        XCTAssertThrowsError(try doc.applyCutout(output,layerID:id,expectedState:UUID()));XCTAssertEqual(doc.model,before.model)
        try doc.perform(.lock){try $0.setLock(id,true)};let locked=doc.snapshot()
        XCTAssertThrowsError(try doc.applyCutout(output,layerID:id,expectedState:locked.stateID));XCTAssertEqual(doc.model,locked.model)
        try doc.perform(.lock){try $0.setLock(id,false)}
        for _ in 0..<49 {try doc.perform(.createShape){_ = try $0.insertContent(.shape(.init(kind:.rectangle,size:CanvasSize(width:1,height:1),fill:.white)),name:"Quota",transform:.identity,above:nil)}}
        doc.selectLayer(id);let quota=doc.snapshot()
        XCTAssertThrowsError(try doc.applyCutout(output,layerID:id,expectedState:quota.stateID));XCTAssertEqual(doc.model,quota.model);XCTAssertEqual(doc.assets.mapValues(\.data),quota.assets.mapValues(\.data));XCTAssertEqual(doc.selectedLayerID,id)
    }
    func testPresetsAre300PPIUniformScaleKeepOriginalAndHaveBackgroundBehindMovedImage() async throws {
        let (_,source,image)=try fixture(),before=source.snapshot(),original=source.assets.values.first!
        var s=IDPhotoSettings();s.method = .green
        let output=try await IDPhotoEngine().asset(image,settings:s,ppi:300,name:"Cutout")
        for size in IDPhotoSize.allCases {
            let doc=try PhotoDocument.idPhoto(original:original,result:output,size:size,matte:s.matte,localization:loc)
            XCTAssertEqual(doc.model.canvas,size.pixels);XCTAssertEqual(doc.model.ppi,300);XCTAssertFalse(doc.model.layers[1].isVisible);XCTAssertEqual(doc.assets[original.descriptor.id]?.data,original.data)
            let t=doc.selectedLayer!.transform.coefficients;XCTAssertEqual(t[0],t[4]);XCTAssertGreaterThanOrEqual(t[0]*Double(image.width),Double(size.pixels.width));XCTAssertGreaterThanOrEqual(t[4]*Double(image.height),Double(size.pixels.height))
            try doc.perform(.move){try $0.setTransform(doc.selectedLayerID!,ProjectiveTransform([t[0],0,9999,0,t[4],9999,0,0,1]))}
            let png=try InvestigationSharing.pngBytes(await ImagePipeline().renderDocument(model:doc.model,assets:doc.assets),ppi:doc.model.ppi)
            let parsed=try XCTUnwrap(CGImageSourceCreateWithData(png as CFData,nil)),props=try XCTUnwrap(CGImageSourceCopyPropertiesAtIndex(parsed,0,nil) as? [CFString:Any])
            XCTAssertEqual((props[kCGImagePropertyDPIWidth] as? NSNumber)?.doubleValue ?? 0,300,accuracy:0.01)
            let pixels=try IDPhotoEngine.pixels(XCTUnwrap(CGImageSourceCreateImageAtIndex(parsed,0,nil)));XCTAssertEqual(Array(pixels.prefix(4)),[70,153,229,255])
        }
        XCTAssertEqual(source.model,before.model);XCTAssertEqual(source.history.stateID,before.stateID)
    }
    func testContinuousControllerPreviewDoesNotEditUntilApplyAndStaleSelectionCancels() async throws {
        let (coordinator,doc,_)=try fixture(),before=doc.snapshot(),controller=IDPhotoController(coordinator:coordinator,localization:loc)
        let prefs=WorkspacePreferences(defaults:UserDefaults(suiteName:"PhotoAxis.IDPhoto."+UUID().uuidString)!),host=WorkspaceWindowController(preferences:prefs,localization:loc,restoreFrame:false)
        defer{controller.cancel();host.close()};let root=host.workspaceView
        root.sidebar.installPages([SurfaceView(),SurfaceView(),SurfaceView(),controller.panel]);root.sidebar.showPage(4);controller.attach(root)
        controller.method.selectItem(at:1);controller.prepare();try await waitFor{controller.ready}
        for value in [10.0,20,30,24] {controller.tolerance.doubleValue=value;controller.changed()}
        XCTAssertFalse(controller.ready);XCTAssertEqual(doc.model,before.model);try await waitFor{controller.ready};XCTAssertEqual(doc.history.stateID,before.stateID)
        controller.applyToLayer();try await waitFor{doc.history.stateID != before.stateID};XCTAssertEqual(doc.history.entries.count,1)
        doc.undoManager?.undo();doc.selectLayer(before.model.layers[0].id);root.sidebar.showPage(4);controller.prepare();try await waitFor{controller.ready}
        try coordinator.create(name:"Other",size:CanvasSize(width:10,height:10),ppi:72,background:.transparent);controller.synchronize()
        XCTAssertFalse(controller.ready);XCTAssertNil(root.presentation);XCTAssertEqual(doc.model,before.model)
    }
    func testNoSubjectCannotApplyAndCancellingLateSegmentationDoesNotEdit() async throws {
        let (coordinator,doc,_)=try fixture(),before=doc.snapshot(),engine=IDPhotoEngine(),controller=IDPhotoController(coordinator:coordinator,localization:loc,engine:engine)
        let prefs=WorkspacePreferences(defaults:UserDefaults(suiteName:"PhotoAxis.IDPhoto."+UUID().uuidString)!),host=WorkspaceWindowController(preferences:prefs,localization:loc,restoreFrame:false)
        defer{controller.cancel();host.close()};let root=host.workspaceView;root.sidebar.installPages([SurfaceView(),SurfaceView(),SurfaceView(),controller.panel]);root.sidebar.showPage(4);controller.attach(root)
        await engine.setSegmentation{_ in throw IDPhotoError.noSubject};controller.prepare();try await waitFor{controller.panel.status.stringValue == self.loc.text("idphoto.noSubject")}
        XCTAssertFalse(controller.apply.isEnabled);controller.applyToLayer();XCTAssertEqual(doc.model,before.model)
        let entered=expectation(description:"Segmentation started"),ended=expectation(description:"Segmentation released"),release=DispatchSemaphore(value:0)
        defer{release.signal()};await engine.setSegmentation{image in entered.fulfill();release.wait();ended.fulfill();return Data(repeating:255,count:image.width*image.height)}
        controller.prepare();await fulfillment(of:[entered],timeout:5);controller.cancel();root.dismissPresentation();release.signal();await fulfillment(of:[ended],timeout:5)
        try await Task.sleep(for:.milliseconds(50));XCTAssertFalse(controller.ready);XCTAssertEqual(doc.model,before.model);XCTAssertEqual(doc.history.stateID,before.stateID)
    }
    func testRealVisionPortraitPreservesOpaqueForegroundAndExportsTransparentBackground() async throws {
        guard let path=ProcessInfo.processInfo.environment["PHOTOAXIS_IDPHOTO_PORTRAIT"] else {throw XCTSkip("Opt-in licensed portrait fixture; no injected mask counts as Vision acceptance")}
        let input=try XCTUnwrap(CGImageSourceCreateWithURL(URL(fileURLWithPath:path) as CFURL,nil)),image=try XCTUnwrap(CGImageSourceCreateImageAtIndex(input,0,nil)),engine=IDPhotoEngine()
        var s=IDPhotoSettings();s.background = .transparent
        let output=try await engine.render(image,settings:s,preview:false),before=try IDPhotoEngine.pixels(image),after=try IDPhotoEngine.pixels(output)
        var opaque=0,clear=0,partial=0
        for i in stride(from:0,to:after.count,by:4){if after[i+3] == 255 {opaque+=1;XCTAssertEqual(Array(after[i..<i+4]),Array(before[i..<i+4]))}else if after[i+3] == 0{clear+=1}else{partial+=1}}
        XCTAssertGreaterThan(opaque,100);XCTAssertGreaterThan(clear,100);XCTAssertGreaterThan(partial,10)
        if let path=ProcessInfo.processInfo.environment["PHOTOAXIS_IDPHOTO_EVIDENCE"] {
            let root=URL(fileURLWithPath:path);try FileManager.default.createDirectory(at:root,withIntermediateDirectories:true)
            try InvestigationSharing.pngBytes(output,ppi:300).write(to:root.appendingPathComponent("vision-transparent.png"))
            s.background = .blue;let blue=try await engine.render(image,settings:s,preview:false);try InvestigationSharing.pngBytes(blue,ppi:300).write(to:root.appendingPathComponent("vision-blue.png"))
            s.background = .custom;s.backgroundColor=RGBAColor(red:0,green:1,blue:0)
            let green=try await engine.render(image,settings:s,preview:false);try InvestigationSharing.pngBytes(green,ppi:300).write(to:root.appendingPathComponent("vision-green-fixture.png"))
            try JSONSerialization.data(withJSONObject:["opaquePreserved":opaque,"transparent":clear,"partial":partial,"width":image.width,"height":image.height],options:.prettyPrinted).write(to:root.appendingPathComponent("vision-pixel-audit.json"))
        }
    }
}
