import Foundation

/// Ephemeral selection becomes a permanent per-stroke clip when painting.
public struct PixelSelection: Codable, Equatable, Sendable {
    public enum Kind: String, Codable, Sendable { case rectangle, ellipse }
    public var kind: Kind
    public var x, y, width, height: Double
    public init(kind: Kind, x: Double, y: Double, width: Double, height: Double) {
        self.kind = kind; self.x = x; self.y = y; self.width = width; self.height = height
    }
    public func validate(in size: CanvasSize) throws {
        guard [x,y,width,height].allSatisfy({ $0.isFinite }), x >= 0, y >= 0, width >= 1, height >= 1,
              x+width <= Double(size.width)+1e-8, y+height <= Double(size.height)+1e-8 else { throw DocumentError.invalidValue }
    }
    public func contains(_ point: Point2D) -> Bool {
        let dx = (point.x-x)/width, dy = (point.y-y)/height
        guard (0...1).contains(dx), (0...1).contains(dy) else { return false }
        return kind == .rectangle || pow((dx-0.5)*2,2)+pow((dy-0.5)*2,2) <= 1
    }
}

/// Canvas-space snapping uses a tolerance supplied in document pixels by the UI.
public struct GuideSnap: Equatable, Sendable {
    public var dx, dy: Double
    public var vertical, horizontal: Double?
    public static func translation(bounds: LayerBounds, canvas: CanvasSize, dx: Double, dy: Double, tolerance: Double) -> Self {
        func axis(_ moving: [Double], _ targets: [Double]) -> (Double, Double?) {
            var best = tolerance, correction = 0.0, guide: Double?
            for a in moving { for b in targets where abs(b-a) <= best {
                best = abs(b-a); correction = b-a; guide = b
            } }
            return (correction,guide)
        }
        let x = axis([bounds.x+dx,bounds.center.x+dx,bounds.x+bounds.width+dx],[0,Double(canvas.width)/2,Double(canvas.width)])
        let y = axis([bounds.y+dy,bounds.center.y+dy,bounds.y+bounds.height+dy],[0,Double(canvas.height)/2,Double(canvas.height)])
        return Self(dx:dx+x.0,dy:dy+y.0,vertical:x.1,horizontal:y.1)
    }
}
