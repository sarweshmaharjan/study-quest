import Foundation
import SwiftUI

/// Loads study plans. Order: cached copy from the last successful download, else the copy
/// bundled in the app. `refresh()` downloads fresh plans from the public knowledge repo.
@MainActor
final class PlanStore: ObservableObject {
    @Published private(set) var index: PlanIndex?
    @Published private(set) var goals: [GoalPlan] = []
    @Published private(set) var status: String = ""
    @Published private(set) var isRefreshing = false
    /// Last successful download (this launch). Home refreshes again when the app returns after a few hours.
    private(set) var lastRefresh: Date?

    /// Change to https://notes.sarweshmaharjan.dev/plans/ once the domain is live.
    static let remoteBase = URL(string: "https://raw.githubusercontent.com/sarweshmaharjan/knowledge/main/plans/")!

    /// User override for the plan start date (0 = use the plan's own startDate).
    @AppStorage("startDateOverride") private var startDateOverride: Double = 0

    private var cacheDir: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("plans", isDirectory: true)
    }

    init() {
        loadLocal()
    }

    // MARK: - Dates

    private static let dayFormat: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        f.locale = Locale(identifier: "en_US_POSIX")
        return f
    }()

    var startDate: Date {
        if startDateOverride > 0 { return Date(timeIntervalSince1970: startDateOverride) }
        return Self.dayFormat.date(from: index?.startDate ?? "") ?? .now
    }

    func setStartDate(_ date: Date) {
        startDateOverride = Calendar.current.startOfDay(for: date).timeIntervalSince1970
        objectWillChange.send()
    }

    /// 1...26, clamped. Before the start date this returns 1.
    var currentWeek: Int {
        let days = Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: startDate),
                                                   to: Calendar.current.startOfDay(for: .now)).day ?? 0
        return min(max(days / 7 + 1, 1), 26)
    }

    var hasStarted: Bool { Date.now >= Calendar.current.startOfDay(for: startDate) }

    func date(week: Int, weekday: Int) -> Date {
        Calendar.current.date(byAdding: .day, value: (week - 1) * 7 + (weekday - 1), to: startDate) ?? startDate
    }

    /// The single session scheduled for today, if any. Before the start it previews the first quest;
    /// after the last scheduled week it is nil (bonus lines and review take over).
    var today: (goal: GoalPlan, day: PlanDay)? {
        guard hasStarted else { return quest(on: startDate) }
        return quest(on: .now)
    }

    /// True once every scheduled week is in the past.
    var planEnded: Bool {
        let last = scheduledGoals.flatMap(\.weeks).map(\.week).max() ?? 26
        return Date.now >= date(week: last + 1, weekday: 1)
    }

    func goal(id: String) -> GoalPlan? { goals.first { $0.id == id } }

    /// The scheduled quest on any date (nil before the start or after week 26).
    func quest(on date: Date) -> (goal: GoalPlan, day: PlanDay)? {
        let cal = Calendar.current
        let days = cal.dateComponents([.day], from: cal.startOfDay(for: startDate), to: cal.startOfDay(for: date)).day ?? -1
        guard days >= 0 else { return nil }
        let w = days / 7 + 1
        let d = Weekday.today(date)
        for g in goals where !g.isBonus {
            if let week = g.weeks.first(where: { $0.week == w }), let day = week.days.first(where: { $0.weekday == d }) {
                return (g, day)
            }
        }
        return nil
    }

    var scheduledGoals: [GoalPlan] { goals.filter { !$0.isBonus } }
    var bonusGoals: [GoalPlan] { goals.filter(\.isBonus) }

    /// Scheduled sessions strictly before today that are not cleared, per goal.
    /// `withinDays` limits the window (nil = since the start).
    func missed(goal: GoalPlan, done: Set<String>, withinDays: Int? = nil) -> [Topic] {
        guard !goal.isBonus else { return [] }
        let cal = Calendar.current
        let today = cal.startOfDay(for: .now)
        let from = withinDays.flatMap { cal.date(byAdding: .day, value: -$0, to: today) } ?? .distantPast
        var out: [Topic] = []
        for week in goal.weeks {
            for day in week.days {
                let d = cal.startOfDay(for: date(week: week.week, weekday: day.weekday))
                if d < today, d >= from, !done.contains(day.topic.id) { out.append(day.topic) }
            }
        }
        return out
    }

    var allTerms: [GlossaryItem] {
        var seen = Set<String>()
        var out: [GlossaryItem] = []
        for g in goals {
            for t in g.allTopics {
                for term in t.terms where !seen.contains(term.lowercased()) {
                    seen.insert(term.lowercased())
                    out.append(GlossaryItem(term: term, goal: g, topic: t))
                }
            }
        }
        return out.sorted { $0.term.lowercased() < $1.term.lowercased() }
    }

    // MARK: - Loading

    /// Cached download or bundled copy, whichever is newer. A new app build can ship newer plans
    /// than the last download (for example a new quest line while you were offline).
    func loadLocal() {
        let dir = cacheDir
        let cached = load(from: { name in try? Data(contentsOf: dir.appendingPathComponent(name)) })
        let bundled = load(from: { name in
            let base = (name as NSString).deletingPathExtension
            guard let url = Bundle.main.url(forResource: base, withExtension: "json") else { return nil }
            return try? Data(contentsOf: url)
        })
        switch (cached, bundled) {
        case let (c?, b?):
            // "yyyy-MM-dd" strings compare correctly as text.
            if (b.0.updated ?? "") > (c.0.updated ?? "") { apply(b.0, b.1, source: "Built-in plans") }
            else { apply(c.0, c.1, source: "Cached plans") }
        case let (c?, nil): apply(c.0, c.1, source: "Cached plans")
        case let (nil, b?): apply(b.0, b.1, source: "Built-in plans")
        case (nil, nil): status = "No plans found. Pull to refresh."
        }
    }

    func refresh() async {
        guard !isRefreshing else { return }
        isRefreshing = true
        defer { isRefreshing = false }
        do {
            let indexData = try await fetch("index.json")
            let i = try JSONDecoder().decode(PlanIndex.self, from: indexData)
            // Check every name before fetching anything: the index is remote, untrusted input.
            guard !i.goals.isEmpty, i.goals.count <= PlanGuard.maxGoals else { throw PlanGuard.Failure.invalid("goal count") }
            for ref in i.goals { try PlanGuard.checkName(ref.file) }
            var files: [String: Data] = ["index.json": indexData]
            var g: [GoalPlan] = []
            for ref in i.goals {
                let data = try await fetch(ref.file)
                g.append(try JSONDecoder().decode(GoalPlan.self, from: data))
                files[ref.file] = data
            }
            try PlanGuard.check(index: i, plans: g)
            try FileManager.default.createDirectory(at: cacheDir, withIntermediateDirectories: true)
            for (name, data) in files {
                try PlanGuard.checkName(name)
                try data.write(to: cacheDir.appendingPathComponent(name, isDirectory: false), options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            }
            apply(i, g, source: "Updated from GitHub")
            lastRefresh = .now
        } catch {
            status = "Offline or plan error. Using saved plans. (\(error.localizedDescription))"
        }
    }

    /// No cookies, no shared cache, no credentials: plans are public files.
    private static let session: URLSession = {
        let c = URLSessionConfiguration.ephemeral
        c.httpCookieAcceptPolicy = .never
        c.httpShouldSetCookies = false
        c.urlCache = nil
        c.timeoutIntervalForRequest = 15
        c.timeoutIntervalForResource = 60
        return URLSession(configuration: c)
    }()

    private func fetch(_ name: String) async throws -> Data {
        try PlanGuard.checkName(name)
        var req = URLRequest(url: Self.remoteBase.appendingPathComponent(name, isDirectory: false))
        req.cachePolicy = .reloadIgnoringLocalCacheData
        let (data, resp) = try await Self.session.data(for: req)
        guard let http = resp as? HTTPURLResponse, http.statusCode == 200 else {
            throw URLError(.badServerResponse)
        }
        // A redirect must not take the download to another host.
        guard http.url?.scheme == "https", http.url?.host == PlanGuard.host else { throw PlanGuard.Failure.wrongHost }
        try PlanGuard.checkSize(data, name: name)
        return data
    }

    /// Local copies get the same checks as downloads: a bad cache falls back to the bundled plans.
    private func load(from read: (String) -> Data?) -> (PlanIndex, [GoalPlan])? {
        guard let d = read("index.json"), d.count <= PlanGuard.maxIndexBytes,
              let i = try? JSONDecoder().decode(PlanIndex.self, from: d) else { return nil }
        var g: [GoalPlan] = []
        for ref in i.goals {
            guard PlanGuard.isSafeFileName(ref.file), let data = read(ref.file), data.count <= PlanGuard.maxPlanBytes,
                  let plan = try? JSONDecoder().decode(GoalPlan.self, from: data) else { return nil }
            g.append(plan)
        }
        guard (try? PlanGuard.check(index: i, plans: g)) != nil else { return nil }
        return (i, g)
    }

    private func apply(_ i: PlanIndex, _ g: [GoalPlan], source: String) {
        index = i
        goals = g
        let count = g.reduce(0) { $0 + $1.allTopics.count }
        status = "\(source) · \(count) topics · updated \(i.updated ?? "?")"
    }
}

struct GlossaryItem: Identifiable {
    let term: String
    let goal: GoalPlan
    let topic: Topic
    var id: String { term.lowercased() }
}
