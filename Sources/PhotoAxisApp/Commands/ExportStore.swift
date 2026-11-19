import Foundation
import ImageIO
import UniformTypeIdentifiers
import PhotoAxisCore

actor ExportStore {
    let pipeline: ImagePipeline
    init(pipeline: ImagePipeline) { self.pipeline = pipeline }
    func write(_ snapshot: ProjectSnapshot, options: ExportOptions, to url: URL,
               beforeCommit: @Sendable () throws -> Void = {}) async throws {
        let type: UTType = switch options.format { case .png: .png; case .jpeg: .jpeg; case .heic: .heic }
        // HEIC carries its colour profile in the container; PNG/JPEG get an explicit ICC payload.
        try await write(snapshot,options:options,type:type,iccFormat:options.format == .heic ? nil : options.format,to:url,beforeCommit:beforeCommit)
    }
    func saveImage(_ snapshot: ProjectSnapshot, format: DocumentFileFormat, quality: Int, to url: URL,
                   beforeCommit: @Sendable () throws -> Void = {}) async throws {
        guard format != .project else { throw DocumentSaveError.unsupportedFormat }
        var options=ExportOptions(size:snapshot.model.canvas,ppi:snapshot.model.ppi)
        options.format = format == .jpeg ? .jpeg:.png;options.quality=quality
        let type: UTType = format == .heic ? .heic:(format == .jpeg ? .jpeg:.png)
        try await write(snapshot,options:options,type:type,iccFormat:format == .heic ? nil:options.format,to:url,beforeCommit:beforeCommit)
    }
    private func write(_ snapshot: ProjectSnapshot, options: ExportOptions, type: UTType, iccFormat: ExportFormat?, to url: URL,
                       beforeCommit: @Sendable () throws -> Void) async throws {
        try options.validate(); try Task.checkCancellation()
        let image = try await pipeline.exportImage(snapshot:snapshot,options:options)
        try Task.checkCancellation()
        let buffer = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(buffer,type.identifier as CFString,1,nil) else { throw CocoaError(.fileWriteUnknown) }
        // Fresh CGImage + an explicit property whitelist: source EXIF/GPS is never copied.
        var properties: [CFString:Any] = [kCGImagePropertyDPIWidth:options.ppi,kCGImagePropertyDPIHeight:options.ppi,
            kCGImagePropertyOrientation:1]
        if type == .jpeg || type == .heic { properties[kCGImageDestinationLossyCompressionQuality] = Double(options.quality)/100 }
        CGImageDestinationAddImage(destination,image,properties as CFDictionary)
        guard CGImageDestinationFinalize(destination) else { throw CocoaError(.fileWriteUnknown) }
        try Task.checkCancellation()
        let bytes = try iccFormat.map { try ICCEmbedding.attachSRGB(to:buffer as Data,format:$0) } ?? buffer as Data
        try AtomicFile.write(to:url,beforeCommit:beforeCommit) { handle in
            for start in stride(from:0,to:bytes.count,by:1_048_576) {
                try Task.checkCancellation(); try handle.write(contentsOf:bytes.subdata(in:start..<min(bytes.count,start+1_048_576)))
            }
        }
    }
}
