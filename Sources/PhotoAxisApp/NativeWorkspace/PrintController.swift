import AppKit
import UniformTypeIdentifiers
import PhotoAxisCore

/// A snapshot-bound print sheet. Layout edits only redraw the cached preview;
/// a full-resolution visible composite is evaluated once for PDF/printer output.
@MainActor final class PrintController: NSWindowController, NSTextFieldDelegate {
    let paper = NSPopUpButton(), orientation = NSPopUpButton(), sizing = NSPopUpButton()
    let widthField = NSTextField(), countField = NSTextField(), marginField = NSTextField(), gapField = NSTextField()
    let marks = NSButton(checkboxWithTitle: "", target: nil, action: nil)
    let preview = PhotoPrintPreview(), notice = NSTextField(wrappingLabelWithString: "")
    let printButton = NSButton(), pdfButton = NSButton(), cancelButton = NSButton()
    let snapshot: ProjectSnapshot
    private let pipeline: ImagePipeline, localization: L10n, output = PhotoPrintOutput()
    private(set) var printInfo: NSPrintInfo
    private(set) var isPreparing = false
    private var previewTask: Task<Void, Never>?, outputTask: Task<Void, Never>?
    private var fullImage: CGImage?, operation: NSPrintOperation?, printerPanel: NSPrintPanel?
    private var cancelled = false
    private var customPaper: CGSize?
    init(snapshot: ProjectSnapshot, pipeline: ImagePipeline = ImagePipeline(), localization: L10n, defaults: PrintDefaults = PrintDefaults()) {
        self.snapshot = snapshot; self.pipeline = pipeline; self.localization = localization
        printInfo = NSPrintInfo(dictionary: [:])
        printInfo.jobDisposition = .spool; printInfo.scalingFactor = 1
        printInfo.dictionary()[NSPrintInfo.AttributeKey.pagesAcross] = 1; printInfo.dictionary()[NSPrintInfo.AttributeKey.pagesDown] = 1
        printInfo.isHorizontallyCentered = false; printInfo.isVerticallyCentered = false
        printInfo.horizontalPagination = .clip; printInfo.verticalPagination = .clip
        printInfo.leftMargin = 0; printInfo.rightMargin = 0; printInfo.topMargin = 0; printInfo.bottomMargin = 0
        let defaults = defaults.validated()
        printInfo.orientation = .portrait; printInfo.paperSize = PhotoPrintPaper(rawValue: defaults.paper)!.size
        if defaults.landscape { printInfo.orientation = .landscape }
        let panel = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 740, height: 535), styleMask: [.titled], backing: .buffered, defer: false)
        panel.title = localization.text("print.title"); panel.isReleasedWhenClosed = false
        let root = SurfaceView(); panel.contentView = root; super.init(window: panel)
        preview.frame = NSRect(x: 20, y: 22, width: 320, height: 402); preview.setAccessibilityLabel(localization.text("print.preview")); root.addSubview(preview)
        paper.addItems(withTitles: ["A4 · 210 × 297 mm", "Letter · 8.5 × 11 in", localization.text("print.paperPhoto")])
        orientation.addItems(withTitles: [localization.text("print.portrait"), localization.text("print.landscape")])
        paper.selectItem(at: defaults.paper); orientation.selectItem(at: defaults.landscape ? 1 : 0)
        sizing.addItems(withTitles: [localization.text("print.fit"), localization.text("print.actual"), localization.text("print.widthMode")])
        let width = Double(snapshot.model.canvas.width) * 2.54 / snapshot.model.ppi
        let height = Double(snapshot.model.canvas.height) * 2.54 / snapshot.model.ppi
        // Small, high-resolution documents (including 3×4/4×6) start at real size.
        if snapshot.model.ppi >= 150, width <= 10, height <= 15 { sizing.selectItem(at: 1) }
        widthField.stringValue = DocumentNumber.format(min(100, max(0.5, width)), language: Locale.current.identifier)
        countField.stringValue = "1"
        marginField.stringValue = DocumentNumber.format(defaults.marginMM, language: Locale.current.identifier)
        gapField.stringValue = DocumentNumber.format(defaults.gapMM, language: Locale.current.identifier)
        let controls: [(String, NSControl)] = [("print.paper", paper), ("print.orientation", orientation), ("print.sizing", sizing), ("print.widthCM", widthField),
                                               ("print.imagesPerPage", countField), ("print.marginMM", marginField), ("print.gapMM", gapField)]
        for pair in controls {
            pair.1.setAccessibilityLabel(localization.text(pair.0)); pair.1.identifier = .init(pair.0)
            if let field = pair.1 as? NSTextField { field.delegate = self }
            else { pair.1.target = self; pair.1.action = #selector(layoutChanged) }
        }
        let grid = WorkspaceStyle.formGrid(controls.map { (localization.text($0.0), $0.1) }, controlWidth: 180, rowSpacing: 17)
        grid.frame = NSRect(x: 360, y: 26, width: 360, height: CGFloat(controls.count) * 45 - 17); root.addSubview(grid)
        marks.title = localization.text("print.cropMarks"); marks.frame = NSRect(x: 360, y: 350, width: 360, height: 26)
        marks.target = self; marks.action = #selector(layoutChanged); root.addSubview(marks)
        let help = NSTextField(wrappingLabelWithString: localization.text("print.help")); help.frame = NSRect(x: 360, y: 387, width: 360, height: 55)
        help.font = .systemFont(ofSize: 11); help.textColor = .secondaryLabelColor; root.addSubview(help)
        notice.frame = NSRect(x: 20, y: 440, width: 700, height: 45); notice.font = .systemFont(ofSize: 11); root.addSubview(notice)
        for (button, key, action, x) in [(cancelButton, "action.cancel", #selector(cancel), 347), (pdfButton, "print.savePDF", #selector(savePDF), 467), (printButton, "print.continue", #selector(printDocument), 587)] {
            button.title = localization.text(key); button.target = self; button.action = action; button.bezelStyle = .rounded
            button.frame = NSRect(x: x, y: 490, width: 133, height: 30); root.addSubview(button)
        }
        cancelButton.frame.size.width = 110; pdfButton.frame.size.width = 110
        cancelButton.keyEquivalent = "\u{1b}"; printButton.keyEquivalent = "\r"
        validateAndPreview()
        previewTask = Task { [weak self] in
            guard let self else { return }
            do {
                let image = try await pipeline.exportImage(snapshot: snapshot, options: ExportOptions(size: snapshot.model.canvas, ppi: snapshot.model.ppi), previewEdge: 1024)
                guard !Task.isCancelled, !cancelled else { return }; preview.image = image; validateAndPreview()
            } catch is CancellationError {} catch { guard !cancelled else { return }; showError("print.renderError") }
        }
    }
    required init?(coder: NSCoder) { fatalError("Use snapshot initializer") }
    func settings() throws -> PhotoPrintSettings {
        guard let mode = PhotoPrintSizing(rawValue: sizing.indexOfSelectedItem), let count = Int(countField.stringValue),
              let margin = DocumentNumber.parse(marginField.stringValue, language: Locale.current.identifier),
              let gap = DocumentNumber.parse(gapField.stringValue, language: Locale.current.identifier) else { throw PhotoPrintError.invalid }
        // Inactive controls must not trap a user after switching away from an
        // invalid custom width. Keep their text for a return to custom mode.
        let width: Double
        if mode == .width {
            guard let value = DocumentNumber.parse(widthField.stringValue, language: Locale.current.identifier) else { throw PhotoPrintError.invalid }
            width = value
        } else { width = 3 }
        let result = PhotoPrintSettings(sizing: mode, widthCM: width, imagesPerPage: count, marginMM: margin, gapMM: gap, cropMarks: marks.state == .on)
        try result.validate(); return result
    }
    func layout(using info: NSPrintInfo? = nil) throws -> PhotoPrintLayout {
        let info = info ?? printInfo
        return try PhotoPrintLayout.make(pixels: snapshot.model.canvas, ppi: snapshot.model.ppi, paper: info.paperSize, hardware: info.imageablePageBounds, settings: settings())
    }
    @objc func layoutChanged() {
        guard !isPreparing else { return }
        let size = PhotoPrintPaper(rawValue: paper.indexOfSelectedItem)?.size ?? customPaper ?? PhotoPrintPaper.a4.size
        printInfo.orientation = .portrait; printInfo.paperSize = size
        if orientation.indexOfSelectedItem == 1 { printInfo.orientation = .landscape }
        validateAndPreview()
    }
    func controlTextDidChange(_ notification: Notification) { validateAndPreview() }
    func validateAndPreview() {
        guard !cancelled else { return }
        widthField.isEnabled = !isPreparing && sizing.indexOfSelectedItem == 2
        do {
            let layout = try layout(); preview.layout = layout
            printButton.isEnabled = !isPreparing && preview.image != nil; pdfButton.isEnabled = printButton.isEnabled
            notice.textColor = .secondaryLabelColor
            if isPreparing { notice.stringValue = localization.text("print.preparing") }
            else if preview.image == nil { notice.stringValue = localization.text("print.loading") }
            else {
                let rect = layout.images[0]
                notice.stringValue = String(format: localization.text("print.summary"), rect.width / PhotoPrintLayout.pointsPerMM / 10,
                                           rect.height / PhotoPrintLayout.pointsPerMM / 10, layout.images.count, layout.effectivePPI)
                if let settings = try? settings(), settings.imagesPerPage > 1, settings.cropMarks, settings.gapMM < layout.gapMM {
                    notice.stringValue += "\n" + String(format: localization.text("print.markGap"), layout.gapMM)
                }
                // Low effective resolution is the one print problem the user can still fix; make it stand out.
                if layout.effectivePPI < 150 { notice.stringValue += "\n⚠︎ " + localization.text("print.lowResolution"); notice.textColor = .systemOrange }
            }
        } catch {
            preview.layout = nil; printButton.isEnabled = false; pdfButton.isEnabled = false
            showError(error as? PhotoPrintError == .doesNotFit ? "print.doesNotFit" : "print.invalid")
        }
    }
    private func showError(_ key: String, disablesOutput: Bool = true) {
        notice.stringValue = localization.text(key); notice.textColor = .systemRed
        if disablesOutput { printButton.isEnabled = false; pdfButton.isEnabled = false }
    }
    private func setBusy(_ busy: Bool) {
        isPreparing = busy
        for control in [paper, orientation, sizing, countField, marginField, gapField, marks] as [NSControl] { control.isEnabled = !busy }
        validateAndPreview()
    }
    private func prepare(_ completion: @escaping (CGImage) -> Void) {
        guard !cancelled, !isPreparing, (try? layout()) != nil, preview.image != nil else { return }
        setBusy(true)
        outputTask = Task { [weak self] in
            guard let self else { return }
            do {
                let image: CGImage
                if let fullImage { image = fullImage }
                else { image = try await pipeline.exportImage(snapshot: snapshot, options: ExportOptions(size: snapshot.model.canvas, ppi: snapshot.model.ppi)) }
                guard !Task.isCancelled, !cancelled else { return }; fullImage = image; completion(image)
            } catch is CancellationError {} catch { guard !cancelled else { return }; setBusy(false); showError("print.renderError") }
        }
    }
    @objc func savePDF() {
        prepare { [weak self] image in
            guard let self, let window else { return }
            let panel = NSSavePanel(); panel.allowedContentTypes = [.pdf]; panel.nameFieldStringValue = snapshot.model.name + ".pdf"
            panel.beginSheetModal(for: window) { [weak self] response in
                guard let self, !cancelled else { return }
                guard response == .OK, let url = panel.url else { setBusy(false); return }
                outputTask = Task { [weak self] in
                    guard let self else { return }
                    do {
                        try await output.write(image, layout: layout(), to: url)
                        guard !Task.isCancelled, !cancelled else { return }
                        setBusy(false); notice.stringValue = localization.text("print.savedPDF") + " " + url.lastPathComponent
                    } catch is CancellationError {} catch {
                        guard !cancelled else { return }; setBusy(false); showError("print.outputError", disablesOutput: false)
                    }
                }
            }
        }
    }
    @objc func printDocument() {
        prepare { [weak self] image in
            guard let self, let window else { return }
            // Manage the system panel explicitly so final paper/printer bounds
            // are checked before any job is submitted. PDF saving also has a
            // dedicated, deterministic path in this sheet.
            let panel = NSPrintPanel(); printerPanel = panel
            panel.options = [.showsCopies, .showsPaperSize, .showsOrientation]
            panel.beginSheet(using: printInfo, on: window) { [weak self] result in
                guard let self, !cancelled else { return }; printerPanel = nil
                guard result == .printed else { setBusy(false); return }
                printInfo = panel.printInfo.copy() as! NSPrintInfo
                let size = printInfo.paperSize
                let portrait = CGSize(width: min(size.width, size.height), height: max(size.width, size.height))
                orientation.selectItem(at: size.width > size.height ? 1 : 0)
                if let known = PhotoPrintPaper.allCases.first(where: { abs($0.size.width - portrait.width) < 1 && abs($0.size.height - portrait.height) < 1 }) { paper.selectItem(at: known.rawValue) }
                else {
                    customPaper = portrait
                    if paper.numberOfItems > 3 { paper.removeItem(at: 3) }
                    paper.addItem(withTitle: String(format: localization.text("print.printerPaper"), portrait.width / PhotoPrintLayout.pointsPerMM, portrait.height / PhotoPrintLayout.pointsPerMM)); paper.selectItem(at: 3)
                }
                printInfo.leftMargin = 0; printInfo.rightMargin = 0; printInfo.topMargin = 0; printInfo.bottomMargin = 0
                printInfo.horizontalPagination = .clip; printInfo.verticalPagination = .clip
                printInfo.isHorizontallyCentered = false; printInfo.isVerticallyCentered = false
                do {
                    try PhotoPrintLayout.validateNativeSettings(printInfo)
                    let layout = try layout(); preview.layout = layout
                    let operation = NSPrintOperation(view: PhotoPrintView(image: image, layout: layout), printInfo: printInfo)
                    operation.jobTitle = snapshot.model.name; operation.showsPrintPanel = false; operation.showsProgressPanel = true
                    self.operation = operation
                    operation.runModal(for: window, delegate: self, didRun: #selector(printFinished(_:success:context:)), contextInfo: nil)
                } catch {
                    setBusy(false)
                    if error as? PhotoPrintError == .pageTransform { showError("print.printerScaling", disablesOutput: false) }
                    else { showError("print.printerDoesNotFit") }
                }
            }
        }
    }
    @objc private func printFinished(_ operation: NSPrintOperation, success: Bool, context: UnsafeMutableRawPointer?) {
        self.operation = nil; setBusy(false)
        notice.stringValue = localization.text(success ? (operation.printInfo.jobDisposition == .save ? "print.savedNativePDF" : "print.sent") : "print.notSent")
        notice.textColor = success ? .secondaryLabelColor : .systemRed
    }
    @objc func cancel() {
        guard window?.attachedSheet == nil, operation == nil else { return }
        cancelled = true; previewTask?.cancel(); outputTask?.cancel(); fullImage = nil
        if let window, let parent = window.sheetParent { parent.endSheet(window) }
    }
}
