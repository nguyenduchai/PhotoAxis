import AppKit
import ViePhotoCore

extension WorkspacePreferences {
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
        let width = Double(bounds.width), height = Double(bounds.height), peak = Double(maximum)
        for (i,count) in bins.enumerated() { p.line(to:NSPoint(x:Double(i)*width/255,y:Double(count)*height/peak)) }
        p.line(to:.init(x:bounds.width,y:0)); p.close(); NSColor.secondaryLabelColor.setFill(); p.fill()
    }
}
