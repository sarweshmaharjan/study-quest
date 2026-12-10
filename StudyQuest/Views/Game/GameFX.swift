import SwiftUI
import Observation

/// Queue of short full-screen game animations (never blocks taps). Same pattern as Coin Quest.
@Observable
@MainActor
final class GameFX {
    static let shared = GameFX()
    nonisolated static let enabledKey = "gameAnimations"

    enum Event: Equatable {
        /// Quest cleared: hero jumps, coins burst, XP pops.
        case cleared(hero: String?, title: String, xp: Int, perfect: Bool)
        /// New rank reached.
        case rankUp(name: String)
        /// Scheduled quests were missed since last time: the party takes a hit.
        case missed(heroes: [String], count: Int)
        /// A whole goal (or bonus line) finished.
        case goalComplete(hero: String?, title: String)
        /// Campaign: a hero is promoted (SOLDIER → CAPTAIN → COMMANDER → KNIGHT → KING).
        case promoted(from: String, to: String, rank: String, line: String)
        /// Campaign: every quest in a castle cleared. Pays the ×5 bonus.
        case castleCaptured(name: String, bonus: Int, color: String, style: String)
        /// Campaign: a hero's HP hit 0.
        case fallen(sprite: String, line: String)
        /// Campaign: three quests cleared after falling.
        case revived(sprite: String, line: String)

        var duration: Double {
            switch self {
            case .cleared: return 2.0
            case .rankUp: return 2.4
            case .missed: return 2.2
            case .goalComplete: return 2.8
            case .promoted: return 2.8
            case .castleCaptured: return 2.8
            case .fallen: return 2.4
            case .revived: return 2.4
            }
        }
    }

    struct Item: Identifiable {
        let id = UUID()
        let event: Event
        let start: Date
    }

    private(set) var current: Item?
    private var queue: [Event] = []
    private var running = false

    var enabled: Bool { UserDefaults.standard.object(forKey: GameFX.enabledKey) as? Bool ?? true }

    func play(_ events: [Event], after delay: Double = 0.4) {
        guard enabled, !events.isEmpty else { return }
        queue.append(contentsOf: events)
        guard !running else { return }
        running = true
        Task {
            try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
            await runQueue()
        }
    }

    private func runQueue() async {
        while !queue.isEmpty {
            let event = queue.removeFirst()
            current = Item(event: event, start: .now)
            haptic(for: event)
            try? await Task.sleep(nanoseconds: UInt64(event.duration * 1_000_000_000))
            current = nil
            try? await Task.sleep(nanoseconds: 120_000_000)
        }
        running = false
    }

    private func haptic(for event: Event) {
        switch event {
        case .missed, .fallen: UINotificationFeedbackGenerator().notificationOccurred(.error)
        case .rankUp, .goalComplete, .promoted, .castleCaptured, .revived: UINotificationFeedbackGenerator().notificationOccurred(.success)
        case .cleared: UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        }
    }

    // MARK: - Missed-quest check

    private static let seenMissesKey = "seenMissedCount"

    /// Call when the home screen appears. Plays the hit animation once per new miss.
    /// Clearing a missed quest lowers the count again (it heals), so nothing is lost for good.
    func checkMisses(total: Int, heroes: [String]) {
        let seen = UserDefaults.standard.integer(forKey: GameFX.seenMissesKey)
        if total > seen {
            play([.missed(heroes: heroes, count: total - seen)], after: 0.6)
        }
        UserDefaults.standard.set(total, forKey: GameFX.seenMissesKey)
    }
}

// MARK: - Overlay

extension View {
    func gameFXOverlay() -> some View {
        overlay { GameFXOverlay().allowsHitTesting(false).ignoresSafeArea() }
    }
}

private struct GameFXOverlay: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private var fx = GameFX.shared

    var body: some View {
        GeometryReader { geo in
            if let item = fx.current {
                TimelineView(.animation) { tl in
                    let raw = tl.date.timeIntervalSince(item.start) / item.event.duration
                    let t = reduceMotion ? 0.5 : min(max(raw, 0), 1)
                    scene(item.event, t: t, size: geo.size)
                }
                .id(item.id)
                .transition(.opacity)
            }
        }
    }

    @ViewBuilder
    private func scene(_ event: GameFX.Event, t: Double, size: CGSize) -> some View {
        switch event {
        case .cleared(let hero, let title, let xp, let perfect):
            ClearedScene(t: t, size: size, hero: hero, title: title, xp: xp, perfect: perfect)
        case .rankUp(let name):
            RankUpScene(t: t, size: size, name: name)
        case .missed(let heroes, let count):
            MissedScene(t: t, size: size, heroes: heroes, count: count)
        case .goalComplete(let hero, let title):
            GoalCompleteScene(t: t, size: size, hero: hero, title: title)
        case .promoted(let from, let to, let rank, let line):
            PromotedScene(t: t, size: size, from: from, to: to, rank: rank, line: line)
        case .castleCaptured(let name, let bonus, let color, let style):
            CastleScene(t: t, size: size, name: name, bonus: bonus, color: Theme.color(color),
                        style: CastleStyle(rawValue: style) ?? .fortress)
        case .fallen(let sprite, let line):
            FallenScene(t: t, size: size, sprite: sprite, line: line, revived: false)
        case .revived(let sprite, let line):
            FallenScene(t: t, size: size, sprite: sprite, line: line, revived: true)
        }
    }
}

// MARK: Campaign scenes

/// The old rank sprite flashes, then the new one drops in with a crown of light.
private struct PromotedScene: View {
    let t: Double
    let size: CGSize
    let from: String
    let to: String
    let rank: String
    let line: String

    var body: some View {
        let swap = t > 0.38
        ZStack {
            RadialGradient(colors: [Theme.neonYellow.opacity(0.45), .clear], center: .center, startRadius: 10,
                           endRadius: 280 * CGFloat(min(t * 2.5, 1)))
                .opacity(envelope(t))
            if swap { Confetti(t: t, size: size, colors: [Theme.neonYellow, Theme.neonPurple, Theme.neonCyan]) }
            VStack(spacing: 12) {
                PopText(text: "PROMOTED!", color: Theme.neonYellow, size: 34)
                PixelSprite(rows: PixelArt.hero(swap ? to : from), pixel: 8)
                    .scaleEffect(swap ? CGFloat(1 + 0.25 * max(0, 1 - (t - 0.38) / 0.15)) : 1)
                    .opacity(swap ? 1 : (Int(t * 30) % 2 == 0 ? 1 : 0.3))
                    .shadow(color: Theme.neonYellow.opacity(swap ? 0.9 : 0), radius: 16)
                PopText(text: rank, color: Theme.neonPurple, size: 26)
                PopText(text: line.uppercased(), color: .white, size: 13)
            }
            .opacity(envelope(t, fadeIn: 0.05, fadeOut: 0.88))
            .position(x: size.width / 2, y: size.height * 0.45)
        }
    }
}

/// The castle's walls fill with your colour, the banner rises, ×5 bonus pops.
private struct CastleScene: View {
    let t: Double
    let size: CGSize
    let name: String
    let bonus: Int
    let color: Color
    let style: CastleStyle

    var body: some View {
        let fill = min(t / 0.45, 1)
        ZStack {
            Color.black.opacity(0.4 * envelope(t))
            if t > 0.45 { Confetti(t: t, size: size, colors: [color, Theme.neonYellow, Theme.neonGreen]) }
            VStack(spacing: 10) {
                PopText(text: t > 0.45 ? "CASTLE CAPTURED!" : "ATTACKING…", color: t > 0.45 ? Theme.neonGreen : Theme.neonYellow, size: 28)
                CastleIsland(style: style, progress: fill, captured: t > 0.45, attacking: t <= 0.45, color: color, size: 170)
                if t > 0.5 {
                    PopText(text: "×\(Campaign.castleMultiplier) BONUS +\(bonus) XP", color: Theme.neonYellow, size: 26)
                        .scaleEffect(CGFloat(0.6 + 0.4 * min((t - 0.5) * 6, 1)))
                }
                PopText(text: name.uppercased(), color: .white, size: 13)
                    .padding(.horizontal, 24)
            }
            .opacity(envelope(t, fadeIn: 0.05, fadeOut: 0.88))
            .position(x: size.width / 2, y: size.height * 0.45)
        }
    }
}

/// Fallen: the hero is struck and falls grey. Revived: rises from grey to full colour.
private struct FallenScene: View {
    let t: Double
    let size: CGSize
    let sprite: String
    let line: String
    let revived: Bool

    var body: some View {
        let k = min(t / 0.4, 1)
        let lying = revived ? 1 - k : k
        ZStack {
            (revived ? Theme.neonGreen : Theme.neonRed).opacity(0.3 * envelope(t))
            VStack(spacing: 14) {
                PopText(text: revived ? "HERO REVIVED!" : "HERO FALLEN", color: revived ? Theme.neonGreen : Theme.neonRed, size: 30)
                PixelSprite(rows: PixelArt.hero(sprite), pixel: 7, palette: lying > 0.5 ? PixelArt.greyPalette : PixelArt.palette)
                    .rotationEffect(.degrees(90 * lying))
                    .offset(x: !revived && t < 0.2 ? CGFloat(sin(t * 80)) * 8 : 0)
                    .shadow(color: revived ? Theme.neonGreen : .clear, radius: 14)
                PopText(text: revived ? "BACK AT \(Campaign.reviveHP) HP" : "CLEAR \(Campaign.reviveClears) QUESTS TO REVIVE", color: .white, size: 15)
                PopText(text: line.uppercased(), color: .white.opacity(0.8), size: 12)
            }
            .opacity(envelope(t, fadeIn: 0.06, fadeOut: 0.88))
            .position(x: size.width / 2, y: size.height * 0.42)
        }
    }
}

/// Fade in / hold / fade out helper.
private func envelope(_ t: Double, fadeIn: Double = 0.1, fadeOut: Double = 0.85) -> Double {
    if t < fadeIn { return t / fadeIn }
    if t > fadeOut { return max(0, (1 - t) / (1 - fadeOut)) }
    return 1
}

struct PopText: View {
    let text: String
    let color: Color
    var size: CGFloat = 26

    var body: some View {
        Text(text)
            .font(.system(size: size, weight: .black, design: .monospaced))
            .foregroundStyle(color)
            .multilineTextAlignment(.center)
            .shadow(color: .black, radius: 0, x: 2, y: 2)
            .shadow(color: color.opacity(0.6), radius: 8)
    }
}

// MARK: Quest cleared

private struct ClearedScene: View {
    let t: Double
    let size: CGSize
    let hero: String?
    let title: String
    let xp: Int
    let perfect: Bool

    var body: some View {
        let jump = sin(min(t / 0.35, 1) * .pi)
        ZStack {
            Color.black.opacity(0.35 * envelope(t))
            // Coins burst out of the hero
            if t > 0.2 {
                let age = t - 0.2
                ForEach(0..<12, id: \.self) { i in
                    let angle = -Double.pi / 2 + (Double(i) - 5.5) * 0.2
                    let speed = 280 + Double((i * 53) % 140)
                    PixelSprite(rows: PixelArt.coin, pixel: 4)
                        .position(x: size.width / 2 + CGFloat(cos(angle) * speed * age),
                                  y: size.height * 0.55 + CGFloat(sin(angle) * speed * age + 700 * age * age))
                        .opacity(max(0, 1 - age * 1.6))
                }
            }
            if perfect { Confetti(t: t, size: size, colors: [Theme.neonYellow, Theme.neonPink, Theme.neonCyan, Theme.neonGreen]) }
            VStack(spacing: 12) {
                PopText(text: perfect ? "PERFECT!" : "QUEST CLEARED!", color: Theme.neonYellow, size: perfect ? 34 : 28)
                PixelSprite(rows: PixelArt.hero(hero), pixel: 7)
                    .offset(y: -CGFloat(jump) * 40)
                    .shadow(color: Theme.neonYellow.opacity(0.7), radius: 12)
                PopText(text: "+\(xp) XP", color: Theme.neonGreen, size: 34)
                    .scaleEffect(CGFloat(0.6 + 0.4 * min(t * 4, 1)))
                PopText(text: title.uppercased(), color: .white, size: 13)
                    .padding(.horizontal, 24)
            }
            .opacity(envelope(t, fadeIn: 0.06, fadeOut: 0.85))
            .position(x: size.width / 2, y: size.height * 0.45)
        }
    }
}

// MARK: Missed quests

private struct MissedScene: View {
    let t: Double
    let size: CGSize
    let heroes: [String]
    let count: Int

    var body: some View {
        let hitT = min(max((t - 0.15) / 0.2, 0), 1)
        ZStack {
            Theme.neonRed.opacity(0.35 * (t < 0.35 ? abs(sin(t * 40)) : envelope(t)))
            VStack(spacing: 14) {
                PopText(text: "UNDER ATTACK!", color: Theme.neonRed, size: 32)
                    .scaleEffect(CGFloat(t < 0.3 ? 1.8 - t / 0.3 * 0.8 : 1))
                HStack(spacing: 10) {
                    ForEach(Array(heroes.prefix(5).enumerated()), id: \.offset) { i, h in
                        PixelSprite(rows: PixelArt.hero(h), pixel: 4, palette: PixelArt.hurtPalette)
                            .colorMultiply(Color(red: 1, green: 0.55, blue: 0.55))
                            .offset(x: hitT < 1 ? CGFloat(sin(t * 70 + Double(i))) * 5 : 0)
                            .rotationEffect(.degrees(-10 * hitT))
                    }
                }
                PopText(text: "-\(Campaign.hitDamage) HP EACH · CLEAR QUESTS TO HEAL", color: .white, size: 15)
            }
            .opacity(envelope(t, fadeIn: 0.08, fadeOut: 0.88))
            .position(x: size.width / 2, y: size.height * 0.42)
        }
    }
}

// MARK: Rank up

private struct RankUpScene: View {
    let t: Double
    let size: CGSize
    let name: String

    var body: some View {
        let drop = min(t / 0.3, 1)
        ZStack {
            RadialGradient(colors: [Theme.neonPurple.opacity(0.5), .clear], center: .center, startRadius: 10,
                           endRadius: 260 * CGFloat(min(t * 3, 1)))
                .opacity(envelope(t))
            Confetti(t: t, size: size, colors: [Theme.neonPurple, Theme.neonYellow, Theme.neonPink, Theme.neonCyan])
            VStack(spacing: 12) {
                PixelSprite(rows: PixelArt.scroll, pixel: 8)
                    .offset(y: -size.height * 0.4 * CGFloat(1 - drop))
                PopText(text: "RANK UP!", color: Theme.neonYellow, size: 36)
                PopText(text: name, color: Theme.neonPurple, size: 22)
            }
            .opacity(envelope(t, fadeIn: 0.05, fadeOut: 0.88))
            .position(x: size.width / 2, y: size.height * 0.45)
        }
    }
}

// MARK: Goal complete

private struct GoalCompleteScene: View {
    let t: Double
    let size: CGSize
    let hero: String?
    let title: String

    var body: some View {
        let shake = t < 0.4 ? sin(t * 70) * 6 * (t / 0.4) : 0
        let open = min(max((t - 0.4) / 0.12, 0), 1)
        ZStack {
            Color.black.opacity(0.5 * envelope(t))
            Confetti(t: t, size: size, colors: [Theme.neonYellow, Theme.neonGreen, Theme.neonPink])
            VStack(spacing: 10) {
                PopText(text: "GOAL COMPLETE!", color: Theme.neonYellow, size: 28)
                PixelSprite(rows: PixelArt.hero(hero), pixel: 6)
                VStack(spacing: 0) {
                    PixelSprite(rows: PixelArt.chestLid, pixel: 8)
                        .rotationEffect(.degrees(-75 * open), anchor: .bottomLeading)
                    PixelSprite(rows: PixelArt.chestBody, pixel: 8)
                }
                .offset(x: CGFloat(shake))
                PopText(text: title.uppercased(), color: .white, size: 15)
            }
            .opacity(envelope(t, fadeIn: 0.05, fadeOut: 0.9))
            .position(x: size.width / 2, y: size.height * 0.45)
        }
    }
}

private struct Confetti: View {
    let t: Double
    let size: CGSize
    let colors: [Color]

    var body: some View {
        ZStack {
            ForEach(0..<28, id: \.self) { i in
                let angle = Double(i) * 2.399
                let speed = 160 + Double((i * 37) % 120)
                let dx = cos(angle) * speed * t
                let dy = sin(angle) * speed * t - 260 * t + 520 * t * t
                Rectangle()
                    .fill(colors[i % colors.count])
                    .frame(width: 6, height: 6)
                    .rotationEffect(.degrees(Double(i * 40) + t * 400))
                    .position(x: size.width / 2 + CGFloat(dx), y: size.height * 0.45 + CGFloat(dy))
                    .opacity(max(0, 1 - t * 1.1))
            }
        }
    }
}
