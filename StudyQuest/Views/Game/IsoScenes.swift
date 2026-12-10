import SwiftUI
import UIKit

/// The 15 explanation scenes in iso. `drawStatic` runs once per (scene, labels, size) and is cached;
/// `drawFrame` runs every frame and draws only what moves. Meanings and timings match scene
/// vocabulary v2 (see tools/plangen/content_scenes.py). Scenes draw only their labels.
enum IsoScenes {
    typealias UV = IsoFX.UV
    private typealias O = IsoObjects
    private typealias F = IsoFX

    static func drawStatic(_ p: IsoPen, _ scene: ExplainScene, _ L: [String], _ col: RGBA) {
        F.floor(p)
        switch scene.resolved {
        case .flow: flowStatic(p, L, col)
        case .sequence: seqStatic(p, L, col)
        case .branch: branchStatic(p, L, col)
        case .gate: gateStatic(p, L, col)
        case .versus: vsStatic(p, L, col)
        case .fanout: fanStatic(p, L, col)
        case .surge: surgeStatic(p, L, col)
        case .dedupe: ddStatic(p, L, col)
        case .loop: loopStatic(p, L, col)
        case .layers: layersStatic(p, L, col)
        case .cache: cacheStatic(p, L, col)
        case .queue: queueStatic(p, L, col)
        case .split: splitStatic(p, L, col)
        case .growth: growthStatic(p, L, col)
        case .scale: scaleStatic(p, L, col)
        default: break
        }
    }

    static func drawFrame(_ p: IsoPen, _ scene: ExplainScene, _ L: [String], _ col: RGBA, t: Double) {
        switch scene.resolved {
        case .flow: flowFrame(p, L, col, t)
        case .sequence: seqFrame(p, L, col, t)
        case .branch: branchFrame(p, L, col, t)
        case .gate: gateFrame(p, L, col, t)
        case .versus: vsFrame(p, L, col, t)
        case .fanout: fanFrame(p, L, col, t)
        case .surge: surgeFrame(p, L, col, t)
        case .dedupe: ddFrame(p, L, col, t)
        case .loop: loopFrame(p, L, col, t)
        case .layers: layersFrame(p, L, col, t)
        case .cache: cacheFrame(p, L, col, t)
        case .queue: queueFrame(p, L, col, t)
        case .split: splitFrame(p, L, col, t)
        case .growth: growthFrame(p, L, col, t)
        case .scale: scaleFrame(p, L, col, t)
        default: break
        }
    }

    private static func lab(_ L: [String], _ i: Int) -> String { L.indices.contains(i) ? L[i] : "" }
    private static func ph(_ t: Double, _ period: Double) -> CGFloat { CGFloat(t.truncatingRemainder(dividingBy: period) / period) }
    private static func rev(_ r: [UV]) -> [UV] { Array(r.reversed()) }

    // MARK: Flow — A sends X to B; an optional reply comes back on its own lane

    private static let fA: UV = (-0.72, 0.5), fB: UV = (0.72, -0.5)
    private static let fOut: [UV] = [fA, (fA.0, fB.1), fB]     // via the back
    private static let fBack: [UV] = [fB, (fB.0, fA.1), fA]    // via the front

    private static func flowStatic(_ p: IsoPen, _ L: [String], _ col: RGBA) {
        F.lane(p, fOut, IsoPal.yellow)
        if !lab(L, 3).isEmpty { F.lane(p, fBack, IsoPal.green) }
        F.node(p, fA, lab(L, 0), col)
        F.node(p, fB, lab(L, 1), IsoPal.purple)
    }

    private static func flowFrame(_ p: IsoPen, _ L: [String], _ col: RGBA, _ t: Double) {
        let reply = !lab(L, 3).isEmpty
        let f = ph(t, reply ? 3.6 : 2.4)
        if reply {
            if f < 0.45 { F.packet(p, fOut, f / 0.45, IsoPal.yellow, lab(L, 2)) }
            else if f < 0.5 { F.halo(p, fB, 0.19, IsoPal.purple) }
            else if f < 0.95 { F.packet(p, fBack, (f - 0.5) / 0.45, IsoPal.green, lab(L, 3)) }
            else { F.halo(p, fA, 0.19, col) }
        } else {
            if f < 0.8 { F.packet(p, fOut, f / 0.8, IsoPal.yellow, lab(L, 2)) } else { F.halo(p, fB, 0.19, IsoPal.purple) }
        }
    }

    // MARK: Sequence — numbered steps in their real order

    private static func seqPoints(_ n: Int) -> [UV] {
        let steps: [Int: CGFloat] = [1: 0.6, 2: 1.0, 3: 0.82, 4: 0.68]
        let step = steps[n] ?? 0.58
        var pts: [UV] = [(-0.62, 0.62)]
        for i in 1..<max(n, 1) {
            let (u, v) = pts[pts.count - 1]
            pts.append(i % 2 == 1 ? (u, v - step) : (u + step, v))
        }
        let cu = pts.map(\.0).reduce(0, +) / CGFloat(pts.count), cv = pts.map(\.1).reduce(0, +) / CGFloat(pts.count)
        return pts.map { ($0.0 - cu, $0.1 - cv) }
    }

    private static func seqStatic(_ p: IsoPen, _ L: [String], _ col: RGBA) {
        let n = max(1, min(L.count, 5)), pts = seqPoints(n)
        for i in 0..<(n - 1) { F.lane(p, [pts[i], pts[i + 1]], IsoPal.green) }
        for i in 0..<n { F.node(p, pts[i], lab(L, i), col, s: 0.16, name: "\(i + 1). \(lab(L, i))") }
    }

    private static func seqFrame(_ p: IsoPen, _ L: [String], _ col: RGBA, _ t: Double) {
        let n = max(1, min(L.count, 5)), pts = seqPoints(n)
        let pos = CGFloat((t / 1.5).truncatingRemainder(dividingBy: Double(n))), at = min(Int(pos), n - 1)
        for i in 0..<at {
            let c = p.at(pts[i].0, pts[i].1, 5)
            F.badge(p, c.x - 22, c.y - 52, "checkmark", IsoPal.green, r: 8)
        }
        F.halo(p, pts[at], 0.16, IsoPal.yellow)
        if at < n - 1 { F.packet(p, [pts[at], pts[at + 1]], pos - CGFloat(at), IsoPal.yellow) }
    }

    // MARK: Branch — one input, exactly one outcome per run

    private static let bSrc: UV = (-0.75, 0.15), bJ: UV = (-0.25, 0.15)

    private static func branchEnds(_ L: [String]) -> [(label: String, pos: UV, route: [UV])] {
        let outs = Array(L.dropFirst().prefix(4)), n = max(outs.count, 1)
        return outs.enumerated().map { (i, o) -> (label: String, pos: UV, route: [UV]) in
            let v = -0.78 + 1.56 * (CGFloat(i) + 0.5) / CGFloat(n)
            return (o, (0.5, v), [bJ, (bJ.0, v), (0.5, v)])
        }
    }

    private static func branchStatic(_ p: IsoPen, _ L: [String], _ col: RGBA) {
        let ends = branchEnds(L)
        F.lane(p, [bSrc, bJ], col)
        for e in ends { F.lane(p, e.route, IsoPal.outcome(OutcomeKind.of(e.label))) }
        F.node(p, bSrc, lab(L, 0), col, s: 0.17)
        let j = p.at(bJ.0, bJ.1, 5)
        p.poly([CGPoint(x: j.x, y: j.y - 9), CGPoint(x: j.x + 14, y: j.y), CGPoint(x: j.x, y: j.y + 9), CGPoint(x: j.x - 14, y: j.y)],
               IsoPal.yellow.alpha(0.35), edge: IsoPal.yellow, w: 1.4)
        for e in ends {
            let k = OutcomeKind.of(e.label), c = IsoPal.outcome(k)
            O.pad(p, e.pos.0, e.pos.1, 0.12, c)
            let q = p.at(e.pos.0, e.pos.1, 5)
            F.badge(p, q.x, q.y - 22, IsoPal.glyph(k), c, r: 10)
            let tl = p.at(e.pos.0 + 0.12, e.pos.1 + 0.12, 0)
            p.text(tl.x + 4, tl.y + 10, e.label, c, 8.5, .left)
        }
    }

    private static func branchFrame(_ p: IsoPen, _ L: [String], _ col: RGBA, _ t: Double) {
        let ends = branchEnds(L)
        guard !ends.isEmpty else { return }
        let period = 2.6, pick = Int(t / period) % ends.count, f = ph(t, period)
        let e = ends[pick], k = OutcomeKind.of(e.label), c = IsoPal.outcome(k)
        if f < 0.3 {
            F.packet(p, [bSrc, bJ], f / 0.3, col)
        } else if f < 0.6 {
            F.packet(p, e.route, (f - 0.3) / 0.3, c, String(e.label.prefix(10)))
        } else {
            F.halo(p, e.pos, 0.12, c)
            let q = p.at(e.pos.0, e.pos.1, 5)
            F.badge(p, q.x, q.y - 22 - 4 * sin(min(1, (f - 0.6) * 6) * .pi), IsoPal.glyph(k), c, r: 12)
            if k == .tool && f > 0.7 {
                // tool_use: the result goes back to the input and the loop calls again.
                let back: [UV] = [e.pos, (e.pos.0, 0.9), (bSrc.0, 0.9), bSrc]
                F.lane(p, back, c.alpha(0.6))
                F.packet(p, back, (f - 0.7) / 0.3, c)
            }
        }
    }

    // MARK: Gate — a control passes some requests and stops others

    private static let gA: UV = (-0.78, 0), gB: UV = (0.78, 0)
    private static let wallH: CGFloat = 36

    private static func gateStatic(_ p: IsoPen, _ L: [String], _ col: RGBA) {
        F.lane(p, [gA, (-0.06, 0)], IsoPal.yellow)
        if !lab(L, 2).isEmpty { F.lane(p, [(0.06, 0), gB], IsoPal.green) }
        F.node(p, gA, lab(L, 0), col, s: 0.18)
        if !lab(L, 2).isEmpty { F.node(p, gB, lab(L, 2), IsoPal.purple, s: 0.18) }
        O.brickWall(p, from: -0.95, to: 0.95, at: 0, height: wallH, gate: (-0.13, 0.13))
        let s = p.at(0, -0.13, wallH + 16)
        O.shieldBadge(p, s.x, s.y, IsoPal.yellow)
        let l = p.at(0, 0.95, 0)
        p.text(l.x - 4, l.y + 14, lab(L, 1), IsoPal.yellow, 9)
    }

    private static func gateFrame(_ p: IsoPen, _ L: [String], _ col: RGBA, _ t: Double) {
        let period = 2.4, f = ph(t, period), passes = Int(t / period) % 2 == 0, hasTo = !lab(L, 2).isEmpty
        if f < 0.42 {
            F.packet(p, [gA, (-0.06, 0)], f / 0.42, IsoPal.yellow)
        } else if passes && hasTo && f < 0.85 {
            F.packet(p, [(0.06, 0), gB], (f - 0.42) / 0.43, IsoPal.green)
        } else if !passes && f < 0.78 {
            // Blocked: the wall flashes red and the request bounces back.
            let fade = 0.28 * (1 - (f - 0.42) / 0.36)
            for (v0, v1) in [(CGFloat(-0.95), CGFloat(-0.13)), (0.13, 0.95)] {
                p.poly([p.at(0.045, v0, 0), p.at(0.045, v1, 0), p.at(0.045, v1, wallH), p.at(0.045, v0, wallH)], IsoPal.red.alpha(fade))
            }
            F.packet(p, [(-0.06, 0), (-0.4, 0)], (f - 0.42) / 0.36, IsoPal.red)
            let x = p.at(-0.1, 0, 30)
            F.badge(p, x.x - 10, x.y - 10, "xmark", IsoPal.red)
        }
        if passes && hasTo && f > 0.85 {
            F.halo(p, gB, 0.18, IsoPal.green)
            let q = p.at(gB.0, gB.1, 5)
            F.badge(p, q.x, q.y - 60, "checkmark", IsoPal.green, r: 10)
        }
    }

    // MARK: Versus — two things people confuse

    private static let vA: UV = (-0.55, 0.55), vB: UV = (0.55, -0.55)

    private static func vsStatic(_ p: IsoPen, _ L: [String], _ col: RGBA) {
        F.node(p, vA, lab(L, 0), col, s: 0.24)
        F.node(p, vB, lab(L, 1), IsoPal.pink, s: 0.24)
        let c = p.at(0, 0, 5)
        F.badge(p, c.x, c.y - 20, "notequal", IsoPal.yellow, r: 13)
    }

    private static func vsFrame(_ p: IsoPen, _ L: [String], _ col: RGBA, _ t: Double) {
        let on = Int(t / 1.8) % 2
        F.halo(p, on == 0 ? vA : vB, 0.24, on == 0 ? col : IsoPal.pink)
    }

    // MARK: Fanout — one to many; results come back out of order

    private static let fnS: UV = (-0.78, 0.38), fnH: UV = (-0.78, -0.38)
    private static let fnT: [UV] = [-0.78, -0.26, 0.26, 0.78].map { (CGFloat(0.48), CGFloat($0)) }
    private static var fnRoutes: [[UV]] { fnT.map { [fnH, (0.02, fnH.1), (0.02, $0.1), $0] } }

    private static func fanStatic(_ p: IsoPen, _ L: [String], _ col: RGBA) {
        F.lane(p, [fnS, fnH], col)
        for r in fnRoutes { F.lane(p, r, IsoPal.green) }
        F.node(p, fnS, lab(L, 0), col, s: 0.15)
        O.pad(p, fnH.0, fnH.1, 0.2, IsoPal.yellow)
        O.hub(p, fnH.0, fnH.1, IsoPal.yellow, s: 0.15, h: 40)
        let hl = p.at(fnH.0 + 0.2, fnH.1 + 0.2, 0)
        p.text(hl.x, hl.y + 13, lab(L, 1), IsoPal.yellow, 9)
        for (i, q) in fnT.enumerated() {
            O.pad(p, q.0, q.1, 0.12, IsoPal.green)
            O.rack(p, q.0, q.1, IsoPal.green, h: 30, s: 0.07)
            let n = p.at(q.0 + 0.12, q.1, 0)
            p.text(n.x + 6, n.y + 2, "#\(i + 1)", RGBA(1, 1, 1, 0.6), 8, .left)
        }
        let last = p.at(fnT[3].0 + 0.12, fnT[3].1 + 0.12, 0)
        p.text(last.x + 10, last.y + 14, "\(lab(L, 2)) ×4", IsoPal.green, 9)
        if !lab(L, 3).isEmpty {
            let s = p.at(fnS.0, fnS.1, 5)
            p.text(s.x, s.y - 46, lab(L, 3), IsoPal.cyan, 9)
        }
    }

    private static func fanFrame(_ p: IsoPen, _ L: [String], _ col: RGBA, _ t: Double) {
        let rs = fnRoutes
        for (i, r) in rs.enumerated() {
            let f = ph(t + Double(i) * 0.37, 2.4)
            if f < 0.25 { F.packet(p, [fnS, fnH], f / 0.25, IsoPal.yellow) }
            else if f < 0.5 { F.packet(p, r, (f - 0.25) / 0.25, IsoPal.yellow) }
            else if f < 0.6 { F.halo(p, fnT[i], 0.12, IsoPal.green) }
        }
        guard !lab(L, 3).isEmpty else { return }
        // Results return in a different order (#3, #1, #4, #2) and are matched by their tag.
        let f = ph(t, 4.8)
        let s = p.at(fnS.0, fnS.1, 5)
        for (slot, i) in [2, 0, 3, 1].enumerated() {
            let start = 0.45 + CGFloat(slot) * 0.11, g = (f - start) / 0.12
            if g > 0 && g < 1 { F.packet(p, rev(rs[i]) + [fnS], g, IsoPal.cyan, "#\(i + 1)") }
            if f > start + 0.12 { p.text(s.x - 30, s.y + 44 + CGFloat(slot) * 10, "#\(i + 1) ✓", IsoPal.cyan, 8, .left) }
        }
    }

    // MARK: Surge — everything at once; the victim overloads

    private static let sC: UV = (-0.78, 0), sV: UV = (0.62, 0)

    private static func surgeLanes() -> [[UV]] { (-2...2).map { k in [(sC.0 + 0.2, CGFloat(k) * 0.08), (sV.0 - 0.2, CGFloat(k) * 0.08)] } }

    private static func surgeStatic(_ p: IsoPen, _ L: [String], _ col: RGBA) {
        for r in surgeLanes() { F.lane(p, r, IsoPal.orange.alpha(0.5)) }
        F.node(p, sC, lab(L, 0), IsoPal.orange, s: 0.2)
        O.pad(p, sV.0, sV.1, 0.2, IsoPal.purple)
        let l = p.at(sV.0 + 0.2, sV.1 + 0.2, 0)
        p.text(l.x, l.y + 13, lab(L, 1), IsoPal.purple, 9)
    }

    private static func surgeFrame(_ p: IsoPen, _ L: [String], _ col: RGBA, _ t: Double) {
        let f = ph(t, 3.6), storm = f > 0.35, load = storm ? min(1, (f - 0.35) / 0.35) : 0.12
        let shake: CGFloat = storm && load > 0.8 ? CGFloat(2.5 * sin(t * 50)) : 0
        p.cg.saveGState()
        p.cg.translateBy(x: shake, y: 0)
        O.rack(p, sV.0, sV.1, load > 0.8 ? IsoPal.red : IsoPal.purple, h: 44, s: 0.12)
        p.cg.restoreGState()
        for (k, r) in surgeLanes().enumerated() {
            if storm {
                for j in 0..<2 { F.packet(p, r, ph(t * 1.6 + Double(k) * 0.13 + Double(j) * 0.5, 0.9), IsoPal.orange) }
            } else if k == 2 {
                F.packet(p, r, f / 0.35, IsoPal.green)
            }
        }
        let m = p.at(sV.0, sV.1, 70), w: CGFloat = 44
        p.poly([CGPoint(x: m.x - w / 2, y: m.y), CGPoint(x: m.x + w / 2, y: m.y), CGPoint(x: m.x + w / 2, y: m.y + 6), CGPoint(x: m.x - w / 2, y: m.y + 6)], RGBA(1, 1, 1, 0.12))
        p.poly([CGPoint(x: m.x - w / 2, y: m.y), CGPoint(x: m.x - w / 2 + w * load, y: m.y), CGPoint(x: m.x - w / 2 + w * load, y: m.y + 6), CGPoint(x: m.x - w / 2, y: m.y + 6)],
               load > 0.8 ? IsoPal.red : IsoPal.yellow)
        if load > 0.8 { F.badge(p, m.x, m.y - 16, "xmark", IsoPal.red, r: 10) }
    }

    // MARK: Dedupe — the same message twice; the key makes the repeat harmless

    private static let dS: UV = (-0.8, 0), dK: UV = (0, 0), dT: UV = (0.75, 0)

    private static func ddStatic(_ p: IsoPen, _ L: [String], _ col: RGBA) {
        F.lane(p, [dS, dK], IsoPal.yellow)
        F.lane(p, [dK, dT], IsoPal.green)
        O.pad(p, dS.0, dS.1, 0.17, IsoPal.yellow); O.envelope(p, dS.0, dS.1)
        var l = p.at(dS.0 + 0.17, dS.1 + 0.17, 0); p.text(l.x, l.y + 13, lab(L, 0), IsoPal.yellow, 9)
        O.pad(p, dK.0, dK.1, 0.19, IsoPal.cyan); O.scanner(p, dK.0, dK.1, IsoPal.cyan)
        l = p.at(dK.0 + 0.19, dK.1 + 0.19, 0); p.text(l.x, l.y + 13, lab(L, 1), IsoPal.cyan, 9)
        O.pad(p, dT.0, dT.1, 0.17, IsoPal.green); O.clipboard(p, dT.0, dT.1)
    }

    private static func ddFrame(_ p: IsoPen, _ L: [String], _ col: RGBA, _ t: Double) {
        let f = ph(t, 4.4)
        if f < 0.22 { F.packet(p, [dS, dK], f / 0.22, IsoPal.yellow, "1ST") }
        else if f < 0.42 { F.packet(p, [dK, dT], (f - 0.22) / 0.2, IsoPal.green, "1ST") }
        if f > 0.42 { let q = p.at(dT.0, dT.1, 5); F.badge(p, q.x, q.y - 48, "checkmark", IsoPal.green, r: 10) }
        if f > 0.45 && f < 0.65 { F.packet(p, [dS, dK], (f - 0.45) / 0.2, IsoPal.yellow, "2ND") }
        if f > 0.65 && f < 0.95 {
            F.halo(p, dK, 0.19, IsoPal.cyan)
            F.packet(p, [dK, dS], (f - 0.65) / 0.3, IsoPal.cyan, "SAME")
        }
    }

    // MARK: Loop — steps that repeat

    private static let loopC: [UV] = [(-0.62, -0.62), (0.62, -0.62), (0.62, 0.62), (-0.62, 0.62)]

    private static func loopStatic(_ p: IsoPen, _ L: [String], _ col: RGBA) {
        F.lane(p, loopC + [loopC[0]], col)
        for i in 0..<max(1, min(L.count, 4)) { F.node(p, loopC[i], lab(L, i), col, s: 0.17) }
        p.symbol("arrow.triangle.2.circlepath", p.at(0, 0, 14), 20, col.alpha(0.5), squash: 0.6)
    }

    private static func loopFrame(_ p: IsoPen, _ L: [String], _ col: RGBA, _ t: Double) {
        let n = max(1, min(L.count, 4)), f = ph(t, 4.8)
        F.packet(p, loopC + [loopC[0]], f, IsoPal.yellow)
        let seg = Int(f * 4) % 4
        if seg < n { F.halo(p, loopC[seg], 0.17, IsoPal.yellow) }
    }

    // MARK: Layers — stacked tiers, each with its own icon

    private static let layerColors = [IsoPal.cyan, IsoPal.pink, IsoPal.purple, IsoPal.yellow]
    private static let ls: CGFloat = 0.34

    private static func layerLifts(_ L: [String]) -> [CGFloat] {
        let n = max(1, min(L.count, 4))
        return (0..<n).map { i in -22 + CGFloat(n - 1 - i) * 30 + CGFloat(4 - n) * 12 }
    }

    private static func slab(_ p: IsoPen, _ lift: CGFloat) -> [CGPoint] {
        [p.at(-ls, -ls, lift + 9), p.at(ls, -ls, lift + 9), p.at(ls, ls, lift + 9), p.at(-ls, ls, lift + 9)]
    }

    private static func layersStatic(_ p: IsoPen, _ L: [String], _ col: RGBA) {
        let lifts = layerLifts(L)
        for i in stride(from: lifts.count - 1, through: 0, by: -1) {
            let c = layerColors[i % 4], lift = lifts[i]
            p.box(-ls, -ls, ls, ls, 9, top: c.alpha(0.35), left: c.shade(0.7).alpha(0.9), right: c.shade(0.5).alpha(0.9), lift: lift, edge: c)
            p.stroke(slab(p, lift), c, 1.3)
            let d = p.at(0, 0, lift + 9)
            p.oval(d.x, d.y, 16, 8, IsoPal.ink.alpha(0.85))
            p.stroke(p.ell(d.x, d.y, 16, 8, 0, 2 * .pi, 30), c, 1.3)
            p.symbol(NodeIcon.symbol(for: lab(L, i)), d, 10, c, squash: 0.55)
            let e = p.at(ls, ls, lift + 4)
            p.line(CGPoint(x: e.x + 4, y: e.y), CGPoint(x: e.x + 22, y: e.y), c.alpha(0.7), 1)
            p.text(e.x + 26, e.y + 3, lab(L, i), c, 9, .left)
        }
    }

    private static func layersFrame(_ p: IsoPen, _ L: [String], _ col: RGBA, _ t: Double) {
        let lifts = layerLifts(L), n = lifts.count, f = ph(t, 1.3 * Double(n)), act = min(Int(f * CGFloat(n)), n - 1)
        let pts = slab(p, lifts[act])
        p.poly(pts, IsoPal.yellow.alpha(0.18))
        p.stroke(pts, IsoPal.yellow, 2.2)
        // A request travels down through the layers.
        let top = lifts[0] + 9, bottom = lifts[n - 1] + 9
        let y = n > 1 ? top + 4 - (top - bottom) * (f * CGFloat(n)).truncatingRemainder(dividingBy: CGFloat(n)) / CGFloat(n - 1) : top
        let q = p.at(0.26, -0.26, y)
        p.glow(q.x, q.y, 10, 6, IsoPal.yellow, 4)
        p.oval(q.x, q.y, 4, 2.4, IsoPal.yellow.mix(IsoPal.white, 0.3))
    }

    // MARK: Cache — memory first, the database only on a miss

    private static let cA: UV = (-0.75, 0.42), cC: UV = (-0.05, -0.28), cD: UV = (0.72, -0.28)
    private static let c1: [UV] = [cA, (cA.0, cC.1), cC], c2: [UV] = [cC, cD]

    private static func cacheStatic(_ p: IsoPen, _ L: [String], _ col: RGBA) {
        F.lane(p, c1, IsoPal.green)
        F.lane(p, c2, IsoPal.orange)
        F.node(p, cA, lab(L, 0), col, s: 0.18)
        F.node(p, cC, lab(L, 1).isEmpty ? "CACHE" : lab(L, 1), IsoPal.green, s: 0.2)
        if !lab(L, 2).isEmpty { F.node(p, cD, lab(L, 2), IsoPal.purple, s: 0.18) }
    }

    private static func cacheFrame(_ p: IsoPen, _ L: [String], _ col: RGBA, _ t: Double) {
        let f = ph(t, 6)
        if f < 0.55 {
            let g = f / 0.55
            if g < 0.2 { F.packet(p, c1, g / 0.2, IsoPal.orange, "GET") }
            else if g < 0.4 {
                let q = p.at(cC.0, cC.1, 5)
                F.badge(p, q.x + 30, q.y - 40, "scissors", IsoPal.orange, r: 10)
                F.packet(p, c2, (g - 0.2) / 0.2, IsoPal.orange, "MISS")
            } else if g < 0.7 {
                F.halo(p, cD, 0.18, IsoPal.purple)
                F.packet(p, rev(c2), (g - 0.4) / 0.3, IsoPal.purple)
            } else {
                F.packet(p, rev(c1), (g - 0.7) / 0.3, IsoPal.purple)
            }
        } else {
            let g = (f - 0.55) / 0.45
            if g < 0.5 { F.packet(p, c1, g / 0.5, IsoPal.green, "GET") }
            else { F.halo(p, cC, 0.2, IsoPal.green); F.packet(p, rev(c1), (g - 0.5) / 0.5, IsoPal.green, "HIT") }
        }
    }

    // MARK: Queue — buffer work, park failures

    private static let qP: UV = (-0.82, -0.35), qW: UV = (0.72, -0.35), qD: UV = (0.72, 0.55)
    private static let qU0: CGFloat = -0.5, qU1: CGFloat = 0.38

    private static func queueStatic(_ p: IsoPen, _ L: [String], _ col: RGBA) {
        F.lane(p, [qP, (qU0, qP.1)], col)
        F.lane(p, [(qU1, qW.1), qW], IsoPal.green)
        if !lab(L, 3).isEmpty { F.lane(p, [qW, qD], IsoPal.red) }
        F.node(p, qP, lab(L, 0), col, s: 0.16)
        O.conveyor(p, qU0, qU1, qP.1)
        let l = p.at((qU0 + qU1) / 2, qP.1 + 0.1, 0)
        p.text(l.x, l.y + 14, lab(L, 1), IsoPal.yellow, 9)
        if !lab(L, 2).isEmpty { F.node(p, qW, lab(L, 2), IsoPal.green, s: 0.16) }
        if !lab(L, 3).isEmpty {
            O.pad(p, qD.0, qD.1, 0.14, IsoPal.red)
            O.bin(p, qD.0, qD.1)
            let d = p.at(qD.0 + 0.14, qD.1 + 0.14, 0)
            p.text(d.x, d.y + 13, lab(L, 3), IsoPal.red, 9)
        }
    }

    private static func queueFrame(_ p: IsoPen, _ L: [String], _ col: RGBA, _ t: Double) {
        let cycle = Int(t / 3.6), f = ph(t, 3.6), fails = !lab(L, 3).isEmpty && cycle % 3 == 2, hasWorker = !lab(L, 2).isEmpty
        let depth = 1 + cycle % 4
        for i in 0..<depth {   // parcels waiting on the belt, nearest the worker first
            O.parcel(p, qU1 - 0.08 - CGFloat(i) * 0.17, qP.1, fails && i == 0 ? IsoPal.red : IsoPal.yellow, lift: 16)
        }
        if f < 0.3 {
            F.packet(p, [qP, (qU0, qP.1)], f / 0.3, IsoPal.yellow, "MSG")
        } else if f < 0.58 && hasWorker {
            F.packet(p, [(qU1, qW.1), qW], (f - 0.3) / 0.28, fails ? IsoPal.red : IsoPal.yellow, "MSG")
        } else if fails && f < 0.9 {
            F.packet(p, [qW, qD], (f - 0.58) / 0.32, IsoPal.red)
            let q = p.at(qW.0, qW.1, 5)
            F.badge(p, q.x - 26, q.y - 40, "xmark", IsoPal.red, r: 9)
        } else if !fails && hasWorker {
            let q = p.at(qW.0, qW.1, 5)
            F.badge(p, q.x, q.y - 64, "checkmark", IsoPal.green, r: 10)
        }
    }

    // MARK: Split — a balancer spreads requests

    private static let spU: UV = (-0.78, 0.38), spL: UV = (-0.78, -0.38)
    private static let spS: [UV] = [-0.66, 0, 0.66].map { (CGFloat(0.48), CGFloat($0)) }
    private static var spRoutes: [[UV]] { spS.map { [spL, (0.02, spL.1), (0.02, $0.1), $0] } }

    private static func splitStatic(_ p: IsoPen, _ L: [String], _ col: RGBA) {
        F.lane(p, [spU, spL], col)
        for r in spRoutes { F.lane(p, r, IsoPal.green) }
        F.node(p, spU, lab(L, 0), col, s: 0.17)
        O.pad(p, spL.0, spL.1, 0.2, IsoPal.yellow)
        O.hub(p, spL.0, spL.1, IsoPal.yellow, s: 0.15, h: 36)
        let hl = p.at(spL.0 + 0.2, spL.1 + 0.2, 0)
        p.text(hl.x, hl.y + 13, lab(L, 1), IsoPal.yellow, 9)
        var kind = IsoKind.of(lab(L, 2))
        if kind == .hub || kind == .icon { kind = .rack }
        for (i, q) in spS.enumerated() {
            O.pad(p, q.0, q.1, 0.14, IsoPal.green)
            if kind == .rack { O.rack(p, q.0, q.1, IsoPal.green, h: 34, s: 0.08) } else { O.draw(kind, p, q.0, q.1, IsoPal.green, label: lab(L, 2)) }
            let n = p.at(q.0 + 0.14, q.1, 0)
            p.text(n.x + 6, n.y + 2, "#\(i + 1)", RGBA(1, 1, 1, 0.6), 8, .left)
        }
        let last = p.at(spS[2].0 + 0.14, spS[2].1 + 0.14, 0)
        p.text(last.x + 10, last.y + 14, lab(L, 2), IsoPal.green, 9)
    }

    private static func splitFrame(_ p: IsoPen, _ L: [String], _ col: RGBA, _ t: Double) {
        let f = ph(t, 2.6), target = Int(t / 2.6) % 3
        if f < 0.4 {
            F.packet(p, [spU, spL], f / 0.4, IsoPal.yellow)
        } else {
            F.packet(p, spRoutes[target], (f - 0.4) / 0.55, IsoPal.yellow)
            if f > 0.9 { F.halo(p, spS[target], 0.14, IsoPal.green) }
        }
    }

    // MARK: Growth — values rising over time (one label = axis caption, several = named columns)

    private static func growthCount(_ L: [String]) -> (named: Bool, n: Int) {
        let named = L.count > 1
        return (named, named ? min(L.count, 5) : 6)
    }

    private static func growthU(_ i: Int, _ n: Int) -> CGFloat { -0.75 + 1.5 * CGFloat(i) / CGFloat(max(n - 1, 1)) }

    private static func growthStatic(_ p: IsoPen, _ L: [String], _ col: RGBA) {
        let (named, n) = growthCount(L)
        p.line(p.at(-0.85, 0.35, 5), p.at(0.85, 0.35, 5), RGBA(1, 1, 1, 0.3), 1)
        for i in 0..<n {
            let u = growthU(i, n)
            O.pad(p, u, 0.15, 0.09, IsoPal.yellow)
            if named { let q = p.at(u + 0.09, 0.24, 0); p.text(q.x, q.y + 12, L[i], RGBA(1, 1, 1, 0.8), 8) }
        }
        if !named { let q = p.at(0.2, 0.35, 0); p.text(q.x, q.y + 22, lab(L, 0) + " →", RGBA(1, 1, 1, 0.7), 9) }
    }

    private static func growthFrame(_ p: IsoPen, _ L: [String], _ col: RGBA, _ t: Double) {
        let (_, n) = growthCount(L), f = ph(t, 6), maxH: CGFloat = 120
        for i in 0..<n {
            let u = growthU(i, n)
            let grow = pow(1.55, CGFloat(i)) / pow(1.55, CGFloat(n - 1))
            let shown = min(1, max(0, f * CGFloat(n) * 1.2 - CGFloat(i)))
            let h = maxH * grow * shown
            if h > 1 { p.box(u - 0.065, 0.085, u + 0.065, 0.215, h, top: RGBA(1, 0.9, 0.4), left: RGBA(1, 0.72, 0.2), right: RGBA(0.8, 0.45, 0.1), lift: 5) }
        }
    }

    // MARK: Scale — a trade-off on a balance

    private static func scaleStatic(_ p: IsoPen, _ L: [String], _ col: RGBA) {
        p.shadow(0, 0, 0.2)
        p.box(-0.12, -0.12, 0.12, 0.12, 10, top: RGBA(0.5, 0.52, 0.66), left: RGBA(0.38, 0.4, 0.52), right: RGBA(0.26, 0.28, 0.38))
        p.box(-0.05, -0.05, 0.05, 0.05, 62, top: RGBA(0.6, 0.62, 0.76), left: RGBA(0.45, 0.47, 0.6), right: RGBA(0.3, 0.32, 0.42), lift: 10)
    }

    private static func scaleFrame(_ p: IsoPen, _ L: [String], _ col: RGBA, _ t: Double) {
        let tilt = CGFloat(sin(t * 1.1) * 0.16)
        let piv = p.at(0, 0, 76), half: CGFloat = min(118, p.W * 0.33)
        let lp = CGPoint(x: piv.x - half * cos(tilt), y: piv.y + half * sin(tilt))
        let rp = CGPoint(x: piv.x + half * cos(tilt), y: piv.y - half * sin(tilt))
        p.line(lp, rp, RGBA(0.85, 0.85, 0.95), 3.4)
        p.oval(piv.x, piv.y, 4, 4, IsoPal.yellow)
        for (q, label, c, active) in [(lp, lab(L, 0), col, tilt > 0.05), (rp, lab(L, 1), IsoPal.pink, tilt < -0.05)] {
            p.line(q, CGPoint(x: q.x, y: q.y + 22), RGBA(0.8, 0.8, 0.9, 0.8), 1)
            // Each pan (pad + object) is a cached sprite, moved with the beam.
            let sprite = IsoSprites.pan(label: label, color: c, lit: active, scale: p.a)
            let size = sprite.size
            sprite.draw(in: CGRect(x: q.x - size.width / 2, y: q.y + 22 - IsoSprites.panAnchorY, width: size.width, height: size.height))
            p.text(q.x, q.y + 58, label, c, 9)
        }
    }
}

/// Small cached sprites for objects that move in a frame (balance pans).
enum IsoSprites {
    private static let cache = NSCache<NSString, UIImage>()
    static let panSize = CGSize(width: 110, height: 100)
    static let panAnchorY: CGFloat = 70   // where the pad's centre sits inside the sprite

    static func pan(label: String, color: RGBA, lit: Bool, scale: CGFloat) -> UIImage {
        let key = "pan|\(label)|\(color.key)|\(lit)|\(Int(scale))" as NSString
        if let hit = cache.object(forKey: key) { return hit }
        let format = UIGraphicsImageRendererFormat.preferred()
        format.opaque = false
        let img = UIGraphicsImageRenderer(size: panSize, format: format).image { ctx in
            let p = IsoPen(ctx.cgContext, size: panSize, scale: scale, origin: CGPoint(x: panSize.width / 2, y: panAnchorY))
            IsoObjects.pad(p, 0, 0, 0.14, color, lit: lit)
            let kind = IsoKind.of(label)
            if kind == .hub { IsoObjects.hub(p, 0, 0, color, s: 0.1, h: 26) } else { IsoObjects.draw(kind, p, 0, 0, color, label: label) }
        }
        cache.setObject(img, forKey: key)
        return img
    }
}
