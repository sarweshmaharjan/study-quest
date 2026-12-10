import SwiftUI

/// A neighbouring castle on an isometric floating island. Each quest line has its own castle and
/// biome (`CastleStyle`). Stone while enemy-held; the line's colour rises up the walls as quests are
/// cleared; captured = your banners, lit windows and a glowing edge.
///
/// Performance: the island is a cached bitmap (`IslandArt`), drawn once. Only the castle you are
/// attacking animates (a gentle bob and a pulsing yellow edge), and only without Reduce Motion.
struct CastleIsland: View {
    private let style: CastleStyle
    private let progress: Double
    private let captured: Bool
    private let attacking: Bool
    private let color: Color
    private let size: CGFloat
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(style: CastleStyle, progress: Double, captured: Bool, attacking: Bool, color: Color, size: CGFloat = 96) {
        self.style = style
        self.progress = progress
        self.captured = captured
        self.attacking = attacking
        self.color = color
        self.size = size
    }

    var body: some View {
        let art = Image(uiImage: IslandArt.image(style: style, progress: progress, captured: captured, color: color, width: size))
            .resizable()
            .frame(width: size, height: size * IslandArt.aspect)
        Group {
            if attacking && !reduceMotion {
                art
                    .phaseAnimator([false, true]) { v, up in
                        v.overlay(ring(up ? 1 : 0.35))
                            .offset(y: up ? -3 : 1)
                    } animation: { _ in .easeInOut(duration: 1.1) }
            } else if attacking {
                art.overlay(ring(1))
            } else {
                art
            }
        }
        .overlay(alignment: .topLeading) {
            if attacking {
                Image(systemName: "xmark")
                    .font(.system(size: max(9, size * 0.13), weight: .black))
                    .foregroundStyle(Theme.neonYellow)
                    .padding(max(2, size * 0.03))
                    .background(Theme.bgBottom.opacity(0.7), in: Circle())
            }
        }
        .frame(width: size, height: size * IslandArt.aspect)
        .accessibilityHidden(true)
    }

    private func ring(_ opacity: Double) -> some View {
        IslandTopShape()
            .stroke(Theme.neonYellow.opacity(opacity), lineWidth: max(1.5, size / 45))
    }
}

/// The campaign map for one quest line: every week/stage is a floating island with a castle.
/// Scrolls horizontally; opens centred on the castle you are attacking. Tap an island to jump
/// to its quests in the table of contents.
struct WorldMapView: View {
    private let goal: GoalPlan
    private let castles: [Campaign.Castle]
    private let attackingWeek: Int?
    private let onSelect: (Int) -> Void

    init(goal: GoalPlan, castles: [Campaign.Castle], attackingWeek: Int?, onSelect: @escaping (Int) -> Void) {
        self.goal = goal
        self.castles = castles
        self.attackingWeek = attackingWeek
        self.onSelect = onSelect
    }

    var body: some View {
        let color = Theme.color(goal.color)
        let taken = castles.filter(\.captured).count
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                SectionHeader(title: "CAMPAIGN MAP", icon: "map.fill", color: color)
                Spacer()
                Text("\(taken)/\(castles.count) CASTLES")
                    .font(.caption.weight(.black))
                    .foregroundStyle(color)
            }
            ScrollViewReader { proxy in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .top, spacing: 4) {
                        ForEach(Array(castles.enumerated()), id: \.element.id) { i, c in
                            Button {
                                Haptics.tap()
                                onSelect(c.week)
                            } label: {
                                VStack(spacing: 4) {
                                    CastleIsland(style: CastleStyle.of(goal), progress: c.progress, captured: c.captured,
                                                 attacking: c.week == attackingWeek, color: color, size: 92)
                                        .offset(y: i % 2 == 0 ? 0 : 14)
                                    Text(String(format: goal.isBonus ? "STAGE %d" : "WK %02d", c.week))
                                        .font(.caption2.weight(.black))
                                        .foregroundStyle(c.captured ? color : (c.week == attackingWeek ? Theme.neonYellow : .white.opacity(0.6)))
                                    Text(c.name.uppercased())
                                        .font(.caption2.weight(.bold))
                                        .foregroundStyle(.white.opacity(0.8))
                                        .lineLimit(2)
                                        .multilineTextAlignment(.center)
                                        .frame(width: 96)
                                    Text(c.captured ? "CAPTURED · +\(c.bonusXP) XP" : "\(c.cleared)/\(c.total)")
                                        .font(.caption2.weight(.black))
                                        .foregroundStyle(c.captured ? Theme.neonGreen : .white.opacity(0.5))
                                }
                                .frame(width: 104)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .id(c.week)
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel("\(goal.isBonus ? "Stage" : "Week") \(c.week) castle, \(c.name). " +
                                                (c.captured ? "Captured, bonus \(c.bonusXP) XP." : "\(c.cleared) of \(c.total) quests cleared.") +
                                                (c.week == attackingWeek ? " You are attacking this castle." : ""))
                            .accessibilityHint("Shows its quests")
                        }
                    }
                    .padding(.vertical, 6)
                }
                .onAppear {
                    if let w = attackingWeek { proxy.scrollTo(w, anchor: .center) }
                }
            }
            Text("CLEAR EVERY QUEST IN A CASTLE TO CAPTURE IT: ×\(Campaign.castleMultiplier) BONUS XP. TAKE THEM ALL TO BE CROWNED KING.")
                .font(.caption2.weight(.bold))
                .foregroundStyle(.white.opacity(0.55))
        }
        .panel(color)
    }
}

/// HP bar with the number, for hero panels.
struct HPBar: View {
    private let hero: Campaign.Hero
    private let width: CGFloat

    init(hero: Campaign.Hero, width: CGFloat = 120) {
        self.hero = hero
        self.width = width
    }

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: hero.fallen ? "heart.slash.fill" : "heart.fill")
                .font(.caption.weight(.black))
                .foregroundStyle(hero.state.color)
            PixelBar(progress: hero.hpFraction, color: hero.state.color, segments: 10, height: 6)
                .frame(width: width)
                .accessibilityHidden(true)
            Text("\(hero.hp)")
                .font(.caption2.weight(.black))
                .foregroundStyle(hero.state.color)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(hero.fallen ? "Fallen. Clear \(Campaign.reviveClears - hero.reviveProgress) quests to revive." : "HP \(hero.hp) of \(Campaign.maxHP)")
    }
}

/// A short strip of the next castles in a quest line, for the Quests tab: same islands as the map.
struct CastleStrip: View {
    private let style: CastleStyle
    private let castles: [Campaign.Castle]
    private let attackingWeek: Int?
    private let color: Color

    init(style: CastleStyle, castles: [Campaign.Castle], attackingWeek: Int?, color: Color) {
        self.style = style
        self.castles = castles
        self.attackingWeek = attackingWeek
        self.color = color
    }

    var body: some View {
        let start = max(0, (castles.firstIndex { $0.week == attackingWeek } ?? castles.count) - 1)
        let shown = Array(castles.dropFirst(min(start, max(castles.count - 5, 0))).prefix(5))
        HStack(alignment: .bottom, spacing: -6) {
            ForEach(Array(shown.enumerated()), id: \.element.id) { i, c in
                CastleIsland(style: style, progress: c.progress, captured: c.captured, attacking: c.week == attackingWeek, color: color, size: 56)
                    .offset(y: i % 2 == 0 ? 0 : 6)
            }
            if castles.count > shown.count {
                Text("+\(castles.count - shown.count)")
                    .font(.caption2.weight(.black))
                    .foregroundStyle(.white.opacity(0.5))
                    .padding(.leading, 8)
                    .padding(.bottom, 20)
            }
        }
        .accessibilityHidden(true)
    }
}
