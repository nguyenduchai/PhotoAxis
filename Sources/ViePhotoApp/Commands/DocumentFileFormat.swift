import AppKit
import UniformTypeIdentifiers

/// The format written by Save is independent of the editable in-memory layers.
enum DocumentFileFormat: String, CaseIterable, Sendable {
    case project, png, jpeg, heic
    var title: String { switch self { case .project: "ViePhoto (.viephoto)"; case .png: "PNG"; case .jpeg: "JPEG"; case .heic: "HEIC / HEIF" } }
    var fileExtension: String { switch self { case .project: "viephoto"; case .png: "png"; case .jpeg: "jpg"; case .heic: "heic" } }
    var contentTypes: [UTType] { switch self { case .project: [UTType(filenameExtension:"viephoto") ?? .data]; case .png: [.png]; case .jpeg: [.jpeg]; case .heic: [.heic,.heif] } }
    static func forExtension(_ value: String) -> Self? {
        switch value.lowercased() { case "viephoto", "paxis": .project; case "png": .png; case "jpg","jpeg","jpe": .jpeg; case "heic","heif": .heic; default: nil }
    }
    static func forImageType(_ value: String?) -> Self? {
        switch value { case UTType.png.identifier: .png; case UTType.jpeg.identifier: .jpeg; case UTType.heic.identifier,UTType.heif.identifier: .heic; default: nil }
    }
}

enum DocumentSaveError: Error {
    case unsupportedFormat, changedFile, otherOpenDocument
    var localizationKey: String { switch self { case .unsupportedFormat: "save.unsupported"; case .changedFile: "save.changedFile"; case .otherOpenDocument: "save.otherOpenDocument" } }
}

/// Cheap filesystem revision check, including replacement with another inode.
/// Checked again at AtomicFile's commit point, before replacing the destination.
struct FileSaveRevision: Equatable, Sendable {
    let size: UInt64, inode: UInt64
    let modified: Date
    static func capture(_ url: URL) throws -> Self? {
        guard FileManager.default.fileExists(atPath:url.path) else { return nil }
        let attributes = try FileManager.default.attributesOfItem(atPath:url.path)
        guard attributes[.type] as? FileAttributeType == .typeRegular,
              let size = attributes[.size] as? UInt64, let inode = attributes[.systemFileNumber] as? UInt64,
              let modified = attributes[.modificationDate] as? Date else { throw CocoaError(.fileWriteInvalidFileName) }
        return .init(size:size,inode:inode,modified:modified)
    }
    static func check(_ url: URL, expected: Self?) throws {
        guard try capture(url) == expected else { throw DocumentSaveError.changedFile }
        if expected != nil {
            let attributes = try FileManager.default.attributesOfItem(atPath:url.path)
            guard let mode = attributes[.posixPermissions] as? UInt16, mode & 0o222 != 0,
                  FileManager.default.isWritableFile(atPath:url.path) else { throw CocoaError(.fileWriteNoPermission) }
        }
    }
}

@MainActor final class DocumentSaveAccessory: NSStackView {
    let format = NSPopUpButton()
    private weak var panel: NSSavePanel?
    private let localization: L10n
    var selectedFormat: DocumentFileFormat { DocumentFileFormat.allCases[format.indexOfSelectedItem] }
    init(panel: NSSavePanel, selected: DocumentFileFormat, localization: L10n) {
        self.panel=panel;self.localization=localization
        super.init(frame:NSRect(x:0,y:0,width:360,height:34))
        orientation = .horizontal;spacing=12
        addArrangedSubview(NSTextField(labelWithString:localization.text("export.format")))
        format.addItems(withTitles:DocumentFileFormat.allCases.map(\.title))
        format.selectItem(at:DocumentFileFormat.allCases.firstIndex(of:selected)!)
        format.setAccessibilityIdentifier("save.format");format.setAccessibilityLabel(localization.text("export.format"))
        format.target=self;format.action = #selector(formatChanged)
        addArrangedSubview(format);updatePanel()
    }
    required init?(coder:NSCoder) { fatalError("init(coder:) has not been implemented") }
    @objc private func formatChanged() {
        guard let panel else { return }
        panel.nameFieldStringValue=(panel.nameFieldStringValue as NSString).deletingPathExtension+"."+selectedFormat.fileExtension
        updatePanel()
    }
    private func updatePanel() {
        panel?.allowedContentTypes=selectedFormat.contentTypes
        panel?.message=localization.text(selectedFormat == .project ? "project.saveHelp":"save.imageHelp")
    }
}
