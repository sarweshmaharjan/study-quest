import SwiftUI
import SwiftData

@main
struct StudyQuestApp: App {
    @StateObject private var store = PlanStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .gameFXOverlay()
                .preferredColorScheme(.dark)
                .fontDesign(.monospaced)
                .tint(Theme.neonCyan)
                .task { await store.refresh() }
        }
        .modelContainer(for: [TopicProgress.self, ReviewState.self])
    }
}
