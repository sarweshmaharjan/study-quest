<!-- Same text as the README of the public knowledge repo (sarweshmaharjan/knowledge). Keep them in step. -->
# knowledge

Sarwesh's public knowledge base and the study plans for the **study-quest** iPhone app.

> Public repo. No client or employer names, internal systems or patient data. Client notes live in a private, encrypted vault, never here. `evals.py` checks every plan, doc and script against a private blocklist kept only on the Mac.

## What's here

| Path | What |
|---|---|
| `plans/index.json` | List of quest lines the app loads first |
| `plans/<goal>.json` | One plan per quest line (weeks or stages → days → topic cards) |
| `tools/plangen/` | Python that generates the plans and runs the content evals. Edit content there, then rebuild |
| `content/` *(next)* | Quartz notes site → `notes.sarweshmaharjan.dev` |

## The 5 scheduled goals (start Mon 14 Dec 2026, 7 h/week)

| Goal | Done at week 26 means | Sessions |
|---|---|---|
| Claude Certified Architect – Foundations (CCAR-F) | Passed by end of week 8 | Mon + Thu, weeks 1–8 |
| AWS Solutions Architect – Associate (SAA-C03) | Passed in week 26 | Tue + Sat (wk 1–8), Mon/Tue/Thu/Sat (wk 9–26) |
| Future-proof engineer | 20 topics + study-quest shipped | Wed |
| Technical communication | 4-week avg explain score ≥ 8/10 | Sun + daily vocab |
| Financial literacy | Emergency-fund plan, savings rate tracked, IPS written | Fri |

One session a day, every day: 182 scheduled topic cards.

## Bonus quest lines (82 quests)

Not on the calendar; played in order on long days. Plans with `"bonus": true` use `week` as the stage and `weekday` as the order.

| Line | Quests | Focus |
|---|---|---|
| System Design | 18 | Building blocks, then interview-style designs (rate limiter, chat, payments) |
| System Architecture | 16 | Quality attributes, styles, DDD, migration, C4 + arc42, reviews |
| Lead Engineer Path | 16 | Direction, decisions, coaching, incidents, stakeholders, promotion story |
| AI-Native Engineer | 16 | Where the profession is going (researched Dec 2026) |
| Wealth Builder | 16 | Growing income and wealth in Nepal (researched Dec 2026). Education, not advice |

## Weekly grid

```
          Mon      Tue   Wed     Thu      Fri     Sat        Sun
Wk 1–8    Claude   AWS   Future  Claude   Money   AWS        Comms
Wk 9–26   AWS      AWS   Future  AWS lab  Money   AWS quiz   Comms
```

## Plan file schema

```jsonc
// plans/<goal>.json
{
  "id": "aws-saa-c03",
  "castle": "fortress",          // castle style on the campaign map
  "bonus": false,                // true = not on the calendar
  "title": "…", "short": "…", "color": "neonOrange", "icon": "cloud",
  "deadline": {"week": 26, "label": "…"},
  "doneDefinition": ["…"], "notes": ["…"], "sources": [{"title": "…", "url": "…"}],
  "weeks": [{"week": 1, "theme": "…", "days": [{"weekday": 2, "topic": { /* topic card */ }}]}]
}

// topic card
{
  "id": "cc-02",
  "title": "Tool use loop and tool_choice",
  "depth": "intro | working | deep",
  "outcome": "What you must be able to do or explain",
  "keyPoints": ["…"],          // the app scores your explanation against these
  "terms": ["tool_choice"],    // feed the glossary and review cards
  "learn": [{"title": "…", "url": "…", "kind": "doc | blog | video"}],  // no kind = search link
  "questions": [{"q": "…", "choices": ["…"], "answer": 1, "why": "…"}], // optional; app generates more on-device
  "explain": [{"scene": "flow", "labels": ["CLIENT", "API", "REQUEST"], "text": ["…"]}], // 1-4 animated steps
  "explainPrompt": "Explain … in 60 seconds",
  "build": "Zero-budget practical",
  "kind": "learn | lab | review | exam",
  "domain": "Exam domain or area",
  "minutes": 60
}
```

## Adding or changing a topic

1. Ask Claude: *"add topic X to goal Y"* (or edit `tools/plangen/content_*.py`).
2. `python3 tools/plangen/build.py plans` (runs the evals; errors stop the build).
3. Commit and push. CI rebuilds, checks the committed plans match, and checks the hand-picked links. The app fetches `plans/` on next launch; no rebuild needed.

## Caveats checked during research (Dec 2026)

- **Claude exam access:** registration currently requires a Claude Partner Network company email. Confirm your employer is a partner before booking.
- **CCAR-F domain weights** come from third-party summaries of the official guide; confirm against the official PDF on Anthropic Academy.
- **Nepal tax (FY 2083/84):** rates and rules change every fiscal year. Always check ird.gov.np, nrb.org.np and sebon.gov.np before acting on a number.
- Finance content is education, not financial advice.
