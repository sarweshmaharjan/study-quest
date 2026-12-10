# Study Quest

Retro-arcade iPhone app (SwiftUI + SwiftData, iOS 17+, Apple Intelligence on iOS 26+) for a 6-month plan across 5 goals: Claude Certified Architect, AWS SAA-C03, future-proofing, technical communication and financial literacy. Five bonus quest lines add System Design, System Architecture, Lead Engineer Path, AI-Native Engineer and Wealth Builder.

- **264 quests:** 182 on the calendar (one a day for 26 weeks) and 82 bonus quests, loaded from [`knowledge/plans`](https://github.com/sarweshmaharjan/knowledge/tree/main/plans).
- **Every quest is three 15-minute rounds** with breaks: PLAN + RESEARCH (animated isometric explanation, key points, sources) → DRILL + BRIEF (quiz, explain it out loud for 60 seconds) → ATTACK (zero-budget practical). Stop after any round and resume later.
- **Scoring and quiz generation run on-device** with Apple Intelligence; the app falls back to simple matching without it.
- **Campaign:** each quest line has a hero who rises from SOLDIER to KING as you clear quests. Missed scheduled quests cost HP, never XP. Every week is a castle on a floating island; capture it for a bonus.
- **Catch-up:** missed quests come back, up to 2 a day, oldest first. **Training:** 5 minutes of spaced-repetition review cards. **Duel:** interleaved practice across two lines.
- **Widget** for the home and lock screen, and one daily reminder that never scolds.

## Run it

1. `git clone https://github.com/sarweshmaharjan/study-quest.git ~/Documents/Projects/study-quest`
2. Open `StudyQuest.xcodeproj` in Xcode.
3. Pick your iPhone, press Run. (Signing team: change it in Signing & Capabilities if Xcode asks. Both targets use the App Group `group.com.sarwesh.StudyQuest`.)
4. On the phone: allow microphone + speech recognition the first time you tap the mic.

New plans show up on launch, when you come back to the app after a few hours, or with pull-to-refresh: no rebuild needed.

## Plan content

| Path | What |
|---|---|
| `StudyQuest/Resources/Plans/*.json` | All 10 plans bundled in the app (works offline; the newer of this and the last download wins) |
| `tools/plangen/content_*.py` | The topic content: edit here |
| `tools/plangen/build.py` | Rebuilds the JSON and runs the content evals |
| `tools/plangen/PLANS.md` | Schema, weekly grid, caveats |
| `tools/castle_preview.py`, `tools/explain_preview/` | Preview the castle and explanation art before porting it to Swift |

Change a topic:

```
python3 tools/plangen/build.py StudyQuest/Resources/Plans
python3 tools/plangen/build.py ../knowledge/plans
```

Then push the `knowledge` repo (the app downloads from it) and rebuild in Xcode for the offline copy.

Both repos are public. No client or employer names, internal systems or patient data: `evals.py` checks plans, docs and code against a private blocklist (`tools/plangen/blocklist.local.txt`, gitignored).
