import AppKit

enum InterfaceAppearance: String, CaseIterable, Sendable {
    case system, dark, light
    var nativeAppearance: NSAppearance? {
        switch self { case .system: return nil; case .dark: return NSAppearance(named: .darkAqua); case .light: return NSAppearance(named: .aqua) }
    }
    @MainActor func apply() { NSApp.appearance = nativeAppearance }
}

enum InitialZoom: String, CaseIterable, Sendable { case fit, actual }

enum PreviewPreference: String, CaseIterable, Sendable {
    case automatic, smooth
    func samplingScale(backingScale: Double) -> Double {
        let scale = backingScale.isFinite && backingScale > 0 ? backingScale : 1
        return max(0.25, min(1, (self == .smooth ? 0.75 : 1) / scale))
    }
}

struct PrintDefaults: Codable, Equatable, Sendable {
    var paper = 0
    var landscape = false
    var marginMM = 10.0
    var gapMM = 3.0
    func validated() -> Self {
        var value = self
        if !(0...2).contains(value.paper) { value.paper = 0 }
        if !value.marginMM.isFinite || !(0...50).contains(value.marginMM) { value.marginMM = 10 }
        if !value.gapMM.isFinite || !(0...20).contains(value.gapMM) { value.gapMM = 3 }
        return value
    }
}

struct FilePreferences: Codable, Equatable, Sendable {
    var recoverySeconds = 10
    var exportJPEG = false
    var jpegQuality = 90
    var linkExportDimensions = true
    func validated() -> Self {
        var value = self
        if ![10,30,60].contains(value.recoverySeconds) { value.recoverySeconds = 10 }
        value.jpegQuality = min(100,max(1,value.jpegQuality))
        return value
    }
}

enum RulerUnit: String, Codable, CaseIterable, Sendable {
    case pixels = "px", millimeters = "mm", centimeters = "cm", inches = "in"
    func pixelsPerUnit(ppi: Double) -> Double {
        let ppi = ppi.isFinite && ppi > 0 ? ppi : 72
        switch self { case .pixels: return 1; case .millimeters: return ppi/25.4; case .centimeters: return ppi/2.54; case .inches: return ppi }
    }
}

struct CanvasAppearance: Codable, Equatable, Sendable {
    enum Background: String, Codable, CaseIterable, Sendable {
        /// Follows the interface: dark gray in Dark Mode, light gray in Light Mode.
        case automatic, dark, medium, light
        /// `.automatic` must be resolved first; it falls back to dark gray.
        var gray: Double { switch self { case .automatic, .dark: 30.0/255; case .medium: 0.28; case .light: 0.78 } }
    }
    enum GridSize: String, Codable, CaseIterable, Sendable {
        case small, medium, large
        var points: Double { switch self { case .small: 4; case .medium: 8; case .large: 16 } }
    }
    var background: Background = .automatic
    var gridSize: GridSize = .medium
    var showsTransparency = true
    /// Concrete appearance for drawing: resolves `.automatic` against the interface theme.
    func resolved(dark: Bool) -> CanvasAppearance {
        guard background == .automatic else { return self }
        var value = self; value.background = dark ? .dark : .light; return value
    }
}

enum InterfaceLanguage: String, CaseIterable, Sendable {
    case system, vietnamese = "vi", english = "en"

    func resolved(preferredLanguages: [String]) -> String {
        if self != .system { return rawValue }
        for language in preferredLanguages {
            let base = language.lowercased().split(whereSeparator: { $0 == "-" || $0 == "_" }).first
            if base == "vi" || base == "en" { return String(base!) }
        }
        return "en"
    }
}

struct WorkspaceLayout: Codable, Equatable {
    /// 360 pt since the Liquid Glass layout (19/11/2026); 300 before.
    static let defaultPanelWidth: Double = 360
    var panelWidth: Double = defaultPanelWidth
    var toolColumns: Int = 1
    var panelCollapsed = false
    var rulersVisible = true

    func validated() -> Self {
        var result = self
        result.panelWidth = panelWidth.isFinite ? min(420, max(260, panelWidth)) : Self.defaultPanelWidth
        result.toolColumns = toolColumns == 2 ? 2 : 1
        return result
    }
}

@MainActor
final class WorkspacePreferences {
    static let layoutKey = "workspace.layout.v1"
    static let glassLayoutKey = "workspace.layout.glassMigrated.v1"
    static let languageKey = "interface.language"
    static let appearanceKey = "canvas.appearance.v1"
    static let brushKey = "paint.defaults.v1"
    static let themeKey = "interface.appearance.v1"
    static let filesKey = "files.defaults.v1"
    static let outlineKey = "tools.brushOutline.v1"
    static let rulerKey = "workspace.rulerUnit.v1"
    static let tooltipsKey = "tools.tooltips.v1"
    static let zoomKey = "workspace.initialZoom.v1"
    static let printKey = "print.defaults.v1"
    static let previewKey = "canvas.previewPreference.v1"
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) { self.defaults = defaults }
    /// The store these preferences live in; the home page keeps its Recent list beside them.
    var userDefaults: UserDefaults { defaults }

    var showsTooltips: Bool {
        get { defaults.object(forKey: Self.tooltipsKey) == nil || defaults.bool(forKey: Self.tooltipsKey) }
        set { defaults.set(newValue, forKey: Self.tooltipsKey) }
    }
    var initialZoom: InitialZoom {
        get { InitialZoom(rawValue: defaults.string(forKey: Self.zoomKey) ?? "fit") ?? .fit }
        set { defaults.set(newValue.rawValue, forKey: Self.zoomKey) }
    }
    var previewPreference: PreviewPreference {
        get { PreviewPreference(rawValue: defaults.string(forKey: Self.previewKey) ?? "automatic") ?? .automatic }
        set { defaults.set(newValue.rawValue, forKey: Self.previewKey) }
    }
    var printDefaults: PrintDefaults {
        get { (defaults.data(forKey: Self.printKey).flatMap { try? JSONDecoder().decode(PrintDefaults.self, from: $0) } ?? PrintDefaults()).validated() }
        set { if let data = try? JSONEncoder().encode(newValue.validated()) { defaults.set(data, forKey: Self.printKey) } }
    }

    var language: InterfaceLanguage {
        get { InterfaceLanguage(rawValue: defaults.string(forKey: Self.languageKey) ?? "system") ?? .system }
        set { defaults.set(newValue.rawValue, forKey: Self.languageKey) }
    }

    var interfaceAppearance: InterfaceAppearance {
        get { InterfaceAppearance(rawValue: defaults.string(forKey:Self.themeKey) ?? "system") ?? .system }
        set { defaults.set(newValue.rawValue,forKey:Self.themeKey) }
    }
    var showsBrushOutline: Bool {
        get { defaults.object(forKey:Self.outlineKey) == nil || defaults.bool(forKey:Self.outlineKey) }
        set { defaults.set(newValue,forKey:Self.outlineKey) }
    }
    var files: FilePreferences {
        get { (defaults.data(forKey:Self.filesKey).flatMap { try? JSONDecoder().decode(FilePreferences.self,from:$0) } ?? FilePreferences()).validated() }
        set { if let data = try? JSONEncoder().encode(newValue.validated()) { defaults.set(data,forKey:Self.filesKey) } }
    }

    var layout: WorkspaceLayout {
        get {
            guard let data = defaults.data(forKey: Self.layoutKey),
                  var layout = try? JSONDecoder().decode(WorkspaceLayout.self, from: data) else { return WorkspaceLayout() }
            // A width still at the old 300 pt default moves once to the roomier glass inspector;
            // a width the user chose is kept.
            if !defaults.bool(forKey: Self.glassLayoutKey) {
                if layout.panelWidth == 300 { layout.panelWidth = WorkspaceLayout.defaultPanelWidth }
                defaults.set(true, forKey: Self.glassLayoutKey)
                if let encoded = try? JSONEncoder().encode(layout.validated()) { defaults.set(encoded, forKey: Self.layoutKey) }
            }
            return layout.validated()
        }
        set {
            if let data = try? JSONEncoder().encode(newValue.validated()) { defaults.set(data, forKey: Self.layoutKey) }
        }
    }

    func resetLayout() { layout = WorkspaceLayout() }
    var rulerUnit: RulerUnit {
        get { RulerUnit(rawValue:defaults.string(forKey:Self.rulerKey) ?? "px") ?? .pixels }
        set { defaults.set(newValue.rawValue,forKey:Self.rulerKey) }
    }
    var canvasAppearance: CanvasAppearance {
        get { defaults.data(forKey:Self.appearanceKey).flatMap { try? JSONDecoder().decode(CanvasAppearance.self,from:$0) } ?? CanvasAppearance() }
        set { if let data = try? JSONEncoder().encode(newValue) { defaults.set(data,forKey:Self.appearanceKey) } }
    }
    var brushDefaults: BrushSettings {
        get { (defaults.data(forKey:Self.brushKey).flatMap { try? JSONDecoder().decode(BrushSettings.self,from:$0) } ?? BrushSettings()).validated() }
        set { if let data = try? JSONEncoder().encode(newValue.validated()) { defaults.set(data,forKey:Self.brushKey) } }
    }
    func storedData(_ key: String) -> Data? { defaults.data(forKey:key) }
    func storeData(_ data: Data?, key: String) { defaults.set(data,forKey:key) }
    func resetPresentation() { resetLayout(); rulerUnit = .pixels; canvasAppearance = CanvasAppearance() }
}
