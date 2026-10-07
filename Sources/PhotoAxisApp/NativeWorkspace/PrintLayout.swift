import AppKit
import PhotoAxisCore

enum PhotoPrintSizing: Int, CaseIterable, Sendable { case fit, actual, width }
enum PhotoPrintPaper: Int, CaseIterable, Sendable {
    case a4, letter, photo
    var size: CGSize {
        switch self {
        case .a4: CGSize(width: 210 * PhotoPrintLayout.pointsPerMM, height: 297 * PhotoPrintLayout.pointsPerMM)
        case .letter: CGSize(width: 612, height: 792)
        case .photo: CGSize(width: 100 * PhotoPrintLayout.pointsPerMM, height: 150 * PhotoPrintLayout.pointsPerMM)
        }
    }
}
struct PhotoPrintSettings: Equatable, Sendable {
    var sizing: PhotoPrintSizing = .fit
    var widthCM = 3.0
    var imagesPerPage = 1
    var marginMM = 10.0
    var gapMM = 3.0
    var cropMarks = false
    func validate() throws {
        guard widthCM.isFinite, (0.5...100).contains(widthCM), (1...100).contains(imagesPerPage),
              marginMM.isFinite, (0...50).contains(marginMM), gapMM.isFinite, (0...20).contains(gapMM) else { throw PhotoPrintError.invalid }
    }
}
enum PhotoPrintError: Error, Equatable { case invalid, doesNotFit, pageTransform, render, output }

/// All geometry is in physical PDF points (72 points per inch), lower-left origin.
/// Paper margins and printer hardware bounds are intersected; never crop or
/// silently shrink a physical-size photo to make a print job succeed.
struct PhotoPrintLayout: Sendable {
    static let pointsPerMM = 72.0 / 25.4
    let paper: CGSize
    let printable: CGRect
    let images: [CGRect]
    let capacity: Int
    let effectivePPI: Double
    let cropMarks: Bool
    let gapMM: Double
    @MainActor static func validateNativeSettings(_ info: NSPrintInfo) throws {
        guard info.scalingFactor.isFinite, abs(info.scalingFactor - 1) < 0.000001 else { throw PhotoPrintError.pageTransform }
        for key in [NSPrintInfo.AttributeKey.pagesAcross, .pagesDown] {
            if let value = info.dictionary()[key] as? NSNumber, value.doubleValue != 1 { throw PhotoPrintError.pageTransform }
        }
    }
    static func make(pixels: CanvasSize, ppi: Double, paper: CGSize, hardware: CGRect? = nil, settings: PhotoPrintSettings) throws -> Self {
        try settings.validate()
        guard ppi.isFinite, ppi > 0, paper.width.isFinite, paper.height.isFinite,
              (10...6000).contains(paper.width), (10...6000).contains(paper.height) else { throw PhotoPrintError.invalid }
        let page = CGRect(origin: .zero, size: paper), margin = settings.marginMM * pointsPerMM
        guard paper.width > 2 * margin, paper.height > 2 * margin else { throw PhotoPrintError.doesNotFit }
        var printable = page.insetBy(dx: margin, dy: margin)
        if let hardware {
            guard !hardware.isNull, !hardware.isInfinite, hardware.origin.x.isFinite, hardware.origin.y.isFinite,
                  hardware.width.isFinite, hardware.height.isFinite, hardware.width > 0, hardware.height > 0 else { throw PhotoPrintError.invalid }
            printable = printable.intersection(hardware).intersection(page)
        }
        // Reserve the actual ink of the external corner ticks as well as image pixels.
        let markSpace = settings.cropMarks ? 5.0 : 0.0
        let area = printable.insetBy(dx: markSpace, dy: markSpace)
        guard !area.isNull, area.width > 0, area.height > 0 else { throw PhotoPrintError.doesNotFit }
        let gap = max(settings.gapMM * pointsPerMM, settings.cropMarks ? 10 : 0)
        let count = settings.imagesPerPage, ratio = Double(pixels.width) / Double(pixels.height)
        var width: Double, height: Double, columns: Int, capacity: Int
        if settings.sizing == .fit {
            var bestScale = 0.0, bestColumns = 1
            for c in 1...count {
                let rows = (count + c - 1) / c
                let cellWidth = (area.width - Double(c - 1) * gap) / Double(c)
                let cellHeight = (area.height - Double(rows - 1) * gap) / Double(rows)
                let scale = min(cellWidth / Double(pixels.width), cellHeight / Double(pixels.height))
                if scale > bestScale { bestScale = scale; bestColumns = c }
            }
            guard bestScale > 0 else { throw PhotoPrintError.doesNotFit }
            width = Double(pixels.width) * bestScale; height = Double(pixels.height) * bestScale
            columns = bestColumns; capacity = count
        } else {
            width = settings.sizing == .actual ? Double(pixels.width) * 72 / ppi : settings.widthCM * 10 * pointsPerMM
            height = width / ratio
            guard width.isFinite, height.isFinite, width > 0, height > 0,
                  width <= area.width + 0.000001, height <= area.height + 0.000001 else { throw PhotoPrintError.doesNotFit }
            let maxColumns = Int(min(100, floor((area.width + gap + 0.000001) / (width + gap))))
            let maxRows = Int(min(100, floor((area.height + gap + 0.000001) / (height + gap))))
            capacity = min(100, maxColumns * maxRows)
            guard count <= capacity else { throw PhotoPrintError.doesNotFit }
            columns = min(count, maxColumns)
        }
        let rows = (count + columns - 1) / columns
        let blockHeight = Double(rows) * height + Double(rows - 1) * gap
        var images: [CGRect] = []
        for index in 0..<count {
            let row = index / columns, inRow = min(columns, count - row * columns)
            let blockWidth = Double(inRow) * width + Double(inRow - 1) * gap
            images.append(CGRect(x: area.midX - blockWidth / 2 + Double(index % columns) * (width + gap),
                                 y: area.midY + blockHeight / 2 - height - Double(row) * (height + gap), width: width, height: height))
        }
        return Self(paper: paper, printable: printable, images: images, capacity: capacity,
                    effectivePPI: Double(pixels.width) * 72 / width, cropMarks: settings.cropMarks, gapMM: gap / pointsPerMM)
    }
    func draw(_ image: CGImage, in context: CGContext) {
        context.saveGState(); defer { context.restoreGState() }
        context.setFillColor(CGColor(gray: 1, alpha: 1)); context.fill(CGRect(origin: .zero, size: paper))
        context.interpolationQuality = .high
        for rect in images {
            context.draw(image, in: rect)
            if cropMarks {
                context.setStrokeColor(CGColor(gray: 0, alpha: 1)); context.setLineWidth(0.25)
                for x in [rect.minX, rect.maxX] { for y in [rect.minY, rect.maxY] {
                    let dx = x == rect.minX ? -1.0 : 1.0, dy = y == rect.minY ? -1.0 : 1.0
                    context.move(to: CGPoint(x: x + dx, y: y)); context.addLine(to: CGPoint(x: x + dx * 4, y: y))
                    context.move(to: CGPoint(x: x, y: y + dy)); context.addLine(to: CGPoint(x: x, y: y + dy * 4))
                } }
                context.strokePath()
            }
        }
    }
    func pdf(_ image: CGImage) throws -> Data {
        let data = NSMutableData(); var mediaBox = CGRect(origin: .zero, size: paper)
        guard let consumer = CGDataConsumer(data: data), let context = CGContext(consumer: consumer, mediaBox: &mediaBox, nil) else { throw PhotoPrintError.output }
        context.beginPDFPage(nil); draw(image, in: context); context.endPDFPage(); context.closePDF()
        guard data.length > 0 else { throw PhotoPrintError.output }; return data as Data
    }
}

actor PhotoPrintOutput {
    func write(_ image: CGImage, layout: PhotoPrintLayout, to url: URL) throws {
        try Task.checkCancellation(); let data = try layout.pdf(image)
        try Task.checkCancellation(); try data.write(to: url, options: .atomic)
    }
}

@MainActor final class PhotoPrintView: NSView {
    let image: CGImage, layout: PhotoPrintLayout
    init(image: CGImage, layout: PhotoPrintLayout) { self.image = image; self.layout = layout; super.init(frame: CGRect(origin: .zero, size: layout.paper)) }
    required init?(coder: NSCoder) { fatalError("Use image/layout initializer") }
    override func knowsPageRange(_ range: NSRangePointer) -> Bool { range.pointee = NSRange(location: 1, length: 1); return true }
    override func rectForPage(_ page: Int) -> NSRect { page == 1 ? bounds : .zero }
    override func locationOfPrintRect(_ rect: NSRect) -> NSPoint { .zero }
    override func draw(_ dirtyRect: NSRect) { if let context = NSGraphicsContext.current?.cgContext { layout.draw(image, in: context) } }
}

@MainActor final class PhotoPrintPreview: NSView {
    var image: CGImage? { didSet { needsDisplay = true } }
    var layout: PhotoPrintLayout? { didSet { needsDisplay = true } }
    override func draw(_ dirtyRect: NSRect) {
        NSColor.controlBackgroundColor.setFill(); bounds.fill()
        guard let image, let layout, let context = NSGraphicsContext.current?.cgContext else { return }
        let scale = min((bounds.width - 24) / layout.paper.width, (bounds.height - 24) / layout.paper.height)
        context.saveGState(); defer { context.restoreGState() }
        context.translateBy(x: (bounds.width - layout.paper.width * scale) / 2, y: (bounds.height - layout.paper.height * scale) / 2)
        context.scaleBy(x: scale, y: scale); layout.draw(image, in: context)
        // This guide is preview chrome; it is absent from the PDF/print job.
        context.setStrokeColor(CGColor(gray: 0.65, alpha: 1)); context.setLineWidth(0.5 / scale)
        context.setLineDash(phase: 0, lengths: [3 / scale, 3 / scale]); context.stroke(layout.printable)
    }
}
