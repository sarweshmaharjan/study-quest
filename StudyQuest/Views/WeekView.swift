import SwiftUI
import SwiftData

struct WeekView: View {
    @EnvironmentObject private var store: PlanStore
    @Query private var progress: [TopicProgress]
    private let goal: GoalPlan
    private let week: PlanWeek

    init(goal: GoalPlan, week: PlanWeek) {
        self.goal = goal
        self.week = week
    }

    private var color: Color { Theme.color(goal.color) }

    var body: some View {
        RetroScreen {
            RetroHeader(title: goal.isBonus ? "STAGE \(week.week)" : "WEEK \(week.week)", subtitle: week.theme.uppercased(), color: color)

            ForEach(week.days) { day in
                NavigationLink {
                    TopicView(goal: goal, topic: day.topic)
                } label: {
                    dayRow(day)
                }
                .buttonStyle(.plain)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
    }

    private func dayRow(_ day: PlanDay) -> some View {
        let p = progress.first { $0.topicID == day.topic.id }
        let date = store.date(week: week.week, weekday: day.weekday)
        let isToday = !goal.isBonus && Calendar.current.isDateInToday(date)
        let label = goal.isBonus
            ? "QUEST \(day.weekday)"
            : "\(Weekday.name(day.weekday)) · \(date.formatted(.dateTime.day().month(.abbreviated)).uppercased())"
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(label)
                    .font(.caption.weight(.black))
                    .foregroundStyle(isToday ? Theme.neonYellow : color)
                Spacer()
                RetroChip(title: day.topic.depth, color: Theme.depth(day.topic.depth))
                RetroChip(title: day.topic.kindLabel, color: .white.opacity(0.7))
            }
            Text(day.topic.title)
                .font(.headline.weight(.black))
                .foregroundStyle(.white)
                .multilineTextAlignment(.leading)
            Text(day.topic.outcome)
                .font(.caption)
                .foregroundStyle(.white.opacity(0.7))
                .multilineTextAlignment(.leading)
            if let p, p.isDone {
                Text("✓ CLEARED · EXPLAIN \(p.explainScore)/10 · +\(p.xp) XP")
                    .font(.caption2.weight(.black))
                    .foregroundStyle(Theme.neonGreen)
            }
        }
        .panel(isToday ? Theme.neonYellow : color)
    }
}
