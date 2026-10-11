import AppKit
import CoreImage
import ImageIO
import XCTest
import PhotoAxisCore
@testable import PhotoAxis

@MainActor final class EssentialToolsLiveTests:XCTestCase {
    let helper=PaintLiveTests()
    func fixture() async throws -> (PhotoDocument,ImagePipeline) { try await helper.fixture() }
    func bytes(_ image:CGImage) -> Data? { image.dataProvider?.data as Data? }
    func testEscapeCancelsSelectionGestureAndRetainsPreviousSelection() async throws {
        for language in [InterfaceLanguage.vietnamese,.english] {
            let (d,p)=try await fixture(),canvas=WelcomeCanvasView(localization:L10n(choice:language))
            canvas.frame=NSRect(x:0,y:0,width:800,height:600);canvas.display(d,pipeline:p)
            defer { canvas.display(nil,pipeline:p) }
            for _ in 0..<300 { if canvas.presentedModel == d.model { break };try await Task.sleep(for:.milliseconds(10)) }
            XCTAssertEqual(canvas.presentedModel,d.model)
            let previous=PixelSelection(kind:.ellipse,x:20,y:30,width:80,height:90),model=d.model,state=d.history.stateID
            func point(_ x:Double,_ y:Double) -> NSPoint { let q=d.viewport.transform.viewPoint(fromDocument:.init(x:x,y:y));return .init(x:q.x,y:q.y) }
            let escape=try XCTUnwrap(NSEvent.keyEvent(with:.keyDown,location:.zero,modifierFlags:[],timestamp:0,windowNumber:0,context:nil,characters:"\u{1b}",charactersIgnoringModifiers:"\u{1b}",isARepeat:false,keyCode:53))
            for tool in [ToolKind.marqueeRectangle,.marqueeEllipse,.polygonSelection] {
                canvas.selectTool(tool);d.pixelSelection=previous;d.selectionOperation = .add
                canvas.selecting.down(point(150,100))
                if tool == .polygonSelection { canvas.selecting.down(point(250,100)) } else { canvas.selecting.drag(point(250,180),shift:false) }
                canvas.keyDown(with:escape)
                XCTAssertEqual(d.pixelSelection,previous,"Esc cancels only the current gesture: \(tool)")
                XCTAssertTrue(d.polygonDraft.isEmpty)
                canvas.keyDown(with:escape);XCTAssertNil(d.pixelSelection,"Esc without a gesture retains the existing deselect shortcut")
            }
            XCTAssertEqual(d.model,model);XCTAssertEqual(d.history.stateID,state)
        }
    }
    func testCommandDStopsSelectionGestureWithoutResurrectingSelection() async throws {
        let (d,p)=try await fixture(),canvas=WelcomeCanvasView(localization:L10n(choice:.english))
        canvas.frame=NSRect(x:0,y:0,width:800,height:600);canvas.display(d,pipeline:p)
        defer { canvas.display(nil,pipeline:p) }
        for _ in 0..<300 { if canvas.presentedModel == d.model { break };try await Task.sleep(for:.milliseconds(10)) }
        XCTAssertEqual(canvas.presentedModel,d.model)
        func point(_ x:Double,_ y:Double) -> NSPoint { let q=d.viewport.transform.viewPoint(fromDocument:.init(x:x,y:y));return .init(x:q.x,y:q.y) }
        let deselect=try XCTUnwrap(NSEvent.keyEvent(with:.keyDown,location:.zero,modifierFlags:.command,timestamp:0,windowNumber:0,context:nil,characters:"d",charactersIgnoringModifiers:"d",isARepeat:false,keyCode:2))
        let enter=try XCTUnwrap(NSEvent.keyEvent(with:.keyDown,location:.zero,modifierFlags:[],timestamp:0,windowNumber:0,context:nil,characters:"\r",charactersIgnoringModifiers:"\r",isARepeat:false,keyCode:36))
        for tool in [ToolKind.marqueeRectangle,.marqueeEllipse,.polygonSelection] {
            canvas.selectTool(tool);d.pixelSelection=PixelSelection(kind:.rectangle,x:10,y:10,width:50,height:50);d.selectionOperation = .add
            canvas.selecting.down(point(150,100));canvas.keyDown(with:deselect)
            canvas.selecting.drag(point(250,180),shift:false);canvas.selecting.up(point(250,180),shift:false)
            XCTAssertNil(d.pixelSelection,"A delayed mouse-up after Command-D must not recreate \(tool)")
            XCTAssertTrue(d.polygonDraft.isEmpty)
        }
        for (x,y) in [(150.0,100.0),(250,100),(150,200)] { canvas.selecting.down(point(x,y)) }
        canvas.keyDown(with:enter)
        XCTAssertEqual(d.pixelSelection?.kind,.polygon);XCTAssertTrue(d.pixelSelection?.regions.isEmpty == true)
        XCTAssertEqual(d.history.entries.count,0)
    }
    func testPolygonRasterUnionSubtractInvertFeatherAndEraser() throws {
        let size=try CanvasSize(width:200,height:160)
        var s=try PixelSelection.polygon([.init(x:20,y:20),.init(x:160,y:20),.init(x:20,y:140)])
        try s.combine(.init(kind:.rectangle,x:160,y:100,width:20,height:20),operation:.add)
        try s.combine(.init(kind:.rectangle,x:30,y:30,width:20,height:20),operation:.subtract)
        let stroke=PaintStroke(points:[.init(x:100,y:80)],diameter:400,color:.white,selection:s)
        let image=try helper.render(.init(size:size,strokes:[stroke]))
        XCTAssertGreaterThan(try helper.pixel(image,60,35)[3],0.99);XCTAssertEqual(try helper.pixel(image,40,40)[3],0)
        XCTAssertGreaterThan(try helper.pixel(image,170,110)[3],0.99);XCTAssertEqual(try helper.pixel(image,140,130)[3],0)
        var inverse=stroke;inverse.selection?.inverted=true
        let inv=try helper.render(.init(size:size,strokes:[inverse]))
        XCTAssertGreaterThan(try helper.pixel(inv,40,40)[3],0.99);XCTAssertEqual(try helper.pixel(inv,60,35)[3],0)
        var soft=stroke;soft.selection?.feather=6
        let feather=try helper.render(.init(size:size,strokes:[soft]));let edge=try helper.pixel(feather,20,70)[3]
        XCTAssertGreaterThan(edge,0.1);XCTAssertLessThan(edge,0.9)
        var erase=stroke;erase.kind = .erase
        let erased=try helper.render(.init(size:size,strokes:[.init(points:stroke.points,diameter:400,color:.white),erase]))
        XCTAssertEqual(try helper.pixel(erased,60,35)[3],0);XCTAssertGreaterThan(try helper.pixel(erased,140,130)[3],0.99)
    }
    func testMaskLiveUndoCancelRevealInvertDisableDeleteAndImmutableSources() async throws {
        let (d,p)=try await fixture(),sourceBytes=d.assets.mapValues(\.data),id=d.selectedLayerID!,plain=d.model
        let before=try await p.renderDocument(model:plain,assets:d.assets)
        try d.createMask();let masked=d.model
        d.brushSettings.diameter=60;d.brushSettings.hardness=1;d.foreground = .black
        try d.startPaint(at:.init(x:100,y:100));try d.extendPaint(to:.init(x:180,y:100))
        XCTAssertEqual(d.model,masked);XCTAssertEqual(d.history.entries.count,1)
        let preview=try await p.renderDocument(model:d.presentedModel,assets:d.assets)
        XCTAssertEqual(try helper.pixel(preview,140,100)[3],0)
        d.cancelSession();XCTAssertEqual(d.model,masked)
        try d.startPaint(at:.init(x:100,y:100));d.finishPaint();let black=d.model
        XCTAssertEqual(d.history.entries.last?.command,.mask);XCTAssertEqual(d.model.layers.count,1)
        let hidden=try await p.renderDocument(model:d.model,assets:d.assets);XCTAssertEqual(try helper.pixel(hidden,100,100)[3],0)
        XCTAssertEqual(try helper.pixel(hidden,250,200),try helper.pixel(before,250,200))
        d.activeTool = .eraser;d.brushSettings.diameter=15;try d.startPaint(at:.init(x:100,y:100));d.finishPaint()
        let reveal=try await p.renderDocument(model:d.model,assets:d.assets);XCTAssertGreaterThan(try helper.pixel(reveal,100,100)[3],0.99)
        d.undoManager?.undo();XCTAssertEqual(d.model,black);d.undoManager?.redo()
        try d.changeMask(0);let inverted=try await p.renderDocument(model:d.model,assets:d.assets)
        XCTAssertEqual(try helper.pixel(inverted,250,200)[3],0)
        try d.changeMask(1);let bypass=try await p.renderDocument(model:d.model,assets:d.assets);XCTAssertEqual(bytes(bypass),bytes(before))
        XCTAssertFalse(d.canPaint);try d.changeMask(2);XCTAssertNil(d.model.layer(id)?.mask);XCTAssertNil(d.maskEditingLayerID)
        XCTAssertEqual(d.assets.mapValues(\.data),sourceBytes)
        try d.perform(.lock) { try $0.setLock(id,true) };XCTAssertThrowsError(try d.createMask())
    }
    func testMaskCanvasSelectionMapsThroughLayerTransformAndGeometry() async throws {
        let (d,p)=try await fixture(),id=d.selectedLayerID!
        try d.perform(.transform) { try $0.setTransform(id,ProjectiveTransform([0.75,0,25,0,0.75,30,0,0,1])) }
        d.pixelSelection=try .polygon([.init(x:90,y:80),.init(x:170,y:80),.init(x:90,y:160)])
        try d.createMask();d.brushSettings.diameter=200;d.brushSettings.hardness=1
        try d.startPaint(at:.init(x:110,y:100));d.finishPaint()
        let image=try await p.renderDocument(model:d.model,assets:d.assets)
        XCTAssertEqual(try helper.pixel(image,110,100)[3],0)
        XCTAssertGreaterThan(try helper.pixel(image,160,150)[3],0.99)
        var cropped=d.model;try cropped.crop(to:.init(x:40,y:40,width:400,height:300))
        let crop=try await p.renderDocument(model:cropped,assets:d.assets)
        XCTAssertEqual(try helper.pixel(crop,70,60)[3],0);XCTAssertGreaterThan(try helper.pixel(crop,120,110)[3],0.99)
        var warped=cropped;try warped.perspectiveCrop(.init([.init(x:10,y:5),.init(x:390,y:10),.init(x:385,y:290),.init(x:15,y:285)]),output:CanvasSize(width:360,height:260))
        let reopened=try ProjectSchema.decode(ProjectSchema(warped).encoded()).model()
        let a=try await p.renderDocument(model:warped,assets:d.assets),b=try await p.renderDocument(model:reopened,assets:d.assets);XCTAssertEqual(bytes(a),bytes(b))
    }
    func testMaskAdjustmentsProjectRecoveryExportPNGJPEGAndPrint() async throws {
        let (d,p)=try await fixture(),root=try helper.root(),sourceBytes=d.assets.mapValues(\.data)
        try d.createMask();d.brushSettings.diameter=60;d.brushSettings.hardness=1;try d.startPaint(at:.init(x:100,y:100));d.finishPaint()
        var a=ImageAdjustments();a.curve=[0,0.28,0.55,0.8,1];a.temperature=20;a.tint = -15;a.sharpenAmount=50;a.sharpenRadius=1.2;a.sharpenThreshold=4
        try d.applyAdjustments(a);let snapshot=d.snapshot(),url=root.appendingPathComponent("essential.paxis")
        try await ProjectStore(pipeline:p).save(snapshot,to:url);let opened=try await ProjectStore(pipeline:p).open(url)
        XCTAssertEqual(opened.model,d.model);XCTAssertEqual(opened.assets.mapValues(\.data),sourceBytes)
        let recovery=RecoveryStore(root:root.appendingPathComponent("recovery"),pipeline:p);_=try await recovery.write(snapshot)
        let records=try await recovery.list(),restored=try await recovery.open(XCTUnwrap(records.first));XCTAssertEqual(restored.model,d.model)
        let image=try await p.renderDocument(model:d.model,assets:d.assets),again=try await p.renderDocument(model:opened.model,assets:opened.assets);XCTAssertEqual(bytes(image),bytes(again))
        for jpeg in [false,true] {
            var options=ExportOptions(size:d.model.canvas,ppi:72);options.format=jpeg ? .jpeg:.png;options.transparency = !jpeg
            let out=root.appendingPathComponent(jpeg ? "essential.jpg":"essential.png");try await ExportStore(pipeline:p).write(snapshot,options:options,to:out)
            let decoded=try XCTUnwrap(CGImageSourceCreateImageAtIndex(XCTUnwrap(CGImageSourceCreateWithURL(out as CFURL,nil)),0,nil))
            let color=try helper.pixel(decoded,100,100)
            if jpeg { XCTAssertGreaterThan(color[0],0.95);XCTAssertGreaterThan(color[3],0.99) } else { XCTAssertEqual(color[3],0) }
        }
        let layout=try PhotoPrintLayout.make(pixels:d.model.canvas,ppi:72,paper:PhotoPrintPaper.a4.size,settings:PhotoPrintSettings())
        let data=try layout.pdf(image);XCTAssertEqual(CGPDFDocument(CGDataProvider(data:data as CFData)!)?.numberOfPages,1)
    }
    func testCurveSessionSingleUndoCancelBypassAndLockedBeforeComparison() async throws {
        let (d,p)=try await fixture(),original=d.model,viewport=d.viewport,id=d.selectedLayerID!
        for value in [0.6,0.65,0.7] { try d.previewCurve([0,0.3,value,0.8,1]) }
        XCTAssertEqual(d.history.entries.count,0);d.cancelSession();XCTAssertEqual(d.model,original)
        try d.previewCurve([0,0.3,0.7,0.8,1]);d.applySession();let adjusted=d.model
        XCTAssertEqual(d.history.entries.count,1);d.showsBeforeAdjustments=true
        let before=try await p.renderDocument(model:d.presentedModel,assets:d.assets),plain=try await p.renderDocument(model:original,assets:d.assets)
        XCTAssertEqual(bytes(before),bytes(plain));XCTAssertEqual(d.model,adjusted);XCTAssertEqual(d.viewport,viewport)
        d.showsBeforeAdjustments=false;d.undoManager?.undo();XCTAssertEqual(d.model,original);d.undoManager?.redo();XCTAssertEqual(d.model,adjusted)
        try d.perform(.lock) { try $0.setLock(id,true) };d.showsBeforeAdjustments=true
        let lockedBefore=try await p.renderDocument(model:d.presentedModel,assets:d.assets);XCTAssertEqual(bytes(lockedBefore),bytes(plain))
    }
    func testNeutralWhiteBalanceRejectsClippedSampleAndMakesKnownCastNeutral() async throws {
        let (d,_)=try await fixture()
        try d.applyNeutralSample(.init(red:0.6,green:0.5,blue:0.4))
        let c=CIImage(color:CIColor(red:0.6,green:0.5,blue:0.4)).cropped(to:CGRect(x:0,y:0,width:4,height:4))
        let result=try AdjustmentFilters.apply(d.selectedLayer!.adjustments,to:c)
        let cg=try XCTUnwrap(CIContext().createCGImage(result,from:result.extent,format:.RGBA8,colorSpace:CGColorSpace(name:CGColorSpace.extendedLinearSRGB)))
        let pixel=try helper.pixel(cg,1,1);XCTAssertEqual(pixel[0],pixel[1],accuracy:0.01);XCTAssertEqual(pixel[1],pixel[2],accuracy:0.01)
        for color in [RGBAColor.white,.black,.clear] { XCTAssertThrowsError(try d.applyNeutralSample(color)) }
        XCTAssertEqual(d.history.entries.count,1)
    }
    func testCurvesWhiteBalanceSharpenPreserveAlphaAndDisableMatchesOriginal() async throws {
        let (d,p)=try await helper.fixture("alpha-edges.png")
        let before=try await p.renderDocument(model:d.model,assets:d.assets)
        for mode in 0..<3 {
            var a=ImageAdjustments()
            if mode == 0 { a.curve=[0,0.4,0.6,0.8,1] }
            if mode == 1 { a.temperature=70;a.tint = -40 }
            if mode == 2 { a.sharpenAmount=150;a.sharpenRadius=3;a.sharpenThreshold=5 }
            try d.applyAdjustments(a);let after=try await p.renderDocument(model:d.model,assets:d.assets)
            for y in stride(from:10,to:470,by:31) { for x in stride(from:10,to:630,by:37) { XCTAssertEqual(try helper.pixel(before,x,y)[3],try helper.pixel(after,x,y)[3],accuracy:1.0/255) } }
            let (effect,p2)=try await helper.fixture("grid-corners.png")
            let originalEffect=try await p2.renderDocument(model:effect.model,assets:effect.assets);try effect.applyAdjustments(a)
            let actualEffect=try await p2.renderDocument(model:effect.model,assets:effect.assets);XCTAssertNotEqual(bytes(originalEffect),bytes(actualEffect),"mode=\(mode)")
            try d.setAdjustmentsEnabled(false)
            let bypass=try await p.renderDocument(model:d.model,assets:d.assets);XCTAssertEqual(bytes(before),bytes(bypass))
        }
    }
    func testSharpenThresholdSkipsLowContrastAndConstantImage() throws {
        let image=CIImage(color:CIColor(red:0.4,green:0.4,blue:0.4)).cropped(to:CGRect(x:0,y:0,width:100,height:100))
        let context=CIContext();let a=try XCTUnwrap(context.createCGImage(image,from:image.extent)),b=try XCTUnwrap(context.createCGImage(SharpenFilters.apply(image,amount:2,radius:4,threshold:100),from:image.extent))
        XCTAssertEqual(try helper.pixel(a,50,50),try helper.pixel(b,50,50))
    }
    func testPhotoSheetPresetPersistenceCorruptionValidationAndNoPrivatePayload() throws {
        let suite="Essential-"+UUID().uuidString,defaults=UserDefaults(suiteName:suite)!;defer { defaults.removePersistentDomain(forName:suite) }
        let prefs=WorkspacePreferences(defaults:defaults),preset=PhotoSheetPreset(name:"Bố cục công việc",layout:.init(perPage:4,landscape:true))
        try prefs.saveSheetPresets([preset]);XCTAssertEqual(WorkspacePreferences(defaults:defaults).sheetPresets,[preset])
        let settings=PhotoSheetSettings(title:"Hồ sơ riêng",note:"Ghi chú riêng",perPage:2,landscape:false,showsFileNames:true)
        let next=try preset.layout.applying(to:settings);XCTAssertEqual(next.title,settings.title);XCTAssertEqual(next.note,settings.note);XCTAssertEqual(next.perPage,4)
        let encoded=String(data:defaults.data(forKey:WorkspacePreferences.sheetPresetsKey)!,encoding:.utf8)!
        for forbidden in ["title","note","caption","data","path","Hồ sơ riêng"] { XCTAssertFalse(encoded.contains(forbidden)) }
        var bad=preset;bad.layout.perPage=3;XCTAssertThrowsError(try prefs.saveSheetPresets([bad]));XCTAssertEqual(prefs.sheetPresets,[preset])
        XCTAssertThrowsError(try prefs.saveSheetPresets([preset,preset]))
        defaults.set(Data("corrupt".utf8),forKey:WorkspacePreferences.sheetPresetsKey);XCTAssertTrue(prefs.sheetPresets.isEmpty)
        defaults.set(Data(repeating:0,count:32_769),forKey:WorkspacePreferences.sheetPresetsKey);XCTAssertTrue(prefs.sheetPresets.isEmpty)
        XCTAssertEqual(settings.title,"Hồ sơ riêng")
    }
    func testSheetApplyingLayoutKeepsEntriesCaptionsTitleNoteAndPDFPrint() throws {
        let c=DocumentCoordinator(localization:L10n(choice:.vietnamese)),u=DocumentUtilitiesController(coordinator:c,localization:L10n(choice:.vietnamese))
        let context=try ContentRasterizer.context(CanvasSize(width:60,height:80));context.setFillColor(ContentRasterizer.color(.white));context.fill(CGRect(x:0,y:0,width:60,height:80))
        let image=try XCTUnwrap(context.makeImage()),data=try InvestigationSharing.pngBytes(image,ppi:72)
        let entry=PhotoSheetEntry(name:"Ảnh",pixels:try CanvasSize(width:image.width,height:image.height),data:data,caption:"Chú thích riêng")
        try u.appendPhoto(entry);u.sheetTitle.stringValue="Tiêu đề";u.sheetNote.stringValue="Ghi chú"
        try u.applySheetLayout(.init(perPage:6,landscape:true));XCTAssertEqual(u.entries.first?.id,entry.id);XCTAssertEqual(u.entries.first?.caption,entry.caption)
        XCTAssertEqual(u.sheetSettings.title,"Tiêu đề");XCTAssertEqual(u.sheetSettings.note,"Ghi chú");XCTAssertTrue(u.canPrintPhotoSheet)
        for count in [1,2,4,6] { for landscape in [false,true] {
            try u.applySheetLayout(.init(perPage:count,landscape:landscape))
            let pdf=try PhotoSheetEngine.pdf(entries:u.entries,settings:u.sheetSettings,language:"vi")
            let doc=try XCTUnwrap(CGPDFDocument(CGDataProvider(data:pdf as CFData)!));XCTAssertEqual(doc.numberOfPages,1)
            XCTAssertEqual(doc.page(at:1)!.getBoxRect(.mediaBox).width,landscape ? 841.89:595.276,accuracy:0.01)
        } }
    }
    func testPolygonInteractionAndEssentialControlsAtMinimumBilingualWidth() async throws {
        for language in [InterfaceLanguage.vietnamese,.english] {
            let (d,p)=try await fixture(),c=DocumentCoordinator(localization:L10n(choice:language),pipeline:p);try c.add(d)
            let suite="EssentialUI-"+UUID().uuidString,defaults=UserDefaults(suiteName:suite)!,prefs=WorkspacePreferences(defaults:defaults)
            let host=WorkspaceWindowController(preferences:prefs,localization:L10n(choice:language),restoreFrame:false)
            defer { host.workspaceView.canvas.display(nil,pipeline:p);host.close();c.remove(d.model.id);defaults.removePersistentDomain(forName:suite) }
            c.changed={ [weak host,weak c] in if let c { host?.workspaceView.refreshDocuments(c) } }
            host.showWindow(nil);host.window!.setFrame(NSRect(x:30,y:30,width:1100,height:700),display:true);host.reloadLayout();host.workspaceView.refreshDocuments(c)
            let canvas=host.workspaceView.canvas
            for _ in 0..<300 { if canvas.presentedModel == d.model { break };try await Task.sleep(for:.milliseconds(10)) }
            canvas.selectTool(.polygonSelection)
            let bar=host.workspaceView.optionsBar;bar.frame.size.width=500;bar.display(d);bar.layoutSubtreeIfNeeded()
            XCTAssertTrue(bar.usesOverflow);XCTAssertNotNil(bar.overflowButton.flyout?.items.first?.action)
            let hiddenOptions=try XCTUnwrap(bar.subviews.compactMap { $0 as? NSStackView }.first)
            XCTAssertTrue(hiddenOptions.isHidden)
            XCTAssertGreaterThanOrEqual(hiddenOptions.frame.width,hiddenOptions.fittingSize.width)
            host.reloadLayout()
            func point(_ x:Double,_ y:Double) -> NSPoint { let p=d.viewport.transform.viewPoint(fromDocument:.init(x:x,y:y));return .init(x:p.x,y:p.y) }
            for (x,y) in [(50.0,50.0),(200,50),(50,200)] { canvas.selecting.down(point(x,y));canvas.selecting.up(point(x,y),shift:false) }
            XCTAssertEqual(d.polygonDraft.count,3);XCTAssertNil(d.pixelSelection);canvas.selecting.closePolygon();XCTAssertEqual(d.pixelSelection?.kind,.polygon)
            let selection=d.pixelSelection
            canvas.selecting.down(point(250,50));canvas.selecting.cancel();XCTAssertEqual(d.pixelSelection,selection);XCTAssertTrue(d.polygonDraft.isEmpty)
            try d.createMask();let controls=host.workspaceView.sidebar.adjustmentControls;controls.refresh(d,pipeline:p)
            for width in [260.0,300,420] {
                var layout=prefs.layout;layout.panelWidth=width;prefs.layout=layout;host.reloadLayout();controls.layoutSubtreeIfNeeded()
                for view in [controls.curve,controls.curvePreset,controls.maskActions,controls.editMask,controls.neutral,controls.before] { XCTAssertGreaterThan(view.frame.width,80);XCTAssertTrue(view.superview!.bounds.contains(view.frame)) }
            }
            controls.before.performClick(nil);XCTAssertTrue(d.showsBeforeAdjustments);controls.before.performClick(nil);XCTAssertFalse(d.showsBeforeAdjustments)
            XCTAssertEqual(d.model.layers.count,1);XCTAssertEqual(d.history.entries.count,1)
        }
    }
    func testIDPhotoOriginalCanRestorePixelsWithBlackMaskWhiteBrushAndUndo() async throws {
        let (source,p)=try await fixture(),original=try XCTUnwrap(source.assets.values.first)
        var settings=IDPhotoSettings();settings.method = .green;settings.background = .blue
        let raster=try await p.normalizedImage(original),result=try await IDPhotoEngine().asset(raster,settings:settings,ppi:300,name:"Tách nền")
        let d=try PhotoDocument.idPhoto(original:original,result:result,size:.threeByFour,matte:settings.matte,localization:L10n(choice:.vietnamese))
        let retained=try XCTUnwrap(d.model.layers.first { layer in if case .image(let id)=layer.content { return id == original.descriptor.id };return false })
        d.selectLayer(retained.id);try d.createMask();try d.changeMask(0)
        try d.perform(.visibility) { try $0.setVisibility(retained.id,true) };try d.perform(.reorder) { try $0.reorder(retained.id,to:$0.layers.count-1) }
        let hidden=d.model;d.foreground = .white;d.brushSettings.diameter=40;d.brushSettings.hardness=1
        let center=Point2D(x:Double(d.model.canvas.width)/2,y:Double(d.model.canvas.height)/2)
        try d.startPaint(at:center);d.finishPaint()
        let restored=try await p.renderDocument(model:d.model,assets:d.assets)
        let local=try retained.transform.inverted().applying(to:center)
        let expected=try helper.pixel(raster,Int(local.x),Int(local.y)),actual=try helper.pixel(restored,Int(center.x),Int(center.y))
        for i in 0..<4 { XCTAssertEqual(actual[i],expected[i],accuracy:0.02) }
        XCTAssertEqual(d.assets[original.descriptor.id]?.data,original.data)
        d.undoManager?.undo();XCTAssertEqual(d.model,hidden)
    }
    func testBlankMaskAtFractionalPreviewScaleDoesNotIntroduceDarkOrTransparentEdges() async throws {
        let p=ImagePipeline(),size=try CanvasSize(width:641,height:479),context=try ContentRasterizer.context(size)
        context.setFillColor(ContentRasterizer.color(.white));context.fill(CGRect(x:0,y:0,width:size.width,height:size.height))
        let asset=try await p.prepare(.clipboard(InvestigationSharing.pngBytes(XCTUnwrap(context.makeImage()),ppi:72),name:"Odd-sized white"),budget:ImportBudget())
        var model=try PhotoDocumentModel(name:"Mask preview",canvas:size,ppi:72)
        let id=try model.place(asset.descriptor,name:"White",above:nil),assets=[asset.descriptor.id:asset]
        var masked=model;try masked.setMask(id,ImageLayerMask(size:size))
        var viewport=ViewportState();viewport.resize(width:640,height:480,backingScale:1,canvas:size);viewport.setZoom(0.33)
        let a=try await p.render(model:model,assets:assets,viewport:viewport,samplingScale:0.75,lightweightClip:true)
        let b=try await p.render(model:masked,assets:assets,viewport:viewport,samplingScale:0.75,lightweightClip:true)
        XCTAssertEqual(bytes(a),bytes(b))
    }
    func testEssentialMaskCacheParityBudgetAndMeasuredWorkerLatency() async throws {
        let cached=ImagePipeline(),uncached=ImagePipeline(usesRasterCache:false)
        let (model,assets)=try await PerformanceRegressionTests().fixture(cached)
        var masked=model;let id=model.layers.first!.id;var mask=ImageLayerMask(size:model.canvas)
        mask.strokes=[.init(points:[.init(x:40,y:50),.init(x:200,y:70)],diameter:25,hardness:0.5,opacity:0.6,color:.black)]
        try masked.setMask(id,mask);var settings=ImageAdjustments();settings.curve=[0,0.3,0.55,0.8,1];settings.temperature=15;settings.sharpenAmount=40;try masked.setAdjustments(id,settings)
        var values:[String:[Double]]=["baseline":[],"essential":[]]
        for i in 0..<13 {
            for (name,snapshot) in [("baseline",model),("essential",masked)] {
                let start=ProcessInfo.processInfo.systemUptime;_=try await cached.renderDocument(model:snapshot,assets:assets)
                if i >= 3 { values[name]!.append((ProcessInfo.processInfo.systemUptime-start)*1000) }
            }
        }
        let a=try await cached.renderDocument(model:masked,assets:assets),b=try await uncached.renderDocument(model:masked,assets:assets)
        XCTAssertEqual(bytes(a),bytes(b));let cacheBytes=await cached.derivedCacheBytes;XCTAssertLessThanOrEqual(cacheBytes,192*1024*1024)
        let path=(0..<5).reduce(Bundle.main.bundleURL) { url,_ in url.deletingLastPathComponent() }.appendingPathComponent("essential-tool-tests")
        try FileManager.default.createDirectory(at:path,withIntermediateDirectories:true)
        let metrics:[String:Any]=["scope":"same synthetic 240x160 fixture, worker full-resolution warm render; not native FPS or process RAM", "samplesMS":values,"medianMS":values.mapValues { samples in let sorted=samples.sorted();return (sorted[(sorted.count-1)/2]+sorted[sorted.count/2])/2 },"derivedCacheBytes":cacheBytes,"maskPixelBytes":model.canvas.pixelCount,"cacheBudgetBytes":192*1024*1024,"cachedUncachedExactMatch":true]
        try JSONSerialization.data(withJSONObject:metrics,options:[.prettyPrinted,.sortedKeys]).write(to:path.appendingPathComponent("metrics.json"))
        await cached.retainCache(for:[]);let cleared=await cached.derivedCacheBytes;XCTAssertEqual(cleared,0)
    }
}
