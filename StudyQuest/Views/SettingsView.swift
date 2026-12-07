import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var store: PlanStore
    @State private var start: Date = .now
    @State private var loaded = false
    @AppStorage("gameAnimations") private var animations = true

    var body: some View {
        RetroScreen {
            RetroHeader(title: "SETTINGS", color: Theme.neonCyan)

            RetroSection("Plan start (a Monday)", icon: "calendar", color: Theme.neonYellow) {
                DatePicker("", selection: $start, displayedComponents: .date)
                    .labelsHidden()
                    .onChange(of: start) { _, new in if loaded { store.setStartDate(new) } }
                Text("Week \(store.currentWeek) of 26 today.")
                    .font(.caption).foregroundStyle(.white.opacity(0.6))
            }

            RetroSection("Plans", icon: "arrow.triangle.2.circlepath", color: Theme.neonGreen) {
                Text(store.status).font(.caption).foregroundStyle(.white.opacity(0.75))
                Text("Source: github.com/sarweshmaharjan/knowledge/plans")
                    .font(.caption2).foregroundStyle(.white.opacity(0.5))
                RetroPrimaryButton(title: store.isRefreshing ? "Updating…" : "Update plans", color: Theme.neonGreen,
                                   enabled: !store.isRefreshing) {
                    Task { await store.refresh() }
                }
            }

            RetroSection("Game", icon: "gamecontroller.fill", color: Theme.neonPurple) {
                Toggle(isOn: $animations.animation(.snappy)) {
                    Text("PLAY ANIMATIONS").font(.subheadline.weight(.bold))
                }
                .tint(Theme.neonPurple)
                Text("Quest cleared, rank up and missed-quest reactions.")
                    .font(.caption2).foregroundStyle(.white.opacity(0.55))
            }

            RetroSection("Apple Intelligence", icon: "sparkles", color: Theme.neonPink) {
                Text(Scorer.aiAvailable
                     ? "On. Explanations are scored and quizzes are written on-device."
                     : "Off or not ready. Turn on Apple Intelligence in iOS Settings (iOS 26+). The app falls back to simple scoring.")
                    .font(.subheadline).foregroundStyle(.white.opacity(0.85))
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            start = store.startDate
            DispatchQueue.main.async { loaded = true }
        }
    }
}
