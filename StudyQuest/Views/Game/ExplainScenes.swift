import SwiftUI
import UIKit

/// Animated isometric diagrams for the EXPLANATION step: objects on glowing pads, wires along the
/// floor grid, labeled packets. Drawing lives in IsoExplain.swift and IsoScenes.swift.
///
/// Scene vocabulary v2: each scene is a verb with one meaning, so the picture never teaches the
/// wrong relationship. Scenes draw ONLY what their labels say: no invented words (an earlier version
/// drew "POLICY CHECK" and "ALLOW/DENY" into steps that had nothing to do with access control).
/// Outcome glyphs come from the label (END_TURN = check, TOOL_USE = tool that loops back,
/// MAX_TOKENS = cut, REFUSAL = stop...). See tools/plangen/content_scenes.py for when to use which.
enum ExplainScene: String, CaseIterable {
    case flow, sequence, branch, gate, versus, fanout, surge, dedupe, loop, layers, cache, queue, split, growth, scale
    // Old names in cached plan files.
    case states, lock, coins

    /// Old names draw as their v2 equivalent.
    var resolved: ExplainScene {
        switch self {
        case .states: return .sequence
        case .lock: return .gate
        case .coins: return .growth
        default: return self
        }
    }

    var defaultLabels: [String] {
        switch resolved {
        case .flow: return ["CLIENT", "SERVER", "REQUEST"]
        case .sequence: return ["START", "WORKING", "DONE"]
        case .branch: return ["INPUT", "OPTION A", "OPTION B"]
        case .gate: return ["REQUEST", "GUARD", "RESOURCE"]
        case .versus: return ["A", "B"]
        case .fanout: return ["SOURCE", "HUB", "WORKER"]
        case .surge: return ["LOAD", "SERVICE"]
        case .dedupe: return ["DUPLICATE", "KEY"]
        case .loop: return ["THINK", "ACT", "CHECK"]
        case .layers: return ["TOP", "MIDDLE", "BOTTOM"]
        case .cache: return ["APP", "CACHE", "DATABASE"]
        case .queue: return ["PRODUCER", "QUEUE", "WORKER", "DLQ"]
        case .split: return ["USERS", "BALANCER", "SERVER"]
        case .growth: return ["TIME"]
        case .scale: return ["OPTION A", "OPTION B"]
        default: return []
        }
    }

    /// Picks a scene from words in a topic when the plan does not name one.
    static func guess(from text: String) -> ExplainScene {
        let t = text.lowercased()
        let rules: [(ExplainScene, [String])] = [
            (.queue, ["queue", "sqs", "dlq", "kinesis", "stream", "async", "outbox", "worker"]),
            (.cache, ["cache", "cdn", "cloudfront", "redis"]),
            (.dedupe, ["idempot", "duplicate", "exactly once"]),
            (.split, ["load balanc", "shard", "partition", "route 53"]),
            (.gate, ["guard", "approval", "rate limit", "waf", "firewall", "permission"]),
            (.growth, ["compound", "saving", "invest", "inflation", "fee", "growth"]),
            (.loop, ["loop", "feedback", "iterat", "retry"]),
            (.layers, ["layer", "tier", "stack", "hierarchy"]),
            (.scale, ["trade-off", "tradeoff", "versus", " vs "]),
            (.sequence, ["step", "then", "workflow", "lifecycle"]),
        ]
        for (scene, words) in rules where words.contains(where: { t.contains($0) }) { return scene }
        return .flow
    }
}

/// Maps a node label to an SF Symbol: "API GATEWAY" -> branch, "RDS" -> database, "LAMBDA" -> server rack.
enum NodeIcon {
    private static let rules: [(String, [String])] = [
        ("lock.shield.fill", ["IAM", "POLICY", "PERMISSION", "PERMISSIONS", "GUARD", "GUARDRAIL", "WAF", "SHIELD", "AUTH", "AUTHN", "AUTHZ", "SECURITY", "SCP", "BOUNDARY", "GATE", "APPROVAL", "AUTHORIZER", "LIMITER", "THROTTLING", "PKCE", "REDACTION", "NACL"]),
        ("key.fill", ["KEY", "KMS", "SECRET", "SECRETS", "TOKEN", "CERT", "TLS", "ACM", "PASSWORD", "CREDENTIALS", "JWT", "SIGNATURE", "LOCK"]),
        ("cylinder.split.1x2.fill", ["DB", "DATABASE", "RDS", "AURORA", "DYNAMODB", "DYNAMO", "TABLE", "SQL", "PRIMARY", "REPLICA", "STANDBY", "LEDGER", "WAREHOUSE", "REDSHIFT", "INDEX", "COPY", "STORE"]),
        ("bolt.horizontal.fill", ["CACHE", "REDIS", "CDN", "CLOUDFRONT", "EDGE", "DAX", "MEMCACHED", "HIT"]),
        ("tray.full.fill", ["QUEUE", "SQS", "DLQ", "KAFKA", "STREAM", "KINESIS", "BUFFER", "INBOX", "OUTBOX", "SNS", "BATCH", "BACKLOG", "FIFO", "BROKER"]),
        ("arrow.triangle.branch", ["BALANCER", "ALB", "NLB", "ELB", "LB", "ROUTER", "ROUTE", "GATEWAY", "PROXY", "ORCHESTRATOR", "DISPATCH", "COORDINATOR", "HUB", "ROUTING", "FORK", "FAN-OUT", "MULTIPART"]),
        ("globe", ["INTERNET", "GLOBAL", "REGION", "WORLD", "DNS", "WEB", "PUBLIC"]),
        ("externaldrive.fill", ["S3", "BUCKET", "STORAGE", "EBS", "EFS", "DISK", "VOLUME", "BACKUP", "SNAPSHOT", "ARCHIVE", "GLACIER", "FSX", "PART", "STANDARD", "IA"]),
        ("sparkles", ["CLAUDE", "MODEL", "LLM", "AGENT", "AI"]),
        ("wrench.and.screwdriver.fill", ["TOOL", "TOOLS", "MCP", "SKILL", "HOOK", "PLUGIN", "TOOL_USE", "TOOL_RESULT", "PRETOOLUSE"]),
        ("person.2.fill", ["USERS", "TEAM", "PEOPLE", "CUSTOMERS", "STAKEHOLDERS", "STAKEHOLDER", "PARTY", "PEERS", "BUYERS", "RIDERS"]),
        ("person.fill", ["USER", "HUMAN", "YOU", "LEAD", "ENGINEER", "REVIEWER", "MANAGER", "CUSTOMER", "ADMIN", "WHO", "OWNER", "WRITER", "ANALYST", "PRINCIPAL", "DRIVER"]),
        ("iphone", ["PHONE", "MOBILE", "IOS"]),
        ("laptopcomputer", ["CLIENT", "APP", "BROWSER", "FRONTEND", "CALLER", "PRODUCER", "SENDER", "PUBLISHER"]),
        ("server.rack", ["SERVER", "API", "SERVICE", "WORKER", "LAMBDA", "EC2", "CONTAINER", "BACKEND", "HOST", "NODE", "INSTANCE", "CONSUMER", "SUBAGENT", "FUNCTION", "ECS", "EKS", "FARGATE", "MONOLITH", "ENI", "RUNNER"]),
        ("banknote.fill", ["MONEY", "CASH", "FUND", "FUNDS", "INVEST", "INVESTMENTS", "SAVING", "SAVINGS", "INCOME", "SALARY", "TAX", "FEE", "FEES", "COST", "BUDGET", "DEBT", "LOAN", "NPR", "SIP", "EMI", "SPEND", "BILL", "PORTFOLIO", "INSURANCE"]),
        ("doc.text.fill", ["DOC", "FILE", "LOG", "LOGS", "REPORT", "ADR", "RFC", "SPEC", "CLAUDE.MD", "NOTE", "NOTES", "SUMMARY", "PROMPT", "SCHEMA", "JSON", "TEMPLATE", "RULES", "RULE", "CONTEXT", "RECORDS", "CITATION", "FACTS", "PLAN", "ROADMAP", "SCOPE", "STRATEGY"]),
        ("checkmark.seal.fill", ["TEST", "TESTS", "EVAL", "EVALS", "CHECK", "VERIFY", "VALID", "VALIDATE", "DONE", "PASS", "SLO", "GRADER", "REVIEW"]),
        ("clock.fill", ["TIME", "TTL", "CLOCK", "YEAR", "YEARS", "LATENCY", "TIMEOUT", "WAIT", "SCHEDULE", "DEADLINE", "RTO", "RPO", "NOTICE"]),
        ("chart.line.uptrend.xyaxis", ["METRIC", "METRICS", "MONITOR", "ALARM", "GRAPH", "TREND", "SLI", "RETURNS", "GROWTH", "LOAD"]),
        ("bell.fill", ["ALERT", "NOTIFY", "EVENT", "EVENTS", "PAGER", "EVENTBRIDGE", "EMAIL"]),
        ("book.fill", ["READ", "LEARN", "STUDY", "GLOSSARY"]),
        ("trash.fill", ["DELETE", "REMOVE", "PURGE", "RECLAIMED", "UNUSED", "ORPHANED"]),
        ("hammer.fill", ["BUILD", "MAKE", "CREATE", "IMPLEMENT"]),
        ("wrench.adjustable.fill", ["FIX", "REMEDIATE", "PATCH", "REPAIR", "ADJUST", "TUNE"]),
        ("arrow.triangle.2.circlepath", ["UPDATE", "CHANGE", "RETRY", "REFRESH", "SYNC", "ROTATE", "IMPROVE"]),
        ("arrow.right.circle.fill", ["NEXT", "THEN", "FORWARD"]),
        ("magnifyingglass", ["QUERY", "SEARCH", "FIND", "FINDING", "INSPECT", "AUDIT", "DATA"]),
        ("questionmark.bubble.fill", ["ASK", "QUESTION", "QUESTIONS"]),
        ("text.bubble.fill", ["EXPLAIN", "TALK", "SAY", "PITCH", "STORY", "ANSWER", "FEEDBACK"]),
        ("pencil", ["WRITE", "DRAFT", "EDIT", "MARK"]),
        ("bolt.fill", ["ACTION", "ACT", "DO", "RUN", "EXECUTE", "TRIGGER"]),
        ("paperplane.fill", ["REQUEST", "REQUESTS", "SEND", "SUBMIT", "TRAFFIC"]),
        ("arrowshape.turn.up.left.fill", ["RESPONSE", "REPLY", "RETURN"]),
        ("flag.fill", ["START", "BEGIN", "KICKOFF", "MILESTONE"]),
        ("network", ["VPC", "SUBNET", "NETWORK", "PEERING", "VPN", "TRANSIT"]),
        ("person.crop.square.fill", ["ACCOUNT", "ACCOUNTS", "IDENTITY", "ROLE", "ROLES"]),
        ("checklist", ["TASK", "TASKS", "TODO", "STEPS"]),
        ("xmark.circle.fill", ["MISS", "MISSED", "DENY", "REJECT"]),
        ("exclamationmark.triangle.fill", ["ERROR", "FAIL", "FAILED", "FAILURE", "RISK", "INCIDENT", "OUTAGE", "ATTACK", "THREAT", "BUG", "SHOCK", "CRASH", "LOSS", "STAMPEDE", "BOTTLENECK", "EXPIRY", "STOLEN", "EMOTION", "DUPLICATE"]),
    ]

    static func symbol(for label: String) -> String {
        let up = label.uppercased()
        let tokens = Set(up.split { !$0.isLetter && !$0.isNumber && $0 != "." && $0 != "_" && $0 != "-" }.map(String.init))
        for (symbol, keys) in rules where keys.contains(where: { tokens.contains($0) || ($0.count >= 5 && up.contains($0)) }) {
            return symbol
        }
        return "square.stack.3d.up.fill"
    }
}

/// How a branch outcome ends: each kind has its own glyph and motion, so outcomes feel different.
enum OutcomeKind {
    case done, tool, cut, stop, pause, fork, plain

    static func of(_ label: String) -> OutcomeKind {
        let u = label.uppercased()
        func has(_ words: [String]) -> Bool { words.contains { u.contains($0) } }
        if has(["TOOL_USE", "TOOL", "RUN", "EXECUTE"]) { return .tool }
        if has(["MAX_TOKENS", "TRUNCAT", "MISS", "TIMEOUT", "CUT", "STOP_SEQUENCE"]) { return .cut }
        if has(["REFUSAL", "DENY", "DENIED", "BLOCK", "REJECT", "RETRIES OUT"]) { return .stop }
        if has(["PAUSE", "WAIT", "HUMAN", "REVIEW", "FALLBACK"]) { return .pause }
        if has(["FORK", "BRANCH"]) { return .fork }
        if has(["END_TURN", "DONE", "HIT", "RESPONSE", "SUCCESS", "VALUE", "RESUME", "COMPLETE", "PASS"]) { return .done }
        return .plain
    }

    var symbol: String {
        switch self {
        case .done: return "checkmark.circle.fill"
        case .tool: return "wrench.and.screwdriver.fill"
        case .cut: return "scissors"
        case .stop: return "xmark.octagon.fill"
        case .pause: return "pause.circle.fill"
        case .fork: return "arrow.triangle.branch"
        case .plain: return "circle.fill"
        }
    }

    var color: Color {
        switch self {
        case .done: return Theme.neonGreen
        case .tool: return Theme.neonCyan
        case .cut: return Theme.neonOrange
        case .stop: return Theme.neonRed
        case .pause: return Theme.neonYellow
        case .fork: return Theme.neonPurple
        case .plain: return Theme.neonPink
        }
    }
}

/// One explanation diagram, drawn isometric (see IsoExplain.swift / IsoScenes.swift).
/// The static layer is a cached image; only packets and highlights redraw, at 30 fps.
struct ExplainSceneView: View {
    let scene: ExplainScene
    var labels: [String] = []
    var color: Color = Theme.neonCyan

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    static let height: CGFloat = 250

    private var kind: ExplainScene { scene.resolved }

    private var allLabels: [String] {
        (labels.isEmpty ? kind.defaultLabels : labels).map { $0.uppercased() }
    }

    private func label(_ i: Int) -> String {
        allLabels.indices.contains(i) ? allLabels[i] : ""
    }

    var body: some View {
        let L = allLabels
        let col = RGBA(color)
        GeometryReader { geo in
            let size = CGSize(width: max(geo.size.width, 1), height: Self.height)
            ZStack {
                Image(uiImage: IsoSceneArt.background(scene: kind, labels: L, color: col, size: size))
                    .resizable()
                    .frame(width: size.width, height: size.height)
                TimelineView(.animation(minimumInterval: 1 / 30, paused: reduceMotion)) { tl in
                    let t = reduceMotion ? 1.3 : tl.date.timeIntervalSinceReferenceDate
                    Canvas { ctx, sz in
                        ctx.withCGContext { cg in
                            UIGraphicsPushContext(cg)
                            IsoScenes.drawFrame(IsoPen(cg, size: sz), kind, L, col, t: t)
                            UIGraphicsPopContext()
                        }
                    }
                }
            }
        }
        .frame(height: Self.height)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(color.opacity(0.45), lineWidth: 1))
        .accessibilityElement()
        .accessibilityLabel("Diagram: \(spoken)")
    }

    /// What VoiceOver reads: the nodes and the relationship the scene shows.
    private var spoken: String {
        let L = allLabels
        let rest = L.dropFirst().joined(separator: ", ")
        switch kind {
        case .flow: return "\(label(0)) sends \(label(2)) to \(label(1))" + (label(3).isEmpty ? "." : ", which returns \(label(3)).")
        case .sequence: return "Steps in order: \(L.joined(separator: ", "))."
        case .branch: return "\(label(0)) ends in exactly one of these outcomes: \(rest)."
        case .gate: return "\(label(1)) stands between \(label(0))" + (label(2).isEmpty ? "" : " and \(label(2))") + ". Some requests pass, others are stopped."
        case .versus: return "Compare \(label(0)) with \(label(1)). They are different things."
        case .fanout: return "\(label(0)) sends work through \(label(1)) to many \(label(2)) at once" + (label(3).isEmpty ? "." : ". Each \(label(3)) returns in any order and is matched by its tag.")
        case .surge: return "Many requests from \(label(0)) hit \(label(1)) at the same moment and overload it."
        case .dedupe: return "The same \(label(0)) arrives twice. \(label(1)) recognizes the repeat, so the second one changes nothing."
        case .loop: return "A repeating loop: \(L.joined(separator: ", "))."
        case .layers: return "Layers from top to bottom: \(L.joined(separator: ", "))."
        case .cache: return "\(label(0)) asks \(label(1)) first; on a miss it reads \(label(2)) and fills the cache."
        case .queue: return "\(label(0)) puts messages in \(label(1)); \(label(2)) processes them" + (label(3).isEmpty ? "." : "; failures go to \(label(3)).")
        case .split: return "\(label(0)) reach \(label(1)), which spreads requests across several \(label(2))."
        case .growth: return L.count > 1 ? "Bars growing: \(L.joined(separator: ", "))." : "A value growing over \(label(0).lowercased())."
        case .scale: return "A trade-off between \(label(0)) and \(label(1))."
        default: return ""
        }
    }

}

/// Cached static layers (floor, pads, objects, wires, labels), keyed by scene + labels + colour + width.
enum IsoSceneArt {
    private static let cache: NSCache<NSString, UIImage> = {
        let c = NSCache<NSString, UIImage>()
        c.countLimit = 40
        return c
    }()

    static func background(scene: ExplainScene, labels: [String], color: RGBA, size: CGSize) -> UIImage {
        let key = "\(scene.rawValue)|\(labels.joined(separator: "/"))|\(color.key)|\(Int(size.width))" as NSString
        if let hit = cache.object(forKey: key) { return hit }
        let format = UIGraphicsImageRendererFormat.preferred()
        format.opaque = true
        let img = UIGraphicsImageRenderer(size: size, format: format).image { ctx in
            IsoScenes.drawStatic(IsoPen(ctx.cgContext, size: size), scene, labels, color)
        }
        cache.setObject(img, forKey: key)
        return img
    }
}
