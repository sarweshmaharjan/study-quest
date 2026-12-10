import SwiftUI
import UIKit

/// Each quest line has its own castle on its own island biome. The plan's `castle` field picks it
/// (content is data); unknown lines get a stable style from their id.
enum CastleStyle: String, CaseIterable {
    case fortress      // stone curtain walls, round towers, slate cones (grassland)
    case royal         // white round tower with an orange cone roof, lagoon and palms (beach)
    case crystal       // glass spire with a glowing orb, crystal shards (arcane rock)
    case palace        // white palace, golden onion domes, minarets, pool (garden)
    case treasury      // marble temple with columns, golden roof, coin stacks (desert)
    case observatory   // observatory dome with telescope, snowy pines (snow)
    case harbor        // sea fort with pyramid roofs, quay, boats (grass + harbour)
    case citadel       // cathedral with a tall spire and apse (garden)
    case nexus         // neon tech tower with a hologram ring, antenna and drones (circuit-board island)
    case mint          // gold-domed vault with a round vault door, counting tower, coin stacks, money tree (garden)

    static func of(_ goal: GoalPlan) -> CastleStyle {
        if let s = goal.castle, let style = CastleStyle(rawValue: s) { return style }
        let sum = goal.id.unicodeScalars.reduce(0) { $0 + Int($1.value) }
        return allCases[sum % allCases.count]
    }
}

// MARK: - Rendered image cache

/// Islands are drawn ONCE with Core Graphics into an image and cached. Scrolling then only moves
/// bitmaps, which is what keeps lists smooth. Progress is bucketed to 10% steps.
enum IslandArt {
    private static let cache: NSCache<NSString, UIImage> = {
        let c = NSCache<NSString, UIImage>()
        c.countLimit = 300
        return c
    }()

    static let aspect: CGFloat = 1.15

    static func image(style: CastleStyle, progress: Double, captured: Bool, color: Color, width: CGFloat) -> UIImage {
        let tint = RGBA(color)
        let bucket = captured ? 10 : Int((min(max(progress, 0), 1) * 10).rounded())
        let key = "\(style.rawValue)|\(bucket)|\(captured ? 1 : 0)|\(tint.key)|\(Int(width.rounded()))" as NSString
        if let hit = cache.object(forKey: key) { return hit }
        let size = CGSize(width: width, height: width * aspect)
        let format = UIGraphicsImageRendererFormat.preferred()
        format.opaque = false
        let img = UIGraphicsImageRenderer(size: size, format: format).image { ctx in
            IslandRenderer.draw(ctx.cgContext, size: size, style: style, fill: Double(bucket) / 10, captured: captured, color: tint)
        }
        cache.setObject(img, forKey: key)
        return img
    }
}

/// The island's top outline in the image's own coordinates. Shared by the renderer and the live
/// attack ring so both line up.
struct IslandTopShape: Shape {
    func path(in rect: CGRect) -> Path {
        let geo = IsoGeometry(size: rect.size)
        var p = Path()
        p.addLines(IsoGeometry.outline.map { geo.at($0.0, $0.1) })
        p.closeSubpath()
        return p
    }
}

// MARK: - Colour

struct RGBA {
    var r, g, b, a: CGFloat

    init(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) {
        self.r = r; self.g = g; self.b = b; self.a = a
    }

    init(_ color: Color) {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        UIColor(color).getRed(&r, green: &g, blue: &b, alpha: &a)
        self.init(r, g, b, a)
    }

    var cg: CGColor { CGColor(srgbRed: r, green: g, blue: b, alpha: a) }
    var key: String { "\(Int(r * 255)),\(Int(g * 255)),\(Int(b * 255))" }

    func blend(_ t: RGBA, _ k: CGFloat) -> RGBA {
        RGBA(r + (t.r - r) * k, g + (t.g - g) * k, b + (t.b - b) * k, a)
    }

    func shade(_ k: CGFloat) -> RGBA {
        RGBA(min(max(r * k, 0), 1), min(max(g * k, 0), 1), min(max(b * k, 0), 1), a)
    }

    func alpha(_ v: CGFloat) -> RGBA { RGBA(r, g, b, v) }
}

/// A material for iso solids: lit top, left face, darker right face.
struct IsoMaterial {
    let top: RGBA, left: RGBA, right: RGBA

    init(top: RGBA, left: RGBA, right: RGBA) {
        self.top = top; self.left = left; self.right = right
    }

    init(_ c: RGBA) {
        self.init(top: c.shade(1.12), left: c, right: c.shade(0.74))
    }

    static let stone = IsoMaterial(RGBA(0.70, 0.70, 0.75))
    static let sandstone = IsoMaterial(RGBA(0.66, 0.45, 0.37))
    static let plaster = IsoMaterial(RGBA(0.90, 0.88, 0.84))
    static let marble = IsoMaterial(RGBA(0.88, 0.88, 0.92))
    static let gold = IsoMaterial(RGBA(0.98, 0.76, 0.22))
    static let slate = IsoMaterial(RGBA(0.33, 0.37, 0.56))
    static let roofOrange = IsoMaterial(RGBA(0.93, 0.47, 0.20))
    static let roofRed = IsoMaterial(RGBA(0.70, 0.22, 0.20))
    static let wood = IsoMaterial(RGBA(0.55, 0.36, 0.22))
    static let hedge = IsoMaterial(RGBA(0.20, 0.55, 0.28))
    static let snowDome = IsoMaterial(RGBA(0.90, 0.93, 0.98))
    static let metal = IsoMaterial(RGBA(0.30, 0.32, 0.42))
    static let metalLight = IsoMaterial(RGBA(0.55, 0.58, 0.68))
    static let solar = IsoMaterial(top: RGBA(0.15, 0.25, 0.55), left: RGBA(0.12, 0.18, 0.40), right: RGBA(0.08, 0.12, 0.30))
    static let glass = IsoMaterial(top: RGBA(0.78, 0.97, 1.0, 0.9), left: RGBA(0.30, 0.72, 0.95, 0.78), right: RGBA(0.12, 0.42, 0.78, 0.85))
}

private enum Pal {
    static let dark = RGBA(0.10, 0.08, 0.16)
    static let lit = RGBA(1.0, 0.80, 0.40)
    static let water = RGBA(0.20, 0.62, 0.92)
    static let waterDeep = RGBA(0.10, 0.42, 0.75)
    static let white = RGBA(1, 1, 1)
}

struct Biome {
    let top: RGBA, soil: RGBA, rock: RGBA, rim: RGBA?, band: RGBA, speck: RGBA

    static let grass = Biome(top: RGBA(0.36, 0.70, 0.34), soil: RGBA(0.55, 0.38, 0.24), rock: RGBA(0.33, 0.25, 0.20), rim: nil,
                             band: RGBA(0.30, 0.62, 0.30), speck: RGBA(0.28, 0.58, 0.28))
    static let lush = Biome(top: RGBA(0.40, 0.76, 0.38), soil: RGBA(0.55, 0.38, 0.24), rock: RGBA(0.33, 0.25, 0.20), rim: nil,
                            band: RGBA(0.34, 0.66, 0.32), speck: RGBA(0.50, 0.82, 0.45))
    static let beach = Biome(top: RGBA(0.48, 0.72, 0.36), soil: RGBA(0.80, 0.66, 0.46), rock: RGBA(0.50, 0.42, 0.36), rim: RGBA(0.95, 0.85, 0.62),
                             band: RGBA(0.95, 0.85, 0.62), speck: RGBA(0.88, 0.78, 0.55))
    static let desert = Biome(top: RGBA(0.93, 0.80, 0.52), soil: RGBA(0.82, 0.60, 0.38), rock: RGBA(0.60, 0.42, 0.30), rim: nil,
                              band: RGBA(0.90, 0.75, 0.48), speck: RGBA(0.85, 0.70, 0.45))
    static let snow = Biome(top: RGBA(0.92, 0.95, 1.0), soil: RGBA(0.48, 0.52, 0.62), rock: RGBA(0.32, 0.35, 0.45), rim: nil,
                            band: RGBA(0.95, 0.97, 1.0), speck: RGBA(0.80, 0.86, 0.95))
    static let circuit = Biome(top: RGBA(0.15, 0.17, 0.27), soil: RGBA(0.32, 0.34, 0.44), rock: RGBA(0.16, 0.17, 0.25), rim: nil,
                               band: RGBA(0.22, 0.26, 0.42), speck: RGBA(0.35, 0.55, 1.0))
    static let arcane = Biome(top: RGBA(0.24, 0.22, 0.40), soil: RGBA(0.30, 0.24, 0.42), rock: RGBA(0.18, 0.14, 0.28), rim: nil,
                              band: RGBA(0.34, 0.30, 0.56), speck: RGBA(0.45, 0.85, 1.0))
}

// MARK: - Geometry

struct IsoGeometry {
    let W, H, cx, a, b, y0, t, depth, k: CGFloat

    /// Island top outline in (u, v) iso coordinates: a diamond with clipped corners.
    static let outline: [(CGFloat, CGFloat)] = [(1, -0.62), (1, 0.62), (0.62, 1), (-0.62, 1), (-1, 0.62), (-1, -0.62), (-0.62, -1), (0.62, -1)]

    init(size: CGSize) {
        W = size.width; H = size.height
        cx = W / 2; a = W * 0.46; b = a * 0.5; y0 = H * 0.66; t = H * 0.075; depth = H * 0.17; k = a / 2
    }

    /// Screen point of iso ground (u, v), lifted by h pixels.
    func at(_ u: CGFloat, _ v: CGFloat, _ h: CGFloat = 0) -> CGPoint {
        CGPoint(x: cx + (u - v) * a / 2, y: y0 + (u + v) * b / 2 - h)
    }
}

// MARK: - Painter

/// Small Core Graphics painter for iso art. When `tint` is set (the captured pass), every
/// castle colour is mixed with the line colour and windows light up.
final class IsoPainter {
    let cg: CGContext
    let geo: IsoGeometry
    var tint: RGBA? = nil
    private let lineScale: CGFloat

    init(_ cg: CGContext, size: CGSize) {
        self.cg = cg
        self.geo = IsoGeometry(size: size)
        self.lineScale = size.width / 200
    }

    var W: CGFloat { geo.W }
    var H: CGFloat { geo.H }

    func at(_ u: CGFloat, _ v: CGFloat, _ h: CGFloat = 0) -> CGPoint { geo.at(u, v, h) }
    func hh(_ f: CGFloat) -> CGFloat { geo.H * f }
    func rr(_ ru: CGFloat) -> CGFloat { ru * geo.k * 1.414 }
    func lw(_ w: CGFloat) -> CGFloat { max(0.4, w * lineScale) }

    func col(_ c: RGBA) -> RGBA {
        guard let t = tint else { return c }
        return c.blend(t, 0.55)
    }

    var window: RGBA { tint == nil ? Pal.dark : Pal.lit }

    // Raw drawing ---------------------------------------------------------------

    private func path(_ pts: [CGPoint]) -> CGPath {
        let p = CGMutablePath()
        p.addLines(between: pts)
        p.closeSubpath()
        return p
    }

    func poly(_ pts: [CGPoint], _ c: RGBA, edge: Bool = true, raw: Bool = false) {
        guard pts.count > 2 else { return }
        cg.addPath(path(pts))
        cg.setFillColor((raw ? c : col(c)).cg)
        if edge {
            cg.setStrokeColor(RGBA(0, 0, 0, 0.28).cg)
            cg.setLineWidth(lw(0.6))
            cg.setLineJoin(.round)
            cg.drawPath(using: .fillStroke)
        } else {
            cg.fillPath()
        }
    }

    func grad(_ pts: [CGPoint], _ c1: RGBA, _ p1: CGPoint, _ c2: RGBA, _ p2: CGPoint, edge: Bool = true, raw: Bool = false) {
        let p = path(pts)
        let a = raw ? c1 : col(c1), b = raw ? c2 : col(c2)
        guard let g = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: [a.cg, b.cg] as CFArray, locations: [0, 1]) else { return }
        cg.saveGState()
        cg.addPath(p)
        cg.clip()
        cg.drawLinearGradient(g, start: p1, end: p2, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        cg.restoreGState()
        if edge {
            cg.addPath(p)
            cg.setStrokeColor(RGBA(0, 0, 0, 0.28).cg)
            cg.setLineWidth(lw(0.6))
            cg.strokePath()
        }
    }

    func line(_ p: CGPoint, _ q: CGPoint, _ c: RGBA, _ w: CGFloat = 1, raw: Bool = false) {
        cg.move(to: p)
        cg.addLine(to: q)
        cg.setStrokeColor((raw ? c : col(c)).cg)
        cg.setLineWidth(lw(w))
        cg.setLineCap(.round)
        cg.strokePath()
    }

    func ell(_ cx: CGFloat, _ cy: CGFloat, _ rx: CGFloat, _ ry: CGFloat, _ a0: CGFloat, _ a1: CGFloat, _ n: Int = 18) -> [CGPoint] {
        (0...n).map { i in
            let a = a0 + (a1 - a0) * CGFloat(i) / CGFloat(n)
            return CGPoint(x: cx + rx * cos(a), y: cy + ry * sin(a))
        }
    }

    func oval(_ cx: CGFloat, _ cy: CGFloat, _ rx: CGFloat, _ ry: CGFloat, _ c: RGBA, raw: Bool = false) {
        poly(ell(cx, cy, rx, ry, 0, 2 * .pi, 28), c, edge: false, raw: raw)
    }

    // Iso solids ------------------------------------------------------------------

    func box(_ u0: CGFloat, _ v0: CGFloat, _ u1: CGFloat, _ v1: CGFloat, _ h: CGFloat, _ m: IsoMaterial, lift: CGFloat = 0, top: Bool = true) {
        let l0 = at(u0, v1, lift), f0 = at(u1, v1, lift), r0 = at(u1, v0, lift)
        let l1 = at(u0, v1, lift + h), f1 = at(u1, v1, lift + h), r1 = at(u1, v0, lift + h), b1 = at(u0, v0, lift + h)
        poly([l0, f0, f1, l1], m.left)
        poly([f0, r0, r1, f1], m.right)
        if top { poly([b1, r1, f1, l1], m.top) }
    }

    func merlonsBox(_ u0: CGFloat, _ v0: CGFloat, _ u1: CGFloat, _ v1: CGFloat, lift: CGFloat, _ m: IsoMaterial, _ n: Int = 4) {
        let w: CGFloat = 0.06
        for i in 0..<n {
            let u = u0 + (u1 - u0) * (CGFloat(i) + 0.5) / CGFloat(n)
            box(u - w, v1 - w * 1.4, u + w, v1, hh(0.03), m, lift: lift)
        }
        for i in 0..<n {
            let v = v0 + (v1 - v0) * (CGFloat(i) + 0.5) / CGFloat(n)
            box(u1 - w * 1.4, v - w, u1, v + w, hh(0.03), m, lift: lift)
        }
    }

    func cyl(_ u: CGFloat, _ v: CGFloat, _ ru: CGFloat, _ h: CGFloat, _ m: IsoMaterial, lift: CGFloat = 0, top: Bool = true) {
        let r = rr(ru), g = at(u, v, lift)
        let side = [CGPoint(x: g.x - r, y: g.y - h)] + ell(g.x, g.y, r, r / 2, .pi, 0) + [CGPoint(x: g.x + r, y: g.y - h)]
        grad(side, m.left.shade(1.08), CGPoint(x: g.x - r, y: g.y), m.right, CGPoint(x: g.x + r, y: g.y))
        if top { poly(ell(g.x, g.y - h, r, r / 2, 0, 2 * .pi, 28), m.top) }
    }

    func merlonsCyl(_ u: CGFloat, _ v: CGFloat, _ ru: CGFloat, lift: CGFloat, _ m: IsoMaterial, _ n: Int = 7) {
        let r = rr(ru), g = at(u, v, lift)
        for i in 0..<n {
            let th = CGFloat.pi * (CGFloat(i) + 0.5) / CGFloat(n)
            let px = g.x + r * 0.92 * cos(th), py = g.y + r * 0.46 * sin(th)
            let w = r * 0.16, h = hh(0.028)
            poly([CGPoint(x: px - w, y: py - h), CGPoint(x: px + w, y: py - h), CGPoint(x: px + w, y: py), CGPoint(x: px - w, y: py)], m.left)
            poly([CGPoint(x: px - w, y: py - h - w * 0.4), CGPoint(x: px + w, y: py - h - w * 0.4), CGPoint(x: px + w, y: py - h), CGPoint(x: px - w, y: py - h)], m.top)
        }
    }

    @discardableResult
    func cone(_ u: CGFloat, _ v: CGFloat, _ ru: CGFloat, _ h: CGFloat, _ m: IsoMaterial, lift: CGFloat) -> CGPoint {
        let r = rr(ru), g = at(u, v, lift)
        let apex = CGPoint(x: g.x, y: g.y - h)
        let pts = [CGPoint(x: g.x - r, y: g.y), apex, CGPoint(x: g.x + r, y: g.y)] + ell(g.x, g.y, r, r / 2, 0, .pi)
        grad(pts, m.left.shade(1.15), CGPoint(x: g.x - r, y: g.y), m.right, CGPoint(x: g.x + r, y: g.y))
        line(apex, CGPoint(x: g.x - r * 0.15, y: g.y + r * 0.48), RGBA(1, 1, 1, 0.18), 1.2)
        return apex
    }

    @discardableResult
    func dome(_ u: CGFloat, _ v: CGFloat, _ ru: CGFloat, _ m: IsoMaterial, lift: CGFloat, onion: Bool = false) -> CGPoint {
        let r = rr(ru), g = at(u, v, lift)
        var pts: [CGPoint]
        let top: CGPoint
        if onion {
            top = CGPoint(x: g.x, y: g.y - r * 1.9)
            var left = [CGPoint(x: g.x - r, y: g.y)]
            for i in 1...12 {
                let t = CGFloat(i) / 12
                let bulge = sin(CGFloat.pi * t * 0.9 + 0.25)
                left.append(CGPoint(x: g.x - r * bulge * (1 - t * 0.85), y: g.y - r * 1.9 * t))
            }
            let right = left.dropFirst().reversed().map { CGPoint(x: 2 * g.x - $0.x, y: $0.y) }
            pts = left + [top] + right + [CGPoint(x: g.x + r, y: g.y)] + ell(g.x, g.y, r, r / 2, 0, .pi)
        } else {
            top = CGPoint(x: g.x, y: g.y - r * 0.95)
            pts = ell(g.x, g.y, r, r * 0.95, .pi, 2 * .pi) + ell(g.x, g.y, r, r / 2, 0, .pi)
        }
        grad(pts, m.left.shade(1.2), CGPoint(x: g.x - r, y: g.y - r), m.right, CGPoint(x: g.x + r, y: g.y))
        return top
    }

    @discardableResult
    func pyramid(_ u0: CGFloat, _ v0: CGFloat, _ u1: CGFloat, _ v1: CGFloat, _ h: CGFloat, _ m: IsoMaterial, lift: CGFloat) -> CGPoint {
        let apex = at((u0 + u1) / 2, (v0 + v1) / 2, lift + h)
        let l = at(u0, v1, lift), f = at(u1, v1, lift), r = at(u1, v0, lift)
        poly([l, f, apex], m.left)
        poly([f, r, apex], m.right)
        return apex
    }

    /// Pitched roof. alongU: ridge along u (front slope faces +v, gable end faces +u); else ridge along v.
    func gable(_ u0: CGFloat, _ v0: CGFloat, _ u1: CGFloat, _ v1: CGFloat, _ h: CGFloat, _ m: IsoMaterial, lift: CGFloat, alongU: Bool = true) {
        if alongU {
            let vm = (v0 + v1) / 2
            let r0 = at(u0, vm, lift + h), r1 = at(u1, vm, lift + h)
            poly([at(u0, v1, lift), at(u1, v1, lift), r1, r0], m.top)
            poly([at(u1, v1, lift), at(u1, v0, lift), r1], m.right)
        } else {
            let um = (u0 + u1) / 2
            let r0 = at(um, v0, lift + h), r1 = at(um, v1, lift + h)
            poly([at(u1, v0, lift), at(u1, v1, lift), r1, r0], m.right)
            poly([at(u0, v1, lift), at(u1, v1, lift), r1], m.left)
        }
    }

    /// Windows on a face that looks toward +v.
    func winLeft(_ u0: CGFloat, _ u1: CGFloat, v: CGFloat, lift: CGFloat, _ n: Int, h: CGFloat = 0.05) {
        for i in 0..<n {
            let u = u0 + (u1 - u0) * (CGFloat(i) + 0.5) / CGFloat(n), w = (u1 - u0) / CGFloat(n) * 0.22
            poly([at(u - w, v, lift), at(u + w, v, lift), at(u + w, v, lift + hh(h)), at(u - w, v, lift + hh(h))], window, edge: false, raw: true)
        }
    }

    /// Windows on a face that looks toward +u.
    func winRight(_ v0: CGFloat, _ v1: CGFloat, u: CGFloat, lift: CGFloat, _ n: Int, h: CGFloat = 0.05) {
        for i in 0..<n {
            let v = v0 + (v1 - v0) * (CGFloat(i) + 0.5) / CGFloat(n), w = (v1 - v0) / CGFloat(n) * 0.22
            poly([at(u, v - w, lift), at(u, v + w, lift), at(u, v + w, lift + hh(h)), at(u, v - w, lift + hh(h))], window, edge: false, raw: true)
        }
    }

    func winCyl(_ u: CGFloat, _ v: CGFloat, _ ru: CGFloat, lift: CGFloat, _ n: Int = 2, h: CGFloat = 0.05) {
        let r = rr(ru), g = at(u, v, lift)
        for i in 0..<n {
            let th = CGFloat.pi * (0.3 + 0.4 * (CGFloat(i) + 0.5) / CGFloat(n))
            let px = g.x + r * cos(th), py = g.y + r * 0.5 * sin(th), w = r * 0.12
            poly([CGPoint(x: px - w, y: py), CGPoint(x: px + w, y: py), CGPoint(x: px + w, y: py - hh(h)), CGPoint(x: px - w, y: py - hh(h))], window, edge: false, raw: true)
        }
    }

    /// Arched door or gate on a +v face.
    func arch(_ u0: CGFloat, _ u1: CGFloat, v: CGFloat, lift: CGFloat = 0, h: CGFloat, _ c: RGBA? = nil) {
        let um = (u0 + u1) / 2
        poly([at(u0, v, lift), at(u1, v, lift), at(u1, v, lift + hh(h)), at(um, v, lift + hh(h * 1.28)), at(u0, v, lift + hh(h))], c ?? window, raw: c == nil)
    }

    /// Pennant on a pole. White while enemy-held; the line colour once captured.
    func flag(_ base: CGPoint, height: CGFloat? = nil, big: Bool = false) {
        let h = height ?? hh(0.09)
        line(base, CGPoint(x: base.x, y: base.y - h), RGBA(0.95, 0.95, 0.95), 1.2, raw: true)
        let c = tint ?? RGBA(0.92, 0.92, 0.95)
        let l = W * (big ? 0.11 : 0.08)
        poly([CGPoint(x: base.x, y: base.y - h), CGPoint(x: base.x + l, y: base.y - h + l * 0.28), CGPoint(x: base.x, y: base.y - h + l * 0.55)], c, raw: true)
    }

    // Nature ---------------------------------------------------------------------------

    func pine(_ u: CGFloat, _ v: CGFloat, _ sc: CGFloat = 1, snow: Bool = false) {
        let g = at(u, v), w = W * 0.045 * sc, h = H * 0.07 * sc
        poly([CGPoint(x: g.x - w * 0.15, y: g.y), CGPoint(x: g.x + w * 0.15, y: g.y), CGPoint(x: g.x + w * 0.15, y: g.y - h * 0.25), CGPoint(x: g.x - w * 0.15, y: g.y - h * 0.25)],
             RGBA(0.4, 0.26, 0.16), edge: false, raw: true)
        for i in 0..<3 {
            let by = g.y - h * 0.2 - CGFloat(i) * h * 0.25, ww = w * (1 - CGFloat(i) * 0.22)
            poly([CGPoint(x: g.x - ww, y: by), CGPoint(x: g.x, y: by - h * 0.42), CGPoint(x: g.x, y: by)], RGBA(0.18, 0.55, 0.32), edge: false, raw: true)
            poly([CGPoint(x: g.x, y: by), CGPoint(x: g.x, y: by - h * 0.42), CGPoint(x: g.x + ww, y: by)], RGBA(0.10, 0.40, 0.25), edge: false, raw: true)
            if snow {
                poly([CGPoint(x: g.x - ww * 0.45, y: by - h * 0.23), CGPoint(x: g.x, y: by - h * 0.42), CGPoint(x: g.x + ww * 0.45, y: by - h * 0.23)],
                     RGBA(0.95, 0.97, 1), edge: false, raw: true)
            }
        }
    }

    func tree(_ u: CGFloat, _ v: CGFloat, _ sc: CGFloat = 1, _ c: RGBA = RGBA(0.22, 0.62, 0.30)) {
        let g = at(u, v), r = W * 0.045 * sc
        poly([CGPoint(x: g.x - r * 0.15, y: g.y), CGPoint(x: g.x + r * 0.15, y: g.y), CGPoint(x: g.x + r * 0.15, y: g.y - r * 1.2), CGPoint(x: g.x - r * 0.15, y: g.y - r * 1.2)],
             RGBA(0.42, 0.28, 0.16), edge: false, raw: true)
        oval(g.x, g.y - r * 1.6, r, r * 0.95, c.shade(0.8), raw: true)
        oval(g.x - r * 0.25, g.y - r * 1.8, r * 0.62, r * 0.55, c, raw: true)
    }

    func palm(_ u: CGFloat, _ v: CGFloat, _ sc: CGFloat = 1) {
        let g = at(u, v), h = H * 0.12 * sc
        let top = CGPoint(x: g.x + W * 0.025 * sc, y: g.y - h)
        cg.move(to: g)
        cg.addCurve(to: top, control1: CGPoint(x: g.x - W * 0.02 * sc, y: g.y - h * 0.5), control2: CGPoint(x: top.x, y: top.y + h * 0.2))
        cg.setStrokeColor(RGBA(0.55, 0.38, 0.22).cg)
        cg.setLineWidth(W * 0.014 * sc)
        cg.setLineCap(.round)
        cg.strokePath()
        for (i, deg) in [-160.0, -120, -60, -20, 20, 160].enumerated() {
            let a = CGFloat(deg) * .pi / 180, l = W * 0.075 * sc
            let tip = CGPoint(x: top.x + l * cos(a), y: top.y + l * sin(a) * 0.6 + l * 0.35)
            let mid = CGPoint(x: top.x + l * 0.5 * cos(a), y: top.y + l * 0.5 * sin(a) * 0.6 - l * 0.12)
            let nx = -sin(a) * l * 0.13, ny = cos(a) * l * 0.13
            poly([top, CGPoint(x: mid.x + nx, y: mid.y + ny), tip, CGPoint(x: mid.x - nx, y: mid.y - ny)],
                 i % 2 == 0 ? RGBA(0.20, 0.62, 0.28) : RGBA(0.12, 0.48, 0.22), edge: false, raw: true)
        }
    }

    func rock(_ u: CGFloat, _ v: CGFloat, _ sc: CGFloat = 1) {
        let g = at(u, v), w = W * 0.025 * sc
        poly([CGPoint(x: g.x - w, y: g.y), CGPoint(x: g.x - w * 0.6, y: g.y - w * 0.8), CGPoint(x: g.x + w * 0.4, y: g.y - w),
              CGPoint(x: g.x + w, y: g.y - w * 0.2), CGPoint(x: g.x + w * 0.6, y: g.y + w * 0.2)], RGBA(0.55, 0.55, 0.6), raw: true)
    }

    func crystal(_ u: CGFloat, _ v: CGFloat, _ sc: CGFloat = 1, _ c: RGBA = RGBA(0.70, 0.45, 1.0)) {
        let g = at(u, v), w = W * 0.022 * sc, h = H * 0.09 * sc
        poly([CGPoint(x: g.x - w, y: g.y), CGPoint(x: g.x - w, y: g.y - h * 0.7), CGPoint(x: g.x, y: g.y - h), CGPoint(x: g.x, y: g.y)], c.shade(1.15), raw: true)
        poly([CGPoint(x: g.x, y: g.y), CGPoint(x: g.x, y: g.y - h), CGPoint(x: g.x + w, y: g.y - h * 0.7), CGPoint(x: g.x + w, y: g.y)], c.shade(0.7), raw: true)
    }

    func boat(_ u: CGFloat, _ v: CGFloat, _ sc: CGFloat = 1, cross: Bool = false) {
        let g = at(u, v), w = W * 0.07 * sc
        poly([CGPoint(x: g.x - w, y: g.y - w * 0.25), CGPoint(x: g.x + w, y: g.y - w * 0.25), CGPoint(x: g.x + w * 0.7, y: g.y + w * 0.15), CGPoint(x: g.x - w * 0.7, y: g.y + w * 0.15)],
             RGBA(0.50, 0.32, 0.18), raw: true)
        line(CGPoint(x: g.x, y: g.y - w * 0.25), CGPoint(x: g.x, y: g.y - w * 1.5), RGBA(0.35, 0.22, 0.12), 1.2, raw: true)
        poly([CGPoint(x: g.x - w * 0.55, y: g.y - w * 1.35), CGPoint(x: g.x + w * 0.55, y: g.y - w * 1.35), CGPoint(x: g.x + w * 0.5, y: g.y - w * 0.4), CGPoint(x: g.x - w * 0.5, y: g.y - w * 0.4)],
             RGBA(0.96, 0.94, 0.88), raw: true)
        if cross {
            line(CGPoint(x: g.x, y: g.y - w * 1.3), CGPoint(x: g.x, y: g.y - w * 0.45), RGBA(0.85, 0.15, 0.15), 1.6, raw: true)
            line(CGPoint(x: g.x - w * 0.45, y: g.y - w * 0.88), CGPoint(x: g.x + w * 0.45, y: g.y - w * 0.88), RGBA(0.85, 0.15, 0.15), 1.6, raw: true)
        }
    }

    func water(_ uv: [(CGFloat, CGFloat)]) {
        let pts = uv.map { at($0.0, $0.1) }
        grad(pts, Pal.water, at(-1, -1), Pal.waterDeep, at(1, 1), edge: false, raw: true)
        cg.addPath(path(pts))
        cg.setStrokeColor(RGBA(1, 1, 1, 0.55).cg)
        cg.setLineWidth(lw(1.2))
        cg.strokePath()
    }

    func isoCircle(_ u: CGFloat, _ v: CGFloat, _ ru: CGFloat, _ n: Int = 28) -> [(CGFloat, CGFloat)] {
        (0..<n).map { i in
            let a = 2 * CGFloat.pi * CGFloat(i) / CGFloat(n)
            return (u + ru * cos(a), v + ru * sin(a))
        }
    }
}

// MARK: - Renderer

private enum Pass { case ground, castle, front }

enum IslandRenderer {
    static func draw(_ cg: CGContext, size: CGSize, style: CastleStyle, fill: Double, captured: Bool, color: RGBA) {
        let p = IsoPainter(cg, size: size)
        let geo = p.geo
        // Shadow on the ground far below.
        p.oval(geo.cx, geo.H - 6 * size.width / 200, geo.a * 0.55, 3.5 * size.width / 200, RGBA(0, 0, 0, 0.3), raw: true)
        let top = island(p, biome(style))
        if captured {
            cg.saveGState()
            cg.setShadow(offset: .zero, blur: p.lw(8), color: color.alpha(0.9).cg)
            cg.addLines(between: top)
            cg.closePath()
            cg.setStrokeColor(color.alpha(0.95).cg)
            cg.setLineWidth(p.lw(3))
            cg.strokePath()
            cg.restoreGState()
        }
        draw(p, style, .ground)
        draw(p, style, .castle)
        let f = captured ? 1 : fill
        if f > 0.01 {
            // The captured share: the castle again in the line colour, from the ground up.
            let topY = geo.H * 0.02, botY = geo.y0 + geo.b
            let y = botY - (botY - topY) * CGFloat(f)
            cg.saveGState()
            cg.clip(to: CGRect(x: 0, y: y, width: geo.W, height: geo.H - y))
            p.tint = color
            draw(p, style, .castle)
            p.tint = nil
            cg.restoreGState()
        }
        draw(p, style, .front)
    }

    private static func biome(_ s: CastleStyle) -> Biome {
        switch s {
        case .fortress, .harbor: return .grass
        case .royal: return .beach
        case .crystal: return .arcane
        case .palace, .citadel, .mint: return .lush
        case .treasury: return .desert
        case .observatory: return .snow
        case .nexus: return .circuit
        }
    }

    private static func draw(_ p: IsoPainter, _ s: CastleStyle, _ pass: Pass) {
        switch s {
        case .fortress: fortress(p, pass)
        case .royal: royal(p, pass)
        case .crystal: crystal(p, pass)
        case .palace: palace(p, pass)
        case .treasury: treasury(p, pass)
        case .observatory: observatory(p, pass)
        case .harbor: harbor(p, pass)
        case .citadel: citadel(p, pass)
        case .nexus: nexus(p, pass)
        case .mint: mint(p, pass)
        }
    }

    /// Floating island: hanging rock, soil sides with a grass band, textured top. Returns the top outline.
    private static func island(_ p: IsoPainter, _ bio: Biome) -> [CGPoint] {
        let g = p.geo, t = g.t
        let P = [p.at(-0.62, 1), p.at(0.62, 1), p.at(1, 0.62), p.at(1, -0.62)]
        func dn(_ q: CGPoint, _ d: CGFloat) -> CGPoint { CGPoint(x: q.x, y: q.y + d) }
        let cx = g.cx, base = g.y0 + g.b
        let rock: [CGPoint] = [dn(P[0], t), dn(P[1], t), dn(P[2], t), dn(P[3], t),
                               CGPoint(x: P[3].x - g.a * 0.12, y: P[3].y + t + g.depth * 0.35), CGPoint(x: cx + g.a * 0.30, y: base + t + g.depth * 0.55),
                               CGPoint(x: cx + g.a * 0.08, y: base + t + g.depth), CGPoint(x: cx - g.a * 0.10, y: base + t + g.depth * 0.70),
                               CGPoint(x: cx - g.a * 0.32, y: base + t + g.depth * 0.80), CGPoint(x: P[0].x + g.a * 0.12, y: P[0].y + t + g.depth * 0.35)]
        p.poly(rock, bio.rock, raw: true)
        p.poly([dn(P[1], t), dn(P[2], t), dn(P[3], t), CGPoint(x: P[3].x - g.a * 0.12, y: P[3].y + t + g.depth * 0.35),
                CGPoint(x: cx + g.a * 0.30, y: base + t + g.depth * 0.55), CGPoint(x: cx + g.a * 0.08, y: base + t + g.depth)],
               bio.rock.shade(0.75), edge: false, raw: true)
        for (ox, oy, sc) in [(CGFloat(-0.62), CGFloat(0.55), CGFloat(1)), (0.66, 0.45, 0.8)] {
            let x = cx + g.a * ox, y = base + t + g.depth * oy, w = g.W * 0.022 * sc
            p.poly([CGPoint(x: x - w, y: y), CGPoint(x: x, y: y - w * 0.6), CGPoint(x: x + w, y: y), CGPoint(x: x, y: y + w * 1.3)], bio.rock, raw: true)
        }
        p.poly([P[0], P[1], dn(P[1], t), dn(P[0], t)], bio.soil, raw: true)
        p.poly([P[1], P[2], dn(P[2], t), dn(P[1], t)], bio.soil.shade(0.88), raw: true)
        p.poly([P[2], P[3], dn(P[3], t), dn(P[2], t)], bio.soil.shade(0.72), raw: true)
        let band = t * 0.28
        p.poly([P[0], P[1], P[2], P[3], dn(P[3], band), dn(P[2], band), dn(P[1], band), dn(P[0], band)], bio.band, edge: false, raw: true)
        let top = IsoGeometry.outline.map { p.at($0.0, $0.1) }
        p.poly(top, bio.rim ?? bio.top, raw: true)
        if bio.rim != nil {
            p.poly(IsoGeometry.outline.map { p.at($0.0 * 0.8, $0.1 * 0.8) }, bio.top, edge: false, raw: true)
        }
        var seed: UInt32 = 7
        func rnd() -> CGFloat {
            seed = seed &* 1_103_515_245 &+ 12_345
            return CGFloat(seed & 0x7fff_ffff) / CGFloat(0x7fff_ffff)
        }
        for _ in 0..<26 {
            let u = rnd() * 1.7 - 0.85, v = rnd() * 1.7 - 0.85
            let q = p.at(u, v), w = g.W * 0.012
            p.poly([CGPoint(x: q.x - w, y: q.y), CGPoint(x: q.x, y: q.y - w * 0.5), CGPoint(x: q.x + w, y: q.y), CGPoint(x: q.x, y: q.y + w * 0.5)], bio.speck, edge: false, raw: true)
        }
        return top
    }

    // MARK: Styles (drawn back to front)

    private static func fortress(_ p: IsoPainter, _ pass: Pass) {
        switch pass {
        case .ground:
            p.poly([p.at(0.62, 0.95), p.at(0.38, 0.95), p.at(0.38, 0.55), p.at(0.62, 0.55)], RGBA(0.72, 0.58, 0.40), edge: false, raw: true)
            p.pine(-0.85, -0.2); p.pine(-0.2, -0.88); p.pine(-0.88, 0.25, 0.8)
        case .front:
            p.tree(0.88, 0.2); p.tree(0.15, 0.88, 0.9); p.rock(-0.4, 0.88)
        case .castle:
            let s = IsoMaterial.sandstone, roof = IsoMaterial.slate, T: CGFloat = 0.62, rT: CGFloat = 0.2
            func roundTower(_ u: CGFloat, _ v: CGFloat) -> CGPoint {
                p.cyl(u, v, rT, p.hh(0.2), s)
                p.winCyl(u, v, rT, lift: p.hh(0.1), 2)
                return p.cone(u, v, rT * 1.25, p.hh(0.15), roof, lift: p.hh(0.2))
            }
            p.flag(roundTower(-T, -T))
            p.box(-T, -T - 0.06, T, -T + 0.06, p.hh(0.12), s)
            p.box(-T - 0.06, -T, -T + 0.06, T, p.hh(0.12), s)
            _ = roundTower(-T, T)
            _ = roundTower(T, -T)
            p.box(-0.3, -0.3, 0.26, 0.24, p.hh(0.32), s)
            p.winLeft(-0.3, 0.26, v: 0.24, lift: p.hh(0.18), 3)
            p.winRight(-0.3, 0.24, u: 0.26, lift: p.hh(0.18), 3)
            p.merlonsBox(-0.3, -0.3, 0.26, 0.24, lift: p.hh(0.32), s)
            for (u, v) in [(CGFloat(-0.3), CGFloat(-0.3)), (0.26, -0.3), (-0.3, 0.24), (0.26, 0.24)] {
                p.cyl(u, v, 0.07, p.hh(0.06), s, lift: p.hh(0.32))
                p.cone(u, v, 0.09, p.hh(0.08), roof, lift: p.hh(0.38))
            }
            p.flag(p.at(-0.02, -0.03, p.hh(0.32)), height: p.hh(0.13), big: true)
            p.box(-T, T - 0.06, T, T + 0.06, p.hh(0.11), s)
            p.merlonsBox(-T, T - 0.06, T, T + 0.06, lift: p.hh(0.11), s, 5)
            p.box(T - 0.06, -T, T + 0.06, T, p.hh(0.11), s)
            p.merlonsBox(T - 0.06, -T, T + 0.06, T, lift: p.hh(0.11), s, 5)
            p.arch(-0.12, 0.12, v: T + 0.06, h: 0.07)
            _ = roundTower(T, T)
        }
    }

    private static func royal(_ p: IsoPainter, _ pass: Pass) {
        switch pass {
        case .ground:
            p.water(p.isoCircle(-0.3, 0.62, 0.36))
            for (u, v) in [(CGFloat(-0.62), CGFloat(0.42)), (0.02, 0.46), (0.05, 0.75), (-0.55, 0.78)] { p.rock(u, v, 1.1) }
            p.palm(-0.82, -0.35)
        case .front:
            p.boat(-0.3, 0.68, 0.7)
            p.palm(0.78, 0.5, 1.05); p.palm(-0.75, 0.2, 0.9)
            p.box(0.35, 0.72, 0.62, 0.95, p.hh(0.012), .wood)
        case .castle:
            p.box(-0.62, -0.62, -0.08, -0.12, p.hh(0.22), .plaster, top: false)
            p.winLeft(-0.62, -0.08, v: -0.12, lift: p.hh(0.1), 2, h: 0.06)
            p.winRight(-0.62, -0.12, u: -0.08, lift: p.hh(0.1), 2, h: 0.06)
            p.gable(-0.66, -0.66, -0.04, -0.08, p.hh(0.1), .roofOrange, lift: p.hh(0.22))
            p.cyl(-0.5, -0.45, 0.08, p.hh(0.14), .marble, lift: p.hh(0.27))
            p.flag(p.at(-0.5, -0.45, p.hh(0.41)))
            let u: CGFloat = 0.22, v: CGFloat = -0.12
            p.cyl(u, v, 0.48, p.hh(0.13), .stone)
            p.merlonsCyl(u, v, 0.48, lift: p.hh(0.13), .stone, 9)
            p.cyl(u, v, 0.32, p.hh(0.22), .plaster, lift: p.hh(0.13))
            p.winCyl(u, v, 0.32, lift: p.hh(0.22), 2, h: 0.06)
            p.arch(u - 0.1, u + 0.1, v: v + 0.47, h: 0.07, IsoMaterial.wood.left)
            p.flag(p.cone(u, v, 0.42, p.hh(0.2), .roofOrange, lift: p.hh(0.35)), big: true)
        }
    }

    private static func crystal(_ p: IsoPainter, _ pass: Pass) {
        switch pass {
        case .ground:
            for (u, v) in [(CGFloat(-0.55), CGFloat(-0.55)), (0.55, 0.55), (-0.55, 0.55), (0.55, -0.55)] {
                p.line(p.at(u * 0.4, v * 0.4), p.at(u, v), RGBA(0.45, 0.9, 1.0, 0.9), 1.4, raw: true)
            }
            p.crystal(-0.8, -0.3); p.crystal(-0.2, -0.85, 0.8, RGBA(0.45, 0.85, 1))
        case .front:
            p.crystal(0.82, 0.25, 1.1, RGBA(0.45, 0.85, 1)); p.crystal(0.2, 0.85, 0.9); p.crystal(-0.6, 0.75, 0.7, RGBA(1, 0.5, 0.8))
        case .castle:
            let g = IsoMaterial.glass
            func glassBox(_ u0: CGFloat, _ v0: CGFloat, _ u1: CGFloat, _ v1: CGFloat, _ h: CGFloat, _ lift: CGFloat) {
                p.box(u0, v0, u1, v1, h, g, lift: lift)
                p.line(p.at(u1, v1, lift), p.at(u1, v1, lift + h), RGBA(1, 1, 1, 0.9), 1.2, raw: true)
                p.line(p.at(u0 + (u1 - u0) * 0.2, v1, lift), p.at(u0 + (u1 - u0) * 0.45, v1, lift + h), RGBA(1, 1, 1, 0.35), 2.5, raw: true)
            }
            glassBox(0.5, -0.72, 0.68, -0.54, p.hh(0.2), 0)
            p.pyramid(0.5, -0.72, 0.68, -0.54, p.hh(0.06), g, lift: p.hh(0.2))
            glassBox(-0.72, 0.5, -0.54, 0.68, p.hh(0.16), 0)
            p.pyramid(-0.72, 0.5, -0.54, 0.68, p.hh(0.05), g, lift: p.hh(0.16))
            glassBox(-0.42, -0.42, 0.42, 0.42, p.hh(0.12), 0)
            p.winLeft(-0.42, 0.42, v: 0.42, lift: p.hh(0.03), 4)
            glassBox(-0.28, -0.28, 0.28, 0.28, p.hh(0.15), p.hh(0.12))
            glassBox(-0.16, -0.16, 0.16, 0.16, p.hh(0.15), p.hh(0.27))
            let apex = p.pyramid(-0.16, -0.16, 0.16, 0.16, p.hh(0.12), g, lift: p.hh(0.42))
            let glow = p.tint ?? RGBA(0.5, 0.95, 1)
            let r = p.W / 50
            for (k, a) in [(CGFloat(2.2), CGFloat(0.15)), (1.5, 0.3), (1.0, 1.0)] {
                p.oval(apex.x, apex.y - r, r * k, r * k, glow.alpha(a), raw: true)
            }
        }
    }

    private static func palace(_ p: IsoPainter, _ pass: Pass) {
        switch pass {
        case .ground:
            p.water([(0.05, 0.55), (0.6, 0.55), (0.6, 0.85), (0.05, 0.85)])
            p.tree(-0.85, -0.3, 0.8); p.tree(-0.3, -0.85, 0.8)
        case .front:
            for u in [CGFloat(-0.55), -0.25] { p.box(u, 0.62, u + 0.2, 0.75, p.hh(0.03), .hedge) }
            for v in [CGFloat(0.1), 0.3] { p.box(0.68, v, 0.8, v + 0.18, p.hh(0.03), .hedge) }
            p.tree(0.85, 0.65, 0.7, RGBA(0.95, 0.55, 0.75))
        case .castle:
            let w = IsoMaterial.plaster, gold = IsoMaterial.gold
            func minaret(_ u: CGFloat, _ v: CGFloat, _ h: CGFloat) {
                p.cyl(u, v, 0.07, p.hh(h), w)
                let tip = p.dome(u, v, 0.1, gold, lift: p.hh(h), onion: true)
                p.line(tip, CGPoint(x: tip.x, y: tip.y - p.W * 0.03), gold.left, 1.2)
            }
            minaret(0.58, -0.58, 0.34)
            p.box(-0.5, -0.48, 0.45, 0.3, p.hh(0.15), w)
            p.box(-0.52, -0.5, 0.47, 0.32, p.hh(0.02), gold, lift: p.hh(0.15))
            for i in 0..<5 {
                let u = -0.5 + 0.95 * (CGFloat(i) + 0.5) / 5
                p.arch(u - 0.05, u + 0.05, v: 0.3, lift: p.hh(0.03), h: 0.06)
            }
            p.winRight(-0.48, 0.3, u: 0.45, lift: p.hh(0.05), 3, h: 0.06)
            p.cyl(-0.03, -0.1, 0.24, p.hh(0.07), w, lift: p.hh(0.17))
            p.flag(p.dome(-0.03, -0.1, 0.27, gold, lift: p.hh(0.24), onion: true), big: true)
            minaret(-0.62, 0.42, 0.3)
        }
    }

    private static func treasury(_ p: IsoPainter, _ pass: Pass) {
        switch pass {
        case .ground:
            p.palm(-0.85, -0.25, 0.9); p.palm(-0.2, -0.88, 0.8)
        case .front:
            for (u, v, n) in [(CGFloat(0.62), CGFloat(0.62), 3), (0.78, 0.42, 2), (0.45, 0.8, 2)] {
                for i in 0..<n { p.cyl(u, v, 0.07, p.hh(0.012), .gold, lift: p.hh(0.012) * CGFloat(i)) }
            }
            p.palm(0.85, -0.2, 1.0); p.palm(-0.55, 0.8, 0.85)
        case .castle:
            let m = IsoMaterial.marble
            p.box(-0.62, -0.58, 0.52, 0.5, p.hh(0.035), m)
            p.box(-0.52, -0.48, 0.44, 0.4, p.hh(0.035), m, lift: p.hh(0.035))
            p.box(-0.42, -0.4, 0.3, 0.12, p.hh(0.2), m, lift: p.hh(0.07))
            p.poly([p.at(-0.14, 0.12, p.hh(0.07)), p.at(0.02, 0.12, p.hh(0.07)), p.at(0.02, 0.12, p.hh(0.2)), p.at(-0.14, 0.12, p.hh(0.2))], p.window, raw: true)
            for i in 0..<5 { p.cyl(-0.42 + 0.72 * CGFloat(i) / 4, 0.3, 0.045, p.hh(0.2), m, lift: p.hh(0.07)) }
            for i in 1..<4 { p.cyl(0.3, -0.4 + 0.7 * CGFloat(i) / 4, 0.045, p.hh(0.2), m, lift: p.hh(0.07)) }
            p.cyl(0.3, 0.3, 0.045, p.hh(0.2), m, lift: p.hh(0.07))
            p.box(-0.48, -0.46, 0.36, 0.36, p.hh(0.035), .gold, lift: p.hh(0.27))
            p.gable(-0.48, -0.46, 0.36, 0.36, p.hh(0.1), .gold, lift: p.hh(0.305), alongU: false)
            let c = p.at(-0.06, 0.36, p.hh(0.33))
            p.oval(c.x, c.y, p.W * 0.02, p.W * 0.015, RGBA(1, 1, 1, 0.8), raw: true)
            p.flag(p.at(-0.06, -0.05, p.hh(0.405)))
        }
    }

    private static func observatory(_ p: IsoPainter, _ pass: Pass) {
        switch pass {
        case .ground:
            p.pine(-0.85, -0.45, 1.0, snow: true); p.pine(-0.45, -0.85, 0.9, snow: true); p.pine(-0.88, 0.05, 0.8, snow: true)
        case .front:
            p.pine(0.65, 0.6, 1.0, snow: true); p.pine(-0.3, 0.85, 0.85, snow: true); p.pine(0.88, -0.25, 0.8, snow: true)
        case .castle:
            let s = IsoMaterial.stone
            p.box(-0.68, -0.25, -0.12, 0.42, p.hh(0.12), s)
            p.winLeft(-0.68, -0.12, v: 0.42, lift: p.hh(0.05), 3)
            p.merlonsBox(-0.68, -0.25, -0.12, 0.42, lift: p.hh(0.12), s, 3)
            let u: CGFloat = 0.18, v: CGFloat = -0.2
            p.cyl(u, v, 0.32, p.hh(0.3), s)
            p.winCyl(u, v, 0.32, lift: p.hh(0.08), 2)
            p.winCyl(u, v, 0.32, lift: p.hh(0.18), 2)
            p.cyl(u, v, 0.35, p.hh(0.02), s, lift: p.hh(0.3))
            let top = p.dome(u, v, 0.32, .snowDome, lift: p.hh(0.32))
            let c = p.at(u, v, p.hh(0.32)), r = p.rr(0.32)
            p.poly([CGPoint(x: c.x - r * 0.12, y: c.y + r * 0.2), CGPoint(x: c.x - r * 0.12, y: top.y + 1),
                    CGPoint(x: c.x + r * 0.12, y: top.y + 1), CGPoint(x: c.x + r * 0.12, y: c.y + r * 0.2)], Pal.dark, edge: false, raw: true)
            p.cg.saveGState()
            p.cg.translateBy(x: c.x, y: c.y - r * 0.55)
            p.cg.rotate(by: -35 * .pi / 180)
            p.poly([CGPoint(x: -r * 0.1, y: -r * 0.12), CGPoint(x: r * 1.05, y: -r * 0.09), CGPoint(x: r * 1.05, y: r * 0.09), CGPoint(x: -r * 0.1, y: r * 0.12)],
                   RGBA(0.72, 0.62, 0.40))
            p.cg.restoreGState()
            p.flag(p.at(-0.4, 0.1, p.hh(0.15)))
        }
    }

    private static func harbor(_ p: IsoPainter, _ pass: Pass) {
        switch pass {
        case .ground:
            p.water([(0.05, 0.25), (1, 0.25), (1, 0.62), (0.62, 1), (0.05, 1)])
            p.box(-0.02, 0.18, 0.05, 1.0, p.hh(0.02), .stone)
            p.box(0.05, 0.18, 1.0, 0.25, p.hh(0.02), .stone)
        case .front:
            p.box(0.25, 0.25, 0.37, 0.75, p.hh(0.012), .wood)
            p.boat(0.62, 0.55, 0.9, cross: true); p.boat(0.28, 0.85, 0.6)
            p.tree(-0.6, 0.75, 0.8); p.tree(-0.85, 0.35, 0.7)
        case .castle:
            let s = IsoMaterial.stone, roof = IsoMaterial.slate, a0: CGFloat = -0.82, a1: CGFloat = 0.02
            func squareTower(_ u: CGFloat, _ v: CGFloat) {
                p.box(u - 0.1, v - 0.1, u + 0.1, v + 0.1, p.hh(0.2), s)
                p.winLeft(u - 0.1, u + 0.1, v: v + 0.1, lift: p.hh(0.12), 1)
                p.pyramid(u - 0.13, v - 0.13, u + 0.13, v + 0.13, p.hh(0.1), roof, lift: p.hh(0.2))
            }
            squareTower(a0, a0)
            p.box(a0, a0 - 0.04, a1, a0 + 0.04, p.hh(0.1), s)
            p.box(a0 - 0.04, a0, a0 + 0.04, a1, p.hh(0.1), s)
            squareTower(a0, a1)
            squareTower(a1, a0)
            p.box(-0.55, -0.55, -0.22, -0.22, p.hh(0.3), s)
            p.winLeft(-0.55, -0.22, v: -0.22, lift: p.hh(0.18), 2)
            p.winRight(-0.55, -0.22, u: -0.22, lift: p.hh(0.18), 2)
            p.flag(p.pyramid(-0.58, -0.58, -0.19, -0.19, p.hh(0.15), roof, lift: p.hh(0.3)), big: true)
            p.box(-0.15, -0.2, -0.02, -0.05, p.hh(0.08), .plaster, top: false)
            p.gable(-0.17, -0.22, 0.0, -0.03, p.hh(0.05), roof, lift: p.hh(0.08))
            p.box(a0, a1 - 0.04, a1, a1 + 0.04, p.hh(0.1), s)
            p.box(a1 - 0.04, a0, a1 + 0.04, a1, p.hh(0.1), s)
            p.merlonsBox(a0, a1 - 0.04, a1, a1 + 0.04, lift: p.hh(0.1), s, 4)
            p.merlonsBox(a1 - 0.04, a0, a1 + 0.04, a1, lift: p.hh(0.1), s, 4)
            squareTower(a1, a1)
            p.box(-0.45, 0.35, -0.15, 0.6, p.hh(0.08), .plaster, top: false)
            p.winLeft(-0.45, -0.15, v: 0.6, lift: p.hh(0.03), 2, h: 0.035)
            p.gable(-0.48, 0.32, -0.12, 0.63, p.hh(0.06), .roofRed, lift: p.hh(0.08))
        }
    }

    private static func citadel(_ p: IsoPainter, _ pass: Pass) {
        switch pass {
        case .ground:
            p.tree(-0.85, -0.45); p.tree(-0.4, -0.85, 0.9); p.tree(0.3, -0.85, 0.8)
            p.poly([p.at(0.62, 0.0), p.at(1.0, 0.0), p.at(1.0, -0.12), p.at(0.62, -0.12)], RGBA(0.72, 0.62, 0.48), edge: false, raw: true)
        case .front:
            p.tree(-0.7, 0.62); p.tree(0.15, 0.78, 0.9); p.tree(0.8, 0.55, 0.85)
        case .castle:
            let s = IsoMaterial.stone, roof = IsoMaterial.slate
            p.cyl(-0.6, -0.05, 0.17, p.hh(0.15), s)
            p.cone(-0.6, -0.05, 0.19, p.hh(0.1), roof, lift: p.hh(0.15))
            p.box(-0.58, -0.25, 0.32, 0.15, p.hh(0.18), s, top: false)
            for i in 0..<4 {
                let u = -0.5 + 0.75 * (CGFloat(i) + 0.5) / 4
                p.arch(u - 0.04, u + 0.04, v: 0.15, lift: p.hh(0.06), h: 0.07)
            }
            p.gable(-0.6, -0.27, 0.34, 0.17, p.hh(0.1), roof, lift: p.hh(0.18))
            p.box(0.3, -0.25, 0.62, 0.15, p.hh(0.36), s)
            let rose = p.at(0.46, 0.15, p.hh(0.24))
            p.oval(rose.x, rose.y, p.W * 0.03, p.W * 0.035, p.tint == nil ? RGBA(0.3, 0.35, 0.6) : Pal.lit, raw: true)
            p.winRight(-0.25, 0.15, u: 0.62, lift: p.hh(0.12), 2, h: 0.07)
            p.merlonsBox(0.3, -0.25, 0.62, 0.15, lift: p.hh(0.36), s, 3)
            let tip = p.pyramid(0.33, -0.22, 0.59, 0.12, p.hh(0.22), roof, lift: p.hh(0.36))
            let gold = RGBA(0.95, 0.85, 0.4)
            p.line(tip, CGPoint(x: tip.x, y: tip.y - p.hh(0.05)), gold, 1.5)
            p.line(CGPoint(x: tip.x - p.W * 0.015, y: tip.y - p.hh(0.035)), CGPoint(x: tip.x + p.W * 0.015, y: tip.y - p.hh(0.035)), gold, 1.5)
            p.flag(p.at(-0.15, -0.05, p.hh(0.28)))
        }
    }

    private static func nexus(_ p: IsoPainter, _ pass: Pass) {
        let blue = RGBA(0.35, 0.55, 1.0)
        switch pass {
        case .ground:
            let traces: [((CGFloat, CGFloat), (CGFloat, CGFloat))] = [((-0.85, 0.2), (-0.4, 0.2)), ((-0.4, 0.2), (-0.4, 0.6)), ((0.2, -0.85), (0.2, -0.45)),
                                                                     ((0.5, 0.3), (0.85, 0.3)), ((0.5, 0.3), (0.5, 0.75))]
            for (a, b) in traces {
                p.line(p.at(a.0, a.1), p.at(b.0, b.1), blue, 1.4, raw: true)
                for q in [a, b] {
                    let c = p.at(q.0, q.1)
                    p.poly(p.ell(c.x, c.y, p.lw(2.2), p.lw(1.2), 0, 2 * .pi, 12), RGBA(0.6, 0.8, 1.0), edge: false, raw: true)
                }
            }
            for (u, v) in [(CGFloat(-0.75), CGFloat(-0.55)), (-0.55, -0.75)] {   // solar panels
                p.box(u - 0.1, v - 0.07, u + 0.1, v + 0.07, p.hh(0.02), .solar, lift: p.hh(0.03))
                p.line(p.at(u, v - 0.07, p.hh(0.05)), p.at(u, v + 0.07, p.hh(0.05)), RGBA(0.6, 0.7, 0.9, 0.7), 0.8, raw: true)
            }
        case .front:
            for (u, v, h) in [(CGFloat(0.75), CGFloat(0.55), CGFloat(0.30)), (-0.2, 0.85, 0.26)] {   // drones
                let c = p.at(u, v, p.hh(h))
                p.poly(p.ell(c.x, c.y + p.hh(h) * 0.9, p.lw(5), p.lw(2), 0, 2 * .pi, 16), RGBA(0, 0, 0, 0.25), edge: false, raw: true)
                p.box(u - 0.04, v - 0.04, u + 0.04, v + 0.04, p.lw(3), .metalLight, lift: p.hh(h))
                for dx in [CGFloat(-7), 7] {
                    p.poly(p.ell(c.x + p.lw(dx), c.y - p.lw(4), p.lw(5), p.lw(1.6), 0, 2 * .pi, 16), RGBA(0.6, 0.8, 1.0, 0.7), edge: false, raw: true)
                }
                p.poly(p.ell(c.x, c.y - p.lw(1), p.lw(1.6), p.lw(1.6), 0, 2 * .pi, 10), RGBA(1, 0.3, 0.3), edge: false, raw: true)
            }
            for (u, v) in [(CGFloat(0.85), CGFloat(-0.1)), (-0.85, 0.55)] {   // data pylons
                p.box(u - 0.03, v - 0.03, u + 0.03, v + 0.03, p.hh(0.08), .metal)
                let c = p.at(u, v, p.hh(0.08))
                p.poly(p.ell(c.x, c.y - p.lw(2), p.lw(3), p.lw(3), 0, 2 * .pi, 12), blue, edge: false, raw: true)
            }
        case .castle:
            let light = p.tint ?? blue
            for (u, v) in [(CGFloat(-0.55), CGFloat(0.1)), (0.15, -0.6)] {   // server blocks
                p.box(u - 0.14, v - 0.14, u + 0.14, v + 0.14, p.hh(0.12), .metal)
                for i in 0..<3 {
                    let h = p.hh(0.03 + CGFloat(i) * 0.03)
                    p.line(p.at(u - 0.11, v + 0.14, h), p.at(u + 0.11, v + 0.14, h), light, 1.2, raw: true)
                }
            }
            for (w, l, h) in [(CGFloat(0.24), CGFloat(0.0), CGFloat(0.14)), (0.18, 0.14, 0.14), (0.12, 0.28, 0.12)] {   // tower tiers
                p.box(-w, -w, w, w, p.hh(h), .metal, lift: p.hh(l))
                for f in [CGFloat(0.35), 0.7] {
                    let hh = p.hh(l + h * f)
                    p.line(p.at(-w, w, hh), p.at(w, w, hh), light, 1.3, raw: true)
                    p.line(p.at(w, w, hh), p.at(w, -w, hh), light.shade(0.7), 1.3, raw: true)
                }
            }
            let ring = p.at(0, 0, p.hh(0.22)), r = p.rr(0.36)
            let arc = p.ell(ring.x, ring.y, r, r / 2, 0, 2 * .pi, 40)
            p.cg.addLines(between: arc)
            p.cg.setStrokeColor(light.alpha(0.8).cg)
            p.cg.setLineWidth(p.lw(1.6))
            p.cg.strokePath()
            let top = p.at(0, 0, p.hh(0.40))
            p.line(top, CGPoint(x: top.x, y: top.y - p.hh(0.12)), RGBA(0.8, 0.82, 0.9), 2, raw: true)
            let dish = CGPoint(x: top.x + p.lw(10), y: top.y - p.hh(0.05))
            p.poly(p.ell(dish.x, dish.y, p.lw(7), p.lw(4), 0, 2 * .pi, 20), IsoMaterial.metalLight.left)
            p.line(dish, CGPoint(x: dish.x + p.lw(6), y: dish.y - p.lw(5)), RGBA(0.8, 0.82, 0.9), 1.2, raw: true)
            let beacon = CGPoint(x: top.x, y: top.y - p.hh(0.12)), bc = p.tint ?? RGBA(1, 0.3, 0.3)
            for (k, a) in [(CGFloat(3), CGFloat(0.15)), (2, 0.35), (1, 1.0)] {
                p.poly(p.ell(beacon.x, beacon.y, p.lw(3 * k), p.lw(3 * k), 0, 2 * .pi, 16), bc.alpha(a), edge: false, raw: true)
            }
            p.flag(CGPoint(x: top.x, y: top.y - p.hh(0.06)))
        }
    }

    private static func mint(_ p: IsoPainter, _ pass: Pass) {
        let gold = RGBA(0.98, 0.78, 0.24)
        switch pass {
        case .ground:
            p.poly([p.at(0.55, 0.95), p.at(0.35, 0.95), p.at(0.35, 0.55), p.at(0.55, 0.55)], RGBA(0.78, 0.70, 0.52), edge: false, raw: true)
            p.tree(-0.85, -0.3, 0.9); p.tree(-0.35, -0.85, 0.8)
        case .front:
            let base = p.at(0.8, 0.35)
            p.tree(0.8, 0.35, 1.1, RGBA(0.25, 0.62, 0.32))
            for (dx, dy) in [(CGFloat(-5), CGFloat(-26)), (4, -30), (7, -22), (-2, -20)] {   // gold coins on the money tree
                p.poly(p.ell(base.x + p.lw(dx), base.y + p.lw(dy), p.lw(2.4), p.lw(2.4), 0, 2 * .pi, 12), gold, edge: false, raw: true)
            }
            for (u, v, n) in [(CGFloat(-0.62), CGFloat(0.72), 4), (-0.45, 0.85, 3), (0.15, 0.85, 2)] {   // coin stacks
                for i in 0..<n { p.cyl(u, v, 0.06, p.hh(0.012), .gold, lift: p.hh(0.012) * CGFloat(i)) }
            }
        case .castle:
            let s = IsoMaterial.marble
            p.cyl(0.5, -0.55, 0.16, p.hh(0.30), s)
            p.winCyl(0.5, -0.55, 0.16, lift: p.hh(0.18), 2)
            p.flag(p.cone(0.5, -0.55, 0.2, p.hh(0.12), .gold, lift: p.hh(0.30)))
            p.box(-0.55, -0.45, 0.35, 0.35, p.hh(0.06), s)
            p.box(-0.45, -0.35, 0.25, 0.25, p.hh(0.18), s, lift: p.hh(0.06))
            p.winRight(-0.35, 0.25, u: 0.25, lift: p.hh(0.12), 3)
            // Round vault door on the front-left face.
            let c = p.at(-0.1, 0.25, p.hh(0.15)), r = p.W * 0.055
            p.cg.saveGState()
            p.cg.translateBy(x: c.x, y: c.y)
            p.cg.scaleBy(x: 0.75, y: 1)
            for (rr, col) in [(r, gold.shade(0.7)), (r * 0.82, gold), (r * 0.55, gold.shade(0.85))] {
                p.cg.setFillColor(p.col(col).cg)
                p.cg.fillEllipse(in: CGRect(x: -rr, y: -rr, width: rr * 2, height: rr * 2))
            }
            p.cg.setStrokeColor(p.col(gold.shade(0.5)).cg)
            p.cg.setLineWidth(p.lw(1.2))
            for k in 0..<6 {
                let a = CGFloat(k) * .pi / 3
                p.cg.move(to: .zero)
                p.cg.addLine(to: CGPoint(x: r * 0.5 * cos(a), y: r * 0.5 * sin(a)))
            }
            p.cg.strokePath()
            p.cg.restoreGState()
            p.cyl(-0.1, -0.05, 0.2, p.hh(0.05), s, lift: p.hh(0.24))
            p.flag(p.dome(-0.1, -0.05, 0.22, .gold, lift: p.hh(0.29)), big: true)
            for (u, v) in [(CGFloat(-0.45), CGFloat(0.25)), (0.25, 0.25), (0.25, -0.35)] {
                p.cyl(u, v, 0.04, p.hh(0.18), s, lift: p.hh(0.06))
            }
        }
    }
}
