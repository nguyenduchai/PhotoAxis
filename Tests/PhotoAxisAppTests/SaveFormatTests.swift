import AppKit
import ImageIO
import UniformTypeIdentifiers
import XCTest
import PhotoAxisCore
@testable import PhotoAxis

@MainActor final class SaveFormatTests: XCTestCase {
    func root() throws -> URL {
        let root=FileManager.default.temporaryDirectory.appendingPathComponent("PhotoAxis-Save-"+UUID().uuidString)
        try FileManager.default.createDirectory(at:root,withIntermediateDirectories:true);return root
    }
    func open(_ url:URL,_ coordinator:DocumentCoordinator) async throws -> PhotoDocument {
        coordinator.startImport([.file(url)],into:nil);await coordinator.importTask?.value
        return try XCTUnwrap(coordinator.active)
    }
    func fixture(_ name:String) -> URL { Bundle(for:Self.self).resourceURL!.appendingPathComponent("P02/"+name) }
    func crop(_ d:PhotoDocument) throws { try d.perform(.crop) { try $0.crop(to:.init(x:20,y:20,width:80,height:60)) } }
    func rasterInput(_ format:DocumentFileFormat,to url:URL) async throws {
        let p=ImagePipeline(),a=try await p.prepare(.file(fixture("alpha-edges.png")),budget:ImportBudget())
        let d=PhotoDocument(model:try PhotoDocumentModel(name:"input",canvas:a.descriptor.size,ppi:144))
        try d.place(a,recordHistory:false)
        try await ExportStore(pipeline:p).saveImage(d.snapshot(),format:format,quality:95,to:url)
    }
    func testOpenedRasterCommandSaveKeepsActualFormatPathPixelsPPIAndUndo() async throws {
        let root=try root();defer { try? FileManager.default.removeItem(at:root) }
        for (format,ext) in [(DocumentFileFormat.png,"png"),(.jpeg,"jpg"),(.jpeg,"jpeg"),(.jpeg,"JPG"),(.heic,"heic"),(.heic,"heif")] {
            let url=root.appendingPathComponent("Ảnh gốc."+ext);try await rasterInput(format,to:url)
            let coordinator=DocumentCoordinator(localization:L10n(choice:.vietnamese)),d=try await open(url,coordinator)
            defer { coordinator.documents.forEach { coordinator.remove($0.model.id) } }
            XCTAssertEqual(d.fileURL,url);XCTAssertEqual(d.saveFormat,format);XCTAssertFalse(d.isDocumentEdited)
            let original=try Data(contentsOf:url),assets=d.assets.mapValues(\.data)
            try crop(d);let snapshot=d.snapshot(),historyCount=d.history.entries.count,historyCursor=d.history.cursor
            let saved=await coordinator.save(d,saveAs:false);XCTAssertTrue(saved);XCTAssertFalse(d.isDocumentEdited)
            XCTAssertEqual(d.fileURL,url);XCTAssertEqual(d.model,snapshot.model);XCTAssertEqual(d.history.entries.count,historyCount);XCTAssertEqual(d.history.cursor,historyCursor)
            XCTAssertEqual(d.assets.mapValues(\.data),assets);XCTAssertNotEqual(try Data(contentsOf:url),original)
            let source=try XCTUnwrap(CGImageSourceCreateWithURL(url as CFURL,nil)),image=try XCTUnwrap(CGImageSourceCreateImageAtIndex(source,0,nil))
            XCTAssertEqual(DocumentFileFormat.forImageType(CGImageSourceGetType(source) as String?),format)
            XCTAssertEqual(image.width,80);XCTAssertEqual(image.height,60)
            let properties=try XCTUnwrap(CGImageSourceCopyPropertiesAtIndex(source,0,nil) as? [CFString:Any])
            XCTAssertEqual(properties[kCGImagePropertyDPIWidth] as? Double ?? 0,144,accuracy:0.03)
            XCTAssertNil(properties[kCGImagePropertyGPSDictionary]);XCTAssertNotNil(image.colorSpace)
            if format == .png || format == .heic { XCTAssertLessThan(try ContentEditingTests().pixel(image,40,30)[3],0.99,"Alpha preserved in \(format)") }
            else { XCTAssertEqual(try ContentEditingTests().pixel(image,40,30)[3],1) }
            d.undoManager?.undo();XCTAssertTrue(d.isDocumentEdited);d.undoManager?.redo();XCTAssertFalse(d.isDocumentEdited)
        }
    }
    func testUnchangedJPEGSaveDoesNotRecompressAndOpeningAgainSelectsSameTab() async throws {
        let root=try root();defer { try? FileManager.default.removeItem(at:root) }
        let url=root.appendingPathComponent("unchanged.jpeg");try await rasterInput(.jpeg,to:url)
        let c=DocumentCoordinator(localization:L10n(choice:.english)),d=try await open(url,c),bytes=try Data(contentsOf:url),revision=d.saveFileRevision
        let saved=await c.save(d,saveAs:false);XCTAssertTrue(saved);XCTAssertEqual(try Data(contentsOf:url),bytes);XCTAssertEqual(d.saveFileRevision,revision)
        let reopened=try await open(url,c);XCTAssertTrue(reopened === d);XCTAssertEqual(c.documents.count,1)
        c.remove(d.model.id)
    }
    func testSaveAsChangesSubsequentSaveFormatAndProjectKeepsEditableLayers() async throws {
        let root=try root();defer { try? FileManager.default.removeItem(at:root) }
        let input=root.appendingPathComponent("start.png");try await rasterInput(.png,to:input)
        let c=DocumentCoordinator(localization:L10n(choice:.english)),d=try await open(input,c),original=try Data(contentsOf:input)
        try d.duplicateSelected();let model=d.model,assets=d.assets.mapValues(\.data)
        let project=root.appendingPathComponent("editable.paxis"),saved=await c.save(d,saveAs:true,destination:project)
        XCTAssertTrue(saved);XCTAssertEqual(d.saveFormat,.project);XCTAssertEqual(d.fileURL,project)
        let loaded=try await c.projectStore.open(project);XCTAssertEqual(loaded.model,model);XCTAssertEqual(loaded.assets.mapValues(\.data),assets)
        try d.perform(.rename) { try $0.rename(d.selectedLayerID!,to:"Second save") }
        let second=await c.save(d,saveAs:false);XCTAssertTrue(second)
        let newest=try await c.projectStore.open(project);XCTAssertEqual(newest.model,d.model)
        let jpeg=root.appendingPathComponent("flattened.jpeg"),third=await c.save(d,saveAs:true,destination:jpeg)
        XCTAssertTrue(third);XCTAssertEqual(d.saveFormat,.jpeg);XCTAssertEqual(d.displayName,"flattened.jpeg")
        try crop(d);let fourth=await c.save(d,saveAs:false);XCTAssertTrue(fourth)
        XCTAssertEqual(DocumentFileFormat.forImageType(CGImageSourceGetType(CGImageSourceCreateWithURL(jpeg as CFURL,nil)!) as String?),.jpeg)
        XCTAssertEqual(try Data(contentsOf:input),original);XCTAssertEqual(d.model.layers.count,2)
        c.remove(d.model.id)
    }
    func testFailedReadOnlyUnsupportedAndExternallyChangedSaveKeepsDirtyStateAndDestination() async throws {
        let root=try root();defer { try? FileManager.default.removeItem(at:root) }
        let url=root.appendingPathComponent("protected.png");try await rasterInput(.png,to:url)
        let c=DocumentCoordinator(localization:L10n(choice:.english)),d=try await open(url,c)
        var reports:[String]=[];c.report={reports.append($0)};try crop(d)
        let original=try Data(contentsOf:url),state=d.history.stateID
        try FileManager.default.setAttributes([.posixPermissions:0o444],ofItemAtPath:url.path)
        let readOnly=await c.save(d,saveAs:false);XCTAssertFalse(readOnly);XCTAssertEqual(try Data(contentsOf:url),original)
        try FileManager.default.setAttributes([.posixPermissions:0o600],ofItemAtPath:url.path)
        let bad=root.appendingPathComponent("not-supported.gif"),invalid=await c.save(d,saveAs:true,destination:bad)
        XCTAssertFalse(invalid);XCTAssertFalse(FileManager.default.fileExists(atPath:bad.path));XCTAssertEqual(d.fileURL,url)
        let other=Data("external replacement must survive".utf8);try other.write(to:url,options:.atomic)
        let changed=await c.save(d,saveAs:false);XCTAssertFalse(changed);XCTAssertEqual(try Data(contentsOf:url),other)
        XCTAssertTrue(d.isDocumentEdited);XCTAssertEqual(d.history.stateID,state);XCTAssertEqual(d.saveFormat,.png)
        XCTAssertTrue(reports.contains(L10n(choice:.english).text("save.changedFile")))
        let alternate=root.appendingPathComponent("safe-copy.png"),copy=await c.save(d,saveAs:true,destination:alternate)
        XCTAssertTrue(copy);XCTAssertEqual(try Data(contentsOf:url),other);XCTAssertFalse(d.isDocumentEdited)
        c.remove(d.model.id)
    }
    func testExternalChangeAtAtomicCommitAndCancellationPreserveExistingFile() async throws {
        let root=try root();defer { try? FileManager.default.removeItem(at:root) }
        let url=root.appendingPathComponent("racing.png");try await rasterInput(.png,to:url)
        let c=DocumentCoordinator(localization:L10n(choice:.english)),d=try await open(url,c),snapshot=d.snapshot(),expected=d.saveFileRevision
        let external=Data("external writer".utf8)
        do { try await c.exportStore.saveImage(snapshot,format:.png,quality:90,to:url,beforeCommit:{
            try external.write(to:url,options:.atomic);try FileSaveRevision.check(url,expected:expected)
        });XCTFail("External change overwritten") } catch { XCTAssertTrue(error is DocumentSaveError) }
        XCTAssertEqual(try Data(contentsOf:url),external)
        do { try await c.exportStore.saveImage(snapshot,format:.png,quality:90,to:url,beforeCommit:{throw CancellationError()});XCTFail("Cancellation committed") } catch { XCTAssertTrue(error is CancellationError) }
        XCTAssertEqual(try Data(contentsOf:url),external)
        XCTAssertFalse(try FileManager.default.contentsOfDirectory(atPath:root.path).contains { $0.hasPrefix(".photoaxis-") })
        c.remove(d.model.id)
    }
    func testSaveCannotOverwriteAnotherOpenTabAndPlaceDoesNotChangeTargetFormat() async throws {
        let root=try root();defer { try? FileManager.default.removeItem(at:root) }
        let png=root.appendingPathComponent("A.png"),jpg=root.appendingPathComponent("B.jpg")
        try await rasterInput(.png,to:png);try await rasterInput(.jpeg,to:jpg)
        let c=DocumentCoordinator(localization:L10n(choice:.english)),a=try await open(png,c),b=try await open(jpg,c),original=try Data(contentsOf:jpg)
        try crop(a);let blocked=await c.save(a,saveAs:true,destination:jpg);XCTAssertFalse(blocked);XCTAssertEqual(try Data(contentsOf:jpg),original)
        XCTAssertTrue(a.isDocumentEdited);XCTAssertFalse(b.isDocumentEdited)
        c.select(a.model.id);c.startImport([.file(jpg)],into:a.model.id);await c.importTask?.value
        XCTAssertEqual(a.fileURL,png);XCTAssertEqual(a.saveFormat,.png);XCTAssertEqual(a.model.layers.count,2)
        c.documents.forEach { c.remove($0.model.id) }
    }
    func testClipboardUsesPNGNewDocumentUsesProjectAndSaveAsPanelSwitchesFormatInBothLanguages() async throws {
        for language in [InterfaceLanguage.vietnamese,.english] {
            let loc=L10n(choice:language),c=DocumentCoordinator(localization:loc)
            try c.create(name:"New",size:CanvasSize(width:20,height:20),ppi:72,background:.white)
            XCTAssertEqual(c.active?.saveFormat,.project);XCTAssertNil(c.active?.fileURL)
            c.remove(c.active!.model.id)
            c.startImport([.clipboard(try Data(contentsOf:fixture("alpha-edges.png")),name:"Clipboard")],into:nil);await c.importTask?.value
            XCTAssertEqual(c.active?.saveFormat,.png);XCTAssertTrue(c.active!.isDocumentEdited);XCTAssertNil(c.active?.fileURL)
            let panel=NSSavePanel();panel.nameFieldStringValue="Ảnh kiểm thử.jpeg"
            let accessory=DocumentSaveAccessory(panel:panel,selected:.jpeg,localization:loc);panel.accessoryView=accessory
            XCTAssertEqual(panel.allowedContentTypes,[.jpeg]);XCTAssertEqual(panel.message,loc.text("save.imageHelp"))
            accessory.format.selectItem(at:0);accessory.format.sendAction(accessory.format.action,to:accessory)
            XCTAssertEqual(accessory.selectedFormat,.project);XCTAssertEqual(panel.nameFieldStringValue,"Ảnh kiểm thử.paxis")
            XCTAssertEqual(panel.message,loc.text("project.saveHelp"));XCTAssertEqual(panel.allowedContentTypes,DocumentFileFormat.project.contentTypes)
            c.remove(c.active!.model.id)
        }
    }
    func testSymlinkOpenSavesRealImageWithoutReplacingLink() async throws {
        let root=try root();defer { try? FileManager.default.removeItem(at:root) }
        let target=root.appendingPathComponent("real.png"),link=root.appendingPathComponent("link.png")
        try await rasterInput(.png,to:target);try FileManager.default.createSymbolicLink(at:link,withDestinationURL:target)
        let c=DocumentCoordinator(localization:L10n(choice:.english)),d=try await open(link,c)
        XCTAssertEqual(d.fileURL,target);try crop(d);let saved=await c.save(d,saveAs:false);XCTAssertTrue(saved)
        XCTAssertEqual(try FileManager.default.destinationOfSymbolicLink(atPath:link.path),target.path)
        XCTAssertEqual(CGImageSourceCreateImageAtIndex(CGImageSourceCreateWithURL(target as CFURL,nil)!,0,nil)!.width,80)
        c.remove(d.model.id)
    }
    func testConsentedOversizedImportStaysDirtyUntilSavingReducedImage() async throws {
        let root=try root();defer { try? FileManager.default.removeItem(at:root) }
        let url=root.appendingPathComponent("oversized.png")
        let encoded=await Task.detached {
            guard let context=CGContext(data:nil,width:8100,height:2,bitsPerComponent:8,bytesPerRow:0,space:CGColorSpace(name:CGColorSpace.sRGB)!,bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue),
                  let image=context.makeImage(),let destination=CGImageDestinationCreateWithURL(url as CFURL,UTType.png.identifier as CFString,1,nil) else { return false }
            CGImageDestinationAddImage(destination,image,nil);return CGImageDestinationFinalize(destination)
        }.value
        XCTAssertTrue(encoded)
        let c=DocumentCoordinator(localization:L10n(choice:.english));c.confirmResize={_ in true}
        let d=try await open(url,c);XCTAssertTrue(d.isDocumentEdited);XCTAssertEqual(d.saveFormat,.png)
        XCTAssertEqual(d.model.canvas.width,8000)
        let saved=await c.save(d,saveAs:false);XCTAssertTrue(saved);XCTAssertFalse(d.isDocumentEdited)
        let source=try XCTUnwrap(CGImageSourceCreateWithURL(url as CFURL,nil)),image=try XCTUnwrap(CGImageSourceCreateImageAtIndex(source,0,nil))
        XCTAssertEqual(image.width,8000);c.remove(d.model.id)
    }
}
