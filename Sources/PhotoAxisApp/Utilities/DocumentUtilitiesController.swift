import AppKit
import ImageIO
import UniformTypeIdentifiers
import PhotoAxisCore

/// OCR and photo sheets (formerly part of the removed investigation module). Privacy and
/// ID photos are ordinary image edits through the existing document/Undo pipeline.
@MainActor
final class DocumentUtilitiesController: NSObject, NSTableViewDataSource, NSTableViewDelegate, NSTextFieldDelegate, NSTextViewDelegate {
    private var sheetPrinting: PhotoSheetPrinting?
    var canPrintPhotoSheet: Bool { !entries.isEmpty && !sheetBusy && sheetPrinting == nil }
    /// Utility previews are not yet model layers. Never let Save/Export/Print
    /// silently use the underlying snapshot while the canvas shows a draft.
    var hasUncommittedImagePreview: Bool {
        (workspace?.sidebar.selectedPage == 3 && (!privacyRegions.isEmpty || privacyBusy)) || idPhoto.hasUncommittedPreview
    }
    func prepareDocumentOutput() -> Bool {
        guard hasUncommittedImagePreview else { return true }
        let panel = idPhoto.hasUncommittedPreview ? idPhoto.panel : privacyPanel
        panel.status.stringValue = localization.text("utility.finishPreviewOutput")
        return false
    }
    /// Save/export/print wait for a pending privacy or cutout preview. Explain that in a
    /// sheet (the panel status line is easy to miss) and offer to discard the preview,
    /// except while a commit is still running.
    func whenOutputReady(in window: NSWindow?, _ proceed: @escaping @MainActor () -> Void) {
        guard !prepareDocumentOutput() else { proceed(); return }
        guard let window, window.attachedSheet == nil else { return }
        let alert = NSAlert(); alert.alertStyle = .informational
        alert.messageText = localization.text("utility.outputBlockedTitle")
        alert.informativeText = localization.text("utility.finishPreviewOutput")
        let canDiscard = !privacyBusy && !idPhoto.isApplying
        if canDiscard { alert.addButton(withTitle: localization.text("utility.discardPreviewContinue")) }
        alert.addButton(withTitle: localization.text("utility.returnToPreview"))
        outputAlert = alert
        alert.beginSheetModal(for: window) { [weak self] response in
            guard let self else { return }
            outputAlert = nil
            guard canDiscard, response == .alertFirstButtonReturn else { return }
            discardUncommittedPreview()
            if prepareDocumentOutput() { proceed() }
        }
    }
    /// The open output alert, if any (tests and window teardown).
    private(set) var outputAlert: NSAlert?
    /// Drops an uncommitted preview; the document itself is unchanged.
    func discardUncommittedPreview() {
        if idPhoto.hasUncommittedPreview, !idPhoto.isApplying {
            idPhoto.cancel(); if workspace?.presentation != nil { workspace?.dismissPresentation() }; workspace?.sidebar.showPage(0)
        }
        if workspace?.sidebar.selectedPage == 3, !privacyRegions.isEmpty, !privacyBusy { cancelPrivacy() }
    }
    let coordinator: DocumentCoordinator
    let localization: L10n
    let idPhoto: IDPhotoController
    let ocrPanel = UtilityPanel(identifier: "utility.ocr"), sheetPanel = UtilityPanel(identifier: "utility.sheet"), privacyPanel = UtilityPanel(identifier: "utility.privacy")
    let ocrText = NSTextView(), photos = NSTableView()
    let sheetTitle = NSTextField(string: ""), sheetNote = NSTextField(string: ""), caption = NSTextField(string: "")
    let perPage = NSPopUpButton(), orientation = NSPopUpButton(), pageChoice = NSPopUpButton()
    let layoutPresets=NSPopUpButton()
    let sheetPreferences:WorkspacePreferences
    private var selectedSheetPresetID:UUID?
    let fileNames = NSButton(checkboxWithTitle: "", target: nil, action: nil)
    let privacyMode = NSPopUpButton(), strength = NSSlider(value: 50, minValue: 1, maxValue: 100, target: nil, action: nil)
    let regionInfo = NSTextField(wrappingLabelWithString: "")
    let ocrScope = NSSegmentedControl()
    private var strengthLabel: NSTextField?
    private(set) var entries: [PhotoSheetEntry] = []
    private(set) var privacyRegions: [EvidenceRegion] = []
    private(set) var ocrRegion: EvidenceRegion?
    private var controls: [String: NSButton] = [:]
    private weak var workspace: WorkspaceView?
    private let privacyEngine = PrivacyEngine()
    private let sheetRenderer = PhotoSheetPreviewRenderer()
    private var sheetView: UtilityCanvasView?
    private var ocrTask: Task<Void, Never>?, captureTask: Task<Void, Never>?, privacyTask: Task<Void, Never>?, sheetTask: Task<Void, Never>?, sheetPreviewTask: Task<Void, Never>?
    private var previewGeneration = UUID(), captureGeneration = UUID(), sheetGeneration = UUID(), ocrGeneration = UUID(), privacyGeneration = UUID()
    private var capture: UtilityCanvasView?, previewOriginal: CGImage?
    private var activeContext: String?
    private var ocrBusy = false, privacyBusy = false, sheetBusy = false, transitioning = false
    private var renderedPrivacy = false
    private var sheetPage = 0
    private var updatingFields = false
    var recognition: @Sendable (CGImage, EvidenceRegion, OCRCancellation) throws -> OCREngine.RecognizedText = {
        try OCREngine.recognizeText(image: $0, region: $1, cancellation: $2)
    }
    init(coordinator: DocumentCoordinator, localization: L10n, preferences:WorkspacePreferences = WorkspacePreferences()) {
        sheetPreferences=preferences
        self.coordinator = coordinator; self.localization = localization; idPhoto = IDPhotoController(coordinator:coordinator,localization:localization)
        super.init()
        buildOCR(); buildSheet(); buildPrivacy(); synchronizeActiveDocument()
    }
    deinit { ocrTask?.cancel(); captureTask?.cancel(); privacyTask?.cancel(); sheetTask?.cancel(); sheetPreviewTask?.cancel() }
    private func button(_ key: String, _ action: Selector) -> NSButton {
        let value = NSButton(title: localization.text(key), target: self, action: action)
        value.bezelStyle = .rounded; value.font = .systemFont(ofSize: 11)
        value.setAccessibilityIdentifier(key); value.setAccessibilityLabel(localization.text(key)); controls[key] = value
        return value
    }
    private func row(_ views: [NSView]) -> NSStackView {
        AdaptiveButtonRow(views)
    }
    private func field(_ panel: UtilityPanel, _ key: String, _ value: NSTextField) {
        panel.note(localization.text(key)); value.font = .systemFont(ofSize: 12); value.delegate = self
        value.setAccessibilityIdentifier(key); value.setAccessibilityLabel(localization.text(key)); panel.append(value)
    }
    private func option(_ panel: UtilityPanel, _ key: String, _ popup: NSPopUpButton, values: [String], action: Selector) {
        panel.note(localization.text(key)); popup.addItems(withTitles: values); popup.target = self; popup.action = action
        popup.setAccessibilityIdentifier(key); popup.setAccessibilityLabel(localization.text(key)); panel.append(popup)
    }
    // Every utility panel follows Source → Options → Result → main action; the main
    // action has the accent bezel and the description appears once, under the heading.
    private func buildOCR() {
        ocrPanel.note(localization.text("utility.ocrTitle"), heading: true); ocrPanel.note(localization.text("ocr.help"))
        ocrPanel.section(localization.text("ocr.scope"))
        ocrScope.segmentCount = 2; ocrScope.trackingMode = .selectOne
        ocrScope.setLabel(localization.text("ocr.scopeWhole"), forSegment: 0); ocrScope.setLabel(localization.text("ocr.scopeRegion"), forSegment: 1)
        ocrScope.segmentDistribution = .fillEqually; ocrScope.selectedSegment = 0; ocrScope.target = self; ocrScope.action = #selector(changeOCRScope)
        ocrScope.setAccessibilityIdentifier("ocr.scope"); ocrScope.setAccessibilityLabel(localization.text("ocr.scope")); ocrPanel.append(ocrScope)
        regionInfo.font = .systemFont(ofSize: 11); regionInfo.setAccessibilityIdentifier("ocr.regionInfo"); ocrPanel.append(regionInfo)
        let run = button("ocr.run", #selector(runOCR)); UtilityPanel.prominent(run); ocrPanel.append(run); ocrPanel.append(button("ocr.cancel", #selector(cancelOCR)))
        ocrPanel.section(localization.text("ocr.result"))
        let scroll = NSScrollView(); scroll.hasVerticalScroller = true; scroll.borderType = .bezelBorder
        ocrText.delegate = self; ocrText.font = .systemFont(ofSize: WorkspaceStyle.TextSize.heading); ocrText.isRichText = false; ocrText.isEditable = true
        ocrText.autoresizingMask = [.width]; ocrText.textContainer?.widthTracksTextView = true
        ocrText.setAccessibilityIdentifier("ocr.text"); ocrText.setAccessibilityLabel(localization.text("ocr.result"))
        scroll.documentView = ocrText; scroll.heightAnchor.constraint(equalToConstant: 220).isActive = true; ocrPanel.append(scroll)
        ocrPanel.append(row([button("ocr.copy", #selector(copyOCR)), button("ocr.save", #selector(saveOCR))])); ocrPanel.append(ocrPanel.status)
    }
    private func buildSheet() {
        sheetPanel.note(localization.text("utility.sheetTitle"), heading: true); sheetPanel.note(localization.text("sheet.help"))
        sheetPanel.section(localization.text("sheet.photos"))
        sheetPanel.append(row([button("sheet.addCurrent", #selector(addCurrentPhoto)), button("sheet.addFiles", #selector(addPhotoFiles))]))
        sheetPanel.append(button("sheet.cancelImport", #selector(cancelSheetImport)))
        let column = NSTableColumn(identifier: .init("photo")); column.width = 270; column.title = localization.text("sheet.photos")
        photos.addTableColumn(column); photos.headerView = nil; photos.rowHeight = 42; photos.delegate = self; photos.dataSource = self
        photos.allowsMultipleSelection = false; photos.setAccessibilityIdentifier("sheet.photos")
        let list = NSScrollView(); list.hasVerticalScroller = true; list.autohidesScrollers = true; list.documentView = photos; list.borderType = .bezelBorder
        list.heightAnchor.constraint(equalToConstant: 170).isActive = true; sheetPanel.append(list)
        sheetPanel.append(row([button("sheet.up", #selector(movePhotoUp)), button("sheet.down", #selector(movePhotoDown)), button("sheet.remove", #selector(removePhoto))]))
        field(sheetPanel, "sheet.caption", caption)
        sheetPanel.section(localization.text("sheet.sectionLayout"))
        option(sheetPanel, "sheet.perPage", perPage, values: ["1", "2", "4", "6"], action: #selector(sheetOptionsChanged)); perPage.selectItem(at: 1)
        option(sheetPanel, "sheet.orientation", orientation, values: [localization.text("sheet.portrait"), localization.text("sheet.landscape")], action: #selector(sheetOptionsChanged))
        fileNames.title = localization.text("sheet.fileNames"); fileNames.target = self; fileNames.action = #selector(sheetOptionsChanged)
        fileNames.setAccessibilityIdentifier("sheet.fileNames"); sheetPanel.append(fileNames)
        option(sheetPanel, "sheet.page", pageChoice, values: [], action: #selector(changeSheetPage))
        sheetPanel.section(localization.text("sheet.sectionText"))
        field(sheetPanel, "sheet.title", sheetTitle); sheetTitle.stringValue = localization.text("sheet.defaultTitle")
        field(sheetPanel, "sheet.note", sheetNote)
        sheetPanel.section(localization.text("sheet.presets"))
        layoutPresets.target = self; layoutPresets.action = #selector(selectSheetPreset)
        layoutPresets.setAccessibilityIdentifier("sheet.presets"); layoutPresets.setAccessibilityLabel(localization.text("sheet.presets"))
        sheetPanel.append(layoutPresets); refreshSheetPresets()
        sheetPanel.append(row([button("sheet.savePreset",#selector(saveSheetPreset)),button("sheet.renamePreset",#selector(renameSheetPreset)),button("sheet.deletePreset",#selector(deleteSheetPreset))]))
        sheetPanel.note(localization.text("sheet.presetHelp"))
        sheetPanel.section(localization.text("sheet.sectionOutput"))
        let pdf = button("sheet.exportPDF", #selector(exportSheetPDF)); UtilityPanel.prominent(pdf)
        sheetPanel.append(row([button("sheet.print", #selector(printPhotoSheet)), button("sheet.exportPNG", #selector(exportSheetPNG))])); sheetPanel.append(pdf)
        sheetPanel.note(localization.text("sheet.exportHelp")); sheetPanel.append(sheetPanel.status)
    }
    private func buildPrivacy() {
        privacyPanel.note(localization.text("utility.privacyTitle"), heading: true); privacyPanel.note(localization.text("privacy.help"))
        privacyPanel.section(localization.text("privacy.sectionRegions"))
        privacyPanel.append(row([button("privacy.select", #selector(selectPrivacyRegions)), button("privacy.findFaces", #selector(findFaces))]))
        privacyPanel.append(row([button("privacy.removeLast", #selector(removeLastPrivacy)), button("privacy.clear", #selector(clearPrivacy))]))
        privacyPanel.section(localization.text("privacy.mode"))
        privacyMode.addItems(withTitles: PrivacyStyle.allCases.map { localization.text("privacy.mode." + $0.rawValue) })
        privacyMode.target = self; privacyMode.action = #selector(privacyOptionsChanged)
        privacyMode.setAccessibilityIdentifier("privacy.mode"); privacyMode.setAccessibilityLabel(localization.text("privacy.mode")); privacyPanel.append(privacyMode)
        strengthLabel = privacyPanel.note(localization.text("privacy.strength")); strength.isContinuous = true; strength.target = self; strength.action = #selector(privacyOptionsChanged)
        strength.setAccessibilityIdentifier("privacy.strength"); strength.setAccessibilityLabel(localization.text("privacy.strength")); privacyPanel.append(strength)
        privacyPanel.callout(localization.text("privacy.sharingHelp"))
        let apply = button("privacy.apply", #selector(applyPrivacy)); UtilityPanel.prominent(apply)
        privacyPanel.append(row([button("privacy.cancel", #selector(cancelPrivacy)), apply])); privacyPanel.append(privacyPanel.status)
    }
    @objc private func changeOCRScope() { ocrScope.selectedSegment == 1 ? selectOCRRegion() : wholeOCRImage() }
    func attach(to workspace: WorkspaceView) {
        self.workspace = workspace; idPhoto.attach(workspace); workspace.sidebar.installPages([ocrPanel, sheetPanel, privacyPanel, idPhoto.panel])
        workspace.sidebar.pageChanged = { [weak self] page in self?.changePage(page) }
        workspace.presentationDismissed = { [weak self] in
            guard let self else { return }; capture = nil; previewOriginal = nil
            guard !transitioning else { return }
            cancelInteractive(); workspace.sidebar.showPage(0)
        }
        synchronizeActiveDocument()
    }
    private var context: String? { coordinator.active.map { $0.model.id.uuidString + ":" + $0.history.stateID.uuidString } }
    private var canUseImage: Bool { coordinator.active.map { !$0.hasSession && !$0.isInteractionLocked } ?? false }
    func synchronizeActiveDocument() {
        idPhoto.synchronize()
        if activeContext != context {
            cancelInteractive(); activeContext = context; ocrRegion = nil; ocrScope.selectedSegment = 0; privacyRegions = []; ocrText.string = ""
            capture = nil; previewOriginal = nil; renderedPrivacy = false
        }
        regionInfo.stringValue = ocrRegion.map { String(format: localization.text("ocr.regionFormat"), $0.x, $0.y, $0.width, $0.height) } ?? localization.text("ocr.fullRegion")
        updateControls()
    }
    private func updateControls() {
        controls["ocr.run"]?.isEnabled = canUseImage && !ocrBusy; ocrScope.isEnabled = canUseImage && !ocrBusy
        controls["ocr.cancel"]?.isHidden = !ocrBusy
        for key in ["ocr.copy", "ocr.save"] { controls[key]?.isEnabled = !ocrBusy && !ocrText.string.isEmpty }
        ocrText.isEditable = !ocrBusy
        for key in ["privacy.select", "privacy.findFaces"] { controls[key]?.isEnabled = canUseImage && !privacyBusy }
        controls["privacy.apply"]?.isEnabled = canUseImage && !privacyBusy && renderedPrivacy && !privacyRegions.isEmpty
        for key in ["privacy.clear", "privacy.removeLast"] { controls[key]?.isEnabled = !privacyBusy && !privacyRegions.isEmpty }
        controls["privacy.cancel"]?.isEnabled = privacyBusy || capture != nil || !privacyRegions.isEmpty
        privacyMode.isEnabled = !privacyBusy; strength.isEnabled = !privacyBusy && selectedPrivacyStyle != .cover
        // Cover has no strength; hide the slider instead of leaving a dead control.
        strength.isHidden = selectedPrivacyStyle == .cover; strengthLabel?.isHidden = strength.isHidden
        controls["sheet.addCurrent"]?.isEnabled = canUseImage && !sheetBusy && entries.count < PhotoSheetEngine.maximumPhotos
        controls["sheet.addFiles"]?.isEnabled = !sheetBusy && entries.count < PhotoSheetEngine.maximumPhotos
        controls["sheet.cancelImport"]?.isHidden = !sheetBusy
        let selection = entries.indices.contains(photos.selectedRow)
        for key in ["sheet.up", "sheet.down", "sheet.remove"] { controls[key]?.isEnabled = selection && !sheetBusy }
        controls["sheet.up"]?.isEnabled = selection && photos.selectedRow > 0 && !sheetBusy
        controls["sheet.down"]?.isEnabled = selection && photos.selectedRow + 1 < entries.count && !sheetBusy
        for key in ["sheet.exportPDF", "sheet.exportPNG", "sheet.print"] { controls[key]?.isEnabled = canPrintPhotoSheet }
        caption.isEnabled = selection && !sheetBusy
        for control in [sheetTitle, sheetNote] { control.isEnabled = !sheetBusy }
        for control in [perPage, orientation, pageChoice,layoutPresets] { control.isEnabled = !sheetBusy }
        controls["sheet.savePreset"]?.isEnabled = !sheetBusy && sheetPreferences.sheetPresets.count < 20
        for key in ["sheet.renamePreset","sheet.deletePreset"] { controls[key]?.isEnabled = !sheetBusy && selectedSheetPresetID != nil }
        fileNames.isEnabled = !sheetBusy; photos.isEnabled = !sheetBusy
        if !canUseImage {
            let key = coordinator.active == nil ? "utility.noImage" : "utility.finishDraft"
            if !ocrBusy { ocrPanel.status.stringValue = localization.text(key) }
            if !privacyBusy { privacyPanel.status.stringValue = localization.text(key) }
        } else if !ocrBusy, ocrText.string.isEmpty,
                  [localization.text("utility.noImage"), localization.text("utility.finishDraft")].contains(ocrPanel.status.stringValue) {
            ocrPanel.status.stringValue = localization.text("ocr.readyImage")
        }
    }
    private func changePage(_ page: Int) {
        cancelInteractive(); transitioning = true; workspace?.dismissPresentation(); transitioning = false
        if page == 2 { scheduleSheetPreview() }
        else if page == 3, canUseImage { prepareCapture(privacy: true) }
        else if page == 4 { idPhoto.prepare() }
        updateControls()
    }
    private func cancelInteractive() {
        idPhoto.cancel()
        privacyPreviewQueue.cancel(); Task { await privacyEngine.clearPreview() }
        ocrGeneration = UUID(); ocrTask?.cancel(); ocrTask = nil; ocrBusy = false
        captureGeneration = UUID(); captureTask?.cancel(); captureTask = nil
        privacyGeneration = UUID(); previewGeneration = UUID(); privacyTask?.cancel(); privacyTask = nil; privacyBusy = false
        renderedPrivacy = false
    }
    private func failure(_ error: Error, panel: UtilityPanel) {
        if error is CancellationError { panel.status.stringValue = localization.text("action.cancel") }
        else if let error = error as? UtilityError { panel.status.stringValue = localization.text(error.localizationKey) }
        else if error is PhotoSheetError { panel.status.stringValue = localization.text("sheet.captionTooLong") }
        else if let error = error as? ImageImportError { panel.status.stringValue = localization.text(error.key) }
        else { panel.status.stringValue = localization.text("utility.error") + " " + error.localizedDescription }
    }
    @objc func runOCR() {
        guard canUseImage, !ocrBusy, let document = coordinator.active else { return }
        let snapshot = document.snapshot(), anchor = context, token = UUID(), region = ocrRegion ?? EvidenceRegion(x: 0, y: 0, width: snapshot.model.canvas.width, height: snapshot.model.canvas.height)
        let recognize = recognition
        ocrGeneration = token; ocrBusy = true; ocrText.string = ""; ocrPanel.status.stringValue = localization.text("ocr.processing"); updateControls()
        ocrTask = Task { [weak self] in
            guard let self else { return }
            defer { if ocrGeneration == token { ocrBusy = false; ocrTask = nil; updateControls() } }
            do {
                let image = try await coordinator.utilityPipeline.renderRegion(model: snapshot.model, assets: snapshot.assets, region: region)
                try Task.checkCancellation()
                let local = EvidenceRegion(x: 0, y: 0, width: region.width, height: region.height)
                let result = try await OCRExecution.run { try recognize(image, local, $0) }
                try Task.checkCancellation(); guard context == anchor, ocrGeneration == token else { return }
                ocrText.string = result.text; ocrPanel.status.stringValue = localization.text(result.text.isEmpty ? "ocr.noText" : "ocr.completed")
                if result.lowConfidenceCount > 0 {
                    ocrPanel.status.stringValue += " " + String(format: localization.text("ocr.lowConfidence"), locale: Locale.current, result.lowConfidenceCount)
                }
            } catch { if context == anchor, ocrGeneration == token { failure(error, panel: ocrPanel) } }
        }
    }
    @objc func cancelOCR() {
        ocrGeneration = UUID(); ocrTask?.cancel(); ocrTask = nil; ocrBusy = false
        ocrPanel.status.stringValue = localization.text("ocr.cancelled"); updateControls()
    }
    @objc private func selectOCRRegion() { guard canUseImage, !ocrBusy else { return }; prepareCapture(privacy: false) }
    @objc private func wholeOCRImage() { ocrRegion = nil; ocrScope.selectedSegment = 0; if workspace?.sidebar.selectedPage == 1 { capture?.regions = [] }; synchronizeActiveDocument() }
    @objc private func copyOCR() { guard !ocrText.string.isEmpty else { return }; NSPasteboard.general.clearContents(); NSPasteboard.general.setString(ocrText.string, forType: .string) }
    @objc private func saveOCR() {
        guard !ocrText.string.isEmpty, let url = destination("OCR.txt", type: .plainText) else { return }
        let text = ocrText.string
        Task { do { try coordinator.protectDestination?(url); try await ImageFiles.write(Data(text.utf8), to: url); ocrPanel.status.stringValue = localization.text("utility.exported") } catch { failure(error, panel: ocrPanel) } }
    }
    private func prepareCapture(privacy: Bool) {
        guard canUseImage, let document = coordinator.active else { return }
        let snapshot = document.snapshot(), anchor = context, generation = UUID(); captureGeneration = generation
        captureTask?.cancel()
        let panel = privacy ? privacyPanel : ocrPanel; panel.status.stringValue = localization.text("utility.preparing")
        captureTask = Task { [weak self] in
            guard let self else { return }
            do {
                let image = try await coordinator.utilityPipeline.exportImage(snapshot: snapshot, options: ExportOptions(size: snapshot.model.canvas, ppi: snapshot.model.ppi), previewEdge: 2000)
                try Task.checkCancellation(); guard context == anchor, captureGeneration == generation, workspace?.sidebar.selectedPage == (privacy ? 3 : 1) else { return }
                let picker = UtilityCanvasView(image: image, sourceSize: snapshot.model.canvas, selectable: true, multiple: privacy)
                picker.regions = privacy ? privacyRegions : ocrRegion.map { [$0] } ?? []
                picker.setAccessibilityIdentifier(privacy ? "privacy.canvas" : "ocr.canvas")
                picker.setAccessibilityLabel(localization.text(privacy ? "privacy.help" : "ocr.selectRegion"))
                picker.selectionChanged = { [weak self] regions in
                    guard let self else { return }
                    if privacy { privacyRegions = regions; schedulePrivacyPreview() }
                    else { ocrRegion = regions.first; ocrScope.selectedSegment = regions.isEmpty ? 0 : 1; synchronizeActiveDocument() }
                }
                picker.selectionLimit = { [weak self] in self?.privacyPanel.status.stringValue = self?.localization.text("privacy.regionLimit") ?? "" }
                picker.cancel = { [weak self] in if privacy { self?.cancelPrivacy() } else { self?.wholeOCRImage() } }
                capture = picker; previewOriginal = image; workspace?.showPresentation(picker)
                if privacy { schedulePrivacyPreview() } else { panel.status.stringValue = localization.text("ocr.selectHelp") }
                updateControls()
            } catch { if context == anchor, captureGeneration == generation { failure(error, panel: panel) } }
        }
    }
    /// Whole-number strength: dragging revisits the same values, so preview patches come
    /// from cache, and the committed patch matches the last preview exactly.
    private var privacyStrength: Double { min(100, max(1, strength.doubleValue.rounded())) }
    private var selectedPrivacyStyle: PrivacyStyle { PrivacyStyle.allCases[max(0, privacyMode.indexOfSelectedItem)] }
    @objc private func selectPrivacyRegions() { guard canUseImage, !privacyBusy else { return }; prepareCapture(privacy: true) }
    @objc func privacyOptionsChanged() { schedulePrivacyPreview() }
    private struct PrivacyPreviewRequest {
        let image: CGImage; let canvas: CanvasSize; let regions: [EvidenceRegion]
        let style: PrivacyStyle; let strength: Double; let anchor: String?; let generation: UUID
    }
    private lazy var privacyPreviewQueue: LatestWorkQueue<PrivacyPreviewRequest, CGImage> = makePrivacyPreviewQueue()
    private func makePrivacyPreviewQueue() -> LatestWorkQueue<PrivacyPreviewRequest, CGImage> {
        LatestWorkQueue<PrivacyPreviewRequest, CGImage>(operation: { [weak self] request in
        guard let self else { throw CancellationError() }
        return try await privacyEngine.preview(image: request.image, modelSize: request.canvas, regions: request.regions, style: request.style, strength: request.strength)
    }, completion: { [weak self] request, result in
        guard let self, context == request.anchor, workspace?.sidebar.selectedPage == 3 else { return }
        switch result {
        case .success(let image):
            capture?.updateImage(image)
            // Intermediate frames stay visible during a continuous drag. Apply is
            // enabled only when the displayed image matches the latest parameters.
            if previewGeneration == request.generation {
                renderedPrivacy = true; capture?.regions = request.regions
                privacyPanel.status.stringValue = String(format: localization.text("privacy.regionsFormat"), request.regions.count) + " " + localization.text("privacy.reviewFaces")
                updateControls()
            }
        case .failure(let error):
            if previewGeneration == request.generation, !(error is CancellationError) { failure(error, panel: privacyPanel) }
        }
    })
    }
    private func schedulePrivacyPreview() {
        guard let image = previewOriginal, let canvas = coordinator.active?.model.canvas, workspace?.sidebar.selectedPage == 3 else { return }
        previewGeneration = UUID(); renderedPrivacy = false; updateControls()
        privacyPreviewQueue.submit(PrivacyPreviewRequest(image: image, canvas: canvas, regions: privacyRegions, style: selectedPrivacyStyle,
            strength: privacyStrength, anchor: context, generation: previewGeneration))
    }
    @objc private func removeLastPrivacy() { if !privacyRegions.isEmpty { privacyRegions.removeLast() }; capture?.regions = privacyRegions; schedulePrivacyPreview() }
    @objc private func clearPrivacy() { privacyRegions = []; capture?.regions = []; schedulePrivacyPreview() }
    @objc func cancelPrivacy() {
        privacyPreviewQueue.cancel(); Task { await privacyEngine.clearPreview() }
        privacyTask?.cancel(); previewGeneration = UUID(); privacyGeneration = UUID(); privacyBusy = false
        privacyRegions = []; renderedPrivacy = false; capture?.regions = []
        if let previewOriginal { capture?.updateImage(previewOriginal) }
        privacyPanel.status.stringValue = localization.text("privacy.cancelled"); updateControls()
    }
    @objc private func findFaces() {
        guard canUseImage, !privacyBusy else { return }
        if previewOriginal == nil { prepareCapture(privacy: true); return }
        guard let image = previewOriginal, let canvas = coordinator.active?.model.canvas else { return }
        let anchor = context, generation = UUID(); privacyGeneration = generation; privacyBusy = true
        privacyPanel.status.stringValue = localization.text("privacy.finding"); updateControls()
        privacyTask = Task { [weak self] in
            guard let self else { return }
            defer { if privacyGeneration == generation { privacyBusy = false; updateControls() } }
            do {
                let regions = try await privacyEngine.faces(image: image, modelSize: canvas)
                try Task.checkCancellation(); guard context == anchor, privacyGeneration == generation else { return }
                privacyRegions = regions; capture?.regions = regions; schedulePrivacyPreview()
                privacyPanel.status.stringValue = localization.text(regions.isEmpty ? "privacy.noFaces" : "privacy.reviewFaces")
            } catch { if context == anchor, privacyGeneration == generation { failure(error, panel: privacyPanel) } }
        }
    }
    @objc func applyPrivacy() {
        guard canUseImage, !privacyBusy, renderedPrivacy, !privacyRegions.isEmpty, let document = coordinator.active else { return }
        let snapshot = document.snapshot(), regions = privacyRegions, style = selectedPrivacyStyle, value = privacyStrength, anchor = context, generation = UUID()
        privacyGeneration = generation; privacyBusy = true; privacyPanel.status.stringValue = localization.text("utility.preparing"); updateControls()
        privacyPreviewQueue.cancel(); privacyTask?.cancel()
        privacyTask = Task { [weak self, weak document] in
            guard let self, let document else { return }
            defer { if privacyGeneration == generation { privacyBusy = false; updateControls() } }
            do {
                let patches: [PrivacyPatch]
                if style == .cover { patches = regions.map { PrivacyPatch(region: $0, asset: nil) } }
                else {
                    let image = try await coordinator.utilityPipeline.renderDocument(model: snapshot.model, assets: snapshot.assets)
                    patches = try await privacyEngine.patches(image: image, regions: regions, style: style, strength: value, ppi: snapshot.model.ppi)
                }
                try Task.checkCancellation(); guard context == anchor, privacyGeneration == generation else { return }
                try document.applyPrivacy(patches, style: style)
                privacyRegions = []; renderedPrivacy = false
                transitioning = true; workspace?.dismissPresentation(); transitioning = false; workspace?.sidebar.showPage(0)
                privacyPanel.status.stringValue = localization.text("privacy.applied")
            } catch { if context == anchor, privacyGeneration == generation { failure(error, panel: privacyPanel) } }
        }
    }
    func numberOfRows(in tableView: NSTableView) -> Int { entries.count }
    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        guard entries.indices.contains(row) else { return nil }
        // Two centred lines fill the 42 pt row: name, then the caption (or pixel size) so each
        // photo's caption can be checked without selecting it.
        let entry = entries[row]
        let value = NSTextField(labelWithString: "\(row + 1). " + entry.name)
        value.font = .systemFont(ofSize: 12); value.lineBreakMode = .byTruncatingMiddle
        value.setAccessibilityLabel("\(row + 1). " + entry.name); value.setAccessibilityIdentifier("sheet.photo.\(row)")
        let detail = NSTextField(labelWithString: entry.caption.isEmpty ? "\(entry.pixels.width) × \(entry.pixels.height) px" : entry.caption)
        detail.font = .systemFont(ofSize: 11); detail.textColor = .secondaryLabelColor; detail.lineBreakMode = .byTruncatingTail
        detail.setAccessibilityIdentifier("sheet.photo.\(row).detail")
        for label in [value, detail] { label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal) }
        let lines = NSStackView(views: [value, detail]); lines.orientation = .vertical; lines.alignment = .leading; lines.spacing = 1
        lines.translatesAutoresizingMaskIntoConstraints = false
        let cell = NSTableCellView(); cell.addSubview(lines); cell.textField = value
        NSLayoutConstraint.activate([lines.leadingAnchor.constraint(equalTo: cell.leadingAnchor, constant: 4),
                                     lines.trailingAnchor.constraint(lessThanOrEqualTo: cell.trailingAnchor, constant: -4),
                                     lines.centerYAnchor.constraint(equalTo: cell.centerYAnchor)])
        return cell
    }
    func tableViewSelectionDidChange(_ notification: Notification) {
        updatingFields = true; caption.stringValue = entries.indices.contains(photos.selectedRow) ? entries[photos.selectedRow].caption : ""; updatingFields = false; updateControls()
    }
    func textDidChange(_ notification: Notification) { updateControls() }
    func controlTextDidChange(_ notification: Notification) {
        guard !updatingFields else { return }
        if notification.object as? NSTextField === caption, entries.indices.contains(photos.selectedRow) {
            let row = photos.selectedRow; entries[row].caption = caption.stringValue
            photos.reloadData(forRowIndexes: IndexSet(integer: row), columnIndexes: IndexSet(integer: 0))
        }
        if [sheetTitle, sheetNote, caption].contains(where: { $0 === notification.object as? NSTextField }) { scheduleSheetPreview() }
    }
    var sheetSettings: PhotoSheetSettings { PhotoSheetSettings(title: sheetTitle.stringValue, note: sheetNote.stringValue, perPage: [1, 2, 4, 6][max(0, perPage.indexOfSelectedItem)], landscape: orientation.indexOfSelectedItem == 1, showsFileNames: fileNames.state == .on) }
    private func refreshPhotos(selected: Int) {
        photos.reloadData()
        if !entries.isEmpty { photos.selectRowIndexes(IndexSet(integer: min(max(0, selected), entries.count - 1)), byExtendingSelection: false) }
        else { photos.deselectAll(nil); caption.stringValue = "" }
        updateControls(); scheduleSheetPreview()
    }
    func appendPhoto(_ entry: PhotoSheetEntry) throws {
        let candidates = entries + [entry]; try PhotoSheetEngine.validate(candidates, settings: sheetSettings)
        entries = candidates; refreshPhotos(selected: entries.count - 1)
    }
    @objc private func addCurrentPhoto() {
        guard canUseImage, !sheetBusy, let document = coordinator.active else { return }
        let snapshot = document.snapshot(); startAdding {
            let size = try ImagePipeline.reducedSize(width: snapshot.model.canvas.width, height: snapshot.model.canvas.height, pixelBudget: 4_000_000)
            let image = try await self.coordinator.utilityPipeline.exportImage(snapshot: snapshot, options: ExportOptions(size: size, ppi: snapshot.model.ppi))
            let data = try ImageFiles.pngBytes(image, ppi: snapshot.model.ppi)
            return [PhotoSheetEntry(name: snapshot.model.name, pixels: size, data: data)]
        }
    }
    @objc private func addPhotoFiles() {
        guard !sheetBusy else { return }
        let panel = NSOpenPanel(); panel.allowedContentTypes = [.png, .jpeg, .heic, .heif]; panel.canChooseDirectories = false; panel.allowsMultipleSelection = true
        panel.message = localization.text("sheet.chooseFiles"); guard panel.runModal() == .OK else { return }
        let urls = panel.urls
        guard entries.count + urls.count <= PhotoSheetEngine.maximumPhotos else { sheetPanel.status.stringValue = localization.text("sheet.limit"); return }
        startAdding {
            var output: [PhotoSheetEntry] = []
            for url in urls {
                try Task.checkCancellation()
                let asset = try await self.coordinator.utilityPipeline.prepare(.file(url), budget: ImportBudget(remainingPixels: 4_000_000), allowResize: true)
                let image = try await self.coordinator.utilityPipeline.normalizedImage(asset)
                let data = try ImageFiles.pngBytes(image, ppi: 72)
                output.append(PhotoSheetEntry(name: url.lastPathComponent, pixels: asset.descriptor.size, data: data))
                guard output.reduce(0, { $0 + $1.data.count }) + self.entries.reduce(0, { $0 + $1.data.count }) <= PhotoSheetEngine.maximumBytes else { throw DocumentError.resourceLimit }
            }
            return output
        }
    }
    private func startAdding(_ operation: @escaping @MainActor () async throws -> [PhotoSheetEntry]) {
        sheetBusy = true; sheetPanel.status.stringValue = localization.text("sheet.adding"); updateControls()
        sheetTask = Task { [weak self] in
            guard let self else { return }; defer { sheetBusy = false; sheetTask = nil; updateControls() }
            do {
                let output = try await operation(); try Task.checkCancellation()
                let candidates = entries + output; try PhotoSheetEngine.validate(candidates, settings: sheetSettings)
                entries = candidates; refreshPhotos(selected: entries.count - output.count)
            } catch { failure(error, panel: sheetPanel) }
        }
    }
    @objc private func cancelSheetImport() { sheetTask?.cancel() }
    @objc private func movePhotoUp() { reorderPhoto(delta: -1) }
    @objc private func movePhotoDown() { reorderPhoto(delta: 1) }
    func reorderPhoto(delta: Int) {
        let index = photos.selectedRow, next = index + delta
        guard !sheetBusy, entries.indices.contains(index), entries.indices.contains(next) else { return }
        entries.swapAt(index, next); refreshPhotos(selected: next)
    }
    @objc private func removePhoto() {
        let row = photos.selectedRow; guard !sheetBusy, entries.indices.contains(row) else { return }
        entries.remove(at: row); refreshPhotos(selected: row)
    }
    private var defaultSheetLayouts:[PhotoSheetLayout] { [.init(perPage:2),.init(perPage:4),.init(perPage:6),.init(perPage:2,landscape:true)] }
    private func refreshSheetPresets() {
        let values=sheetPreferences.sheetPresets
        layoutPresets.removeAllItems();layoutPresets.addItem(withTitle:localization.text("sheet.customLayout"))
        for key in ["sheet.preset.two","sheet.preset.four","sheet.preset.six","sheet.preset.landscape"] { layoutPresets.addItem(withTitle:localization.text(key)) }
        layoutPresets.addItems(withTitles:values.map(\.name))
        if let id=selectedSheetPresetID,let i=values.firstIndex(where:{$0.id==id}) { layoutPresets.selectItem(at:i+5) }
        else { selectedSheetPresetID=nil;layoutPresets.selectItem(at:0) }
    }
    func applySheetLayout(_ layout:PhotoSheetLayout) throws {
        guard !sheetBusy else { throw DocumentError.activeSession }
        let next=try layout.applying(to:sheetSettings)
        perPage.selectItem(at:[1,2,4,6].firstIndex(of:next.perPage)!);orientation.selectItem(at:next.landscape ? 1:0);fileNames.state=next.showsFileNames ? .on:.off
        sheetPage=0;scheduleSheetPreview();updateControls()
    }
    @objc private func selectSheetPreset() {
        let index=layoutPresets.indexOfSelectedItem
        guard !sheetBusy,index > 0 else { selectedSheetPresetID=nil;updateControls();return }
        do {
            if index <= 4 { selectedSheetPresetID=nil;try applySheetLayout(defaultSheetLayouts[index-1]) }
            else { let values=sheetPreferences.sheetPresets;guard values.indices.contains(index-5) else { return };selectedSheetPresetID=values[index-5].id;try applySheetLayout(values[index-5].layout) }
        } catch { failure(error,panel:sheetPanel) }
    }
    private func presetName(_ current:String) -> String? {
        let alert=NSAlert();alert.messageText=localization.text("sheet.presetName")
        let field=NSTextField(string:current);field.frame=NSRect(x:0,y:0,width:260,height:24);alert.accessoryView=field
        alert.addButton(withTitle:localization.text("action.save"));alert.addButton(withTitle:localization.text("action.cancel"));alert.window.initialFirstResponder=field
        guard alert.runModal() == .alertFirstButtonReturn else { return nil };return field.stringValue.trimmingCharacters(in:.whitespacesAndNewlines)
    }
    @objc private func saveSheetPreset() {
        guard !sheetBusy,let name=presetName("") else { return }
        do { var values=sheetPreferences.sheetPresets;let preset=PhotoSheetPreset(name:name,layout:PhotoSheetLayout(sheetSettings));values.append(preset);try sheetPreferences.saveSheetPresets(values);selectedSheetPresetID=preset.id;refreshSheetPresets();updateControls() } catch { failure(error,panel:sheetPanel) }
    }
    @objc private func renameSheetPreset() {
        var values=sheetPreferences.sheetPresets
        guard !sheetBusy,let i=values.firstIndex(where:{$0.id==selectedSheetPresetID}),let name=presetName(values[i].name) else { return }
        do { values[i].name=name;try sheetPreferences.saveSheetPresets(values);refreshSheetPresets();updateControls() } catch { failure(error,panel:sheetPanel) }
    }
    @objc private func deleteSheetPreset() {
        guard !sheetBusy,let id=selectedSheetPresetID else { return }
        do { try sheetPreferences.saveSheetPresets(sheetPreferences.sheetPresets.filter { $0.id != id });selectedSheetPresetID=nil;refreshSheetPresets();updateControls() } catch { failure(error,panel:sheetPanel) }
    }
    @objc private func sheetOptionsChanged() { selectedSheetPresetID=nil;layoutPresets.selectItem(at:0);updateControls();sheetPage = 0; scheduleSheetPreview() }
    @objc private func changeSheetPage() { sheetPage = max(0, pageChoice.indexOfSelectedItem); scheduleSheetPreview() }
    private func scheduleSheetPreview() {
        sheetPreviewTask?.cancel(); let token = UUID(); sheetGeneration = token
        let settings = sheetSettings, entries = entries
        let count = PhotoSheetEngine.pageCount(entries.count, perPage: settings.perPage)
        sheetPage = min(max(0, sheetPage), max(0, count - 1)); pageChoice.removeAllItems()
        for page in 0..<count { pageChoice.addItem(withTitle: String(format: localization.text("sheet.pageFormat"), page + 1, count)) }
        if count > 0 { pageChoice.selectItem(at: sheetPage) }
        guard !entries.isEmpty else {
            sheetPanel.status.stringValue = localization.text("sheet.empty")
            if workspace?.sidebar.selectedPage == 2 { transitioning = true; workspace?.dismissPresentation(); transitioning = false }
            return
        }
        guard workspace?.sidebar.selectedPage == 2 else { return }
        let index = sheetPage, language = localization.language
        sheetPanel.status.stringValue = localization.text("utility.preparing")
        sheetPreviewTask = Task { [weak self] in
            guard let self else { return }
            do {
                try await Task.sleep(for: .milliseconds(90)); try Task.checkCancellation()
                let image = try await sheetRenderer.page(entries: entries, settings: settings, index: index, language: language)
                try Task.checkCancellation(); guard sheetGeneration == token, workspace?.sidebar.selectedPage == 2 else { return }
                let size = try CanvasSize(width: image.width, height: image.height)
                if let sheetView, sheetView.sourceSize == size, workspace?.presentation === sheetView { sheetView.updateImage(image) }
                else {
                    let preview = UtilityCanvasView(image: image, sourceSize: size)
                    preview.setAccessibilityIdentifier("sheet.preview"); preview.setAccessibilityLabel(localization.text("sheet.preview"))
                    sheetView = preview; workspace?.showPresentation(preview)
                }
                sheetPanel.status.stringValue = String(format: localization.text("sheet.summary"), entries.count, count)
            } catch { if sheetGeneration == token { failure(error, panel: sheetPanel) } }
        }
    }
    private func destination(_ name: String, type: UTType) -> URL? {
        let panel = NSSavePanel(); panel.allowedContentTypes = [type]; panel.canCreateDirectories = true; panel.nameFieldStringValue = name
        guard panel.runModal() == .OK else { return nil }; return panel.url
    }
    @objc private func exportSheetPDF() {
        guard !sheetBusy, !entries.isEmpty, let url = destination("Bang-anh.pdf", type: .pdf) else { return }
        exportSheet(to: url, png: false)
    }
    @objc func printPhotoSheet() {
        guard canPrintPhotoSheet, let window = workspace?.window, window.attachedSheet == nil else { return }
        let entries = entries, settings = sheetSettings, language = localization.language
        sheetBusy = true; updateControls(); sheetPanel.status.stringValue = localization.text("utility.preparing")
        sheetTask = Task { [weak self] in
            guard let self else { return }
            do {
                let job = Task.detached(priority: .userInitiated) { try PhotoSheetEngine.pdf(entries: entries, settings: settings, language: language) }
                let bytes = try await withTaskCancellationHandler(operation: { try await job.value }, onCancel: { job.cancel() })
                try Task.checkCancellation()
                guard window.isVisible, window.attachedSheet == nil else { sheetBusy = false; sheetTask = nil; updateControls(); return }
                let printing = try PhotoSheetPrinting(data: bytes, settings: settings, title: settings.title)
                sheetPrinting = printing
                printing.completed = { [weak self, weak printing] success in
                    guard let self else { return }
                    let key = printing?.completionMessageKey(success: success) ?? "print.notSent"
                    sheetPrinting = nil; sheetBusy = false; sheetTask = nil; updateControls()
                    sheetPanel.status.stringValue = localization.text(key)
                }
                printing.run(for: window)
            } catch {
                sheetBusy = false; sheetTask = nil; updateControls()
                if !(error is CancellationError) { failure(error, panel: sheetPanel) }
            }
        }
    }
    @objc private func exportSheetPNG() {
        guard !sheetBusy, !entries.isEmpty, let url = destination("Bang-anh-\(sheetPage + 1).png", type: .png) else { return }
        exportSheet(to: url, png: true)
    }
    private func exportSheet(to url: URL, png: Bool) {
        let entries = entries, settings = sheetSettings, language = localization.language, page = sheetPage
        sheetBusy = true; updateControls(); sheetPanel.status.stringValue = localization.text("utility.preparing")
        sheetTask = Task { [weak self] in
            guard let self else { return }; defer { sheetBusy = false; sheetTask = nil; updateControls() }
            do {
                try coordinator.protectDestination?(url)
                let task = Task.detached(priority: .userInitiated) {
                    if png {
                        let image = try PhotoSheetEngine.page(entries: entries, settings: settings, index: page, dpi: 300, language: language)
                        return try ImageFiles.pngBytes(image, ppi: 300)
                    }
                    return try PhotoSheetEngine.pdf(entries: entries, settings: settings, language: language)
                }
                let bytes = try await withTaskCancellationHandler(operation: { try await task.value }, onCancel: { task.cancel() })
                try Task.checkCancellation(); try await ImageFiles.write(bytes, to: url)
                sheetPanel.status.stringValue = localization.text("utility.exported")
            } catch { failure(error, panel: sheetPanel) }
        }
    }
}
