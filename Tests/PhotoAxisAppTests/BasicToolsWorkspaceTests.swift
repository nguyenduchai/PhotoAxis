import AppKit
import XCTest
import PhotoAxisCore
@testable import PhotoAxis

@MainActor final class BasicToolsWorkspaceTests: XCTestCase {
    func testUnifiedBilingualLayoutLegacyPreferencesAndNativeLevelsGesture() async throws {
        for language in [InterfaceLanguage.vietnamese,.english] {
            let (d,p) = try await PaintLiveTests().fixture(), c = DocumentCoordinator(localization:L10n(choice:language),pipeline:p)
            try c.add(d)
            let suite = "ToolsLayout-"+UUID().uuidString, defaults = UserDefaults(suiteName:suite)!, prefs = WorkspacePreferences(defaults:defaults)
            // Old Full-mode settings must no longer reintroduce a second layout.
            defaults.set(false,forKey:"workspace.focused.v1")
            let host = WorkspaceWindowController(preferences:prefs,localization:L10n(choice:language),restoreFrame:false)
            defer { host.workspaceView.canvas.display(nil,pipeline:p); host.close(); c.remove(d.model.id); defaults.removePersistentDomain(forName:suite) }
            c.changed = { [weak host,weak c] in if let c { host?.workspaceView.refreshDocuments(c) } }
            host.showWindow(nil); host.window!.setFrame(NSRect(x:30,y:30,width:1100,height:700),display:true); host.reloadLayout(); host.workspaceView.refreshDocuments(c)
            let sidebar = host.workspaceView.sidebar
            // Properties (top) and Layers (bottom) are visible together; the bottom tabs switch Layers | History.
            XCTAssertEqual(sidebar.inspectorTabs.segmentCount,2); XCTAssertFalse(sidebar.adjustmentControls.isHidden); XCTAssertFalse(sidebar.layerList.isHidden)
            XCTAssertLessThanOrEqual(sidebar.adjustmentControls.frame.maxY,sidebar.splitter.frame.minY+1)
            XCTAssertGreaterThanOrEqual(sidebar.layerList.frame.minY,sidebar.splitter.frame.maxY)
            sidebar.inspectorTabs.selectedSegment = 1; sidebar.changeInspector(); host.workspaceView.layoutSubtreeIfNeeded()
            XCTAssertFalse(sidebar.historyList.isHidden); XCTAssertTrue(sidebar.layerList.isHidden); XCTAssertFalse(sidebar.adjustmentControls.isHidden)
            let beforeNavigation = d.model, state = d.history.stateID
            host.reloadLayout()
            XCTAssertEqual(sidebar.inspectorTabs.selectedSegment,1); XCTAssertFalse(sidebar.historyList.isHidden)
            // Colour controls moved to the tools-rail popover.
            XCTAssertFalse(sidebar.colorControls.isDescendant(of:sidebar)); XCTAssertTrue(host.workspaceView.tools.colorsButton.isEnabled)
            XCTAssertFalse(sidebar.collapseButton.isHidden)
            sidebar.collapseButton.performClick(nil); XCTAssertTrue(prefs.layout.panelCollapsed)
            host.togglePanel(); XCTAssertFalse(prefs.layout.panelCollapsed)
            XCTAssertEqual(sidebar.inspectorTabs.selectedSegment,1)
            sidebar.inspectorTabs.selectedSegment = 0; sidebar.changeInspector(); host.workspaceView.layoutSubtreeIfNeeded()
            XCTAssertEqual(d.model,beforeNavigation); XCTAssertEqual(d.history.stateID,state)
            XCTAssertFalse(sidebar.adjustmentControls.isHidden); XCTAssertFalse(sidebar.layerList.isHidden)
            for width in [260.0,300,420] {
                var layout = prefs.layout; layout.panelWidth = width; prefs.layout = layout; host.reloadLayout()
                XCTAssertTrue(sidebar.bounds.contains(sidebar.collapseButton.frame))
                XCTAssertFalse(sidebar.collapseButton.frame.intersects(sidebar.pageHelp.frame))
                XCTAssertTrue(sidebar.colorControls.superview!.bounds.contains(sidebar.colorControls.frame))
                XCTAssertTrue(sidebar.adjustmentControls.superview!.bounds.contains(sidebar.adjustmentControls.frame))
            }
            let controls = sidebar.adjustmentControls, slider = controls.sliders[5], window = host.window!
            let original = d.model
            // Scroll the gamma row into view, then use actual AppKit tracking methods.
            slider.scrollToVisible(slider.bounds)
            let cell = try XCTUnwrap(slider.cell as? NSSliderCell), knob = cell.knobRect(flipped:slider.isFlipped)
            let start = slider.convert(NSPoint(x:knob.midX,y:knob.midY),to:nil), end = slider.convert(NSPoint(x:slider.bounds.midX,y:knob.midY),to:nil)
            func event(_ kind:NSEvent.EventType,_ point:NSPoint) -> NSEvent {
                NSEvent.mouseEvent(with:kind,location:point,modifierFlags:[],timestamp:ProcessInfo.processInfo.systemUptime,windowNumber:window.windowNumber,context:nil,eventNumber:0,clickCount:1,pressure:1)!
            }
            slider.mouseDown(with:event(.leftMouseDown,start)); slider.mouseDragged(with:event(.leftMouseDragged,end))
            XCTAssertEqual(d.model,original); XCTAssertTrue(d.hasAdjustmentSession)
            slider.mouseUp(with:event(.leftMouseUp,end)); XCTAssertEqual(d.history.entries.count,1); XCTAssertFalse(d.hasSession)
            XCTAssertGreaterThan(d.model.layers[0].adjustments.gamma,2)
            for preset in QuickExportPreset.allCases {
                let sheet = ExportController(snapshot:d.snapshot(),pipeline:p,localization:L10n(choice:language)); sheet.usePreset(preset)
                XCTAssertTrue(sheet.window!.contentView!.bounds.contains(sheet.exportButton.frame)); XCTAssertEqual(try sheet.validated(),try preset.options(canvas:d.model.canvas,ppi:d.model.ppi)); sheet.cancel()
            }
        }
    }
    func testMarqueeCanvasCoordinatesTabIsolationAndShapeClipAfterDeselect() async throws {
        let (d,p) = try await PaintLiveTests().fixture(), canvas = WelcomeCanvasView(localization:L10n(choice:.english))
        canvas.frame = NSRect(x:0,y:0,width:800,height:600); canvas.display(d,pipeline:p)
        for _ in 0..<300 { if canvas.presentedModel == d.model { break }; try await Task.sleep(for:.milliseconds(10)) }
        XCTAssertEqual(canvas.presentedModel,d.model)
        canvas.selectTool(.marqueeEllipse)
        func view(_ x:Double,_ y:Double) -> NSPoint { let q = d.viewport.transform.viewPoint(fromDocument:.init(x:x,y:y)); return .init(x:q.x,y:q.y) }
        canvas.selecting.down(view(40,50)); canvas.selecting.drag(view(140,170),shift:true); canvas.selecting.up(view(140,170),shift:true)
        let selection = try XCTUnwrap(d.pixelSelection); XCTAssertEqual(selection.width,100,accuracy:0.001); XCTAssertEqual(selection.height,100,accuracy:0.001)
        canvas.selectTool(.brush); try d.startPaint(at:.init(x:80,y:90)); d.finishPaint()
        let selected = d.pixelSelection; canvas.pan(x:30,y:20); XCTAssertEqual(d.pixelSelection,selected)
        let other = PhotoDocument(model:try PhotoDocumentModel(name:"Other",canvas:d.model.canvas,ppi:72))
        canvas.display(other,pipeline:p); XCTAssertNil(other.pixelSelection); XCTAssertEqual(d.pixelSelection,selected)
        canvas.display(d,pipeline:p); XCTAssertEqual(d.pixelSelection,selected)
        d.pixelSelection = nil
        guard case .paint(let paint) = d.model.layers.last!.content else { return XCTFail("Missing Paint") }
        XCTAssertEqual(paint.strokes[0].selection,selection)
        try d.perform(.canvasSize) { try $0.canvasSize(CanvasSize(width:600,height:400),anchorX:0,anchorY:0) }; XCTAssertNil(d.pixelSelection)
        canvas.display(nil,pipeline:p)
    }
    func testNativeGuidesZoomBackingScaleOptionBypassAndAlignmentUndo() async throws {
        let (d,p) = try await PaintLiveTests().fixture(), canvas = WelcomeCanvasView(localization:L10n(choice:.english))
        let originalID = d.selectedLayerID!
        try d.perform(.transform) { try $0.setTransform(originalID,LayerGeometry.scale(x:0.2,y:0.2,around:.init(x:0,y:0))) }
        d.autoSelect = false; d.showTransformControls = false; d.activeTool = .move
        canvas.frame = NSRect(x:0,y:0,width:800,height:600); canvas.display(d,pipeline:p)
        for _ in 0..<300 { if canvas.presentedModel == d.model { break }; try await Task.sleep(for:.milliseconds(10)) }
        for bypass in [false,true] {
            let before = d.model
            func view(_ x:Double,_ y:Double) -> NSPoint { let q = d.viewport.transform.viewPoint(fromDocument:.init(x:x,y:y)); return .init(x:q.x,y:q.y) }
            canvas.editing.down(view(50,40),shift:false,bypassGuides:bypass)
            canvas.editing.dragged(view(53,42),shift:false,bypassGuides:bypass)
            let bounds = try d.presentedModel.bounds(of:originalID)
            XCTAssertEqual(bounds.x,bypass ? 3:0,accuracy:0.001); XCTAssertEqual(bounds.y,bypass ? 2:0,accuracy:0.001)
            if bypass { XCTAssertNil(d.activeGuides) } else { XCTAssertEqual(d.activeGuides?.vertical,0) }
            canvas.editing.up(view(53,42),shift:false,bypassGuides:bypass); XCTAssertNil(d.activeGuides)
            if d.model != before { d.undoManager?.undo() }
            canvas.display(d,pipeline:p)
            for _ in 0..<300 { if canvas.presentedModel == d.model { break }; try await Task.sleep(for:.milliseconds(10)) }
        }
        let before = d.model
        try d.alignSelected("right"); let b = try d.model.bounds(of:originalID); XCTAssertEqual(b.x+b.width,Double(d.model.canvas.width),accuracy:0.001)
        d.undoManager?.undo(); XCTAssertEqual(d.model,before)
        canvas.display(nil,pipeline:p)
    }
}
