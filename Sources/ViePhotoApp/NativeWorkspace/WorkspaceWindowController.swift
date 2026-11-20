import AppKit
import ViePhotoCore

@MainActor
final class WorkspaceWindowController: NSWindowController {
    let workspaceView: WorkspaceView
    let preferences: WorkspacePreferences
    var stateChanged: (() -> Void)?

    init(preferences: WorkspacePreferences, localization: L10n, restoreFrame: Bool = true) {
        self.preferences = preferences
        workspaceView = WorkspaceView(preferences: preferences, localization: localization)
        // Full-size content: the canvas runs under the transparent titlebar and every piece of
        // chrome floats over it as Liquid Glass.
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1280, height: 778),
                              styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView], backing: .buffered, defer: false)
        window.title = "ViePhoto"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.titlebarSeparatorStyle = .none
        // An empty unified toolbar gives the tall titlebar, so the traffic lights sit on the
        // same line as the 40 pt glass capsules.
        let toolbar = NSToolbar(identifier: "ViePhoto.Workspace.Toolbar")
        toolbar.allowsUserCustomization = false; toolbar.displayMode = .iconOnly
        window.toolbar = toolbar; window.toolbarStyle = .unified
        window.identifier = .init("workspace.window")
        window.tabbingMode = .disallowed
        window.minSize = NSSize(width: 1100, height: 700)
        window.isReleasedWhenClosed = false
        window.backgroundColor = WorkspaceStyle.canvas
        window.contentView = workspaceView
        window.setFrame(NSRect(x: 0, y: 0, width: 1280, height: 800), display: false)
        window.center()
        if restoreFrame { window.setFrameAutosaveName("ViePhoto.Workspace") }
        super.init(window: window)
        workspaceView.layoutChanged = { [weak self] in self?.stateChanged?() }
    }
    required init?(coder: NSCoder) { fatalError("Use init(preferences:localization:)") }

    func reloadLayout() { workspaceView.updatePresentationPreferences(); workspaceView.needsLayout = true; workspaceView.layoutSubtreeIfNeeded(); stateChanged?() }
    @objc func resetWorkspace() { preferences.resetPresentation(); workspaceView.chromeHidden = false; reloadLayout() }
    @objc func toggleToolsColumns() {
        var layout = preferences.layout; layout.toolColumns = layout.toolColumns == 1 ? 2 : 1; preferences.layout = layout
        reloadLayout()
    }
    @objc func togglePanel() {
        var layout = preferences.layout; layout.panelCollapsed.toggle(); preferences.layout = layout
        workspaceView.chromeHidden = false; reloadLayout()
    }
    @objc func toggleRulers() {
        var layout = preferences.layout; layout.rulersVisible.toggle(); preferences.layout = layout; reloadLayout()
    }
    @objc func toggleChrome() { workspaceView.chromeHidden.toggle(); reloadLayout() }
}

/// Liquid Glass workspace: a full-bleed canvas with floating glass surfaces on an 8 pt grid.
/// Toolbar line (title · tool options · undo/redo · Quick Export) is centred on the traffic
/// lights; the tool rail, tabs and inspector share one top edge; status and inspector share
/// the bottom edge; the canvas fits and centres inside the area they leave uncovered.
@MainActor
final class WorkspaceView: SurfaceView {
    enum Glass {
        static let margin: CGFloat = 16, gap: CGFloat = 12, bar: CGFloat = 40, row: CGFloat = 38
    }
    private(set) var presentation: NSView?
    let presentationHost = SurfaceView(color: .clear)
    let returnToEditor: NSButton
    private var presentationContext: String?
    var presentationDismissed: (() -> Void)?
    let optionsBar: OptionsBarView
    let tools: ToolsRailView
    let sidebar: SidebarView
    let canvas: WelcomeCanvasView
    let divider = SidebarDivider(frame: .zero)
    let tabBar = DocumentTabsView()
    let statusBar = SurfaceView(color: .clear)
    let horizontalRuler = RulerView(vertical: false)
    let verticalRuler = RulerView(vertical: true)
    let rulerCorner = SurfaceView(color: .clear)
    let rulerUnitLabel = WorkspaceStyle.label("px",size:10,secondary:true)
    let restorePanelButton: WorkspaceButton
    // Floating glass surfaces.
    let dragStrip = WindowDragStrip()
    /// Shown while no document is open; replaces the tools rail and inspector.
    let home: HomeView
    let titleGlass = GlassSurface(cornerRadius: 20, identifier: "workspace.glass.title")
    let optionsGlass = GlassSurface(cornerRadius: 20, identifier: "workspace.glass.options")
    let historyGlass = GlassSurface(cornerRadius: 20, identifier: "workspace.glass.history")
    let exportGlass = GlassSurface(cornerRadius: 20, identifier: "workspace.glass.export")
    let tabsGlass = GlassSurface(cornerRadius: 19, identifier: "workspace.glass.tabs")
    let railGlass = GlassSurface(cornerRadius: 29, identifier: "workspace.glass.tools")
    let inspectorGlass = GlassSurface(cornerRadius: 26, identifier: "workspace.glass.inspector")
    let statusGlass = GlassSurface(cornerRadius: 20, identifier: "workspace.glass.status")
    let restoreGlass = GlassSurface(cornerRadius: 20, identifier: "workspace.glass.restore")
    let horizontalRulerGlass = GlassSurface(cornerRadius: 10, identifier: "workspace.glass.rulerH")
    let verticalRulerGlass = GlassSurface(cornerRadius: 10, identifier: "workspace.glass.rulerV")
    let rulerCornerGlass = GlassSurface(cornerRadius: 10, identifier: "workspace.glass.rulerCorner")
    let documentTitle = WorkspaceStyle.label("", size: 13)
    let documentSubtitle = WorkspaceStyle.label("", size: 11, secondary: true)
    let undoButton: WorkspaceButton
    let redoButton: WorkspaceButton
    let zoomOutButton: WorkspaceButton
    let zoomInButton: WorkspaceButton
    let fitButton: NSButton
    private let statusSeparators = [NSView(), NSView()]
    private let tabLabel: NSTextField
    private let statusLabel: NSTextField
    private var taskProgress: String?
    let zoomLabel: NSTextField
    let cancelImportButton: NSButton
    private let localization: L10n
    weak var coordinator: DocumentCoordinator?
    private let colorLabel: NSTextField
    private let collapsedRail = SurfaceView(color: .clear)
    let preferences: WorkspacePreferences
    /// Colour controls live in a popover from the tools rail, not in the properties panel.
    let colorPopover = NSPopover()
    private let colorPopoverContent = SurfaceView(color: .clear)
    var chromeHidden = false { didSet { needsLayout = true } }
    var layoutChanged: (() -> Void)?

    init(preferences: WorkspacePreferences, localization: L10n) {
        self.preferences = preferences
        self.localization = localization
        returnToEditor = NSButton(title: localization.text("workspace.returnEditor"), target: nil, action: nil)
        cancelImportButton = NSButton(title: localization.text("import.cancel"), target: nil, action: nil)
        optionsBar = OptionsBarView(localization: localization)
        tools = ToolsRailView(localization: localization)
        sidebar = SidebarView(localization: localization)
        sidebar.adjustmentControls.preferences = preferences; sidebar.colorControls.preferences = preferences
        canvas = WelcomeCanvasView(localization: localization)
        tabLabel = WorkspaceStyle.label(localization.text("workspace.empty"), size: 11, secondary: true)
        statusLabel = WorkspaceStyle.label(localization.text("workspace.empty"), size: 12, secondary: true)
        statusLabel.identifier = .init("workspace.taskStatus")
        zoomLabel = NSTextField(string: "— %")
        zoomLabel.font = .systemFont(ofSize: 12, weight: .semibold); zoomLabel.isEnabled = false
        zoomLabel.isBordered = false; zoomLabel.drawsBackground = false; zoomLabel.alignment = .center; zoomLabel.focusRingType = .none
        zoomLabel.setAccessibilityLabel(localization.text("view.zoom"))
        colorLabel = WorkspaceStyle.label("sRGB", size: 12, secondary: true)
        restorePanelButton = WorkspaceButton(title: localization.text("workspace.expandPanels"), symbol: "sidebar.right")
        undoButton = WorkspaceButton(title: localization.text("action.undo"), symbol: "arrow.uturn.backward")
        redoButton = WorkspaceButton(title: localization.text("action.redo"), symbol: "arrow.uturn.forward")
        zoomOutButton = WorkspaceButton(title: localization.text("view.zoomOut"), symbol: "minus")
        zoomInButton = WorkspaceButton(title: localization.text("view.zoomIn"), symbol: "plus")
        fitButton = NSButton(title: localization.text("view.fit"), target: nil, action: nil)
        home = HomeView(localization: localization, recents: RecentDocuments(defaults: preferences.userDefaults))
        super.init(color: WorkspaceStyle.canvas)
        identifier = .init("workspace.root")
        canvas.toggleChrome = { [weak self] in self?.chromeHidden.toggle(); self?.layoutChanged?() }
        tools.changeColumns = { [weak self] in
            guard let self else { return }
            var layout = preferences.layout; layout.toolColumns = layout.toolColumns == 1 ? 2 : 1
            preferences.layout = layout; needsLayout = true; layoutChanged?()
        }
        sidebar.collapse = { [weak self] in self?.setCollapsed(true) }
        restorePanelButton.target = self; restorePanelButton.action = #selector(expandPanel)
        restorePanelButton.toolTip = localization.text("workspace.expandPanels"); restorePanelButton.cornerRadius = 16
        divider.setAccessibilityLabel(localization.text("settings.panelWidth"))
        divider.setAccessibilityElement(true)
        divider.toolTip = localization.text("workspace.resizeHelp")
        divider.resize = { [weak self] width in
            guard let self else { return }
            // Measured from the window edge; the inspector floats one margin inside it.
            var layout = preferences.layout; layout.panelWidth = width - Glass.margin; preferences.layout = layout
            needsLayout = true; layoutChanged?()
        }
        // Back to front: canvas, titlebar drag strip, then the glass surfaces.
        addSubview(canvas); addSubview(dragStrip); addSubview(home)
        presentationHost.isHidden = true; addSubview(presentationHost)
        for glass in [rulerCornerGlass, horizontalRulerGlass, verticalRulerGlass, railGlass, tabsGlass, inspectorGlass, restoreGlass,
                      statusGlass, titleGlass, optionsGlass, historyGlass, exportGlass] { addSubview(glass) }
        addSubview(divider)
        rulerCornerGlass.content.addSubview(rulerCorner); rulerCorner.addSubview(rulerUnitLabel); rulerUnitLabel.alignment = .center
        horizontalRulerGlass.content.addSubview(horizontalRuler); verticalRulerGlass.content.addSubview(verticalRuler)
        railGlass.content.addSubview(tools)
        tabsGlass.content.addSubview(tabBar); tabBar.addSubview(tabLabel); tabLabel.isHidden = true
        inspectorGlass.content.addSubview(sidebar)
        restoreGlass.content.addSubview(collapsedRail); collapsedRail.addSubview(restorePanelButton)
        titleGlass.content.addSubview(documentTitle); titleGlass.content.addSubview(documentSubtitle)
        documentTitle.font = .systemFont(ofSize: 13, weight: .semibold); documentTitle.identifier = .init("workspace.documentTitle")
        documentSubtitle.identifier = .init("workspace.documentSubtitle")
        // Long file names are shortened in the middle so the extension stays visible.
        documentTitle.lineBreakMode = .byTruncatingMiddle
        optionsGlass.content.addSubview(optionsBar)
        historyGlass.content.addSubview(undoButton); historyGlass.content.addSubview(redoButton)
        for button in [undoButton, redoButton] { button.cornerRadius = 16; button.target = self }
        undoButton.action = #selector(undo); redoButton.action = #selector(redo)
        undoButton.toolTip = localization.text("action.undo"); redoButton.toolTip = localization.text("action.redo")
        // Quick Export: the one prominent action on the toolbar line (tinted glass).
        optionsBar.exportButton.removeFromSuperview(); exportGlass.content.addSubview(optionsBar.exportButton)
        optionsBar.exportButton.isBordered = false; optionsBar.exportButton.font = .systemFont(ofSize: 13, weight: .semibold)
        exportGlass.tint = .controlAccentColor
        statusGlass.content.addSubview(statusBar)
        updatePresentationPreferences()
        returnToEditor.target = self; returnToEditor.action = #selector(dismissPresentation)
        returnToEditor.setAccessibilityIdentifier("workspace.returnEditor")
        if #available(macOS 26.0, *) { returnToEditor.bezelStyle = .glass; fitButton.bezelStyle = .glass }
        else { returnToEditor.bezelStyle = .rounded; fitButton.bezelStyle = .rounded }
        presentationHost.addSubview(returnToEditor)
        zoomLabel.target = self; zoomLabel.action = #selector(changeZoom)
        zoomOutButton.target = self; zoomOutButton.action = #selector(zoomOut)
        zoomInButton.target = self; zoomInButton.action = #selector(zoomIn)
        for button in [zoomOutButton, zoomInButton] { button.cornerRadius = 15 }
        zoomOutButton.toolTip = localization.text("view.zoomOut"); zoomInButton.toolTip = localization.text("view.zoomIn")
        fitButton.target = self; fitButton.action = #selector(fitCanvas); fitButton.font = .systemFont(ofSize: 12); fitButton.controlSize = .small
        cancelImportButton.target = self; cancelImportButton.action = #selector(cancelImport)
        cancelImportButton.bezelStyle = .rounded; cancelImportButton.isHidden = true
        optionsBar.paintSettingsChanged = { [weak self] in
            if let self, let p = canvas.paintCursor.point { canvas.painting.cursor(p) }
        }
        optionsBar.paintAlignmentChanged = { [weak self] in self?.canvas.painting.resetAlignment() }
        optionsBar.focusCanvas = { [weak self] in self?.window?.makeFirstResponder(self?.canvas) }
        optionsBar.fitCanvas = { [weak canvas] in canvas?.fit() }
        optionsBar.actualPixels = { [weak canvas] in canvas?.zoom(to: 1) }
        sidebar.editContent={ [weak self] id in self?.canvas.contentEditing.edit(id) }
        canvas.contentEditing.focusProperties={ [weak self] in
            guard let self else{return};sidebar.showPage(0);sidebar.changeInspector()
            if preferences.layout.panelCollapsed{setCollapsed(false);layoutSubtreeIfNeeded()}
            layoutSubtreeIfNeeded()
            sidebar.contentControls.focusContentEditor()
        }
        sidebar.contentControls.propertiesEditor.focusCanvas={ [weak self] in self?.window?.makeFirstResponder(self?.canvas) }
        canvas.viewportChanged = { [weak self] in self?.updateNavigation() }
        colorPopoverContent.frame = NSRect(x: 0, y: 0, width: 268, height: ColorControlsView.preferredHeight + 24)
        sidebar.colorControls.frame = colorPopoverContent.bounds.insetBy(dx: 12, dy: 12)
        colorPopoverContent.addSubview(sidebar.colorControls)
        let colorController = NSViewController(); colorController.view = colorPopoverContent
        colorPopover.contentViewController = colorController; colorPopover.behavior = .transient
        colorPopover.contentSize = colorPopoverContent.frame.size
        tools.showColors = { [weak self] anchor in
            guard let self else { return }
            if colorPopover.isShown { colorPopover.performClose(nil) }
            else { colorPopover.show(relativeTo: anchor.bounds, of: anchor, preferredEdge: .maxX) }
        }
        for line in statusSeparators { line.wantsLayer = true }
        for child in [zoomOutButton, zoomLabel, zoomInButton, statusSeparators[0], fitButton, statusSeparators[1], statusLabel, colorLabel, cancelImportButton] { statusBar.addSubview(child) }
    }
    required init?(coder: NSCoder) { fatalError("Use init(preferences:localization:)") }
    func refreshDocuments(_ coordinator: DocumentCoordinator) {
        self.coordinator = coordinator
        if let presentationContext, presentationContext != contextKey { dismissPresentation() }
        tabBar.update(coordinator.documents, activeID: coordinator.activeID, localization: localization)
        tabLabel.isHidden = true
        canvas.display(coordinator.active, pipeline: coordinator.pipeline)
        sidebar.display(coordinator.active, pipeline: coordinator.pipeline)
        tools.updateNavigationTools(coordinator.active?.activeTool);tools.displayColors(coordinator.active)
        optionsBar.display(coordinator.active)
        undoButton.isEnabled = coordinator.active?.undoManager?.canUndo == true && !coordinator.isImporting
        redoButton.isEnabled = coordinator.active?.undoManager?.canRedo == true && !coordinator.isImporting
        updateNavigation()
        if hasDocument != (coordinator.active != nil) { hasDocument = coordinator.active != nil }
        needsLayout = true
    }
    /// Rulers and the tab strip only appear once a document is open.
    private(set) var hasDocument = false
    private var contextKey: String {
        guard let document = coordinator?.active else { return "none" }
        return document.model.id.uuidString + ImagePipeline.digest((try? ProjectSchema(document.model).encoded()) ?? Data())
    }
    func showPresentation(_ view: NSView) {
        presentation?.removeFromSuperview(); presentation = view; presentationContext = contextKey
        presentationHost.addSubview(view); presentationHost.isHidden = false; canvas.isHidden = true
        optionsBar.presentationActive = true
        needsLayout = true; layoutSubtreeIfNeeded(); window?.makeFirstResponder(view)
    }
    @objc func dismissPresentation() {
        presentation?.removeFromSuperview(); presentation = nil; presentationContext = nil
        presentationHost.isHidden = true; canvas.isHidden = false; optionsBar.presentationActive = false; needsLayout = true; presentationDismissed?()
        window?.makeFirstResponder(canvas)
    }
    func revealPanel(_ page: Int) {
        chromeHidden = false; setCollapsed(false); sidebar.showPage(page); layoutSubtreeIfNeeded()
    }
    func updateNavigation() {
        let document = coordinator?.active
        zoomLabel.isEnabled = document != nil
        for button in [zoomOutButton, zoomInButton, fitButton] { button.isEnabled = document != nil }
        if window?.firstResponder !== window?.fieldEditor(false, for: zoomLabel) {
            zoomLabel.stringValue = document.map { DocumentNumber.format(ViewportState.displayPercent($0.viewport.zoom), language: Locale.current.identifier) + " %" } ?? "— %"
        }
        horizontalRuler.viewport = document?.viewport; verticalRuler.viewport = document?.viewport
        horizontalRuler.ppi = document?.presentedModel.ppi ?? 72; verticalRuler.ppi = horizontalRuler.ppi
        if let document {
            documentTitle.stringValue = document.displayName ?? document.model.name; titleGlass.toolTip = document.fileURL?.path ?? documentTitle.stringValue
            documentSubtitle.stringValue = String(format: localization.text("document.subtitle"), locale: Locale.current,
                                                  localization.text(document.isDocumentEdited ? "document.unsaved" : "document.saved"), document.model.layers.count)
        } else { documentTitle.stringValue = ""; documentSubtitle.stringValue = "" }
        if let taskProgress {
            statusLabel.stringValue = taskProgress
        } else {
            statusLabel.stringValue = document.map { String(format: localization.text("document.dimensions"), locale: Locale.current, $0.model.canvas.width, $0.model.canvas.height,
                                                            DocumentNumber.format($0.model.ppi, language: Locale.current.identifier)) } ?? localization.text("workspace.empty")
        }
        needsLayout = true
    }
    func setImportProgress(_ message: String?) {
        taskProgress = message
        cancelImportButton.isHidden = message == nil
        if let message { statusLabel.stringValue = message; statusLabel.toolTip = message } else { statusLabel.toolTip = nil; updateNavigation() }
        needsLayout = true
    }
    @objc private func cancelImport() { coordinator?.cancelImport() }
    @objc private func changeZoom() {
        guard let value = DocumentNumber.parse(zoomLabel.stringValue, language: Locale.current.identifier), (5...1600).contains(value) else {
            zoomLabel.toolTip = localization.text("document.invalidZoom"); NSSound.beep(); return
        }
        canvas.zoom(to: value / 100); window?.makeFirstResponder(canvas); updateNavigation()
    }
    @objc private func zoomIn() { if let zoom = coordinator?.active?.viewport.zoom { canvas.zoom(to: ViewportState.zoomStep(from: zoom, up: true)); updateNavigation() } }
    @objc private func zoomOut() { if let zoom = coordinator?.active?.viewport.zoom { canvas.zoom(to: ViewportState.zoomStep(from: zoom, up: false)); updateNavigation() } }
    @objc private func fitCanvas() { canvas.fit(); updateNavigation() }
    /// Toolbar Undo/Redo go through the same menu actions (and validation) as ⌘Z / ⇧⌘Z.
    @objc private func undo() { NSApp.sendAction(Selector(("undoAction")), to: nil, from: self) }
    @objc private func redo() { NSApp.sendAction(Selector(("redoAction")), to: nil, from: self) }
    @objc private func expandPanel() { setCollapsed(false) }
    private func setCollapsed(_ collapsed: Bool) {
        var layout = preferences.layout; layout.panelCollapsed = collapsed; preferences.layout = layout
        needsLayout = true; layoutChanged?()
    }

    func updatePresentationPreferences() {
        sidebar.changeInspector()
        horizontalRuler.unit = preferences.rulerUnit; verticalRuler.unit = preferences.rulerUnit
        rulerUnitLabel.stringValue = preferences.rulerUnit.rawValue
        rulerUnitLabel.toolTip = localization.text("settings.rulerHelp")
        canvas.canvasAppearance = preferences.canvasAppearance
        canvas.showsBrushOutline = preferences.showsBrushOutline
        canvas.previewPreference = preferences.previewPreference
        tools.showsTooltips = preferences.showsTooltips
    }

    /// The traffic lights in this view's coordinates; the toolbar line is centred on them.
    private var trafficLights: NSRect? {
        guard let window, let close = window.standardWindowButton(.closeButton), let zoom = window.standardWindowButton(.zoomButton),
              let container = close.superview else { return nil }
        return convert(container.convert(close.frame.union(zoom.frame), to: nil), from: nil)
    }

    override func layout() {
        super.layout()
        guard bounds.width >= 100, bounds.height >= 100 else { return }
        let layout = preferences.layout, m = Glass.margin, gap = Glass.gap
        let chrome = !chromeHidden, documentChrome = chrome && hasDocument, collapsed = layout.panelCollapsed
        canvas.frame = bounds
        home.frame = bounds; home.isHidden = hasDocument || presentation != nil

        // Toolbar line.
        let lights = trafficLights
        let barY = max(6, ((lights?.midY ?? 26) - Glass.bar / 2).rounded())
        dragStrip.frame = NSRect(x: 0, y: 0, width: bounds.width, height: barY + Glass.bar + 6)
        let exportWidth = max(132, optionsBar.exportButton.intrinsicContentSize.width + 28)
        exportGlass.frame = NSRect(x: bounds.width - m - exportWidth, y: barY, width: exportWidth, height: Glass.bar)
        optionsBar.exportButton.frame = NSRect(x: 8, y: 6, width: exportWidth - 16, height: 28)
        historyGlass.frame = NSRect(x: exportGlass.frame.minX - 10 - 92, y: barY, width: 92, height: Glass.bar)
        undoButton.frame = NSRect(x: 4, y: 4, width: 38, height: 32); redoButton.frame = NSRect(x: 50, y: 4, width: 38, height: 32)
        // Text on glass draws a little wider than its measured size: keep 8 pt of slack.
        let titleWidth = min(280, max(140, ceil(max(documentTitle.intrinsicContentSize.width, documentSubtitle.intrinsicContentSize.width)) + 44))
        titleGlass.frame = NSRect(x: (lights?.maxX ?? 70) + 16, y: barY, width: titleWidth, height: Glass.bar)
        documentTitle.frame = NSRect(x: 18, y: 4, width: titleWidth - 36, height: 17)
        documentSubtitle.frame = NSRect(x: 18, y: 21, width: titleWidth - 36, height: 15)

        // Second line: rail, tabs and inspector share this top edge.
        let rowY = barY + Glass.bar + gap
        tools.columnCount = layout.toolColumns
        let railHeight = min(tools.preferredHeight, bounds.height - rowY - m)
        railGlass.frame = NSRect(x: m, y: rowY, width: tools.preferredWidth, height: railHeight)
        tools.frame = NSRect(x: 0, y: 0, width: railGlass.frame.width, height: railHeight)
        let panelWidth = layout.panelWidth
        inspectorGlass.frame = NSRect(x: bounds.width - m - panelWidth, y: rowY, width: panelWidth, height: max(0, bounds.height - rowY - m))
        sidebar.frame = NSRect(x: 8, y: 8, width: max(0, panelWidth - 16), height: max(0, inspectorGlass.frame.height - 16))
        divider.frame = NSRect(x: inspectorGlass.frame.minX - 7, y: rowY + 24, width: 8, height: max(0, inspectorGlass.frame.height - 48))
        // Divider widths are measured from the window edge (keyboard ±8 uses the same scale).
        divider.currentWidth = panelWidth + m
        restoreGlass.frame = NSRect(x: bounds.width - m - 40, y: rowY, width: 40, height: 40)
        collapsedRail.frame = NSRect(x: 0, y: 0, width: 40, height: 40)
        restorePanelButton.frame = NSRect(x: 4, y: 4, width: 32, height: 32)

        // The free area between the rail and the inspector.
        let freeLeft = chrome ? railGlass.frame.maxX : 0
        let freeRight = chrome ? (collapsed ? restoreGlass.frame.minX : inspectorGlass.frame.minX) : bounds.width
        let freeMidX = (freeLeft + freeRight) / 2
        let tabsX = freeLeft + 18, tabsWidth = max(0, min(tabBar.preferredWidth + 8, freeRight - gap - tabsX))
        tabsGlass.frame = NSRect(x: tabsX, y: rowY, width: tabsWidth, height: Glass.row)
        tabBar.frame = NSRect(x: 4, y: 4, width: max(0, tabsWidth - 8), height: Glass.row - 8)
        tabLabel.frame = .zero

        // Tool options: centred over the free area, between the title and Undo/Redo.
        let optionsMinX = titleGlass.frame.maxX + gap, optionsMaxX = historyGlass.frame.minX - gap
        let optionsWidth = max(0, min(optionsBar.preferredWidth, optionsMaxX - optionsMinX))
        let optionsX = min(max(freeMidX - optionsWidth / 2, optionsMinX), optionsMaxX - optionsWidth)
        optionsGlass.frame = NSRect(x: optionsX, y: barY, width: optionsWidth, height: Glass.bar)
        optionsBar.frame = NSRect(x: 0, y: 2, width: optionsWidth, height: 36)

        // Status: centred under the canvas, bottom edge shared with the inspector.
        layoutStatus(freeLeft: freeLeft, freeRight: freeRight, midX: freeMidX)

        // Rulers: glass strips along the top and left of the free area.
        let tabsBottom = documentChrome ? tabsGlass.frame.maxY : (chrome ? rowY : 0)
        let showsRulers = layout.rulersVisible && documentChrome && presentation == nil
        let rulerTop = tabsBottom + 8, rulerLeft = freeLeft + gap
        rulerCornerGlass.frame = NSRect(x: rulerLeft, y: rulerTop, width: RulerView.verticalWidth, height: RulerView.horizontalHeight)
        rulerCorner.frame = NSRect(origin: .zero, size: rulerCornerGlass.frame.size)
        rulerUnitLabel.frame = NSRect(x: 4, y: 6, width: RulerView.verticalWidth - 8, height: 16)
        horizontalRulerGlass.frame = NSRect(x: rulerCornerGlass.frame.maxX + 4, y: rulerTop, width: max(0, freeRight - gap - rulerCornerGlass.frame.maxX - 4), height: RulerView.horizontalHeight)
        horizontalRuler.frame = NSRect(origin: .zero, size: horizontalRulerGlass.frame.size)
        let rulerBottom = documentChrome ? statusGlass.frame.minY - gap : bounds.height - m
        verticalRulerGlass.frame = NSRect(x: rulerLeft, y: rulerCornerGlass.frame.maxY + 4, width: RulerView.verticalWidth, height: max(0, rulerBottom - rulerCornerGlass.frame.maxY - 4))
        verticalRuler.frame = NSRect(origin: .zero, size: verticalRulerGlass.frame.size)
        horizontalRuler.offset = horizontalRulerGlass.frame.minX; verticalRuler.offset = verticalRulerGlass.frame.minY
        horizontalRuler.isHidden = !showsRulers; verticalRuler.isHidden = !showsRulers; rulerCorner.isHidden = !showsRulers
        for glass in [horizontalRulerGlass, verticalRulerGlass, rulerCornerGlass] { glass.isHidden = !showsRulers }

        // The canvas fits and centres inside what the glass leaves uncovered.
        let safeTop = showsRulers ? horizontalRulerGlass.frame.maxY : tabsBottom
        let safeLeft = showsRulers ? verticalRulerGlass.frame.maxX : freeLeft
        let safeBottom = documentChrome ? bounds.height - statusGlass.frame.minY : 0
        canvas.safeInsets = NSEdgeInsets(top: safeTop, left: safeLeft, bottom: safeBottom, right: bounds.width - freeRight)

        // Utility previews are not edited in place: they occupy the free area.
        let hostTop = tabsBottom + gap, hostBottom = documentChrome ? statusGlass.frame.minY - gap : bounds.height - m
        presentationHost.frame = NSRect(x: freeLeft + gap, y: hostTop, width: max(0, freeRight - freeLeft - gap * 2), height: max(0, hostBottom - hostTop))
        returnToEditor.frame = NSRect(x: 0, y: 0, width: max(180, returnToEditor.intrinsicContentSize.width + 24), height: 30)
        presentation?.frame = NSRect(x: 0, y: 40, width: presentationHost.frame.width, height: max(0, presentationHost.frame.height - 40))

        titleGlass.isHidden = !documentChrome
        optionsGlass.isHidden = !documentChrome || presentation != nil || optionsWidth < 60
        historyGlass.isHidden = !documentChrome; exportGlass.isHidden = !documentChrome
        tabsGlass.isHidden = !documentChrome; tabBar.isHidden = !hasDocument
        statusGlass.isHidden = !documentChrome
        // The home page has its own actions: no tools or inspector without a document.
        railGlass.isHidden = !documentChrome; tools.isHidden = !documentChrome
        inspectorGlass.isHidden = !documentChrome || collapsed; sidebar.isHidden = !documentChrome || collapsed
        divider.isHidden = !documentChrome || collapsed
        restoreGlass.isHidden = !documentChrome || !collapsed; collapsedRail.isHidden = restoreGlass.isHidden
    }

    private func layoutStatus(freeLeft: CGFloat, freeRight: CGFloat, midX: CGFloat) {
        let height: CGFloat = 40, gap = Glass.gap
        effectiveAppearance.performAsCurrentDrawingAppearance {
            for line in statusSeparators { line.layer?.backgroundColor = NSColor.separatorColor.cgColor }
        }
        var x: CGFloat = 6
        zoomOutButton.frame = NSRect(x: x, y: 5, width: 32, height: 30); x += 32 + 4
        zoomLabel.frame = NSRect(x: x, y: 11, width: 58, height: 18); x += 58 + 4
        zoomInButton.frame = NSRect(x: x, y: 5, width: 32, height: 30); x += 32 + 6
        statusSeparators[0].frame = NSRect(x: x, y: 11, width: 1, height: 18); x += 1 + 8
        let fitWidth = fitButton.intrinsicContentSize.width + 8
        fitButton.frame = NSRect(x: x, y: (height - 26) / 2, width: fitWidth, height: 26); x += fitWidth + 8
        statusSeparators[1].frame = NSRect(x: x, y: 11, width: 1, height: 18); x += 1 + 10
        let available = max(80, freeRight - freeLeft - gap * 2 - x - 80)
        let statusWidth = min(available, ceil(statusLabel.intrinsicContentSize.width) + 8)
        statusLabel.frame = NSRect(x: x, y: 12, width: statusWidth, height: 17); x += statusWidth + 8
        colorLabel.frame = NSRect(x: x, y: 12, width: ceil(colorLabel.intrinsicContentSize.width) + 8, height: 17); x += colorLabel.frame.width + 10
        if !cancelImportButton.isHidden {
            let width = cancelImportButton.intrinsicContentSize.width + 16
            cancelImportButton.frame = NSRect(x: x, y: 7, width: width, height: 26); x += width + 8
        }
        let width = x
        let originX = min(max(midX - width / 2, freeLeft + gap), max(freeLeft + gap, freeRight - gap - width))
        statusGlass.frame = NSRect(x: originX, y: bounds.height - Glass.margin - height, width: width, height: height)
        statusBar.frame = NSRect(x: 0, y: 0, width: width, height: height)
    }
}
