import SwiftUI
import UIKit

// Same arcade look as Coin Quest: neon on dark, monospaced, UPPERCASE labels.
// See CLAUDE.md for the rules.

enum Theme {
    static let bgTop = Color(red: 0.11, green: 0.07, blue: 0.26)
    static let bgBottom = Color(red: 0.03, green: 0.02, blue: 0.08)
    static let panel = Color(red: 0.12, green: 0.09, blue: 0.26)

    static let neonCyan = Color(red: 0.18, green: 0.93, blue: 1.0)
    static let neonPink = Color(red: 1.0, green: 0.27, blue: 0.68)
    static let neonYellow = Color(red: 1.0, green: 0.82, blue: 0.18)
    static let neonGreen = Color(red: 0.32, green: 1.0, blue: 0.52)
    static let neonPurple = Color(red: 0.63, green: 0.42, blue: 1.0)
    static let neonOrange = Color(red: 1.0, green: 0.58, blue: 0.18)
    static let neonRed = Color(red: 1.0, green: 0.30, blue: 0.33)
    static let neonBlue = Color(red: 0.35, green: 0.55, blue: 1.0)
    static let neonLime = Color(red: 0.75, green: 1.0, blue: 0.25)

    static let background = LinearGradient(colors: [bgTop, bgBottom], startPoint: .top, endPoint: .bottom)

    /// Plan files name colours as strings ("neonPink").
    static func color(_ name: String) -> Color {
        switch name {
        case "neonPink": return neonPink
        case "neonYellow": return neonYellow
        case "neonGreen": return neonGreen
        case "neonPurple": return neonPurple
        case "neonOrange": return neonOrange
        case "neonRed": return neonRed
        case "neonBlue": return neonBlue
        case "neonLime": return neonLime
        default: return neonCyan
        }
    }

    static func score(_ v: Int) -> Color {
        if v >= 8 { return neonGreen }
        if v >= 5 { return neonYellow }
        return neonRed
    }

    static func depth(_ d: String) -> Color {
        switch d {
        case "deep": return neonPink
        case "intro": return neonCyan
        default: return neonPurple
        }
    }
}

enum Haptics {
    static func tap() { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
    static func success() { UINotificationFeedbackGenerator().notificationOccurred(.success) }
    static func warning() { UINotificationFeedbackGenerator().notificationOccurred(.warning) }
}

struct RetroScreen<Content: View>: View {
    private let lazy: Bool
    private let content: Content

    /// lazy (default): panels below the fold are not built or animated until they scroll into view.
    /// Use lazy: false on screens with text input, so a focused field is never torn down.
    init(lazy: Bool = true, @ViewBuilder content: () -> Content) {
        self.lazy = lazy
        self.content = content()
    }

    var body: some View {
        ScrollView {
            Group {
                if lazy {
                    LazyVStack(spacing: 16) { content }
                } else {
                    VStack(spacing: 16) { content }
                }
            }
                .padding()
                .padding(.bottom, 24)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Theme.background.ignoresSafeArea())
    }
}

struct RetroHeader: View {
    let title: String
    var subtitle: String = ""
    var color: Color = Theme.neonYellow

    var body: some View {
        VStack(spacing: 6) {
            Text(title)
                .font(.system(size: 28, weight: .black, design: .monospaced))
                .foregroundStyle(color)
                .shadow(color: color.opacity(0.6), radius: 10)
                .multilineTextAlignment(.center)
            if !subtitle.isEmpty {
                Text(subtitle)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.white.opacity(0.7))
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 4)
    }
}

struct SectionHeader: View {
    let title: String
    let icon: String
    var color: Color = Theme.neonCyan

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
            Text(title.uppercased())
        }
        .font(.caption.weight(.black))
        .foregroundStyle(color)
    }
}

extension View {
    func panel(_ color: Color = Theme.neonCyan) -> some View {
        self
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .background(Theme.panel.opacity(0.85), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(color.opacity(0.45), lineWidth: 1.2)
            )
    }

    func neonField(_ color: Color = Theme.neonCyan) -> some View {
        self
            .padding(.horizontal, 12)
            .padding(.vertical, 11)
            .background(Color.black.opacity(0.35), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(color.opacity(0.45), lineWidth: 1.2)
            )
    }
}

struct RetroSection<Content: View>: View {
    private let title: String
    private let icon: String
    private let color: Color
    private let content: Content

    init(_ title: String, icon: String, color: Color = Theme.neonCyan, @ViewBuilder content: () -> Content) {
        self.title = title
        self.icon = icon
        self.color = color
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: title, icon: icon, color: color)
            content
        }
        .panel(color)
    }
}

struct RetroPrimaryButton: View {
    let title: String
    var color: Color = Theme.neonGreen
    var enabled: Bool = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text("▶ \(title.uppercased())")
                .font(.headline.weight(.black))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .foregroundStyle(Theme.bgBottom)
                .background(enabled ? color : color.opacity(0.4), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                // Hard arcade-button base instead of a blurred shadow (blur re-renders while scrolling).
                .background(color.opacity(enabled ? 0.35 : 0.15), in: RoundedRectangle(cornerRadius: 12, style: .continuous).offset(y: 4))
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .padding(.top, 4)
    }
}

struct RetroChip: View {
    let title: String
    var icon: String = ""
    var color: Color = Theme.neonCyan
    var filled: Bool = false

    var body: some View {
        HStack(spacing: 4) {
            if !icon.isEmpty { Image(systemName: icon) }
            Text(title.uppercased())
        }
        .font(.caption2.weight(.black))
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .foregroundStyle(filled ? Theme.bgBottom : color)
        .background(filled ? color : color.opacity(0.12), in: Capsule())
        .overlay(Capsule().strokeBorder(color.opacity(0.6), lineWidth: 1))
    }
}

struct PixelBar: View {
    let progress: Double
    var color: Color = Theme.neonGreen
    var segments: Int = 20
    var height: CGFloat = 12

    var body: some View {
        let filled = Int((min(max(progress, 0), 1) * Double(segments)).rounded(.up))
        // One Canvas instead of a view per segment.
        Canvas { ctx, size in
            let gap: CGFloat = 2
            let w = (size.width - gap * CGFloat(segments - 1)) / CGFloat(max(segments, 1))
            for i in 0..<segments {
                let r = CGRect(x: CGFloat(i) * (w + gap), y: 0, width: w, height: size.height)
                ctx.fill(Path(r), with: .color(i < filled ? color : Color.white.opacity(0.08)))
            }
        }
        .frame(height: height)
        .padding(3)
        .overlay(Rectangle().strokeBorder(Color.white.opacity(0.25), lineWidth: 1))
        .accessibilityElement()
        .accessibilityLabel("Progress")
        .accessibilityValue("\(Int((min(max(progress, 0), 1) * 100).rounded())) percent")
    }
}

/// Collapsible panel: tap the header to open or close. Used for long reference sections
/// so the screen opens on what you act on.
struct RetroDisclosure<Content: View>: View {
    private let title: String
    private let icon: String
    private let color: Color
    private let content: Content
    @State private var open: Bool

    init(_ title: String, icon: String, color: Color = Theme.neonCyan, open: Bool = false, @ViewBuilder content: () -> Content) {
        self.title = title
        self.icon = icon
        self.color = color
        self._open = State(initialValue: open)
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button {
                Haptics.tap()
                withAnimation(.snappy) { open.toggle() }
            } label: {
                HStack {
                    SectionHeader(title: title, icon: icon, color: color)
                    Spacer()
                    Image(systemName: "chevron.down")
                        .font(.caption.weight(.black))
                        .foregroundStyle(color)
                        .rotationEffect(.degrees(open ? 0 : -90))
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(title)
            .accessibilityValue(open ? "expanded" : "collapsed")
            .accessibilityHint("Double tap to \(open ? "collapse" : "expand")")
            if open { content }
        }
        .panel(color)
    }
}

/// Bullet list in body text.
struct Bullets: View {
    let items: [String]
    var color: Color = Theme.neonCyan

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(items, id: \.self) { item in
                HStack(alignment: .top, spacing: 8) {
                    Text("▸").foregroundStyle(color)
                    Text(item).font(.subheadline).foregroundStyle(.white.opacity(0.9))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}

/// Wrapping row of chips (terms).
struct ChipFlow: View {
    let items: [String]
    var color: Color = Theme.neonPurple
    var highlighted: Set<String> = []

    var body: some View {
        FlowLayout(spacing: 6) {
            ForEach(items, id: \.self) { item in
                RetroChip(title: item, color: color, filled: highlighted.contains(item))
            }
        }
    }
}

struct FlowLayout: Layout {
    var spacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? 320
        var x: CGFloat = 0, y: CGFloat = 0, rowH: CGFloat = 0
        for s in subviews {
            let size = s.sizeThatFits(.unspecified)
            if x + size.width > width, x > 0 { x = 0; y += rowH + spacing; rowH = 0 }
            x += size.width + spacing
            rowH = max(rowH, size.height)
        }
        return CGSize(width: width, height: y + rowH)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, rowH: CGFloat = 0
        for s in subviews {
            let size = s.sizeThatFits(.unspecified)
            if x + size.width > bounds.maxX, x > bounds.minX { x = bounds.minX; y += rowH + spacing; rowH = 0 }
            s.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowH = max(rowH, size.height)
        }
    }
}
