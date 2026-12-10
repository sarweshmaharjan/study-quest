import SwiftUI

/// EXPLANATION: Lead Engineer level, ASD-STE100 style, one animated scene per step. First stop of
/// round 1, before LEARN. Words in the sentence that name a diagram node are coloured like the
/// diagram, so picture and words point at the same thing.
struct ExplainView: View {
    private let topic: Topic
    private let color: Color
    private let onDone: () -> Void

    private let steps: [ExplainStep]
    private let source: ExplainSource
    @State private var index = 0

    init(topic: Topic, color: Color, onDone: @escaping () -> Void) {
        self.topic = topic
        self.color = color
        self.onDone = onDone
        let r = Explainer.steps(for: topic)
        self.steps = r.steps
        self.source = r.source
    }

    var body: some View {
        VStack(spacing: 16) {
            RetroHeader(title: "EXPLANATION", subtitle: topic.title.uppercased(), color: color)

            if steps.indices.contains(index) {
                let step = steps[index]
                let scene = ExplainScene(rawValue: step.scene) ?? ExplainScene.guess(from: step.text.joined(separator: " "))

                HStack(spacing: 6) {
                    ForEach(steps.indices, id: \.self) { i in
                        Capsule()
                            .fill(i == index ? color : (i < index ? color.opacity(0.5) : Color.white.opacity(0.15)))
                            .frame(height: 6)
                    }
                }

                ExplainSceneView(scene: scene, labels: step.labels ?? [], color: color)
                    .id("\(topic.id)-\(index)")
                    .transition(.opacity)

                VStack(alignment: .leading, spacing: 10) {
                    Text("STEP \(index + 1) OF \(steps.count)")
                        .font(.caption2.weight(.black))
                        .foregroundStyle(color)
                    ForEach(step.text, id: \.self) { sentence in
                        Text(highlighted(sentence, labels: step.labels ?? []))
                            .font(.system(.title3, design: .rounded).weight(.semibold))
                            .foregroundStyle(.white)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .panel(color)

                HStack(spacing: 10) {
                    if index > 0 {
                        Button {
                            Haptics.tap()
                            withAnimation(.snappy) { index -= 1 }
                        } label: {
                            Text("◀ BACK")
                                .font(.headline.weight(.black))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .foregroundStyle(color)
                                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(color, lineWidth: 2))
                        }
                        .buttonStyle(.plain)
                    }
                    RetroPrimaryButton(title: index + 1 < steps.count ? "Next" : "Got it, to learn", color: color) {
                        Haptics.tap()
                        if index + 1 < steps.count {
                            withAnimation(.snappy) { index += 1 }
                        } else {
                            onDone()
                        }
                    }
                }

                Text(source.label)
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.45))
            } else {
                RetroPrimaryButton(title: "To learn", color: color) { onDone() }
            }
        }
    }

    /// Colours each phrase that matches a diagram label (case-insensitive, underscores and spaces alike).
    /// Whole words only (plural -s/-es allowed): the label API colours "APIs", not the "api" inside "rapid".
    private func highlighted(_ sentence: String, labels: [String]) -> AttributedString {
        var out = AttributedString(sentence)
        let ns = sentence as NSString
        for label in labels {
            for variant in Set([label, label.replacingOccurrences(of: "_", with: " "), label.replacingOccurrences(of: " ", with: "_")]) {
                let needle = variant.trimmingCharacters(in: .whitespaces)
                guard needle.count >= 3,
                      let re = try? NSRegularExpression(pattern: "(?<![\\p{L}\\p{N}])" + NSRegularExpression.escapedPattern(for: needle) + "(?:e?s)?(?![\\p{L}\\p{N}])",
                                                        options: .caseInsensitive) else { continue }
                for m in re.matches(in: sentence, range: NSRange(location: 0, length: ns.length)) {
                    guard let r = Range(m.range, in: sentence), let ar = Range(r, in: out) else { continue }
                    out[ar].foregroundColor = color
                    out[ar].inlinePresentationIntent = .stronglyEmphasized
                }
            }
        }
        return out
    }
}
