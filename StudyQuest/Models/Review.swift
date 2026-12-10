import Foundation
import SwiftData

/// Spaced-repetition state for one review card. Cards themselves are derived from the plans
/// (cleared topics), so only the schedule is stored.
@Model
final class ReviewState {
    @Attribute(.unique) var cardID: String
    /// Leitner box 1...6. Higher box = longer gap.
    var box: Int = 1
    var due: Date = Date.now
    var lastReviewed: Date? = nil
    var reviews: Int = 0

    init(cardID: String) {
        self.cardID = cardID
    }
}

struct ReviewCard: Identifiable, Hashable {
    enum Kind: Hashable { case recall, term }

    let id: String
    let kind: Kind
    let goal: GoalPlan
    let topic: Topic
    let front: String
    let back: [String]
}

enum ReviewGrade {
    case again, good, easy
}

enum Review {
    static let dailyCap = 12
    /// Days until the next review for each box.
    static let gaps = [1, 2, 4, 8, 16, 32]

    /// All cards for cleared topics: one recall card per topic plus one card per term.
    static func cards(goals: [GoalPlan], done: Set<String>) -> [ReviewCard] {
        var out: [ReviewCard] = []
        for g in goals {
            for t in g.allTopics where done.contains(t.id) {
                out.append(ReviewCard(id: "recall:\(t.id)", kind: .recall, goal: g, topic: t,
                                      front: "Say the key points of: \(t.title)", back: t.keyPoints))
                for term in t.terms {
                    let hint = t.keyPoints.first { $0.lowercased().contains(term.lowercased()) } ?? t.outcome
                    out.append(ReviewCard(id: "term:\(t.id):\(term.lowercased())", kind: .term, goal: g, topic: t,
                                          front: "Explain the term: \(term)", back: ["From: \(t.title)", hint]))
                }
            }
        }
        return out
    }

    /// Cards due now. New cards (never reviewed) become due the day after their topic was cleared.
    static func due(cards: [ReviewCard], states: [String: ReviewState], clearedAt: [String: Date], now: Date = .now) -> [ReviewCard] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: now)
        let dueCards = cards.filter { card in
            if let s = states[card.id] { return s.due <= now }
            guard let cleared = clearedAt[card.topic.id] else { return false }
            return cal.startOfDay(for: cleared) < today
        }
        // Recall cards first, then oldest topics first; cap the session so it stays ~5 minutes.
        return Array(dueCards.sorted { a, b in
            if a.kind != b.kind { return a.kind == .recall }
            return (clearedAt[a.topic.id] ?? now) < (clearedAt[b.topic.id] ?? now)
        }.prefix(dailyCap))
    }

    static func apply(_ grade: ReviewGrade, to state: ReviewState, now: Date = .now) {
        switch grade {
        case .again: state.box = 1
        case .good: state.box = min(state.box + 1, gaps.count)
        case .easy: state.box = min(state.box + 2, gaps.count)
        }
        let days = grade == .again ? 1 : gaps[state.box - 1]
        state.due = Calendar.current.date(byAdding: .day, value: days, to: Calendar.current.startOfDay(for: now)) ?? now
        state.lastReviewed = now
        state.reviews += 1
    }
}
