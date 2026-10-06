import AppKit
import PhotoAxisCore

struct AdjustmentPreset: Codable, Equatable {
    var name: String
    var settings: ImageAdjustments
}

extension WorkspacePreferences {
    var adjustmentPresets: [AdjustmentPreset] {
        get {
            let values = storedData("adjustment.presets.v1").flatMap { try? JSONDecoder().decode([AdjustmentPreset].self,from:$0) } ?? []
            return Array(values.filter { !$0.name.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty && $0.name.count <= 64 && (try? $0.settings.validate()) != nil }.prefix(20))
        }
        set { if let data = try? JSONEncoder().encode(Array(newValue.prefix(20))) { storeData(data,key:"adjustment.presets.v1") } }
    }
    var copiedAdjustments: ImageAdjustments? {
        get { storedData("adjustment.copy.v1").flatMap { try? JSONDecoder().decode(ImageAdjustments.self,from:$0) } }
        set { storeData(newValue.flatMap { try? JSONEncoder().encode($0) },key:"adjustment.copy.v1") }
    }
    var recentColors: [RGBAColor] {
        get { Array((storedData("color.recent.v1").flatMap { try? JSONDecoder().decode([RGBAColor].self,from:$0) } ?? []).filter(\.isValid).prefix(8)) }
        set { if let data = try? JSONEncoder().encode(Array(newValue.filter(\.isValid).prefix(8))) { storeData(data,key:"color.recent.v1") } }
    }
    func rememberColor(_ color: RGBAColor) { recentColors = [color]+recentColors.filter { $0 != color } }
}

@MainActor final class HistogramView: NSView {
    var bins: [Int] = [] { didSet { needsDisplay = true } }
    override func draw(_ dirtyRect: NSRect) {
        NSColor.quaternaryLabelColor.setFill(); bounds.fill()
        guard bins.count == 256, let maximum = bins.max(), maximum > 0 else { return }
        let p = NSBezierPath(); p.move(to:.init(x:0,y:0))
        for (i,count) in bins.enumerated() { p.line(to:.init(x:Double(i)*bounds.width/255,y:Double(count)*bounds.height/Double(maximum))) }
        p.line(to:.init(x:bounds.width,y:0)); p.close(); NSColor.secondaryLabelColor.setFill(); p.fill()
    }
}
