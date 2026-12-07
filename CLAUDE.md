# Study Quest — project guide

iPhone study app (SwiftUI + SwiftData, iOS 17+, Apple Intelligence on iOS 26+) with the same **retro arcade** look as Coin Quest.
One target: `StudyQuest`. The project uses a file-system synchronized group, so new files in `StudyQuest/` are picked up automatically.

## How it works
- **Content is data.** Plans live in the public repo `sarweshmaharjan/knowledge` under `plans/` (`index.json` + one file per goal).
  `PlanStore` loads the cached download, else the copy bundled in `Resources/Plans/`, and refreshes from GitHub on launch.
  Never hard-code topics in Swift. To change content, edit the knowledge repo and re-copy the JSON here for the bundled fallback.
- **Flow:** Home (today + goals) → Goal (weeks) → Week (days) → Topic → **START** → Session: LEARN → TEST → EXPLAIN → BUILD → RESULT.
- **Scoring:** `Scorer` uses Foundation Models (`AIScorer`) when available, else `Scorer.heuristic`. The model judges only against the
  topic's `keyPoints`; it must not add facts. Quizzes come from the plan, else are generated on-device from `keyPoints`.
- **Speech:** `SpeechRecorder` (on-device recognition when supported). The transcript is always editable so typing works too.
- **Progress:** `TopicProgress` (SwiftData), one row per topic, best run kept. **Never take XP away.**

## Design system (same as Coin Quest)
- Dark only, monospaced, neon colours from `Theme` only. Headers, labels and buttons UPPERCASE, `.black` weight.
- Build screens from `Views/RetroUI.swift`: `RetroScreen`, `RetroHeader`, `RetroSection`, `RetroPrimaryButton` (`▶`), `RetroChip`,
  `PixelBar`, `Bullets`, `ChipFlow`, `.panel()`, `.neonField()`.
- No `Form` or grouped `List`. Buttons in panels use `.buttonStyle(.plain)`. Haptics via `Haptics`.
- Game words: topics are **quests**, finishing is **cleared**, rewards are **XP** and **ranks**.

## Engineering rules
- Swift 5 language mode. Explicit `init`s on views with `private` stored properties.
- Guard every Foundation Models use with `#if canImport(FoundationModels)` and `#available(iOS 26.0, *)`.
- New SwiftData properties need default values.
- No client or employer data anywhere in this repo.
