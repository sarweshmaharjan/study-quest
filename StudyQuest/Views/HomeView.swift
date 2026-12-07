import SwiftUI
import SwiftData

struct HomeView: View {
    @EnvironmentObject private var store: PlanStore
    @Query private var progress: [TopicProgress]

    var body: some View {
        NavigationStack {
            RetroScreen {
                RetroHeader(title: "STUDY QUEST",
                            subtitle: store.hasStarted ? "WEEK \(store.currentWeek) OF 26" : "STARTS \(store.startDate.formatted(date: .abbreviated, time: .omitted).uppercased())")

                xpPanel

                if let today = store.today {
                    todayCard(goal: today.goal, day: today.day)
                }

                SectionHeader(title: "GOALS", icon: "flag.checkered", color: Theme.neonYellow)
                    .frame(maxWidth: .infinity, alignment: .leading)

                ForEach(store.goals) { goal in
                    NavigationLink {
                        GoalView(goal: goal)
                    } label: {
                        goalRow(goal)
                    }
                    .buttonStyle(.plain)
                }

                Text(store.status)
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.45))
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .refreshable { await store.refresh() }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    NavigationLink { GlossaryView() } label: { Image(systemName: "character.book.closed") }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink { SettingsView() } label: { Image(systemName: "gearshape") }
                }
            }
        }
    }

    private var totalXP: Int { progress.reduce(0) { $0 + $1.xp } }

    private var xpPanel: some View {
        let rank = XP.rank(for: totalXP)
        let done = progress.filter(\.isDone).count
        let total = max(store.goals.reduce(0) { $0 + $1.allTopics.count }, 1)
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(rank.name).font(.headline.weight(.black)).foregroundStyle(Theme.neonYellow)
                Spacer()
                Text("\(totalXP) XP").font(.headline.weight(.black)).foregroundStyle(Theme.neonGreen)
            }
            PixelBar(progress: rank.next > 0 ? Double(totalXP) / Double(rank.next) : 1, color: Theme.neonGreen)
            Text("\(done) / \(total) QUESTS CLEARED · STREAK \(streak) DAY\(streak == 1 ? "" : "S")")
                .font(.caption2.weight(.bold))
                .foregroundStyle(.white.opacity(0.6))
        }
        .panel(Theme.neonGreen)
    }

    /// Consecutive days (ending today or yesterday) with at least one finished topic.
    private var streak: Int {
        let cal = Calendar.current
        let days = Set(progress.compactMap { $0.completedAt.map { cal.startOfDay(for: $0) } })
        var day = cal.startOfDay(for: .now)
        if !days.contains(day) { day = cal.date(byAdding: .day, value: -1, to: day) ?? day }
        var count = 0
        while days.contains(day) {
            count += 1
            day = cal.date(byAdding: .day, value: -1, to: day) ?? day
        }
        return count
    }

    private func todayCard(goal: GoalPlan, day: PlanDay) -> some View {
        let color = Theme.color(goal.color)
        let done = progress.first { $0.topicID == day.topic.id }?.isDone ?? false
        return NavigationLink {
            TopicView(goal: goal, topic: day.topic)
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    SectionHeader(title: store.hasStarted ? "TODAY · \(Weekday.name(day.weekday))" : "FIRST QUEST", icon: "gamecontroller.fill", color: color)
                    Spacer()
                    RetroChip(title: goal.short, color: color)
                }
                Text(day.topic.title)
                    .font(.title3.weight(.black))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.leading)
                Text(day.topic.outcome)
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.75))
                    .multilineTextAlignment(.leading)
                Text(done ? "✓ CLEARED · TAP TO REPLAY" : "▶ PRESS START")
                    .font(.headline.weight(.black))
                    .foregroundStyle(done ? Theme.neonGreen : color)
            }
            .panel(color)
        }
        .buttonStyle(.plain)
    }

    private func goalRow(_ goal: GoalPlan) -> some View {
        let color = Theme.color(goal.color)
        let topics = goal.allTopics
        let ids = Set(topics.map(\.id))
        let done = progress.filter { ids.contains($0.topicID) && $0.isDone }.count
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: goal.icon).foregroundStyle(color)
                Text(goal.title.uppercased()).font(.subheadline.weight(.black)).foregroundStyle(.white)
                Spacer()
                Text("\(done)/\(topics.count)").font(.caption.weight(.black)).foregroundStyle(color)
            }
            PixelBar(progress: Double(done) / Double(max(topics.count, 1)), color: color, height: 8)
            Text(goal.deadline.label.uppercased())
                .font(.caption2.weight(.bold))
                .foregroundStyle(.white.opacity(0.55))
        }
        .panel(color)
    }
}
