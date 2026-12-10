import Foundation

/// Numbers several tabs show (XP, streak, due review cards). Derived, never stored.
enum Stats {
    /// Topic XP + daily-review XP + mix XP + castle and kingdom bonuses. XP never goes down.
    static func totalXP(progress: [TopicProgress], reviewXP: Int, mixXP: Int, goals: [GoalPlan] = []) -> Int {
        progress.reduce(0) { $0 + $1.xp } + reviewXP + mixXP + Campaign.bonusXP(goals: goals, progress: progress)
    }

    static func doneIDs(_ progress: [TopicProgress]) -> Set<String> {
        Set(progress.filter(\.isDone).map(\.topicID))
    }

    /// Consecutive days (ending today or yesterday) with any study: a finished round, a cleared quest,
    /// review cards or a mix. A 15-minute day counts, so one short day never breaks the streak.
    static func streak(_ progress: [TopicProgress]) -> Int {
        let cal = Calendar.current
        var days = Set(progress.compactMap { $0.completedAt.map { cal.startOfDay(for: $0) } })
        days.formUnion(Activity.days)
        var day = cal.startOfDay(for: .now)
        if !days.contains(day) { day = cal.date(byAdding: .day, value: -1, to: day) ?? day }
        var count = 0
        while days.contains(day) {
            count += 1
            day = cal.date(byAdding: .day, value: -1, to: day) ?? day
        }
        return count
    }

    /// True when today already has study activity (the streak is safe today).
    static func studiedToday(_ progress: [TopicProgress]) -> Bool {
        let today = Calendar.current.startOfDay(for: .now)
        return Activity.days.contains(today) || progress.contains { $0.completedAt.map { Calendar.current.isDate($0, inSameDayAs: today) } ?? false }
    }

    static func dueCards(goals: [GoalPlan], progress: [TopicProgress], reviewStates: [ReviewState]) -> [ReviewCard] {
        let states = Dictionary(reviewStates.map { ($0.cardID, $0) }, uniquingKeysWith: { a, _ in a })
        var cleared: [String: Date] = [:]
        for p in progress { if let d = p.completedAt { cleared[p.topicID] = d } }
        return Review.due(cards: Review.cards(goals: goals, done: doneIDs(progress)), states: states, clearedAt: cleared)
    }

    /// The next quest to play in a line: the first uncleared quest in plan order. For a scheduled
    /// line that is the oldest missed one, else the next upcoming one.
    static func nextQuest(in goal: GoalPlan, done: Set<String>) -> Topic? {
        goal.allTopics.first { !done.contains($0.id) }
    }
}

/// A local calendar day as "yyyy-MM-dd" (the user's time zone, not UTC), for once-a-day flags.
enum DayKey {
    private static let format: DateFormatter = {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    static func string(_ date: Date = .now) -> String {
        format.timeZone = .current
        return format.string(from: date)
    }

    static func date(_ key: String) -> Date? {
        format.timeZone = .current
        return format.date(from: key).map { Calendar.current.startOfDay(for: $0) }
    }

    static var today: String { string() }
}

/// Days with any study activity, kept in UserDefaults (last 120 days). Rounds, reviews and mixes record here.
enum Activity {
    private static let key = "activityDays"
    /// Parsed once per change: views read `days` on every render.
    private static var memo: (raw: String, days: Set<Date>) = ("\u{0}", [])

    static var days: Set<Date> {
        let raw = UserDefaults.standard.string(forKey: key) ?? ""
        if raw != memo.raw {
            memo = (raw, Set(raw.split(separator: ",").compactMap { DayKey.date(String($0)) }))
        }
        return memo.days
    }

    static func record(_ date: Date = .now) {
        var list = (UserDefaults.standard.string(forKey: key) ?? "").split(separator: ",").map(String.init)
        let today = DayKey.string(date)
        guard !list.contains(today) else { return }
        list.append(today)
        UserDefaults.standard.set(list.suffix(120).joined(separator: ","), forKey: key)
    }
}
