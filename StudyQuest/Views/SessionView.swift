import SwiftUI
import SwiftData

/// One play-through of a topic in three 15-minute rounds with a short break between them:
/// ROUND 1 = EXPLANATION + LEARN, ROUND 2 = TEST + EXPLAIN, ROUND 3 = BUILD. Stopping after any round saves
/// the place and the XP earned so far; the next START resumes at the next round.
struct SessionView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @EnvironmentObject private var store: PlanStore
    @StateObject private var recorder = SpeechRecorder()

    private let goal: GoalPlan
    private let topic: Topic
    private let startAt: Stage?

    @State private var stage: Stage = .explanation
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
    @State private var gainedXP = 0
    @State private var pendingEvents: [GameFX.Event] = []
    @State private var reaction: HeroReaction = .none
    @State private var reactionStart: Date = .distantPast
    @State private var heroLine = "LET'S GO!"
    @State private var roundStart: Date = .now
    @State private var restStart: Date = .now
    @State private var restAfter = 0
    @State private var runStartXP = 0
    @State private var wasDoneAtStart = false
    @State private var loadedProgress = false

    static let roundMinutes = 15
    static let breakMinutes = 3

    enum Stage: Int, CaseIterable {
        case explanation, learn, test, explain, build, rest, result

        /// Which 15-minute round this stage belongs to.
        var round: Int {
            switch self {
            case .explanation, .learn: return 1
            case .test, .explain: return 2
            case .build, .rest, .result: return 3
            }
        }

        /// Quest words: plan the attack, research, drill the plan, brief the troops, attack and capture.
        var name: String {
            switch self {
            case .explanation: return "PLAN"
            case .learn: return "RESEARCH"
            case .test: return "DRILL"
            case .explain: return "BRIEF"
            case .build: return "ATTACK"
            case .rest: return "REST"
            case .result: return "CAPTURED"
            }
        }

        var hint: String {
            switch self {
            case .explanation: return "Plan the attack: how it works and where it breaks."
            case .learn: return "Research the target: key points, terms and sources."
            case .test: return "Drill the plan before the battle."
            case .explain: return "Brief your troops: explain it out loud."
            case .build: return "Attack: build it for real and capture the quest."
            case .rest, .result: return ""
            }
        }

        var icon: String {
            switch self {
            case .explanation: return "map.fill"
            case .learn: return "binoculars.fill"
            case .test: return "target"
            case .explain: return "megaphone.fill"
            case .build: return "flag.fill"
            case .rest: return "cup.and.saucer.fill"
            case .result: return "crown.fill"
            }
        }

        /// Stages you can restart from.
        static let playable: [Stage] = [.explanation, .learn, .test, .explain, .build]
    }

    /// `startAt` restarts the quest at a chosen stage (testing, or redoing a part). XP and best scores are kept.
    init(goal: GoalPlan, topic: Topic, startAt: Stage? = nil) {
        self.goal = goal
        self.topic = topic
        self.startAt = startAt
    }

    private var color: Color { Theme.color(goal.color) }

    var body: some View {
        NavigationStack {
            RetroScreen(lazy: false) {
                if stage != .result && stage != .rest { roundBar }
                heroBar
                if !stage.hint.isEmpty { stageBanner }
                switch stage {
                case .explanation:
                    ExplainView(topic: topic, color: color) {
                        go(.learn)
                        react(.cheer, "NOW THE DETAILS.")
                    }
                case .learn: learnStage
                case .test: testStage
                case .explain: explainStage
                case .build: buildStage
                case .rest: restStage
                case .result: resultStage
                }
            }
            .onAppear(perform: loadProgress)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Quit") { recorder.stop(); savePartial(); dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    // Jump to any stage from inside the session (same choice as on the quest page and Today).
                    Menu {
                        ForEach(Stage.playable, id: \.self) { st in
                            Button { jump(to: st) } label: {
                                Label(st.name, systemImage: st == stage ? "checkmark" : st.icon)
                            }
                        }
                    } label: {
                        Label("STAGE", systemImage: "arrow.counterclockwise")
                            .font(.subheadline.weight(.black))
                    }
                    .accessibilityLabel("Jump to stage")
                    .accessibilityHint("Restart this quest at any stage. XP is kept.")
                }
            }
            .animation(.snappy, value: stage)
        }
    }

    // MARK: - Stage bar

    private var roundBar: some View {
        VStack(spacing: 6) {
            HStack(spacing: 4) {
                ForEach(1...3, id: \.self) { r in
                    let label = ["PLAN + RESEARCH", "DRILL + BRIEF", "ATTACK"][r - 1]
                    Text("R\(r) \(label)")
                        .font(.system(size: 9, weight: .black, design: .monospaced))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                        .foregroundStyle(r == stage.round ? Theme.bgBottom : (r < stage.round ? color : .white.opacity(0.4)))
                        .background(r == stage.round ? color : Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 6))
                }
            }
            TimelineView(.periodic(from: .now, by: 1)) { tl in
                let left = Self.roundMinutes * 60 - Int(tl.date.timeIntervalSince(roundStart))
                HStack {
                    Image(systemName: "timer")
                    if left > 0 {
                        Text(String(format: "ROUND %d OF 3 · %02d:%02d LEFT", stage.round, left / 60, left % 60))
                    } else {
                        Text("TIME! WRAP UP THIS ROUND")
                            .opacity(Int(tl.date.timeIntervalSinceReferenceDate) % 2 == 0 ? 1 : 0.4)
                    }
                    Spacer()
                }
                .font(.caption2.weight(.black))
                .foregroundStyle(left > 0 ? .white.opacity(0.7) : Theme.neonYellow)
            }
        }
    }

    private var heroBar: some View {
        HStack(spacing: 12) {
            HeroSprite(rows: PixelArt.hero(Campaign.sprite(goal)), pixel: 4, reaction: reaction, reactionStart: reactionStart)
            VStack(alignment: .leading, spacing: 4) {
                Text(Campaign.rankName(goal))
                    .font(.caption2.weight(.black))
                    .foregroundStyle(color)
                Text(heroLine)
                    .font(.subheadline.weight(.black))
                    .foregroundStyle(reaction == .hit ? Theme.neonRed : .white)
                    .lineLimit(2)
            }
            Spacer()
        }
        .padding(.horizontal, 4)
    }

    private var stageBanner: some View {
        HStack(spacing: 10) {
            Image(systemName: stage.icon)
                .font(.headline.weight(.black))
                .foregroundStyle(color)
            VStack(alignment: .leading, spacing: 2) {
                Text(stage.name)
                    .font(.subheadline.weight(.black))
                    .foregroundStyle(color)
                Text(stage.hint)
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.75))
            }
            Spacer()
        }
        .padding(10)
        .background(color.opacity(0.1), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    private func react(_ r: HeroReaction, _ line: String) {
        reaction = r
        reactionStart = .now
        heroLine = line
    }

    /// Jump to a stage mid-session. Only the place changes; XP and best scores stay.
    private func jump(to s: Stage) {
        Haptics.tap()
        let id = topic.id
        if let p = try? context.fetch(FetchDescriptor<TopicProgress>(predicate: #Predicate { $0.topicID == id })).first, !p.isDone {
            p.roundsDone = s.round - 1
            try? context.save()
        }
        picked = nil
        qIndex = 0
        roundStart = .now
        stage = s
        heroLine = "JUMPED TO \(s.name)."
        if (s == .test || s == .explain) && questions.isEmpty { Task { await loadQuiz() } }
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
            RetroPrimaryButton(title: "Round 1 done", color: color) {
                completeRound(1)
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
                    if i == q.answer {
                        correct += 1
                        Haptics.success()
                        react(.cheer, ["NICE HIT! +5 XP", "CRITICAL HIT!", "BULLSEYE!"][correct % 3])
                    } else {
                        Haptics.warning()
                        react(.hit, "OUCH! READ THE WHY.")
                    }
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
                RetroPrimaryButton(title: "Round 2 done", color: color) { completeRound(2) }
                Button {
                    result = nil
                    recorder.transcript = ""
                    react(.none, "AGAIN! POINT FIRST.")
                } label: {
                    Text("↻ RETRY EXPLANATION").font(.caption.weight(.black)).foregroundStyle(Theme.neonCyan)
                }
                .buttonStyle(.plain)
            } else {
                RetroPrimaryButton(title: scoring ? "Scoring…" : "Score me", color: Theme.neonGreen,
                                   enabled: !scoring && recorder.transcript.split(separator: " ").count >= 5) {
                    recorder.stop()
                    scoring = true
                    Task {
                        let r = await Scorer.score(topic: topic, transcript: recorder.transcript)
                        result = r
                        scoring = false
                        if r.total >= 7 {
                            Haptics.success()
                            react(.cheer, r.total >= 9 ? "LEGENDARY EXPLAIN!" : "STRONG EXPLAIN!")
                        } else {
                            Haptics.warning()
                            react(.hit, r.total >= 5 ? "ALMOST. FIX THE TIP AND RETRY." : "TOO WEAK. TRY AGAIN!")
                        }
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
            RetroPrimaryButton(title: "Attack done: built it", color: Theme.neonOrange) {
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
        Activity.record()
        let id = topic.id
        let p = progressRecord(id)
        // A resumed run keeps the quiz and explain scores saved by earlier rounds.
        let score = max(result?.total ?? 0, wasDoneAtStart ? 0 : p.explainScore)
        let quizBest = max(correct, wasDoneAtStart ? 0 : p.quizCorrect)
        earnedXP = XP.award(quizCorrect: quizBest, explainScore: score, buildDone: buildDone)
        let wasDone = wasDoneAtStart
        p.attempts += 1
        p.roundsDone = 3
        // Keep the best run; never lower XP.
        if earnedXP >= p.xp {
            p.xp = earnedXP
            if answered > 0 {
                p.quizCorrect = correct
                p.quizTotal = answered
            }
            if let r = result {
                p.clarity = r.clarity
                p.precision = r.precision
                p.focus = r.focus
                p.explainScore = r.total
                p.tip = r.tip
                p.usedTerms = r.usedTerms
            }
        }
        p.buildDone = p.buildDone || buildDone
        if p.completedAt == nil { p.completedAt = .now }
        try? context.save()
        gainedXP = max(0, p.xp - runStartXP)

        // Queue the celebration for when the session closes.
        let all = (try? context.fetch(FetchDescriptor<TopicProgress>())) ?? []
        let xpAfter = Stats.totalXP(progress: all, reviewXP: UserDefaults.standard.integer(forKey: "reviewXP"),
                                    mixXP: UserDefaults.standard.integer(forKey: "mixXP"), goals: store.goals)
        let xpBefore = xpAfter - gainedXP
        let perfect = (p.quizTotal > 0 && p.quizCorrect == p.quizTotal) && score >= 9
        var events: [GameFX.Event] = [.cleared(hero: Campaign.sprite(goal), title: topic.title, xp: gainedXP, perfect: perfect)]
        let rankBefore = XP.rank(for: xpBefore).name
        let rankAfter = XP.rank(for: xpAfter).name
        if rankAfter != rankBefore { events.append(.rankUp(name: rankAfter)) }
        if !wasDone {
            // Campaign: promotion and castle capture from this clear.
            let doneNow = Set(all.filter(\.isDone).map(\.topicID))
            let topics = goal.allTopics
            let after = topics.filter { doneNow.contains($0.id) }.count
            let (rb, _, _) = Campaign.rank(cleared: max(after - 1, 0), total: topics.count)
            let (ra, _, _) = Campaign.rank(cleared: after, total: topics.count)
            if ra != rb { events.append(.promoted(from: rb.sprite, to: ra.sprite, rank: ra.name, line: goal.title)) }
            if let week = goal.weeks.first(where: { $0.days.contains { $0.topic.id == topic.id } }),
               let castle = Campaign.castles(for: goal, progress: all).first(where: { $0.week == week.week }), castle.captured {
                events.append(.castleCaptured(name: castle.name, bonus: castle.bonusXP, color: goal.color, style: CastleStyle.of(goal).rawValue))
            }
            Campaign.refresh(goals: store.goals, progress: all)
        }
        if !wasDone {
            let doneIDs = Set(((try? context.fetch(FetchDescriptor<TopicProgress>())) ?? []).filter(\.isDone).map(\.topicID))
            if goal.allTopics.allSatisfy({ doneIDs.contains($0.id) }) {
                events.append(.goalComplete(hero: Campaign.sprite(goal), title: goal.title))
            }
        }
        pendingEvents = events
        Haptics.success()
        react(.cheer, "QUEST CAPTURED!")
        go(.result)
    }

    // MARK: - Rounds and breaks

    private func progressRecord(_ id: String) -> TopicProgress {
        let existing = try? context.fetch(FetchDescriptor<TopicProgress>(predicate: #Predicate { $0.topicID == id })).first
        if let existing { return existing }
        let p = TopicProgress(topicID: id, goalID: goal.id)
        context.insert(p)
        return p
    }

    /// Resume where the last run stopped.
    private func loadProgress() {
        guard !loadedProgress else { return }
        loadedProgress = true
        let id = topic.id
        let p = try? context.fetch(FetchDescriptor<TopicProgress>(predicate: #Predicate { $0.topicID == id })).first
        runStartXP = p?.xp ?? 0
        wasDoneAtStart = p?.isDone ?? false
        roundStart = .now
        if let s = startAt {
            // Restart at a chosen stage. Only the place changes; XP and best scores stay.
            if let p, !p.isDone { p.roundsDone = s.round - 1; try? context.save() }
            stage = s
            heroLine = "RESTART AT \(s.name)."
            if s == .test || s == .explain { Task { await loadQuiz() } }
            return
        }
        guard let p, !p.isDone else { return }
        if p.roundsDone >= 2 {
            stage = .build
            heroLine = "WELCOME BACK! ROUND 3."
        } else if p.roundsDone == 1 {
            stage = .test
            heroLine = "WELCOME BACK! ROUND 2."
            Task { await loadQuiz() }
        }
    }

    /// Quit in the middle of a round: keep any quiz answers and explain score as a best run
    /// (XP only goes up). The place does not move, so START resumes the same round.
    private func savePartial() {
        guard stage != .result, answered > 0 || result != nil else { return }
        Activity.record()
        bankScores(progressRecord(topic.id))
        try? context.save()
    }

    /// Save the place and the XP so far, then take a short break.
    private func completeRound(_ round: Int) {
        recorder.stop()
        Activity.record()
        let p = progressRecord(topic.id)
        if !p.isDone { p.roundsDone = max(p.roundsDone, round) }
        bankScores(p)
        try? context.save()
        gainedXP = max(0, p.xp - runStartXP)
        restAfter = round
        restStart = .now
        Haptics.success()
        react(.cheer, "ROUND \(round) CLEARED!")
        go(.rest)
    }

    /// This run's quiz and explain scores become the best run when they are worth more XP.
    private func bankScores(_ p: TopicProgress) {
        let xpNow = XP.award(quizCorrect: correct, explainScore: result?.total ?? 0, buildDone: false)
        if xpNow > p.xp {
            p.xp = xpNow
            p.quizCorrect = correct
            p.quizTotal = answered
            if let r = result {
                p.clarity = r.clarity
                p.precision = r.precision
                p.focus = r.focus
                p.explainScore = r.total
                p.tip = r.tip
                p.usedTerms = r.usedTerms
            }
        }
    }

    private func nextRound() {
        roundStart = .now
        if restAfter == 1 {
            go(.test)
            Task { await loadQuiz() }
        } else {
            go(.build)
        }
        react(.none, "ROUND \(restAfter + 1). FOCUS!")
    }

    private var restStage: some View {
        Group {
            RetroHeader(title: "ROUND \(restAfter) CLEARED", subtitle: "+\(gainedXP) XP SO FAR · PROGRESS SAVED", color: Theme.neonGreen)
            RetroSection("Break", icon: "cup.and.saucer.fill", color: Theme.neonCyan) {
                TimelineView(.periodic(from: .now, by: 1)) { tl in
                    let left = max(0, Self.breakMinutes * 60 - Int(tl.date.timeIntervalSince(restStart)))
                    VStack(alignment: .leading, spacing: 6) {
                        Text(left > 0 ? String(format: "%d:%02d", left / 60, left % 60) : "READY")
                            .font(.system(size: 40, weight: .black, design: .monospaced))
                            .foregroundStyle(left > 0 ? Theme.neonCyan : Theme.neonGreen)
                        Text("Stand up, drink water, look away from the screen.")
                            .font(.subheadline).foregroundStyle(.white.opacity(0.8))
                    }
                }
            }
            RetroPrimaryButton(title: "Next round (\(restAfter + 1) of 3)", color: color) { nextRound() }
            Button {
                dismiss()
            } label: {
                Text("SAVE & STOP · RESUME LATER").font(.caption.weight(.black)).foregroundStyle(.white.opacity(0.7))
            }
            .buttonStyle(.plain)
            Text("Stopping is fine. START picks up at round \(restAfter + 1).")
                .font(.caption2).foregroundStyle(.white.opacity(0.5))
        }
    }

    private var resultStage: some View {
        Group {
            RetroHeader(title: "QUEST CAPTURED", subtitle: topic.title.uppercased(), color: Theme.neonGreen)
            RetroSection("Loot", icon: "star.fill", color: Theme.neonYellow) {
                Text("+\(gainedXP) XP").font(.largeTitle.weight(.black)).foregroundStyle(Theme.neonYellow)
                if gainedXP < earnedXP {
                    Text("THIS RUN: \(earnedXP) XP · BEST RUN KEPT")
                        .font(.caption2.weight(.black)).foregroundStyle(.white.opacity(0.6))
                }
                Text("Quiz \(correct)/\(answered) · Explain \(result?.total ?? 0)/10 · Build \(buildDone ? "✓" : "later")")
                    .font(.caption.weight(.bold)).foregroundStyle(.white.opacity(0.75))
            }
            RetroPrimaryButton(title: "Finish", color: Theme.neonGreen) {
                let events = pendingEvents
                dismiss()
                GameFX.shared.play(events, after: 0.6)
            }
        }
    }
}
