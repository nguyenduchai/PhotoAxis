import AppKit
import XCTest
import PhotoAxisCore
@testable import PhotoAxis

@MainActor final class OpenFileRegressionTests: XCTestCase {
    private func fixture(_ name: String) -> URL { Bundle(for:Self.self).resourceURL!.appendingPathComponent("P02/"+name) }
    func testWarmImportKeepsEXIFColorAlphaSourceBytesAndUsesBoundedCache() async throws {
        let p = ImagePipeline()
        for name in ["grid-exif-6.jpg","alpha-edges.png","colors-display-p3.png"] {
            let url = fixture(name), original = try Data(contentsOf:url)
            let first = try await p.prepare(.file(url),budget:ImportBudget())
            let reference = try await p.normalizedImage(first), count = await p.importCacheHits
            let again = try await p.prepare(.file(url),budget:ImportBudget(knownSources:[first.descriptor.id]))
            let actual = try await p.normalizedImage(again), hits = await p.importCacheHits
            XCTAssertEqual(hits,count+1);XCTAssertEqual(again.data,original);XCTAssertEqual(again.descriptor,first.descriptor)
            XCTAssertEqual(again.ppi,first.ppi);XCTAssertEqual(again.importedFormat,first.importedFormat);XCTAssertFalse(again.importWasResized)
            XCTAssertEqual(reference.dataProvider?.data as Data?,actual.dataProvider?.data as Data?)
            let bytes = await p.cacheBytes;XCTAssertLessThanOrEqual(bytes,ImagePipeline.cacheLimit)
        }
        await p.retainCache(for:[]);let bytes = await p.cacheBytes;XCTAssertEqual(bytes,0)
    }
    func testWarmImportStillEnforcesQuotaCancellationAndEviction() async throws {
        let p = ImagePipeline(), url = fixture("grid-corners.png")
        let asset = try await p.prepare(.file(url),budget:ImportBudget())
        do { _ = try await p.prepare(.file(url),budget:ImportBudget(remainingPixels:1));XCTFail("Cache bypassed pixel quota") }
        catch { guard case ImageImportError.resizeRequired = error else { return XCTFail("Wrong quota error: \(error)") } }
        do { _ = try await p.prepare(.file(url),budget:ImportBudget(layerCount:50));XCTFail("Cache bypassed layer quota") }
        catch { XCTAssertEqual(error as? ImageImportError,.layerLimit) }
        let task = Task { await Task.yield();return try await p.prepare(.file(url),budget:ImportBudget(knownSources:[asset.descriptor.id])) }
        task.cancel();do { _ = try await task.value;XCTFail("Accepted cancelled import") } catch { XCTAssertTrue(error is CancellationError) }
        await p.retainCache(for:[]);let hits = await p.importCacheHits
        _ = try await p.prepare(.file(url),budget:ImportBudget());let after = await p.importCacheHits;XCTAssertEqual(after,hits)
        let tiny = ImagePipeline(decodedCacheLimit:1024)
        _ = try await tiny.prepare(.file(url),budget:ImportBudget());_ = try await tiny.prepare(.file(url),budget:ImportBudget())
        let tinyBytes = await tiny.cacheBytes, tinyHits = await tiny.importCacheHits;XCTAssertEqual(tinyBytes,0);XCTAssertEqual(tinyHits,0)
    }
    func testUnverifiedRendererCacheCannotSupplyPixelsForVerifiedImport() async throws {
        let referencePipeline = ImagePipeline(), url = fixture("grid-corners.png")
        let original = try await referencePipeline.prepare(.file(url),budget:ImportBudget())
        let reference = try await referencePipeline.normalizedImage(original)
        let forged = EmbeddedImage(descriptor:original.descriptor,data:try Data(contentsOf:fixture("alpha-edges.png")),name:"Unverified fixture",ppi:72,convertedToSDR:false)
        let pipeline = ImagePipeline();_ = try await pipeline.normalizedImage(forged)
        let imported = try await pipeline.prepare(.file(url),budget:ImportBudget())
        let actual = try await pipeline.normalizedImage(imported), hits = await pipeline.importCacheHits
        XCTAssertEqual(imported.data,original.data);XCTAssertEqual(hits,0)
        XCTAssertTrue(actual.dataProvider?.data as Data? == reference.dataProvider?.data as Data?,"Unverified renderer pixels cannot replace decoded source pixels")
        let projects = ImagePipeline();_ = try await projects.normalizedImage(forged)
        let validated = try await projects.validateEmbedded(original.data,descriptor:original.descriptor,ppi:original.ppi)
        let projectImage = try await projects.normalizedImage(validated)
        XCTAssertTrue(projectImage.dataProvider?.data as Data? == reference.dataProvider?.data as Data?,"Verified project assets must also bypass an unverified cached bitmap")
    }
    func testChangedOrCorruptFileNeverReusesOldPixelsAndEmbeddedBytesStayOwned() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString);try FileManager.default.createDirectory(at:folder,withIntermediateDirectories:true)
        defer { try? FileManager.default.removeItem(at:folder) }
        let url = folder.appendingPathComponent("Nguồn thay đổi.png"), firstData = try Data(contentsOf:fixture("grid-corners.png")), secondData = try Data(contentsOf:fixture("alpha-edges.png"))
        try firstData.write(to:url);let p = ImagePipeline(), first = try await p.prepare(.file(url),budget:ImportBudget())
        try secondData.write(to:url);let second = try await p.prepare(.file(url),budget:ImportBudget())
        XCTAssertNotEqual(second.descriptor.id,first.descriptor.id);XCTAssertEqual(first.data,firstData);XCTAssertEqual(second.data,secondData)
        try Data(firstData.prefix(40)).write(to:url)
        do { _ = try await p.prepare(.file(url),budget:ImportBudget());XCTFail("Accepted truncated image via old cache") } catch {}
        XCTAssertEqual(first.data,firstData);XCTAssertEqual(second.data,secondData)
    }
    func testOpenedImageIsAlreadySavedAtFirstWorkspaceNotification() async throws {
        let c = DocumentCoordinator(localization:L10n(choice:.vietnamese)), url = fixture("grid-exif-6.jpg")
        var changes = 0, dirty:[Bool] = []
        c.changed = { changes += 1;if let document=c.active { dirty.append(document.isDocumentEdited) } }
        c.startImport([.file(url)],into:nil)
        for _ in 0..<1000 { if !c.isImporting { break };try await Task.sleep(for:.milliseconds(2)) }
        XCTAssertFalse(c.isImporting);XCTAssertEqual(c.documents.count,1);XCTAssertLessThanOrEqual(changes,3)
        XCTAssertFalse(dirty.isEmpty);XCTAssertTrue(dirty.allSatisfy { !$0 });XCTAssertEqual(c.active?.saveFormat,.jpeg)
        XCTAssertEqual(c.active?.model.canvas,try CanvasSize(width:480,height:640));c.remove(c.activeID!)
    }
}
