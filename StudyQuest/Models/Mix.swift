import Foundation

/// MIX: interleaved practice across two quest lines.
///
/// Why: interleaving (alternating related topics, ABAB) beats blocked practice (AAA-BBB) on later tests,
/// with a mean effect of about g = 0.42 (Brunmair & Richter, 2019). The effect is strongest when the two
/// topics are similar enough to confuse, and weak or negative for first-time reading. So MIX:
///   - only uses quests you have already cleared (practice, never first exposure),
///   - pairs two quests from two different lines that share vocabulary (similar = confusable),
///   - keeps some randomness (weighted pick among the best pairs) so it stays fresh,
///   - ends with a BRIDGE prompt: say how the two ideas connect or differ.
struct MixPair: Identifiable, Hashable {
    let a: (goal: GoalPlan, topic: Topic)
    let b: (goal: GoalPlan, topic: Topic)
    let shared: [String]

    var id: String { "\(a.topic.id)+\(b.topic.id)" }

    static func == (l: MixPair, r: MixPair) -> Bool { l.id == r.id }
    func hash(into h: inout Hasher) { h.combine(id) }

    var bridgePrompt: String {
        "In 2-3 sentences: how does \(a.topic.title) connect to, or differ from, \(b.topic.title)?"
    }
}

/// One step of a mix session: a written question, or a recall card when a quest has no written questions.
enum MixItem: Hashable {
    case question(topicID: String, QuizQuestion)
    case recall(topicID: String, prompt: String, answer: [String])
}

enum Mix {
    static let questionsPerTopic = 3
    static let xpPerCorrect = 5
    static let xpBridge = 15

    /// Words that carry meaning for similarity: terms, title words and long key-point words.
    static func vocabulary(_ t: Topic) -> Set<String> {
        let text = ([t.title] + t.terms + t.keyPoints).joined(separator: " ").lowercased()
        let words = text.split { !$0.isLetter && !$0.isNumber }.map(String.init).filter { $0.count >= 4 }
        return Set(words).subtracting(stopWords)
    }

    private static let stopWords: Set<String> = ["with", "that", "this", "from", "your", "when", "what", "each", "they",
                                                 "into", "only", "more", "than", "have", "uses", "use", "every", "need",
                                                 "does", "make", "same", "over", "then", "them", "their", "which", "where"]

    /// Pairing is O(n²) over cleared quests, and Today and Practice ask on every render, so the
    /// result is kept until the cleared set or the plans change.
    private static var memo: (key: Int, pairs: [MixPair])?

    /// Candidate pairs from cleared quests in two different lines, best (most shared vocabulary) first.
    static func pairs(goals: [GoalPlan], done: Set<String>) -> [MixPair] {
        var h = Hasher()
        h.combine(done)
        for g in goals { h.combine(g.id); h.combine(g.allTopics.count) }
        let key = h.finalize()
        if let m = memo, m.key == key { return m.pairs }
        let result = computePairs(goals: goals, done: done)
        memo = (key, result)
        return result
    }

    private static func computePairs(goals: [GoalPlan], done: Set<String>) -> [MixPair] {
        let cleared: [(GoalPlan, Topic, Set<String>)] = goals.flatMap { g in
            g.allTopics.filter { done.contains($0.id) && ($0.kind ?? "learn") == "learn" }.map { (g, $0, vocabulary($0)) }
        }
        var out: [(MixPair, Double)] = []
        for i in cleared.indices {
            for j in cleared.indices where j > i && cleared[i].0.id != cleared[j].0.id {
                let common = cleared[i].2.intersection(cleared[j].2)
                let union = cleared[i].2.union(cleared[j].2)
                let score = union.isEmpty ? 0 : Double(common.count) / Double(union.count)
                out.append((MixPair(a: (cleared[i].0, cleared[i].1), b: (cleared[j].0, cleared[j].1),
                                    shared: Array(common).sorted()), score))
            }
        }
        return out.sorted { $0.1 > $1.1 }.map(\.0)
    }

    /// Weighted random pick among the top pairs: similar pairs win more often, but not always.
    /// With a seed (today's date) the pick stays stable all day; without one it rerolls.
    static func pick(goals: [GoalPlan], done: Set<String>, avoiding: Set<String> = [], seed: UInt64? = nil) -> MixPair? {
        if let seed {
            var gen = SeededGenerator(seed: seed)
            return pick(goals: goals, done: done, avoiding: avoiding, using: &gen)
        }
        var gen = SystemRandomNumberGenerator()
        return pick(goals: goals, done: done, avoiding: avoiding, using: &gen)
    }

    static var todaySeed: UInt64 {
        UInt64(Calendar.current.ordinality(of: .day, in: .era, for: .now) ?? 0)
    }

    private static func pick<G: RandomNumberGenerator>(goals: [GoalPlan], done: Set<String>, avoiding: Set<String>, using gen: inout G) -> MixPair? {
        let all = pairs(goals: goals, done: done)
        let fresh = all.filter { !avoiding.contains($0.id) }
        let top = Array((fresh.isEmpty ? all : fresh).prefix(6))
        guard !top.isEmpty else { return nil }
        let weights = top.indices.map { Double(top.count - $0) }
        var r = Double.random(in: 0..<weights.reduce(0, +), using: &gen)
        for (i, w) in weights.enumerated() {
            if r < w { return top[i] }
            r -= w
        }
        return top.first
    }

    /// ABAB order: alternate the two quests so you switch context on every item.
    static func items(for pair: MixPair) -> [MixItem] {
        func list(_ t: Topic) -> [MixItem] {
            let qs = (t.questions ?? []).shuffled().prefix(questionsPerTopic).map { MixItem.question(topicID: t.id, $0) }
            if !qs.isEmpty { return Array(qs) }
            return [MixItem.recall(topicID: t.id, prompt: "Say the key points of: \(t.title)", answer: t.keyPoints)]
        }
        let a = list(pair.a.topic), b = list(pair.b.topic)
        var out: [MixItem] = []
        for i in 0..<max(a.count, b.count) {
            if i < a.count { out.append(a[i]) }
            if i < b.count { out.append(b[i]) }
        }
        return out
    }
}

/// Small deterministic generator (SplitMix64) so "today's mix" does not change on every redraw.
struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64
    init(seed: UInt64) { state = seed &+ 0x9E37_79B9_7F4A_7C15 }
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
