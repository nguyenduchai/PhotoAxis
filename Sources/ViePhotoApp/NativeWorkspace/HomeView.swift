import AppKit
import ViePhotoCore

/// Rounded card used on the home page: a quiet translucent panel with a hairline, a hover
/// lift and an accessible button underneath. Its subviews never take the click.
@MainActor class HomeCardButton: NSButton {
    private var hover = false
    private var tracking: NSTrackingArea?
    var radius: CGFloat = 18 { didSet { needsDisplay = true } }
    var prominent = false { didSet { needsDisplay = true } }
    init(label: String) {
        super.init(frame: .zero)
        title = ""; isBordered = false; setButtonType(.momentaryPushIn); imagePosition = .noImage
        setAccessibilityLabel(label); toolTip = nil; focusRingType = .exterior
    }
    required init?(coder: NSCoder) { fatalError("Use init(label:)") }
    override var isFlipped: Bool { true }
    override func hitTest(_ point: NSPoint) -> NSView? { super.hitTest(point) == nil ? nil : self }
    override func updateTrackingAreas() {
        if let tracking { removeTrackingArea(tracking) }
        tracking = NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeInActiveApp, .inVisibleRect], owner: self)
        addTrackingArea(tracking!); super.updateTrackingAreas()
    }
    override func mouseEntered(with event: NSEvent) { hover = true; needsDisplay = true }
    override func mouseExited(with event: NSEvent) { hover = false; needsDisplay = true }
    override func draw(_ dirtyRect: NSRect) {
        let rect = bounds.insetBy(dx: 0.5, dy: 0.5), path = NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)
        let dark = effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        if prominent {
            NSColor.controlAccentColor.withAlphaComponent(isHighlighted ? 0.85 : 1).setFill(); path.fill()
            return
        }
        let base: CGFloat = dark ? 0.06 : 0.72, lift: CGFloat = hover ? (dark ? 0.05 : 0.18) : 0
        (dark ? NSColor.white : NSColor.white).withAlphaComponent(min(1, base + lift - (isHighlighted ? 0.04 : 0))).setFill(); path.fill()
        (dark ? NSColor.white.withAlphaComponent(0.10) : NSColor.black.withAlphaComponent(0.07)).setStroke(); path.lineWidth = 1; path.stroke()
    }
    override var focusRingMaskBounds: NSRect { bounds }
    override func drawFocusRingMask() { NSBezierPath(roundedRect: bounds, xRadius: radius, yRadius: radius).fill() }
}

/// Outline of a new document's proportions on a Quick Create card.
@MainActor final class HomeShapeView: NSView {
    var aspect: CGSize = CGSize(width: 1, height: 1) { didSet { needsDisplay = true } }
    var dashed = false { didSet { needsDisplay = true } }
    override func hitTest(_ point: NSPoint) -> NSView? { nil }
    override func draw(_ dirtyRect: NSRect) {
        let scale = min(bounds.width * 0.86 / aspect.width, bounds.height * 0.9 / aspect.height)
        let size = CGSize(width: aspect.width * scale, height: aspect.height * scale)
        let rect = NSRect(x: bounds.midX - size.width / 2, y: bounds.midY - size.height / 2, width: size.width, height: size.height).insetBy(dx: 0.75, dy: 0.75)
        let path = NSBezierPath(roundedRect: rect, xRadius: 4, yRadius: 4)
        NSColor.labelColor.withAlphaComponent(0.04).setFill(); path.fill()
        NSColor.labelColor.withAlphaComponent(0.32).setStroke(); path.lineWidth = 1.5
        if dashed { path.setLineDash([5, 4], count: 2, phase: 0) }
        path.stroke()
    }
}

/// Dashed drop target on the Start panel; the whole home page accepts the drop.
@MainActor final class HomeDropZone: NSView {
    var highlighted = false { didSet { needsDisplay = true } }
    override func hitTest(_ point: NSPoint) -> NSView? { nil }
    override func draw(_ dirtyRect: NSRect) {
        let path = NSBezierPath(roundedRect: bounds.insetBy(dx: 1, dy: 1), xRadius: 20, yRadius: 20)
        (highlighted ? NSColor.controlAccentColor.withAlphaComponent(0.10) : NSColor.labelColor.withAlphaComponent(0.025)).setFill(); path.fill()
        (highlighted ? NSColor.controlAccentColor : NSColor.labelColor.withAlphaComponent(0.20)).setStroke()
        path.lineWidth = 1.5; path.setLineDash([6, 5], count: 2, phase: 0); path.stroke()
    }
}

/// The page shown when no document is open: start actions and a drop zone on a glass panel;
/// Quick Create, Recent and Utilities beside it. Laid out on the same 8 pt grid as the
/// workspace (16 pt margins, 24 pt between columns, 32 pt between sections).
@MainActor final class HomeView: NSView {
    struct Preset { let key: String; let width: Int; let height: Int; let ppi: Double }
    /// The same sizes as the New Document sheet's presets.
    static let presets = [Preset(key: "home.square", width: 1080, height: 1080, ppi: 72), Preset(key: "home.landscape", width: 1920, height: 1080, ppi: 72),
                          Preset(key: "home.portrait", width: 1080, height: 1920, ppi: 72), Preset(key: "home.a4", width: 2480, height: 3508, ppi: 300)]
    /// Sidebar pages of the four utilities, in tile order.
    static let utilityPages = [1, 2, 3, 4]

    var newDocument: (() -> Void)?
    var createPreset: ((Preset) -> Void)?
    var openFiles: (() -> Void)?
    var paste: (() -> Void)?
    var openURLs: (([URL]) -> Void)?
    var openUtility: ((Int) -> Void)?
    var showSettings: (() -> Void)?
    var showShortcuts: (() -> Void)?

    private let localization: L10n
    let recents: RecentDocuments
    override var isFlipped: Bool { true }

    let startGlass = GlassSurface(cornerRadius: 28, identifier: "home.start")
    let headerGlass = GlassSurface(cornerRadius: 20, identifier: "home.header")
    private let icon = NSImageView()
    private let brand = NSTextField(labelWithString: "ViePhoto")
    private let tagline: NSTextField
    let newButton: HomeCardButton, openButton: HomeCardButton, pasteButton: HomeCardButton
    private var actionLabels: [(NSImageView, NSTextField, NSTextField)] = []
    let dropZone = HomeDropZone()
    private let dropBadge = NSImageView(), dropTitle: NSTextField, dropFormats: NSTextField
    private let privacy: NSTextField, privacyIcon = NSImageView()
    private let quickTitle: NSTextField, recentTitle: NSTextField, utilityTitle: NSTextField
    let customSizeLink: NSButton, clearRecentsLink: NSButton
    private(set) var presetCards: [HomeCardButton] = []
    private var presetParts: [(HomeShapeView, NSTextField, NSTextField)] = []
    private(set) var recentCards: [HomeCardButton] = []
    private var recentParts: [(NSImageView, NSTextField, NSTextField)] = []
    private(set) var shownRecents: [RecentDocuments.Entry] = []
    let emptyRecents = HomeCardButton(label: "")
    private let emptyIcon = NSImageView(), emptyTitle: NSTextField, emptyBody: NSTextField
    private(set) var utilityCards: [HomeCardButton] = []
    private var utilityParts: [(NSImageView, NSView, NSTextField, NSTextField)] = []
    let settingsButton: WorkspaceButton, shortcutsButton: WorkspaceButton
    private let footer: NSTextField
    private var thumbnailTask: Task<Void, Never>?

    init(localization: L10n, recents: RecentDocuments) {
        self.localization = localization; self.recents = recents
        tagline = WorkspaceStyle.label(localization.text("home.tagline"), size: 13, secondary: true)
        newButton = HomeCardButton(label: localization.text("home.new")); openButton = HomeCardButton(label: localization.text("home.open"))
        pasteButton = HomeCardButton(label: localization.text("home.paste"))
        dropTitle = WorkspaceStyle.label(localization.text("home.drop"), size: 15); dropFormats = WorkspaceStyle.label(localization.text("home.formats"), size: 12, secondary: true)
        privacy = WorkspaceStyle.label(localization.text("home.privacy"), size: 12, secondary: true)
        quickTitle = WorkspaceStyle.label(localization.text("home.quick"), size: 17); recentTitle = WorkspaceStyle.label(localization.text("home.recent"), size: 17)
        utilityTitle = WorkspaceStyle.label(localization.text("home.utilities"), size: 17)
        customSizeLink = NSButton(title: localization.text("home.customSize"), target: nil, action: nil)
        clearRecentsLink = NSButton(title: localization.text("home.clearRecent"), target: nil, action: nil)
        emptyTitle = WorkspaceStyle.label(localization.text("home.noRecent"), size: 14); emptyBody = WorkspaceStyle.label(localization.text("home.noRecentBody"), size: 12, secondary: true)
        settingsButton = WorkspaceButton(title: localization.text("menu.settings"), symbol: "gearshape")
        shortcutsButton = WorkspaceButton(title: localization.text("home.shortcuts"), symbol: "keyboard")
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? ""
        footer = WorkspaceStyle.label(String(format: localization.text("home.footer"), version, build), size: 12, secondary: true)
        super.init(frame: .zero)
        identifier = .init("home.page"); setAccessibilityLabel(localization.text("home.title"))
        registerForDraggedTypes([.fileURL])
        buildStart(); buildRight()
        headerGlass.content.addSubview(settingsButton); headerGlass.content.addSubview(shortcutsButton); addSubview(headerGlass)
        for button in [settingsButton, shortcutsButton] { button.cornerRadius = 16; button.target = self; button.toolTip = button.accessibilityLabel() }
        settingsButton.action = #selector(settingsTapped); shortcutsButton.action = #selector(shortcutsTapped)
        footer.alignment = .center; addSubview(footer)
        recents.changed = { [weak self] in self?.reloadRecents() }
        reloadRecents()
    }
    required init?(coder: NSCoder) { fatalError("Use init(localization:recents:)") }

    private func symbol(_ name: String, size: CGFloat, weight: NSFont.Weight = .regular) -> NSImage? {
        NSImage(systemSymbolName: name, accessibilityDescription: nil)?.withSymbolConfiguration(.init(pointSize: size, weight: weight))
    }
    private func buildStart() {
        addSubview(startGlass)
        let content = startGlass.content
        icon.image = NSApp.applicationIconImage; icon.imageScaling = .scaleProportionallyUpOrDown; icon.setAccessibilityElement(false)
        brand.font = .systemFont(ofSize: 26, weight: .bold); brand.textColor = .labelColor
        // Tagline and privacy note wrap onto a second line instead of being cut in a narrow column.
        for label in [tagline, privacy] { label.cell?.wraps = true; label.lineBreakMode = .byWordWrapping; label.maximumNumberOfLines = 2 }
        for view in [icon, brand, tagline] as [NSView] { content.addSubview(view) }
        let actions: [(HomeCardButton, String, String, String, Selector)] = [
            (newButton, "plus", "home.new", "⌘N", #selector(newTapped)), (openButton, "folder", "home.open", "⌘O", #selector(openTapped)),
            (pasteButton, "doc.on.clipboard", "home.paste", "⌘V", #selector(pasteTapped))]
        for (index, (button, glyph, key, shortcut, selector)) in actions.enumerated() {
            button.radius = 14; button.prominent = index == 0; button.target = self; button.action = selector
            button.identifier = .init(key)
            let image = NSImageView(); image.image = symbol(glyph, size: 15, weight: .medium); image.contentTintColor = index == 0 ? .white : .labelColor
            let title = WorkspaceStyle.label(localization.text(key), size: 14); title.font = .systemFont(ofSize: 14, weight: index == 0 ? .semibold : .medium)
            title.textColor = index == 0 ? .white : .labelColor
            let keys = WorkspaceStyle.label(shortcut, size: 12, secondary: index != 0); keys.alignment = .right
            if index == 0 { keys.textColor = NSColor.white.withAlphaComponent(0.85) }
            for view in [image, title, keys] as [NSView] { button.addSubview(view) }
            actionLabels.append((image, title, keys)); content.addSubview(button)
        }
        dropBadge.image = symbol("arrow.down.to.line", size: 20, weight: .medium); dropBadge.contentTintColor = WorkspaceStyle.selectedTint
        dropBadge.wantsLayer = true; dropBadge.layer?.cornerRadius = 26
        dropTitle.font = .systemFont(ofSize: 15, weight: .semibold); dropTitle.alignment = .center; dropFormats.alignment = .center
        privacyIcon.image = symbol("lock", size: 11); privacyIcon.contentTintColor = .secondaryLabelColor
        for view in [dropZone, dropBadge, dropTitle, dropFormats, privacyIcon, privacy] as [NSView] { content.addSubview(view) }
    }
    private func buildRight() {
        for title in [quickTitle, recentTitle, utilityTitle] { title.font = .systemFont(ofSize: 17, weight: .bold); addSubview(title) }
        for link in [customSizeLink, clearRecentsLink] {
            link.isBordered = false; link.contentTintColor = WorkspaceStyle.selectedTint; link.font = .systemFont(ofSize: 12); link.target = self; addSubview(link)
            link.attributedTitle = NSAttributedString(string: link.title, attributes: [.foregroundColor: WorkspaceStyle.selectedTint, .font: NSFont.systemFont(ofSize: 12)])
        }
        customSizeLink.action = #selector(newTapped); clearRecentsLink.action = #selector(clearRecents)
        customSizeLink.identifier = .init("home.customSize"); clearRecentsLink.identifier = .init("home.clearRecent")
        let shapes: [(CGSize, String, String, Bool)] = Self.presets.map { (CGSize(width: $0.width, height: $0.height), localization.text($0.key), "\($0.width) × \($0.height) px", false) }
            + [(CGSize(width: 4, height: 3), localization.text("home.custom"), localization.text("home.customDetail"), true)]
        for (index, (aspect, name, size, dashed)) in shapes.enumerated() {
            let card = HomeCardButton(label: name + ", " + size); card.target = self; card.action = #selector(presetTapped(_:)); card.tag = index
            card.identifier = .init("home.preset.\(index)")
            let shape = HomeShapeView(); shape.aspect = aspect; shape.dashed = dashed
            let nameLabel = WorkspaceStyle.label(name, size: 13); nameLabel.font = .systemFont(ofSize: 13, weight: .semibold)
            let sizeLabel = WorkspaceStyle.label(size, size: 11, secondary: true)
            for view in [shape, nameLabel, sizeLabel] as [NSView] { card.addSubview(view) }
            presetCards.append(card); presetParts.append((shape, nameLabel, sizeLabel)); addSubview(card)
        }
        for index in 0..<4 {
            let card = HomeCardButton(label: ""); card.radius = 16; card.target = self; card.action = #selector(recentTapped(_:)); card.tag = index
            card.identifier = .init("home.recent.\(index)")
            let thumb = NSImageView(); thumb.imageScaling = .scaleProportionallyUpOrDown; thumb.wantsLayer = true
            thumb.layer?.cornerRadius = 16; thumb.layer?.maskedCorners = [.layerMinXMaxYCorner, .layerMaxXMaxYCorner]; thumb.layer?.masksToBounds = true
            thumb.layer?.contentsGravity = .resizeAspectFill
            let name = WorkspaceStyle.label("", size: 13); name.font = .systemFont(ofSize: 13, weight: .semibold); name.lineBreakMode = .byTruncatingMiddle
            let meta = WorkspaceStyle.label("", size: 11, secondary: true)
            for view in [thumb, name, meta] as [NSView] { card.addSubview(view) }
            recentCards.append(card); recentParts.append((thumb, name, meta)); addSubview(card)
        }
        emptyRecents.radius = 20; emptyRecents.isEnabled = false; emptyRecents.identifier = .init("home.noRecent")
        emptyIcon.image = symbol("clock", size: 22); emptyIcon.contentTintColor = .secondaryLabelColor
        emptyTitle.font = .systemFont(ofSize: 14, weight: .semibold); emptyTitle.alignment = .center; emptyBody.alignment = .center
        for view in [emptyIcon, emptyTitle, emptyBody] as [NSView] { emptyRecents.addSubview(view) }
        addSubview(emptyRecents)
        let tools: [(String, String, String)] = [("text.viewfinder", "home.ocr", "home.ocrDetail"), ("rectangle.grid.2x2", "home.sheet", "home.sheetDetail"),
                                                 ("eye.slash", "home.privacy.tool", "home.privacyDetail"), ("person.crop.rectangle", "home.idphoto", "home.idphotoDetail")]
        for (index, (glyph, key, detail)) in tools.enumerated() {
            let card = HomeCardButton(label: localization.text(key) + ", " + localization.text(detail)); card.target = self; card.action = #selector(utilityTapped(_:)); card.tag = index
            card.identifier = .init("home.utility.\(index)")
            let badge = NSView(); badge.wantsLayer = true; badge.layer?.cornerRadius = 12
            let image = NSImageView(); image.image = symbol(glyph, size: 17, weight: .medium); image.contentTintColor = WorkspaceStyle.selectedTint
            let title = WorkspaceStyle.label(localization.text(key), size: 13); title.font = .systemFont(ofSize: 13, weight: .semibold)
            let body = WorkspaceStyle.label(localization.text(detail), size: 11, secondary: true)
            for view in [badge, image, title, body] as [NSView] { card.addSubview(view) }
            utilityCards.append(card); utilityParts.append((image, badge, title, body)); addSubview(card)
        }
    }

    /// Existing recent files (up to four); thumbnails load off the main thread.
    func reloadRecents() {
        shownRecents = Array(recents.available().prefix(4))
        let language = localization.language, project = localization.text("home.projectKind")
        for (index, card) in recentCards.enumerated() {
            let visible = index < shownRecents.count
            card.isHidden = !visible
            guard visible else { continue }
            let entry = shownRecents[index], parts = recentParts[index]
            parts.1.stringValue = entry.url.lastPathComponent
            parts.2.stringValue = RecentThumbnail.kind(for: entry.url, projectLabel: project) + " · " + RecentThumbnail.date(entry.date, language: language)
            parts.0.image = nil; card.setAccessibilityLabel(parts.1.stringValue + ", " + parts.2.stringValue); card.toolTip = entry.path
        }
        emptyRecents.isHidden = !shownRecents.isEmpty; clearRecentsLink.isHidden = shownRecents.isEmpty
        thumbnailTask?.cancel()
        let urls = shownRecents.map(\.url)
        thumbnailTask = Task { [weak self] in
            for (index, url) in urls.enumerated() {
                let image = await Task.detached(priority: .utility) { RecentThumbnail.image(for: url) }.value
                guard !Task.isCancelled, let self, index < self.recentParts.count, self.shownRecents.indices.contains(index), self.shownRecents[index].url == url else { return }
                if let image { self.recentParts[index].0.image = NSImage(cgImage: image, size: .zero) }
            }
        }
        needsLayout = true
    }

    @objc private func newTapped() { newDocument?() }
    @objc private func openTapped() { openFiles?() }
    @objc private func pasteTapped() { paste?() }
    @objc private func settingsTapped() { showSettings?() }
    @objc private func shortcutsTapped() { showShortcuts?() }
    @objc private func clearRecents() { recents.clear() }
    @objc private func presetTapped(_ sender: NSButton) {
        if Self.presets.indices.contains(sender.tag) { createPreset?(Self.presets[sender.tag]) } else { newDocument?() }
    }
    @objc private func recentTapped(_ sender: NSButton) {
        guard shownRecents.indices.contains(sender.tag) else { return }
        let entry = shownRecents[sender.tag]
        guard FileManager.default.fileExists(atPath: entry.path) else { recents.remove(entry.path); return }
        openURLs?([entry.url])
    }
    @objc private func utilityTapped(_ sender: NSButton) { openUtility?(Self.utilityPages[sender.tag]) }

    /// The empty top strip moves the window like a titlebar (the canvas runs under it).
    override func mouseDown(with event: NSEvent) {
        guard convert(event.locationInWindow, from: nil).y < 58 else { super.mouseDown(with: event); return }
        if event.clickCount >= 2 {
            switch UserDefaults.standard.string(forKey: "AppleActionOnDoubleClick") {
            case "Minimize": window?.performMiniaturize(nil)
            case "None": break
            default: window?.performZoom(nil)
            }
        } else { window?.performDrag(with: event) }
    }

    // MARK: Drop anywhere on the page.
    override func draggingEntered(_ sender: any NSDraggingInfo) -> NSDragOperation {
        let ok = !WelcomeCanvasView.files(sender.draggingPasteboard).isEmpty; dropZone.highlighted = ok; return ok ? .copy : []
    }
    override func draggingExited(_ sender: (any NSDraggingInfo)?) { dropZone.highlighted = false }
    override func performDragOperation(_ sender: any NSDraggingInfo) -> Bool {
        dropZone.highlighted = false
        let urls = WelcomeCanvasView.files(sender.draggingPasteboard); guard !urls.isEmpty else { return false }
        openURLs?(urls); return true
    }

    override func viewDidChangeEffectiveAppearance() { super.viewDidChangeEffectiveAppearance(); needsLayout = true }

    // MARK: Layout
    override func layout() {
        super.layout()
        guard bounds.width > 200, bounds.height > 200 else { return }
        effectiveAppearance.performAsCurrentDrawingAppearance {
            let tint = NSColor.controlAccentColor.withAlphaComponent(0.14).cgColor
            dropBadge.layer?.backgroundColor = tint
            for parts in utilityParts { parts.1.layer?.backgroundColor = tint }
            for parts in recentParts { parts.0.layer?.backgroundColor = NSColor.labelColor.withAlphaComponent(0.06).cgColor }
        }
        // Header (Settings · Shortcuts) on the toolbar line.
        headerGlass.frame = NSRect(x: bounds.width - 16 - 92, y: 12, width: 92, height: 40)
        settingsButton.frame = NSRect(x: 4, y: 4, width: 38, height: 32); shortcutsButton.frame = NSRect(x: 50, y: 4, width: 38, height: 32)

        // 32 pt side margins; the Start column gives way (380 → 300 pt) so cards keep their text.
        let contentWidth = min(1240, bounds.width - 64), left = min(380, max(300, (contentWidth * 0.3).rounded())), gap: CGFloat = 24
        let rightWidth = contentWidth - left - gap
        // Icon beside the text only when every title and description fits; otherwise stack them.
        let textNeed = utilityParts.map { max(ceil($0.2.intrinsicContentSize.width), ceil($0.3.intrinsicContentSize.width)) + 8 }.max() ?? 0
        let wideTools = (rightWidth - 16 * 3) / 4 - 78 >= textNeed
        let presetHeight: CGFloat = 146, recentHeight: CGFloat = 176, toolHeight: CGFloat = wideTools ? 76 : 96
        let blockHeight = 24 + 12 + presetHeight + 32 + 24 + 12 + recentHeight + 32 + 24 + 12 + toolHeight
        let originX = (bounds.width - contentWidth) / 2
        let originY = max(68, ((bounds.height - 40 - blockHeight) / 2).rounded() + 12)
        let footerY = min(bounds.height - 40, originY + blockHeight + 40)
        footer.frame = NSRect(x: 16, y: max(footerY, bounds.height - 40), width: bounds.width - 32, height: 17)

        layoutStart(NSRect(x: originX, y: originY, width: left, height: blockHeight))

        let x = originX + left + gap
        var y = originY
        quickTitle.frame = NSRect(x: x, y: y, width: 300, height: 24)
        let linkWidth = customSizeLink.intrinsicContentSize.width + 4
        customSizeLink.frame = NSRect(x: x + rightWidth - linkWidth, y: y + 4, width: linkWidth, height: 18)
        y += 36
        let presetWidth = (rightWidth - 12 * 4) / 5
        for (index, card) in presetCards.enumerated() {
            card.frame = NSRect(x: x + CGFloat(index) * (presetWidth + 12), y: y, width: presetWidth, height: presetHeight)
            let parts = presetParts[index]
            parts.0.frame = NSRect(x: 12, y: 12, width: presetWidth - 24, height: 80)
            parts.1.frame = NSRect(x: 12, y: 100, width: presetWidth - 24, height: 17)
            parts.2.frame = NSRect(x: 12, y: 119, width: presetWidth - 24, height: 15)
        }
        y += presetHeight + 32
        recentTitle.frame = NSRect(x: x, y: y, width: 300, height: 24)
        let clearWidth = clearRecentsLink.intrinsicContentSize.width + 4
        clearRecentsLink.frame = NSRect(x: x + rightWidth - clearWidth, y: y + 4, width: clearWidth, height: 18)
        y += 36
        let recentWidth = (rightWidth - 16 * 3) / 4
        for (index, card) in recentCards.enumerated() {
            card.frame = NSRect(x: x + CGFloat(index) * (recentWidth + 16), y: y, width: recentWidth, height: recentHeight)
            let parts = recentParts[index]
            parts.0.frame = NSRect(x: 0, y: 0, width: recentWidth, height: 124)
            parts.1.frame = NSRect(x: 12, y: 133, width: recentWidth - 24, height: 17)
            parts.2.frame = NSRect(x: 12, y: 152, width: recentWidth - 24, height: 15)
        }
        emptyRecents.frame = NSRect(x: x, y: y, width: rightWidth, height: recentHeight)
        emptyIcon.frame = NSRect(x: rightWidth / 2 - 14, y: 46, width: 28, height: 28)
        emptyTitle.frame = NSRect(x: 16, y: 84, width: rightWidth - 32, height: 19)
        emptyBody.frame = NSRect(x: 16, y: 107, width: rightWidth - 32, height: 16)
        y += recentHeight + 32
        utilityTitle.frame = NSRect(x: x, y: y, width: 300, height: 24)
        y += 36
        let toolWidth = (rightWidth - 16 * 3) / 4
        for (index, card) in utilityCards.enumerated() {
            card.frame = NSRect(x: x + CGFloat(index) * (toolWidth + 16), y: y, width: toolWidth, height: toolHeight)
            let parts = utilityParts[index]
            if wideTools {
                parts.1.frame = NSRect(x: 14, y: 18, width: 40, height: 40); parts.0.frame = parts.1.frame.insetBy(dx: 9, dy: 9)
                parts.2.frame = NSRect(x: 66, y: 20, width: toolWidth - 78, height: 17)
                parts.3.frame = NSRect(x: 66, y: 39, width: toolWidth - 78, height: 15)
            } else {
                parts.1.frame = NSRect(x: 14, y: 14, width: 36, height: 36); parts.0.frame = parts.1.frame.insetBy(dx: 8, dy: 8)
                parts.2.frame = NSRect(x: 14, y: 56, width: toolWidth - 28, height: 17)
                parts.3.frame = NSRect(x: 14, y: 74, width: toolWidth - 28, height: 15)
            }
        }
    }
    private func layoutStart(_ frame: NSRect) {
        startGlass.frame = frame
        let width = frame.width, pad: CGFloat = width < 340 ? 22 : 28
        icon.frame = NSRect(x: pad, y: pad, width: 64, height: 64)
        let textWidth = width - pad * 2 - 80, oneLine = tagline.attributedStringValue.size().width <= textWidth - 4
        brand.frame = NSRect(x: pad + 80, y: pad + (oneLine ? 8 : 0), width: textWidth, height: 32)
        tagline.frame = NSRect(x: pad + 80, y: pad + (oneLine ? 40 : 32), width: textWidth, height: oneLine ? 17 : 34)
        var y = pad + 64 + 28
        for (index, button) in [newButton, openButton, pasteButton].enumerated() {
            button.frame = NSRect(x: pad, y: y, width: width - pad * 2, height: 46)
            let parts = actionLabels[index], w = button.frame.width
            parts.0.frame = NSRect(x: 16, y: 13, width: 20, height: 20)
            parts.2.frame = NSRect(x: w - 16 - 40, y: 15, width: 40, height: 16)
            parts.1.frame = NSRect(x: 46, y: 13, width: w - 46 - 60, height: 20)
            y += 46 + 10
        }
        y += 10
        let privacyWidth = width - pad * 2 - 20, privacyLines: CGFloat = privacy.attributedStringValue.size().width <= privacyWidth - 4 ? 1 : 2
        let footerY = frame.height - pad - 16 * privacyLines
        privacyIcon.frame = NSRect(x: pad, y: footerY, width: 14, height: 16)
        privacy.frame = NSRect(x: pad + 20, y: footerY, width: privacyWidth, height: 16 * privacyLines)
        let dropHeight = max(150, footerY - 18 - y)
        dropZone.frame = NSRect(x: pad, y: y, width: width - pad * 2, height: dropHeight)
        let mid = dropZone.frame.midY
        dropBadge.frame = NSRect(x: width / 2 - 26, y: mid - 52, width: 52, height: 52)
        dropTitle.frame = NSRect(x: pad + 12, y: mid + 8, width: width - pad * 2 - 24, height: 20)
        dropFormats.frame = NSRect(x: pad + 12, y: mid + 32, width: width - pad * 2 - 24, height: 16)
    }
}
