# knowledge

Sarwesh's public knowledge base and the study plans for the **study-quest** iPhone app.

> Public repo. No client names, systems or data (Phil, CAPI, patients). Client notes live in a private, encrypted vault, never here.

## What's here

| Path | What |
|---|---|
| `plans/index.json` | List of goals the app loads first |
| `plans/<goal>.json` | One 26-week plan per goal (weeks → days → topic cards) |
| `tools/plangen/` | Python that generates the plans. Edit content there, then rebuild |
| `content/` *(next)* | Quartz notes site → `notes.sarweshmaharjan.dev` |

## The 5 goals (start Mon 14 Dec 2026, 7 h/week)

| Goal | Done at week 26 means | Sessions |
|---|---|---|
| Claude Certified Architect – Foundations (CCAR-F) | Passed by end of week 8 | Mon + Thu, weeks 1–8 |
| AWS Solutions Architect – Associate (SAA-C03) | Passed in week 26 | Tue + Sat (wk 1–8), Mon/Tue/Thu/Sat (wk 9–26) |
| Future-proof engineer | 20 topics + study-quest shipped | Wed |
| Technical communication | 4-week avg explain score ≥ 8/10 | Sun + daily vocab |
| Financial literacy | Emergency-fund plan, savings rate tracked, IPS written | Fri |

One session a day, every day: 182 topic cards in total.

## Weekly grid

```
          Mon      Tue   Wed     Thu      Fri     Sat        Sun
Wk 1–8    Claude   AWS   Future  Claude   Money   AWS        Comms
Wk 9–26   AWS      AWS   Future  AWS lab  Money   AWS quiz   Comms
```

## Topic card schema

```jsonc
{
  "id": "cc-02",
  "title": "Tool use loop and tool_choice",
  "depth": "intro | working | deep",
  "outcome": "What you must be able to do or explain",
  "keyPoints": ["…"],          // the app scores your explanation against these
  "terms": ["tool_choice"],    // feed the glossary (communication goal)
  "learn": [{"title": "…", "url": "…"}],
  "questions": [{"q": "…", "choices": ["…"], "answer": 1, "why": "…"}], // optional; app generates more on-device
  "explainPrompt": "Explain … in 60 seconds",
  "build": "Zero-budget practical",
  "kind": "learn | lab | review | exam",
  "domain": "Exam domain or area",
  "minutes": 60
}
```

## Adding or changing a topic

1. Ask Claude: *"add topic X to goal Y"* (or edit `tools/plangen/content_*.py`).
2. `python3 tools/plangen/build.py plans`
3. Commit and push. The app fetches `plans/` from this repo on next launch; no rebuild needed.

## Caveats checked during research (Dec 2026)

- **Claude exam access:** registration currently requires a Claude Partner Network company email. Confirm your employer is a partner before booking.
- **CCAR-F domain weights** come from third-party summaries of the official guide; confirm against the official PDF on Anthropic Academy.
- **Nepal tax (FY 2083/84):** the new tax-free threshold is confirmed, but some slabs were still pending IRD circulars. Always check ird.gov.np.
- Finance content is education, not financial advice.
