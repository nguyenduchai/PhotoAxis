import AppKit
import PhotoAxisCore

@MainActor final class SelectionControlsView:NSStackView,NSTextFieldDelegate {
    private weak var document:PhotoDocument?
    let mode=NSPopUpButton(),feather=NSTextField(string:"0")
    private let localization:L10n
    var focusCanvas:(()->Void)?
    init(localization:L10n) {
        self.localization=localization
        super.init(frame:NSRect(x:0,y:0,width:500,height:26));orientation = .horizontal;spacing=6;alignment = .centerY
        mode.addItems(withTitles:PixelSelection.Operation.allCases.map { localization.text("selection."+$0.rawValue) });mode.target=self;mode.action=#selector(changeSelectionMode);mode.identifier = .init("selection.mode");mode.setAccessibilityLabel(localization.text("selection.mode"));addArrangedSubview(mode)
        addArrangedSubview(WorkspaceStyle.label(localization.text("selection.feather"),size:11))
        feather.widthAnchor.constraint(equalToConstant:42).isActive=true;feather.delegate=self;feather.target=self;feather.action=#selector(commitFeather);feather.identifier = .init("selection.feather");feather.setAccessibilityLabel(localization.text("selection.feather"));addArrangedSubview(feather)
        addArrangedSubview(WorkspaceStyle.label("px",size:WorkspaceStyle.TextSize.small,secondary:true))
        for (key,action) in [("selection.invert",#selector(invert)),("selection.clear",#selector(clear))] {
            let b=NSButton(title:localization.text(key),target:self,action:action);b.bezelStyle = .rounded;b.controlSize = .small;addArrangedSubview(b)
        }
        let help=WorkspaceStyle.label("ⓘ",size:13,secondary:true);help.toolTip=localization.text("selection.polygonHelp");help.setAccessibilityLabel(help.toolTip);addArrangedSubview(help)
    }
    required init?(coder:NSCoder) { fatalError("Use init(localization:)") }
    func refresh(_ d:PhotoDocument?) {
        document=d;mode.selectItem(at:PixelSelection.Operation.allCases.firstIndex(of:d?.selectionOperation ?? .replace) ?? 0)
        if feather.currentEditor() == nil { feather.doubleValue=d?.selectionFeather ?? 0 }
        let enabled=d != nil && d?.isInteractionLocked == false && d?.hasSession == false
        for case let control as NSControl in arrangedSubviews { control.isEnabled=enabled }
    }
    @objc private func changeSelectionMode() { document?.selectionOperation=PixelSelection.Operation.allCases[mode.indexOfSelectedItem];document?.changed?() }
    private func value() -> Double? { guard let v=DocumentNumber.parse(feather.stringValue,language:Locale.current.identifier),v.isFinite,(0...50).contains(v) else { return nil };return v }
    private func apply(_ v:Double) { document?.selectionFeather=v;document?.pixelSelection?.feather=v;document?.changed?() }
    func controlTextDidChange(_ notification:Notification) { if let v=value() { apply(v) } }
    @objc private func commitFeather() { if let v=value() { apply(v);focusCanvas?() } else { NSSound.beep();feather.doubleValue=document?.selectionFeather ?? 0 } }
    @objc private func invert() { document?.pixelSelection?.inverted.toggle();document?.changed?();focusCanvas?() }
    @objc private func clear() { document?.pixelSelection=nil;document?.polygonDraft=[];document?.changed?();focusCanvas?() }
}
