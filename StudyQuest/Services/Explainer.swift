import Foundation

/// Where an explanation came from, shown in small print.
enum ExplainSource {
    case plan, keyPoints

    var label: String {
        switch self {
        case .plan: return "WRITTEN FOR THIS QUEST"
        case .keyPoints: return "FROM THE KEY POINTS"
        }
    }
}

/// EXPLANATION steps are pre-written in the plan files (tools/plangen/content_explain*.py), so they
/// load instantly and never change between runs. If a plan file has none, each key point becomes a step.
enum Explainer {
    static func steps(for topic: Topic) -> (steps: [ExplainStep], source: ExplainSource) {
        if let e = topic.explain, !e.isEmpty { return (e, .plan) }
        return (fallback(topic), .keyPoints)
    }

    static func fallback(_ topic: Topic) -> [ExplainStep] {
        let scene = ExplainScene.guess(from: topic.title + " " + topic.keyPoints.joined(separator: " "))
        return topic.keyPoints.map { point in
            ExplainStep(scene: scene.rawValue, labels: nil, text: [point])
        }
    }
}
