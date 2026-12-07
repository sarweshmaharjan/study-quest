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
    /// Sprite class: knight, bishop, pawn, bard, king, queen, rook.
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

    var prompt: String { explainPrompt ?? "Explain \(title.lowercased()) in 60 seconds." }
    var kindLabel: String { (kind ?? "learn").uppercased() }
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
