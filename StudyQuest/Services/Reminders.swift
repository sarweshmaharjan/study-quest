import Foundation
import UserNotifications

/// One daily reminder at the time you choose, naming that day's quest. Scheduled 7 days ahead and
/// refreshed whenever Home appears or progress changes. Skips today once you have studied.
/// Copy is blame-free on purpose: a reminder should invite, never scold.
enum Reminders {
    static let enabledKey = "remindersOn"
    static let hourKey = "reminderHour"
    static let minuteKey = "reminderMinute"
    private static let prefix = "sq.daily."

    static var isEnabled: Bool { UserDefaults.standard.bool(forKey: enabledKey) }

    static var time: DateComponents {
        let d = UserDefaults.standard
        let hour = d.object(forKey: hourKey) == nil ? 19 : d.integer(forKey: hourKey)
        return DateComponents(hour: hour, minute: d.integer(forKey: minuteKey))
    }

    /// Ask once. Returns whether notifications are allowed.
    static func requestPermission() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    /// Posted when the reminder setting changes, so Home (which knows the quests) reschedules.
    static let changed = Notification.Name("sq.remindersChanged")

    /// Fixed identifiers (one per day offset), removed synchronously. An earlier version listed pending
    /// requests in a callback, which could run after the new requests were added and delete them.
    private static var allIDs: [String] { (0..<7).map { prefix + "\($0)" } }

    static func cancelAll() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: allIDs)
    }

    /// `quests[i]` is the quest title for today + i (nil = no scheduled quest that day).
    @MainActor
    static func reschedule(quests: [String?], studiedToday: Bool, reviewsDue: Int) {
        cancelAll()
        guard isEnabled else { return }
        let c = UNUserNotificationCenter.current()
        let cal = Calendar.current
        for (i, title) in quests.prefix(allIDs.count).enumerated() {
            if i == 0 && studiedToday { continue }
            guard let day = cal.date(byAdding: .day, value: i, to: cal.startOfDay(for: .now)) else { continue }
            var comps = cal.dateComponents([.year, .month, .day], from: day)
            comps.hour = time.hour
            comps.minute = time.minute
            guard let fire = cal.date(from: comps), fire > .now else { continue }

            let content = UNMutableNotificationContent()
            if let title {
                content.title = "Today's quest: \(title)"
                content.body = i == 0 && reviewsDue > 0
                    ? "Round 1 takes 15 minutes. \(reviewsDue) review cards are ready too."
                    : "Round 1 takes 15 minutes. Your party is ready when you are."
            } else {
                content.title = "Long day? A bonus quest is waiting"
                content.body = "Or a 5-minute review keeps your streak going."
            }
            content.sound = .default
            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
            c.add(UNNotificationRequest(identifier: prefix + "\(i)", content: content, trigger: trigger))
        }
    }
}
