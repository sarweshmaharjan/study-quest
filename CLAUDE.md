# Study Quest — project guide

iPhone study app (SwiftUI + SwiftData, iOS 17+, Apple Intelligence on iOS 26+) with the same **retro arcade** look as Coin Quest.
Targets: `StudyQuest` (app) and `StudyQuestWidgetExtension` (widget). Both use file-system synchronized groups, so new files
are picked up automatically: `StudyQuest/` = app only, `StudyQuestWidget/` = widget only, `Shared/` = both (keep it free of
app-only types). App Group: `group.com.sarwesh.StudyQuest` (entitlements at the project root).

## How it works
- **Content is data.** Plans live in the public repo `sarweshmaharjan/knowledge` under `plans/` (`index.json` + one file per goal).
  `PlanStore` loads the newer (by `index.updated`) of the cached download and the copy bundled in `Resources/Plans/`, and
  refreshes from GitHub on launch and when the app returns after 6+ hours. After the last scheduled week `today` is nil.
  Never hard-code topics in Swift. To change content, edit the knowledge repo and re-copy the JSON here for the bundled fallback.
- **Tabs** (`Views/RootView.swift`): TODAY (`HomeView`: rank, party, then ONE main card — the next best action: today's quest,
  else review, catch-up, mix, bonus — and an "also today" list of one-line rows; a "5-minute review keeps your streak" link) · QUESTS (`QuestLinesView` → `GoalView`) · PRACTICE (`PracticeView`: review, mix, glossary) · ME (`MeView`: XP, stats, settings).
  Frictionless: every "play" button opens `SessionView` directly; details are one tap away, never in the way.
- **Quest line = table of contents** (`GoalView`): CONTINUE (next uncleared quest), then every week/stage collapsible with each
  quest's status (cleared, next, in progress) and a direct link. Bonus lines open all stages. Reference info sits in a collapsed panel.
- **MIX** (`Models/Mix.swift`, `Views/MixView.swift`): interleaved practice. Pairs two *cleared* quests from two different lines by
  shared vocabulary (similar = confusable = biggest interleaving gain), weighted-random among the top pairs (stable per day on
  TODAY, REROLL on PRACTICE). Questions alternate A/B, then a BRIDGE prompt links the two. XP to `@AppStorage("mixXP")`, banked
  as earned. Never use MIX for first exposure to a topic (interleaving helps practice, not first reading).
- **Accessibility:** combine rows into one VoiceOver element with a clear label and hint; sprites are hidden from VoiceOver;
  `PixelBar` reads as a percent; scenes describe themselves; Reduce Motion freezes scenes and sprites. Prefer text styles over fixed sizes.
- **Flow:** Quests → Goal (table of contents) → Topic → **START** → Session in **three 15-minute rounds**:
  R1 PLAN + RESEARCH → break → R2 DRILL + BRIEF → break → R3 ATTACK → CAPTURED (see Game layer). Each round saves `roundsDone` and XP so far; START resumes
  at the next round. A quest counts as cleared only after round 3. Built for short attention: small chunks, stop anytime, no loss.
- **EXPLANATION (start of round 1):** `Views/ExplainView.swift`. Steps are pre-written in the plan's `explain` for every topic
  (`tools/plangen/content_explain_le.py`; labs, practice sets and exam days use templates in build.py). Nothing is generated
  on the phone; if a plan file lacks `explain`, each key point becomes a step. Level: **Lead Engineer** (precise terms,
  trade-offs, failure modes; not simplified for children). Style: ASD-STE100 — sentences of 25 words or fewer (build.py
  enforces it), active voice, present tense, one idea per sentence, the same word for the same thing. Usual shape per topic:
  how it works → trade-off / failure mode → how a lead decides or says it in a design review. Each step shows one animated
  **isometric** scene (`Views/Game/ExplainScenes.swift` → `IsoScenes.swift`, objects and pen in `IsoExplain.swift`): objects on
  glowing pads, wires along the floor grid with right-angle turns and chevrons, packets that carry their label, a separate
  lane for the reply. Each label becomes an object via `IsoKind.of` (rack, glass API cube, chip = model, memory stick = cache,
  database, S3 bucket, conveyor = queue, DLQ bin, red brick wall = gate, person/team, paper, signpost, target, coins, calendar,
  clipboard, cone = risk, shield = security, envelope = email), else an icon tile with `NodeIcon.symbol`. Static layer cached
  (`IsoSceneArt`), frame layer redraws packets only. Preview every step: `python3 tools/explain_preview/allsteps.py sheets`. **Scene vocabulary v2** — each scene is a verb with one meaning (full list and when to use
  which: `tools/plangen/content_scenes.py`): flow (A sends X to B, optional reply), sequence (real order only), branch (one input,
  exclusive outcomes, e.g. stop_reason), gate (a control passes some, stops others), versus (two confusable concepts), fanout
  (one to many, results return out of order), surge (stampede/overload), dedupe (idempotency), loop, layers, cache, queue, split,
  growth, scale (trade-off). Scenes draw only what their labels say: never invent words in Swift. Outcome glyphs come from the
  label (`OutcomeKind`: END_TURN ✓, TOOL_USE spins and loops back, MAX_TOKENS cut, REFUSAL stop...). Node icons come from labels
  via `NodeIcon.symbol(for:)`. Words in the sentence that match a label are coloured like the diagram. Per-step overrides live in
  `content_scenes.py`; evals fail when alternatives are drawn as a sequence or a scene gets the wrong label count.
- **AI-Native Engineer** (`tools/plangen/content_ai_native.py`, colour `neonBlue`): where the profession is going, researched Dec 2026:
  evidence on productivity, review bottleneck, comprehension debt, skill formation, spec-driven development, harness engineering, parallel
  agents, agent code review, test oracles, durable execution, agent identity (OAuth/MCP), OWASP agentic Top 10, EU AI Act + FDA CDS,
  problem understanding/FDE, Staff+ and juniors, capstone operating model. Each claim names its study; links came from live searches.
- **Wealth Builder** (`tools/plangen/content_wealth.py`, colour `neonLime`): growing income and wealth in Nepal, researched Dec 2026
  (Budget 2083/84): income lever, market value, negotiation, foreign-currency IT income (5% final tax), side income, leverage, ESOPs and
  sweat equity, save the raise, real returns vs inflation, mutual funds, debentures, concentration risk, wealth equation, downside, skills,
  capstone plan. Educational, not advice; real numbers stay in the user's own notes, never in the app or repo.
- **Resources:** `tools/plangen/content_sources.py` puts hand-picked sources first in each topic's `learn` (`kind`: doc, blog or
  video): AWS service docs, AWS Security/Big Data blogs and re:Invent talks for SAA-C03, exact Claude/Claude Code docs pages and
  Anthropic engineering articles for CCAR-F, AgentCore blog + docs for agent topics. Every URL came from a live index or search
  result, never typed from memory. Search links (docs site search + videos) follow and never break. The app shows an icon per kind.
- **Widget:** Home writes a `WidgetSnapshot` (today + next 6 days, XP, rank, streak, missed, reviews due) to the App Group
  via `WidgetShared.save`; the widget only reads it and flips to the next day's quest at midnight. Families: small, medium,
  lock-screen rectangular and inline.
- **Content evals:** `tools/plangen/evals.py` runs at the end of every build (and in the knowledge repo's CI). Errors fail the
  build: STE sentence length, idioms, bad scenes, broken quiz data, non-https links, client/employer-internal names, empty days.
  The name check also scans the repo's own docs, tools and Swift (both repos are public), using the gitignored blocklist.
  Exam checks (`tools/plangen/blueprint.py`): every SAA-C03 / CCAR-F exam-guide objective must be taught by a learn quest, every
  cert learn quest needs written questions (`content_exam.py`), and practice/mock quests are filled from them at build time.
  The build shuffles answer choices deterministically, so write the right answer in any slot.
  Warnings: passive voice, future tense, vague words, long scene labels, explanations that skip the topic's terms or key points.
  Optional: `--online` checks hand-picked links; `--llm N` has Claude grade N explanations for accuracy, level, STE and coverage.
- **Streak** counts any study day (finished round, answered questions before Quit, cleared quest, review or mix) via
  `Activity.record()` in `Models/Stats.swift`. Day flags use `DayKey` (local time zone, never UTC).
- **Quit mid-round** keeps this run's quiz/explain scores if they beat the best run (`SessionView.savePartial`); the place stays.
- **Reminders** (`Services/Reminders.swift`): one local notification a day at the chosen time naming that day's quest, scheduled
  7 days ahead, rescheduled from Home; skipped once you studied. Copy invites, never scolds. Toggle and time in Settings.
  Fixed ids `sq.daily.0…6`, removed synchronously (never list-then-remove: that raced and deleted fresh requests). Settings posts
  `Reminders.changed` after permission is granted; Home reschedules. Home also refreshes on `scenePhase == .active`.
- **Catch-up queue (Home):** missed scheduled quests, oldest first; after 2 catch-ups cleared today it rests until tomorrow
  (`HomeView.catchUpPerDay`). Clearing one heals its hero (+10 HP).
- **Daily review (Home):** spaced repetition (`Models/Review.swift`, Leitner boxes 1/2/4/8/16/32 days). Cards are derived from
  cleared topics (one recall card per topic + one per term); only `ReviewState` is stored. Max 12 cards (~5 min). XP for reviews
  goes to `@AppStorage("reviewXP")` and never goes down. Total XP = quests + review + mix + castle bonuses (`Models/Stats.swift`).
- **Scoring:** `Scorer` uses Foundation Models (`AIScorer`) when available, else `Scorer.heuristic`. The model judges only against the
  topic's `keyPoints`; it must not add facts. Quizzes come from the plan, else are generated on-device from `keyPoints`.
- **Speech:** `SpeechRecorder`, on-device only unless Settings → Privacy allows Apple server speech. The transcript is always
  editable so typing works too, and it is never stored (only scores, tip and used terms are).
- **Working agreement:** the Mac folder `~/Documents/Projects/study-quest` is the source of truth. Claude edits files there;
  Sarwesh runs in Xcode, then commits and pushes. Plan JSON also goes to the public `knowledge` repo (the app downloads it).
- **Progress:** `TopicProgress` (SwiftData), one row per topic, best run kept. **Never take XP away.**
- **Bonus quest lines** (`bonus: true` in the plan, e.g. System Design, System Architecture, Lead Engineer Path, AI-Native Engineer, Wealth Builder): not on the calendar, played in order
  on long days. `week` = stage, `weekday` = order. They never count as missed.

## Game layer (campaign)
- **Model:** `Models/Campaign.swift`. Everything is DERIVED from plan + progress, never stored.
- **Rank ladder per quest line:** each line has one hero who starts as a SOLDIER and is promoted by the share of the line's quests
  cleared: SOLDIER (0) → CAPTAIN (20%) → COMMANDER (45%) → KNIGHT (70%) → KING (100%, every quest cleared). Sprites in
  `Views/Game/PixelArt.swift` (`soldier`, `captain`, `commander`, `knight`, `king`). `Campaign.sprite(goal)` gives the current one
  (cache refreshed in `RootView`); the plan's `hero` field is no longer drawn.
- **HP:** 100 per hero. A scheduled quest still open at the end of its day attacks at midnight (-25). Each cleared quest in that line
  heals +10. At 0 HP the hero falls; clearing 3 quests in that line revives them at 50 HP. Bonus lines are never attacked.
  `Campaign.hero(for:)` replays misses and clears in time order. Penalties hit HP only, never XP.
- **Castles:** every week (bonus: stage) is a neighbouring castle on a floating island (`Views/Game/WorldMap.swift`:
  `CastleIsland`, `WorldMapView` on top of `GoalView`). Walls fill with the line colour as quests clear; all cleared = captured =
  ×5 bonus (5 × the average XP of its quests). All castles in a line = kingdom bonus (+1000). Bonuses are part of total XP.
- **One look everywhere (consistency rule):** a quest line always shows the same hero (rank sprite + HP) and the same isometric
  islands — Today's party and quest card ("attacking castle", tap → map), the QUESTS tab (`QuestLinesView` kingdom cards with a
  `CastleStrip`), and the campaign map in `GoalView`. The STAGE control (`StageMenu`, ↺) appears wherever a quest can start: Today's
  card, the quest line's attack button, the quest page, and inside a session (toolbar STAGE menu, `SessionView.jump(to:)`).
- **Castle styles** (`Views/Game/IsoArt.swift`): every quest line has its own castle and island biome, picked by the plan's `castle`
  field (`CastleStyle.of(goal)`; unknown ids get a stable style): fortress (AWS), crystal glass spire (Claude), palace (Comms),
  treasury temple (Money), observatory on snow (Future), harbor (Sys Design), citadel cathedral (Sys Arch), royal beach tower (Lead),
  nexus neon tech tower on a circuit-board island (AI-Native), mint gold-domed vault with a vault door (Wealth).
  Enemy-held = stone and dark windows; the line colour rises up the castle as quests clear; captured = banners, lit windows, glowing
  edge. Yellow pulsing edge + ✕ badge = the castle under attack. `CastleIsland(style:progress:captured:attacking:color:size:)`
  everywhere. To design a new castle, sketch it in `tools/castle_preview.py` (pycairo mirror of the Swift painter), then port it.
- **Session stages are quest stages:** PLAN (explanation) + RESEARCH (learn) → DRILL (test) + BRIEF (explain out loud) → ATTACK
  (build) → CAPTURED. `SessionView.Stage.name/hint/icon`. **Restart from a stage:** `TopicView` buttons open
  `SessionView(startAt:)`; only `roundsDone` changes, XP and best scores stay.
- `GameFX` (`Views/Game/GameFX.swift`) plays full-screen scenes: `.cleared`, `.rankUp`, `.missed` (UNDER ATTACK), `.goalComplete`,
  `.promoted`, `.castleCaptured`, `.fallen`, `.revived`. SessionView queues clear, promotion and castle events and plays them after
  the cover closes. Home's `checkMisses` compares each hero with the last seen HP/fallen state (`seenHeroes`) and plays attacks,
  falls and revivals once; party sprites shake with a floating damage number. Respect `gameAnimations` and Reduce Motion.
- In a session the hero cheers on right answers / strong explanations and takes a hit on wrong ones (`HeroReaction`).
- App icon: `tools/make_icon.py` (Pillow) regenerates `AppIcon.png`.

## Design system (same as Coin Quest)
- Dark only, monospaced, neon colours from `Theme` only. Headers, labels and buttons UPPERCASE, `.black` weight.
- Build screens from `Views/RetroUI.swift`: `RetroScreen`, `RetroHeader`, `RetroSection`, `RetroPrimaryButton` (`▶`), `RetroChip`,
  `PixelBar`, `Bullets`, `ChipFlow`, `.panel()`, `.neonField()`.
- No `Form` or grouped `List`. Buttons in panels use `.buttonStyle(.plain)`. Haptics via `Haptics`.
- **Every tab has the same shape** (`Views/GameUI.swift`): `RetroHeader` (yellow) → `GameHUD` (rank, XP, streak, cards due) → panels.
  Tappable list items use `QuestRow` (art · title · coloured caption · ▶). Art is the line's hero (`PixelSprite`/`HeroSprite`), its castle
  (`LineCastle`/`CastleIsland`) or an `IconArt` tile. Practice speaks the game too: TRAINING (review), DUEL (mix), ARMORY (glossary).

## Performance rules (smooth scrolling)
- Never animate per frame in a list. Islands (`IslandArt`) and sprites (`SpriteCache`) are drawn once into cached bitmaps; idle
  motion uses `phaseAnimator` (transforms only) and one-shot reactions use `keyframeAnimator` with a trigger. No always-on `TimelineView`
  outside full-screen FX, sessions and the explanation diagram.
- Only the castle under attack animates. No blurred shadows or `addFilter(.shadow)` in scrolling content: use hard offsets or solid halos.
- `RetroScreen` is lazy by default; pass `lazy: false` on screens with text input (session, mix, review, settings).
- Compute expensive derived data (due cards, mix pairs, catch-up queue) once per `body`, then pass it down.
  `Mix.pairs` (O(n²)) is memoized on the cleared set; `Activity.days` is parsed once per change. Reuse static formatters.
- Game words: topics are **quests**, finishing is **cleared/captured**, weeks are **castles**, rewards are **XP**, **ranks** and **bonuses**,
  goals are **quest lines**, the heroes are your **party**.

## Security and privacy
- Both repos are **public**. No client or employer names, internal systems, patient data, keys or tokens, anywhere, ever.
  `evals.py` fails on blocklisted names (private `blocklist.local.txt`, gitignored) and on secret formats in any text file.
  Pre-commit hook: `git config core.hooksPath tools/hooks` runs `evals.py --repo-only` before every commit.
- **Downloaded plans are untrusted input** (`Services/PlanGuard.swift`): file names must match `^[a-z0-9][a-z0-9-]*\.json$`
  (no path traversal, no fetching other repos), size caps (index 64 KB, plan 4 MB), goal/topic count caps, plan id must match
  its index entry, downloads must stay on raw.githubusercontent.com over https (redirects checked), ephemeral URLSession with no
  cookies or cache. Cached and bundled copies get the same checks; a bad cache falls back to the bundled plans.
- **Links** open only through `SafeLink.url`: https with a real host, nothing else (no tel:, sms:, shortcuts:, app schemes).
  Each link shows its site under the title. Never add `openURL`/`Link` without `SafeLink`.
- **Stored on the phone:** SwiftData progress and review state, small UserDefaults flags, the widget snapshot in the App Group
  (quest titles, XP, streak). No accounts, analytics or third-party SDKs. Privacy manifests: `StudyQuest/PrivacyInfo.xcprivacy`
  (UserDefaults CA92.1 + 1C8F.1) and `StudyQuestWidget/PrivacyInfo.xcprivacy` (1C8F.1). Update them when adding a
  required-reason API (file timestamps, disk space, boot time, keyboards).
- Apple Intelligence scoring runs on-device; its output is clamped and `covered` is filtered to the plan's key points.
- Knowledge CI: read-only token, actions pinned to commit SHAs (Dependabot bumps them), `persist-credentials: false`.

## Engineering rules
- Swift 5 language mode. Explicit `init`s on views with `private` stored properties.
- Guard every Foundation Models use with `#if canImport(FoundationModels)` and `#available(iOS 26.0, *)`.
- New SwiftData properties need default values.
- No client or employer data anywhere in this repo.
