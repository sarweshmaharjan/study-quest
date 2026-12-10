import SwiftUI
import SwiftData

/// ME tab: rank, XP sources, streak, progress per line, and settings.
struct MeView: View {
    @EnvironmentObject private var store: PlanStore
    @Query private var progress: [TopicProgress]
    @AppStorage("reviewXP") private var reviewXP = 0
    @AppStorage("mixXP") private var mixXP = 0

    init() {}

    var body: some View {
        let total = Stats.totalXP(progress: progress, reviewXP: reviewXP, mixXP: mixXP, goals: store.goals)
        let rank = XP.rank(for: total)
        let done = Stats.doneIDs(progress)
        let questXP = progress.reduce(0) { $0 + $1.xp }
        let castlesTaken: Int = store.goals.reduce(0) { sum, g in
            sum + Campaign.castles(for: g, progress: progress).filter(\.captured).count
        }
        RetroScreen {
            RetroHeader(title: "ME", subtitle: "\(rank.name) · NEXT RANK AT \(rank.next) XP")

            GameHUD()

            HStack(spacing: 10) {
                tile("CASTLES", "\(castlesTaken)", Theme.neonOrange)
                tile("CLEARED", "\(done.count)", Theme.neonGreen)
                tile("BEST EXPLAIN", "\(progress.map(\.explainScore).max() ?? 0)/10", Theme.neonPurple)
            }

            RetroSection("Where your XP comes from", icon: "chart.bar.fill", color: Theme.neonGreen) {
                xpRow("Quests", questXP)
                xpRow("Daily review", reviewXP)
                xpRow("Mix", mixXP)
                xpRow("Castle bonuses", Campaign.bonusXP(goals: store.goals, progress: progress))
                Text("XP never goes down. Missed quests only hurt your heroes' looks.")
                    .font(.caption2).foregroundStyle(.white.opacity(0.55))
            }

            RetroSection("Your kingdoms", icon: "flag.checkered", color: Theme.neonCyan) {
                ForEach(store.goals) { g in
                    let n = g.allTopics.count
                    let c = g.allTopics.filter { done.contains($0.id) }.count
                    let castles = Campaign.castles(for: g, progress: progress)
                    NavigationLink { GoalView(goal: g) } label: {
                        QuestRow(title: g.title,
                                 subtitle: "\(Campaign.rankName(g)) · \(castles.filter(\.captured).count)/\(castles.count) castles · \(c)/\(n) quests",
                                 color: Theme.color(g.color)) {
                            HeroSprite(rows: PixelArt.hero(Campaign.sprite(g)), pixel: 3)
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint("Opens the campaign map")
                }
            }

            RetroSection("Settings", icon: "gearshape.fill", color: Theme.neonCyan) {
                NavigationLink { SettingsView() } label: {
                    QuestRow(title: "Settings", subtitle: "Plan start, reminder, plans, animations", color: Theme.neonCyan) {
                        IconArt("gearshape.fill", color: Theme.neonCyan)
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
    }

    private func tile(_ label: String, _ value: String, _ c: Color) -> some View {
        VStack(spacing: 4) {
            Text(value).font(.title3.weight(.black)).foregroundStyle(c).minimumScaleFactor(0.6).lineLimit(1)
            Text(label).font(.caption2.weight(.black)).foregroundStyle(.white.opacity(0.6)).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .panel(c)
        .accessibilityElement(children: .combine)
    }

    private func xpRow(_ label: String, _ xp: Int) -> some View {
        HStack {
            Text(label.uppercased()).font(.subheadline.weight(.bold)).foregroundStyle(.white)
            Spacer()
            Text("+\(xp)").font(.subheadline.weight(.black)).foregroundStyle(Theme.neonGreen)
        }
        .accessibilityElement(children: .combine)
    }
}
