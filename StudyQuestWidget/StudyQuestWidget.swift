import WidgetKit
import SwiftUI

// Home-screen and lock-screen widgets: today's quest, the hero, streak, XP and reviews due.
// Reads the snapshot the app writes to the App Group (Shared/WidgetSnapshot.swift).

@main
struct StudyQuestWidgets: WidgetBundle {
    var body: some Widget {
        TodayQuestWidget()
    }
}

struct QuestEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot?

    var day: WidgetSnapshot.Day? { snapshot?.day(for: date) }
}

struct QuestProvider: TimelineProvider {
    func placeholder(in context: Context) -> QuestEntry {
        QuestEntry(date: .now, snapshot: .placeholder)
    }

    func getSnapshot(in context: Context, completion: @escaping (QuestEntry) -> Void) {
        completion(QuestEntry(date: .now, snapshot: context.isPreview ? .placeholder : WidgetShared.load()))
    }

    /// One entry now and one at each of the next midnights the snapshot covers, so the
    /// widget flips to the new day's quest even if the app is not opened.
    func getTimeline(in context: Context, completion: @escaping (Timeline<QuestEntry>) -> Void) {
        let snap = WidgetShared.load()
        var entries = [QuestEntry(date: .now, snapshot: snap)]
        let cal = Calendar.current
        for offset in 1...6 {
            if let d = cal.date(byAdding: .day, value: offset, to: cal.startOfDay(for: .now)) {
                entries.append(QuestEntry(date: d, snapshot: snap))
            }
        }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}

struct TodayQuestWidget: Widget {
    let kind = "TodayQuestWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: QuestProvider()) { entry in
            QuestWidgetView(entry: entry)
                .containerBackground(for: .widget) {
                    LinearGradient(colors: [WColor.bgTop, WColor.bgBottom], startPoint: .top, endPoint: .bottom)
                }
        }
        .configurationDisplayName("Today's Quest")
        .description("Your quest for today, your hero and your streak.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular, .accessoryInline])
    }
}

// MARK: - Views

struct QuestWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: QuestEntry

    var body: some View {
        switch family {
        case .accessoryInline:
            Text(inlineText)
        case .accessoryRectangular:
            rectangular
        case .systemMedium:
            medium
        default:
            small
        }
    }

    private var color: Color { WColor.hex(entry.day?.colorHex ?? "2EEDFF") }

    /// No snapshot yet: the app has not run. A snapshot without a day: no scheduled quest that day
    /// (after the plan ends), so point at the bonus lines instead of asking to open the app.
    private var noQuest: Bool { entry.snapshot != nil && entry.day == nil }
    private var emptyTitle: String { noQuest ? "No scheduled quest today. Bonus lines and review are open." : "Open the app to load your plan." }

    private var status: String {
        guard let d = entry.day else { return noQuest ? "▶ BONUS QUEST" : "OPEN THE APP" }
        if d.cleared { return "✓ CLEARED" }
        if d.roundsDone > 0 { return "ROUND \(d.roundsDone + 1) OF 3" }
        return "▶ PRESS START"
    }

    private var inlineText: String {
        guard let d = entry.day else { return "Study Quest" }
        return d.cleared ? "✓ \(d.goal) cleared" : "\(d.goal): \(d.title)"
    }

    private var small: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .top) {
                if let rows = entry.day?.heroRows {
                    WPixelSprite(rows: rows, pixel: 3)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text("🔥\(entry.snapshot?.streak ?? 0)").font(.system(size: 12, weight: .black, design: .monospaced))
                    Text("WK \(entry.snapshot?.week ?? 1)").font(.system(size: 9, weight: .black, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.6))
                }
                .foregroundStyle(.white)
            }
            Spacer(minLength: 0)
            Text(entry.day?.goal ?? "STUDY QUEST")
                .font(.system(size: 9, weight: .black, design: .monospaced))
                .foregroundStyle(color)
            Text(entry.day?.title ?? emptyTitle)
                .font(.system(size: 12, weight: .bold, design: .monospaced))
                .foregroundStyle(.white)
                .lineLimit(3)
                .minimumScaleFactor(0.8)
            Text(status)
                .font(.system(size: 10, weight: .black, design: .monospaced))
                .foregroundStyle(entry.day?.cleared == true ? WColor.green : color)
        }
    }

    private var medium: some View {
        HStack(spacing: 14) {
            VStack(spacing: 6) {
                if let rows = entry.day?.heroRows {
                    WPixelSprite(rows: rows, pixel: 5)
                }
                Text(entry.snapshot?.rank ?? "ROOKIE")
                    .font(.system(size: 9, weight: .black, design: .monospaced))
                    .foregroundStyle(WColor.yellow)
            }
            VStack(alignment: .leading, spacing: 5) {
                Text("TODAY · \(entry.day?.goal ?? "STUDY QUEST")")
                    .font(.system(size: 10, weight: .black, design: .monospaced))
                    .foregroundStyle(color)
                Text(entry.day?.title ?? emptyTitle)
                    .font(.system(size: 14, weight: .bold, design: .monospaced))
                    .foregroundStyle(.white)
                    .lineLimit(2)
                Text(status)
                    .font(.system(size: 11, weight: .black, design: .monospaced))
                    .foregroundStyle(entry.day?.cleared == true ? WColor.green : color)
                Spacer(minLength: 0)
                HStack(spacing: 10) {
                    stat("🔥", "\(entry.snapshot?.streak ?? 0)")
                    stat("XP", "\(entry.snapshot?.xp ?? 0)")
                    stat("REVIEW", "\(entry.snapshot?.reviewDue ?? 0)")
                    if let m = entry.snapshot?.missedThisWeek, m > 0 {
                        stat("MISSED", "\(m)", WColor.orange)
                    }
                }
            }
            Spacer(minLength: 0)
        }
    }

    private var rectangular: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(entry.day?.goal ?? "STUDY QUEST").font(.system(size: 11, weight: .black, design: .monospaced))
            Text(entry.day?.title ?? (noQuest ? "Bonus quests are open" : "Open the app")).font(.system(size: 12, weight: .semibold)).lineLimit(2)
            Text(status).font(.system(size: 10, weight: .bold, design: .monospaced))
        }
    }

    private func stat(_ label: String, _ value: String, _ tint: Color = .white) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(value).font(.system(size: 13, weight: .black, design: .monospaced)).foregroundStyle(tint)
            Text(label).font(.system(size: 8, weight: .black, design: .monospaced)).foregroundStyle(.white.opacity(0.55))
        }
    }
}

// MARK: - Small helpers (the widget does not link app-only UI code)

enum WColor {
    static let bgTop = Color(red: 0.11, green: 0.07, blue: 0.26)
    static let bgBottom = Color(red: 0.03, green: 0.02, blue: 0.08)
    static let green = Color(red: 0.32, green: 1.0, blue: 0.52)
    static let yellow = Color(red: 1.0, green: 0.82, blue: 0.18)
    static let orange = Color(red: 1.0, green: 0.58, blue: 0.18)

    static func hex(_ s: String) -> Color {
        var v: UInt64 = 0
        Scanner(string: s).scanHexInt64(&v)
        return Color(red: Double((v >> 16) & 0xFF) / 255, green: Double((v >> 8) & 0xFF) / 255, blue: Double(v & 0xFF) / 255)
    }
}

/// Same palette letters as the app's PixelArt.
struct WPixelSprite: View {
    let rows: [String]
    var pixel: CGFloat = 4

    private static let palette: [Character: Color] = [
        "K": Color(red: 0.06, green: 0.04, blue: 0.12), "W": .white,
        "S": Color(red: 0.98, green: 0.80, blue: 0.62), "A": Color(red: 0.78, green: 0.82, blue: 0.90),
        "a": Color(red: 0.50, green: 0.55, blue: 0.66), "Y": Color(red: 1.00, green: 0.82, blue: 0.18),
        "y": Color(red: 0.80, green: 0.55, blue: 0.08), "C": Color(red: 0.18, green: 0.93, blue: 1.00),
        "P": Color(red: 1.00, green: 0.27, blue: 0.68), "O": Color(red: 1.00, green: 0.58, blue: 0.18),
        "G": Color(red: 0.32, green: 1.00, blue: 0.52), "g": Color(red: 0.16, green: 0.55, blue: 0.28),
        "U": Color(red: 0.63, green: 0.42, blue: 1.00), "R": Color(red: 1.00, green: 0.30, blue: 0.33),
        "B": Color(red: 0.66, green: 0.44, blue: 0.22), "b": Color(red: 0.45, green: 0.28, blue: 0.14)
    ]

    var body: some View {
        let width = CGFloat(rows.map(\.count).max() ?? 0) * pixel
        Canvas { ctx, _ in
            for (y, row) in rows.enumerated() {
                for (x, ch) in row.enumerated() {
                    guard let c = Self.palette[ch] else { continue }
                    ctx.fill(Path(CGRect(x: CGFloat(x) * pixel, y: CGFloat(y) * pixel, width: pixel + 0.25, height: pixel + 0.25)),
                             with: .color(c))
                }
            }
        }
        .frame(width: width, height: CGFloat(rows.count) * pixel)
    }
}
