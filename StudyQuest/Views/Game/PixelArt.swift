import SwiftUI
import UIKit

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
        // Drawn once into a cached bitmap: scrolling and idle animations only move an image.
        Image(uiImage: SpriteCache.image(rows: rows, pixel: pixel, palette: palette))
            .interpolation(.none)
            .resizable()
            .frame(width: width, height: height)
            .accessibilityHidden(true)
    }
}

/// Rendered pixel sprites, keyed by rows + pixel size + palette.
enum SpriteCache {
    private static let cache: NSCache<NSString, UIImage> = {
        let c = NSCache<NSString, UIImage>()
        c.countLimit = 200
        return c
    }()

    static func image(rows: [String], pixel: CGFloat, palette: [Character: Color]) -> UIImage {
        let paletteKey = palette == PixelArt.greyPalette ? "g" : (palette == PixelArt.palette ? "n" : "c\(palette.count)")
        let key = "\(paletteKey)|\(pixel)|\(rows.joined(separator: "/"))" as NSString
        if let hit = cache.object(forKey: key) { return hit }
        let cols = rows.map(\.count).max() ?? 0
        let size = CGSize(width: max(CGFloat(cols) * pixel, 1), height: max(CGFloat(rows.count) * pixel, 1))
        var colors: [Character: CGColor] = [:]
        for (k, v) in palette { colors[k] = UIColor(v).cgColor }
        let format = UIGraphicsImageRendererFormat.preferred()
        format.opaque = false
        let img = UIGraphicsImageRenderer(size: size, format: format).image { ctx in
            let cg = ctx.cgContext
            for (y, row) in rows.enumerated() {
                for (x, ch) in row.enumerated() {
                    guard let c = colors[ch] else { continue }
                    cg.setFillColor(c)
                    cg.fill(CGRect(x: CGFloat(x) * pixel, y: CGFloat(y) * pixel, width: pixel + 0.25, height: pixel + 0.25))
                }
            }
        }
        cache.setObject(img, forKey: key)
        return img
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

    /// Hex for a plan colour name (used by the widget snapshot).
    static func hex(_ colorName: String) -> String {
        switch colorName {
        case "neonPink": return "FF45AD"
        case "neonYellow": return "FFD12E"
        case "neonGreen": return "52FF85"
        case "neonPurple": return "A16BFF"
        case "neonOrange": return "FF942E"
        case "neonRed": return "FF4D54"
        default: return "2EEDFF"
        }
    }

    /// Hero sprite for a goal's class.
    static func hero(_ name: String?) -> [String] {
        switch name {
        case "soldier": return soldier
        case "commander": return commander
        case "knight": return knight
        case "bishop": return bishop
        case "pawn": return pawn
        case "bard": return bard
        case "king": return king
        case "queen": return queen
        case "rook": return rook
        case "captain": return captain
        default: return knight
        }
    }

    static func heroTitle(_ name: String?) -> String {
        switch name {
        case "soldier": return "SOLDIER"
        case "commander": return "COMMANDER"
        case "knight": return "KNIGHT"
        case "bishop": return "BISHOP"
        case "pawn": return "PAWN"
        case "bard": return "BARD"
        case "king": return "KING"
        case "queen": return "QUEEN"
        case "rook": return "ROOK"
        case "captain": return "CAPTAIN"
        default: return "HERO"
        }
    }

    /// Rank ladder sprites (Campaign): soldier, captain, commander, knight, king.
    static let soldier = [
        "....KKKK....",
        "...KbBBbK..K",
        "..KBBBBBBK.A",
        "..KSSSSSSK.A",
        "..KSKSSKSK.b",
        "..KSSSSSSK.b",
        "...KSSSSK..b",
        "..KbBBBBbK.b",
        ".KSKBBBBKSKb",
        ".KSKBYYBK.Kb",
        "..KKBBBBKK.b",
        "...KbBBbK..b",
        "...KbK.KbK.b",
        "..KKK..KKK.."
    ]

    /// Commander: the knight's armour with a red plume and a purple cape.
    static let commander: [String] = knight.enumerated().map { i, row in
        i < 2 ? row.replacingOccurrences(of: "O", with: "R") : row.replacingOccurrences(of: "O", with: "U")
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

    static let captain = [
        ".....KK.....",
        "....KYYK....",
        "...KYYYYK...",
        "..KAAAAAAK..",
        "..KAKKKKAK..",
        "..KAKCKCAK..",
        "...KAAAAK...",
        "..KYAAAAYK.K",
        ".KYKAYYAKYKY",
        ".KYKAUUAKYKY",
        "..KKAAAAKK.K",
        "...KAUUAK..K",
        "...KaK.KaK.K",
        "..KKK..KKK.."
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
/// `reactionStart` changes (a future date delays it). The sprite is a cached bitmap and both
/// animations are transforms on it, so many heroes on one screen stay cheap. Reduce Motion: still.
struct HeroSprite: View {
    let rows: [String]
    var state: HeroState = .healthy
    var pixel: CGFloat = 5
    var reaction: HeroReaction = .none
    var reactionStart: Date = .distantPast

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private struct Pose {
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rot: Double = 0
        var red: Double = 0
        var glow: Double = 0
    }

    var body: some View {
        idle
            .keyframeAnimator(initialValue: Pose(), trigger: reactionStart) { content, p in
                content
                    .colorMultiply(Color(red: 1, green: 1 - 0.5 * p.red, blue: 1 - 0.5 * p.red))
                    .brightness(0.25 * p.glow)
                    .rotationEffect(.degrees(p.rot))
                    .offset(x: p.x, y: p.y)
            } keyframes: { _ in
                let delay = max(0.001, reactionStart.timeIntervalSinceNow)
                let live = reactionStart.timeIntervalSinceNow > -0.7 && !reduceMotion
                let jump: CGFloat = live && reaction == .cheer ? 1 : 0
                let shake: CGFloat = live && reaction == .hit ? 1 : 0
                let amp = pixel * 1.2 * shake
                KeyframeTrack(\.y) {
                    LinearKeyframe(0, duration: delay)
                    CubicKeyframe(-pixel * 5 * jump, duration: 0.35)
                    CubicKeyframe(0, duration: 0.35)
                }
                KeyframeTrack(\.x) {
                    LinearKeyframe(0, duration: delay)
                    LinearKeyframe(amp, duration: 0.06)
                    LinearKeyframe(-amp, duration: 0.12)
                    LinearKeyframe(amp, duration: 0.12)
                    LinearKeyframe(-amp, duration: 0.12)
                    LinearKeyframe(0, duration: 0.1)
                }
                KeyframeTrack(\.rot) {
                    LinearKeyframe(0, duration: delay)
                    LinearKeyframe(-8 * Double(shake), duration: 0.06)
                    LinearKeyframe(-8 * Double(shake), duration: 0.5)
                    LinearKeyframe(0, duration: 0.14)
                }
                KeyframeTrack(\.red) {
                    LinearKeyframe(0, duration: delay)
                    LinearKeyframe(Double(shake), duration: 0.06)
                    LinearKeyframe(Double(shake), duration: 0.5)
                    LinearKeyframe(0, duration: 0.14)
                }
                KeyframeTrack(\.glow) {
                    LinearKeyframe(0, duration: delay)
                    LinearKeyframe(Double(jump), duration: 0.1)
                    LinearKeyframe(Double(jump), duration: 0.45)
                    LinearKeyframe(0, duration: 0.15)
                }
            }
            .frame(width: pixel * 13, height: pixel * 15)
            .accessibilityHidden(true)
    }

    @ViewBuilder
    private var idle: some View {
        switch state {
        case .ko:
            PixelSprite(rows: rows, pixel: pixel, palette: PixelArt.greyPalette)
                .rotationEffect(.degrees(90))
                .offset(y: pixel * 3)
        case .critical:
            if reduceMotion {
                sprite.rotationEffect(.degrees(-6))
            } else {
                sprite.phaseAnimator([false, true]) { v, up in
                    v.rotationEffect(.degrees(-6))
                        .colorMultiply(up ? Color(red: 1, green: 0.6, blue: 0.6) : .white)
                        .offset(y: up ? 2 : 0)
                } animation: { _ in .easeInOut(duration: 0.3) }
            }
        case .wounded:
            if reduceMotion {
                sprite
            } else {
                sprite.phaseAnimator([false, true]) { v, up in
                    v.rotationEffect(.degrees(up ? 4 : -4))
                        .offset(y: up ? 3 : 0)
                } animation: { _ in .easeInOut(duration: 0.6) }
            }
        case .healthy:
            if reduceMotion {
                sprite
            } else {
                sprite.phaseAnimator([false, true]) { v, up in
                    v.offset(y: up ? -2 : 2)
                } animation: { _ in .easeInOut(duration: 0.9) }
            }
        }
    }

    private var sprite: some View {
        PixelSprite(rows: rows, pixel: pixel, palette: PixelArt.hurtPalette)
    }
}
