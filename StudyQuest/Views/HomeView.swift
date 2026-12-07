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

                partyPanel

                if let today = store.today {
                    todayCard(goal: today.goal, day: today.day)
                }

                SectionHeader(title: "QUEST LINES", icon: "flag.checkered", color: Theme.neonYellow)
                    .frame(maxWidth: .infinity, alignment: .leading)

                ForEach(store.scheduledGoals) { goal in
                    NavigationLink {
                        GoalView(goal: goal)
                    } label: {
                        goalRow(goal)
                    }
                    .buttonStyle(.plain)
                }

                if !store.bonusGoals.isEmpty {
                    SectionHeader(title: "BONUS QUESTS · FOR 3-HOUR DAYS", icon: "star.circle.fill", color: Theme.neonPurple)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    ForEach(store.bonusGoals) { goal in
                        bonusRow(goal)
                    }
                }

                Text(store.status)
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.45))
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .refreshable { await store.refresh() }
            .onAppear { checkMisses() }
            .onChange(of: store.goals.count) { _, _ in checkMisses() }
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

    private var doneIDs: Set<String> { Set(progress.filter(\.isDone).map(\.topicID)) }

    /// Recent misses (last 7 days) decide each hero's state; clearing them heals.
    private func state(for goal: GoalPlan, done: Set<String>) -> HeroState {
        HeroState.from(missed: store.missed(goal: goal, done: done, withinDays: 7).count)
    }

    private func checkMisses() {
        guard !store.goals.isEmpty, store.hasStarted else { return }
        let done = doneIDs
        var total = 0
        var heroes: [String] = []
        for g in store.scheduledGoals {
            let m = store.missed(goal: g, done: done).count
            total += m
            if m > 0 { heroes.append(g.hero ?? "knight") }
        }
        GameFX.shared.checkMisses(total: total, heroes: heroes)
    }

    private var partyPanel: some View {
        let done = doneIDs
        return VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "YOUR PARTY", icon: "person.3.fill", color: Theme.neonCyan)
            HStack(alignment: .bottom, spacing: 0) {
                ForEach(store.scheduledGoals) { goal in
                    let st = state(for: goal, done: done)
                    NavigationLink {
                        GoalView(goal: goal)
                    } label: {
                        VStack(spacing: 4) {
                            HeroSprite(rows: PixelArt.hero(goal.hero), state: st, pixel: 3.5)
                            PixelBar(progress: st.hp, color: st.color, segments: 5, height: 4)
                                .frame(width: 46)
                            Text(st == .healthy ? goal.short : st.label)
                                .font(.system(size: 8, weight: .black, design: .monospaced))
                                .foregroundStyle(st == .healthy ? Theme.color(goal.color) : st.color)
                                .lineLimit(1)
                                .minimumScaleFactor(0.6)
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.plain)
                }
            }
            let missedNow = store.scheduledGoals.reduce(0) { $0 + store.missed(goal: $1, done: done, withinDays: 7).count }
            Text(missedNow == 0 ? "ALL HEROES READY. KEEP THE STREAK." : "\(missedNow) MISSED THIS WEEK. CLEAR THEM TO HEAL YOUR PARTY.")
                .font(.caption2.weight(.bold))
                .foregroundStyle(missedNow == 0 ? Theme.neonGreen : Theme.neonOrange)
        }
        .panel(Theme.neonCyan)
    }

    private func bonusRow(_ goal: GoalPlan) -> some View {
        let color = Theme.color(goal.color)
        let done = doneIDs
        let topics = goal.allTopics
        let cleared = topics.filter { done.contains($0.id) }.count
        let next = topics.first { !done.contains($0.id) }
        return NavigationLink {
            if let next { TopicView(goal: goal, topic: next) } else { GoalView(goal: goal) }
        } label: {
            HStack(spacing: 12) {
                HeroSprite(rows: PixelArt.hero(goal.hero), pixel: 3.5)
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(goal.title.uppercased()).font(.subheadline.weight(.black)).foregroundStyle(.white)
                        Spacer()
                        Text("\(cleared)/\(topics.count)").font(.caption.weight(.black)).foregroundStyle(color)
                    }
                    PixelBar(progress: Double(cleared) / Double(max(topics.count, 1)), color: color, height: 6)
                    Text(next.map { "NEXT: " + $0.title.uppercased() } ?? "LINE COMPLETE!")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.white.opacity(0.7))
                        .lineLimit(2)
                }
            }
            .panel(color)
        }
        .buttonStyle(.plain)
    }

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
