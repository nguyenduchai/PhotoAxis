import AppKit
import ViePhotoCore

/// Horizontal splitter between the properties and the layers/history regions.
@MainActor
final class PanelSplitter: NSView {
    var moved: ((CGFloat) -> Void)?, step: ((CGFloat) -> Void)?
    override var isFlipped: Bool { true }
    override var acceptsFirstResponder: Bool { true }
    override func resetCursorRects() { addCursorRect(bounds, cursor: .resizeUpDown) }
    override func draw(_ dirtyRect: NSRect) {
        NSColor.separatorColor.setFill()
        NSRect(x: 0, y: bounds.midY.rounded(), width: bounds.width, height: 1).fill()
        NSColor.tertiaryLabelColor.setFill()
        NSBezierPath(roundedRect: NSRect(x: bounds.midX - 14, y: bounds.midY - 1.5, width: 28, height: 3), xRadius: 1.5, yRadius: 1.5).fill()
    }
    override func mouseDragged(with event: NSEvent) {
        guard let parent = superview else { return }
        moved?(parent.convert(event.locationInWindow, from: nil).y)
    }
    override func keyDown(with event: NSEvent) {
        if event.keyCode == 126 { step?(-12) } else if event.keyCode == 125 { step?(12) } else { super.keyDown(with: event) }
    }
    override func accessibilityRole() -> NSAccessibility.Role? { .splitter }
    override func accessibilityPerformIncrement() -> Bool { step?(-12); return true }
    override func accessibilityPerformDecrement() -> Bool { step?(12); return true }
}

/// Right panel: a row of equal mode buttons, then (Edit mode) the selected layer's
/// properties on top and the always-visible Layers | History list below a splitter.
@MainActor
final class SidebarView: SurfaceView {
    let pageSelector = NSPopUpButton()
    private(set) var pageButtons: [NSButton] = []
    /// Mode description; shown as the mode buttons' tooltip rather than as a text row.
    let pageHelp = NSTextField(wrappingLabelWithString: "")
    /// Pill track behind the five mode buttons (segmented look on the glass inspector).
    let modeTrack = NSView()
    static let headerHeight: CGFloat = 40
    private let editingBody = SurfaceView(color: .clear)
    private var pages: [NSView] = []
    var pageChanged: ((Int) -> Void)?
    var selectedPage: Int { pageSelector.indexOfSelectedItem }
    let collapseButton: WorkspaceButton
    /// Bottom region tabs: 0 = Layers, 1 = History.
    let inspectorTabs: NSSegmentedControl
    /// Properties region message (no document / no editable layer selected).
    let inspectorMessage: NSTextField
    /// Layers/History region message (no layers / no history).
    let listMessage: NSTextField
    var collapse: (() -> Void)?
    var placeImage: (() -> Void)?
    private let localization: L10n
    private let propertiesTitle: NSTextField
    /// Shown in the colour popover opened from the tools rail, not in this panel.
    let colorControls:ColorControlsView
    let contentControls:ContentControlsView
    let adjustmentControls:AdjustmentControlsView
    var editContent:((UUID)->Void)?
    let layerList = LayerSelectionList(frame: .zero)
    private var document: PhotoDocument?
    private var histogramPipeline: ImagePipeline?
    private let opacityTitle: NSTextField
    private let opacity = NSTextField(string: "100 %")
    let opacitySlider = TransactionSlider()
    let historyList = HistoryListView(frame: .zero)
    private let layerActions: [NSButton]
    private var ownsOpacitySession = false
    let splitter = PanelSplitter()
    /// Share of the edit body given to Layers/History; kept for the session.
    private(set) var listFraction: CGFloat = 0.42
    /// Until the user drags the splitter, the list only takes the rows it shows (at least
    /// two), so a short window does not hide the curve behind an almost empty list.
    private(set) var listSizedByUser = false
    private var shownLayerCount = 0

    init(localization: L10n) {
        self.localization = localization
        adjustmentControls=AdjustmentControlsView(localization:localization);colorControls=ColorControlsView(localization:localization);contentControls=ContentControlsView(localization:localization)
        propertiesTitle = WorkspaceStyle.label(localization.text("panel.properties"), size: WorkspaceStyle.TextSize.heading)
        propertiesTitle.font = .systemFont(ofSize: WorkspaceStyle.TextSize.heading, weight: .semibold)
        collapseButton = WorkspaceButton(title: localization.text("workspace.collapsePanels"), symbol: "chevron.right.2")
        inspectorTabs = NSSegmentedControl(labels: ["panel.layers", "panel.history"].map { localization.text($0) }, trackingMode: .selectOne, target: nil, action: nil)
        inspectorMessage = NSTextField(wrappingLabelWithString: localization.text("panel.noLayer"))
        listMessage = NSTextField(wrappingLabelWithString: localization.text("panel.noLayers"))
        opacityTitle = WorkspaceStyle.label(localization.text("layer.opacity"), size: 11)
        layerActions = [("layer.add", "plus"), ("layer.rename", "pencil"), ("layer.up", "arrow.up"), ("layer.down", "arrow.down"), ("layer.duplicate", "square.on.square"), ("layer.delete", "trash")].map { key, symbol in
            let button = WorkspaceButton(title: localization.text(key), symbol: symbol)
            button.isEnabled = false; button.toolTip = localization.text("feature.noDocument")
            return button
        }
        super.init(color: .clear)
        identifier = .init("workspace.sidebar")
        contentControls.editContent={ [weak self] id in self?.editContent?(id) }
        layerList.editContent={ [weak self] id in self?.editContent?(id) }
        addSubview(editingBody)
        let keys = ["workspace.edit","utility.ocrTitle","utility.sheetTitle","utility.privacyTitle","idphoto.title"]
        pageSelector.addItems(withTitles: keys.map { localization.text($0) })
        pageSelector.target = self; pageSelector.action = #selector(selectPage)
        pageSelector.setAccessibilityIdentifier("workspace.panelPage")
        pageSelector.isHidden = true
        let helps = ["workspace.editHelp","ocr.pageHelp","sheet.pageHelp","privacy.pageHelp","idphoto.pageHelp"]
        for (i,key) in keys.enumerated() {
            // Same accent selection as the tools rail; a system push-on button is barely
            // distinguishable when on in Dark Mode or in an inactive window.
            let button = WorkspaceButton(title:localization.text(key),symbol:["slider.horizontal.3","text.viewfinder","rectangle.grid.2x2","eye.slash","person.crop.rectangle"][i],
                                         target:self,action:#selector(selectPageButton(_:)))
            button.tag = i; button.imageScaling = .scaleProportionallyDown
            button.toolTip = localization.text(key) + " — " + localization.text(helps[i])
            button.identifier = .init("workspace.page."+["edit","ocr","sheet","privacy","idphoto"][i])
            button.setAccessibilityLabel(localization.text(key)); button.setAccessibilityHelp(localization.text(helps[i]))
            button.cornerRadius = 14
            pageButtons.append(button); addSubview(button)
        }
        pageHelp.font = .systemFont(ofSize:WorkspaceStyle.TextSize.caption); pageHelp.textColor = .secondaryLabelColor
        pageHelp.identifier = .init("workspace.pageHelp"); pageHelp.isHidden = true; addSubview(pageHelp)
        modeTrack.wantsLayer = true; modeTrack.layer?.cornerRadius = 17; modeTrack.layer?.cornerCurve = .continuous
        addSubview(modeTrack, positioned: .below, relativeTo: nil)
        addSubview(collapseButton)
        showPage(0)
        editingBody.addSubview(contentControls);editingBody.addSubview(adjustmentControls)
        historyList.isHidden = true
        layerList.autohidesScrollers = true
        for (index, button) in layerActions.enumerated() { button.tag = index; button.target = self; button.action = #selector(layerAction(_:)) }
        opacity.target = self; opacity.action = #selector(changeOpacity)
        opacitySlider.minValue = 0; opacitySlider.maxValue = 100; opacitySlider.isContinuous = true
        opacitySlider.target = self; opacitySlider.action = #selector(slideOpacity)
        opacitySlider.setAccessibilityLabel(localization.text("layer.opacity"))
        opacitySlider.controlSize = .small
        opacitySlider.begin = { [weak self] in self?.beginOpacity() }
        opacitySlider.end = { [weak self] in
            guard let self, ownsOpacitySession else { return }
            ownsOpacitySession = false; document?.applySession()
        }
        collapseButton.target = self; collapseButton.action = #selector(collapsePanels)
        collapseButton.identifier = .init("sidebar.collapse")
        collapseButton.toolTip = localization.text("workspace.collapsePanels")
        inspectorTabs.target = self; inspectorTabs.action = #selector(changeInspector)
        inspectorTabs.selectedSegment = 0; inspectorTabs.segmentStyle = .rounded
        inspectorTabs.controlSize = .small; inspectorTabs.segmentDistribution = .fillEqually
        inspectorTabs.setAccessibilityLabel(localization.text("panel.inspector"))
        inspectorTabs.identifier = .init("sidebar.inspectorTabs")
        for message in [inspectorMessage, listMessage] {
            message.font = .systemFont(ofSize: 12); message.textColor = .secondaryLabelColor
            message.alignment = .center
        }
        opacity.isEnabled = false; opacity.font = .systemFont(ofSize: 11)
        opacity.setAccessibilityLabel(localization.text("layer.opacity"))
        splitter.setAccessibilityLabel(localization.text("panel.layers"))
        splitter.moved = { [weak self] y in self?.moveSplitter(to: y) }
        splitter.step = { [weak self] delta in guard let self else { return }; moveSplitter(to: splitter.frame.midY + delta) }
        for child in [propertiesTitle, inspectorMessage, splitter, inspectorTabs, listMessage, layerList, historyList, opacityTitle, opacity, opacitySlider] + layerActions { editingBody.addSubview(child) }
    }
    required init?(coder: NSCoder) { fatalError("Use init(localization:)") }
    func installPages(_ views: [NSView]) {
        pages.forEach { $0.removeFromSuperview() }; pages = views
        for page in pages { addSubview(page) }; showPage(selectedPage)
    }
    func showPage(_ index: Int) {
        guard (0...pages.count).contains(index) else { return }
        pageSelector.selectItem(at: index); editingBody.isHidden = index != 0
        for (i,button) in pageButtons.enumerated() { button.state = i == index ? .on:.off }
        pageHelp.stringValue = localization.text(["workspace.editHelp","ocr.pageHelp","sheet.pageHelp","privacy.pageHelp","idphoto.pageHelp"][index])
        for (i, page) in pages.enumerated() { page.isHidden = index != i + 1 }
        needsLayout = true
    }
    @objc private func selectPage() { showPage(selectedPage); pageChanged?(selectedPage) }
    @objc func selectPageButton(_ sender: NSButton) {
        let old = selectedPage; showPage(sender.tag)
        if selectedPage != old { pageChanged?(selectedPage) }
    }
    @objc private func collapsePanels() { collapse?() }
    private func moveSplitter(to y: CGFloat) {
        let height = editingBody.bounds.height
        guard height > 0 else { return }
        listFraction = min(0.75, max(0.2, (height - y) / height)); listSizedByUser = true; needsLayout = true
    }
    /// Default list height: opacity row, the layer rows (2…n), the action bar. Never above
    /// the fraction share nor below a usable 160 pt.
    static func fittedListHeight(layers: Int, body height: CGFloat, fraction: CGFloat) -> CGFloat {
        let content = 58 + CGFloat(max(2, layers)) * 44 + 4 + 28 + 6
        return min(height - 200, max(160, min(content, height * fraction)))
    }
    @objc func changeInspector() {
        contentControls.refresh(document)
        adjustmentControls.refresh(document,pipeline:histogramPipeline)
        if !contentControls.isHidden { adjustmentControls.isHidden = true }
        inspectorMessage.isHidden = !contentControls.isHidden || !adjustmentControls.isHidden
        if let document {
            inspectorMessage.stringValue = String(format: localization.text("document.properties"), locale: Locale.current, document.model.canvas.width, document.model.canvas.height, document.model.ppi, document.model.layers.count)
        } else { inspectorMessage.stringValue = localization.text("panel.noLayer") }
        let showLayers = inspectorTabs.selectedSegment != 1
        // Without a document every layer control would be disabled; show only the message.
        for view in [opacityTitle,opacity,opacitySlider]+layerActions { view.isHidden = !showLayers || document == nil }
        layerList.isHidden = !showLayers || document?.model.layers.isEmpty != false
        historyList.isHidden = showLayers || document == nil
        listMessage.stringValue = localization.text(showLayers ? "panel.noLayers" : "panel.noHistory")
        listMessage.isHidden = showLayers ? !layerList.isHidden : !historyList.isHidden
        needsLayout = true
    }
    func display(_ document: PhotoDocument?, pipeline: ImagePipeline? = nil) {
        if histogramPipeline == nil, let pipeline { histogramPipeline = ImagePipeline(decodedCacheLimit:64*1024*1024,renderResources:pipeline.renderResources) }
        self.document = document;colorControls.refresh(document); layerList.update(document, localization: localization, pipeline: pipeline)
        let layers = document?.model.layers.count ?? 0
        if layers != shownLayerCount { shownLayerCount = layers; if !listSizedByUser { needsLayout = true } }
        historyList.update(document, localization: localization)
        let editable = document?.canEditSelection == true
        opacity.isEnabled = editable; if !opacitySlider.trackingGesture {opacitySlider.isEnabled = editable}
        if opacity.currentEditor() == nil { opacity.stringValue = DocumentNumber.format((document?.selectedLayer?.opacity ?? 1) * 100, language: Locale.current.identifier) + " %" }
        if !opacitySlider.trackingGesture {opacitySlider.doubleValue = (document?.selectedLayer?.opacity ?? 1) * 100}
        for (index, button) in layerActions.enumerated() {
            button.isEnabled = document != nil && document?.isInteractionLocked == false && (index == 0 || (index == 4 ? document?.selectedLayer != nil : editable))
        }
        for button in layerActions { button.toolTip = button.isEnabled ? button.accessibilityLabel() : localization.text(document == nil ? "feature.noDocument" : "layer.invalid") }
        changeInspector()
    }
    private func beginOpacity() {
        ownsOpacitySession = false
        guard let document, document.resolveSession() else { return }
        do { try document.beginSession(.opacity); ownsOpacitySession = true } catch { NSSound.beep() }
    }
    @objc private func slideOpacity() {
        guard let document else { return }
        let value = opacitySlider.doubleValue / 100
        if !opacitySlider.trackingGesture { beginOpacity() }
        guard ownsOpacitySession, document.toolSession?.command == .opacity else { return }
        do {
            try document.preview { try $0.setOpacity($1, value) }
            if !opacitySlider.trackingGesture { ownsOpacitySession = false; document.applySession() }
        } catch { NSSound.beep() }
    }
    @objc private func changeOpacity() {
        guard let value = DocumentNumber.parse(opacity.stringValue, language: Locale.current.identifier), (0...100).contains(value),
              let document, let id = document.selectedLayerID, document.resolveSession() else { NSSound.beep(); return }
        do { try document.perform(.opacity) { try $0.setOpacity(id,value/100) } } catch { NSSound.beep() }
    }
    @objc private func layerAction(_ sender:NSButton) {
        guard let document, document.resolveSession() else { return }
        do {
            switch sender.tag {
            case 0: placeImage?()
            case 1: layerList.renameSelected()
            case 2,3:
                guard let id = document.selectedLayerID, let old = document.model.layers.firstIndex(where:{$0.id==id}) else {return}
                let next = min(document.model.layers.count-1,max(0,old+(sender.tag==2 ? 1 : -1)))
                try document.perform(.reorder) { try $0.reorder(id,to:next) }
            case 4: try document.duplicateSelected()
            case 5: try document.deleteSelected()
            default: break
            }
        } catch { NSSound.beep() }
    }
    override func layout() {
        super.layout()
        guard bounds.width >= 100, bounds.height >= 100 else { return }
        let header = Self.headerHeight, gap: CGFloat = 4, collapseWidth: CGFloat = 28
        _ = gap
        let trackWidth = bounds.width - 8 - collapseWidth - 8
        modeTrack.frame = NSRect(x: 4, y: 3, width: trackWidth, height: 34)
        effectiveAppearance.performAsCurrentDrawingAppearance { modeTrack.layer?.backgroundColor = NSColor.labelColor.withAlphaComponent(0.06).cgColor }
        // 4 pt between the segments so each mode reads as its own target.
        let buttonWidth = max(28, (trackWidth - 6 - 4 * CGFloat(pageButtons.count - 1)) / CGFloat(pageButtons.count))
        for (i,button) in pageButtons.enumerated() {
            button.frame = NSRect(x: 7 + CGFloat(i) * (buttonWidth + 4), y: 6, width: buttonWidth, height: 28)
        }
        collapseButton.frame = NSRect(x: bounds.width - collapseWidth - 2, y: 6, width: collapseWidth, height: 28)
        collapseButton.cornerRadius = 14
        pageHelp.frame = .zero
        editingBody.frame = NSRect(x: 0, y: header, width: bounds.width, height: bounds.height - header)
        for page in pages { page.frame = editingBody.frame }
        let width = editingBody.bounds.width, height = editingBody.bounds.height, margin: CGFloat = 12
        // Properties on top, Layers | History below; neither region collapses below a usable size.
        let listHeight = height < 420 ? height * 0.45 : listSizedByUser ? min(height - 200, max(190, height * listFraction))
            : Self.fittedListHeight(layers: shownLayerCount, body: height, fraction: listFraction)
        let split = (height - listHeight).rounded()
        propertiesTitle.frame = NSRect(x: margin, y: 6, width: width - margin * 2, height: 18)
        contentControls.frame = NSRect(x: 8, y: 28, width: width - 16, height: max(0, split - 32))
        adjustmentControls.frame = contentControls.frame
        inspectorMessage.frame = NSRect(x: 20, y: 40, width: width - 40, height: 64)
        splitter.frame = NSRect(x: 0, y: split - 3, width: width, height: 7)
        let top = split + 8
        inspectorTabs.frame = NSRect(x: margin, y: top, width: width - margin * 2, height: 22)
        let opacityWidth = max(48, opacityTitle.intrinsicContentSize.width)
        opacityTitle.frame = NSRect(x: margin, y: top + 33, width: opacityWidth, height: 16)
        opacity.frame = NSRect(x: width - margin - 54, y: top + 30, width: 54, height: 22)
        opacitySlider.frame = NSRect(x: opacityTitle.frame.maxX + 8, y: top + 32, width: max(40, opacity.frame.minX - opacityTitle.frame.maxX - 16), height: 18)
        let actionsHeight: CGFloat = 28
        layerList.frame = NSRect(x: 8, y: top + 58, width: width - 16, height: max(0, height - top - 58 - actionsHeight - 6))
        for (index, button) in layerActions.enumerated() {
            button.frame = NSRect(x: width - CGFloat(layerActions.count - index) * 36 - 6, y: layerList.frame.maxY + 3, width: 30, height: 28)
            (button as? WorkspaceButton)?.cornerRadius = 8
        }
        historyList.frame = NSRect(x: 8, y: top + 30, width: width - 16, height: max(0, height - top - 36))
        listMessage.frame = NSRect(x: 20, y: top + 64, width: width - 40, height: 48)
    }
    override func viewDidChangeEffectiveAppearance() { super.viewDidChangeEffectiveAppearance(); needsLayout = true }
}
