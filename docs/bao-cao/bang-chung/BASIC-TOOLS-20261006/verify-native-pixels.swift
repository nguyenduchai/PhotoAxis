import Foundation
import ImageIO
import CoreGraphics
let dir=URL(fileURLWithPath:CommandLine.arguments[1])
func read(_ name:String) throws -> ([UInt8],[String:Any]) {
 let src=CGImageSourceCreateWithURL(dir.appendingPathComponent(name) as CFURL,nil)!
 let im=CGImageSourceCreateImageAtIndex(src,0,nil)!
 var bytes=[UInt8](repeating:0,count:im.width*im.height*4)
 bytes.withUnsafeMutableBytes { ptr in
  let context=CGContext(data:ptr.baseAddress,width:im.width,height:im.height,bitsPerComponent:8,bytesPerRow:im.width*4,space:CGColorSpace(name:CGColorSpace.sRGB)!,bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
  context.draw(im,in:CGRect(x:0,y:0,width:im.width,height:im.height))
 }
 return (bytes,CGImageSourceCopyPropertiesAtIndex(src,0,nil) as! [String:Any])
}
let (before,bp)=try read("levels-before-paint.png"), (after,ap)=try read("native-tools-print.png")
precondition(before.count==after.count)
var changed=0,outside=0,minX=640,maxX=0,minY=480,maxY=0
for y in 0..<480 { for x in 0..<640 {
 let o=(y*640+x)*4
 if before[o..<o+4] != after[o..<o+4] {
  changed += 1;minX=min(minX,x);maxX=max(maxX,x);minY=min(minY,y);maxY=max(maxY,y)
  if x<74 || x>174 || y<41 || y>129 { outside += 1 }
 }
} }
func same(_ x:Int,_ y:Int)->Bool { let o=(y*640+x)*4;return before[o..<o+4]==after[o..<o+4] }
let restoredCenter=same(124,85), retainedLeft = !same(85,85), retainedRight = !same(163,85)
let result:[String:Any] = ["decoder":"ImageIO + independent sRGB CGContext; file pixels only", "width":ap[kCGImagePropertyPixelWidth as String]!,"height":ap[kCGImagePropertyPixelHeight as String]!,"dpiWidth":ap[kCGImagePropertyDPIWidth as String]!,"dpiHeight":ap[kCGImagePropertyDPIHeight as String]!,"changedPixels":changed,"changedBounds":[minX,minY,maxX,maxY],"outsideSelectionChangedPixels":outside,"erasedCenterRestoredOriginalComposite":restoredCenter,"paintRemainsLeft":retainedLeft,"paintRemainsRight":retainedRight,"beforeMetadata":String(describing:bp),"pass":outside==0 && changed>0 && restoredCenter && retainedLeft && retainedRight]
print(String(data:try JSONSerialization.data(withJSONObject:result,options:[.prettyPrinted,.sortedKeys]),encoding:.utf8)!)
precondition(outside==0 && changed>0 && restoredCenter && retainedLeft && retainedRight)
