import AppKit
import PhotoAxisCore

extension PhotoDocument {
    func applyCutout(_ asset: EmbeddedImage, layerID: UUID, expectedState: UUID) throws {
        guard history.stateID == expectedState, selectedLayerID == layerID, !hasSession, !isInteractionLocked else { throw DocumentError.activeSession }
        var next = model
        let newID = try next.insertCutout(asset.descriptor,replacing:layerID,name:asset.name)
        let previous = assets, previousSelection = selectedLayerID
        retainPaintAsset(asset); selectedLayerID = newID
        guard commit(next,command:.cutout) else {
            assetsRestoreAfterFailedPrivacy(previous,selected:previousSelection); throw InvestigationError.auditUnavailable
        }
    }
    static func idPhoto(original: EmbeddedImage, result: EmbeddedImage, size: IDPhotoSize, matte: RGBAColor = .clear, localization: L10n) throws -> PhotoDocument {
        guard original.descriptor.size == result.descriptor.size, matte.isValid, matte.alpha == 0 || matte.alpha == 1 else { throw DocumentError.invalidValue }
        let document = PhotoDocument(model:try PhotoDocumentModel(name:localization.text("idphoto.documentName"),canvas:size.pixels,ppi:300),localization:localization)
        if matte.alpha > 0 {
            try document.perform(.cutout) { model in
                let id = try model.insertContent(.shape(.init(kind:.rectangle,size:size.pixels,fill:matte)),name:localization.text("color.background"),transform:.identity,above:nil)
                try model.setLock(id,true)
            }
        }
        try document.place(original,recordHistory:false)
        let oldID = document.selectedLayerID!
        try document.place(result,recordHistory:false)
        let newID = document.selectedLayerID!
        let scale = max(Double(size.pixels.width)/Double(result.descriptor.size.width),Double(size.pixels.height)/Double(result.descriptor.size.height))
        let transform = try ProjectiveTransform([scale,0,(Double(size.pixels.width)-Double(result.descriptor.size.width)*scale)/2,
            0,scale,(Double(size.pixels.height)-Double(result.descriptor.size.height)*scale)/2,0,0,1])
        try document.perform(.cutout) { model in
            try model.setTransform(oldID,transform); try model.setTransform(newID,transform); try model.setVisibility(oldID,false)
        }
        return document
    }
}
