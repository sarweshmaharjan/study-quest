import json, os, sys, datetime
sys.path.insert(0, os.path.dirname(__file__))
import content_claude, content_aws, content_other, content_bonus

OUT = sys.argv[1]
os.makedirs(OUT, exist_ok=True)
START = "2026-12-14"  # Monday. Editable in the app.

GOALS = [
 dict(id="claude-ccar-f", hero="bishop", title="Claude Certified Architect", short="CLAUDE CERT", color="neonPink", icon="sparkles",
      deadline=dict(week=8, label="Exam end of week 8"),
      done=["Pass CCAR-F (720/1000)", "Two mocks at 80%+ before booking"],
      notes=["Registration needs a Claude Partner Network company email: confirm your employer is a partner before booking.",
             "Domain weights come from third-party summaries of the official guide; check the official PDF on Anthropic Academy."],
      sources=[dict(title="Anthropic Academy (official exam guide)", url="https://anthropic.skilljar.com"),
               dict(title="Claude docs", url="https://docs.claude.com")],
      items=content_claude.T),
 dict(id="aws-saa-c03", hero="knight", title="AWS Solutions Architect Associate", short="AWS SAA", color="neonOrange", icon="cloud",
      deadline=dict(week=26, label="Exam end of week 26"),
      done=["Pass SAA-C03 (720/1000)", "Practice exams at 75%+ and 80%+"],
      notes=["65 questions, 130 minutes. Domains: Secure 30%, Resilient 26%, High-performing 24%, Cost-optimized 20%.",
             "Labs are design-only or free-tier. Set an AWS Budgets alarm at $1 before any lab."],
      sources=[content_aws.GUIDE, content_aws.SKILL], items=content_aws.T),
 dict(id="future-proofing", hero="pawn", title="Future-Proof Engineer", short="FUTURE", color="neonCyan", icon="bolt.fill",
      deadline=dict(week=26, label="20 topics + app shipped"),
      done=["20 topics completed with practicals", "study-quest shipped and written up as a case study"],
      notes=["Weighted toward AI/agent engineering, distributed systems and architecture, the areas employers report as gaps in 2026."],
      sources=[], items=content_other.FUTURE),
 dict(id="communication", hero="bard", title="Technical Communication", short="COMMS", color="neonGreen", icon="waveform",
      deadline=dict(week=26, label="4-week avg explain score 8/10+"),
      done=["4-week average explain score 8/10+", "Glossary terms used correctly in explanations"],
      notes=["Every topic in every goal adds terms to the glossary. Daily: one 60-second explanation drill."],
      sources=[], items=content_other.COMMS),
 dict(id="financial-literacy", hero="king", title="Financial Literacy", short="MONEY", color="neonYellow", icon="banknote",
      deadline=dict(week=26, label="3 deliverables done"),
      done=["Emergency fund plan written", "Savings rate tracked monthly", "Investment Policy Statement written"],
      notes=["Education only, not financial advice. No practical asks you to buy anything.",
             "Nepal tax and fund rules change each fiscal year: always confirm on the official sites."],
      sources=[content_other.IRD, content_other.SSF, content_other.SEBON], items=content_other.FINANCE),
 dict(id="system-design", hero="queen", bonus=True, title="System Design", short="SYS DESIGN", color="neonPurple", icon="square.stack.3d.up.fill",
      deadline=dict(week=6, label="Bonus line: 18 quests, play on 3-hour days"),
      done=["18 quests cleared", "6 Hello Interview problems talked through out loud"],
      notes=["Bonus quests are not on the calendar. Play them in order on long days. Missing them never hurts your party."],
      sources=[content_bonus.HI], items=content_bonus.SYSTEM_DESIGN),
 dict(id="system-architecture", hero="rook", bonus=True, title="System Architecture", short="SYS ARCH", color="neonRed", icon="building.columns.fill",
      deadline=dict(week=5, label="Bonus line: 16 quests, play on 3-hour days"),
      done=["16 quests cleared", "Target architecture capstone published"],
      notes=["Bonus quests are not on the calendar. Play them in order on long days. Missing them never hurts your party."],
      sources=[], items=content_bonus.SYSTEM_ARCH),
]

index = dict(schemaVersion=1, updated=datetime.date.today().isoformat(), startDate=START, hoursPerWeek=7, goals=[])
total = 0
ids = set()
for g in GOALS:
    weeks = {}
    for (w, wd, topic) in g["items"]:
        assert topic["id"] not in ids, topic["id"]
        ids.add(topic["id"])
        topic.setdefault("minutes", 60 if g["id"] != "communication" else 60)
        weeks.setdefault(w, []).append(dict(weekday=wd, topic=topic))
    wl = []
    for w in sorted(weeks):
        days = sorted(weeks[w], key=lambda d: d["weekday"])
        doms = []
        for d in days:
            dm = d["topic"].get("domain") or ""
            if dm and dm not in doms:
                doms.append(dm)
        wl.append(dict(week=w, theme=" + ".join(doms[:2]) or g["short"], days=days))
        total += len(days)
    plan = dict(schemaVersion=1, id=g["id"], hero=g["hero"], bonus=g.get("bonus", False), title=g["title"], short=g["short"], color=g["color"], icon=g["icon"],
                deadline=g["deadline"], doneDefinition=g["done"], notes=g["notes"], sources=g["sources"], weeks=wl)
    fn = f"{g['id']}.json"
    with open(os.path.join(OUT, fn), "w") as f:
        json.dump(plan, f, indent=1, ensure_ascii=False)
    index["goals"].append(dict(id=g["id"], hero=g["hero"], bonus=g.get("bonus", False), title=g["title"], short=g["short"], color=g["color"], icon=g["icon"], file=fn,
                               topics=sum(len(x["days"]) for x in wl)))

with open(os.path.join(OUT, "index.json"), "w") as f:
    json.dump(index, f, indent=1, ensure_ascii=False)

# schedule check: one session per day
grid = {}
for g in GOALS:
    if g.get("bonus"):
        continue
    for (w, wd, t) in g["items"]:
        key = (w, wd)
        assert key not in grid, f"clash {key} {grid[key]} {t['id']}"
        grid[key] = t["id"]
missing = [(w, d) for w in range(1, 27) for d in range(1, 8) if (w, d) not in grid]
print("topics:", total, "missing slots:", missing)
