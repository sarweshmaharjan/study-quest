import Foundation
import WidgetKit

/// What the home-screen widget shows. The app writes it to the shared App Group whenever Home
/// appears or progress changes; the widget only reads it. Plain Codable data, so this file
/// compiles in both targets with no app-only types.
struct WidgetSnapshot: Codable {
    struct Day: Codable {
        let date: Date          // start of that day
        let title: String
        let goal: String        // short goal name, e.g. "AWS SAA"
        let colorHex: String
        let heroRows: [String]  // pixel sprite rows (see PixelArt)
        var cleared: Bool
        var roundsDone: Int
    }

    var written: Date
    var days: [Day]             // today + the next 6 days
    var xp: Int
    var rank: String
    var streak: Int
    var missedThisWeek: Int
    var reviewDue: Int
    var week: Int

    /// The quest for `date`, if the snapshot covers it.
    func day(for date: Date) -> Day? {
        let d = Calendar.current.startOfDay(for: date)
        return days.first { Calendar.current.isDate($0.date, inSameDayAs: d) }
    }

    static let placeholder = WidgetSnapshot(
        written: .now,
        days: [Day(date: Calendar.current.startOfDay(for: .now), title: "SQS: queues, DLQs and visibility timeout",
                   goal: "AWS SAA", colorHex: "FF942E",
                   heroRows: ["....OO......", "...KOOKKK...", "..KAAAAAAK..", "..KAKKKKAK..", "..KAKCKCAK..",
                              "..KAKKKKAK..", "...KAAAAK...", "..KOAAAAOK..", ".KOKAYYAKOK.", ".KOKAaaAKOK.",
                              "..KKAAAAKK..", "...KAaaAK...", "...KaK.KaK..", "..KKK..KKK.."],
                   cleared: false, roundsDone: 1)],
        xp: 1240, rank: "APPRENTICE", streak: 4, missedThisWeek: 0, reviewDue: 6, week: 3)
}

enum WidgetShared {
    static let appGroup = "group.com.sarwesh.StudyQuest"
    private static let key = "widgetSnapshot"

    static var defaults: UserDefaults { UserDefaults(suiteName: appGroup) ?? .standard }

    static func load() -> WidgetSnapshot? {
        guard let data = defaults.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(WidgetSnapshot.self, from: data)
    }

    /// Saves and asks WidgetKit to redraw, but only when something changed.
    static func save(_ snapshot: WidgetSnapshot) {
        var compare = snapshot
        compare.written = .distantPast
        if var old = load() {
            old.written = .distantPast
            if let a = try? JSONEncoder().encode(old), let b = try? JSONEncoder().encode(compare), a == b { return }
        }
        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        defaults.set(data, forKey: key)
        WidgetCenter.shared.reloadAllTimelines()
    }
}
