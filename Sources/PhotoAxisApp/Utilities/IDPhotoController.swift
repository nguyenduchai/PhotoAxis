import AppKit
import PhotoAxisCore

@MainActor final class IDPhotoComparisonView: SurfaceView {
    let before: UtilityCanvasView, after: UtilityCanvasView
    private let beforeLabel: NSTextField, afterLabel: NSTextField
    init(image: CGImage, localization: L10n) {
        let size = try! CanvasSize(width:image.width,height:image.height)
        before = UtilityCanvasView(image:image,sourceSize:size); after = UtilityCanvasView(image:image,sourceSize:size)
        beforeLabel = NSTextField(wrappingLabelWithString:localization.text("idphoto.before"))
        afterLabel = NSTextField(wrappingLabelWithString:localization.text("idphoto.after"))
        super.init()
        setAccessibilityIdentifier("idphoto.preview")
        before.setAccessibilityLabel(localization.text("idphoto.before")); after.setAccessibilityLabel(localization.text("idphoto.after"))
        for v in [beforeLabel,afterLabel,before,after] { addSubview(v) }
    }
    required init?(coder:NSCoder) { fatalError("Use image initializer") }
    override func layout() {
        super.layout(); let w = max(0,(bounds.width-24)/2)
        beforeLabel.frame = NSRect(x:8,y:8,width:w,height:36); afterLabel.frame = NSRect(x:w+16,y:8,width:w,height:36)
        before.frame = NSRect(x:4,y:48,width:w,height:max(0,bounds.height-52))
        after.frame = NSRect(x:w+16,y:48,width:w,height:max(0,bounds.height-52))
    }
    func guide(_ size:IDPhotoSize) {
        let source = after.sourceSize, ratio = Double(size.pixels.width)/Double(size.pixels.height)
        let width = min(source.width,Int((Double(source.height)*ratio).rounded()))
        let height = min(source.height,Int((Double(source.width)/ratio).rounded()))
        after.regions = [EvidenceRegion(x:(source.width-width)/2,y:(source.height-height)/2,width:width,height:height)]
    }
}

/// Context stays bound to the selected image and history state. All previews are transient;
/// cancellation, tab/selection changes and late worker results cannot edit the document.
@MainActor final class IDPhotoController: NSObject {
    let panel = UtilityPanel(identifier:"utility.idphoto")
    let method = NSPopUpButton(), background = NSPopUpButton(), preset = NSPopUpButton()
    let keyColor = NSColorWell(), backgroundColor = NSColorWell()
    let tolerance = NSSlider(value:24,minValue:1,maxValue:80,target:nil,action:nil)
    let softness = NSSlider(value:10,minValue:1,maxValue:40,target:nil,action:nil)
    let spill = NSSlider(value:0,minValue:0,maxValue:100,target:nil,action:nil)
    let apply = NSButton(), create = NSButton(), cancelButton = NSButton()
    /// Labels of controls that only apply to some methods; hidden with their control.
    private var labels: [NSView: NSTextField] = [:]
    private let coordinator: DocumentCoordinator, localization:L10n
    let engine:IDPhotoEngine
    private weak var workspace:WorkspaceView?
    private var snapshot:ProjectSnapshot?, layerID:UUID?, image:CGImage?, comparison:IDPhotoComparisonView?
    private var task:Task<Void,Never>?, generation = UUID()
    private(set) var ready = false
    private var applying = false
    var hasUncommittedPreview: Bool { snapshot != nil }
    var isApplying: Bool { applying }
    init(coordinator:DocumentCoordinator,localization:L10n,engine:IDPhotoEngine = IDPhotoEngine()) {
        self.coordinator = coordinator; self.localization = localization; self.engine = engine
        super.init()
        panel.note(localization.text("idphoto.title"),heading:true); panel.note(localization.text("idphoto.help"))
        func option(_ key:String,_ control:NSPopUpButton,_ titles:[String]) {
            panel.note(localization.text(key)); control.addItems(withTitles:titles.map { localization.text($0) })
            control.target = self; control.action = #selector(changed); control.setAccessibilityIdentifier(key)
            control.setAccessibilityLabel(localization.text(key)); panel.append(control)
        }
        option("idphoto.method",method,IDPhotoSettings.Method.allCases.map { "idphoto.method."+$0.rawValue })
        option("idphoto.background",background,IDPhotoSettings.Background.allCases.map { "idphoto.background."+$0.rawValue }); background.selectItem(at:1)
        for (key,control) in [("idphoto.keyColor",keyColor),("idphoto.backgroundColor",backgroundColor)] {
            labels[control] = panel.note(localization.text(key)); control.target=self;control.action=#selector(changed)
            control.setAccessibilityIdentifier(key);control.setAccessibilityLabel(localization.text(key));panel.append(control)
        }
        keyColor.color = .green; backgroundColor.color = NSColor(srgbRed:70.0/255,green:153.0/255,blue:229.0/255,alpha:1)
        for (key,slider) in [("idphoto.tolerance",tolerance),("idphoto.softness",softness),("idphoto.spill",spill)] {
            labels[slider] = panel.note(localization.text(key)); slider.isContinuous=true;slider.target=self;slider.action=#selector(changed)
            slider.setAccessibilityIdentifier(key);slider.setAccessibilityLabel(localization.text(key));panel.append(slider)
        }
        for (key,button,action) in [("idphoto.apply",apply,#selector(applyToLayer)),("idphoto.cancel",cancelButton,#selector(cancelEdit))] {
            button.title=localization.text(key);button.target=self;button.action=action;button.bezelStyle = .rounded
            button.setAccessibilityIdentifier(key)
        }
        UtilityPanel.prominent(apply)
        let actions = AdaptiveButtonRow([cancelButton,apply])
        panel.append(actions)
        option("idphoto.size",preset,["idphoto.size.threeByFour","idphoto.size.fourBySix"])
        create.title=localization.text("idphoto.create");create.target=self;create.action=#selector(createPhoto);create.bezelStyle = .rounded
        create.setAccessibilityIdentifier("idphoto.create");panel.append(create)
        panel.note(localization.text("idphoto.sizeHelp"));panel.note(localization.text("idphoto.caution"));panel.append(panel.status)
        updateControls()
    }
    func attach(_ workspace:WorkspaceView) { self.workspace=workspace }
    private var validSource:Bool {
        guard let snapshot,let layerID,let doc=coordinator.active,doc.model.id == snapshot.model.id,
              doc.history.stateID == snapshot.stateID,doc.selectedLayerID == layerID,!doc.hasSession,!doc.isInteractionLocked,
              let layer=doc.model.layer(layerID),layer.isVisible,!layer.isLocked,case .image=layer.content else{return false}
        return true
    }
    func synchronize() {
        if snapshot != nil && !validSource {
            let old = comparison; cancel()
            if let old, workspace?.presentation === old { workspace?.dismissPresentation(); workspace?.sidebar.showPage(0) }
        }
        updateControls()
    }
    func cancel() {
        generation=UUID();task?.cancel();task=nil;ready=false;applying=false;snapshot=nil;layerID=nil;image=nil;comparison=nil
        Task { await engine.clear() }; updateControls()
    }
    func prepare() {
        cancel()
        guard let doc=coordinator.active,let layer=doc.selectedLayer,case .image=layer.content,
              layer.isVisible,!layer.isLocked,!doc.hasSession,!doc.isInteractionLocked else {
            panel.status.stringValue=localization.text("idphoto.selectImage");return
        }
        snapshot=doc.snapshot();layerID=layer.id
        let captured=snapshot!,token=generation,id=layer.id,pipeline=coordinator.utilityPipeline
        panel.status.stringValue=localization.text("utility.preparing")
        task=Task { [weak self] in
            do {
                let output=try await pipeline.renderDocument(model:captured.model.imageRasterModel(id),assets:captured.assets)
                try Task.checkCancellation()
                guard let self,generation == token,validSource,workspace?.sidebar.selectedPage == 4 else{return}
                image=output;let view=IDPhotoComparisonView(image:output,localization:localization);comparison=view
                view.before.samplePoint = { [weak self] point in self?.sample(point) }
                workspace?.showPresentation(view);changed()
            } catch { self?.failure(error,token:token) }
        }
    }
    private func color(_ well:NSColorWell)->RGBAColor {
        let c=well.color.usingColorSpace(.sRGB) ?? .white
        return RGBAColor(red:c.redComponent,green:c.greenComponent,blue:c.blueComponent)
    }
    func settings()->IDPhotoSettings {
        var s=IDPhotoSettings();s.method=IDPhotoSettings.Method.allCases[method.indexOfSelectedItem]
        s.background=IDPhotoSettings.Background.allCases[background.indexOfSelectedItem]
        s.tolerance=tolerance.doubleValue/100;s.softness=softness.doubleValue/100;s.spill=spill.doubleValue/100
        s.keyColor=color(keyColor);s.backgroundColor=color(backgroundColor);return s
    }
    private func updateControls() {
        let active = validSource && !applying, automatic = method.indexOfSelectedItem == 0
        for c in [method,background,preset] { c.isEnabled=active }
        for c in [tolerance,softness,spill] { c.isEnabled=active && !automatic }
        keyColor.isEnabled=active && method.indexOfSelectedItem == 3;backgroundColor.isEnabled=active && background.indexOfSelectedItem == 3
        // Show only the controls the chosen method uses (automatic needs no key colour or thresholds).
        let visible: [(NSView, Bool)] = [(keyColor, method.indexOfSelectedItem == 3), (backgroundColor, background.indexOfSelectedItem == 3),
                                         (tolerance, !automatic), (softness, !automatic), (spill, !automatic)]
        for (control, shown) in visible { control.isHidden = !shown; labels[control]?.isHidden = !shown }
        let canApply = coordinator.active.map { $0.model.layers.count < DocumentLimits.maximumLayers &&
            $0.model.uniqueSourcePixels + (image.map { $0.width*$0.height } ?? 0) <= DocumentLimits.maximumUniqueSourcePixels } ?? false
        apply.isEnabled=active && ready && canApply
        apply.toolTip=localization.text(canApply ? (ready ? "idphoto.apply":"idphoto.wait"):"idphoto.quota")
        create.isEnabled=active && ready && coordinator.documents.count < DocumentLimits.maximumDocuments
        create.toolTip=create.isEnabled ? localization.text("idphoto.sizeHelp") : localization.text(coordinator.documents.count >= DocumentLimits.maximumDocuments ? "document.tabLimit":"idphoto.wait")
        cancelButton.isEnabled=snapshot != nil
    }
    @objc func changed() {
        guard !applying,let image,validSource else{return}
        generation=UUID();task?.cancel();let token=generation,s=settings();ready=false;updateControls()
        comparison?.guide(IDPhotoSize.allCases[preset.indexOfSelectedItem]);panel.status.stringValue=localization.text("idphoto.processing")
        task=Task { [weak self] in
            do {
                try await Task.sleep(for:.milliseconds(40))
                guard let self else{return};let output=try await engine.render(image,settings:s)
                try Task.checkCancellation();guard generation == token,validSource else{return}
                comparison?.after.updateImage(output);ready=true;updateControls();panel.status.stringValue=localization.text("idphoto.ready")
            } catch { self?.failure(error,token:token) }
        }
    }
    private func sample(_ point:Point2D) {
        guard !applying,let image,validSource else{return};generation=UUID();task?.cancel();let token=generation
        ready=false;updateControls()
        task=Task { [weak self] in
            do { guard let self else{return};let c=try await engine.sample(image,point:point);try Task.checkCancellation()
                guard generation == token,validSource else{return}
                keyColor.color=NSColor(srgbRed:c.red,green:c.green,blue:c.blue,alpha:1);method.selectItem(at:3);changed()
            } catch { self?.failure(error,token:token) }
        }
    }
    private func failure(_ error:Error,token:UUID) {
        guard generation == token else{return};ready=false;applying=false;updateControls()
        let key = error is CancellationError ? "action.cancel" : error as? IDPhotoError == .noSubject ? "idphoto.noSubject" : error as? IDPhotoError == .unavailable ? "idphoto.unavailable" : "utility.error"
        panel.status.stringValue=localization.text(key)
    }
    @objc private func cancelEdit() { cancel();workspace?.dismissPresentation();workspace?.sidebar.showPage(0) }
    @objc func applyToLayer() { finish(newDocument:false) }
    @objc func createPhoto() { finish(newDocument:true) }
    private func finish(newDocument:Bool) {
        guard ready,validSource,let snapshot,let layerID,let image,let document=coordinator.active,
              let layer=snapshot.model.layer(layerID),case .image(let sourceID)=layer.content,let original=snapshot.assets[sourceID] else{return}
        if newDocument && coordinator.documents.count >= DocumentLimits.maximumDocuments{return}
        if !newDocument && (document.model.layers.count >= DocumentLimits.maximumLayers || document.model.uniqueSourcePixels + image.width*image.height > DocumentLimits.maximumUniqueSourcePixels) {
            panel.status.stringValue=localization.text("idphoto.quota");return
        }
        let s=settings(),size=IDPhotoSize.allCases[preset.indexOfSelectedItem],token=generation,engine=engine
        applying=true;ready=false;updateControls();panel.status.stringValue=localization.text("idphoto.processingFull")
        task=Task { [weak self] in
            do {
                let asset=try await engine.asset(image,settings:s,ppi:newDocument ? 300:snapshot.model.ppi,name:self?.localization.text("idphoto.layerName") ?? "Cutout")
                try Task.checkCancellation();guard let self,generation == token,validSource else{return}
                if newDocument { let result=try PhotoDocument.idPhoto(original:original,result:asset,size:size,matte:s.matte,localization:localization);try coordinator.add(result) }
                else { try document.applyCutout(asset,layerID:layerID,expectedState:snapshot.stateID) }
                cancel();workspace?.dismissPresentation();workspace?.sidebar.showPage(0)
            } catch { self?.failure(error,token:token) }
        }
    }
}
