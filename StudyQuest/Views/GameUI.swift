import SwiftUI
import SwiftData

// Shared game pieces so every tab reads the same way:
//   RetroHeader → GameHUD → panels built from RetroSection / QuestRow → RetroPrimaryButton.
// A quest line is always drawn with its hero (HeroSprite) and its own castle style (CastleIsland).

/// Status strip at the top of every tab: rank, total XP, streak and review cards due.
struct GameHUD: View {
    @EnvironmentObject private var store: PlanStore
    @Query private var progress: [TopicProgress]
    @Query private var reviewStates: [ReviewState]
    @AppStorage("reviewXP") private var reviewXP = 0
    @AppStorage("mixXP") private var mixXP = 0

    init() {}

    var body: some View {
        let total = Stats.totalXP(progress: progress, reviewXP: reviewXP, mixXP: mixXP, goals: store.goals)
        let rank = XP.rank(for: total)
        let streak = Stats.streak(progress)
        let due = Stats.dueCards(goals: store.goals, progress: progress, reviewStates: reviewStates).count
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 12) {
                Text(rank.name)
                    .font(.subheadline.weight(.black))
                    .foregroundStyle(Theme.neonYellow)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Spacer(minLength: 4)
                stat("bolt.fill", "\(total)", Theme.neonGreen)
                stat("flame.fill", "\(streak)", Theme.neonOrange)
                stat("rectangle.stack.fill", "\(due)", Theme.neonCyan)
            }
            PixelBar(progress: rank.next > 0 ? Double(total) / Double(rank.next) : 1, color: Theme.neonGreen, segments: 24, height: 5)
                .accessibilityHidden(true)
        }
        .panel(Theme.neonGreen)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Rank \(rank.name). \(total) XP. Streak \(streak) days. \(due) review cards due.")
    }

    private func stat(_ icon: String, _ value: String, _ c: Color) -> some View {
        HStack(spacing: 3) {
            Image(systemName: icon).font(.caption2.weight(.black))
            Text(value).font(.caption.weight(.black)).monospacedDigit()
        }
        .foregroundStyle(c)
    }
}

/// The one row style: art on the left, title, coloured caption, ▶ on the right.
/// Used for every tappable item in a list on every tab.
struct QuestRow<Art: View>: View {
    private let title: String
    private let subtitle: String
    private let color: Color
    private let trailing: String
    private let art: Art

    init(title: String, subtitle: String, color: Color, trailing: String = "▶", @ViewBuilder art: () -> Art) {
        self.title = title
        self.subtitle = subtitle
        self.color = color
        self.trailing = trailing
        self.art = art()
    }

    var body: some View {
        HStack(spacing: 12) {
            art.frame(width: 48, height: 48)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.leading)
                    .lineLimit(2)
                Text(subtitle.uppercased())
                    .font(.caption2.weight(.black))
                    .foregroundStyle(color)
                    .lineLimit(2)
            }
            Spacer(minLength: 4)
            Text(trailing)
                .font(.subheadline.weight(.black))
                .foregroundStyle(color)
        }
        .padding(.vertical, 2)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

/// Square icon tile for rows that have no hero or castle (glossary, settings, review deck).
struct IconArt: View {
    private let symbol: String
    private let color: Color

    init(_ symbol: String, color: Color) {
        self.symbol = symbol
        self.color = color
    }

    var body: some View {
        Image(systemName: symbol)
            .font(.title3.weight(.black))
            .foregroundStyle(color)
            .frame(width: 42, height: 42)
            .background(color.opacity(0.14), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(color.opacity(0.5), lineWidth: 1))
            .accessibilityHidden(true)
    }
}

/// A quest line's mini castle: the castle you are attacking now (or the last one), same art as the map.
struct LineCastle: View {
    private let goal: GoalPlan
    private let castles: [Campaign.Castle]
    private let attackingWeek: Int?
    private let size: CGFloat

    init(goal: GoalPlan, castles: [Campaign.Castle], attackingWeek: Int?, size: CGFloat = 40) {
        self.goal = goal
        self.castles = castles
        self.attackingWeek = attackingWeek
        self.size = size
    }

    var body: some View {
        let c = castles.first { $0.week == attackingWeek } ?? castles.last
        if let c {
            CastleIsland(style: CastleStyle.of(goal), progress: c.progress, captured: c.captured,
                         attacking: false, color: Theme.color(goal.color), size: size)
        }
    }
}
