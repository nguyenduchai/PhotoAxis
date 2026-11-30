#!/usr/bin/env swift
// ViePhoto app icon (Liquid Glass style, 19/11/2026). Owned vector drawing only: no stock,
// fonts or bitmap assets. Two frosted "photo" cards (layers) float on a deep-blue squircle;
// the front card shows two peaks whose valley forms a V, and a warm sun.
//   swift scripts/generate-app-icon.swift out.iconset [preview.png]
//   iconutil -c icns out.iconset -o Sources/ViePhotoApp/Resources/ViePhoto.icns
import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

let args = CommandLine.arguments
guard args.count >= 2 else { fatalError("Usage: generate-app-icon.swift output.iconset [preview.png]") }
let root = URL(fileURLWithPath: args[1]); try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
let srgb = CGColorSpace(name: CGColorSpace.sRGB)!
func rgba(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> CGColor { CGColor(colorSpace: srgb, components: [r, g, b, a])! }
func hex(_ v: UInt32, _ a: CGFloat = 1) -> CGColor { rgba(CGFloat((v >> 16) & 255) / 255, CGFloat((v >> 8) & 255) / 255, CGFloat(v & 255) / 255, a) }

/// Continuous-corner squircle (superellipse corners) like the macOS icon template.
func squircle(_ rect: CGRect, radius: CGFloat) -> CGPath {
    let path = CGMutablePath(), r = radius, k: CGFloat = 0.5523 * 1.28 // longer handles = continuous curvature
    let (minX, minY, maxX, maxY) = (rect.minX, rect.minY, rect.maxX, rect.maxY)
    path.move(to: CGPoint(x: minX + r, y: minY))
    path.addLine(to: CGPoint(x: maxX - r, y: minY))
    path.addCurve(to: CGPoint(x: maxX, y: minY + r), control1: CGPoint(x: maxX - r + r * k, y: minY), control2: CGPoint(x: maxX, y: minY + r - r * k))
    path.addLine(to: CGPoint(x: maxX, y: maxY - r))
    path.addCurve(to: CGPoint(x: maxX - r, y: maxY), control1: CGPoint(x: maxX, y: maxY - r + r * k), control2: CGPoint(x: maxX - r + r * k, y: maxY))
    path.addLine(to: CGPoint(x: minX + r, y: maxY))
    path.addCurve(to: CGPoint(x: minX, y: maxY - r), control1: CGPoint(x: minX + r - r * k, y: maxY), control2: CGPoint(x: minX, y: maxY - r + r * k))
    path.addLine(to: CGPoint(x: minX, y: minY + r))
    path.addCurve(to: CGPoint(x: minX + r, y: minY), control1: CGPoint(x: minX, y: minY + r - r * k), control2: CGPoint(x: minX + r - r * k, y: minY))
    path.closeSubpath(); return path
}
func card(center: CGPoint, size: CGSize, radius: CGFloat, angle: CGFloat) -> CGPath {
    var t = CGAffineTransform(translationX: center.x, y: center.y).rotated(by: angle * .pi / 180)
    return CGPath(roundedRect: CGRect(x: -size.width / 2, y: -size.height / 2, width: size.width, height: size.height), cornerWidth: radius, cornerHeight: radius, transform: &t)
}

func draw(_ c: CGContext) {
    // CoreGraphics: origin bottom-left; 1024 canvas, 824 body as in the macOS grid.
    let body = CGRect(x: 100, y: 100, width: 824, height: 824), bodyPath = squircle(body, radius: 186)
    // Ground shadow under the body.
    c.saveGState(); c.setShadow(offset: CGSize(width: 0, height: -12), blur: 28, color: rgba(0, 0, 0, 0.32))
    c.addPath(bodyPath); c.setFillColor(hex(0x1A3E9A)); c.fillPath(); c.restoreGState()

    c.saveGState(); c.addPath(bodyPath); c.clip()
    // Sky: deep blue to azure, with a soft light from the upper left.
    let sky = CGGradient(colorsSpace: srgb, colors: [hex(0x5AA2FF), hex(0x2F64E8), hex(0x16307E)] as CFArray, locations: [0, 0.48, 1])!
    c.drawLinearGradient(sky, start: CGPoint(x: 300, y: 924), end: CGPoint(x: 724, y: 100), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
    let glow = CGGradient(colorsSpace: srgb, colors: [rgba(1, 1, 1, 0.28), rgba(1, 1, 1, 0)] as CFArray, locations: [0, 1])!
    c.drawRadialGradient(glow, startCenter: CGPoint(x: 280, y: 840), startRadius: 0, endCenter: CGPoint(x: 280, y: 840), endRadius: 520, options: [])

    // Back card (a layer underneath), tilted left.
    let back = card(center: CGPoint(x: 470, y: 560), size: CGSize(width: 470, height: 360), radius: 54, angle: -11)
    c.saveGState(); c.setShadow(offset: CGSize(width: 0, height: -10), blur: 30, color: rgba(0.02, 0.06, 0.2, 0.30))
    c.addPath(back); c.setFillColor(rgba(1, 1, 1, 0.16)); c.fillPath(); c.restoreGState()
    c.addPath(back); c.setStrokeColor(rgba(1, 1, 1, 0.42)); c.setLineWidth(5); c.strokePath()

    // Front card: frosted glass with a bright upper rim.
    let frontCenter = CGPoint(x: 548, y: 470), front = card(center: frontCenter, size: CGSize(width: 560, height: 430), radius: 62, angle: 6)
    c.saveGState(); c.setShadow(offset: CGSize(width: 0, height: -18), blur: 40, color: rgba(0.02, 0.05, 0.18, 0.40))
    c.addPath(front); c.setFillColor(rgba(1, 1, 1, 0.22)); c.fillPath(); c.restoreGState()
    c.saveGState(); c.addPath(front); c.clip()
    let frost = CGGradient(colorsSpace: srgb, colors: [rgba(1, 1, 1, 0.34), rgba(1, 1, 1, 0.10)] as CFArray, locations: [0, 1])!
    c.drawLinearGradient(frost, start: CGPoint(x: 420, y: 700), end: CGPoint(x: 680, y: 250), options: [])
    // Scene inside the card, in the card's own rotated frame.
    c.translateBy(x: frontCenter.x, y: frontCenter.y); c.rotate(by: 6 * .pi / 180)
    c.setFillColor(hex(0xFFC94D)); c.fillEllipse(in: CGRect(x: 120, y: 70, width: 92, height: 92))
    c.setFillColor(rgba(1, 0.86, 0.45, 0.35)); c.fillEllipse(in: CGRect(x: 104, y: 54, width: 124, height: 124))
    // Two peaks; the valley between them is the V of ViePhoto.
    let peaks = CGMutablePath()
    peaks.move(to: CGPoint(x: -300, y: -230)); peaks.addLine(to: CGPoint(x: -300, y: -150))
    peaks.addLine(to: CGPoint(x: -130, y: 60)); peaks.addLine(to: CGPoint(x: 0, y: -110))
    peaks.addLine(to: CGPoint(x: 150, y: 100)); peaks.addLine(to: CGPoint(x: 300, y: -90)); peaks.addLine(to: CGPoint(x: 300, y: -230)); peaks.closeSubpath()
    let snow = CGGradient(colorsSpace: srgb, colors: [rgba(1, 1, 1, 0.96), rgba(0.86, 0.92, 1, 0.80)] as CFArray, locations: [0, 1])!
    c.saveGState(); c.addPath(peaks); c.clip(); c.drawLinearGradient(snow, start: CGPoint(x: 0, y: 110), end: CGPoint(x: 0, y: -230), options: []); c.restoreGState()
    c.restoreGState()
    // Rim light: bright along the top edge of the front card, fading downwards.
    c.saveGState(); c.addPath(front); c.setLineWidth(6); c.replacePathWithStrokedPath(); c.clip()
    let rim = CGGradient(colorsSpace: srgb, colors: [rgba(1, 1, 1, 0.95), rgba(1, 1, 1, 0.25)] as CFArray, locations: [0, 1])!
    c.drawLinearGradient(rim, start: CGPoint(x: 500, y: 700), end: CGPoint(x: 600, y: 240), options: []); c.restoreGState()

    // Glass sheen across the top of the body and a thin inner rim.
    let sheen = CGGradient(colorsSpace: srgb, colors: [rgba(1, 1, 1, 0.22), rgba(1, 1, 1, 0)] as CFArray, locations: [0, 1])!
    c.drawLinearGradient(sheen, start: CGPoint(x: 512, y: 924), end: CGPoint(x: 512, y: 640), options: [])
    c.restoreGState()
    c.saveGState(); c.addPath(bodyPath); c.setLineWidth(5); c.replacePathWithStrokedPath(); c.clip()
    let edge = CGGradient(colorsSpace: srgb, colors: [rgba(1, 1, 1, 0.55), rgba(1, 1, 1, 0.06)] as CFArray, locations: [0, 1])!
    c.drawLinearGradient(edge, start: CGPoint(x: 512, y: 924), end: CGPoint(x: 512, y: 100), options: []); c.restoreGState()
}

func render(_ pixels: Int) -> CGImage {
    let c = CGContext(data: nil, width: pixels, height: pixels, bitsPerComponent: 8, bytesPerRow: pixels * 4, space: srgb, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.interpolationQuality = .high; c.setShouldAntialias(true)
    c.scaleBy(x: CGFloat(pixels) / 1024, y: CGFloat(pixels) / 1024); draw(c)
    return c.makeImage()!
}
func write(_ image: CGImage, to url: URL) {
    let destination = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(destination, image, nil)
    guard CGImageDestinationFinalize(destination) else { fatalError("PNG encoding failed") }
}
for points in [16, 32, 128, 256, 512] { for scale in [1, 2] {
    write(render(points * scale), to: root.appendingPathComponent("icon_\(points)x\(points)" + (scale == 2 ? "@2x" : "") + ".png"))
} }
if args.count >= 3 { write(render(1024), to: URL(fileURLWithPath: args[2])) }
print("Generated ViePhoto iconset")
