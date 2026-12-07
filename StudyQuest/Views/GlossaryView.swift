import SwiftUI
import SwiftData

/// Every term from every plan. Terms you have used correctly in an explanation light up.
struct GlossaryView: View {
    @EnvironmentObject private var store: PlanStore
    @Query private var progress: [TopicProgress]
    @State private var search = ""

    private var used: Set<String> {
        Set(progress.flatMap { $0.usedTerms.map { $0.lowercased() } })
    }

    var body: some View {
        let all = store.allTerms
        let filtered = search.isEmpty ? all : all.filter { $0.term.localizedCaseInsensitiveContains(search) }
        let usedSet = used
        RetroScreen {
            RetroHeader(title: "GLOSSARY", subtitle: "\(usedSet.count) / \(all.count) TERMS USED IN YOUR EXPLANATIONS", color: Theme.neonPurple)
            TextField("Search terms", text: $search)
                .textInputAutocapitalization(.never)
                .neonField(Theme.neonPurple)
            ForEach(filtered) { item in
                let isUsed = usedSet.contains(item.term.lowercased())
                NavigationLink {
                    TopicView(goal: item.goal, topic: item.topic)
                } label: {
                    HStack {
                        Text(isUsed ? "✓" : "·").foregroundStyle(isUsed ? Theme.neonGreen : .white.opacity(0.4))
                        Text(item.term).font(.subheadline.weight(.bold)).foregroundStyle(.white)
                        Spacer()
                        RetroChip(title: item.goal.short, color: Theme.color(item.goal.color))
                    }
                    .panel(isUsed ? Theme.neonGreen : Theme.neonPurple)
                }
                .buttonStyle(.plain)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
    }
}
