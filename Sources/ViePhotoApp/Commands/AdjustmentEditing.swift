import Foundation
import ViePhotoCore

extension PhotoDocument {
    var hasAdjustmentSession: Bool { toolSession?.command == .adjustments }
    func startAdjustments() throws {
        if hasAdjustmentSession {return}
        guard selectedLayer.map({if case .image=$0.content{return true};return false}) == true else {throw DocumentError.invalidValue}
        guard resolveSession() else {throw DocumentError.activeSession}
        try beginSession(.adjustments)
    }
    func previewAdjustment(_ field: ImageAdjustmentField, value: Double) throws {
        showsBeforeAdjustments=false
        try startAdjustments()
        try preview { model,id in
            var adjustment=model.layer(id)!.adjustments;adjustment[field]=value
            try model.setAdjustments(id,adjustment)
        }
    }
    func previewCurve(_ values:[Double]) throws {
        try startAdjustments();showsBeforeAdjustments=false
        try preview { model,id in var a=model.layer(id)!.adjustments;a.curve=values;try model.setAdjustments(id,a) }
    }
    func setAdjustmentsEnabled(_ enabled: Bool) throws {
        guard resolveSession(),let id=selectedLayerID else {throw DocumentError.activeSession}
        try perform(.adjustments) {model in
            var adjustment=model.layer(id)!.adjustments;adjustment.enabled=enabled;try model.setAdjustments(id,adjustment)
        }
    }
    func applyAdjustments(_ settings: ImageAdjustments) throws {
        showsBeforeAdjustments=false
        guard resolveSession(), let id = selectedLayerID else { throw DocumentError.activeSession }
        try perform(.adjustments) { try $0.setAdjustments(id,settings) }
    }
    func resetAdjustments() throws {
        showsBeforeAdjustments=false
        guard resolveSession(),let id=selectedLayerID else {throw DocumentError.activeSession}
        try perform(.adjustments) {try $0.setAdjustments(id,ImageAdjustments())}
    }
}
