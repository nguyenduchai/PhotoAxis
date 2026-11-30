import CoreImage
import ViePhotoCore

enum AdjustmentFilters {
    static func apply(_ adjustments: ImageAdjustments, to source: CIImage) throws -> CIImage {
        try adjustments.validate()
        guard adjustments.enabled,!adjustments.isNeutral else {return source}
        var image=source
        if adjustments.exposure != 0 {image=image.applyingFilter("CIExposureAdjust",parameters:["inputEV":adjustments.exposure])}
        if adjustments.brightness != 0 || adjustments.contrast != 0 {
            image=image.applyingFilter("CIColorControls",parameters:["inputBrightness":adjustments.brightness/100,"inputContrast":1+adjustments.contrast/100,"inputSaturation":1])
        }
        if adjustments.saturation != 0 {
            image=image.applyingFilter("CIColorControls",parameters:["inputBrightness":0,"inputContrast":1,"inputSaturation":1+adjustments.saturation/100])
        }
        if adjustments.hasLevels {
            let scale = 255/(adjustments.whitePoint-adjustments.blackPoint), bias = -adjustments.blackPoint/(adjustments.whitePoint-adjustments.blackPoint)
            image = image.applyingFilter("CILinearToSRGBToneCurve")
                .applyingFilter("CIColorMatrix",parameters:["inputRVector":CIVector(x:scale,y:0,z:0,w:0),"inputGVector":CIVector(x:0,y:scale,z:0,w:0),"inputBVector":CIVector(x:0,y:0,z:scale,w:0),"inputBiasVector":CIVector(x:bias,y:bias,z:bias,w:0)])
                .applyingFilter("CIColorClamp",parameters:["inputMinComponents":CIVector(x:0,y:0,z:0,w:0),"inputMaxComponents":CIVector(x:1,y:1,z:1,w:1)])
                .applyingFilter("CIGammaAdjust",parameters:["inputPower":1/adjustments.gamma])
                .applyingFilter("CISRGBToneCurveToLinear")
        }
        if adjustments.temperature != 0 || adjustments.tint != 0 {
            let r=pow(2,adjustments.temperature/100),b=pow(2,-adjustments.temperature/100),g=pow(2,-adjustments.tint/100),n=3/(r+g+b)
            image=image.applyingFilter("CIColorMatrix",parameters:["inputRVector":CIVector(x:r*n,y:0,z:0,w:0),"inputGVector":CIVector(x:0,y:g*n,z:0,w:0),"inputBVector":CIVector(x:0,y:0,z:b*n,w:0)])
        }
        if adjustments.curve != [0,0.25,0.5,0.75,1] {
            var parameters:[String:Any]=[:]
            for i in 0..<5 { parameters["inputPoint"+String(i)]=CIVector(x:Double(i)/4,y:adjustments.curve[i]) }
            image=image.applyingFilter("CIToneCurve",parameters:parameters)
        }
        image=SharpenFilters.apply(image,amount:adjustments.sharpenAmount/100,radius:ImageAdjustments.sharpenRadius,threshold:ImageAdjustments.sharpenThreshold)
        return image.cropped(to:source.extent)
    }
}
