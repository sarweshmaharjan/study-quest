import SwiftUI

/// Tiny pixel-art sprites drawn in code (no image assets), same approach as Coin Quest.
/// Each sprite is rows of characters; each character maps to a palette colour ('.' = empty).
/// All sprites are original.
struct PixelSprite: View {
    let rows: [String]
    var pixel: CGFloat = 4
    var palette: [Character: Color] = PixelArt.palette

    var body: some View {
        let width = CGFloat(rows.map(\.count).max() ?? 0) * pixel
        let height = CGFloat(rows.count) * pixel
        Canvas { ctx, _ in
            for (y, row) in rows.enumerated() {
                for (x, ch) in row.enumerated() {
                    guard let color = palette[ch] else { continue }
                    let rect = CGRect(x: CGFloat(x) * pixel, y: CGFloat(y) * pixel, width: pixel + 0.25, height: pixel + 0.25)
                    ctx.fill(Path(rect), with: .color(color))
                }
            }
        }
        .frame(width: width, height: height)
    }
}

enum PixelArt {
    static let palette: [Character: Color] = [
        "K": Color(red: 0.06, green: 0.04, blue: 0.12),   // outline
        "W": .white,
        "S": Color(red: 0.98, green: 0.80, blue: 0.62),   // skin
        "A": Color(red: 0.78, green: 0.82, blue: 0.90),   // armour / stone
        "a": Color(red: 0.50, green: 0.55, blue: 0.66),   // dark armour
        "Y": Color(red: 1.00, green: 0.82, blue: 0.18),   // gold
        "y": Color(red: 0.80, green: 0.55, blue: 0.08),   // dark gold
        "C": Color(red: 0.18, green: 0.93, blue: 1.00),   // cyan
        "P": Color(red: 1.00, green: 0.27, blue: 0.68),   // pink
        "O": Color(red: 1.00, green: 0.58, blue: 0.18),   // orange
        "G": Color(red: 0.32, green: 1.00, blue: 0.52),   // green
        "g": Color(red: 0.16, green: 0.55, blue: 0.28),   // dark green
        "U": Color(red: 0.63, green: 0.42, blue: 1.00),   // purple
        "R": Color(red: 1.00, green: 0.30, blue: 0.33),   // red
        "B": Color(red: 0.66, green: 0.44, blue: 0.22),   // brown
        "b": Color(red: 0.45, green: 0.28, blue: 0.14)    // dark brown
    ]

    static let greyPalette: [Character: Color] = palette.mapValues { _ in Color(white: 0.5) }
        .merging(["K": Color(white: 0.15), "W": Color(white: 0.85)]) { _, new in new }

    static let hurtPalette: [Character: Color] = palette.mapValues { c in c }
        .merging(["C": Color(red: 1, green: 0.3, blue: 0.33), "W": Color(red: 1, green: 0.6, blue: 0.6)]) { _, new in new }

    /// Hero sprite for a goal's class.
    static func hero(_ name: String?) -> [String] {
        switch name {
        case "knight": return knight
        case "bishop": return bishop
        case "pawn": return pawn
        case "bard": return bard
        case "king": return king
        case "queen": return queen
        case "rook": return rook
        default: return knight
        }
    }

    static func heroTitle(_ name: String?) -> String {
        switch name {
        case "knight": return "KNIGHT"
        case "bishop": return "BISHOP"
        case "pawn": return "PAWN"
        case "bard": return "BARD"
        case "king": return "KING"
        case "queen": return "QUEEN"
        case "rook": return "ROOK"
        default: return "HERO"
        }
    }

    static let knight = [
        "....OO......",
        "...KOOKKK...",
        "..KAAAAAAK..",
        "..KAKKKKAK..",
        "..KAKCKCAK..",
        "..KAKKKKAK..",
        "...KAAAAK...",
        "..KOAAAAOK..",
        ".KOKAYYAKOK.",
        ".KOKAaaAKOK.",
        "..KKAAAAKK..",
        "...KAaaAK...",
        "...KaK.KaK..",
        "..KKK..KKK.."
    ]

    static let bishop = [
        ".....KK.....",
        "....KWPK....",
        "...KPWPPK...",
        "...KPWWPK.Y.",
        "...KPWPPK.Y.",
        "....KSSK..y.",
        "...KSKSK..y.",
        "..KPPSSPPKy.",
        ".KPPPWPPPKy.",
        ".KPPPWPPPKy.",
        ".KPPPWPPPKy.",
        "..KPPWPPK.y.",
        "..KPPPPPK...",
        "..KKKKKKK..."
    ]

    static let pawn = [
        "............",
        "....KKKK....",
        "...KCCCCK...",
        "..KCWCCCCK..",
        "..KCCCCCCK..",
        "...KCCCCK...",
        "....KCCK....",
        "...KCCCCK...",
        "...KCKCKK...",
        "....KCCK....",
        "...KCCCCK...",
        "..KCCCCCCK..",
        ".KCCCCCCCCK.",
        ".KKKKKKKKKK."
    ]

    static let bard = [
        ".......KK...",
        "....KKGGK...",
        "...KGGGGK...",
        "..KGGGGGGK..",
        "...KSSSSK...",
        "...KSKSKK...",
        "....KSSK....",
        "..KGGGGGGK..",
        ".KGGBBBGGGK.",
        ".KSGBbBBGSK.",
        "..KGBBBGGK..",
        "...KGGGGK...",
        "...KgK.KgK..",
        "..KKK..KKK.."
    ]

    static let king = [
        "..KYKYKYK...",
        "..KYYYYYK...",
        "..KYCYRYK...",
        "...KSSSK....",
        "...KSKSK....",
        "...KSSSK....",
        "..KRRWRRK...",
        ".KRRRWRRRK..",
        ".KRYRWRYRK..",
        ".KRRRWRRRK..",
        ".KRRRWRRRK..",
        "..KRRRRRK...",
        "..KbK.KbK...",
        ".KKKK.KKKK.."
    ]

    static let queen = [
        ".K.K.K.K.K..",
        ".KUKUKUKUK..",
        "..KUUUUUK...",
        "..KYYYYYK...",
        "...KSSSK....",
        "...KSKSK....",
        "...KSSSK....",
        "..KUUYUUK...",
        ".KUUUYUUUK..",
        ".KUUUYUUUK..",
        "..KUUYUUK...",
        ".KUUUUUUUK..",
        "KUUUUUUUUUK.",
        "KKKKKKKKKKK."
    ]

    static let rook = [
        ".KK.KK.KK...",
        ".KAKKAKKAK..",
        ".KAAAAAAAK..",
        "..KAAAAAK...",
        "..KaAAAaK...",
        "..KAKKKAK...",
        "..KAKRKAK...",
        "..KAKKKAK...",
        "..KaAAAaK...",
        "..KAAAAAK...",
        ".KAAaaaAAK..",
        ".KAAAAAAAK..",
        "KAAAAAAAAAK.",
        "KKKKKKKKKKK."
    ]

    static let coin = [
        ".KKKK.",
        "KYYYyK",
        "KYWYyK",
        "KYYYyK",
        "KyyyyK",
        ".KKKK."
    ]

    static let chestLid = [
        "..KKKKKKKK..",
        ".KbBBBBBBbK.",
        "KbBBBBBBBBbK",
        "KKKKKYYKKKKK"
    ]

    static let chestBody = [
        "KbBBBKYKBBbK",
        "KbBBBBBBBBbK",
        "KbyBBBBBByBK",
        "KbBBBBBBBBbK",
        "KKKKKKKKKKKK"
    ]

    static let scroll = [
        ".KKKKKKKK.",
        "KBWWWWWWBK",
        ".KWKKKKWK.",
        ".KWWWWWWK.",
        ".KWKKKWWK.",
        ".KWWWWWWK.",
        "KBWWWWWWBK",
        ".KKKKKKKK."
    ]
}

enum HeroState: Equatable {
    case healthy, wounded, critical, ko

    /// Derived from recently missed scheduled quests. Clearing a missed quest heals.
    static func from(missed: Int) -> HeroState {
        switch missed {
        case 0: return .healthy
        case 1: return .wounded
        case 2: return .critical
        default: return .ko
        }
    }

    var label: String {
        switch self {
        case .healthy: return "READY"
        case .wounded: return "WOUNDED"
        case .critical: return "CRITICAL"
        case .ko: return "K.O."
        }
    }

    var hp: Double {
        switch self {
        case .healthy: return 1
        case .wounded: return 0.6
        case .critical: return 0.3
        case .ko: return 0
        }
    }

    var color: Color {
        switch self {
        case .healthy: return Theme.neonGreen
        case .wounded: return Theme.neonYellow
        case .critical: return Theme.neonOrange
        case .ko: return Theme.neonRed
        }
    }
}

/// One-shot reaction a hero plays (in a session or on the home screen).
enum HeroReaction: Equatable {
    case none, cheer, hit
}

/// Animated hero. Idles by state; plays a short cheer (jump) or hit (shake + red) when
/// `reactionStart` changes.
struct HeroSprite: View {
    let rows: [String]
    var state: HeroState = .healthy
    var pixel: CGFloat = 5
    var reaction: HeroReaction = .none
    var reactionStart: Date = .distantPast

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30)) { tl in
            let t = tl.date.timeIntervalSinceReferenceDate
            let age = tl.date.timeIntervalSince(reactionStart)
            let reacting = age >= 0 && age < 0.7
            ZStack {
                if reacting && reaction == .cheer {
                    PixelSprite(rows: rows, pixel: pixel)
                        .offset(y: -CGFloat(sin(min(age / 0.7, 1) * .pi)) * pixel * 5)
                        .shadow(color: Theme.neonYellow, radius: 10)
                } else if reacting && reaction == .hit {
                    PixelSprite(rows: rows, pixel: pixel, palette: PixelArt.hurtPalette)
                        .colorMultiply(Color(red: 1, green: 0.5, blue: 0.5))
                        .offset(x: CGFloat(sin(age * 60)) * pixel * 1.2)
                        .rotationEffect(.degrees(-8))
                } else {
                    idle(t: t)
                }
            }
            .frame(width: pixel * 13, height: pixel * 15)
        }
    }

    @ViewBuilder
    private func idle(t: Double) -> some View {
        switch state {
        case .ko:
            PixelSprite(rows: rows, pixel: pixel, palette: PixelArt.greyPalette)
                .rotationEffect(.degrees(90))
                .offset(y: pixel * 3)
        case .critical:
            PixelSprite(rows: rows, pixel: pixel, palette: PixelArt.hurtPalette)
                .rotationEffect(.degrees(-6))
                .colorMultiply(sin(t * 6) > 0 ? Color(red: 1, green: 0.6, blue: 0.6) : .white)
                .offset(y: CGFloat(abs(sin(t * 6))) * 2)
        case .wounded:
            PixelSprite(rows: rows, pixel: pixel, palette: PixelArt.hurtPalette)
                .rotationEffect(.degrees(sin(t * 3) * 4))
                .offset(y: CGFloat(abs(sin(t * 3))) * 3)
        case .healthy:
            PixelSprite(rows: rows, pixel: pixel)
                .offset(y: CGFloat(sin(t * 2.5)) * 2)
        }
    }
}
