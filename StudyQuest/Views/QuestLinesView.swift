import SwiftUI
import SwiftData

/// QUESTS tab: every quest line, scheduled and bonus. Each opens on its table of contents (GoalView).
struct QuestLinesView: View {
    @EnvironmentObject private var store: PlanStore
    @Query private var progress: [TopicProgress]

    init() {}

    var body: some View {
        let done = Stats.doneIDs(progress)
        RetroScreen {
            RetroHeader(title: "QUESTS", subtitle: "YOUR KINGDOMS · TAP ONE FOR ITS CAMPAIGN MAP")

            GameHUD()

            SectionHeader(title: "ON THE CALENDAR", icon: "calendar", color: Theme.neonYellow)
                .frame(maxWidth: .infinity, alignment: .leading)
            ForEach(store.scheduledGoals) { goal in
                NavigationLink { GoalView(goal: goal) } label: { row(goal, done: done) }
                    .buttonStyle(.plain)
            }

            if !store.bonusGoals.isEmpty {
                SectionHeader(title: "BONUS · FOR 3-HOUR DAYS", icon: "star.circle.fill", color: Theme.neonPurple)
                    .frame(maxWidth: .infinity, alignment: .leading)
                ForEach(store.bonusGoals) { goal in
                    NavigationLink { GoalView(goal: goal) } label: { row(goal, done: done) }
                        .buttonStyle(.plain)
                }
            }
        }
        .navigationBarTitleDisplayMode(.inline)
    }

    /// A kingdom card: the line's hero (rank + HP), the next castles as isometric islands, and what is next.
    /// Same hero and islands as Today's party and the campaign map, so every path looks the same.
    private func row(_ goal: GoalPlan, done: Set<String>) -> some View {
        let color = Theme.color(goal.color)
        let h = store.hero(goal, progress: progress)
        let castles = Campaign.castles(for: goal, progress: progress)
        let next = Stats.nextQuest(in: goal, done: done)
        let attacking = next.flatMap { n in goal.weeks.first { $0.days.contains { $0.topic.id == n.id } }?.week }
        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                HeroSprite(rows: PixelArt.hero(h.rank.sprite), state: h.state, pixel: 3)
                VStack(alignment: .leading, spacing: 4) {
                    Text(goal.title.uppercased()).font(.subheadline.weight(.black)).foregroundStyle(.white)
                        .multilineTextAlignment(.leading)
                    HStack(spacing: 8) {
                        Text(h.rank.name).font(.caption2.weight(.black)).foregroundStyle(h.fallen ? Theme.neonRed : Theme.neonYellow)
                        if !goal.isBonus { HPBar(hero: h, width: 60) }
                    }
                    Text("\(castles.filter(\.captured).count)/\(castles.count) CASTLES · \(h.cleared)/\(h.total) QUESTS")
                        .font(.caption2.weight(.bold)).foregroundStyle(color)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").font(.caption.weight(.black)).foregroundStyle(color)
            }
            CastleStrip(style: CastleStyle.of(goal), castles: castles, attackingWeek: attacking, color: color)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text(next.map { "NEXT: " + $0.title.uppercased() } ?? "EVERY CASTLE TAKEN. LONG LIVE THE KING.")
                .font(.caption2.weight(.bold))
                .foregroundStyle(.white.opacity(0.7))
                .lineLimit(2)
                .multilineTextAlignment(.leading)
        }
        .panel(color)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(goal.title). \(h.rank.name). \(castles.filter(\.captured).count) of \(castles.count) castles captured. " +
                            (next.map { "Next: \($0.title)" } ?? "Complete"))
        .accessibilityHint("Opens the campaign map")
    }
}
