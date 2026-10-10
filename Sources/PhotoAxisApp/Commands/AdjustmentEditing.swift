import Foundation
import PhotoAxisCore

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
    func applyNeutralSample(_ color:RGBAColor) throws {
        guard color.alpha > 0.5, [color.red,color.green,color.blue].allSatisfy({$0 > 0.01 && $0 < 0.99}),var settings=selectedLayer?.adjustments else { throw DocumentError.invalidValue }
        func linear(_ v:Double) -> Double { v <= 0.04045 ? v/12.92:pow((v+0.055)/1.055,2.4) }
        let red=linear(color.red),green=linear(color.green),blue=linear(color.blue)
        settings.temperature=min(100,max(-100,50*(log2(blue)-log2(red))))
        settings.tint=min(100,max(-100,100*(log2(green)-(log2(red)+log2(blue))/2)))
        neutralSampleArmed=false;showsBeforeAdjustments=false;try applyAdjustments(settings)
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
