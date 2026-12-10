import SwiftUI
import SwiftData

/// TODAY tab: the shortest path to playing. One tap on START opens the session directly.
/// Order: rank, party, today's quest, then what to do next (review, mix, catch-up, a bonus quest).
struct HomeView: View {
    @EnvironmentObject private var store: PlanStore
    @Query private var progress: [TopicProgress]
    @Query private var reviewStates: [ReviewState]
    @AppStorage("reviewXP") private var reviewXP = 0
    @AppStorage("mixXP") private var mixXP = 0
    @AppStorage("mixLastDay") private var mixLastDay = ""
    @AppStorage(Reminders.enabledKey) private var remindersOn = false
    @AppStorage(Reminders.hourKey) private var reminderHour = 19
    @AppStorage(Reminders.minuteKey) private var reminderMinute = 0
    @State private var reviewing: [ReviewCard]? = nil
    @State private var playing: QuestPick? = nil
    @State private var mixing: MixPair? = nil
    @State private var hitAt: [String: Date] = [:]
    /// Changes when the app comes back on a new day, so TODAY redraws with the new date.
    @State private var dayShown = DayKey.today
    @Environment(\.scenePhase) private var scenePhase

    init() {}

    var body: some View {
        NavigationStack {
            RetroScreen {
                RetroHeader(title: "TODAY", subtitle: headerSubtitle)
                    .id(dayShown)  // reading the day here redraws TODAY after midnight

                GameHUD()

                partyPanel

                // One main card: the next best thing to do. Everything else is one line below it.
                // Everything is computed once per render (review cards and mix pairs are not free).
                let done = doneIDs
                let list = actions(done: done, due: dueCards, queue: catchUp(done: done))
                if let first = list.first {
                    primary(first)
                } else if let today = store.today {
                    todayCard(goal: today.goal, day: today.day)
                }
                if list.count > 1 {
                    alsoPanel(Array(list.dropFirst()))
                }

                Text(store.status)
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.45))
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .refreshable { await store.refresh() }
            .onAppear {
                checkMisses()
                writeWidget()
            }
            .onChange(of: progress.map(\.xp).reduce(0, +)) { _, _ in writeWidget() }
            .onChange(of: progress.filter(\.isDone).count) { _, _ in writeWidget(); checkMisses() }
            .onChange(of: reviewStates.count) { _, _ in writeWidget() }
            .onChange(of: reviewXP + mixXP) { _, _ in writeWidget() }
            .onChange(of: store.goals.count) { _, _ in checkMisses() }
            .onChange(of: remindersOn) { _, _ in writeWidget() }
            .onReceive(NotificationCenter.default.publisher(for: Reminders.changed)) { _ in writeWidget() }
            .onChange(of: scenePhase) { _, phase in
                guard phase == .active else { return }
                // Back from the background: a new day can bring new misses, a new quest and new reminders.
                if dayShown != DayKey.today { dayShown = DayKey.today }
                checkMisses()
                writeWidget()
                if (store.lastRefresh.map { Date.now.timeIntervalSince($0) > 6 * 3600 } ?? true) {
                    Task { await store.refresh() }
                }
            }
            .onChange(of: reminderHour * 60 + reminderMinute) { _, _ in writeWidget() }
            .fullScreenCover(item: Binding(
                get: { reviewing.map { ReviewDeck(cards: $0) } },
                set: { reviewing = $0?.cards }
            )) { deck in
                ReviewView(cards: deck.cards)
            }
            .fullScreenCover(item: $playing) { pick in
                SessionView(goal: pick.goal, topic: pick.topic, startAt: pick.startAt)
            }
            .fullScreenCover(item: $mixing) { pair in
                MixView(pair: pair)
            }
        }
    }

    private var doneIDs: Set<String> { Stats.doneIDs(progress) }
    private var totalXP: Int { Stats.totalXP(progress: progress, reviewXP: reviewXP, mixXP: mixXP, goals: store.goals) }
    private var streak: Int { Stats.streak(progress) }
    private var dueCards: [ReviewCard] { Stats.dueCards(goals: store.goals, progress: progress, reviewStates: reviewStates) }
    private var todayKey: String { DayKey.today }

    private var headerSubtitle: String {
        if !store.hasStarted { return "STARTS \(store.startDate.formatted(date: .abbreviated, time: .omitted).uppercased())" }
        if store.planEnded { return "STUDY QUEST · PLAN COMPLETE · BONUS LINES OPEN" }
        return "STUDY QUEST · WEEK \(store.currentWeek) OF 26"
    }

    /// Today + the next 6 days for the home-screen widget.
    private func writeWidget() {
        guard !store.goals.isEmpty else { return }
        let cal = Calendar.current
        let byID = Dictionary(progress.map { ($0.topicID, $0) }, uniquingKeysWith: { a, _ in a })
        var days: [WidgetSnapshot.Day] = []
        for offset in 0..<7 {
            guard let date = cal.date(byAdding: .day, value: offset, to: cal.startOfDay(for: .now)),
                  let q = store.quest(on: date) else { continue }
            let p = byID[q.day.topic.id]
            days.append(WidgetSnapshot.Day(date: date, title: q.day.topic.title, goal: q.goal.short,
                                           colorHex: PixelArt.hex(q.goal.color), heroRows: PixelArt.hero(Campaign.sprite(q.goal)),
                                           cleared: p?.isDone ?? false, roundsDone: p?.roundsDone ?? 0))
        }
        let done = doneIDs
        let missed = store.scheduledGoals.reduce(0) { $0 + store.missed(goal: $1, done: done, withinDays: 7).count }
        let quests: [String?] = (0..<7).map { offset in
            cal.date(byAdding: .day, value: offset, to: cal.startOfDay(for: .now)).flatMap { store.quest(on: $0)?.day.topic.title }
        }
        Reminders.reschedule(quests: quests, studiedToday: Stats.studiedToday(progress), reviewsDue: dueCards.count)
        WidgetShared.save(WidgetSnapshot(written: .now, days: days, xp: totalXP, rank: XP.rank(for: totalXP).name,
                                         streak: streak, missedThisWeek: missed, reviewDue: dueCards.count,
                                         week: store.currentWeek))
    }

    /// Plays attacks, falls and revivals once each, by comparing each hero with what you last saw.
    private func checkMisses() {
        guard !store.goals.isEmpty, store.hasStarted else { return }
        let key = "seenHeroes"
        var seen = (UserDefaults.standard.dictionary(forKey: key) as? [String: [Int]]) ?? [:]
        var events: [GameFX.Event] = []
        var hitHeroes: [String] = []
        var hits = 0
        var newHits: [String: Date] = [:]
        for g in store.scheduledGoals {
            let h = store.hero(g, progress: progress)
            let before = seen[g.id] ?? [Campaign.maxHP, 0]
            let wasFallen = before.count > 1 && before[1] == 1
            if h.fallen && !wasFallen {
                events.append(.fallen(sprite: h.rank.sprite, line: g.title))
            } else if !h.fallen && wasFallen {
                events.append(.revived(sprite: h.rank.sprite, line: g.title))
            } else if !h.fallen && h.hp < before[0] {
                let n = (before[0] - h.hp + Campaign.hitDamage - 1) / Campaign.hitDamage
                hits += n
                hitHeroes.append(h.rank.sprite)
                newHits[g.id] = Date.now.addingTimeInterval(3)  // after the full-screen attack scene
            }
            seen[g.id] = [h.hp, h.fallen ? 1 : 0]
        }
        UserDefaults.standard.set(seen, forKey: key)
        if hits > 0 { events.insert(.missed(heroes: hitHeroes, count: hits), at: 0) }
        hitAt.merge(newHits) { _, new in new }
        GameFX.shared.play(events, after: 0.6)
    }

    // MARK: - Panels

    private var partyPanel: some View {
        let heroes = store.scheduledGoals.map { ($0, store.hero($0, progress: progress)) }
        return VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "YOUR PARTY", icon: "person.3.fill", color: Theme.neonCyan)
            HStack(alignment: .bottom, spacing: 0) {
                ForEach(heroes, id: \.0.id) { goal, h in
                    let hitTime = hitAt[goal.id] ?? .distantPast
                    NavigationLink {
                        GoalView(goal: goal)
                    } label: {
                        VStack(spacing: 4) {
                            ZStack(alignment: .top) {
                                HeroSprite(rows: PixelArt.hero(h.rank.sprite), state: h.state, pixel: 3.5,
                                           reaction: .hit, reactionStart: hitTime)
                                DamageNumber(start: hitTime, text: "-\(Campaign.hitDamage)")
                            }
                            PixelBar(progress: h.hpFraction, color: h.state.color, segments: 5, height: 4)
                                .frame(width: 46)
                                .accessibilityHidden(true)
                            Text(h.fallen ? "\(h.reviveProgress)/\(Campaign.reviveClears)" : h.rank.name)
                                .font(.caption2.weight(.black))
                                .foregroundStyle(h.fallen ? Theme.neonRed : Theme.color(goal.color))
                                .lineLimit(1)
                                .minimumScaleFactor(0.5)
                            Text(goal.short)
                                .font(.system(size: 9, weight: .bold, design: .monospaced))
                                .foregroundStyle(.white.opacity(0.55))
                                .lineLimit(1)
                                .minimumScaleFactor(0.5)
                        }
                        .frame(maxWidth: .infinity)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(goal.title): \(h.rank.name), " + (h.fallen ? "fallen, \(h.reviveProgress) of \(Campaign.reviveClears) revive quests done" : "HP \(h.hp)"))
                    .accessibilityHint("Opens the campaign map")
                }
            }
            let fallen = heroes.filter { $0.1.fallen }.count
            let hurt = heroes.filter { !$0.1.fallen && $0.1.hp < Campaign.maxHP }.count
            Text(fallen > 0 ? "\(fallen) HERO\(fallen == 1 ? "" : "ES") FALLEN. CLEAR \(Campaign.reviveClears) QUESTS IN THAT LINE TO REVIVE."
                 : hurt > 0 ? "MISSED QUESTS ATTACK YOUR PARTY. EVERY CLEARED QUEST HEALS +\(Campaign.healPerClear) HP."
                 : "ALL HEROES AT FULL HP. KEEP CONQUERING.")
                .font(.caption2.weight(.bold))
                .foregroundStyle(fallen > 0 ? Theme.neonRed : (hurt > 0 ? Theme.neonOrange : Theme.neonGreen))
        }
        .panel(Theme.neonCyan)
    }

    private func todayCard(goal: GoalPlan, day: PlanDay) -> some View {
        let color = Theme.color(goal.color)
        let p = progress.first { $0.topicID == day.topic.id }
        let done = p?.isDone ?? false
        let rounds = p?.roundsDone ?? 0
        return VStack(alignment: .leading, spacing: 10) {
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
            if let castle = Campaign.castles(for: goal, progress: progress).first(where: { c in
                goal.weeks.first { $0.week == c.week }?.days.contains { $0.topic.id == day.topic.id } ?? false }) {
                NavigationLink {
                    GoalView(goal: goal)
                } label: {
                    HStack(spacing: 10) {
                        CastleIsland(style: CastleStyle.of(goal), progress: castle.progress, captured: castle.captured, attacking: true, color: color, size: 52)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(String(format: goal.isBonus ? "ATTACKING STAGE %d" : "ATTACKING CASTLE WK %02d", castle.week))
                                .font(.caption2.weight(.black)).foregroundStyle(Theme.neonYellow)
                            Text(castle.name.uppercased())
                                .font(.caption.weight(.bold)).foregroundStyle(.white.opacity(0.85)).lineLimit(1)
                            Text("\(castle.cleared)/\(castle.total) TAKEN · MAP ▶")
                                .font(.caption2.weight(.black)).foregroundStyle(color)
                        }
                        Spacer(minLength: 0)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Attacking castle week \(castle.week), \(castle.name). \(castle.cleared) of \(castle.total) quests taken.")
                .accessibilityHint("Opens the campaign map")
            }
            if !done && rounds > 0 {
                Text("ROUND \(rounds + 1) OF 3 · RESUMES WHERE YOU STOPPED")
                    .font(.caption2.weight(.black)).foregroundStyle(Theme.neonYellow)
            }
            HStack(spacing: 10) {
                NavigationLink {
                    TopicView(goal: goal, topic: day.topic)
                } label: {
                    Text("DETAILS")
                        .font(.headline.weight(.black))
                        .padding(.vertical, 14)
                        .padding(.horizontal, 16)
                        .foregroundStyle(color)
                        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(color, lineWidth: 2))
                }
                .buttonStyle(.plain)
                RetroPrimaryButton(title: done ? "Replay" : (rounds > 0 ? "Resume" : "Start"), color: done ? Theme.neonGreen : color) {
                    Haptics.tap()
                    playing = QuestPick(goal: goal, topic: day.topic)
                }
                StageMenu(color: color) { st in playing = QuestPick(goal: goal, topic: day.topic, startAt: st) }
            }
            if done {
                Text("✓ CLEARED TODAY").font(.caption.weight(.black)).foregroundStyle(Theme.neonGreen)
            } else if !Stats.studiedToday(progress) {
                Button {
                    Haptics.tap()
                    quickFive()
                } label: {
                    Text("NO TIME? A 5-MINUTE REVIEW KEEPS YOUR STREAK ▶")
                        .font(.caption2.weight(.black))
                        .foregroundStyle(Theme.neonCyan)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityHint("Starts a short review or mix instead of the full quest")
            }
        }
        .panel(color)
    }

    /// The minimum useful action on a bad day: review if cards are due, else a mix, else round 1.
    private func quickFive() {
        let due = dueCards
        if !due.isEmpty {
            reviewing = due
        } else if let pair = Mix.pick(goals: store.goals, done: doneIDs, seed: Mix.todaySeed) {
            mixing = pair
        } else if let today = store.today {
            playing = QuestPick(goal: today.goal, topic: today.day.topic)
        }
    }

    // MARK: - Next best action

    enum NextAction: Identifiable {
        case today(GoalPlan, PlanDay)
        case review([ReviewCard])
        case catchUp(GoalPlan, Topic, more: Int)
        case mix(MixPair)
        case bonus(GoalPlan, Topic)

        var id: String {
            switch self {
            case .today(_, let d): return "today-\(d.topic.id)"
            case .review: return "review"
            case .catchUp(_, let t, _): return "catch-\(t.id)"
            case .mix(let p): return "mix-\(p.id)"
            case .bonus(_, let t): return "bonus-\(t.id)"
            }
        }
    }

    /// Ordered by value: today's quest, then review (cheap, high retention), catch-up, mix, bonus.
    private func actions(done: Set<String>, due: [ReviewCard], queue: [(goal: GoalPlan, topic: Topic)]) -> [NextAction] {
        var out: [NextAction] = []
        if let today = store.today, !done.contains(today.day.topic.id) { out.append(.today(today.goal, today.day)) }
        if !due.isEmpty { out.append(.review(due)) }
        if let first = queue.first { out.append(.catchUp(first.goal, first.topic, more: queue.count - 1)) }
        if mixLastDay != todayKey, let pair = Mix.pick(goals: store.goals, done: done, seed: Mix.todaySeed) { out.append(.mix(pair)) }
        if let g = store.bonusGoals.first(where: { Stats.nextQuest(in: $0, done: done) != nil }),
           let next = Stats.nextQuest(in: g, done: done) { out.append(.bonus(g, next)) }
        return out
    }

    @ViewBuilder
    private func primary(_ a: NextAction) -> some View {
        switch a {
        case .today(let g, let d): todayCard(goal: g, day: d)
        case .review(let cards): reviewCard(cards)
        case .catchUp(let g, let t, let more): catchUpPanel(g, t, more: more)
        case .mix(let p): mixCard(p)
        case .bonus(let g, let t): bonusCard(g, t)
        }
    }

    private func start(_ a: NextAction) {
        Haptics.tap()
        switch a {
        case .today(let g, let d): playing = QuestPick(goal: g, topic: d.topic)
        case .review(let cards): reviewing = cards
        case .catchUp(let g, let t, _): playing = QuestPick(goal: g, topic: t)
        case .mix(let p): mixing = p
        case .bonus(let g, let t): playing = QuestPick(goal: g, topic: t)
        }
    }

    private func alsoPanel(_ rest: [NextAction]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionHeader(title: "ALSO TODAY", icon: "list.bullet", color: .white.opacity(0.7))
            ForEach(rest) { a in
                Button { start(a) } label: { row(a) }
                    .buttonStyle(.plain)
                    .accessibilityHint("Starts it")
            }
        }
        .panel(.white.opacity(0.3))
    }

    /// Every action as the shared QuestRow: hero for a quest, icon for review, two heroes for a mix.
    @ViewBuilder
    private func row(_ a: NextAction) -> some View {
        switch a {
        case .today(let g, let d):
            QuestRow(title: d.topic.title, subtitle: "Today · \(g.short)", color: Theme.color(g.color)) { lineHero(g) }
        case .review(let cards):
            QuestRow(title: "Daily review", subtitle: "\(cards.count) cards · 5 min", color: Theme.neonCyan) {
                IconArt("rectangle.stack.fill", color: Theme.neonCyan)
            }
        case .catchUp(let g, let t, let more):
            QuestRow(title: t.title, subtitle: "Catch-up · \(g.short) · heals +\(Campaign.healPerClear) HP" + (more > 0 ? " · +\(more) more" : ""),
                     color: Theme.neonOrange) { lineHero(g) }
        case .mix(let p):
            QuestRow(title: "\(p.a.topic.title) × \(p.b.topic.title)", subtitle: "Duel · 6 min · bonus XP", color: Theme.neonPink) { duelArt(p) }
        case .bonus(let g, let t):
            QuestRow(title: t.title, subtitle: "Bonus · \(g.short)", color: Theme.color(g.color)) { lineHero(g) }
        }
    }

    private func lineHero(_ g: GoalPlan) -> some View {
        PixelSprite(rows: PixelArt.hero(Campaign.sprite(g)), pixel: 3)
    }

    private func duelArt(_ p: MixPair) -> some View {
        HStack(spacing: -6) {
            PixelSprite(rows: PixelArt.hero(Campaign.sprite(p.a.goal)), pixel: 2)
            PixelSprite(rows: PixelArt.hero(Campaign.sprite(p.b.goal)), pixel: 2)
                .scaleEffect(x: -1, y: 1)
        }
    }

    private func reviewCard(_ due: [ReviewCard]) -> some View {
        Button {
            Haptics.tap()
            reviewing = due
        } label: {
            QuestRow(title: "Daily review · \(due.count) cards", subtitle: "5 minutes. Lock in what you learned.", color: Theme.neonCyan) {
                IconArt("rectangle.stack.fill", color: Theme.neonCyan)
            }
            .panel(Theme.neonCyan)
        }
        .buttonStyle(.plain)
        .accessibilityHint("Starts the review")
    }

    private func mixCard(_ pair: MixPair) -> some View {
        Button {
            Haptics.tap()
            mixing = pair
        } label: {
            QuestRow(title: "\(pair.a.topic.title) × \(pair.b.topic.title)", subtitle: "Duel · 2 lines, 1 session · about 6 min · bonus XP", color: Theme.neonPink) {
                duelArt(pair)
            }
            .panel(Theme.neonPink)
        }
        .buttonStyle(.plain)
        .accessibilityHint("Starts a mixed practice session")
    }

    /// Missed scheduled quests, oldest first. At most 2 catch-ups a day: once 2 missed quests were
    /// cleared today the queue rests until tomorrow, so being behind never feels huge.
    static let catchUpPerDay = 2

    private func catchUp(done: Set<String>) -> [(goal: GoalPlan, topic: Topic)] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: .now)
        let clearedToday = Dictionary(progress.compactMap { p in p.completedAt.map { (p.topicID, $0) } },
                                      uniquingKeysWith: { a, _ in a }).filter { cal.isDate($0.value, inSameDayAs: today) }
        var out: [(GoalPlan, Topic, Date)] = []
        var caughtUpToday = 0
        for g in store.scheduledGoals {
            for week in g.weeks {
                for day in week.days {
                    let d = store.date(week: week.week, weekday: day.weekday)
                    guard cal.startOfDay(for: d) < today else { continue }
                    if clearedToday[day.topic.id] != nil { caughtUpToday += 1 }
                    if !done.contains(day.topic.id) { out.append((g, day.topic, d)) }
                }
            }
        }
        guard caughtUpToday < Self.catchUpPerDay else { return [] }
        return out.sorted { $0.2 < $1.2 }.map { (goal: $0.0, topic: $0.1) }
    }

    private func catchUpPanel(_ goal: GoalPlan, _ topic: Topic, more: Int) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "CATCH-UP · HEAL YOUR PARTY", icon: "arrow.uturn.backward.circle.fill", color: Theme.neonOrange)
            Button {
                Haptics.tap()
                playing = QuestPick(goal: goal, topic: topic)
            } label: {
                QuestRow(title: topic.title, subtitle: "\(goal.short) · heals +\(Campaign.healPerClear) HP", color: Theme.neonOrange, trailing: "HEAL ▶") {
                    lineHero(goal)
                }
            }
            .buttonStyle(.plain)
            .accessibilityHint("Starts this missed quest")
            if more > 0 {
                Text("+\(more) MORE WAITING. \(Self.catchUpPerDay) A DAY IS ENOUGH: TODAY'S QUEST COMES FIRST.")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.white.opacity(0.6))
            }
        }
        .panel(Theme.neonOrange)
    }

    /// On a long day: the next bonus quest, one tap away.
    private func bonusCard(_ g: GoalPlan, _ next: Topic) -> some View {
        let castles = Campaign.castles(for: g, progress: progress)
        let week = g.weeks.first { $0.days.contains { $0.topic.id == next.id } }?.week
        return Button {
            Haptics.tap()
            playing = QuestPick(goal: g, topic: next)
        } label: {
            QuestRow(title: next.title, subtitle: "Long day? Bonus quest · \(g.short)", color: Theme.color(g.color)) {
                LineCastle(goal: g, castles: castles, attackingWeek: week, size: 44)
            }
            .panel(Theme.color(g.color))
        }
        .buttonStyle(.plain)
        .accessibilityHint("Starts the next bonus quest")
    }
}

/// A quest to open full screen.
struct QuestPick: Identifiable {
    let goal: GoalPlan
    let topic: Topic
    var startAt: SessionView.Stage? = nil
    var id: String { topic.id + "-\(startAt?.rawValue ?? -1)" }
}

/// "STAGE" menu: start a quest at any stage. Same control on Today, the quest line and inside a session.
struct StageMenu: View {
    private let color: Color
    private let onPick: (SessionView.Stage) -> Void

    init(color: Color, onPick: @escaping (SessionView.Stage) -> Void) {
        self.color = color
        self.onPick = onPick
    }

    var body: some View {
        Menu {
            Section("Start at stage (XP is kept)") {
                ForEach(SessionView.Stage.playable, id: \.self) { st in
                    Button { onPick(st) } label: { Label(st.name, systemImage: st.icon) }
                }
            }
        } label: {
            Image(systemName: "arrow.counterclockwise")
                .font(.headline.weight(.black))
                .frame(width: 48, height: 48)
                .foregroundStyle(color)
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(color, lineWidth: 2))
        }
        .accessibilityLabel("Start at a stage")
        .accessibilityHint("Pick plan, research, drill, brief or attack. XP is kept.")
    }
}

/// Identifiable wrapper so the review deck can drive a full-screen cover.
struct ReviewDeck: Identifiable {
    let cards: [ReviewCard]
    var id: String { cards.map(\.id).joined(separator: "|") }
}

/// Floating red damage number over a hero for a moment after an attack. Runs only when `start`
/// changes (no idle timer); a future `start` delays it.
struct DamageNumber: View {
    private let start: Date
    private let text: String

    private struct Pop { var y: CGFloat = 0; var o: Double = 0 }

    init(start: Date, text: String) {
        self.start = start
        self.text = text
    }

    var body: some View {
        Text(text)
            .font(.system(size: 13, weight: .black, design: .monospaced))
            .foregroundStyle(Theme.neonRed)
            .shadow(color: .black, radius: 0, x: 1, y: 1)
            .keyframeAnimator(initialValue: Pop(), trigger: start) { content, v in
                content.offset(y: v.y).opacity(v.o)
            } keyframes: { _ in
                let delay = max(0.001, start.timeIntervalSinceNow)
                let live: Double = start.timeIntervalSinceNow > -1.4 ? 1 : 0
                KeyframeTrack(\.y) {
                    LinearKeyframe(0, duration: delay)
                    LinearKeyframe(-34, duration: 1.4)
                }
                KeyframeTrack(\.o) {
                    LinearKeyframe(0, duration: delay)
                    LinearKeyframe(live, duration: 0.05)
                    LinearKeyframe(0, duration: 1.35)
                }
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}
