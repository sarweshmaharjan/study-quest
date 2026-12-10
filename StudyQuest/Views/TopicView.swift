import SwiftUI
import SwiftData

struct TopicView: View {
    @Query private var progress: [TopicProgress]
    @State private var playing = false
    @State private var restart: StagePick? = nil
    private let goal: GoalPlan
    private let topic: Topic

    init(goal: GoalPlan, topic: Topic) {
        self.goal = goal
        self.topic = topic
    }

    private var color: Color { Theme.color(goal.color) }
    private var record: TopicProgress? { progress.first { $0.topicID == topic.id } }

    var body: some View {
        RetroScreen {
            RetroHeader(title: topic.title.uppercased(), subtitle: (topic.domain ?? goal.title).uppercased(), color: color)

            HStack(spacing: 6) {
                RetroChip(title: topic.depth, color: Theme.depth(topic.depth), filled: true)
                RetroChip(title: topic.kindLabel, color: color)
                RetroChip(title: "\(topic.minutes ?? 60) MIN", icon: "clock", color: .white.opacity(0.7))
            }

            RetroSection("You should be able to", icon: "target", color: Theme.neonYellow) {
                Text(topic.outcome).font(.body.weight(.semibold)).foregroundStyle(.white)
            }

            RetroSection("Terms to use", icon: "character.book.closed", color: Theme.neonPurple) {
                ChipFlow(items: topic.terms, highlighted: Set(record?.usedTerms ?? []))
            }

            RetroSection("Zero-budget practical", icon: "hammer.fill", color: Theme.neonOrange) {
                Text(topic.build).font(.subheadline).foregroundStyle(.white.opacity(0.9))
            }

            if let r = record, r.attempts > 0 {
                RetroSection("Best run", icon: "trophy.fill", color: Theme.neonGreen) {
                    HStack {
                        stat("QUIZ", r.quizTotal > 0 ? "\(r.quizCorrect)/\(r.quizTotal)" : "–")
                        stat("EXPLAIN", "\(r.explainScore)/10")
                        stat("XP", "+\(r.xp)")
                    }
                    if !r.tip.isEmpty {
                        Text("TIP: " + r.tip).font(.caption).foregroundStyle(.white.opacity(0.75))
                    }
                }
            }

            RetroPrimaryButton(title: record?.isDone == true ? "Replay" : ((record?.roundsDone ?? 0) > 0 ? "Resume" : "Start"), color: color) {
                Haptics.tap()
                playing = true
            }

            RetroSection("Start at a stage", icon: "arrow.counterclockwise", color: .white.opacity(0.7)) {
                Text("Jump to any stage. Only your place changes: XP and best scores are kept.")
                    .font(.caption).foregroundStyle(.white.opacity(0.65))
                HStack(spacing: 6) {
                    ForEach(SessionView.Stage.playable, id: \.self) { st in
                        Button {
                            Haptics.tap()
                            restart = StagePick(stage: st)
                        } label: {
                            VStack(spacing: 4) {
                                Image(systemName: st.icon).font(.body.weight(.bold))
                                Text(st.name).font(.system(size: 9, weight: .black, design: .monospaced))
                                    .lineLimit(1).minimumScaleFactor(0.6)
                            }
                            .frame(maxWidth: .infinity, minHeight: 50)
                            .foregroundStyle(color)
                            .background(color.opacity(0.1), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(color.opacity(0.5), lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Restart at \(st.name.lowercased())")
                        .accessibilityHint(st.hint)
                    }
                }
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .fullScreenCover(isPresented: $playing) {
            SessionView(goal: goal, topic: topic)
        }
        .fullScreenCover(item: $restart) { pick in
            SessionView(goal: goal, topic: topic, startAt: pick.stage)
        }
    }

    private func stat(_ label: String, _ value: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(.headline.weight(.black)).foregroundStyle(.white)
            Text(label).font(.caption2.weight(.black)).foregroundStyle(.white.opacity(0.55))
        }
        .frame(maxWidth: .infinity)
    }
}

struct StagePick: Identifiable {
    let stage: SessionView.Stage
    var id: Int { stage.rawValue }
}
