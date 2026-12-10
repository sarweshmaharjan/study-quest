import SwiftUI
import SwiftData
import UIKit

/// Four tabs, one thumb away: TODAY (play), QUESTS (every line + table of contents),
/// PRACTICE (review, mix, glossary), ME (rank, stats, settings). Each tab keeps its own navigation stack.
struct RootView: View {
    @Query private var progress: [TopicProgress]
    @Query private var reviewStates: [ReviewState]
    @EnvironmentObject private var store: PlanStore
    @Environment(\.modelContext) private var context
    @AppStorage("transcriptsCleared_v1") private var transcriptsCleared = false
    @SceneStorage("tab") private var tab = Tab.today

    enum Tab: String { case today, quests, practice, me }

    init() {
        // Retro tab bar: dark panel, neon selected item, monospaced labels.
        let a = UITabBarAppearance()
        a.configureWithOpaqueBackground()
        a.backgroundColor = UIColor(Theme.bgBottom)
        let font = UIFont.monospacedSystemFont(ofSize: 10, weight: .black)
        for item in [a.stackedLayoutAppearance, a.inlineLayoutAppearance, a.compactInlineLayoutAppearance] {
            item.normal.iconColor = UIColor.white.withAlphaComponent(0.5)
            item.normal.titleTextAttributes = [.foregroundColor: UIColor.white.withAlphaComponent(0.5), .font: font]
            item.selected.iconColor = UIColor(Theme.neonCyan)
            item.selected.titleTextAttributes = [.foregroundColor: UIColor(Theme.neonCyan), .font: font]
        }
        UITabBar.appearance().standardAppearance = a
        UITabBar.appearance().scrollEdgeAppearance = a
    }

    var body: some View {
        let due = Stats.dueCards(goals: store.goals, progress: progress, reviewStates: reviewStates).count
        // Refresh the rank-sprite cache before any tab draws a hero.
        let _ = Campaign.refresh(goals: store.goals, progress: progress)
        TabView(selection: $tab) {
            HomeView()
                .tabItem { Label("Today", systemImage: "gamecontroller.fill") }
                .tag(Tab.today)
            NavigationStack { QuestLinesView() }
                .tabItem { Label("Quests", systemImage: "map.fill") }
                .tag(Tab.quests)
            NavigationStack { PracticeView() }
                .tabItem { Label("Practice", systemImage: "rectangle.stack.fill") }
                .badge(due)
                .tag(Tab.practice)
            NavigationStack { MeView() }
                .tabItem { Label("Me", systemImage: "person.crop.circle.fill") }
                .tag(Tab.me)
        }
        .onChange(of: tab) { _, _ in Haptics.tap() }
        .task { clearOldTranscripts() }
    }

    /// Earlier versions saved the full text of every spoken explanation. Nothing shows it, and it can hold
    /// anything you said, so it is cleared once. Scores, tips and used terms stay.
    private func clearOldTranscripts() {
        guard !transcriptsCleared else { return }
        for p in progress where !p.transcript.isEmpty { p.transcript = "" }
        try? context.save()
        transcriptsCleared = true
    }
}
