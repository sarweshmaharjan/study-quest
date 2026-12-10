import Foundation

// Plan files come from the `knowledge` repo (plans/*.json). Keep decoding tolerant:
// optional fields use `?` so older or newer plan files still load.

struct PlanIndex: Codable {
    let schemaVersion: Int
    let updated: String?
    let startDate: String
    let hoursPerWeek: Int?
    let goals: [GoalRef]
}

struct GoalRef: Codable, Hashable, Identifiable {
    let id: String
    let castle: String?
    let hero: String?
    let bonus: Bool?
    let title: String
    let short: String
    let color: String
    let icon: String
    let file: String
    let topics: Int?
}

struct GoalPlan: Codable, Hashable, Identifiable {
    let schemaVersion: Int
    let id: String
    /// Castle style on the campaign map (CastleStyle): fortress, royal, crystal, palace, treasury,
    /// observatory, harbor, citadel, nexus, mint. Unknown ids get a stable style.
    let castle: String?
    /// Legacy sprite class from v1 plans. No longer drawn: heroes now show their rank (Campaign).
    let hero: String?
    /// Bonus quest lines are not on the calendar; played in order on long days.
    let bonus: Bool?
    let title: String
    let short: String
    let color: String
    let icon: String
    let deadline: Deadline
    let doneDefinition: [String]
    let notes: [String]?
    let sources: [LinkItem]?
    let weeks: [PlanWeek]

    var allTopics: [Topic] { weeks.flatMap { $0.days.map(\.topic) } }
    var isBonus: Bool { bonus ?? false }
}

struct Deadline: Codable, Hashable {
    let week: Int
    let label: String
}

struct LinkItem: Codable, Hashable {
    let title: String
    let url: String?
    /// "doc", "blog" or "video" for hand-picked sources; nil for search links.
    var kind: String? = nil

    var icon: String {
        switch kind {
        case "video": return "play.rectangle.fill"
        case "blog": return "newspaper.fill"
        case "doc": return "book.closed.fill"
        default: return "magnifyingglass"
        }
    }
}

struct PlanWeek: Codable, Hashable, Identifiable {
    let week: Int
    let theme: String
    let days: [PlanDay]
    var id: Int { week }
}

struct PlanDay: Codable, Hashable, Identifiable {
    /// 1 = Monday ... 7 = Sunday
    let weekday: Int
    let topic: Topic
    var id: String { topic.id }
}

struct Topic: Codable, Hashable, Identifiable {
    let id: String
    let title: String
    let depth: String
    let outcome: String
    let keyPoints: [String]
    let terms: [String]
    let learn: [LinkItem]?
    let questions: [QuizQuestion]?
    let explainPrompt: String?
    let build: String
    let kind: String?
    let domain: String?
    let minutes: Int?
    /// Lead Engineer level explanation (ASD-STE100 style) with one animated isometric scene per step.
    /// Optional: when missing, each key point becomes a step (Explainer.fallback).
    let explain: [ExplainStep]?

    var prompt: String { explainPrompt ?? "Explain \(title.lowercased()) in 60 seconds." }
    var kindLabel: String { (kind ?? "learn").uppercased() }
}

struct ExplainStep: Codable, Hashable {
    /// One of ExplainScene's raw values (scene vocabulary v2): flow, sequence, branch, gate, versus, fanout,
    /// surge, dedupe, loop, layers, cache, queue, split, growth, scale.
    let scene: String
    /// Labels drawn inside the scene (short, uppercase works best).
    let labels: [String]?
    /// 1-3 short sentences.
    let text: [String]
}

struct QuizQuestion: Codable, Hashable {
    let q: String
    let choices: [String]
    let answer: Int
    let why: String
}

enum Weekday {
    static let short = ["MON", "TUE", "WED", "THU", "FRI", "SAT", "SUN"]

    /// Monday = 1 ... Sunday = 7
    static func today(_ date: Date = .now) -> Int {
        let w = Calendar.current.component(.weekday, from: date) // Sunday = 1
        return ((w + 5) % 7) + 1
    }

    static func name(_ weekday: Int) -> String {
        short[max(0, min(6, weekday - 1))]
    }
}
