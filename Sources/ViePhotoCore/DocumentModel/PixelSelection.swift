import Foundation

/// Bounded, flat constructive selection. Persisted only with a stroke, not as UI state.
public struct PixelSelection: Codable, Equatable, Sendable {
    public enum Kind: String, Codable, Sendable { case rectangle, ellipse, polygon }
    public enum Operation: String, Codable, CaseIterable, Sendable { case replace, add, subtract }
    public struct Region: Codable, Equatable, Sendable {
        public var kind: Kind
        public var x, y, width, height: Double
        public var points: [Point2D]
        public var subtract: Bool
        public init(kind: Kind, x: Double, y: Double, width: Double, height: Double, points: [Point2D] = [], subtract: Bool = false) {
            self.kind=kind; self.x=x; self.y=y; self.width=width; self.height=height; self.points=points; self.subtract=subtract
        }
        public func contains(_ p: Point2D) -> Bool {
            guard p.x >= x, p.y >= y, p.x <= x+width, p.y <= y+height else { return false }
            if kind == .rectangle { return true }
            if kind == .ellipse { return pow((p.x-x-width/2)/(width/2),2)+pow((p.y-y-height/2)/(height/2),2) <= 1 }
            guard points.count >= 3 else { return false }
            var inside=false
            for i in points.indices {
                let a=points[i],b=points[(i+1)%points.count]
                if (a.y>p.y) != (b.y>p.y), p.x < (b.x-a.x)*(p.y-a.y)/(b.y-a.y)+a.x { inside.toggle() }
            }
            return inside
        }
        public func outline() -> [Point2D] {
            if kind == .polygon { return points }
            if kind == .rectangle { return [.init(x:x,y:y),.init(x:x+width,y:y),.init(x:x+width,y:y+height),.init(x:x,y:y+height)] }
            return (0..<64).map { let a=Double($0)*2*Double.pi/64; return .init(x:x+width/2+cos(a)*width/2,y:y+height/2+sin(a)*height/2) }
        }
    }
    public var kind: Kind
    public var x, y, width, height: Double
    public var points: [Point2D] = []
    public var regions: [Region] = []
    public var inverted = false
    public var feather = 0.0
    /// When captured by a layer mask, maps mask-local pixels to selection canvas pixels.
    public var mapping: [Double]?
    public init(kind: Kind, x: Double, y: Double, width: Double, height: Double) {
        self.kind=kind;self.x=x;self.y=y;self.width=width;self.height=height
    }
    private enum CodingKeys: String,CodingKey { case kind,x,y,width,height,points,regions,inverted,feather,mapping }
    public init(from decoder: Decoder) throws {
        let c=try decoder.container(keyedBy:CodingKeys.self)
        kind=try c.decode(Kind.self,forKey:.kind);x=try c.decode(Double.self,forKey:.x);y=try c.decode(Double.self,forKey:.y)
        width=try c.decode(Double.self,forKey:.width);height=try c.decode(Double.self,forKey:.height)
        points=try c.decodeIfPresent([Point2D].self,forKey:.points) ?? [];regions=try c.decodeIfPresent([Region].self,forKey:.regions) ?? []
        inverted=try c.decodeIfPresent(Bool.self,forKey:.inverted) ?? false;feather=try c.decodeIfPresent(Double.self,forKey:.feather) ?? 0
        mapping=try c.decodeIfPresent([Double].self,forKey:.mapping)
    }
    public var allRegions: [Region] { [Region(kind:kind,x:x,y:y,width:width,height:height,points:points)]+regions }
    public var metadataBytes: Int { 192+points.count*16+regions.reduce(0) { $0+96+$1.points.count*16 } }
    public var isExtended: Bool { kind == .polygon || !regions.isEmpty || inverted || feather != 0 || mapping != nil }
    public static func polygon(_ points: [Point2D]) throws -> Self {
        guard (3...256).contains(points.count), points.allSatisfy({ $0.x.isFinite && $0.y.isFinite }) else { throw DocumentError.invalidValue }
        let x=points.map(\.x).min()!,y=points.map(\.y).min()!,right=points.map(\.x).max()!,bottom=points.map(\.y).max()!
        var s=Self(kind:.polygon,x:x,y:y,width:right-x,height:bottom-y);s.points=points;return s
    }
    public func validate(in size: CanvasSize) throws {
        guard regions.count <= 31, allRegions.reduce(0, { $0+$1.points.count }) <= 1024, feather.isFinite, (0...50).contains(feather) else { throw DocumentError.resourceLimit }
        if let mapping { _=try ProjectiveTransform(mapping) }
        for r in allRegions {
            guard [r.x,r.y,r.width,r.height].allSatisfy({$0.isFinite}), r.x >= 0,r.y >= 0,r.width >= 1,r.height >= 1,
                  r.x+r.width <= 8000+1e-8,r.y+r.height <= 8000+1e-8 else { throw DocumentError.invalidValue }
            if mapping == nil { guard r.x+r.width <= Double(size.width)+1e-8,r.y+r.height <= Double(size.height)+1e-8 else { throw DocumentError.invalidValue } }
            if r.kind == .polygon {
                guard (3...256).contains(r.points.count),r.points.allSatisfy({ $0.x.isFinite && $0.y.isFinite && $0.x >= r.x && $0.x <= r.x+r.width && $0.y >= r.y && $0.y <= r.y+r.height }) else { throw DocumentError.invalidValue }
                let area=zip(r.points,r.points.dropFirst()+[r.points[0]]).reduce(0.0) { $0+$1.0.x*$1.1.y-$1.1.x*$1.0.y }
                guard abs(area) >= 1 else { throw DocumentError.invalidValue }
            } else { guard r.points.isEmpty else { throw DocumentError.invalidValue } }
        }
    }
    public func contains(_ point: Point2D) -> Bool {
        let p=mapping.flatMap { try? ProjectiveTransform($0).applying(to:point) } ?? point
        var included=allRegions[0].contains(p)
        for r in regions { if r.contains(p) { included = !r.subtract } }
        return inverted ? !included:included
    }
    public mutating func combine(_ other: Self, operation: Operation) throws {
        if operation == .replace { self=other;return }
        guard other.regions.isEmpty, !other.inverted, other.mapping == nil, mapping == nil else { throw DocumentError.invalidValue }
        var r=other.allRegions[0];r.subtract = (operation == .subtract) != inverted
        guard regions.count < 31, allRegions.reduce(0,{$0+$1.points.count})+r.points.count <= 1024 else { throw DocumentError.resourceLimit }
        regions.append(r)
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
