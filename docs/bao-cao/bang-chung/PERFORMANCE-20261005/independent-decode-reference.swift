import Foundation
import CoreImage
import ImageIO
import UniformTypeIdentifiers
guard CommandLine.arguments.count == 2 else { fatalError("Pass the external PhotoAxis build root as one argument") }
let root=URL(fileURLWithPath:CommandLine.arguments[1])
let data=try Data(contentsOf:root.appendingPathComponent("p12-benchmark/synthetic-6000x4000-0.jpg"))
let source=CGImageSourceCreateWithData(data as CFData,nil)!
let decoded=CGImageSourceCreateImageAtIndex(source,0,[kCGImageSourceShouldCacheImmediately:true,kCGImageSourceShouldAllowFloat:false] as CFDictionary)!
let color=CGColorSpace(name:CGColorSpace.sRGB)!
let context=CIContext(options:[.workingColorSpace:CGColorSpace(name:CGColorSpace.linearSRGB)!, .outputColorSpace:color, .cacheIntermediates:false])
let ci=CIImage(cgImage:decoded,options:[.colorSpace:color])
let output=context.createCGImage(ci,from:ci.extent,format:.RGBA8,colorSpace:color)!
let url=root.appendingPathComponent("performance-20261005/apple-decode-reference.png")
let destination=CGImageDestinationCreateWithURL(url as CFURL,UTType.png.identifier as CFString,1,nil)!
CGImageDestinationAddImage(destination,output,nil)
assert(CGImageDestinationFinalize(destination))
