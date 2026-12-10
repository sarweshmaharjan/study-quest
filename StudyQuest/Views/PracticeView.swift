import SwiftUI
import SwiftData

/// PRACTICE tab: train your party on what you already cleared. Same look as every tab:
/// header, HUD, then panels. Daily review shows which heroes need training; MIX is a duel
/// between two lines' heroes; the glossary is the armory.
struct PracticeView: View {
    @EnvironmentObject private var store: PlanStore
    @Query private var progress: [TopicProgress]
    @Query private var reviewStates: [ReviewState]
    @AppStorage("mixXP") private var mixXP = 0
    @AppStorage("reviewXP") private var reviewXP = 0
    @State private var reviewing: [ReviewCard]? = nil
    @State private var mixing: MixPair? = nil
    @State private var candidate: MixPair? = nil
    @State private var seen: Set<String> = []

    init() {}

    var body: some View {
        let done = Stats.doneIDs(progress)
        let due = Stats.dueCards(goals: store.goals, progress: progress, reviewStates: reviewStates)
        RetroScreen {
            RetroHeader(title: "PRACTICE", subtitle: "TRAIN YOUR PARTY ON CLEARED QUESTS")

            GameHUD()

            trainingPanel(due: due)

            duelPanel(done: done)

            RetroSection("Armory", icon: "shield.lefthalf.filled", color: Theme.neonPurple) {
                NavigationLink { GlossaryView() } label: {
                    QuestRow(title: "Glossary", subtitle: "\(store.allTerms.count) terms from every quest line", color: Theme.neonPurple) {
                        IconArt("character.book.closed.fill", color: Theme.neonPurple)
                    }
                }
                .buttonStyle(.plain)
                .accessibilityHint("Opens the glossary")
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { if candidate == nil { candidate = Mix.pick(goals: store.goals, done: done, seed: Mix.todaySeed) } }
        .fullScreenCover(item: Binding(
            get: { reviewing.map { ReviewDeck(cards: $0) } },
            set: { reviewing = $0?.cards }
        )) { deck in
            ReviewView(cards: deck.cards)
        }
        .fullScreenCover(item: $mixing, onDismiss: { reroll(done: Stats.doneIDs(progress)) }) { pair in
            MixView(pair: pair)
        }
    }

    // MARK: - Training (daily review)

    /// The heroes whose lines have cards due, each with its count: same sprites as Today's party.
    private func trainingPanel(due: [ReviewCard]) -> some View {
        let byLine = Dictionary(grouping: due, by: { $0.goal.id })
        let lines = store.goals.filter { byLine[$0.id] != nil }
        return RetroSection("Training · daily review", icon: "figure.strengthtraining.traditional", color: Theme.neonCyan) {
            if lines.isEmpty {
                QuestRow(title: "Party fully trained", subtitle: "Nothing due. New cards come with cleared quests.", color: Theme.neonGreen, trailing: "✓") {
                    IconArt("checkmark.seal.fill", color: Theme.neonGreen)
                }
            } else {
                HStack(alignment: .bottom, spacing: 0) {
                    ForEach(lines.prefix(6)) { g in
                        VStack(spacing: 4) {
                            HeroSprite(rows: PixelArt.hero(Campaign.sprite(g)), pixel: 3)
                            Text("\(byLine[g.id]?.count ?? 0)")
                                .font(.caption.weight(.black))
                                .foregroundStyle(Theme.neonCyan)
                            Text(g.short)
                                .font(.system(size: 9, weight: .bold, design: .monospaced))
                                .foregroundStyle(Theme.color(g.color))
                                .lineLimit(1)
                                .minimumScaleFactor(0.5)
                        }
                        .frame(maxWidth: .infinity)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("\(g.title): \(byLine[g.id]?.count ?? 0) cards due")
                    }
                }
                Text("\(due.count) CARDS DUE · ABOUT 5 MINUTES · +XP PER CARD")
                    .font(.caption2.weight(.black))
                    .foregroundStyle(.white.opacity(0.75))
                RetroPrimaryButton(title: "Start training", color: Theme.neonCyan) {
                    Haptics.tap()
                    reviewing = due
                }
                .accessibilityHint("Starts the daily review")
            }
            Text("Spaced repetition: a card returns after 1, 2, 4, 8, 16 and 32 days while you keep getting it right. Review XP so far: \(reviewXP).")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.6))
        }
    }

    // MARK: - Duel (mix)

    private func duelPanel(done: Set<String>) -> some View {
        RetroSection("Duel · mix two lines", icon: "shuffle", color: Theme.neonPink) {
            if let pair = candidate {
                HStack(alignment: .top, spacing: 4) {
                    duelSide(pair.a.goal, pair.a.topic, flip: false)
                    Text("VS")
                        .font(.title3.weight(.black))
                        .foregroundStyle(Theme.neonYellow)
                        .padding(.top, 18)
                        .accessibilityHidden(true)
                    duelSide(pair.b.goal, pair.b.topic, flip: true)
                }
                if !pair.shared.isEmpty {
                    Text("LINKED BY: " + pair.shared.prefix(4).joined(separator: ", ").uppercased())
                        .font(.caption2.weight(.black))
                        .foregroundStyle(Theme.neonYellow)
                }
                HStack(spacing: 10) {
                    Button {
                        Haptics.tap()
                        reroll(done: done)
                    } label: {
                        Image(systemName: "dice.fill")
                            .font(.headline.weight(.black))
                            .frame(width: 48, height: 48)
                            .foregroundStyle(Theme.neonPink)
                            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Theme.neonPink, lineWidth: 2))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Reroll")
                    .accessibilityHint("Picks a different pair of quests")
                    RetroPrimaryButton(title: "Start duel", color: Theme.neonPink) {
                        Haptics.tap()
                        mixing = pair
                    }
                    .accessibilityHint("Starts a mixed practice session")
                }
            } else {
                QuestRow(title: "Duels unlock soon", subtitle: "Clear quests in 2 different lines", color: Theme.neonPink, trailing: "🔒") {
                    IconArt("lock.fill", color: Theme.neonPink)
                }
            }
            Text("Questions switch between two related quests, then you link them in your own words. Mixed practice feels harder and is remembered longer. Mix XP so far: \(mixXP).")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.6))
        }
    }

    private func reroll(done: Set<String>) {
        if let c = candidate { seen.insert(c.id) }
        withAnimation(.snappy) { candidate = Mix.pick(goals: store.goals, done: done, avoiding: seen) }
    }

    private func duelSide(_ goal: GoalPlan, _ topic: Topic, flip: Bool) -> some View {
        VStack(spacing: 4) {
            HeroSprite(rows: PixelArt.hero(Campaign.sprite(goal)), pixel: 3.5)
                .scaleEffect(x: flip ? -1 : 1, y: 1)
            Text(goal.short)
                .font(.caption2.weight(.black))
                .foregroundStyle(Theme.color(goal.color))
            Text(topic.title)
                .font(.caption.weight(.bold))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .lineLimit(3)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}
