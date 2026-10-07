import AppKit
import PDFKit

/// Photo-sheet pages are already safe, raster-only PDFs. Keep their native page
/// preview/range handling, and retain the PDF until the print operation finishes.
@MainActor final class PhotoSheetPrinting: NSObject {
    let document: PDFDocument
    let operation: NSPrintOperation
    var completed: ((Bool) -> Void)?
    func completionMessageKey(success: Bool) -> String {
        success ? (operation.printInfo.jobDisposition == .save ? "print.savedNativePDF" : "print.sent") : "print.notSent"
    }
    init(data: Data, settings: PhotoSheetSettings, title: String) throws {
        guard data.count <= PhotoSheetEngine.maximumPDFBytes, let document = PDFDocument(data: data), (1...100).contains(document.pageCount) else { throw PhotoPrintError.output }
        let info = NSPrintInfo.shared.copy() as! NSPrintInfo
        info.jobDisposition = .spool; info.orientation = .portrait; info.paperSize = PhotoPrintPaper.a4.size
        if settings.landscape { info.orientation = .landscape }
        info.scalingFactor = 1
        guard let operation = document.printOperation(for: info, scalingMode: .pageScaleDownToFit, autoRotate: false) else { throw PhotoPrintError.output }
        self.document = document; self.operation = operation; super.init()
        operation.jobTitle = title; operation.showsPrintPanel = true; operation.showsProgressPanel = true
        operation.printPanel.options = [.showsCopies, .showsPageRange, .showsPaperSize, .showsOrientation, .showsPreview]
    }
    func run(for window: NSWindow) { operation.runModal(for: window, delegate: self, didRun: #selector(finished(_:success:context:)), contextInfo: nil) }
    @objc private func finished(_ operation: NSPrintOperation, success: Bool, context: UnsafeMutableRawPointer?) { completed?(success) }
}
