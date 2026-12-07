import SwiftUI
import SwiftData

/// One play-through of a topic: LEARN → TEST → EXPLAIN → BUILD → RESULT.
struct SessionView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @StateObject private var recorder = SpeechRecorder()

    private let goal: GoalPlan
    private let topic: Topic

    @State private var stage: Stage = .learn
    @State private var questions: [QuizQuestion] = []
    @State private var loadingQuiz = false
    @State private var qIndex = 0
    @State private var picked: Int? = nil
    @State private var correct = 0
    @State private var answered = 0
    @State private var result: ExplainResult? = nil
    @State private var scoring = false
    @State private var buildDone = false
    @State private var earnedXP = 0

    enum Stage: Int, CaseIterable {
        case learn, test, explain, build, result
        var label: String { ["LEARN", "TEST", "EXPLAIN", "BUILD", "RESULT"][rawValue] }
    }

    init(goal: GoalPlan, topic: Topic) {
        self.goal = goal
        self.topic = topic
    }

    private var color: Color { Theme.color(goal.color) }

    var body: some View {
        NavigationStack {
            RetroScreen {
                stageBar
                switch stage {
                case .learn: learnStage
                case .test: testStage
                case .explain: explainStage
                case .build: buildStage
                case .result: resultStage
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Quit") { recorder.stop(); dismiss() }
                }
            }
            .animation(.snappy, value: stage)
        }
    }

    // MARK: - Stage bar

    private var stageBar: some View {
        HStack(spacing: 4) {
            ForEach(Stage.allCases, id: \.self) { s in
                Text(s.label)
                    .font(.system(size: 9, weight: .black, design: .monospaced))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                    .foregroundStyle(s == stage ? Theme.bgBottom : (s.rawValue < stage.rawValue ? color : .white.opacity(0.4)))
                    .background(s == stage ? color : Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 6))
            }
        }
    }

    private func go(_ next: Stage) {
        Haptics.tap()
        stage = next
    }

    // MARK: - Learn

    private var learnStage: some View {
        Group {
            RetroHeader(title: topic.title.uppercased(), subtitle: "DEPTH: \(topic.depth.uppercased())", color: color)
            RetroSection("Goal", icon: "target", color: Theme.neonYellow) {
                Text(topic.outcome).font(.body.weight(.semibold)).foregroundStyle(.white)
            }
            RetroSection("Key points", icon: "list.bullet", color: color) {
                Bullets(items: topic.keyPoints, color: color)
            }
            RetroSection("Terms", icon: "character.book.closed", color: Theme.neonPurple) {
                ChipFlow(items: topic.terms)
            }
            if let learn = topic.learn, !learn.isEmpty {
                RetroSection("Read / watch", icon: "book.fill", color: Theme.neonCyan) {
                    LinkList(items: learn)
                }
            }
            RetroPrimaryButton(title: "I'm ready, test me", color: color) {
                go(.test)
                Task { await loadQuiz() }
            }
        }
    }

    // MARK: - Test

    private func loadQuiz() async {
        guard questions.isEmpty else { return }
        loadingQuiz = true
        questions = await Scorer.quiz(for: topic)
        loadingQuiz = false
    }

    private var testStage: some View {
        Group {
            if loadingQuiz {
                RetroSection("Loading", icon: "hourglass", color: color) {
                    Text("Building questions on-device…").foregroundStyle(.white.opacity(0.8))
                    ProgressView().tint(color)
                }
            } else if questions.isEmpty {
                RetroSection("Self-check", icon: "checklist", color: color) {
                    Text("No quiz for this topic on this device. Cover the key points and say each one out loud, then continue.")
                        .font(.subheadline).foregroundStyle(.white.opacity(0.85))
                }
                RetroPrimaryButton(title: "Continue to explain", color: color) { go(.explain) }
            } else if qIndex < questions.count {
                questionCard(questions[qIndex])
            } else {
                RetroSection("Quiz done", icon: "checkmark.seal.fill", color: Theme.score(answered > 0 ? correct * 10 / answered : 0)) {
                    Text("\(correct) / \(answered) correct").font(.title2.weight(.black)).foregroundStyle(.white)
                }
                RetroPrimaryButton(title: "Explain it out loud", color: color) { go(.explain) }
            }
        }
    }

    private func questionCard(_ q: QuizQuestion) -> some View {
        VStack(spacing: 12) {
            RetroSection("Question \(qIndex + 1) of \(questions.count)", icon: "questionmark.circle.fill", color: color) {
                Text(q.q).font(.body.weight(.semibold)).foregroundStyle(.white)
            }
            ForEach(Array(q.choices.enumerated()), id: \.offset) { i, choice in
                Button {
                    guard picked == nil else { return }
                    picked = i
                    answered += 1
                    if i == q.answer { correct += 1; Haptics.success() } else { Haptics.warning() }
                } label: {
                    Text(choice)
                        .font(.subheadline.weight(.bold))
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .foregroundStyle(.white)
                        .panel(choiceColor(i, q))
                }
                .buttonStyle(.plain)
            }
            if let p = picked {
                RetroSection(p == q.answer ? "Correct" : "Not quite", icon: p == q.answer ? "checkmark" : "xmark",
                             color: p == q.answer ? Theme.neonGreen : Theme.neonRed) {
                    Text(q.why).font(.subheadline).foregroundStyle(.white.opacity(0.9))
                }
                RetroPrimaryButton(title: qIndex + 1 < questions.count ? "Next question" : "See score", color: color) {
                    picked = nil
                    qIndex += 1
                }
            }
        }
    }

    private func choiceColor(_ i: Int, _ q: QuizQuestion) -> Color {
        guard let p = picked else { return .white.opacity(0.35) }
        if i == q.answer { return Theme.neonGreen }
        if i == p { return Theme.neonRed }
        return .white.opacity(0.2)
    }

    // MARK: - Explain

    private var explainStage: some View {
        Group {
            RetroSection("60-second explain", icon: "waveform", color: Theme.neonGreen) {
                Text(topic.prompt).font(.body.weight(.semibold)).foregroundStyle(.white)
                Text("Point first. Use the terms. Stay on this one topic.")
                    .font(.caption).foregroundStyle(.white.opacity(0.6))
            }

            Button {
                Haptics.tap()
                recorder.toggle()
            } label: {
                VStack(spacing: 6) {
                    Image(systemName: recorder.isRecording ? "stop.circle.fill" : "mic.circle.fill")
                        .font(.system(size: 64))
                    Text(recorder.isRecording ? "RECORDING · \(recorder.seconds)s" : "TAP TO SPEAK")
                        .font(.caption.weight(.black))
                }
                .foregroundStyle(recorder.isRecording ? Theme.neonRed : Theme.neonGreen)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
            }
            .buttonStyle(.plain)

            if let err = recorder.error {
                Text(err).font(.caption.weight(.bold)).foregroundStyle(Theme.neonOrange)
            }

            RetroSection("Transcript (edit or type)", icon: "text.alignleft", color: Theme.neonCyan) {
                TextEditor(text: $recorder.transcript)
                    .scrollContentBackground(.hidden)
                    .frame(minHeight: 140)
                    .neonField()
            }

            if let r = result {
                scorePanel(r)
                RetroPrimaryButton(title: "Next: build", color: color) { go(.build) }
            } else {
                RetroPrimaryButton(title: scoring ? "Scoring…" : "Score me", color: Theme.neonGreen,
                                   enabled: !scoring && recorder.transcript.split(separator: " ").count >= 5) {
                    recorder.stop()
                    scoring = true
                    Task {
                        let r = await Scorer.score(topic: topic, transcript: recorder.transcript)
                        result = r
                        scoring = false
                        if r.total >= 7 { Haptics.success() } else { Haptics.warning() }
                    }
                }
                Text(Scorer.aiAvailable ? "Scored on-device with Apple Intelligence." : "Scored with simple matching (Apple Intelligence not available).")
                    .font(.caption2).foregroundStyle(.white.opacity(0.45))
            }
        }
    }

    private func scorePanel(_ r: ExplainResult) -> some View {
        RetroSection("Score \(r.total)/10", icon: "gauge.with.dots.needle.67percent", color: Theme.score(r.total)) {
            HStack {
                meter("CLARITY", r.clarity)
                meter("PRECISION", r.precision)
                meter("FOCUS", r.focus)
            }
            Text("TIP: " + r.tip).font(.subheadline.weight(.bold)).foregroundStyle(Theme.neonYellow)
            let missed = topic.keyPoints.filter { !r.covered.contains($0) }
            if !missed.isEmpty {
                Text("MISSED POINTS").font(.caption2.weight(.black)).foregroundStyle(Theme.neonRed)
                Bullets(items: missed, color: Theme.neonRed)
            }
            ChipFlow(items: topic.terms, highlighted: Set(r.usedTerms))
        }
    }

    private func meter(_ label: String, _ v: Int) -> some View {
        VStack(spacing: 4) {
            Text("\(v)").font(.title2.weight(.black)).foregroundStyle(Theme.score(v))
            Text(label).font(.system(size: 9, weight: .black, design: .monospaced)).foregroundStyle(.white.opacity(0.6))
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Build

    private var buildStage: some View {
        Group {
            RetroSection("Zero-budget practical", icon: "hammer.fill", color: Theme.neonOrange) {
                Text(topic.build).font(.body).foregroundStyle(.white)
                Text("Cloud labs: set a $1 budget alarm first and delete everything after.")
                    .font(.caption).foregroundStyle(.white.opacity(0.6))
            }
            RetroPrimaryButton(title: "Built it", color: Theme.neonOrange) {
                buildDone = true
                finish()
            }
            Button {
                buildDone = false
                finish()
            } label: {
                Text("SKIP FOR NOW").font(.caption.weight(.black)).foregroundStyle(.white.opacity(0.6))
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Result

    private func finish() {
        let score = result?.total ?? 0
        earnedXP = XP.award(quizCorrect: correct, explainScore: score, buildDone: buildDone)
        let id = topic.id
        let existing = try? context.fetch(FetchDescriptor<TopicProgress>(predicate: #Predicate { $0.topicID == id })).first
        let p = existing ?? TopicProgress(topicID: topic.id, goalID: goal.id)
        if existing == nil { context.insert(p) }
        p.attempts += 1
        // Keep the best run; never lower XP.
        if earnedXP >= p.xp {
            p.xp = earnedXP
            p.quizCorrect = correct
            p.quizTotal = answered
            if let r = result {
                p.clarity = r.clarity
                p.precision = r.precision
                p.focus = r.focus
                p.explainScore = r.total
                p.tip = r.tip
                p.usedTerms = r.usedTerms
                p.transcript = recorder.transcript
            }
        }
        p.buildDone = p.buildDone || buildDone
        if p.completedAt == nil { p.completedAt = .now }
        try? context.save()
        Haptics.success()
        go(.result)
    }

    private var resultStage: some View {
        Group {
            RetroHeader(title: "QUEST CLEARED", subtitle: topic.title.uppercased(), color: Theme.neonGreen)
            RetroSection("Loot", icon: "star.fill", color: Theme.neonYellow) {
                Text("+\(earnedXP) XP").font(.largeTitle.weight(.black)).foregroundStyle(Theme.neonYellow)
                Text("Quiz \(correct)/\(answered) · Explain \(result?.total ?? 0)/10 · Build \(buildDone ? "✓" : "later")")
                    .font(.caption.weight(.bold)).foregroundStyle(.white.opacity(0.75))
            }
            RetroPrimaryButton(title: "Finish", color: Theme.neonGreen) { dismiss() }
        }
    }
}
