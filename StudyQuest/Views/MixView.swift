import SwiftUI

/// MIX session: questions from two cleared quests in two quest lines, alternated (ABAB),
/// then a BRIDGE prompt that links the two ideas. About 5-8 minutes. See Models/Mix.swift for the why.
struct MixView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("mixXP") private var mixXP = 0
    @AppStorage("mixLastDay") private var mixLastDay = ""

    private let pair: MixPair
    private let items: [MixItem]
    @State private var index = 0
    @State private var picked: Int? = nil
    @State private var revealed = false
    @State private var correct = 0
    @State private var earned = 0
    @State private var bridge = ""
    @State private var bridgeShown = false
    @State private var finished = false
    @State private var reaction: HeroReaction = .none
    @State private var reactionStart: Date = .distantPast

    init(pair: MixPair) {
        self.pair = pair
        self.items = Mix.items(for: pair)
    }

    var body: some View {
        NavigationStack {
            RetroScreen(lazy: false) {
                RetroHeader(title: "MIX", subtitle: "TWO LINES · SWITCH EVERY QUESTION · +\(earned) XP", color: Theme.neonPink)
                PixelBar(progress: Double(index) / Double(max(items.count + 1, 1)), color: Theme.neonPink)
                    .accessibilityLabel("Mix progress")
                matchup

                if finished {
                    resultPanel
                } else if index < items.count {
                    itemView(items[index])
                } else {
                    bridgePanel
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Close") { dismiss() }
                        .font(.subheadline.weight(.black))
                }
            }
        }
    }

    // MARK: - Pieces

    private func side(_ goal: GoalPlan, _ topic: Topic, active: Bool, reacting: Bool) -> some View {
        let c = Theme.color(goal.color)
        return VStack(spacing: 6) {
            HeroSprite(rows: PixelArt.hero(Campaign.sprite(goal)), pixel: 3.5,
                       reaction: reacting ? reaction : .none, reactionStart: reacting ? reactionStart : .distantPast)
            Text(goal.short).font(.caption2.weight(.black)).foregroundStyle(c)
            Text(topic.title).font(.caption.weight(.bold)).foregroundStyle(.white)
                .multilineTextAlignment(.center).lineLimit(3)
        }
        .frame(maxWidth: .infinity)
        .padding(10)
        .background(active ? c.opacity(0.18) : .clear, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(c.opacity(active ? 0.9 : 0.3), lineWidth: active ? 2 : 1))
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(active ? .isSelected : [])
    }

    private var currentTopicID: String? {
        guard index < items.count else { return nil }
        switch items[index] {
        case .question(let id, _), .recall(let id, _, _): return id
        }
    }

    private var matchup: some View {
        let id = currentTopicID
        return HStack(spacing: 8) {
            side(pair.a.goal, pair.a.topic, active: id == pair.a.topic.id || id == nil, reacting: id == pair.a.topic.id)
            Text("VS").font(.headline.weight(.black)).foregroundStyle(Theme.neonYellow).accessibilityHidden(true)
            side(pair.b.goal, pair.b.topic, active: id == pair.b.topic.id || id == nil, reacting: id == pair.b.topic.id)
        }
    }

    @ViewBuilder
    private func itemView(_ item: MixItem) -> some View {
        switch item {
        case .question(_, let q):
            RetroSection("Question \(index + 1) of \(items.count)", icon: "questionmark.circle.fill", color: Theme.neonPink) {
                Text(q.q).font(.body.weight(.semibold)).foregroundStyle(.white)
            }
            ForEach(Array(q.choices.enumerated()), id: \.offset) { i, choice in
                Button {
                    guard picked == nil else { return }
                    picked = i
                    if i == q.answer {
                        correct += 1
                        gain(Mix.xpPerCorrect)
                        Haptics.success()
                        react(.cheer)
                    } else {
                        Haptics.warning()
                        react(.hit)
                    }
                } label: {
                    Text(choice)
                        .font(.subheadline.weight(.bold))
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .foregroundStyle(.white)
                        .panel(color(for: i, q))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Choice \(i + 1): \(choice)")
                .accessibilityValue(picked == nil ? "" : (i == q.answer ? "correct answer" : (i == picked ? "your answer, wrong" : "")))
            }
            if let p = picked {
                RetroSection(p == q.answer ? "Correct" : "Not quite", icon: p == q.answer ? "checkmark" : "xmark",
                             color: p == q.answer ? Theme.neonGreen : Theme.neonRed) {
                    Text(q.why).font(.subheadline).foregroundStyle(.white.opacity(0.9))
                }
                RetroPrimaryButton(title: "Switch", color: Theme.neonPink) { next() }
            }
        case .recall(_, let prompt, let answer):
            RetroSection("Recall \(index + 1) of \(items.count)", icon: "brain.head.profile", color: Theme.neonPink) {
                Text(prompt).font(.body.weight(.semibold)).foregroundStyle(.white)
                Text("Say it out loud first, then reveal.").font(.caption).foregroundStyle(.white.opacity(0.6))
            }
            if revealed {
                RetroSection("Key points", icon: "list.bullet", color: Theme.neonCyan) {
                    Bullets(items: answer, color: Theme.neonCyan)
                }
                HStack(spacing: 10) {
                    gradeButton("Missed it", Theme.neonOrange, gotIt: false)
                    gradeButton("Got it", Theme.neonGreen, gotIt: true)
                }
            } else {
                RetroPrimaryButton(title: "Reveal", color: Theme.neonCyan) { revealed = true }
            }
        }
    }

    private func gradeButton(_ title: String, _ c: Color, gotIt: Bool) -> some View {
        Button {
            if gotIt { correct += 1; gain(Mix.xpPerCorrect); Haptics.success(); react(.cheer) } else { Haptics.tap() }
            next()
        } label: {
            Text(title.uppercased()).font(.headline.weight(.black)).frame(maxWidth: .infinity).padding(.vertical, 14)
                .foregroundStyle(c)
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(c, lineWidth: 2))
        }
        .buttonStyle(.plain)
    }

    private var bridgePanel: some View {
        VStack(spacing: 12) {
            RetroSection("Bridge", icon: "point.3.connected.trianglepath.dotted", color: Theme.neonYellow) {
                Text(pair.bridgePrompt).font(.body.weight(.semibold)).foregroundStyle(.white)
                if !pair.shared.isEmpty {
                    Text("SHARED IDEAS: " + pair.shared.prefix(5).joined(separator: ", ").uppercased())
                        .font(.caption2.weight(.black)).foregroundStyle(Theme.neonYellow)
                }
            }
            TextField("Type or dictate (keyboard mic)", text: $bridge, axis: .vertical)
                .lineLimit(3...6)
                .neonField(Theme.neonYellow)
            if bridgeShown {
                RetroSection(pair.a.topic.title, icon: "a.circle.fill", color: Theme.color(pair.a.goal.color)) {
                    Bullets(items: pair.a.topic.keyPoints, color: Theme.color(pair.a.goal.color))
                }
                RetroSection(pair.b.topic.title, icon: "b.circle.fill", color: Theme.color(pair.b.goal.color)) {
                    Bullets(items: pair.b.topic.keyPoints, color: Theme.color(pair.b.goal.color))
                }
                RetroPrimaryButton(title: "Finish mix", color: Theme.neonGreen) { finish() }
            } else {
                RetroPrimaryButton(title: "Check against key points", color: Theme.neonYellow,
                                   enabled: bridge.split(separator: " ").count >= 8) {
                    bridgeShown = true
                    gain(Mix.xpBridge)
                    Haptics.success()
                }
                Button("Skip bridge") { finish() }
                    .font(.caption.weight(.black)).foregroundStyle(.white.opacity(0.6))
            }
        }
    }

    private var resultPanel: some View {
        VStack(spacing: 12) {
            RetroSection("Mix cleared", icon: "sparkles", color: Theme.neonGreen) {
                Text("+\(earned) XP · \(correct)/\(items.count) RIGHT")
                    .font(.title3.weight(.black)).foregroundStyle(Theme.neonGreen)
                Text("Mixed practice feels harder than one topic at a time. That effort is what makes it stick.")
                    .font(.subheadline).foregroundStyle(.white.opacity(0.85))
            }
            RetroPrimaryButton(title: "Done", color: Theme.neonGreen) { dismiss() }
        }
    }

    // MARK: - Actions

    private func color(for i: Int, _ q: QuizQuestion) -> Color {
        guard let p = picked else { return .white.opacity(0.35) }
        if i == q.answer { return Theme.neonGreen }
        if i == p { return Theme.neonRed }
        return .white.opacity(0.2)
    }

    private func react(_ r: HeroReaction) {
        reaction = r
        reactionStart = .now
    }

    /// XP is banked the moment it is earned, so closing early never loses it. XP never goes down.
    private func gain(_ n: Int) {
        earned += n
        mixXP += n
        Activity.record()
    }

    private func next() {
        picked = nil
        revealed = false
        withAnimation(.snappy) { index += 1 }
    }

    private func finish() {
        mixLastDay = DayKey.today
        withAnimation(.snappy) { finished = true }
        Haptics.success()
    }
}
