# Study Quest

Retro-arcade iPhone app for a 6-month plan across 5 goals: Claude Certified Architect, AWS SAA-C03, future-proofing, technical communication and financial literacy.

- **182 daily quests**, one per day for 26 weeks, loaded from [`knowledge/plans`](https://github.com/sarweshmaharjan/knowledge/tree/main/plans).
- Each quest: **LEARN** (outcome, key points, terms, links) → **TEST** (quiz) → **EXPLAIN** (60 s out loud, scored) → **BUILD** (zero-budget practical) → **XP**.
- Scoring and quiz generation run **on-device** with Apple Intelligence (iOS 26+); falls back to simple matching otherwise.
- Glossary of every term, lit up when you use it correctly.

## Run it

1. `git clone https://github.com/sarweshmaharjan/study-quest.git ~/Documents/Projects/study-quest`
2. Open `StudyQuest.xcodeproj` in Xcode.
3. Pick your iPhone, press Run. (Team is preset to the same one as Coin Quest. Change it in Signing if Xcode asks.)
4. On the phone: allow microphone + speech recognition the first time you tap the mic.

New plans show up on launch or with pull-to-refresh: no rebuild needed.
