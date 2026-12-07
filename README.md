# Study Quest

Retro-arcade iPhone app for a 6-month plan across 5 goals: Claude Certified Architect, AWS SAA-C03, future-proofing, technical communication and financial literacy.

- **182 daily quests**, one per day for 26 weeks, loaded from [`knowledge/plans`](https://github.com/sarweshmaharjan/knowledge/tree/main/plans).
- Each quest: **LEARN** (outcome, key points, terms, links) → **TEST** (quiz) → **EXPLAIN** (60 s out loud, scored) → **BUILD** (zero-budget practical) → **XP**.
- Scoring and quiz generation run **on-device** with Apple Intelligence (iOS 26+); falls back to simple matching otherwise.
- Glossary of every term, lit up when you use it correctly.
- **Your party:** each goal is a pixel hero (knight = AWS, bishop = Claude, pawn = future-proofing, bard = comms, king = money, queen = system design, rook = system architecture). Clear quests for coins, XP, rank-ups and chests; miss a scheduled quest and the hero gets hurt until you make it up.
- **Bonus quest lines** for 3-hour days: System Design (18) and System Architecture (16).

## Run it

1. `git clone https://github.com/sarweshmaharjan/study-quest.git ~/Documents/Projects/study-quest`
2. Open `StudyQuest.xcodeproj` in Xcode.
3. Pick your iPhone, press Run. (Team is preset to the same one as Coin Quest. Change it in Signing if Xcode asks.)
4. On the phone: allow microphone + speech recognition the first time you tap the mic.

New plans show up on launch or with pull-to-refresh: no rebuild needed.

## Plan content (lives in this repo too)

| Path | What |
|---|---|
| `StudyQuest/Resources/Plans/*.json` | The 5 goal plans bundled in the app (works offline) |
| `tools/plangen/content_*.py` | The topic content: edit here |
| `tools/plangen/build.py` | Rebuilds the JSON |
| `tools/plangen/PLANS.md` | Schema, weekly grid, caveats |

Change a topic:

```
python3 tools/plangen/build.py StudyQuest/Resources/Plans
```

Then rebuild in Xcode. (The app also checks the public `knowledge` repo for newer plans; this repo is private, so it can't serve them.)
