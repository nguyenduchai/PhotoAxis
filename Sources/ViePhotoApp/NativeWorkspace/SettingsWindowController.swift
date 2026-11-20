import AppKit

@MainActor
final class SettingsThemeButton: NSButton {
    override func draw(_ dirtyRect: NSRect) {
        let selected = state == .on
        (selected ? NSColor.controlAccentColor.withAlphaComponent(0.14) : NSColor.controlBackgroundColor).setFill()
        let path = NSBezierPath(roundedRect: bounds.insetBy(dx: 1, dy: 1), xRadius: 8, yRadius: 8)
        path.fill()
        (selected ? NSColor.controlAccentColor : NSColor.separatorColor).setStroke()
        path.lineWidth = 1; path.stroke()
        let iconRect = NSRect(x: bounds.midX - 10, y: isFlipped ? bounds.midY - 25 : bounds.midY + 5, width: 20, height: 20)
        let symbol = image?.withSymbolConfiguration(.init(paletteColors: [.secondaryLabelColor]))
        symbol?.isTemplate = false
        symbol?.draw(in: iconRect, from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
        let attributes: [NSAttributedString.Key: Any] = [.font: font ?? NSFont.systemFont(ofSize: 12), .foregroundColor: NSColor.labelColor]
        let size = (title as NSString).size(withAttributes: attributes)
        (title as NSString).draw(at: NSPoint(x: bounds.midX - size.width / 2, y: isFlipped ? bounds.midY + 8 : bounds.midY - 22), withAttributes: attributes)
    }
}

enum SettingsCategory: Int, CaseIterable {
    case interface, workspace, tools, files, output, performance, shortcuts
    var key: String { ["settings.interface", "settings.workspace", "settings.tools", "settings.files", "settings.output", "settings.performance", "settings.shortcutPage"][rawValue] }
    var symbol: String { ["paintpalette", "rectangle.3.group", "paintbrush.pointed", "folder", "printer", "speedometer", "keyboard"][rawValue] }
    var helpKey: String { "settings.pageHelp.\(rawValue)" }
    var effectKey: String { "settings.effect.\(rawValue)" }
}

@MainActor
final class SettingsWindowController: NSWindowController, NSSearchFieldDelegate {
    let preferences: WorkspacePreferences
    let localization: L10n
    let languagePopup = NSPopUpButton(frame: .zero, pullsDown: false)
    let widthField = NSTextField(string: "")
    let columns = NSSegmentedControl(labels: [], trackingMode: .selectOne, target: nil, action: nil)
    let restartNotice: NSTextField, validationNotice: NSTextField, brushValidation: NSTextField
    private(set) var selectedCategory = SettingsCategory.interface.rawValue
    private(set) var categoryButtons: [NSButton] = []
    let appearanceChoices = NSSegmentedControl(labels: [], trackingMode: .selectOne, target: nil, action: nil)
    private(set) var themeButtons: [NSButton] = []
    let brushOutline = NSButton(checkboxWithTitle: "", target: nil, action: nil)
    let tooltips = NSButton(checkboxWithTitle: "", target: nil, action: nil)
    let recoveryInterval = NSPopUpButton(), exportFormat = NSPopUpButton(), initialZoom = NSPopUpButton()
    let jpegQuality = NSTextField(string: "")
    let exportLinked = NSButton(checkboxWithTitle: "", target: nil, action: nil)
    let fileValidation = NSTextField(wrappingLabelWithString: "")
    let printPaper = NSPopUpButton(), printOrientation = NSPopUpButton(), previewChoice = NSPopUpButton()
    let printMargin = NSTextField(string: ""), printGap = NSTextField(string: "")
    let printValidation = NSTextField(wrappingLabelWithString: "")
    let searchField = NSSearchField()
    let rulers = NSButton(checkboxWithTitle: "", target: nil, action: nil)
    let panelVisible = NSButton(checkboxWithTitle: "", target: nil, action: nil)
    let rulerUnits = NSPopUpButton(), canvasBackground = NSPopUpButton(), gridSizes = NSPopUpButton()
    let transparency = NSButton(checkboxWithTitle: "", target: nil, action: nil)
    let brushFields = (0..<3).map { _ in NSTextField(string: "") }
    let brushSliders = (0..<3).map { _ in NSSlider() }
    let brushAligned = NSButton(checkboxWithTitle: "", target: nil, action: nil)
    private let widthStepper = NSStepper()
    private let root = SurfaceView(color: WorkspaceStyle.settings)
    private let sidebar = SurfaceView(color: WorkspaceStyle.settingsSidebar)
    private let pageTitle = NSTextField(labelWithString: "")
    private let pageHelp = NSTextField(wrappingLabelWithString: "")
    private let pageIcon = NSImageView()
    private let scroll = NSScrollView()
    private let content = NSStackView()
    private let emptyNotice: NSTextField
    private let footer: NSTextField
    private let resetButton = NSButton()
    private let initialLanguage: InterfaceLanguage
    private let formatter: NumberFormatter
    var layoutChanged: (() -> Void)?
    private struct Entry { let view: NSView; let terms: String }
    private struct Section { let category: SettingsCategory; let view: NSStackView; let entries: [Entry] }
    private var sections: [Section] = []
    private(set) var visibleEntryCount = 0

    init(preferences: WorkspacePreferences, localization: L10n, launchLanguage: InterfaceLanguage? = nil) {
        self.preferences = preferences; self.localization = localization
        initialLanguage = launchLanguage ?? preferences.language
        restartNotice = NSTextField(wrappingLabelWithString: localization.text("settings.restart"))
        validationNotice = NSTextField(wrappingLabelWithString: localization.text("settings.widthError"))
        brushValidation = NSTextField(wrappingLabelWithString: localization.text("settings.brushError"))
        emptyNotice = NSTextField(wrappingLabelWithString: localization.text("settings.searchEmpty"))
        footer = NSTextField(wrappingLabelWithString: "")
        formatter = NumberFormatter(); formatter.locale = .current; formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = 0; formatter.isLenient = false
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 960, height: 680), styleMask: [.titled, .closable, .resizable], backing: .buffered, defer: false)
        window.title = localization.text("settings.title"); window.tabbingMode = .disallowed; window.isReleasedWhenClosed = false
        window.identifier = .init("settings.window"); window.minSize = NSSize(width: 800, height: 560)
        super.init(window: window); buildContent(); refreshLayoutControls(); window.center()
    }
    required init?(coder: NSCoder) { fatalError("Use init(preferences:localization:)") }

    private func label(_ key: String, secondary: Bool = false) -> NSTextField {
        let view = NSTextField(wrappingLabelWithString: localization.text(key))
        view.font = .systemFont(ofSize: secondary ? 11 : 13); view.textColor = secondary ? .secondaryLabelColor : .labelColor
        view.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        return view
    }
    private func identify(_ view: NSView, _ key: String) { view.identifier = .init(key); view.setAccessibilityLabel(localization.text(key)) }
    private func stack(_ views: [NSView], spacing: CGFloat = 6) -> NSStackView {
        let stack = NSStackView(views: views); stack.orientation = .vertical; stack.alignment = .leading; stack.spacing = spacing
        for view in views { view.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true }
        return stack
    }
    private func searchable(_ keys: [String], extra: String = "") -> String {
        let english = L10n(choice: .english)
        return Self.normalized((keys.flatMap { [localization.text($0), english.text($0)] } + [extra]).joined(separator: " "))
    }
    static func normalized(_ value: String) -> String { value.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "vi_VN")).replacingOccurrences(of: "đ", with: "d").trimmingCharacters(in: .whitespacesAndNewlines) }
    private func entry(_ key: String, _ control: NSView, help: String? = nil, notice: NSTextField? = nil) -> Entry {
        let caption = label(key); caption.font = .systemFont(ofSize: 13, weight: .medium)
        let info = stack([caption] + (help.map { [label($0, secondary: true)] } ?? []))
        let controls = stack([control] + (notice.map { [$0] } ?? []))
        controls.widthAnchor.constraint(equalToConstant: 210).isActive = true
        let row = NSStackView(views: [info, controls]); row.orientation = .horizontal; row.alignment = .centerY; row.spacing = 16; row.distribution = .fill
        info.setContentHuggingPriority(.defaultLow, for: .horizontal)
        let line = NSBox(); line.boxType = .separator; line.heightAnchor.constraint(equalToConstant: 1).isActive = true
        let container = stack([row, line], spacing: 13)
        container.identifier = .init("settings.row." + key)
        return Entry(view: container, terms: searchable([key] + (help.map { [$0] } ?? [])))
    }
    private func addSection(_ category: SettingsCategory, _ title: String, _ entries: [Entry]) {
        let heading = label(title, secondary: true); heading.font = .systemFont(ofSize: 12, weight: .medium)
        let block = stack([heading] + entries.map(\.view), spacing: 14)
        content.addArrangedSubview(block); block.widthAnchor.constraint(equalTo: content.widthAnchor).isActive = true
        sections.append(Section(category: category, view: block, entries: entries.map { Entry(view: $0.view, terms: searchable([category.key, title]) + " " + $0.terms) }))
    }
    private func popup(_ popup: NSPopUpButton, _ titles: [String], key: String, action: Selector) {
        popup.addItems(withTitles: titles.map { localization.text($0) }); identify(popup, key)
        popup.target = self; popup.action = action; popup.font = .systemFont(ofSize: 13)
    }
    private func checkbox(_ button: NSButton, _ key: String, action: Selector) {
        button.title = ""; identify(button, key); button.target = self; button.action = action
        // A native checkbox stays keyboard/VoiceOver accessible beside the row label.
    }
    private func number(_ field: NSTextField, key: String) { field.delegate = self; field.font = .systemFont(ofSize: 13); identify(field, key) }
    private func warning(_ field: NSTextField) { field.font = .systemFont(ofSize: 11); field.textColor = .systemOrange; field.isHidden = true }

    private func buildContent() {
        window?.contentView = root
        let footerSurface = SurfaceView(color: WorkspaceStyle.settingsSidebar)
        let headingText = stack([pageTitle, pageHelp]); headingText.setContentHuggingPriority(.defaultLow, for: .horizontal)
        let heading = NSStackView(views: [pageIcon, headingText]); heading.orientation = .horizontal; heading.spacing = 12; heading.alignment = .centerY; heading.distribution = .fill
        pageTitle.font = .systemFont(ofSize: 22, weight: .medium); pageTitle.textColor = .labelColor
        pageHelp.font = .systemFont(ofSize: 12); pageHelp.textColor = .secondaryLabelColor
        pageIcon.contentTintColor = .secondaryLabelColor
        pageIcon.widthAnchor.constraint(equalToConstant: 26).isActive = true; pageIcon.heightAnchor.constraint(equalToConstant: 26).isActive = true
        for view in [sidebar, heading, scroll, footerSurface] { view.translatesAutoresizingMaskIntoConstraints = false; root.addSubview(view) }
        NSLayoutConstraint.activate([
            sidebar.topAnchor.constraint(equalTo: root.topAnchor), sidebar.leadingAnchor.constraint(equalTo: root.leadingAnchor), sidebar.widthAnchor.constraint(equalToConstant: 190), sidebar.bottomAnchor.constraint(equalTo: footerSurface.topAnchor),
            heading.topAnchor.constraint(equalTo: root.topAnchor, constant: 24), heading.leadingAnchor.constraint(equalTo: sidebar.trailingAnchor, constant: 24), heading.trailingAnchor.constraint(equalTo: root.trailingAnchor, constant: -24),
            scroll.topAnchor.constraint(equalTo: heading.bottomAnchor, constant: 22), scroll.leadingAnchor.constraint(equalTo: heading.leadingAnchor), scroll.trailingAnchor.constraint(equalTo: heading.trailingAnchor), scroll.bottomAnchor.constraint(equalTo: footerSurface.topAnchor, constant: -18),
            footerSurface.leadingAnchor.constraint(equalTo: root.leadingAnchor), footerSurface.trailingAnchor.constraint(equalTo: root.trailingAnchor), footerSurface.bottomAnchor.constraint(equalTo: root.bottomAnchor), footerSurface.heightAnchor.constraint(equalToConstant: 68)
        ])
        let sidebarTitle = label("settings.title"); sidebarTitle.font = .systemFont(ofSize: 16, weight: .medium)
        searchField.placeholderString = localization.text("settings.search"); searchField.delegate = self; searchField.sendsSearchStringImmediately = true; identify(searchField, "settings.search")
        searchField.target = self; searchField.action = #selector(searchChanged)
        let nav = NSStackView(); nav.orientation = .vertical; nav.alignment = .leading; nav.spacing = 4
        for category in SettingsCategory.allCases {
            let button = WorkspaceButton(title: localization.text(category.key), target: self, action: #selector(chooseCategory(_:)))
            button.tag = category.rawValue; button.font = .systemFont(ofSize: 13); button.alignment = .left
            // Icons sit in a fixed 36 pt column: 10 pt from the edge, ~8 pt before the title,
            // and every title starts at the same x whatever the symbol's own width.
            button.image = Self.paddedSymbol(category.symbol); button.imagePosition = .imageLeading; button.cornerRadius = 8
            button.setButtonType(.pushOnPushOff); identify(button, category.key)
            nav.addArrangedSubview(button); button.widthAnchor.constraint(equalTo: nav.widthAnchor).isActive = true; button.heightAnchor.constraint(equalToConstant: 36).isActive = true
            categoryButtons.append(button)
        }
        let sideContent = stack([sidebarTitle, searchField, nav], spacing: 18); sideContent.translatesAutoresizingMaskIntoConstraints = false; sidebar.addSubview(sideContent)
        let version = NSTextField(wrappingLabelWithString: "ViePhoto \(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0.0") (\(Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "19"))\n" + localization.text("settings.nativeOffline"))
        version.font = .systemFont(ofSize: 11); version.textColor = .secondaryLabelColor; version.translatesAutoresizingMaskIntoConstraints = false; sidebar.addSubview(version)
        NSLayoutConstraint.activate([sideContent.topAnchor.constraint(equalTo: sidebar.topAnchor, constant: 20), sideContent.leadingAnchor.constraint(equalTo: sidebar.leadingAnchor, constant: 12), sideContent.trailingAnchor.constraint(equalTo: sidebar.trailingAnchor, constant: -12), version.leadingAnchor.constraint(equalTo: sidebar.leadingAnchor, constant: 20), version.trailingAnchor.constraint(equalTo: sidebar.trailingAnchor, constant: -12), version.bottomAnchor.constraint(equalTo: sidebar.bottomAnchor, constant: -18), version.topAnchor.constraint(greaterThanOrEqualTo: sideContent.bottomAnchor, constant: 16)])
        searchField.heightAnchor.constraint(equalToConstant: 28).isActive = true
        scroll.hasVerticalScroller = true; scroll.drawsBackground = false
        let document = SurfaceView(color: WorkspaceStyle.settings); document.translatesAutoresizingMaskIntoConstraints = false; scroll.documentView = document
        content.orientation = .vertical; content.alignment = .leading; content.spacing = 24; content.translatesAutoresizingMaskIntoConstraints = false; document.addSubview(content)
        NSLayoutConstraint.activate([document.widthAnchor.constraint(equalTo: scroll.contentView.widthAnchor), content.topAnchor.constraint(equalTo: document.topAnchor), content.leadingAnchor.constraint(equalTo: document.leadingAnchor), content.trailingAnchor.constraint(equalTo: document.trailingAnchor), content.bottomAnchor.constraint(equalTo: document.bottomAnchor)])
        for notice in [restartNotice, validationNotice, brushValidation, fileValidation, printValidation] { warning(notice) }
        emptyNotice.font = .systemFont(ofSize: 13); emptyNotice.textColor = .secondaryLabelColor
        buildSections()
        content.addArrangedSubview(emptyNotice); emptyNotice.widthAnchor.constraint(equalTo: content.widthAnchor).isActive = true
        footer.font = .systemFont(ofSize: 11); footer.textColor = .secondaryLabelColor
        resetButton.title = localization.text("settings.resetSection"); resetButton.bezelStyle = .rounded; resetButton.target = self; resetButton.action = #selector(resetSection); identify(resetButton, "settings.resetSection")
        let done = NSButton(title: localization.text("settings.done"), target: self, action: #selector(finish)); done.bezelStyle = .rounded; done.keyEquivalent = "\r"; identify(done, "settings.done")
        let footerRow = NSStackView(views: [footer, resetButton, done]); footerRow.orientation = .horizontal; footerRow.alignment = .centerY; footerRow.spacing = 12; footerRow.distribution = .fill; footerRow.translatesAutoresizingMaskIntoConstraints = false; footerSurface.addSubview(footerRow)
        NSLayoutConstraint.activate([footerRow.leadingAnchor.constraint(equalTo: footerSurface.leadingAnchor, constant: 20), footerRow.trailingAnchor.constraint(equalTo: footerSurface.trailingAnchor, constant: -20), footerRow.centerYAnchor.constraint(equalTo: footerSurface.centerYAnchor)])
        footer.setContentHuggingPriority(.defaultLow, for: .horizontal); footer.setContentCompressionResistancePriority(.defaultLow, for: .horizontal); resetButton.setContentCompressionResistancePriority(.required, for: .horizontal); done.setContentCompressionResistancePriority(.required, for: .horizontal)
    }
    private func buildSections() {
        appearanceChoices.segmentCount = 3
        let theme = NSStackView(); theme.orientation = .horizontal; theme.spacing = 8; theme.distribution = .fillEqually
        for (index, pair) in [("settings.theme.system", "desktopcomputer"), ("settings.theme.dark", "moon"), ("settings.theme.light", "sun.max")].enumerated() {
            appearanceChoices.setLabel(localization.text(pair.0), forSegment: index)
            let button = SettingsThemeButton(title: localization.text(pair.0), target: self, action: #selector(chooseTheme(_:)))
            button.tag = index; button.font = .systemFont(ofSize: 12); button.image = NSImage(systemSymbolName: pair.1, accessibilityDescription: nil); button.imagePosition = .imageAbove; button.isBordered = false; button.setButtonType(.pushOnPushOff); identify(button, pair.0)
            theme.addArrangedSubview(button); button.heightAnchor.constraint(equalToConstant: 78).isActive = true; themeButtons.append(button)
        }
        let themeEntry = Entry(view: stack([theme, label("settings.themeHelp", secondary: true)], spacing: 10), terms: searchable(["settings.theme", "settings.theme.system", "settings.theme.dark", "settings.theme.light", "settings.themeHelp"]))
        addSection(.interface, "settings.theme", [themeEntry])
        languagePopup.addItems(withTitles: [localization.text("language.system"), "Tiếng Việt", "English"]); languagePopup.target = self; languagePopup.action = #selector(changeLanguage); identify(languagePopup, "settings.language")
        checkbox(tooltips, "settings.tooltips", action: #selector(changeTooltips))
        addSection(.interface, "settings.languageGuidance", [entry("settings.language", languagePopup, help: "settings.languageHelp", notice: restartNotice), entry("settings.tooltips", tooltips, help: "settings.tooltipsHelp")])
        number(widthField, key: "settings.panelWidth"); widthField.target = self; widthField.action = #selector(changeWidth); widthField.widthAnchor.constraint(equalToConstant: 76).isActive = true
        widthStepper.minValue = 260; widthStepper.maxValue = 420; widthStepper.increment = 8; widthStepper.target = self; widthStepper.action = #selector(stepWidth(_:)); identify(widthStepper, "settings.panelWidth")
        let widthControls = NSStackView(views: [widthField, widthStepper, label("settings.pt", secondary: true)]); widthControls.orientation = .horizontal; widthControls.spacing = 8; widthControls.alignment = .centerY
        columns.segmentCount = 2; columns.setLabel(localization.text("tools.oneColumn"), forSegment: 0); columns.setLabel(localization.text("tools.twoColumns"), forSegment: 1); columns.target = self; columns.action = #selector(changeColumns); identify(columns, "settings.toolColumns")
        checkbox(panelVisible, "settings.panelVisible", action: #selector(changeWorkspace)); checkbox(rulers, "settings.rulers", action: #selector(changeWorkspace))
        addSection(.workspace, "settings.panels", [entry("settings.panelWidth", widthControls, help: "settings.widthRange", notice: validationNotice), entry("settings.toolColumns", columns), entry("settings.panelVisible", panelVisible)])
        popup(rulerUnits, ["settings.unit.px", "settings.unit.mm", "settings.unit.cm", "settings.unit.in"], key: "settings.rulerUnit", action: #selector(changeWorkspace))
        popup(canvasBackground, ["settings.background.automatic", "settings.background.dark", "settings.background.medium", "settings.background.light"], key: "settings.background", action: #selector(changeCanvas))
        popup(gridSizes, ["settings.grid.small", "settings.grid.medium", "settings.grid.large"], key: "settings.gridSize", action: #selector(changeCanvas)); checkbox(transparency, "settings.transparency", action: #selector(changeCanvas))
        addSection(.workspace, "settings.rulersCanvas", [entry("settings.rulers", rulers), entry("settings.rulerUnit", rulerUnits, help: "settings.rulerHelp"), entry("settings.background", canvasBackground), entry("settings.transparency", transparency), entry("settings.gridSize", gridSizes)])
        checkbox(brushOutline, "settings.brushOutline", action: #selector(changeBrushOutline))
        addSection(.tools, "settings.cursor", [entry("settings.brushOutline", brushOutline, help: "settings.cursorHelp")])
        var brushEntries: [Entry] = []
        for (index, key) in ["settings.brushSize", "settings.brushHardness", "settings.brushOpacity"].enumerated() {
            let field = brushFields[index], slider = brushSliders[index]; field.tag = index; number(field, key: key); field.widthAnchor.constraint(equalToConstant: 58).isActive = true
            slider.tag = index; slider.minValue = index == 0 ? 1 : 0; slider.maxValue = index == 0 ? 1000 : 100; slider.isContinuous = true; slider.target = self; slider.action = #selector(changeBrushSlider(_:)); identify(slider, key); slider.identifier = .init(key + ".slider")
            let controls = NSStackView(views: [field, slider, WorkspaceStyle.label(index == 0 ? "px" : "%", size: 11, secondary: true)]); controls.orientation = .horizontal; controls.spacing = 6; controls.alignment = .centerY
            brushEntries.append(entry(key, controls))
        }
        checkbox(brushAligned, "settings.brushAligned", action: #selector(changeBrushAligned)); brushEntries.append(entry("settings.brushAligned", brushAligned, help: "settings.cloneHelp", notice: brushValidation))
        addSection(.tools, "settings.brush", brushEntries)
        popup(recoveryInterval, ["settings.recovery.10", "settings.recovery.30", "settings.recovery.60"], key: "settings.recoveryInterval", action: #selector(changeFiles))
        addSection(.files, "settings.recovery", [entry("settings.recoveryInterval", recoveryInterval, help: "settings.recoveryHelp")])
        popup(initialZoom, ["settings.zoom.fit", "settings.zoom.actual"], key: "settings.initialZoom", action: #selector(changeInitialZoom))
        addSection(.files, "settings.opening", [entry("settings.initialZoom", initialZoom, help: "settings.zoomHelp")])
        popup(exportFormat, ["settings.format.png", "settings.format.jpeg"], key: "settings.exportFormat", action: #selector(changeFiles)); number(jpegQuality, key: "settings.jpegQuality")
        fileValidation.stringValue = localization.text("settings.fileError"); checkbox(exportLinked, "settings.exportLinked", action: #selector(changeFiles))
        addSection(.output, "settings.exportDefaults", [entry("settings.exportFormat", exportFormat), entry("settings.jpegQuality", jpegQuality, help: "settings.jpegHelp", notice: fileValidation), entry("settings.exportLinked", exportLinked)])
        popup(printPaper, ["settings.paper.a4", "settings.paper.letter", "print.paperPhoto"], key: "print.paper", action: #selector(changePrint))
        popup(printOrientation, ["print.portrait", "print.landscape"], key: "print.orientation", action: #selector(changePrint)); number(printMargin, key: "print.marginMM"); number(printGap, key: "print.gapMM")
        printValidation.stringValue = localization.text("settings.printError")
        addSection(.output, "settings.printDefaults", [entry("print.paper", printPaper), entry("print.orientation", printOrientation), entry("print.marginMM", printMargin, help: "settings.marginRange"), entry("print.gapMM", printGap, help: "settings.gapRange", notice: printValidation)])
        popup(previewChoice, ["settings.preview.auto", "settings.preview.smooth"], key: "settings.preview", action: #selector(changePreview))
        addSection(.performance, "settings.preview", [entry("settings.preview", previewChoice, help: "settings.previewHelp")])
        var shortcuts: [Entry] = []
        func visit(_ menu: NSMenu) {
            for item in menu.items {
                if let child = item.submenu { visit(child) }
                guard !item.keyEquivalent.isEmpty, item.action != nil else { continue }
                let flags = item.keyEquivalentModifierMask
                // macOS injects Fn/Globe actions into menus. Their hardware key
                // equivalents cannot be represented by the four modifiers below.
                guard !flags.intersection([.control, .option, .command]).isEmpty, !flags.contains(.function) else { continue }
                let key = (flags.contains(.control) ? "⌃ " : "") + (flags.contains(.option) ? "⌥ " : "") + (flags.contains(.shift) ? "⇧ " : "") + (flags.contains(.command) ? "⌘ " : "") + (item.keyEquivalent == " " ? "␣" : item.keyEquivalent.uppercased())
                let title = NSTextField(wrappingLabelWithString: item.title), value = NSTextField(labelWithString: key)
                title.font = .systemFont(ofSize: 13); value.font = .monospacedSystemFont(ofSize: 12, weight: .regular); value.textColor = .secondaryLabelColor
                title.setContentCompressionResistancePriority(.defaultLow, for: .horizontal); value.setContentCompressionResistancePriority(.required, for: .horizontal)
                let row = NSStackView(views: [title, value]); row.orientation = .horizontal; row.alignment = .centerY; row.spacing = 16; row.distribution = .fill
                title.setContentHuggingPriority(.defaultLow, for: .horizontal)
                shortcuts.append(Entry(view: row, terms: Self.normalized(item.title + " " + key)))
            }
        }
        if let menu = NSApp.mainMenu { visit(menu) }
        if shortcuts.isEmpty { shortcuts.append(Entry(view: label("settings.shortcutsHelp", secondary: true), terms: searchable(["settings.shortcutsHelp"]))) }
        addSection(.shortcuts, "settings.shortcutPage", shortcuts)
    }
    @objc private func finish() { window?.makeFirstResponder(nil); close() }
    static func paddedSymbol(_ name: String, column: CGFloat = 36, height: CGFloat = 20) -> NSImage? {
        guard let symbol = NSImage(systemSymbolName: name, accessibilityDescription: nil)?.withSymbolConfiguration(.init(pointSize: 14, weight: .regular)) else { return nil }
        let image = NSImage(size: NSSize(width: column, height: height), flipped: false) { _ in
            let s = symbol.size; symbol.draw(in: NSRect(x: 18 - s.width / 2, y: (height - s.height) / 2, width: s.width, height: s.height)); return true
        }
        image.isTemplate = true; return image
    }
    @objc private func chooseCategory(_ sender: NSButton) { searchField.stringValue = ""; selectCategory(sender.tag) }
    func selectCategory(_ index: Int) {
        guard SettingsCategory(rawValue: index) != nil else { return }
        window?.makeFirstResponder(nil); selectedCategory = index; changeCategory()
    }
    @objc func searchChanged() { changeCategory() }
    func changeCategory() {
        let category = SettingsCategory(rawValue: selectedCategory)!
        let query = Self.normalized(searchField.stringValue)
        visibleEntryCount = 0
        for section in sections {
            var visible = 0
            for entry in section.entries {
                let show = query.isEmpty ? section.category == category : entry.terms.contains(query)
                entry.view.isHidden = !show; if show { visible += 1 }
            }
            section.view.isHidden = visible == 0; visibleEntryCount += visible
        }
        emptyNotice.isHidden = visibleEntryCount > 0
        pageTitle.stringValue = localization.text(query.isEmpty ? category.key : "settings.searchResults")
        pageHelp.stringValue = localization.text(query.isEmpty ? category.helpKey : "settings.searchHelp")
        pageIcon.image = NSImage(systemSymbolName: query.isEmpty ? category.symbol : "magnifyingglass", accessibilityDescription: nil)
        for button in categoryButtons { button.state = query.isEmpty && button.tag == selectedCategory ? .on : .off; button.contentTintColor = button.state == .on ? .controlAccentColor : .labelColor }
        resetButton.isHidden = !query.isEmpty || category == .shortcuts
        footer.stringValue = localization.text("settings.saved") + "\n" + localization.text(query.isEmpty ? category.effectKey : "settings.searchHelp")
        content.needsLayout = true; window?.contentView?.layoutSubtreeIfNeeded()
    }
    @objc private func chooseTheme(_ sender: NSButton) { appearanceChoices.selectedSegment = sender.tag; changeAppearance() }
    @objc func changeAppearance() {
        guard InterfaceAppearance.allCases.indices.contains(appearanceChoices.selectedSegment) else { return }
        preferences.interfaceAppearance = InterfaceAppearance.allCases[appearanceChoices.selectedSegment]
        preferences.interfaceAppearance.apply()
        for button in themeButtons { button.state = button.tag == appearanceChoices.selectedSegment ? .on : .off; button.needsDisplay = true }
        layoutChanged?()
    }
    @objc func changeTooltips() { preferences.showsTooltips = tooltips.state == .on; layoutChanged?() }
    @objc func changeInitialZoom() { preferences.initialZoom = initialZoom.indexOfSelectedItem == 1 ? .actual : .fit }
    @objc func changePreview() { preferences.previewPreference = previewChoice.indexOfSelectedItem == 1 ? .smooth : .automatic; layoutChanged?() }
    @objc func changePrint() {
        var defaults = preferences.printDefaults
        var valid = true
        if let value = DocumentNumber.parse(printMargin.stringValue, language: Locale.current.identifier), value.isFinite, (0...50).contains(value) { defaults.marginMM = value } else { valid = false }
        if let value = DocumentNumber.parse(printGap.stringValue, language: Locale.current.identifier), value.isFinite, (0...20).contains(value) { defaults.gapMM = value } else { valid = false }
        defaults.paper = printPaper.indexOfSelectedItem; defaults.landscape = printOrientation.indexOfSelectedItem == 1
        preferences.printDefaults = defaults; printValidation.isHidden = valid
    }
    @objc func changeBrushOutline() { preferences.showsBrushOutline = brushOutline.state == .on; layoutChanged?() }
    @objc func changeFiles() {
        var files = preferences.files
        if let quality = Int(jpegQuality.stringValue), (1...100).contains(quality) { files.jpegQuality = quality; fileValidation.isHidden = true }
        else { fileValidation.isHidden = exportFormat.indexOfSelectedItem == 0 }
        if [10, 30, 60].indices.contains(recoveryInterval.indexOfSelectedItem) { files.recoverySeconds = [10, 30, 60][recoveryInterval.indexOfSelectedItem] }
        files.exportJPEG = exportFormat.indexOfSelectedItem == 1; files.linkExportDimensions = exportLinked.state == .on
        preferences.files = files; jpegQuality.isEnabled = files.exportJPEG
    }
    @objc func changeLanguage() { guard InterfaceLanguage.allCases.indices.contains(languagePopup.indexOfSelectedItem) else { return }; preferences.language = InterfaceLanguage.allCases[languagePopup.indexOfSelectedItem]; restartNotice.isHidden = preferences.language == initialLanguage }
    @objc func changeWidth() {
        let text = widthField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, text.unicodeScalars.allSatisfy({ CharacterSet.decimalDigits.contains($0) }), let number = formatter.number(from: text), (260...420).contains(number.doubleValue), number.doubleValue.rounded() == number.doubleValue else { validationNotice.isHidden = false; return }
        var layout = preferences.layout; layout.panelWidth = number.doubleValue; preferences.layout = layout; widthStepper.doubleValue = number.doubleValue; validationNotice.isHidden = true; layoutChanged?()
    }
    @objc private func stepWidth(_ sender: NSStepper) { widthField.stringValue = formatter.string(from: NSNumber(value: sender.doubleValue)) ?? "300"; changeWidth() }
    @objc func changeColumns() { var layout = preferences.layout; layout.toolColumns = columns.selectedSegment + 1; preferences.layout = layout; layoutChanged?() }
    @objc func changeWorkspace() {
        var layout = preferences.layout; layout.rulersVisible = rulers.state == .on; layout.panelCollapsed = panelVisible.state != .on; preferences.layout = layout
        if RulerUnit.allCases.indices.contains(rulerUnits.indexOfSelectedItem) { preferences.rulerUnit = RulerUnit.allCases[rulerUnits.indexOfSelectedItem] }; layoutChanged?()
    }
    @objc func changeCanvas() {
        var value = preferences.canvasAppearance
        if CanvasAppearance.Background.allCases.indices.contains(canvasBackground.indexOfSelectedItem) { value.background = CanvasAppearance.Background.allCases[canvasBackground.indexOfSelectedItem] }
        if CanvasAppearance.GridSize.allCases.indices.contains(gridSizes.indexOfSelectedItem) { value.gridSize = CanvasAppearance.GridSize.allCases[gridSizes.indexOfSelectedItem] }
        value.showsTransparency = transparency.state == .on; preferences.canvasAppearance = value; gridSizes.isEnabled = value.showsTransparency; layoutChanged?()
    }
    func controlTextDidChange(_ notification: Notification) {
        guard let field = notification.object as? NSTextField else { return }
        if field === searchField { searchChanged(); return }
        if field === printMargin || field === printGap { changePrint(); return }
        if field === jpegQuality { changeFiles(); return }; if field === widthField { changeWidth(); return }
        guard brushFields.contains(field), let value = DocumentNumber.parse(field.stringValue, language: Locale.current.identifier), value.isFinite, (brushSliders[field.tag].minValue...brushSliders[field.tag].maxValue).contains(value) else { brushValidation.isHidden = false; return }
        storeBrush(field.tag, value: value); brushSliders[field.tag].doubleValue = value; brushValidation.isHidden = true
    }
    private func storeBrush(_ index: Int, value: Double) { var defaults = preferences.brushDefaults; switch index { case 0: defaults.diameter = value; case 1: defaults.hardness = value / 100; default: defaults.opacity = value / 100 }; preferences.brushDefaults = defaults }
    @objc func changeBrushSlider(_ sender: NSSlider) { storeBrush(sender.tag, value: sender.doubleValue); brushFields[sender.tag].stringValue = DocumentNumber.format(sender.doubleValue, language: Locale.current.identifier); brushValidation.isHidden = true }
    @objc func changeBrushAligned() { var defaults = preferences.brushDefaults; defaults.aligned = brushAligned.state == .on; preferences.brushDefaults = defaults }
    @objc func resetSection() {
        window?.makeFirstResponder(nil)
        switch SettingsCategory(rawValue: selectedCategory)! {
        case .interface: preferences.language = .system; preferences.interfaceAppearance = .system; preferences.showsTooltips = true; preferences.interfaceAppearance.apply()
        case .workspace: preferences.resetPresentation()
        case .tools: preferences.brushDefaults = BrushSettings(); preferences.showsBrushOutline = true
        case .files: var files = preferences.files; files.recoverySeconds = 10; preferences.files = files; preferences.initialZoom = .fit
        case .output: var files = preferences.files; files.exportJPEG = false; files.jpegQuality = 90; files.linkExportDimensions = true; preferences.files = files; preferences.printDefaults = PrintDefaults()
        case .performance: preferences.previewPreference = .automatic
        case .shortcuts: return
        }
        refreshLayoutControls(); layoutChanged?()
    }
    func refreshLayoutControls() {
        languagePopup.selectItem(at: InterfaceLanguage.allCases.firstIndex(of: preferences.language) ?? 0); restartNotice.isHidden = preferences.language == initialLanguage
        tooltips.state = preferences.showsTooltips ? .on : .off
        if window?.isVisible != true || widthField.currentEditor() == nil { widthField.stringValue = formatter.string(from: NSNumber(value: preferences.layout.panelWidth)) ?? "300" }
        widthStepper.doubleValue = preferences.layout.panelWidth; columns.selectedSegment = preferences.layout.toolColumns - 1
        rulers.state = preferences.layout.rulersVisible ? .on : .off; panelVisible.state = preferences.layout.panelCollapsed ? .off : .on; rulerUnits.selectItem(at: RulerUnit.allCases.firstIndex(of: preferences.rulerUnit) ?? 0)
        let appearance = preferences.canvasAppearance; canvasBackground.selectItem(at: CanvasAppearance.Background.allCases.firstIndex(of: appearance.background) ?? 0); gridSizes.selectItem(at: CanvasAppearance.GridSize.allCases.firstIndex(of: appearance.gridSize) ?? 1); transparency.state = appearance.showsTransparency ? .on : .off; gridSizes.isEnabled = appearance.showsTransparency
        let brush = preferences.brushDefaults
        for (index, value) in [brush.diameter, brush.hardness * 100, brush.opacity * 100].enumerated() { if window?.isVisible != true || brushFields[index].currentEditor() == nil { brushFields[index].stringValue = DocumentNumber.format(value, language: Locale.current.identifier) }; brushSliders[index].doubleValue = value }
        brushAligned.state = brush.aligned ? .on : .off; brushOutline.state = preferences.showsBrushOutline ? .on : .off
        appearanceChoices.selectedSegment = InterfaceAppearance.allCases.firstIndex(of: preferences.interfaceAppearance) ?? 0
        for button in themeButtons { button.state = button.tag == appearanceChoices.selectedSegment ? .on : .off; button.needsDisplay = true }
        let files = preferences.files; recoveryInterval.selectItem(at: [10, 30, 60].firstIndex(of: files.recoverySeconds) ?? 0); exportFormat.selectItem(at: files.exportJPEG ? 1 : 0); exportLinked.state = files.linkExportDimensions ? .on : .off; jpegQuality.isEnabled = files.exportJPEG
        if jpegQuality.currentEditor() == nil { jpegQuality.stringValue = String(files.jpegQuality) }
        initialZoom.selectItem(at: preferences.initialZoom == .actual ? 1 : 0); previewChoice.selectItem(at: preferences.previewPreference == .smooth ? 1 : 0)
        let printDefaults = preferences.printDefaults; printPaper.selectItem(at: printDefaults.paper); printOrientation.selectItem(at: printDefaults.landscape ? 1 : 0)
        if printMargin.currentEditor() == nil { printMargin.stringValue = DocumentNumber.format(printDefaults.marginMM, language: Locale.current.identifier) }; if printGap.currentEditor() == nil { printGap.stringValue = DocumentNumber.format(printDefaults.gapMM, language: Locale.current.identifier) }
        for notice in [validationNotice, brushValidation, fileValidation, printValidation] { notice.isHidden = true }
        changeCategory()
    }
}
