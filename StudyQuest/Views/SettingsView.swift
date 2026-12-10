import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var store: PlanStore
    @State private var start: Date = .now
    @State private var loaded = false
    @AppStorage("gameAnimations") private var animations = true
    @AppStorage(Reminders.enabledKey) private var remindersOn = false
    @AppStorage(Reminders.hourKey) private var reminderHour = 19
    @AppStorage(Reminders.minuteKey) private var reminderMinute = 0
    @State private var permissionDenied = false
    @AppStorage(SpeechRecorder.allowServerSpeechKey) private var allowServerSpeech = false

    init() {}

    private var reminderTime: Binding<Date> {
        Binding(
            get: { Calendar.current.date(from: DateComponents(hour: reminderHour, minute: reminderMinute)) ?? .now },
            set: { d in
                let c = Calendar.current.dateComponents([.hour, .minute], from: d)
                reminderHour = c.hour ?? 19
                reminderMinute = c.minute ?? 0
            })
    }

    var body: some View {
        RetroScreen(lazy: false) {
            RetroHeader(title: "SETTINGS", color: Theme.neonCyan)

            RetroSection("Plan start (a Monday)", icon: "calendar", color: Theme.neonYellow) {
                DatePicker("", selection: $start, displayedComponents: .date)
                    .labelsHidden()
                    .onChange(of: start) { _, new in if loaded { store.setStartDate(new) } }
                Text("Week \(store.currentWeek) of 26 today.")
                    .font(.caption).foregroundStyle(.white.opacity(0.6))
            }

            RetroSection("Daily reminder", icon: "bell.fill", color: Theme.neonOrange) {
                Toggle(isOn: $remindersOn) {
                    Text("REMIND ME").font(.subheadline.weight(.bold))
                }
                .tint(Theme.neonOrange)
                .onChange(of: remindersOn) { _, on in
                    guard on else { Reminders.cancelAll(); return }
                    Task {
                        let ok = await Reminders.requestPermission()
                        if ok {
                            permissionDenied = false
                            // Schedule now that iOS allows it (Home owns the quest list).
                            NotificationCenter.default.post(name: Reminders.changed, object: nil)
                        } else {
                            remindersOn = false
                            permissionDenied = true
                        }
                    }
                }
                if remindersOn {
                    DatePicker("Time", selection: reminderTime, displayedComponents: .hourAndMinute)
                        .font(.subheadline.weight(.bold))
                        .tint(Theme.neonOrange)
                }
                Text(permissionDenied
                     ? "Notifications are off for Study Quest. Turn them on in iOS Settings, then try again."
                     : "One nudge a day with that day's quest. Skipped once you have studied.")
                    .font(.caption2).foregroundStyle(.white.opacity(0.6))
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

            RetroSection("Privacy", icon: "lock.shield.fill", color: Theme.neonGreen) {
                Toggle(isOn: $allowServerSpeech) {
                    Text("ALLOW APPLE SERVER SPEECH").font(.subheadline.weight(.bold))
                }
                .tint(Theme.neonGreen)
                Text(allowServerSpeech
                     ? "On iPhones that cannot transcribe on-device, your recording goes to Apple to become text. Never say client, patient or work details out loud here."
                     : "Speech becomes text on this iPhone only. If it cannot do that on-device, type your answer instead.")
                    .font(.caption2).foregroundStyle(.white.opacity(0.6))
                Text("Stays on this iPhone: your progress, scores and review cards. Not saved: recordings and the text of your explanations. Downloaded: only the public study plans from GitHub. No accounts, no analytics.")
                    .font(.caption2).foregroundStyle(.white.opacity(0.6))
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
