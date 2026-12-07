import SwiftUI
import SwiftData

struct GoalView: View {
    @EnvironmentObject private var store: PlanStore
    @Query private var progress: [TopicProgress]
    private let goal: GoalPlan

    init(goal: GoalPlan) {
        self.goal = goal
    }

    private var color: Color { Theme.color(goal.color) }

    var body: some View {
        RetroScreen {
            RetroHeader(title: goal.short, subtitle: goal.title.uppercased(), color: color)

            heroPanel

            RetroSection("Done means", icon: "checkmark.seal.fill", color: color) {
                Bullets(items: goal.doneDefinition, color: color)
                Text(goal.deadline.label.uppercased())
                    .font(.caption.weight(.black))
                    .foregroundStyle(Theme.neonYellow)
            }

            if let notes = goal.notes, !notes.isEmpty {
                RetroSection("Heads up", icon: "exclamationmark.triangle.fill", color: Theme.neonOrange) {
                    Bullets(items: notes, color: Theme.neonOrange)
                }
            }

            if let sources = goal.sources, !sources.isEmpty {
                RetroSection("Official sources", icon: "link", color: Theme.neonCyan) {
                    LinkList(items: sources)
                }
            }

            SectionHeader(title: goal.isBonus ? "STAGES" : "WEEKS", icon: goal.isBonus ? "star.circle" : "calendar", color: color)
                .frame(maxWidth: .infinity, alignment: .leading)

            ForEach(goal.weeks) { week in
                NavigationLink {
                    WeekView(goal: goal, week: week)
                } label: {
                    weekRow(week)
                }
                .buttonStyle(.plain)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
    }

    private var heroPanel: some View {
        let done = Set(progress.filter(\.isDone).map(\.topicID))
        let missed = store.missed(goal: goal, done: done, withinDays: 7).count
        let st = HeroState.from(missed: missed)
        let topics = goal.allTopics
        let cleared = topics.filter { done.contains($0.id) }.count
        return HStack(spacing: 14) {
            HeroSprite(rows: PixelArt.hero(goal.hero), state: st, pixel: 5)
            VStack(alignment: .leading, spacing: 6) {
                Text("\(PixelArt.heroTitle(goal.hero)) · \(st.label)")
                    .font(.headline.weight(.black))
                    .foregroundStyle(st.color)
                PixelBar(progress: st.hp, color: st.color, segments: 10, height: 8)
                Text("\(cleared) / \(topics.count) QUESTS CLEARED")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.white.opacity(0.7))
                if missed > 0 {
                    Text("\(missed) MISSED THIS WEEK: PLAY THEM TO HEAL")
                        .font(.caption2.weight(.black))
                        .foregroundStyle(Theme.neonOrange)
                }
            }
        }
        .panel(color)
    }

    private func weekRow(_ week: PlanWeek) -> some View {
        let ids = Set(week.days.map(\.topic.id))
        let done = progress.filter { ids.contains($0.topicID) && $0.isDone }.count
        let isCurrent = !goal.isBonus && week.week == store.currentWeek
        let rowColor = isCurrent ? Theme.neonYellow : color
        return HStack(spacing: 12) {
            Text(String(format: "%02d", week.week))
                .font(.title2.weight(.black))
                .foregroundStyle(rowColor)
                .frame(width: 44)
            VStack(alignment: .leading, spacing: 4) {
                Text(week.theme.uppercased())
                    .font(.caption.weight(.black))
                    .foregroundStyle(.white)
                    .lineLimit(2)
                Text(week.days.map(\.topic.title).joined(separator: " · "))
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.6))
                    .lineLimit(2)
            }
            Spacer()
            VStack(spacing: 2) {
                Text("\(done)/\(week.days.count)").font(.caption.weight(.black))
                if isCurrent { Text("NOW").font(.caption2.weight(.black)) }
            }
            .foregroundStyle(done == week.days.count ? Theme.neonGreen : rowColor)
        }
        .panel(rowColor)
    }
}

struct LinkList: View {
    let items: [LinkItem]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(items, id: \.self) { item in
                if let s = item.url, let url = URL(string: s) {
                    Link(destination: url) {
                        HStack(alignment: .top, spacing: 6) {
                            Image(systemName: "arrow.up.right.square")
                            Text(item.title).multilineTextAlignment(.leading)
                        }
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(Theme.neonCyan)
                    }
                } else {
                    Text("▸ " + item.title).font(.subheadline).foregroundStyle(.white.opacity(0.85))
                }
            }
        }
    }
}
