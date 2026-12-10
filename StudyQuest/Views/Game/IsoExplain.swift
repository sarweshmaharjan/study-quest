import SwiftUI
import UIKit

// Isometric explanation diagrams. Same art direction as the castles: everything stands on a glowing
// pad on a dark floor grid, wires run along the grid with right-angle turns, and packets carry
// their label. Spec + preview: tools/explain_preview.py (pycairo mirror of this file).
//
// Performance: each scene is split into a STATIC layer (floor, pads, objects, wires, labels) that is
// drawn once with Core Graphics and cached as an image, and a FRAME layer (packets, highlights,
// badges) that is the only thing redrawn, at 30 fps, by a Canvas.

// MARK: - Palette

enum IsoPal {
    static let cyan = RGBA(Theme.neonCyan), pink = RGBA(Theme.neonPink), yellow = RGBA(Theme.neonYellow)
    static let green = RGBA(Theme.neonGreen), purple = RGBA(Theme.neonPurple), orange = RGBA(Theme.neonOrange)
    static let red = RGBA(Theme.neonRed), white = RGBA(1, 1, 1), ink = RGBA(0.03, 0.03, 0.10)

    static func outcome(_ k: OutcomeKind) -> RGBA { RGBA(k.color) }

    /// Plain glyph for an outcome badge (the badge draws the circle).
    static func glyph(_ k: OutcomeKind) -> String {
        switch k {
        case .done: return "checkmark"
        case .tool: return "gearshape.fill"
        case .cut: return "scissors"
        case .stop: return "xmark"
        case .pause: return "pause.fill"
        case .fork: return "arrow.triangle.branch"
        case .plain: return "circle.fill"
        }
    }
}

extension RGBA {
    func mix(_ t: RGBA, _ k: CGFloat) -> RGBA { blend(t, k) }
}

// MARK: - Pen

/// Core Graphics painter for iso diagrams. Ground point (u, v) in [-1, 1]; h = pixels above the floor.
final class IsoPen {
    let cg: CGContext
    let W: CGFloat, H: CGFloat, cx: CGFloat, a: CGFloat, b: CGFloat, y0: CGFloat, k: CGFloat

    init(_ cg: CGContext, size: CGSize, scale: CGFloat? = nil, origin: CGPoint? = nil) {
        self.cg = cg
        W = size.width; H = size.height
        a = scale ?? size.width * 0.6
        b = a * 0.5; k = a / 2
        cx = origin?.x ?? size.width / 2
        y0 = origin?.y ?? size.height * 0.53
    }

    func at(_ u: CGFloat, _ v: CGFloat, _ h: CGFloat = 0) -> CGPoint {
        CGPoint(x: cx + (u - v) * a / 2, y: y0 + (u + v) * b / 2 - h)
    }

    func rr(_ ru: CGFloat) -> CGFloat { ru * k * 1.414 }

    private func cgPath(_ pts: [CGPoint]) -> CGPath {
        let p = CGMutablePath()
        p.addLines(between: pts)
        p.closeSubpath()
        return p
    }

    func poly(_ pts: [CGPoint], _ c: RGBA, edge: RGBA? = nil, w: CGFloat = 0.7) {
        guard pts.count > 2 else { return }
        cg.addPath(cgPath(pts))
        cg.setFillColor(c.cg)
        if let edge {
            cg.setStrokeColor(edge.cg)
            cg.setLineWidth(w)
            cg.setLineJoin(.round)
            cg.drawPath(using: .fillStroke)
        } else {
            cg.fillPath()
        }
    }

    func stroke(_ pts: [CGPoint], _ c: RGBA, _ w: CGFloat, closed: Bool = true) {
        guard pts.count > 1 else { return }
        if closed { cg.addPath(cgPath(pts)) } else { cg.addLines(between: pts) }
        cg.setStrokeColor(c.cg)
        cg.setLineWidth(w)
        cg.setLineJoin(.round)
        cg.strokePath()
    }

    func grad(_ pts: [CGPoint], _ stops: [(CGFloat, RGBA)], _ p1: CGPoint, _ p2: CGPoint, edge: RGBA? = nil) {
        guard pts.count > 2,
              let g = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: stops.map { $0.1.cg } as CFArray,
                                 locations: stops.map { $0.0 }) else { return }
        let path = cgPath(pts)
        cg.saveGState()
        cg.addPath(path)
        cg.clip()
        cg.drawLinearGradient(g, start: p1, end: p2, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        cg.restoreGState()
        if let edge {
            cg.addPath(path)
            cg.setStrokeColor(edge.cg)
            cg.setLineWidth(0.7)
            cg.strokePath()
        }
    }

    func grad(_ pts: [CGPoint], _ c1: RGBA, _ p1: CGPoint, _ c2: RGBA, _ p2: CGPoint, edge: RGBA? = nil) {
        grad(pts, [(0, c1), (1, c2)], p1, p2, edge: edge)
    }

    func line(_ a: CGPoint, _ b: CGPoint, _ c: RGBA, _ w: CGFloat = 1) {
        cg.move(to: a)
        cg.addLine(to: b)
        cg.setStrokeColor(c.cg)
        cg.setLineWidth(w)
        cg.setLineCap(.round)
        cg.strokePath()
    }

    func ell(_ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat, _ a0: CGFloat, _ a1: CGFloat, _ n: Int = 20) -> [CGPoint] {
        (0...n).map { i in
            let t = a0 + (a1 - a0) * CGFloat(i) / CGFloat(n)
            return CGPoint(x: x + rx * cos(t), y: y + ry * sin(t))
        }
    }

    func oval(_ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat, _ c: RGBA) {
        cg.setFillColor(c.cg)
        cg.fillEllipse(in: CGRect(x: x - rx, y: y - ry, width: rx * 2, height: ry * 2))
    }

    func ring(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ c: RGBA, _ w: CGFloat) {
        cg.setStrokeColor(c.cg)
        cg.setLineWidth(w)
        cg.strokeEllipse(in: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2))
    }

    /// Soft glow from stacked translucent ovals (no blur filter).
    func glow(_ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat, _ c: RGBA, _ layers: Int = 5) {
        for i in stride(from: layers, through: 1, by: -1) {
            let f = CGFloat(i) / CGFloat(layers)
            oval(x, y, rx * f, ry * f, c.alpha(c.a * 0.22 * (1 - f) + 0.02))
        }
    }

    func shadow(_ u: CGFloat, _ v: CGFloat, _ ru: CGFloat, _ h: CGFloat = 0) {
        let p = at(u, v, h), r = rr(ru)
        for i in stride(from: 6, through: 1, by: -1) {
            let f = CGFloat(i) / 6
            oval(p.x + 3, p.y + 2, r * (0.9 + f * 0.5), r * 0.5 * (0.9 + f * 0.5), RGBA(0, 0, 0, 0.07))
        }
    }

    enum Anchor { case center, left }

    /// Monospaced label with a 1 px drop shadow. y is the baseline.
    func text(_ x: CGFloat, _ y: CGFloat, _ s: String, _ c: RGBA = RGBA(1, 1, 1, 0.92), _ size: CGFloat = 9, _ anchor: Anchor = .center) {
        guard !s.isEmpty else { return }
        let font = UIFont.monospacedSystemFont(ofSize: size, weight: .black)
        let str = s as NSString
        let w = str.size(withAttributes: [.font: font]).width
        let x0 = anchor == .left ? x : x - w / 2
        let top = y - font.ascender
        str.draw(at: CGPoint(x: x0 + 1, y: top + 1), withAttributes: [.font: font, .foregroundColor: UIColor(white: 0, alpha: 0.55)])
        str.draw(at: CGPoint(x: x0, y: top), withAttributes: [.font: font, .foregroundColor: UIColor(cgColor: c.cg)])
    }

    /// SF Symbol, tinted, centred on c. squash < 1 lays it flat on the floor.
    func symbol(_ name: String, _ c: CGPoint, _ size: CGFloat, _ col: RGBA, squash: CGFloat = 1) {
        let cfg = UIImage.SymbolConfiguration(pointSize: size, weight: .black)
        guard let img = UIImage(systemName: name, withConfiguration: cfg)?
            .withTintColor(UIColor(cgColor: col.cg), renderingMode: .alwaysOriginal) else { return }
        let s = img.size, h = s.height * squash
        img.draw(in: CGRect(x: c.x - s.width / 2, y: c.y - h / 2, width: s.width, height: h))
    }

    /// Label chip that rides with a packet.
    func tag(_ x: CGFloat, _ y: CGFloat, _ s: String, _ c: RGBA) {
        let font = UIFont.monospacedSystemFont(ofSize: 8.5, weight: .black)
        let w = (s as NSString).size(withAttributes: [.font: font]).width + 12
        poly([CGPoint(x: x - w / 2 - 3, y: y - 10), CGPoint(x: x + w / 2 + 3, y: y - 10), CGPoint(x: x + w / 2 + 3, y: y + 10), CGPoint(x: x - w / 2 - 3, y: y + 10)], c.alpha(0.22))
        poly([CGPoint(x: x - w / 2, y: y - 7), CGPoint(x: x + w / 2, y: y - 7), CGPoint(x: x + w / 2, y: y + 7), CGPoint(x: x - w / 2, y: y + 7)], c)
        (s as NSString).draw(at: CGPoint(x: x - w / 2 + 6, y: y - font.lineHeight / 2), withAttributes: [.font: font, .foregroundColor: UIColor(cgColor: IsoPal.ink.cg)])
    }

    /// Shaded iso box. Returns [L0, F0, R0, L1, F1, R1, B1].
    @discardableResult
    func box(_ u0: CGFloat, _ v0: CGFloat, _ u1: CGFloat, _ v1: CGFloat, _ h: CGFloat, top: RGBA, left: RGBA, right: RGBA,
             lift: CGFloat = 0, edge: RGBA? = RGBA(0, 0, 0, 0.35), hi: Bool = true, drawTop: Bool = true) -> [CGPoint] {
        let l0 = at(u0, v1, lift), f0 = at(u1, v1, lift), r0 = at(u1, v0, lift)
        let l1 = at(u0, v1, lift + h), f1 = at(u1, v1, lift + h), r1 = at(u1, v0, lift + h), b1 = at(u0, v0, lift + h)
        grad([l0, f0, f1, l1], left, CGPoint(x: 0, y: l1.y), left.shade(0.72), CGPoint(x: 0, y: l0.y), edge: edge)
        grad([f0, r0, r1, f1], right, CGPoint(x: 0, y: r1.y), right.shade(0.70), CGPoint(x: 0, y: r0.y), edge: edge)
        if drawTop { grad([b1, r1, f1, l1], top.shade(1.08), b1, top.shade(0.92), f1, edge: edge) }
        if hi {
            line(l1, f1, RGBA(1, 1, 1, 0.35), 0.8)
            line(f1, r1, RGBA(1, 1, 1, 0.22), 0.8)
        }
        return [l0, f0, r0, l1, f1, r1, b1]
    }

    @discardableResult
    func mbox(_ u0: CGFloat, _ v0: CGFloat, _ u1: CGFloat, _ v1: CGFloat, _ h: CGFloat, _ c: RGBA, lift: CGFloat = 0,
              edge: RGBA? = RGBA(0, 0, 0, 0.35)) -> [CGPoint] {
        box(u0, v0, u1, v1, h, top: c.shade(1.15), left: c, right: c.shade(0.7), lift: lift, edge: edge)
    }

    @discardableResult
    func cyl(_ u: CGFloat, _ v: CGFloat, _ ru: CGFloat, _ h: CGFloat, _ c: RGBA, lift: CGFloat = 0, top: Bool = true) -> CGPoint {
        let r = rr(ru), g = at(u, v, lift)
        let side = [CGPoint(x: g.x - r, y: g.y - h)] + ell(g.x, g.y, r, r / 2, .pi, 0) + [CGPoint(x: g.x + r, y: g.y - h)]
        grad(side, [(0, c.shade(0.95)), (0.35, c.shade(1.15)), (1, c.shade(0.55))], CGPoint(x: g.x - r, y: 0), CGPoint(x: g.x + r, y: 0),
             edge: RGBA(0, 0, 0, 0.35))
        if top { poly(ell(g.x, g.y - h, r, r / 2, 0, 2 * .pi, 32), c.shade(1.2), edge: RGBA(0, 0, 0, 0.3)) }
        return CGPoint(x: g.x, y: g.y - h)
    }
}

// MARK: - Objects

/// The 3D object a label is drawn as. Common nouns get a detailed object; anything else gets an icon
/// tile with the label's SF Symbol (NodeIcon), so every label draws something sensible.
enum IsoKind: String, CaseIterable {
    case ram, bin, envelope, conveyor, shield, database, bucket, chip, hub, people, person, laptop, rack, coins, calendar, cone, clipboard,
         signpost, target, paper, icon

    private static let rules: [(IsoKind, [String])] = [
        (.ram, ["CACHE", "REDIS", "DAX", "MEMCACHED", "ELASTICACHE"]),
        (.bin, ["DLQ"]),
        (.conveyor, ["QUEUE", "SQS", "KAFKA", "STREAM", "KINESIS", "BUFFER", "BACKLOG", "FIFO"]),
        (.shield, ["IAM", "POLICY", "SCP", "GUARD", "GUARDRAIL", "WAF", "SG", "SECURITY", "KMS", "KEY", "SECRET", "SECRETS", "JWT", "TOKEN",
                   "PERMISSION", "PERMISSIONS", "CONTROL", "ISOLATION"]),
        (.database, ["DB", "DATABASE", "RDS", "AURORA", "DYNAMODB", "TABLE", "SQL", "PRIMARY", "REPLICA", "STANDBY", "LEDGER", "WAREHOUSE",
                     "REDSHIFT", "ATHENA", "RELATIONAL", "STORE"]),
        (.bucket, ["S3", "BUCKET", "STORAGE", "EBS", "EFS", "ARCHIVE", "GLACIER", "BACKUP", "SNAPSHOT"]),
        (.chip, ["MODEL", "CLAUDE", "LLM", "AGENT", "AI", "SUBAGENT"]),
        (.hub, ["API", "GATEWAY", "ALB", "NLB", "ELB", "LB", "BALANCER", "ROUTER", "PROXY", "BROKER", "EVENTBRIDGE", "SNS", "HUB",
                "ORCHESTRATOR", "ENDPOINT", "CLOUDFRONT", "EDGE", "CDN"]),
        (.envelope, ["EMAIL", "MAIL", "MESSAGE", "NOTIFY", "NOTIFICATION", "INVITE"]),
        (.people, ["USERS", "TEAM", "PEOPLE", "CUSTOMERS", "STAKEHOLDERS", "STAKEHOLDER", "PEERS"]),
        (.person, ["YOU", "USER", "HUMAN", "LEAD", "ENGINEER", "REVIEWER", "MANAGER", "CUSTOMER", "ADMIN", "OWNER", "WRITER", "ANALYST",
                   "PRINCIPAL", "DRIVER"]),
        (.laptop, ["CLIENT", "APP", "BROWSER", "FRONTEND", "CALLER", "SENDER", "PUBLISHER", "PHONE", "MOBILE"]),
        (.rack, ["SERVER", "SERVICE", "SERVICES", "WORKER", "WORKERS", "LAMBDA", "EC2", "CONTAINER", "BACKEND", "HOST", "NODE", "INSTANCE",
                 "CONSUMER", "PRODUCER", "FUNCTION", "ECS", "EKS", "FARGATE", "SYSTEM", "TARGETS", "RUNNER", "MONOLITH", "WORKLOAD", "ORIGIN"]),
        (.coins, ["MONEY", "COST", "BILL", "PAYMENT", "FEE", "FEES", "TAX", "BUDGET", "SAVINGS", "SPEND", "LOAN", "DEBT", "INCOME", "PRICE",
                  "CASH", "FUND", "FUNDS"]),
        (.calendar, ["MONTH", "YEAR", "WEEK", "DAY", "TIME", "DEADLINE", "MILESTONE", "SCHEDULE", "TTL"]),
        (.cone, ["RISK", "RISKS", "PROBLEM", "FAIL", "FAILURE", "ERROR", "INCIDENT", "BLAST", "OUTAGE", "THREAT", "BUG"]),
        (.clipboard, ["TEST", "TESTS", "EVAL", "EVALS", "CHECK", "VERIFY", "DONE", "PASS", "RETEST", "SCORE", "GRADER"]),
        (.signpost, ["DECISION", "DECIDE", "OPTIONS", "CHOOSER", "CHOICE", "OPTION"]),
        (.target, ["GOAL", "GOALS", "TARGET", "OUTCOME", "IMPACT", "OBJECTIVE"]),
        (.paper, ["DOC", "FILE", "LOG", "LOGS", "REPORT", "ADR", "RFC", "SPEC", "NOTE", "NOTES", "SUMMARY", "PROMPT", "SCHEMA", "TEMPLATE",
                  "RULES", "RULE", "CONTEXT", "PLAN", "ROADMAP", "SCOPE", "DESIGN", "REVIEW", "COMMENT", "ANSWER", "OUTPUT", "RESULT",
                  "REQUIREMENTS", "GLOSSARY", "CLOUDTRAIL"]),
    ]

    static func of(_ label: String) -> IsoKind {
        let up = label.uppercased()
        let tokens = Set(up.split { !$0.isLetter && !$0.isNumber && $0 != "." && $0 != "_" && $0 != "-" }.map(String.init))
        for (kind, words) in rules where words.contains(where: { tokens.contains($0) || ($0.count >= 5 && up.contains($0)) }) {
            return kind
        }
        return .icon
    }
}

enum IsoObjects {
    static let lift: CGFloat = 5

    static func pad(_ p: IsoPen, _ u: CGFloat, _ v: CGFloat, _ s: CGFloat, _ col: RGBA, lit: Bool = false) {
        p.shadow(u, v, s * 0.9)
        p.box(u - s, v - s, u + s, v + s, 5, top: RGBA(0.13, 0.15, 0.28), left: RGBA(0.10, 0.11, 0.22), right: RGBA(0.06, 0.07, 0.15), hi: false)
        p.stroke([p.at(u - s, v - s, 5), p.at(u + s, v - s, 5), p.at(u + s, v + s, 5), p.at(u - s, v + s, 5)], col.alpha(0.95), 1.4)
        let i = s * 0.78
        p.poly([p.at(u - i, v - i, 5), p.at(u + i, v - i, 5), p.at(u + i, v + i, 5), p.at(u - i, v + i, 5)], col.alpha(lit ? 0.3 : 0.10))
        p.line(p.at(u - s, v + s, 2.5), p.at(u + s, v + s, 2.5), col.alpha(0.45), 1.2)
        p.line(p.at(u + s, v + s, 2.5), p.at(u + s, v - s, 2.5), col.alpha(0.3), 1.2)
    }

    static func draw(_ kind: IsoKind, _ p: IsoPen, _ u: CGFloat, _ v: CGFloat, _ col: RGBA, label: String) {
        switch kind {
        case .laptop: laptop(p, u, v, col)
        case .rack: rack(p, u, v, col)
        case .chip: chip(p, u, v, col)
        case .ram: ram(p, u, v, col)
        case .database: database(p, u, v, col)
        case .bucket: bucket(p, u, v)
        case .bin: bin(p, u, v)
        case .envelope: envelope(p, u, v)
        case .person: person(p, u, v, col)
        case .people: people(p, u, v, col)
        case .paper: paper(p, u, v, col)
        case .signpost: signpost(p, u, v)
        case .target: target(p, u, v)
        case .coins: coinPile(p, u, v)
        case .calendar: calendar(p, u, v, col)
        case .clipboard: clipboard(p, u, v)
        case .cone: cone(p, u, v)
        case .shield: shield(p, u, v, col)
        case .hub: hub(p, u, v, col, s: 0.15, h: 40)
        case .conveyor:
            parcel(p, u - 0.06, v, IsoPal.yellow, lift: lift)
            parcel(p, u + 0.06, v + 0.02, IsoPal.pink, lift: lift)
        case .icon: iconTile(p, u, v, col, symbol: NodeIcon.symbol(for: label))
        }
    }

    static func laptop(_ p: IsoPen, _ u: CGFloat, _ v: CGFloat, _ col: RGBA) {
        p.shadow(u, v, 0.12, lift)
        p.box(u - 0.15, v - 0.11, u + 0.15, v + 0.11, 3, top: RGBA(0.80, 0.82, 0.88), left: RGBA(0.62, 0.64, 0.72), right: RGBA(0.45, 0.47, 0.55), lift: lift)
        for i in 0..<4 {
            let vv = v - 0.07 + CGFloat(i) * 0.04
            p.line(p.at(u - 0.11, vv, lift + 3), p.at(u + 0.09, vv, lift + 3), RGBA(0.3, 0.32, 0.4, 0.6), 1)
        }
        p.poly([p.at(u - 0.05, v + 0.07, lift + 3), p.at(u + 0.05, v + 0.07, lift + 3), p.at(u + 0.05, v + 0.1, lift + 3), p.at(u - 0.05, v + 0.1, lift + 3)],
               RGBA(0.5, 0.52, 0.6))
        let a = lift + 3, b = lift + 44
        let lid = [p.at(u - 0.15, v - 0.11, a), p.at(u + 0.15, v - 0.11, a), p.at(u + 0.15, v - 0.14, b), p.at(u - 0.15, v - 0.14, b)]
        p.grad(lid, RGBA(0.70, 0.72, 0.80), lid[3], RGBA(0.5, 0.52, 0.6), lid[0], edge: RGBA(0, 0, 0, 0.4))
        let scr = [p.at(u - 0.135, v - 0.11, a + 3), p.at(u + 0.135, v - 0.11, a + 3), p.at(u + 0.135, v - 0.135, b - 3), p.at(u - 0.135, v - 0.135, b - 3)]
        p.grad(scr, RGBA(0.06, 0.10, 0.20), scr[3], RGBA(0.03, 0.05, 0.1), scr[0])
        func q(_ a0: CGFloat, _ a1: CGFloat, _ h0: CGFloat, _ h1: CGFloat, _ c: RGBA) {
            let f0 = (h0 - a) / (b - a), f1 = (h1 - a) / (b - a)
            p.poly([p.at(a0, v - 0.11 - 0.025 * f0, h0), p.at(a1, v - 0.11 - 0.025 * f0, h0), p.at(a1, v - 0.11 - 0.025 * f1, h1), p.at(a0, v - 0.11 - 0.025 * f1, h1)], c)
        }
        q(u - 0.11, u + 0.11, b - 10, b - 6, col)
        q(u - 0.11, u - 0.015, a + 8, b - 13, col.alpha(0.35))
        q(u + 0.005, u + 0.11, a + 16, b - 13, col.alpha(0.6))
        q(u + 0.005, u + 0.11, a + 8, a + 13, col.alpha(0.35))
        p.line(p.at(u - 0.13, v - 0.135, b - 4), p.at(u - 0.02, v - 0.135, b - 4), RGBA(1, 1, 1, 0.25), 2)
    }

    static func rack(_ p: IsoPen, _ u: CGFloat, _ v: CGFloat, _ col: RGBA, h: CGFloat = 46, s: CGFloat = 0.11) {
        p.shadow(u, v, s * 1.1, lift)
        let c = p.box(u - s, v - s, u + s, v + s, h, top: RGBA(0.30, 0.32, 0.44), left: RGBA(0.20, 0.21, 0.30), right: RGBA(0.13, 0.14, 0.21), lift: lift)
        let n = max(3, Int(h / 9))
        for i in 0..<n {
            let y0 = lift + 4 + CGFloat(i) * (h - 7) / CGFloat(n), y1 = y0 + (h - 7) / CGFloat(n) - 2
            let f = [p.at(u - s * 0.86, v + s, y0), p.at(u + s * 0.86, v + s, y0), p.at(u + s * 0.86, v + s, y1), p.at(u - s * 0.86, v + s, y1)]
            p.grad(f, RGBA(0.09, 0.10, 0.16), f[3], RGBA(0.05, 0.05, 0.09), f[0])
            for j in 0..<3 {
                let uu = u - s * 0.72 + CGFloat(j) * s * 0.3
                p.line(p.at(uu, v + s, (y0 + y1) / 2), p.at(uu + s * 0.2, v + s, (y0 + y1) / 2), RGBA(0.42, 0.45, 0.58), 1.2)
            }
            let led = p.at(u + s * 0.66, v + s, (y0 + y1) / 2)
            let lc = i % 3 == 0 ? col : IsoPal.green
            p.oval(led.x, led.y, 3, 2.2, lc.alpha(0.3))
            p.oval(led.x, led.y, 1.4, 1.4, lc)
        }
        for i in 0..<7 {
            let yy = lift + h * 0.18 + CGFloat(i) * h * 0.1
            p.line(p.at(u + s, v - s * 0.7, yy), p.at(u + s, v + s * 0.5, yy), RGBA(0, 0, 0, 0.45), 1)
        }
        p.line(c[3], c[4], col.alpha(0.95), 1.6)
        p.line(c[4], c[5], col.alpha(0.95), 1.6)
        for i in 0..<3 {
            let uu = u - s * 0.5 + CGFloat(i) * s * 0.5
            p.line(p.at(uu, v - s * 0.6, lift + h), p.at(uu, v + s * 0.6, lift + h), RGBA(0, 0, 0, 0.35), 1.2)
        }
    }

    /// Glass cube: see-through faces with the back edges showing, specular streaks, a glowing core,
    /// bright rims and a coloured reflection on the floor.
    static func hub(_ p: IsoPen, _ u: CGFloat, _ v: CGFloat, _ col: RGBA, s: CGFloat = 0.17, h: CGFloat = 44) {
        let base = p.at(u, v, lift)
        p.glow(base.x, base.y, p.rr(s) * 1.6, p.rr(s) * 0.8, col.alpha(0.9))
        let b0 = p.at(u - s, v - s, lift), l0 = p.at(u - s, v + s, lift), f0 = p.at(u + s, v + s, lift), r0 = p.at(u + s, v - s, lift)
        let up = { (q: CGPoint) in CGPoint(x: q.x, y: q.y - h) }
        let b1 = up(b0), l1 = up(l0), f1 = up(f0), r1 = up(r0)
        let white = IsoPal.white
        p.poly([b0, l0, l1, b1], col.shade(0.5).alpha(0.18))
        p.poly([b0, r0, r1, b1], col.shade(0.4).alpha(0.18))
        for (a, b) in [(b0, b1), (b0, l0), (b0, r0)] { p.line(a, b, col.alpha(0.35), 0.8) }
        let cs = s * 0.42, ch = h * 0.45, cl = lift + h * 0.22
        let core = p.at(u, v, cl + ch / 2)
        p.glow(core.x, core.y, 26, 22, col.alpha(1), 7)
        p.mbox(u - cs, v - cs, u + cs, v + cs, ch, col.mix(white, 0.15), lift: cl, edge: white.alpha(0.5))
        p.grad([l0, f0, f1, l1], col.mix(white, 0.3).alpha(0.34), l1, col.alpha(0.14), l0, edge: white.alpha(0.55))
        p.grad([f0, r0, r1, f1], col.shade(0.8).alpha(0.30), r1, col.shade(0.5).alpha(0.16), r0, edge: white.alpha(0.45))
        p.grad([b1, r1, f1, l1], col.mix(white, 0.5).alpha(0.40), b1, col.alpha(0.18), f1, edge: white.alpha(0.7))
        for (fa, fb, w, a) in [(CGFloat(0.12), CGFloat(0.34), CGFloat(0.09), CGFloat(0.30)), (0.42, 0.52, 0.04, 0.18)] {
            let q0 = p.at(u - s + 2 * s * fa, v + s, lift), q1 = p.at(u - s + 2 * s * (fa + w), v + s, lift)
            let q2 = p.at(u - s + 2 * s * (fb + w), v + s, lift + h), q3 = p.at(u - s + 2 * s * fb, v + s, lift + h)
            p.poly([q0, q1, q2, q3], RGBA(1, 1, 1, a))
        }
        for (a, b) in [(l1, f1), (f1, r1), (f0, f1), (b1, l1), (b1, r1)] { p.line(a, b, RGBA(1, 1, 1, 0.9), 1.1) }
        p.line(l0, f0, white.alpha(0.6), 0.9)
        p.line(f0, r0, white.alpha(0.5), 0.9)
    }

    static func chip(_ p: IsoPen, _ u: CGFloat, _ v: CGFloat, _ col: RGBA) {
        let s: CGFloat = 0.14
        p.shadow(u, v, s, lift)
        p.box(u - s, v - s, u + s, v + s, 7, top: RGBA(0.20, 0.21, 0.30), left: RGBA(0.12, 0.13, 0.20), right: RGBA(0.08, 0.08, 0.14), lift: lift)
        for i in 0..<7 {
            let f = -s + 0.025 + CGFloat(i) * (2 * s - 0.05) / 6
            p.line(p.at(u + f, v + s, lift + 5), p.at(u + f, v + s + 0.045, lift + 1), RGBA(0.98, 0.80, 0.35), 1.6)
            p.line(p.at(u + s, v + f, lift + 5), p.at(u + s + 0.045, v + f, lift + 1), RGBA(0.85, 0.64, 0.22), 1.6)
        }
        let d = s * 0.58
        let die = [p.at(u - d, v - d, lift + 7), p.at(u + d, v - d, lift + 7), p.at(u + d, v + d, lift + 7), p.at(u - d, v + d, lift + 7)]
        p.grad(die, RGBA(0.32, 0.33, 0.45), die[0], RGBA(0.18, 0.19, 0.28), die[2], edge: RGBA(0, 0, 0, 0.4))
        for i in 0..<3 {
            let f = -0.35 + CGFloat(i) * 0.35
            p.line(p.at(u + s * f, v - s * 0.5, lift + 7), p.at(u + s * f, v + s * 0.5, lift + 7), col.alpha(0.35), 0.8)
        }
        let c = p.at(u, v, lift + 8)
        p.glow(c.x, c.y, 22, 12, col, 6)
        p.oval(c.x, c.y, 6, 3.4, col.mix(IsoPal.white, 0.4))
        p.symbol("sparkle", CGPoint(x: c.x, y: c.y - 16), 10, col.mix(IsoPal.white, 0.3))
    }

    static func ram(_ p: IsoPen, _ u: CGFloat, _ v: CGFloat, _ col: RGBA) {
        let t: CGFloat = 0.03, l: CGFloat = 0.19, h: CGFloat = 30
        p.shadow(u, v, 0.14, lift)
        p.box(u - l - 0.02, v - 0.06, u + l + 0.02, v + 0.06, 6, top: RGBA(0.25, 0.26, 0.34), left: RGBA(0.18, 0.19, 0.26), right: RGBA(0.12, 0.12, 0.18), lift: lift)
        p.box(u - l, v - t, u + l, v + t, h, top: RGBA(0.20, 0.62, 0.36), left: RGBA(0.12, 0.50, 0.27), right: RGBA(0.08, 0.34, 0.18), lift: lift + 3)
        for i in 0..<4 {
            let a = u - l + 0.025 + CGFloat(i) * (2 * l - 0.05) / 4, b = a + (2 * l - 0.05) / 4 - 0.025
            let q = [p.at(a, v + t, lift + 13), p.at(b, v + t, lift + 13), p.at(b, v + t, lift + 29), p.at(a, v + t, lift + 29)]
            p.grad(q, RGBA(0.12, 0.12, 0.16), q[3], RGBA(0.04, 0.04, 0.07), q[0])
            p.line(q[3], q[2], RGBA(1, 1, 1, 0.2), 0.8)
        }
        for i in 0..<16 {
            let a = u - l + 0.02 + CGFloat(i) * (2 * l - 0.04) / 16
            p.line(p.at(a, v + t, lift + 6), p.at(a, v + t, lift + 10), RGBA(1, 0.82, 0.35), 1.1)
        }
        let c = p.at(u, v, lift + h + 18)
        p.glow(c.x, c.y, 16, 16, col, 6)
        p.oval(c.x, c.y, 9, 9, IsoPal.ink.alpha(0.9))
        p.ring(c.x, c.y, 9, col, 1.4)
        p.symbol("bolt.fill", c, 9, col)
    }

    static func database(_ p: IsoPen, _ u: CGFloat, _ v: CGFloat, _ col: RGBA, s: CGFloat = 0.13) {
        p.shadow(u, v, s, lift)
        let body = RGBA(0.32, 0.33, 0.46)
        for i in 0..<3 {
            p.cyl(u, v, s, 13, body, lift: lift + CGFloat(i) * 15, top: i == 2)
            let m = p.at(u, v, lift + CGFloat(i) * 15 + 6), r = p.rr(s)
            p.stroke(p.ell(m.x, m.y, r, r / 2, .pi * 0.12, .pi * 0.88, 14), col.alpha(0.9), 1.4, closed: false)
            let led = p.at(u + s * 0.55, v + s * 0.55, lift + CGFloat(i) * 15 + 6)
            p.oval(led.x, led.y, 1.5, 1.5, IsoPal.green)
        }
        let top = p.at(u, v, lift + 43), r = p.rr(s)
        for k in [CGFloat(0.3), 0.55, 0.8] { p.stroke(p.ell(top.x, top.y, r * k, r * k / 2, 0, 2 * .pi, 24), RGBA(1, 1, 1, 0.16), 0.8) }
        p.oval(top.x, top.y, 2, 1, col.alpha(0.9))
    }

    static func bucket(_ p: IsoPen, _ u: CGFloat, _ v: CGFloat) {
        let s: CGFloat = 0.14, h: CGFloat = 34
        p.shadow(u, v, s, lift)
        let g = p.at(u, v, lift), r0 = p.rr(s * 0.75), r1 = p.rr(s)
        let side = [CGPoint(x: g.x - r1, y: g.y - h)] + p.ell(g.x, g.y, r0, r0 / 2, .pi, 0) + [CGPoint(x: g.x + r1, y: g.y - h)]
        p.grad(side, [(0, RGBA(0.78, 0.30, 0.22)), (0.35, RGBA(0.92, 0.42, 0.30)), (1, RGBA(0.45, 0.14, 0.10))],
               CGPoint(x: g.x - r1, y: 0), CGPoint(x: g.x + r1, y: 0), edge: RGBA(0, 0, 0, 0.35))
        for f in [CGFloat(0.35), 0.7] {
            let rr = r0 + (r1 - r0) * f
            p.stroke(p.ell(g.x, g.y - h * f, rr, rr / 2, .pi * 0.05, .pi * 0.95, 14), RGBA(0, 0, 0, 0.25), 1.2, closed: false)
        }
        p.poly(p.ell(g.x, g.y - h, r1, r1 / 2, 0, 2 * .pi, 32), RGBA(0.30, 0.10, 0.08), edge: RGBA(0.95, 0.55, 0.45), w: 1.4)
        for i in 0..<3 {
            let bx = g.x - 6 + CGFloat(i) * 6, by = g.y - h + 1
            p.oval(bx, by, 3.5, 2, RGBA(0.9, 0.9, 0.95))
            p.oval(bx, by - 1, 3, 1.4, RGBA(1, 1, 1))
        }
    }

    static func parcel(_ p: IsoPen, _ u: CGFloat, _ v: CGFloat, _ col: RGBA, lift l: CGFloat = 16) {
        p.box(u - 0.05, v - 0.05, u + 0.05, v + 0.05, 12, top: RGBA(0.88, 0.70, 0.45), left: RGBA(0.75, 0.56, 0.34), right: RGBA(0.56, 0.40, 0.24), lift: l)
        p.line(p.at(u - 0.05, v, l + 12), p.at(u + 0.05, v, l + 12), col, 2)
        p.line(p.at(u, v + 0.05, l + 12), p.at(u, v + 0.05, l), col.alpha(0.8), 1.4)
    }

    static func conveyor(_ p: IsoPen, _ u0: CGFloat, _ u1: CGFloat, _ v: CGFloat) {
        p.shadow((u0 + u1) / 2, v, (u1 - u0) / 2)
        for i in 0..<5 {
            let uu = u0 + 0.04 + (u1 - u0 - 0.08) * CGFloat(i) / 4
            p.box(uu - 0.015, v + 0.05, uu + 0.015, v + 0.08, 10, top: RGBA(0.4, 0.42, 0.52), left: RGBA(0.3, 0.32, 0.42), right: RGBA(0.2, 0.22, 0.3))
        }
        p.box(u0, v - 0.09, u1, v + 0.09, 6, top: RGBA(0.16, 0.17, 0.22), left: RGBA(0.30, 0.32, 0.42), right: RGBA(0.22, 0.23, 0.32), lift: 10)
        for i in 0...16 {
            let uu = u0 + (u1 - u0) * CGFloat(i) / 16
            p.line(p.at(uu, v - 0.085, 16), p.at(uu, v + 0.085, 16), RGBA(0.35, 0.36, 0.45), 1)
        }
        for side in [CGFloat(-1), 1] {
            p.line(p.at(u0, v + side * 0.09, 17), p.at(u1, v + side * 0.09, 17), RGBA(1, 0.82, 0.18, 0.8), 1.2)
        }
    }

    static func bin(_ p: IsoPen, _ u: CGFloat, _ v: CGFloat) {
        let s: CGFloat = 0.1
        p.shadow(u, v, s, lift)
        p.box(u - s, v - s, u + s, v + s, 24, top: RGBA(0.30, 0.10, 0.12), left: RGBA(0.62, 0.20, 0.22), right: RGBA(0.42, 0.12, 0.15), lift: lift)
        for i in 0..<4 {
            let uu = u - s * 0.6 + CGFloat(i) * s * 0.4
            p.line(p.at(uu, v + s, lift + 4), p.at(uu, v + s, lift + 20), RGBA(0, 0, 0, 0.3), 1.2)
        }
        let c = p.at(u, v, lift + 40)
        p.glow(c.x, c.y, 14, 14, IsoPal.red, 5)
        p.symbol("xmark", c, 11, IsoPal.red)
    }

    static func person(_ p: IsoPen, _ u: CGFloat, _ v: CGFloat, _ col: RGBA, dx: CGFloat = 0) {
        var g = p.at(u, v, lift)
        g.x += dx
        let cg = p.cg
        p.oval(g.x + 2, g.y + 1, 10, 4, RGBA(0, 0, 0, 0.35))
        let body = CGMutablePath()
        body.move(to: CGPoint(x: g.x - 10, y: g.y))
        body.addCurve(to: CGPoint(x: g.x + 10, y: g.y), control1: CGPoint(x: g.x - 11, y: g.y - 24), control2: CGPoint(x: g.x + 11, y: g.y - 24))
        body.closeSubpath()
        cg.saveGState()
        cg.addPath(body)
        cg.clip()
        if let gr = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: [col.mix(IsoPal.white, 0.15).cg, col.shade(0.45).cg] as CFArray, locations: [0, 1]) {
            cg.drawLinearGradient(gr, start: CGPoint(x: g.x - 10, y: 0), end: CGPoint(x: g.x + 10, y: 0), options: [])
        }
        cg.restoreGState()
        p.stroke([CGPoint(x: g.x - 4, y: g.y - 16), CGPoint(x: g.x, y: g.y - 10), CGPoint(x: g.x + 4, y: g.y - 16)], RGBA(1, 1, 1, 0.25), 1, closed: false)
        cg.saveGState()
        cg.addEllipse(in: CGRect(x: g.x - 6.5, y: g.y - 35.5, width: 13, height: 13))
        cg.clip()
        if let gr = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: [RGBA(1, 0.9, 0.78).cg, RGBA(0.85, 0.66, 0.5).cg] as CFArray, locations: [0, 1]) {
            cg.drawRadialGradient(gr, startCenter: CGPoint(x: g.x - 2, y: g.y - 32), startRadius: 1, endCenter: CGPoint(x: g.x, y: g.y - 29), endRadius: 7, options: [.drawsAfterEndLocation])
        }
        cg.restoreGState()
        p.poly(p.ell(g.x, g.y - 31, 6.8, 6.8, .pi * 1.05, .pi * 1.95, 12), RGBA(0.22, 0.14, 0.09))
    }

    static func people(_ p: IsoPen, _ u: CGFloat, _ v: CGFloat, _ col: RGBA) {
        person(p, u, v - 0.05, col.shade(0.8), dx: -9)
        person(p, u + 0.02, v + 0.05, col, dx: 8)
    }

    static func paper(_ p: IsoPen, _ u: CGFloat, _ v: CGFloat, _ col: RGBA) {
        p.shadow(u, v, 0.12, lift)
        for i in 0..<4 {
            let du = CGFloat(i % 2) * 0.01
            p.box(u - 0.1 + du, v - 0.13, u + 0.1 + du, v + 0.13, 2, top: RGBA(0.97, 0.97, 0.99), left: RGBA(0.80, 0.80, 0.86), right: RGBA(0.64, 0.64, 0.72),
                  lift: lift + CGFloat(i) * 3, hi: false)
        }
        let top = lift + 12
        p.poly([p.at(u - 0.07, v - 0.1, top), p.at(u + 0.07, v - 0.1, top), p.at(u + 0.07, v - 0.06, top), p.at(u - 0.07, v - 0.06, top)], col.alpha(0.9))
        for j in 0..<5 {
            let vv = v - 0.02 + CGFloat(j) * 0.03, ww: CGFloat = j % 3 == 0 ? 0.04 : 0.07
            p.line(p.at(u - 0.07, vv, top), p.at(u - 0.07 + 2 * ww, vv, top), RGBA(0.45, 0.47, 0.58), 1.1)
        }
        p.line(p.at(u + 0.12, v + 0.02, top + 2), p.at(u + 0.02, v + 0.14, top + 2), RGBA(0.2, 0.2, 0.3), 2.6)
        p.line(p.at(u + 0.12, v + 0.02, top + 2), p.at(u + 0.10, v + 0.045, top + 2), col, 2.6)
    }

    static func signpost(_ p: IsoPen, _ u: CGFloat, _ v: CGFloat) {
        let g = p.at(u, v, lift)
        p.oval(g.x + 2, g.y + 1, 8, 3, RGBA(0, 0, 0, 0.35))
        p.line(g, CGPoint(x: g.x, y: g.y - 52), RGBA(0.50, 0.34, 0.20), 3.4)
        p.line(CGPoint(x: g.x - 1, y: g.y), CGPoint(x: g.x - 1, y: g.y - 52), RGBA(0.65, 0.46, 0.28), 1)
        for (dy, d, cl) in [(CGFloat(-48), CGFloat(1), IsoPal.green), (-34, -1, IsoPal.orange), (-21, 1, IsoPal.cyan)] {
            let pts = [CGPoint(x: g.x, y: g.y + dy), CGPoint(x: g.x + d * 24, y: g.y + dy + d * 3), CGPoint(x: g.x + d * 30, y: g.y + dy + d * 3 + 5),
                       CGPoint(x: g.x + d * 24, y: g.y + dy + d * 3 + 10), CGPoint(x: g.x, y: g.y + dy + 10)]
            p.poly(pts, cl, edge: RGBA(0, 0, 0, 0.4))
            p.line(CGPoint(x: g.x + d * 4, y: g.y + dy + 4), CGPoint(x: g.x + d * 18, y: g.y + dy + d * 2 + 4), RGBA(0, 0, 0, 0.3), 1)
        }
    }

    static func target(_ p: IsoPen, _ u: CGFloat, _ v: CGFloat) {
        let g = p.at(u, v, lift)
        p.oval(g.x + 2, g.y + 1, 10, 4, RGBA(0, 0, 0, 0.35))
        p.line(CGPoint(x: g.x - 6, y: g.y), CGPoint(x: g.x, y: g.y - 20), RGBA(0.5, 0.34, 0.2), 2.4)
        p.line(CGPoint(x: g.x + 6, y: g.y), CGPoint(x: g.x, y: g.y - 20), RGBA(0.4, 0.27, 0.16), 2.4)
        let cx = g.x, cy = g.y - 30
        for (r, cl) in [(CGFloat(16), IsoPal.red), (12, IsoPal.white), (8, IsoPal.red), (4, IsoPal.white), (1.8, IsoPal.red)] {
            p.oval(cx, cy, r * 0.72, r, cl)
        }
        p.line(CGPoint(x: cx + 16, y: cy - 12), CGPoint(x: cx + 1, y: cy), RGBA(0.35, 0.25, 0.15), 1.6)
        p.poly([CGPoint(x: cx + 16, y: cy - 12), CGPoint(x: cx + 21, y: cy - 15), CGPoint(x: cx + 19, y: cy - 9)], IsoPal.yellow)
    }

    static func coins(_ p: IsoPen, _ u: CGFloat, _ v: CGFloat, _ n: Int) {
        for i in 0..<n { p.cyl(u, v, 0.055, 3.2, RGBA(0.98, 0.78, 0.26), lift: lift + CGFloat(i) * 3.4) }
    }

    static func coinPile(_ p: IsoPen, _ u: CGFloat, _ v: CGFloat) {
        p.shadow(u, v, 0.13, lift)
        coins(p, u - 0.06, v - 0.05, 5)
        coins(p, u + 0.06, v - 0.05, 3)
        coins(p, u, v + 0.07, 4)
        let c = p.at(u, v + 0.07, lift + 4 * 3.4 + 3.2)
        p.text(c.x, c.y + 2, "$", RGBA(0.6, 0.4, 0.05), 6)
    }

    static func calendar(_ p: IsoPen, _ u: CGFloat, _ v: CGFloat, _ col: RGBA) {
        let s: CGFloat = 0.12
        p.shadow(u, v, s, lift)
        p.box(u - s, v - 0.05, u + s, v + 0.05, 34, top: RGBA(0.95, 0.95, 0.98), left: RGBA(0.88, 0.88, 0.93), right: RGBA(0.66, 0.66, 0.74), lift: lift)
        p.poly([p.at(u - s, v + 0.05, lift + 26), p.at(u + s, v + 0.05, lift + 26), p.at(u + s, v + 0.05, lift + 34), p.at(u - s, v + 0.05, lift + 34)], IsoPal.red)
        for r in 0..<3 {
            for k in 0..<4 {
                let uu = u - s * 0.75 + CGFloat(k) * s * 0.5, hh = lift + 6 + CGFloat(r) * 7
                p.poly([p.at(uu, v + 0.05, hh), p.at(uu + 0.04, v + 0.05, hh), p.at(uu + 0.04, v + 0.05, hh + 4), p.at(uu, v + 0.05, hh + 4)],
                       (r, k) == (1, 2) ? col.alpha(0.9) : RGBA(0.55, 0.57, 0.68))
            }
        }
        for kk in [CGFloat(-0.5), 0.5] { p.line(p.at(u + s * kk, v, lift + 38), p.at(u + s * kk, v + 0.05, lift + 30), RGBA(0.3, 0.3, 0.38), 2) }
    }

    static func clipboard(_ p: IsoPen, _ u: CGFloat, _ v: CGFloat) {
        let s: CGFloat = 0.11
        p.shadow(u, v, s, lift)
        p.box(u - s, v - 0.14, u + s, v + 0.14, 3, top: RGBA(0.62, 0.44, 0.26), left: RGBA(0.50, 0.34, 0.20), right: RGBA(0.36, 0.24, 0.14), lift: lift)
        p.box(u - s * 0.85, v - 0.12, u + s * 0.85, v + 0.12, 1, top: RGBA(0.97, 0.97, 0.99), left: RGBA(0.8, 0.8, 0.86), right: RGBA(0.6, 0.6, 0.7), lift: lift + 3, hi: false)
        p.box(u - 0.04, v - 0.15, u + 0.04, v - 0.1, 3, top: RGBA(0.75, 0.77, 0.85), left: RGBA(0.6, 0.62, 0.7), right: RGBA(0.45, 0.47, 0.55), lift: lift + 4)
        for j in 0..<3 {
            let vv = v - 0.06 + CGFloat(j) * 0.06
            let c = p.at(u - s * 0.55, vv, lift + 4)
            p.stroke([CGPoint(x: c.x - 2, y: c.y), CGPoint(x: c.x, y: c.y + 2), CGPoint(x: c.x + 4, y: c.y - 3)], IsoPal.green, 1.6, closed: false)
            p.line(p.at(u - s * 0.3, vv, lift + 4), p.at(u + s * 0.6, vv, lift + 4), RGBA(0.45, 0.47, 0.58), 1.1)
        }
    }

    static func cone(_ p: IsoPen, _ u: CGFloat, _ v: CGFloat) {
        p.shadow(u, v, 0.11, lift)
        p.box(u - 0.11, v - 0.11, u + 0.11, v + 0.11, 4, top: RGBA(1, 0.45, 0.15), left: RGBA(0.85, 0.35, 0.1), right: RGBA(0.6, 0.22, 0.06), lift: lift)
        let g = p.at(u, v, lift + 4), r = p.rr(0.07)
        let pts = [CGPoint(x: g.x - r, y: g.y), CGPoint(x: g.x - 2, y: g.y - 38), CGPoint(x: g.x + 2, y: g.y - 38), CGPoint(x: g.x + r, y: g.y)]
            + p.ell(g.x, g.y, r, r / 2, 0, .pi)
        p.grad(pts, [(0, RGBA(1, 0.55, 0.2)), (0.4, RGBA(1, 0.65, 0.3)), (1, RGBA(0.7, 0.25, 0.05))], CGPoint(x: g.x - r, y: 0), CGPoint(x: g.x + r, y: 0))
        for f in [CGFloat(0.35), 0.65] {
            let yy = g.y - 38 * f, w = r * (1 - f) + 2 * f
            p.poly([CGPoint(x: g.x - w, y: yy - 3), CGPoint(x: g.x + w, y: yy - 3), CGPoint(x: g.x + w * 0.96, y: yy + 3), CGPoint(x: g.x - w * 0.96, y: yy + 3)],
                   RGBA(0.97, 0.97, 1))
        }
    }

    static func shield(_ p: IsoPen, _ u: CGFloat, _ v: CGFloat, _ col: RGBA) {
        p.shadow(u, v, 0.12, lift)
        p.box(u - 0.1, v - 0.1, u + 0.1, v + 0.1, 8, top: RGBA(0.40, 0.42, 0.55), left: RGBA(0.30, 0.32, 0.44), right: RGBA(0.2, 0.22, 0.32), lift: lift)
        let g = p.at(u, v, lift + 8)
        p.line(CGPoint(x: g.x, y: g.y - 14), g, RGBA(0.55, 0.57, 0.7), 2)
        shieldBadge(p, g.x, g.y - 30, col, r: 15)
    }

    static func shieldBadge(_ p: IsoPen, _ x: CGFloat, _ y: CGFloat, _ col: RGBA, r: CGFloat = 12) {
        let k = r / 12
        let pts = [CGPoint(x: x, y: y - 13 * k), CGPoint(x: x + 12 * k, y: y - 9 * k), CGPoint(x: x + 11 * k, y: y + 3 * k),
                   CGPoint(x: x, y: y + 13 * k), CGPoint(x: x - 11 * k, y: y + 3 * k), CGPoint(x: x - 12 * k, y: y - 9 * k)]
        p.glow(x, y, 22 * k, 22 * k, col, 5)
        p.grad(pts, col.mix(IsoPal.white, 0.25), CGPoint(x: x - 12 * k, y: 0), col.shade(0.5), CGPoint(x: x + 12 * k, y: 0), edge: RGBA(1, 1, 1, 0.8))
        p.symbol("lock.fill", CGPoint(x: x, y: y), 9 * k, IsoPal.ink)
    }

    static func envelope(_ p: IsoPen, _ u: CGFloat, _ v: CGFloat) {
        p.shadow(u, v, 0.12, lift)
        p.box(u - 0.12, v - 0.08, u + 0.12, v + 0.08, 6, top: RGBA(0.98, 0.96, 0.90), left: RGBA(0.85, 0.82, 0.76), right: RGBA(0.66, 0.63, 0.58), lift: lift)
        let a = p.at(u - 0.12, v - 0.08, lift + 6), b = p.at(u, v, lift + 6), c = p.at(u + 0.12, v - 0.08, lift + 6)
        p.line(p.at(u - 0.12, v + 0.08, lift + 6), b, RGBA(0.6, 0.58, 0.5), 1)
        p.line(p.at(u + 0.12, v + 0.08, lift + 6), b, RGBA(0.6, 0.58, 0.5), 1)
        p.poly([a, b, c], RGBA(0.92, 0.89, 0.82), edge: RGBA(0.6, 0.58, 0.5))
        p.oval(b.x, b.y + 1, 3.5, 2, IsoPal.red)
    }

    /// Checkpoint arch with a scanning beam: the idempotency-key check.
    static func scanner(_ p: IsoPen, _ u: CGFloat, _ v: CGFloat, _ col: RGBA) {
        p.shadow(u, v, 0.15, lift)
        for vv in [v - 0.13, v + 0.13] {
            p.box(u - 0.04, vv - 0.03, u + 0.04, vv + 0.03, 40, top: RGBA(0.45, 0.47, 0.6), left: RGBA(0.32, 0.34, 0.46), right: RGBA(0.22, 0.24, 0.34), lift: lift)
        }
        p.box(u - 0.05, v - 0.16, u + 0.05, v + 0.16, 8, top: RGBA(0.5, 0.52, 0.66), left: RGBA(0.36, 0.38, 0.5), right: RGBA(0.25, 0.26, 0.36), lift: lift + 40)
        let a = p.at(u, v - 0.1, lift + 39), b = p.at(u, v + 0.1, lift + 39)
        p.poly([a, b, p.at(u, v + 0.1, lift), p.at(u, v - 0.1, lift)], col.alpha(0.14))
        p.line(a, b, col, 2)
        p.symbol("key.fill", p.at(u + 0.02, v + 0.16, lift + 54), 9, col)
    }

    /// Red brick wall along v at u. gate = (va, vb): the opening the lane passes through.
    static func brickWall(_ p: IsoPen, from v0: CGFloat, to v1: CGFloat, at u: CGFloat, height h: CGFloat, gate: (CGFloat, CGFloat)? = nil) {
        let t: CGFloat = 0.045
        let spans: [(CGFloat, CGFloat)] = gate.map { [(v0, $0.0), ($0.1, v1)] } ?? [(v0, v1)]
        let brick = RGBA(0.78, 0.30, 0.22)
        for (a, b) in spans {
            p.shadow(u, (a + b) / 2, (b - a) / 2 * 0.8)
            p.box(u - t, a, u + t, b, h, top: RGBA(0.70, 0.30, 0.22), left: RGBA(0.62, 0.24, 0.18), right: RGBA(0.48, 0.17, 0.13), hi: false)
            let rows = Int(h / 6)
            let n = max(2, Int((b - a) / 0.09))
            for r in 0..<rows {
                let h0 = CGFloat(r) * h / CGFloat(rows), h1 = CGFloat(r + 1) * h / CGFloat(rows)
                let off: CGFloat = r % 2 == 0 ? 0 : 0.5
                for k in -1...n {
                    var va = a + (CGFloat(k) + off) * (b - a) / CGFloat(n), vb = va + (b - a) / CGFloat(n)
                    va = max(a, va); vb = min(b, vb)
                    guard vb - va > 0.005 else { continue }
                    let sh = 0.85 + 0.3 * CGFloat((r * 7 + (k + 1) * 13) % 5) / 5
                    p.poly([p.at(u + t, va + 0.004, h0 + 0.8), p.at(u + t, vb - 0.004, h0 + 0.8), p.at(u + t, vb - 0.004, h1 - 0.8), p.at(u + t, va + 0.004, h1 - 0.8)],
                           brick.shade(sh))
                }
                p.poly([p.at(u - t + 0.004, b, h0 + 0.8), p.at(u + t - 0.004, b, h0 + 0.8), p.at(u + t - 0.004, b, h1 - 0.8), p.at(u - t + 0.004, b, h1 - 0.8)],
                       RGBA(0.66, 0.24, 0.18).shade(r % 2 == 0 ? 0.9 : 1.1))
            }
            p.box(u - t - 0.012, a - 0.012, u + t + 0.012, b + 0.012, 4, top: RGBA(0.82, 0.80, 0.78), left: RGBA(0.70, 0.68, 0.66), right: RGBA(0.52, 0.50, 0.50), lift: h)
            for kk in 0..<Int((b - a) / 0.08) {
                let vv = a + CGFloat(kk + 1) * 0.08
                p.line(p.at(u + t + 0.012, vv, h), p.at(u + t + 0.012, vv, h + 4), RGBA(0, 0, 0, 0.25), 0.8)
            }
        }
    }

    static func iconTile(_ p: IsoPen, _ u: CGFloat, _ v: CGFloat, _ col: RGBA, symbol: String) {
        p.shadow(u, v, 0.08, lift)
        p.box(u - 0.075, v - 0.075, u + 0.075, v + 0.075, 10, top: col.mix(IsoPal.white, 0.2), left: col.shade(0.75), right: col.shade(0.5), lift: lift)
        let c = p.at(u, v, lift + 10)
        let b = CGPoint(x: c.x, y: c.y - 14)
        p.glow(b.x, b.y, 16, 16, col, 5)
        p.oval(b.x, b.y, 11, 11, IsoPal.ink.alpha(0.85))
        p.ring(b.x, b.y, 11, col, 1.3)
        p.symbol(symbol, b, 9, col)
    }
}

// MARK: - Lanes, packets, badges

enum IsoFX {
    typealias UV = (CGFloat, CGFloat)

    static func floor(_ p: IsoPen) {
        let cg = p.cg
        if let g = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: [RGBA(0.05, 0.06, 0.14).cg, RGBA(0.02, 0.03, 0.08).cg] as CFArray, locations: [0, 1]) {
            cg.drawLinearGradient(g, start: .zero, end: CGPoint(x: 0, y: p.H), options: [])
        }
        let c = p.at(0, 0)
        p.glow(c.x, c.y, p.a, p.b, RGBA(0.3, 0.35, 0.8, 0.5), 6)
        for i in -6...6 {
            let f = CGFloat(i) / 6 * 1.1
            p.line(p.at(f, -1.15), p.at(f, 1.15), RGBA(1, 1, 1, 0.05), 1)
            p.line(p.at(-1.15, f), p.at(1.15, f), RGBA(1, 1, 1, 0.05), 1)
        }
    }

    /// Wire along the grid: soft underglow, bright core, chevrons for direction, dots at the turns.
    static func lane(_ p: IsoPen, _ pts: [UV], _ col: RGBA, h: CGFloat = 5) {
        let q = pts.map { p.at($0.0, $0.1, h) }
        for (a, b) in zip(q, q.dropFirst()) {
            p.line(a, b, col.alpha(0.16), 6)
            p.line(a, b, col.alpha(0.7), 1.6)
            let len = hypot(b.x - a.x, b.y - a.y), n = max(1, Int(len / 32)), ang = atan2(b.y - a.y, b.x - a.x)
            for i in 0..<n {
                let f = (CGFloat(i) + 0.5) / CGFloat(n)
                let x = a.x + (b.x - a.x) * f, y = a.y + (b.y - a.y) * f
                let tip = CGPoint(x: x + 4.5 * cos(ang), y: y + 4.5 * sin(ang))
                for sd in [CGFloat(-1), 1] {
                    p.line(tip, CGPoint(x: x + 4.5 * cos(ang + sd * 2.5), y: y + 4.5 * sin(ang + sd * 2.5)), col.alpha(0.95), 1.5)
                }
            }
        }
        for m in q.dropFirst().dropLast() { p.oval(m.x, m.y, 3.2, 2, col) }
    }

    static func point(_ p: IsoPen, _ pts: [UV], _ f: CGFloat, h: CGFloat = 5) -> CGPoint {
        let q = pts.map { p.at($0.0, $0.1, h) }
        guard q.count > 1 else { return q.first ?? .zero }
        let lens = zip(q, q.dropFirst()).map { hypot($1.x - $0.x, $1.y - $0.y) }
        var d = min(max(f, 0), 1) * lens.reduce(0, +)
        for (i, l) in lens.enumerated() {
            if d <= l, l > 0 {
                let a = q[i], b = q[i + 1]
                return CGPoint(x: a.x + (b.x - a.x) * d / l, y: a.y + (b.y - a.y) * d / l)
            }
            d -= l
        }
        return q[q.count - 1]
    }

    static func packet(_ p: IsoPen, _ pts: [UV], _ f: CGFloat, _ col: RGBA, _ label: String? = nil) {
        guard f >= 0, f <= 1 else { return }
        for k in 1...4 {
            let q = point(p, pts, f - CGFloat(k) * 0.03)
            p.oval(q.x, q.y, 4.6 - CGFloat(k) * 0.7, 2.8 - CGFloat(k) * 0.4, col.alpha(0.5 - CGFloat(k) * 0.1))
        }
        let q = point(p, pts, f)
        p.glow(q.x, q.y, 12, 7, col, 4)
        p.oval(q.x, q.y, 4.4, 2.8, col.mix(IsoPal.white, 0.35))
        if let label, !label.isEmpty { p.tag(q.x, q.y - 14, label, col) }
    }

    static func halo(_ p: IsoPen, _ at: UV, _ s: CGFloat, _ col: RGBA) {
        let (u, v) = at
        let pts = [p.at(u - s, v - s, 5), p.at(u + s, v - s, 5), p.at(u + s, v + s, 5), p.at(u - s, v + s, 5)]
        p.poly(pts, col.alpha(0.25))
        p.stroke(pts, col, 2.4)
    }

    static func badge(_ p: IsoPen, _ x: CGFloat, _ y: CGFloat, _ symbol: String, _ col: RGBA, r: CGFloat = 11) {
        p.glow(x, y, r * 2, r * 2, col, 5)
        p.oval(x, y, r, r, IsoPal.ink.alpha(0.9))
        p.ring(x, y, r, col, 1.6)
        p.symbol(symbol, CGPoint(x: x, y: y), r * 0.85, col)
    }

    /// A pad with the object for its label and the label underneath.
    static func node(_ p: IsoPen, _ at: UV, _ label: String, _ col: RGBA, s: CGFloat = 0.19, name: String? = nil) {
        let (u, v) = at
        IsoObjects.pad(p, u, v, s, col)
        let kind = IsoKind.of(label)
        if kind == .hub { IsoObjects.hub(p, u, v, col, s: s * 0.78, h: 40) } else { IsoObjects.draw(kind, p, u, v, col, label: label) }
        let c = p.at(u + s, v + s, 0)
        p.text(c.x, c.y + 13, name ?? label, col, 9)
    }
}
