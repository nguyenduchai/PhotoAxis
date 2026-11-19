import AppKit
import XCTest
import PhotoAxisCore
@testable import PhotoAxis

@MainActor final class OpenImageCursorTests: XCTestCase {
    private let loc = L10n(choice: .vietnamese)
    private func canvas() throws -> (WelcomeCanvasView,PhotoDocument) {
        let canvas = WelcomeCanvasView(localization:loc); canvas.frame = .init(x:0,y:0,width:500,height:400)
        let document = PhotoDocument(model:try PhotoDocumentModel(name:"Cursor",canvas:CanvasSize(width:300,height:200),ppi:72),localization:loc)
        canvas.display(document,pipeline:ImagePipeline()); return (canvas,document)
    }
    private func event(_ type: NSEvent.EventType, at point:NSPoint, flags:NSEvent.ModifierFlags = []) -> NSEvent {
        NSEvent.mouseEvent(with:type,location:point,modifierFlags:flags,timestamp:1,windowNumber:0,context:nil,eventNumber:1,clickCount:1,pressure:1)!
    }
    func testToolCursorImagesAreDistinctCachedAndSetActualAppKitHotspots() throws {
        let (canvas,document) = try canvas(), point = NSPoint(x:250,y:200)
        var hashes = Set<String>()
        let output = (0..<5).reduce(Bundle.main.bundleURL) { url, _ in url.deletingLastPathComponent() }.appendingPathComponent("ui8-cursors")
        try FileManager.default.createDirectory(at:output,withIntermediateDirectories:true)
        for tool in ToolKind.allCases {
            document.activeTool = tool
            canvas.cursorUpdate(with:event(.mouseMoved,at:point))
            let kind = canvas.cursorKind(at:point), cursor = CanvasCursors.cursor(kind)
            XCTAssertTrue(NSCursor.current === cursor); XCTAssertTrue(CanvasCursors.cursor(kind) === cursor)
            if case .tool = kind {
                XCTAssertEqual(cursor.hotSpot,NSPoint(x:5,y:5))
                let data = try XCTUnwrap(cursor.image.tiffRepresentation); hashes.insert(ImagePipeline.digest(data))
                let bitmap = try XCTUnwrap(NSBitmapImageRep(data:data))
                try XCTUnwrap(bitmap.representation(using:.png,properties:[:])).write(to:output.appendingPathComponent(tool.rawValue+".png"))
            }
        }
        XCTAssertEqual(hashes.count,ToolKind.allCases.count-3)
        document.activeTool = .zoom
        canvas.mouseMoved(with:event(.mouseMoved,at:point,flags:.option)); XCTAssertTrue(NSCursor.current === CanvasCursors.cursor(.zoomOut))
        document.activeTool = .cloneStamp
        canvas.mouseMoved(with:event(.mouseMoved,at:point,flags:.option)); XCTAssertTrue(NSCursor.current === CanvasCursors.cursor(.cloneSample))
        XCTAssertEqual(canvas.cursorKind(at:.init(x:-10,y:0)),.arrow)
        canvas.display(nil,pipeline:ImagePipeline()); XCTAssertEqual(canvas.cursorKind(at:point),.arrow)
    }
    func testCropTransformResizeHandDragAndSpaceReleaseRestoreCorrectCursor() throws {
        let (canvas,document) = try canvas()
        document.activeTool = .crop; try document.startCrop()
        canvas.cropOverlay.cropRect = .init(x:100,y:80,width:300,height:200)
        for (index,point) in canvas.cropOverlay.handles.enumerated() { XCTAssertEqual(canvas.cursorKind(at:point),.handle(index)) }
        XCTAssertEqual(canvas.cursorKind(at:.init(x:250,y:180)),.openHand)
        canvas.cropOverlay.cropRect = .init(x:2000,y:2000,width:300,height:200); canvas.resetCursorRects()
        document.cancelSession(); document.activeTool = .move
        canvas.overlay.showsHandles = true; canvas.overlay.selectionBounds = .init(x:50,y:40,width:100,height:80)
        // No editable layer means no transform handles take over the Move cursor.
        XCTAssertEqual(canvas.cursorKind(at:.init(x:50,y:40)),.tool(.move))
        document.activeTool = .hand
        let point = NSPoint(x:200,y:150)
        canvas.mouseDown(with:event(.leftMouseDown,at:point)); XCTAssertEqual(canvas.cursorKind(at:point),.closedHand)
        canvas.mouseUp(with:event(.leftMouseUp,at:point)); XCTAssertEqual(canvas.cursorKind(at:point),.openHand)
        document.activeTool = .brush
        let space = NSEvent.keyEvent(with:.keyDown,location:point,modifierFlags:[],timestamp:2,windowNumber:0,context:nil,characters:" ",charactersIgnoringModifiers:" ",isARepeat:false,keyCode:49)!
        canvas.keyDown(with:space); XCTAssertEqual(canvas.cursorKind(at:point),.openHand); XCTAssertTrue(canvas.paintCursor.isHidden)
        canvas.mouseDown(with:event(.leftMouseDown,at:point)); XCTAssertEqual(canvas.cursorKind(at:point),.closedHand)
        canvas.display(document,pipeline:canvas.imagePipeline!); XCTAssertTrue(canvas.paintCursor.isHidden)
        canvas.keyUp(with:space); XCTAssertEqual(canvas.cursorKind(at:point),.tool(.brush)); XCTAssertFalse(canvas.paintCursor.isHidden)
        canvas.mouseUp(with:event(.leftMouseUp,at:point))
    }
}
