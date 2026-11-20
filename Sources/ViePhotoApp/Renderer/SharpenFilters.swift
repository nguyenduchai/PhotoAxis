import CoreImage

enum SharpenFilters {
    static func apply(_ image: CIImage, amount: Double, radius: Double, threshold: Double = 0) -> CIImage {
        guard amount > 0 else { return image }
        let sharp=image.clampedToExtent().applyingFilter("CIUnsharpMask",parameters:["inputRadius":radius,"inputIntensity":amount]).cropped(to:image.extent)
        guard threshold > 0 else { return sharp }
        let difference=sharp.applyingFilter("CIDifferenceBlendMode",parameters:["inputBackgroundImage":image])
            .applyingFilter("CIColorControls",parameters:["inputSaturation":0])
            .applyingFilter("CIColorThreshold",parameters:["inputThreshold":threshold/255])
        return sharp.applyingFilter("CIBlendWithMask",parameters:["inputBackgroundImage":image,"inputMaskImage":difference]).cropped(to:image.extent)
    }
}
