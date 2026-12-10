import SwiftUI
import SwiftData

/// A quest line: hero + CONTINUE (one tap into the next quest), then the TABLE OF CONTENTS:
/// every week (or bonus stage) with its quests, status and a direct link to each. Reference
/// material (done means, notes, sources) sits in a collapsed panel at the bottom.
struct GoalView: View {
    @EnvironmentObject private var store: PlanStore
    @Query private var progress: [TopicProgress]
    @State private var expanded: Set<Int> = []
    @State private var didSetExpanded = false
    @State private var playing: QuestPick? = nil
    private let goal: GoalPlan

    init(goal: GoalPlan) {
        self.goal = goal
    }

    private var color: Color { Theme.color(goal.color) }

    var body: some View {
        let byID = Dictionary(progress.map { ($0.topicID, $0) }, uniquingKeysWith: { a, _ in a })
        let done = Set(byID.values.filter(\.isDone).map(\.topicID))
        let next = Stats.nextQuest(in: goal, done: done)
        RetroScreen {
            RetroHeader(title: goal.short, subtitle: goal.title.uppercased(), color: color)

            heroPanel(done: done, next: next)

            WorldMapView(goal: goal, castles: Campaign.castles(for: goal, progress: progress),
                         attackingWeek: next.flatMap { n in goal.weeks.first { $0.days.contains { $0.topic.id == n.id } }?.week }) { week in
                withAnimation(.snappy) { expanded = [week] }
            }

            HStack {
                SectionHeader(title: "TABLE OF CONTENTS", icon: "list.bullet.rectangle", color: color)
                Spacer()
                Button(expanded.count == goal.weeks.count ? "COLLAPSE ALL" : "EXPAND ALL") {
                    Haptics.tap()
                    withAnimation(.snappy) {
                        expanded = expanded.count == goal.weeks.count ? [] : Set(goal.weeks.map(\.week))
                    }
                }
                .font(.caption2.weight(.black))
                .foregroundStyle(color)
            }

            ForEach(goal.weeks) { week in
                weekBlock(week, byID: byID, next: next)
            }

            RetroDisclosure("About this line", icon: "info.circle.fill", color: Theme.neonCyan) {
                SectionHeader(title: "DONE MEANS", icon: "checkmark.seal.fill", color: color)
                Bullets(items: goal.doneDefinition, color: color)
                Text(goal.deadline.label.uppercased())
                    .font(.caption.weight(.black))
                    .foregroundStyle(Theme.neonYellow)
                if let notes = goal.notes, !notes.isEmpty {
                    SectionHeader(title: "HEADS UP", icon: "exclamationmark.triangle.fill", color: Theme.neonOrange)
                    Bullets(items: notes, color: Theme.neonOrange)
                }
                if let sources = goal.sources, !sources.isEmpty {
                    SectionHeader(title: "OFFICIAL SOURCES", icon: "link", color: Theme.neonCyan)
                    LinkList(items: sources)
                }
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            guard !didSetExpanded else { return }
            didSetExpanded = true
            expanded = defaultExpanded(next: next)
        }
        .fullScreenCover(item: $playing) { pick in
            SessionView(goal: pick.goal, topic: pick.topic, startAt: pick.startAt)
        }
    }

    /// Bonus lines are short: open every stage. Scheduled lines: open this week and the week of the next quest.
    private func defaultExpanded(next: Topic?) -> Set<Int> {
        if goal.isBonus { return Set(goal.weeks.map(\.week)) }
        var s: Set<Int> = [store.currentWeek]
        if let next, let w = goal.weeks.first(where: { $0.days.contains { $0.topic.id == next.id } }) { s.insert(w.week) }
        return s
    }

    private func heroPanel(done: Set<String>, next: Topic?) -> some View {
        let h = store.hero(goal, progress: progress)
        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 14) {
                HeroSprite(rows: PixelArt.hero(h.rank.sprite), state: h.state, pixel: 5)
                VStack(alignment: .leading, spacing: 6) {
                    Text(h.rank.name)
                        .font(.headline.weight(.black))
                        .foregroundStyle(h.fallen ? Theme.neonRed : Theme.neonYellow)
                    HPBar(hero: h, width: 110)
                    // Rank ladder: where you are and what is next.
                    HStack(spacing: 3) {
                        ForEach(Campaign.Rank.ladder, id: \.name) { r in
                            let reached = Campaign.Rank.ladder.firstIndex(of: r)! <= Campaign.Rank.ladder.firstIndex(of: h.rank)!
                            Capsule()
                                .fill(reached ? Theme.neonYellow : Color.white.opacity(0.15))
                                .frame(height: 4)
                        }
                    }
                    .frame(width: 130)
                    .accessibilityHidden(true)
                    Text(h.statusLine)
                        .font(.caption2.weight(.black))
                        .foregroundStyle(h.fallen ? Theme.neonRed : .white.opacity(0.75))
                    Text("\(h.cleared) / \(h.total) QUESTS CLEARED")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.white.opacity(0.55))
                }
            }
            .accessibilityElement(children: .combine)
            if let next {
                Text("NEXT: \(next.title.uppercased())")
                    .font(.caption.weight(.black))
                    .foregroundStyle(.white)
                HStack(spacing: 10) {
                    RetroPrimaryButton(title: h.fallen ? "Fight to revive" : "Attack next quest", color: color) {
                        Haptics.tap()
                        playing = QuestPick(goal: goal, topic: next)
                    }
                    .accessibilityHint("Starts \(next.title)")
                    StageMenu(color: color) { st in playing = QuestPick(goal: goal, topic: next, startAt: st) }
                }
            } else {
                Text("EVERY CASTLE TAKEN. LONG LIVE THE KING.")
                    .font(.caption.weight(.black))
                    .foregroundStyle(Theme.neonGreen)
            }
        }
        .panel(color)
    }

    private func weekBlock(_ week: PlanWeek, byID: [String: TopicProgress], next: Topic?) -> some View {
        let isOpen = expanded.contains(week.week)
        let cleared = week.days.filter { byID[$0.topic.id]?.isDone == true }.count
        let isCurrent = !goal.isBonus && week.week == store.currentWeek
        let rowColor = isCurrent ? Theme.neonYellow : color
        return VStack(alignment: .leading, spacing: 8) {
            Button {
                Haptics.tap()
                withAnimation(.snappy) {
                    if isOpen { expanded.remove(week.week) } else { expanded.insert(week.week) }
                }
            } label: {
                HStack(spacing: 10) {
                    Text(String(format: "%02d", week.week))
                        .font(.title3.weight(.black))
                        .foregroundStyle(rowColor)
                        .frame(minWidth: 34)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(goal.isBonus ? "STAGE \(week.week)" : (isCurrent ? "WEEK \(week.week) · NOW" : "WEEK \(week.week)"))
                            .font(.caption2.weight(.black))
                            .foregroundStyle(rowColor)
                        Text(week.theme.uppercased())
                            .font(.caption.weight(.black))
                            .foregroundStyle(.white)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                    }
                    Spacer()
                    Text("\(cleared)/\(week.days.count)")
                        .font(.caption.weight(.black))
                        .foregroundStyle(cleared == week.days.count ? Theme.neonGreen : rowColor)
                    Image(systemName: "chevron.down")
                        .font(.caption.weight(.black))
                        .foregroundStyle(rowColor)
                        .rotationEffect(.degrees(isOpen ? 0 : -90))
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(goal.isBonus ? "Stage" : "Week") \(week.week), \(week.theme). \(cleared) of \(week.days.count) cleared.")
            .accessibilityValue(isOpen ? "expanded" : "collapsed")

            if isOpen {
                ForEach(Array(week.days.enumerated()), id: \.element.id) { i, day in
                    questRow(day, number: "\(week.week).\(i + 1)", record: byID[day.topic.id], isNext: day.topic.id == next?.id, week: week)
                }
            }
        }
        .panel(rowColor)
    }

    private func questRow(_ day: PlanDay, number: String, record: TopicProgress?, isNext: Bool, week: PlanWeek) -> some View {
        let done = record?.isDone == true
        let started = !done && (record?.roundsDone ?? 0) > 0
        let icon = done ? "checkmark.circle.fill" : (isNext ? "play.circle.fill" : (started ? "circle.lefthalf.filled" : "circle"))
        let iconColor: Color = done ? Theme.neonGreen : (isNext ? Theme.neonYellow : (started ? Theme.neonOrange : .white.opacity(0.4)))
        let date = store.date(week: week.week, weekday: day.weekday)
        let when = goal.isBonus ? "" : "\(Weekday.name(day.weekday)) \(date.formatted(.dateTime.day().month(.abbreviated)).uppercased()) · "
        let status = done ? "cleared" : (isNext ? "next up" : (started ? "in progress" : "not started"))
        return NavigationLink {
            TopicView(goal: goal, topic: day.topic)
        } label: {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: icon)
                    .font(.body.weight(.bold))
                    .foregroundStyle(iconColor)
                    .frame(width: 24)
                VStack(alignment: .leading, spacing: 3) {
                    Text(day.topic.title)
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.leading)
                    Text("\(number) · \(when)\(day.topic.kindLabel)" + (done ? " · +\(record?.xp ?? 0) XP" : ""))
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.white.opacity(0.55))
                }
                Spacer(minLength: 4)
                Image(systemName: "chevron.right")
                    .font(.caption2.weight(.black))
                    .foregroundStyle(.white.opacity(0.4))
                    .padding(.top, 4)
            }
            .padding(.vertical, 6)
            .padding(.horizontal, 8)
            .background(isNext ? Theme.neonYellow.opacity(0.1) : .clear, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Quest \(number): \(day.topic.title). \(status).")
        .accessibilityHint("Opens the quest")
    }
}

struct LinkList: View {
    let items: [LinkItem]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(items, id: \.self) { item in
                // Only https links open (SafeLink): plans are downloaded, so a link must never open another app.
                if let url = SafeLink.url(item.url) {
                    Link(destination: url) {
                        HStack(alignment: .top, spacing: 8) {
                            Image(systemName: item.icon)
                                .frame(width: 20)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.title).multilineTextAlignment(.leading)
                                Text(SafeLink.site(url))
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(.white.opacity(0.5))
                            }
                            Spacer(minLength: 0)
                            Image(systemName: "arrow.up.right")
                                .font(.caption2.weight(.black))
                        }
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(item.kind == nil ? Theme.neonCyan.opacity(0.7) : Theme.neonCyan)
                    }
                } else {
                    Text("▸ " + item.title).font(.subheadline).foregroundStyle(.white.opacity(0.85))
                }
            }
        }
    }
}
