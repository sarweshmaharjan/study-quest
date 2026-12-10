import Foundation
#if canImport(FoundationModels)
import FoundationModels
#endif

struct ExplainResult: Equatable {
    var clarity: Int
    var precision: Int
    var focus: Int
    var covered: [String]
    var usedTerms: [String]
    var tip: String
    var onDevice: Bool

    var total: Int { Int((Double(clarity + precision + focus) / 3).rounded()) }
}

/// Scores a 60-second explanation against the topic's key points and terms.
/// Uses Apple's on-device model (iOS 26 + Apple Intelligence) when available,
/// otherwise a simple word-overlap heuristic. Correctness comes from the plan's
/// key points, not from the small model's own knowledge.
enum Scorer {
    static var aiAvailable: Bool {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) { return AIScorer.isAvailable }
        #endif
        return false
    }

    static func score(topic: Topic, transcript: String) async -> ExplainResult {
        let base = heuristic(topic: topic, transcript: transcript)
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *), AIScorer.isAvailable,
           let ai = try? await AIScorer.score(topic: topic, transcript: transcript) {
            // Terms used are counted in code: exact and cheap.
            var r = ai
            r.usedTerms = base.usedTerms
            return r
        }
        #endif
        return base
    }

    static func quiz(for topic: Topic) async -> [QuizQuestion] {
        if let q = topic.questions, !q.isEmpty { return q }
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *), AIScorer.isAvailable,
           let made = try? await AIScorer.makeQuiz(topic: topic), !made.isEmpty {
            return made
        }
        #endif
        return []
    }

    // MARK: - Heuristic fallback

    static func heuristic(topic: Topic, transcript: String) -> ExplainResult {
        let text = transcript.lowercased()
        let words = text.split { !$0.isLetter && !$0.isNumber && $0 != "_" }.map(String.init)
        let wordSet = Set(words)

        let used = topic.terms.filter { text.contains($0.lowercased()) }
        let precision = topic.terms.isEmpty ? 5 : Int((Double(used.count) / Double(topic.terms.count) * 10).rounded())

        var covered: [String] = []
        for point in topic.keyPoints {
            let keys = Set(point.lowercased().split { !$0.isLetter }.map(String.init).filter { $0.count > 4 })
            guard !keys.isEmpty else { continue }
            let hit = Double(keys.intersection(wordSet).count) / Double(keys.count)
            if hit >= 0.3 { covered.append(point) }
        }
        let coverage = topic.keyPoints.isEmpty ? 0.5 : Double(covered.count) / Double(topic.keyPoints.count)

        let first = text.split(separator: ".").first.map { $0.split(separator: " ").count } ?? 0
        var clarity = Int((coverage * 7).rounded()) + (first > 0 && first <= 25 ? 3 : 1)
        clarity = min(clarity, 10)

        // About 60 seconds of speech is 120-180 words.
        let focus: Int
        switch words.count {
        case 0..<30: focus = 2
        case 30..<90: focus = 6
        case 90..<220: focus = 9
        default: focus = 6
        }

        let missing = topic.keyPoints.first { !covered.contains($0) }
        let tip: String
        if words.count < 30 {
            tip = "Too short. Aim for 120-180 words: point first, then why, then one example."
        } else if let m = missing {
            tip = "You skipped: " + m
        } else if used.count < topic.terms.count {
            tip = "Use the exact terms: " + topic.terms.filter { !used.contains($0) }.joined(separator: ", ")
        } else {
            tip = "Solid. Next time, open with the conclusion in one sentence."
        }
        return ExplainResult(clarity: clarity, precision: precision, focus: focus, covered: covered,
                             usedTerms: used, tip: tip, onDevice: false)
    }
}

#if canImport(FoundationModels)
@available(iOS 26.0, *)
@Generable
struct AIExplainScore {
    @Guide(description: "0 to 10. Did the speaker state the main point clearly in the first sentence?")
    var clarity: Int
    @Guide(description: "0 to 10. Were the expected technical terms used correctly and specifically?")
    var precision: Int
    @Guide(description: "0 to 10. Did the speaker stay on the topic without drifting to other subjects?")
    var focus: Int
    @Guide(description: "Key points from the provided list that the speaker covered, copied exactly")
    var covered: [String]
    @Guide(description: "One short sentence with the single most useful fix")
    var tip: String
}

@available(iOS 26.0, *)
@Generable
struct AIQuizQuestion {
    @Guide(description: "A scenario-style multiple choice question")
    var question: String
    @Guide(description: "Exactly four answer options")
    var choices: [String]
    @Guide(description: "Index 0 to 3 of the correct option")
    var answerIndex: Int
    @Guide(description: "One sentence explaining why the answer is correct")
    var why: String
}

@available(iOS 26.0, *)
@Generable
struct AIQuiz {
    @Guide(description: "Three questions")
    var questions: [AIQuizQuestion]
}

@available(iOS 26.0, *)
enum AIScorer {
    static var isAvailable: Bool {
        if case .available = SystemLanguageModel.default.availability { return true }
        return false
    }

    static func score(topic: Topic, transcript: String) async throws -> ExplainResult {
        let session = LanguageModelSession(instructions: """
        You grade a software engineer's spoken explanation for a study app. Be strict but fair.
        Judge correctness ONLY against the provided key points. Do not add facts of your own.
        """)
        let prompt = """
        Topic: \(topic.title)
        Goal: \(topic.outcome)
        Key points:
        \(topic.keyPoints.map { "- " + $0 }.joined(separator: "\n"))
        Expected terms: \(topic.terms.joined(separator: ", "))
        Transcript:
        \(transcript)
        """
        let r = try await session.respond(to: prompt, generating: AIExplainScore.self).content
        func clamp(_ v: Int) -> Int { min(max(v, 0), 10) }
        let covered = r.covered.filter { topic.keyPoints.contains($0) }
        return ExplainResult(clarity: clamp(r.clarity), precision: clamp(r.precision), focus: clamp(r.focus),
                             covered: covered, usedTerms: [], tip: r.tip, onDevice: true)
    }

    static func makeQuiz(topic: Topic) async throws -> [QuizQuestion] {
        let session = LanguageModelSession(instructions: """
        You write exam-style multiple choice questions for a study app.
        Use ONLY the facts in the provided key points. Each question has exactly four options and one correct answer.
        """)
        let prompt = """
        Topic: \(topic.title)
        Key points:
        \(topic.keyPoints.map { "- " + $0 }.joined(separator: "\n"))
        """
        let quiz = try await session.respond(to: prompt, generating: AIQuiz.self).content
        return quiz.questions.compactMap { q in
            guard q.choices.count >= 2, q.answerIndex >= 0, q.answerIndex < q.choices.count else { return nil }
            // Small models tend to put the right answer first: shuffle and track where it lands.
            let right = q.choices[q.answerIndex]
            let choices = q.choices.shuffled()
            return QuizQuestion(q: q.question, choices: choices, answer: choices.firstIndex(of: right) ?? 0, why: q.why)
        }
    }
}
#endif
