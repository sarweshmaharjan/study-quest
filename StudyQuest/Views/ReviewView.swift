import SwiftUI
import SwiftData

/// 5-minute daily review: flip a card, say the answer out loud, grade yourself.
struct ReviewView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @AppStorage("reviewXP") private var reviewXP = 0

    private let cards: [ReviewCard]
    @State private var index = 0
    @State private var flipped = false
    @State private var earned = 0
    @State private var reaction: HeroReaction = .none
    @State private var reactionStart: Date = .distantPast

    init(cards: [ReviewCard]) {
        self.cards = cards
    }

    var body: some View {
        NavigationStack {
            RetroScreen(lazy: false) {
                if index < cards.count {
                    let card = cards[index]
                    let color = Theme.color(card.goal.color)
                    RetroHeader(title: "DAILY REVIEW", subtitle: "CARD \(index + 1) OF \(cards.count) · +\(earned) XP", color: Theme.neonCyan)
                    PixelBar(progress: Double(index) / Double(max(cards.count, 1)), color: Theme.neonCyan)
                    HeroSprite(rows: PixelArt.hero(Campaign.sprite(card.goal)), pixel: 4, reaction: reaction, reactionStart: reactionStart)

                    VStack(alignment: .leading, spacing: 12) {
                        RetroChip(title: card.goal.short, color: color)
                        Text(card.front)
                            .font(.title3.weight(.black))
                            .foregroundStyle(.white)
                        if flipped {
                            Bullets(items: card.back, color: color)
                                .transition(.opacity.combined(with: .move(edge: .bottom)))
                        } else {
                            Text("Say it out loud first. Then flip.")
                                .font(.caption).foregroundStyle(.white.opacity(0.6))
                        }
                    }
                    .panel(color)

                    if flipped {
                        HStack(spacing: 8) {
                            gradeButton("AGAIN", Theme.neonRed, .again)
                            gradeButton("GOOD", Theme.neonGreen, .good)
                            gradeButton("EASY", Theme.neonCyan, .easy)
                        }
                    } else {
                        RetroPrimaryButton(title: "Flip", color: Theme.neonCyan) {
                            Haptics.tap()
                            withAnimation(.snappy) { flipped = true }
                        }
                    }
                } else {
                    RetroHeader(title: "REVIEW DONE", subtitle: "\(cards.count) CARDS · +\(earned) XP", color: Theme.neonGreen)
                    PixelSprite(rows: PixelArt.scroll, pixel: 8)
                    Text("Memory locked in. Same time tomorrow.")
                        .font(.subheadline).foregroundStyle(.white.opacity(0.8))
                    RetroPrimaryButton(title: "Done", color: Theme.neonGreen) { dismiss() }
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }

    private func gradeButton(_ title: String, _ color: Color, _ grade: ReviewGrade) -> some View {
        Button {
            rate(grade)
        } label: {
            Text(title)
                .font(.headline.weight(.black))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .foregroundStyle(Theme.bgBottom)
                .background(color, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func rate(_ grade: ReviewGrade) {
        let card = cards[index]
        let id = card.id
        let existing = try? context.fetch(FetchDescriptor<ReviewState>(predicate: #Predicate { $0.cardID == id })).first
        let state = existing ?? ReviewState(cardID: id)
        if existing == nil { context.insert(state) }
        Review.apply(grade, to: state)
        try? context.save()

        // XP for showing up, never taken away.
        let xp = grade == .again ? 1 : 2
        earned += xp
        reviewXP += xp
        Activity.record()
        if grade == .again {
            Haptics.warning()
            reaction = .hit
        } else {
            Haptics.success()
            reaction = .cheer
        }
        reactionStart = .now
        withAnimation(.snappy) {
            flipped = false
            index += 1
        }
    }
}
