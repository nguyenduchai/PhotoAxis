import AppKit
import ViePhotoCore

@MainActor
final class OptionsBarView: SurfaceView {
    var quickExport: ((QuickExportPreset) -> Void)?
    let exportButton = NSPopUpButton()
    var fitCanvas: (() -> Void)?
    var actualPixels: (() -> Void)?
    var focusCanvas: (() -> Void)?
    var paintSettingsChanged: (() -> Void)?
    var paintAlignmentChanged: (() -> Void)?
    let applyButton: NSButton
    let cancelButton: NSButton
    let overflowButton: ToolGroupButton
    let toolLabel: NSTextField
    var presentationActive = false { didSet { if presentationActive != oldValue { needsLayout = true } } }
    private let options = NSStackView(frame: NSRect(x: 0, y: 0, width: 600, height: 22))
    private let localization: L10n
    private(set) var usesOverflow = false
    private weak var document: PhotoDocument?
    private var mode = ""
    private var sampleSize: NSPopUpButton?
    private var paintControls: PaintControlsView?
    private var selectionControls:SelectionControlsView?
    private var cropControls:CropOptionsView?
    private var perspectiveControls:PerspectiveOptionsView?
    private var transformControls: TransformOptionsView?
    private let popover = NSPopover()

    init(localization: L10n) {
        self.localization = localization
        applyButton = NSButton(title: localization.text("action.apply"), target: nil, action: nil)
        cancelButton = NSButton(title: localization.text("action.cancel"), target: nil, action: nil)
        overflowButton = ToolGroupButton(title: localization.text("options.more"), symbol: "ellipsis")
        toolLabel = WorkspaceStyle.label("")
        super.init(color: .clear)
        identifier = .init("workspace.options")
        for button in [applyButton, cancelButton] {
            button.bezelStyle = .rounded; button.controlSize = .small
            button.font = .systemFont(ofSize: 12)
            button.isEnabled = false
            button.toolTip = localization.text("options.noSession")
            button.setAccessibilityLabel(button.title)
        }
        applyButton.identifier = .init("options.apply")
        cancelButton.identifier = .init("options.cancel")
        applyButton.target = self; applyButton.action = #selector(apply)
        cancelButton.target = self; cancelButton.action = #selector(cancel)
        options.orientation = .horizontal; options.spacing = 12; options.alignment = .centerY
        exportButton.addItems(withTitles:[localization.text("export.quick")]+QuickExportPreset.allCases.map { localization.text($0.localizationKey) })
        exportButton.target = self; exportButton.action = #selector(exportPreset); exportButton.setAccessibilityLabel(localization.text("export.quick")); exportButton.identifier = .init("export.quick")
        addSubview(exportButton)
        for child in [toolLabel, options, overflowButton, cancelButton, applyButton] { addSubview(child) }
        configure(for: .move)
    }
    required init?(coder: NSCoder) { fatalError("Use init(localization:)") }

    func configure(for tool: ToolKind) {
        // The capsule hugs the previous tool's options; give the stack room for the new ones
        // before the next layout pass so their fixed widths never fight a narrow frame.
        options.frame.size.width = 4000
        defer { options.frame.size.width = max(Self.naturalWidth(options), 1); needsLayout = true }
        mode = ""; selectionControls=nil; sampleSize = nil; paintControls = nil; transformControls = nil;cropControls=nil;perspectiveControls=nil
        toolLabel.stringValue = localization.text(tool.key)
        options.arrangedSubviews.forEach { options.removeArrangedSubview($0); $0.removeFromSuperview() }
        if tool == .hand || tool == .zoom {
            for (key, selector) in [("view.fit", #selector(fit)), ("view.actual", #selector(actual))] {
                let button = NSButton(title: localization.text(key), target: self, action: selector)
                button.bezelStyle = .rounded; button.controlSize = .small
                options.addArrangedSubview(button)
            }
            options.addArrangedSubview(WorkspaceStyle.label(localization.text(tool == .hand ? "document.handHelp" : "document.zoomHelp"), size: 11, secondary: true))
            overflowButton.flyout = nil; needsLayout = true; return
        }
        if tool == .brush || tool == .cloneStamp || tool == .eraser {
            let controls = PaintControlsView(localization:localization); controls.settingsChanged = { [weak self] in self?.paintSettingsChanged?() }; controls.alignmentChanged = { [weak self] in self?.paintAlignmentChanged?() }; paintControls = controls; options.addArrangedSubview(controls)
            let menu = NSMenu(); let item = menu.addItem(withTitle:localization.text("options.more"),action:#selector(showPaintPopover),keyEquivalent:""); item.target = self; overflowButton.flyout = menu; needsLayout = true; return
        }
        if tool.isMarquee {
            let controls=SelectionControlsView(localization:localization);controls.focusCanvas={ [weak self] in self?.focusCanvas?() };selectionControls=controls;options.addArrangedSubview(controls)
            let menu=NSMenu();let item=menu.addItem(withTitle:localization.text("options.more"),action:#selector(showSelectionPopover),keyEquivalent:"");item.target=self;overflowButton.flyout=menu;needsLayout=true;return
        }
        if tool == .eyedropper {
            options.addArrangedSubview(WorkspaceStyle.label(localization.text("color.sampleSize"),size:11))
            let popup = NSPopUpButton(); popup.addItems(withTitles:["1 × 1","3 × 3","5 × 5"]); popup.target = self; popup.action = #selector(changeSampleSize(_:)); popup.setAccessibilityLabel(localization.text("color.sampleSize")); sampleSize = popup; options.addArrangedSubview(popup)
            overflowButton.flyout = nil; needsLayout = true; return
        }
        if [.type,.rectangle,.ellipse,.line,.eyedropper].contains(tool) {
            let key=tool == .type ? "type.help":tool == .eyedropper ? "color.sampleHelp":"shape.help"
            options.addArrangedSubview(WorkspaceStyle.label(localization.text(key),size:11,secondary:true));overflowButton.flyout=nil;needsLayout=true;return
        }
        let keys = tool == .perspectiveCrop
            ? ["options.mode", "options.width", "options.height", "options.swap", "options.grid", "options.preview", "action.reset"]
            : ["options.autoSelect", "options.transformControls"]
        let menu = NSMenu(); menu.autoenablesItems = false
        for key in keys {
            let label = localization.text(key)
            let button = NSButton(checkboxWithTitle: label, target: nil, action: nil)
            button.font = .systemFont(ofSize: 11); button.isEnabled = false
            button.toolTip = localization.text("feature.noDocument")
            button.setAccessibilityLabel(label)
            options.addArrangedSubview(button)
            let item = menu.addItem(withTitle: label, action: nil, keyEquivalent: "")
            item.isEnabled = false
        }
        overflowButton.flyout = menu
        overflowButton.toolTip = localization.text("options.more")
        needsLayout = true
    }

    func display(_ document: PhotoDocument?) {
        self.document = document
        exportButton.isEnabled = document != nil && document?.isInteractionLocked == false
        let next = document?.contentSession != nil ? (document?.contentSession?.draft.isText == true ? "type":"shape") : document?.perspectiveSession != nil ? "perspective" : document?.cropSession != nil ? "crop" : document?.toolSession?.command == .transform ? "transform" : document?.activeTool.rawValue ?? "empty"
        if mode != next {
            configure(for: document?.activeTool ?? .move)
            if next == "type" || next == "shape" {
                toolLabel.stringValue=localization.text(next == "type" ? "tool.type":"panel.properties")
                options.arrangedSubviews.forEach{options.removeArrangedSubview($0);$0.removeFromSuperview()};options.frame.size.width=4000
                options.addArrangedSubview(WorkspaceStyle.label(localization.text(next == "type" ? "type.help":"shape.help"),size:11,secondary:true))
            } else if next == "perspective" {
                toolLabel.stringValue=localization.text("tool.perspectiveCrop")
                options.arrangedSubviews.forEach{options.removeArrangedSubview($0);$0.removeFromSuperview()};options.frame.size.width=4000
                let controls=PerspectiveOptionsView(localization:localization);controls.focusCanvas={ [weak self] in self?.focusCanvas?() }
                perspectiveControls=controls;options.addArrangedSubview(controls)
                let menu=NSMenu();let item=menu.addItem(withTitle:localization.text("options.more"),action:#selector(showPerspectivePopover),keyEquivalent:"");item.target=self;overflowButton.flyout=menu
            } else if next == "crop" {
                toolLabel.stringValue = localization.text("tool.crop")
                options.arrangedSubviews.forEach{options.removeArrangedSubview($0);$0.removeFromSuperview()};options.frame.size.width=4000
                let controls=CropOptionsView(localization:localization);controls.focusCanvas={ [weak self] in self?.focusCanvas?() }
                cropControls=controls;options.addArrangedSubview(controls)
                let menu=NSMenu();let item=menu.addItem(withTitle:localization.text("options.more"),action:#selector(showCropPopover),keyEquivalent:"");item.target=self;overflowButton.flyout=menu
            } else if next == "transform" {
                options.arrangedSubviews.forEach { options.removeArrangedSubview($0); $0.removeFromSuperview() }; options.frame.size.width = 4000
                let controls = TransformOptionsView(localization: localization)
                controls.focusCanvas = { [weak self] in self?.focusCanvas?() }
                transformControls = controls; options.addArrangedSubview(controls)
                toolLabel.stringValue = localization.text("layer.transform")
                let menu = NSMenu(); let item = menu.addItem(withTitle: localization.text("transform.more"), action: #selector(showTransformPopover), keyEquivalent: "")
                item.target = self; overflowButton.flyout = menu
            } else if next == "move" {
                options.arrangedSubviews.forEach { options.removeArrangedSubview($0); $0.removeFromSuperview() }; options.frame.size.width = 4000
                for (key, selector, enabled) in [("options.autoSelect", #selector(toggleAuto(_:)), true), ("options.transformControls", #selector(toggleControls(_:)), true)] {
                    let button = NSButton(checkboxWithTitle: localization.text(key), target: self, action: selector)
                    button.isEnabled = enabled; button.font = .systemFont(ofSize: 11)
                    button.state = (key == "options.autoSelect" ? document?.autoSelect : document?.showTransformControls) == true ? .on : .off
                    options.addArrangedSubview(button)
                }
                let guides = NSButton(checkboxWithTitle:localization.text("guides.enabled"),target:self,action:#selector(toggleGuides(_:)))
                guides.state = document?.smartGuides == true ? .on:.off; guides.font = .systemFont(ofSize:11); options.addArrangedSubview(guides)
                let center = NSButton(title: localization.text("transform.center"), target: self, action: #selector(centerLayer))
                center.bezelStyle = .rounded; center.controlSize = .small; center.isEnabled = document?.canEditSelection == true
                options.addArrangedSubview(center)
                let align = NSPopUpButton(); align.addItems(withTitles:[localization.text("align.title")]+["left","right","top","bottom"].map { localization.text("align."+$0) }); align.target = self; align.action = #selector(alignLayer(_:)); align.setAccessibilityLabel(localization.text("align.title")); options.addArrangedSubview(align)
                let menu = NSMenu(); menu.autoenablesItems = false
                for key in ["options.autoSelect","options.transformControls","guides.enabled"] {
                    let item = menu.addItem(withTitle:localization.text(key),action:#selector(toggleMoveOption(_:)),keyEquivalent:""); item.target = self; item.representedObject = key
                }
                for edge in ["left","right","top","bottom"] { let item = menu.addItem(withTitle:localization.text("align."+edge),action:#selector(alignMenu(_:)),keyEquivalent:""); item.representedObject = edge; item.target = self }
                let item = menu.addItem(withTitle:localization.text("transform.center"),action:#selector(centerLayer),keyEquivalent:""); item.target = self
                overflowButton.flyout = menu
            }
            mode = next
        }
        if next == "move" {
            for item in overflowButton.flyout?.items ?? [] {
                if let key = item.representedObject as? String, ["options.autoSelect","options.transformControls","guides.enabled"].contains(key) {
                    item.state = (key == "options.autoSelect" ? document?.autoSelect : key == "options.transformControls" ? document?.showTransformControls : document?.smartGuides) == true ? .on:.off
                } else { item.isEnabled = document?.canEditSelection == true }
            }
            for case let button as NSButton in options.arrangedSubviews {
                if button.action == #selector(toggleAuto(_:)) { button.state = document?.autoSelect == true ? .on : .off }
                else if button.action == #selector(toggleControls(_:)) { button.state = document?.showTransformControls == true ? .on : .off }
                else if button.action == #selector(toggleGuides(_:)) { button.state = document?.smartGuides == true ? .on:.off }
                else { button.isEnabled = document?.canEditSelection == true }
            }
        }
        sampleSize?.selectItem(at:[1,3,5].firstIndex(of:document?.eyedropperSize ?? 1) ?? 0)
        selectionControls?.refresh(document)
        (popover.contentViewController?.view as? SelectionControlsView)?.refresh(document)
        paintControls?.refresh(document)
        (popover.contentViewController?.view as? PaintControlsView)?.refresh(document)
        perspectiveControls?.refresh(document)
        (popover.contentViewController?.view as? PerspectiveOptionsView)?.refresh(document)
        cropControls?.refresh(document)
        (popover.contentViewController?.view as? CropOptionsView)?.refresh(document)
        transformControls?.refresh(document)
        (popover.contentViewController?.view as? TransformOptionsView)?.refresh(document)
        if document == nil {
            // Welcome state: no tool options to show yet.
            options.arrangedSubviews.forEach { options.removeArrangedSubview($0); $0.removeFromSuperview() }
            toolLabel.stringValue = ""
        }
        applyButton.isEnabled = document?.sessionIsValid == true
        cancelButton.isEnabled = document?.hasSession == true
        // Apply/Cancel only matter while a session is open; hidden otherwise.
        applyButton.isHidden = document?.hasSession != true; cancelButton.isHidden = applyButton.isHidden
        let hint = document?.hasAdjustmentSession == true ? (document?.sessionIsValid == true ? "adjustment.help":"adjustment.invalid") : document?.contentSession != nil ? (document?.sessionIsValid==true ? "content.help":"content.invalid") : document?.perspectiveSession != nil ? (document?.perspectiveSession?.error?.localizationKey ?? "perspective.help") : document?.hasSession != true ? "options.noSession" : document?.cropSession != nil ? (document?.sessionIsValid == true ? "tool.crop":"crop.invalid") : document?.sessionIsValid == false ? "transform.invalid" : "layer.transform"
        applyButton.toolTip = localization.text(hint); cancelButton.toolTip = localization.text(hint)
        needsLayout = true
    }
    @objc private func exportPreset() { let index = exportButton.indexOfSelectedItem; exportButton.selectItem(at:0); if index > 0 { quickExport?(QuickExportPreset.allCases[index-1]) } }
    @objc private func apply() { focusCanvas?(); document?.applySession() }
    @objc private func cancel() { focusCanvas?(); document?.cancelSession() }
    @objc private func toggleAuto(_ sender:NSButton) { document?.autoSelect = sender.state == .on }
    @objc private func toggleControls(_ sender:NSButton) { document?.showTransformControls = sender.state == .on; document?.changed?() }
    @objc private func changeSampleSize(_ sender:NSPopUpButton) { document?.eyedropperSize = [1,3,5][sender.indexOfSelectedItem] }
    @objc private func toggleGuides(_ sender:NSButton) { document?.smartGuides = sender.state == .on; document?.activeGuides = nil; document?.changed?() }
    @objc private func alignLayer(_ sender:NSPopUpButton) { let index = sender.indexOfSelectedItem; sender.selectItem(at:0); if index > 0 { do { try document?.alignSelected(["left","right","top","bottom"][index-1]) } catch { NSSound.beep() } } }
    @objc private func alignMenu(_ sender:NSMenuItem) { if let edge = sender.representedObject as? String { do { try document?.alignSelected(edge) } catch { NSSound.beep() } } }
    @objc private func toggleMoveOption(_ sender:NSMenuItem) {
        switch sender.representedObject as? String {
        case "options.autoSelect": document?.autoSelect.toggle()
        case "options.transformControls": document?.showTransformControls.toggle()
        case "guides.enabled": document?.smartGuides.toggle(); document?.activeGuides = nil
        default: break
        }; document?.changed?()
    }
    @objc private func centerLayer() { do { try document?.centerSelected() } catch { NSSound.beep() } }
    @objc private func showSelectionPopover() {
        let controls=SelectionControlsView(localization:localization);controls.refresh(document);controls.focusCanvas={ [weak self] in self?.popover.close();self?.focusCanvas?() }
        let controller=NSViewController();controller.view=controls;popover.contentViewController=controller;popover.contentSize=NSSize(width:520,height:40);popover.behavior = .transient
        popover.show(relativeTo:overflowButton.bounds,of:overflowButton,preferredEdge:.maxY)
    }
    @objc private func showPaintPopover() {
        let controls = PaintControlsView(localization:localization); controls.refresh(document)
        controls.settingsChanged = { [weak self] in self?.paintSettingsChanged?() }
        controls.alignmentChanged = { [weak self] in self?.paintAlignmentChanged?() }
        let controller = NSViewController(); controller.view = controls
        popover.contentViewController = controller; popover.contentSize = NSSize(width:740,height:36); popover.behavior = .transient
        popover.show(relativeTo:overflowButton.bounds,of:overflowButton,preferredEdge:.maxY)
    }
    @objc private func showPerspectivePopover() {
        let controls=PerspectiveOptionsView(localization:localization);controls.refresh(document)
        controls.focusCanvas={ [weak self] in self?.focusCanvas?() }
        let controller=NSViewController();controller.view=controls;popover.contentViewController=controller;popover.contentSize=NSSize(width:1040,height:38);popover.behavior = .transient
        popover.show(relativeTo:overflowButton.bounds,of:overflowButton,preferredEdge:.maxY)
    }
    @objc private func showCropPopover() {
        let controls=CropOptionsView(localization:localization);controls.refresh(document)
        controls.focusCanvas={ [weak self] in self?.popover.close();self?.focusCanvas?() }
        let controller=NSViewController();controller.view=controls;popover.contentViewController=controller;popover.contentSize=NSSize(width:700,height:36);popover.behavior = .transient
        popover.show(relativeTo:overflowButton.bounds,of:overflowButton,preferredEdge:.maxY)
    }
    @objc private func showTransformPopover() {
        let controls = TransformOptionsView(localization: localization); controls.refresh(document)
        controls.focusCanvas = { [weak self] in self?.popover.close(); self?.focusCanvas?() }
        let controller = NSViewController(); controller.view = controls
        popover.contentViewController = controller; popover.contentSize = NSSize(width: 650,height: 34); popover.behavior = .transient
        popover.show(relativeTo: overflowButton.bounds,of: overflowButton,preferredEdge: .maxY)
    }

    @objc private func fit() { fitCanvas?() }
    @objc private func actual() { actualPixels?() }
    /// Width that shows the tool name, every option and Apply/Cancel without overflow, so
    /// the floating capsule can hug its content and stay centred over the canvas.
    /// The options' own width from their arranged items. The stack is laid out by frame, so
    /// its `fittingSize` would echo its current frame instead of its content.
    var optionsContentWidth: CGFloat { ceil(Self.naturalWidth(options)) }
    /// Natural (uncompressed) width: a horizontal stack is its visible items plus spacing; a
    /// single control is its own fitting width. `fittingSize` on a nested stack would return
    /// its smallest width, with every compressible label squeezed.
    static func naturalWidth(_ view: NSView) -> CGFloat {
        if let stack = view as? NSStackView, stack.orientation == .horizontal {
            let items = stack.arrangedSubviews.filter { !$0.isHidden }
            var width = stack.edgeInsets.left + stack.edgeInsets.right
            for (index, item) in items.enumerated() {
                width += naturalWidth(item)
                if index < items.count - 1 {
                    let custom = stack.customSpacing(after: item)
                    width += custom == NSStackView.useDefaultSpacing ? stack.spacing : custom
                }
            }
            return width
        }
        let fitting = view.fittingSize.width
        return fitting > 0 ? fitting : max(0, view.intrinsicContentSize.width)
    }
    var preferredWidth: CGFloat {
        let label = presentationActive ? 0 : min(180, toolLabel.intrinsicContentSize.width + 12)
        var width = 14 + label + 16 + (presentationActive ? 0 : optionsContentWidth) + 14
        if !applyButton.isHidden { width += max(82, applyButton.intrinsicContentSize.width + 16) + 8 }
        if !cancelButton.isHidden { width += max(68, cancelButton.intrinsicContentSize.width + 16) + 8 }
        return ceil(width)
    }
    override func layout() {
        super.layout()
        // Quick Export lives in its own glass capsule on the right of the toolbar line.
        let applyWidth = max(82, applyButton.intrinsicContentSize.width + 16)
        let cancelWidth = max(68, cancelButton.intrinsicContentSize.width + 16)
        applyButton.frame = NSRect(x: bounds.width - applyWidth - 12, y: 6, width: applyWidth, height: 24)
        cancelButton.frame = NSRect(x: applyButton.frame.minX - cancelWidth - 8, y: 6, width: cancelWidth, height: 24)
        let labelWidth = min(180, toolLabel.intrinsicContentSize.width + 12)
        toolLabel.frame = NSRect(x: 14, y: 10, width: labelWidth, height: 18)
        let trailing = applyButton.isHidden ? bounds.width - 14 : cancelButton.frame.minX - 10
        let available = max(0, trailing - toolLabel.frame.maxX - 16)
        let requiredWidth = optionsContentWidth
        usesOverflow = requiredWidth > available
        // A utility presentation (OCR region, privacy, ID photo) replaces the canvas: the
        // current tool's options do not apply to it.
        options.isHidden = usesOverflow || presentationActive
        overflowButton.isHidden = !usesOverflow || presentationActive
        toolLabel.isHidden = presentationActive
        // Hidden controls still participate in Auto Layout. Keep their fitting width
        // while the overflow popover provides the visible, usable controls.
        options.frame = NSRect(x: toolLabel.frame.maxX + 16, y: 7, width: max(available, requiredWidth), height: 22)
        overflowButton.frame = NSRect(x: toolLabel.frame.maxX + 12, y: 4, width: 32, height: 28)
    }
}
