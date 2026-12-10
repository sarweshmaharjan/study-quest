import Foundation
import SwiftData

/// One row per finished (or started) topic. New stored properties need default values
/// so old saves keep loading.
@Model
final class TopicProgress {
    @Attribute(.unique) var topicID: String
    var goalID: String
    var quizCorrect: Int = 0
    var quizTotal: Int = 0
    var clarity: Int = 0
    var precision: Int = 0
    var focus: Int = 0
    var explainScore: Int = 0
    /// No longer written (privacy): kept only so old stores still load. RootView clears old values once.
    var transcript: String = ""
    var tip: String = ""
    var usedTermsJSON: String = "[]"
    var buildDone: Bool = false
    var completedAt: Date? = nil
    var attempts: Int = 0
    var xp: Int = 0
    /// 15-minute rounds finished in the current run (0...3). 3 = cleared.
    var roundsDone: Int = 0

    init(topicID: String, goalID: String) {
        self.topicID = topicID
        self.goalID = goalID
    }

    var isDone: Bool { completedAt != nil }

    var usedTerms: [String] {
        get { (try? JSONDecoder().decode([String].self, from: Data(usedTermsJSON.utf8))) ?? [] }
        set { usedTermsJSON = (try? String(data: JSONEncoder().encode(newValue), encoding: .utf8)) ?? "[]" }
    }
}

enum XP {
    /// Never take XP away. Re-doing a topic only keeps the best run.
    static func award(quizCorrect: Int, explainScore: Int, buildDone: Bool) -> Int {
        10 + quizCorrect * 5 + explainScore * 3 + (buildDone ? 15 : 0)
    }

    static func rank(for xp: Int) -> (name: String, next: Int) {
        let ranks: [(String, Int)] = [("ROOKIE", 0), ("APPRENTICE", 500), ("BUILDER", 1500), ("ENGINEER", 3500),
                                      ("ARCHITECT", 6500), ("LEAD", 10000), ("LEGEND", 15000)]
        var current = ranks[0]
        var next = ranks[1].1
        for (i, r) in ranks.enumerated() where xp >= r.1 {
            current = r
            next = i + 1 < ranks.count ? ranks[i + 1].1 : r.1
        }
        return (current.0, next)
    }
}
