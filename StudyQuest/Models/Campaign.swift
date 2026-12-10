import Foundation

extension PlanStore {
    /// Campaign hero for a quest line (rank, HP, fallen) from the current progress.
    func hero(_ goal: GoalPlan, progress: [TopicProgress]) -> Campaign.Hero {
        Campaign.hero(for: goal, dateOf: { self.date(week: $0, weekday: $1) }, progress: progress)
    }
}

/// The campaign layer. Everything here is DERIVED from plan + progress (never stored), so it can't drift.
///
/// - Each quest line has one hero who starts as a SOLDIER and is promoted as the line's quests are
///   cleared: SOLDIER → CAPTAIN → COMMANDER → KNIGHT → KING (only when the whole line is cleared).
/// - HP: every hero has 100 HP. A missed scheduled quest attacks (-25). Each cleared quest in that
///   line heals (+10). At 0 HP the hero falls; clearing 3 quests in that line revives them at 50 HP.
///   Bonus lines are never attacked.
/// - Castles: every week (or bonus stage) is a neighbouring castle on a floating island. Clearing all its
///   quests captures it and pays a ×5 bonus: five times the average XP earned on its quests.
///   Capturing every castle in a line pays a kingdom bonus. Bonuses never go down (quest XP never does).
enum Campaign {
    static let maxHP = 100
    static let hitDamage = 25
    static let healPerClear = 10
    static let reviveClears = 3
    static let reviveHP = 50
    static let castleMultiplier = 5
    static let kingdomBonus = 1000

    // MARK: Sprite cache

    /// Current rank sprite per quest line, refreshed by Home whenever progress changes. In memory only
    /// (derived), so any view can draw the right hero without its own progress query.
    static var spriteByGoal: [String: String] = [:]
    static var rankByGoal: [String: String] = [:]

    static func sprite(_ goal: GoalPlan) -> String { spriteByGoal[goal.id] ?? "soldier" }
    static func rankName(_ goal: GoalPlan) -> String { rankByGoal[goal.id] ?? "SOLDIER" }

    static func refresh(goals: [GoalPlan], progress: [TopicProgress]) {
        let done = Set(progress.filter(\.isDone).map(\.topicID))
        for g in goals {
            let topics = g.allTopics
            let (r, _, _) = rank(cleared: topics.filter { done.contains($0.id) }.count, total: topics.count)
            spriteByGoal[g.id] = r.sprite
            rankByGoal[g.id] = r.name
        }
    }

    // MARK: Ranks

    struct Rank: Equatable {
        let name: String
        let sprite: String      // PixelArt.hero(_:) key
        let threshold: Double   // share of the line's quests cleared

        static let ladder: [Rank] = [
            Rank(name: "SOLDIER", sprite: "soldier", threshold: 0),
            Rank(name: "CAPTAIN", sprite: "captain", threshold: 0.2),
            Rank(name: "COMMANDER", sprite: "commander", threshold: 0.45),
            Rank(name: "KNIGHT", sprite: "knight", threshold: 0.7),
            Rank(name: "KING", sprite: "king", threshold: 1.0),
        ]
    }

    // MARK: Hero

    struct Hero {
        let rank: Rank
        let nextRank: Rank?
        let questsToNext: Int
        let hp: Int
        let fallen: Bool
        let reviveProgress: Int      // clears since falling (0..<reviveClears)
        let cleared: Int
        let total: Int

        var state: HeroState {
            if fallen { return .ko }
            if hp <= 25 { return .critical }
            if hp <= 60 { return .wounded }
            return .healthy
        }

        var hpFraction: Double { Double(hp) / Double(Campaign.maxHP) }

        var statusLine: String {
            if fallen { return "FALLEN · CLEAR \(Campaign.reviveClears - reviveProgress) TO REVIVE" }
            if let next = nextRank { return "\(questsToNext) QUEST\(questsToNext == 1 ? "" : "S") TO \(next.name)" }
            return "KING OF THIS LAND"
        }
    }

    static func rank(cleared: Int, total: Int) -> (Rank, Rank?, Int) {
        let share = total == 0 ? 0 : Double(cleared) / Double(total)
        var current = Rank.ladder[0]
        for r in Rank.ladder where share >= r.threshold - 1e-9 {
            if r.threshold >= 1.0 && cleared < total { continue }
            current = r
        }
        let idx = Rank.ladder.firstIndex(of: current) ?? 0
        let next = idx + 1 < Rank.ladder.count ? Rank.ladder[idx + 1] : nil
        let need = next.map { max(1, Int((Double(total) * $0.threshold).rounded(.up)) - cleared) } ?? 0
        return (current, next, need)
    }

    /// Replays the line's history (misses and clears in time order) to get HP and fallen state.
    static func hero(for goal: GoalPlan, dateOf: (Int, Int) -> Date, progress: [TopicProgress], now: Date = .now) -> Hero {
        let byID = Dictionary(progress.map { ($0.topicID, $0) }, uniquingKeysWith: { a, _ in a })
        let topics = goal.allTopics
        let cleared = topics.filter { byID[$0.id]?.isDone == true }.count
        let (rank, next, need) = Self.rank(cleared: cleared, total: topics.count)

        enum Ev { case hit, clear }
        var events: [(Date, Ev)] = []
        let cal = Calendar.current
        let today = cal.startOfDay(for: now)
        for week in goal.weeks {
            for day in week.days {
                let p = byID[day.topic.id]
                if let done = p?.completedAt, p?.isDone == true { events.append((done, .clear)) }
                guard !goal.isBonus else { continue }
                // A quest still open at the end of its day is a miss (an attack) at the next midnight.
                let due = cal.startOfDay(for: dateOf(week.week, day.weekday))
                guard let missAt = cal.date(byAdding: .day, value: 1, to: due), missAt <= today else { continue }
                if p?.completedAt.map({ $0 >= missAt }) ?? true { events.append((missAt, .hit)) }
            }
        }
        events.sort { $0.0 < $1.0 }

        var hp = maxHP
        var fallen = false
        var revive = 0
        for (_, e) in events {
            switch e {
            case .hit:
                guard !fallen else { continue }
                hp -= hitDamage
                if hp <= 0 { hp = 0; fallen = true; revive = 0 }
            case .clear:
                if fallen {
                    revive += 1
                    if revive >= reviveClears { fallen = false; hp = reviveHP; revive = 0 }
                } else {
                    hp = min(maxHP, hp + healPerClear)
                }
            }
        }
        return Hero(rank: rank, nextRank: next, questsToNext: need, hp: hp, fallen: fallen,
                    reviveProgress: revive, cleared: cleared, total: topics.count)
    }

    // MARK: Castles

    struct Castle: Identifiable {
        let goalID: String
        let week: Int
        let name: String
        let cleared: Int
        let total: Int
        let bonusXP: Int

        var id: String { "\(goalID)-\(week)" }
        var captured: Bool { total > 0 && cleared == total }
        var progress: Double { total == 0 ? 0 : Double(cleared) / Double(total) }
    }

    static func castles(for goal: GoalPlan, progress: [TopicProgress]) -> [Castle] {
        let byID = Dictionary(progress.map { ($0.topicID, $0) }, uniquingKeysWith: { a, _ in a })
        return goal.weeks.map { week in
            let recs = week.days.compactMap { byID[$0.topic.id] }.filter(\.isDone)
            let avg = recs.isEmpty ? 0 : recs.reduce(0) { $0 + $1.xp } / recs.count
            let captured = !week.days.isEmpty && recs.count == week.days.count
            return Castle(goalID: goal.id, week: week.week, name: week.theme, cleared: recs.count, total: week.days.count,
                          bonusXP: captured ? avg * castleMultiplier : 0)
        }
    }

    /// Castle bonuses + kingdom bonuses across all lines. Part of total XP.
    static func bonusXP(goals: [GoalPlan], progress: [TopicProgress]) -> Int {
        goals.reduce(0) { sum, g in
            let cs = castles(for: g, progress: progress)
            let kingdom = !cs.isEmpty && cs.allSatisfy(\.captured) ? kingdomBonus : 0
            return sum + cs.reduce(0) { $0 + $1.bonusXP } + kingdom
        }
    }
}
