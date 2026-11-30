import AppKit
import ViePhotoCore

@MainActor
final class ToolsRailView: SurfaceView {
    let columnsButton: WorkspaceButton
    var selectTool: ((ToolKind) -> Void)?
    var changeColumns: (() -> Void)?
    /// Opens the colour popover (HEX/RGB/alpha and recent colours) anchored to the button.
    var showColors: ((NSView) -> Void)?
    let colorsButton: WorkspaceButton
    var columnCount = 1 { didSet { needsLayout = true } }
    var showsTooltips = true { didSet { updateNavigationTools(document?.activeTool); displayColors(document) } }
    private let localization: L10n
    private let slots: [NSButton]
    private weak var document:PhotoDocument?
    private let foreground = NSColorWell()
    private let background = NSColorWell()

    init(localization: L10n) {
        self.localization = localization
        columnsButton = WorkspaceButton(title: localization.text("tools.toggleColumns"), symbol: "chevron.right.2")
        colorsButton = WorkspaceButton(title: localization.text("panel.color"), symbol: "paintpalette")
        let tools: [ToolKind] = [.move, .marqueeRectangle, .crop, .brush, .eraser, .cloneStamp, .eyedropper, .type, .rectangle, .hand, .zoom]
        slots = tools.map { tool in
            let group: [ToolKind] = tool == .marqueeRectangle ? [.marqueeRectangle, .marqueeEllipse, .polygonSelection] : tool == .crop ? [.crop, .perspectiveCrop] : tool == .rectangle ? [.rectangle, .ellipse, .line] : []
            let label = localization.text(tool.key) + " (" + tool.shortcut + ")"
            let button: WorkspaceButton
            if !group.isEmpty {
                let key = tool == .marqueeRectangle ? "selection.title" : tool == .crop ? "tools.cropGroup" : "tools.shapeGroup"
                let disclosure = ToolGroupButton(title: localization.text(key))
                let menu = NSMenu(title: localization.text(key)); menu.autoenablesItems = false
                for member in group {
                    let item = menu.addItem(withTitle: localization.text(member.key) + " (" + member.shortcut + ")", action: nil, keyEquivalent: "")
                    item.representedObject=member.rawValue;item.image = member.icon(); item.isEnabled = false
                    item.toolTip = localization.text("feature.noDocument")
                }
                disclosure.flyout = menu
                disclosure.toolTip = localization.text(key) + " — " + localization.text("tools.flyoutHelp")
                button = disclosure
            } else {
                button = WorkspaceButton(title: label)
                button.isEnabled = false
                button.toolTip = label + " — " + localization.text("feature.noDocument")
            }
            button.image = tool.icon(); button.imagePosition = .imageOnly
            button.identifier = .init("tool." + tool.rawValue)
            return button
        }
        super.init(color: .clear)
        identifier = .init("workspace.tools")
        columnsButton.target = self; columnsButton.action = #selector(toggleColumns)
        columnsButton.toolTip = localization.text("tools.toggleColumns")
        columnsButton.identifier = .init("tools.columns")
        colorsButton.target = self; colorsButton.action = #selector(openColors)
        colorsButton.identifier = .init("tools.colors"); colorsButton.isEnabled = false
        colorsButton.toolTip = localization.text("feature.noDocument")
        for child in [columnsButton, colorsButton] + slots { addSubview(child) }
        foreground.color = .black; background.color = .white
        for (well, key) in [(background, "color.background"), (foreground, "color.foreground")] {
            well.target=self;well.action=#selector(changeColor(_:));well.isEnabled = false; well.setAccessibilityLabel(localization.text(key))
            well.toolTip = localization.text("feature.unavailable")
            addSubview(well)
        }
    }
    required init?(coder: NSCoder) { fatalError("Use init(localization:)") }
    @objc private func toggleColumns() { changeColumns?() }
    @objc private func openColors() { showColors?(colorsButton) }

    func displayColors(_ document:PhotoDocument?){self.document=document;foreground.color=document?.foreground.nsColor ?? .black;background.color=document?.background.nsColor ?? .white;foreground.isEnabled=document != nil;background.isEnabled=document != nil;foreground.toolTip=showsTooltips ? localization.text("color.foreground") : nil;background.toolTip=showsTooltips ? localization.text("color.background") : nil
        colorsButton.isEnabled=document != nil;colorsButton.toolTip=showsTooltips ? localization.text(document == nil ? "feature.noDocument" : "panel.color") : nil}
    @objc private func changeColor(_ sender:NSColorWell){guard let color=RGBAColor(sender.color) else{return};if sender===foreground{document?.setForeground(color)}else{document?.background=color;document?.changed?()}}
    func updateNavigationTools(_ selected: ToolKind?) {
        for button in slots {
            if let group = button as? ToolGroupButton, button.identifier?.rawValue == "tool.marqueeRectangle" {
                let active = selected?.isMarquee == true
                button.state = active ? .on:.off; button.image = (active ? selected!:.marqueeRectangle).icon()
                for item in group.flyout?.items ?? [] { item.isEnabled = selected != nil; item.target = self; item.action = #selector(activateGroup(_:)) }
                button.toolTip = localization.text("selection.help")
            }
            if let group=button as? ToolGroupButton,button.identifier?.rawValue == "tool.crop" {
                button.state=(selected == .crop || selected == .perspectiveCrop) ? .on:.off
                button.image=(selected == .perspectiveCrop ? ToolKind.perspectiveCrop:ToolKind.crop).icon()
                for item in group.flyout?.items ?? [] {item.isEnabled=selected != nil;item.target=self;item.action=#selector(activateGroup(_:));item.toolTip=localization.text(item.isEnabled ? (item.representedObject as? String == "crop" ? "crop.help":"perspective.help"):"feature.noDocument")}
                button.toolTip=localization.text(selected == nil ? "feature.noDocument":"crop.help")
            }
            if let group=button as? ToolGroupButton,button.identifier?.rawValue == "tool.rectangle" {
                let active=selected == .ellipse || selected == .line || selected == .rectangle
                button.state=active ? .on:.off;button.image=(active ? selected!:.rectangle).icon()
                for item in group.flyout?.items ?? []{item.isEnabled=selected != nil;item.target=self;item.action=#selector(activateGroup(_:));item.toolTip=localization.text(selected == nil ? "feature.noDocument":"shape.help")}
                button.toolTip=localization.text(selected == nil ? "feature.noDocument":"shape.help")
            }
            if !button.isEnabled { button.toolTip = localization.text(selected == nil ? "feature.noDocument" : "feature.unavailable") }
            guard let raw = button.identifier?.rawValue.replacingOccurrences(of: "tool.", with: ""), let tool = ToolKind(rawValue: raw), tool == .hand || tool == .zoom || tool == .move || tool == .type || tool == .eyedropper || tool == .brush || tool == .cloneStamp || tool == .eraser else { continue }
            button.isEnabled = selected != nil; button.state = selected == tool ? .on : .off
            button.target = self; button.action = #selector(activateNavigationTool(_:))
            if selected != nil { button.toolTip = button.accessibilityLabel() }
        }
        columnsButton.toolTip = showsTooltips ? localization.text("tools.toggleColumns") : nil
        if !showsTooltips {
            for button in slots {
                button.toolTip = nil
                for item in (button as? ToolGroupButton)?.flyout?.items ?? [] { item.toolTip = nil }
            }
        }
    }
    @objc private func activateGroup(_ sender:NSMenuItem) {if let raw=sender.representedObject as? String,let tool=ToolKind(rawValue:raw){selectTool?(tool)}}
    @objc private func activateNavigationTool(_ sender: NSButton) {
        guard let raw = sender.identifier?.rawValue.replacingOccurrences(of: "tool.", with: ""), let tool = ToolKind(rawValue: raw) else { return }
        selectTool?(tool)
    }
    /// Liquid Glass rail metrics: 40 pt circular tools on a 44 pt step, 10 pt inner margin,
    /// a hairline between the tool groups (select · paint · content · navigate) and the two
    /// colour wells at the foot.
    static let button: CGFloat = 40, step: CGFloat = 44, inset: CGFloat = 10
    private static let groupEnds: Set<Int> = [2, 5, 8]
    private lazy var separators: [NSView] = (0..<4).map { _ in
        let line = NSView(); line.wantsLayer = true; addSubview(line); return line
    }
    var preferredWidth: CGFloat { columnCount == 2 ? Self.inset * 2 + Self.button * 2 + 6 : 58 }
    var preferredHeight: CGFloat { slotFrames().colorsY + 26 + Self.inset }
    private func slotFrames() -> (frames: [NSRect], separators: [CGFloat], colorsY: CGFloat) {
        let count = columnCount == 2 ? 2 : 1, width = preferredWidth
        var frames: [NSRect] = [], lines: [CGFloat] = [], y = Self.inset
        for index in slots.indices {
            let column = index % count
            let x = count == 1 ? (width - Self.button) / 2 : Self.inset + CGFloat(column) * (Self.button + 6)
            frames.append(NSRect(x: x, y: y, width: Self.button, height: Self.button))
            let rowEnds = column == count - 1 || index == slots.count - 1
            if rowEnds {
                y += Self.step
                if count == 1, Self.groupEnds.contains(index) { lines.append(y + 1); y += 9 }
            }
        }
        lines.append(y + 1); y += 9
        let colorsY = y + 46
        return (frames, lines, colorsY)
    }
    override func layout() {
        super.layout()
        columnsButton.isHidden = true
        let metrics = slotFrames(), width = preferredWidth
        for (button, frame) in zip(slots, metrics.frames) {
            button.frame = frame
            (button as? WorkspaceButton)?.cornerRadius = Self.button / 2
        }
        for (index, line) in separators.enumerated() {
            line.isHidden = index >= metrics.separators.count
            if index < metrics.separators.count {
                line.frame = NSRect(x: (width - 26) / 2, y: metrics.separators[index] - 4, width: 26, height: 1)
                effectiveAppearance.performAsCurrentDrawingAppearance { line.layer?.backgroundColor = NSColor.separatorColor.cgColor }
            }
        }
        let wellsY = metrics.colorsY - 46
        foreground.frame = NSRect(x: width / 2 - 18, y: wellsY, width: 24, height: 24)
        background.frame = NSRect(x: width / 2 - 6, y: wellsY + 12, width: 24, height: 24)
        colorsButton.frame = NSRect(x: (width - 34) / 2, y: metrics.colorsY - 4, width: 34, height: 28)
        colorsButton.cornerRadius = 14
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        NSColor.secondaryLabelColor.setFill()
        for slot in slots where slot is ToolGroupButton {
            let p = NSBezierPath()
            p.move(to: .init(x: slot.frame.maxX - 5, y: slot.frame.maxY - 5))
            p.line(to: .init(x: slot.frame.maxX - 2, y: slot.frame.maxY - 5))
            p.line(to: .init(x: slot.frame.maxX - 2, y: slot.frame.maxY - 2))
            p.close(); p.fill()
        }
    }
}
