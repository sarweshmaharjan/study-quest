import json, os, sys, datetime
sys.path.insert(0, os.path.dirname(__file__))
import re, urllib.parse
import content_claude, content_aws, content_other, content_bonus, content_explain_le, content_exam, content_scenes, content_sources
import content_ai_native, content_wealth
import copy, hashlib, random

OUT = sys.argv[1]
os.makedirs(OUT, exist_ok=True)
START = "2026-12-14"  # Monday. Editable in the app.

GOALS = [
 dict(id="claude-ccar-f", castle="crystal", hero="bishop", title="Claude Certified Architect", short="CLAUDE CERT", color="neonPink", icon="sparkles",
      deadline=dict(week=8, label="Exam end of week 8"),
      done=["Pass CCAR-F (720/1000)", "Two mocks at 80%+ before booking"],
      notes=["Registration needs a Claude Partner Network company email: confirm your employer is a partner before booking.",
             "Domain weights come from third-party summaries of the official guide; check the official PDF on Anthropic Academy."],
      sources=[dict(title="Anthropic Academy (official exam guide)", url="https://anthropic.skilljar.com"),
               dict(title="Claude docs", url="https://docs.claude.com")],
      items=content_claude.T),
 dict(id="aws-saa-c03", castle="fortress", hero="knight", title="AWS Solutions Architect Associate", short="AWS SAA", color="neonOrange", icon="cloud",
      deadline=dict(week=26, label="Exam end of week 26"),
      done=["Pass SAA-C03 (720/1000)", "Practice exams at 75%+ and 80%+"],
      notes=["65 questions, 130 minutes. Domains: Secure 30%, Resilient 26%, High-performing 24%, Cost-optimized 20%.",
             "Labs are design-only or free-tier. Set an AWS Budgets alarm at $1 before any lab."],
      sources=[content_aws.GUIDE, content_aws.SKILL], items=content_aws.T),
 dict(id="future-proofing", castle="observatory", hero="pawn", title="Future-Proof Engineer", short="FUTURE", color="neonCyan", icon="bolt.fill",
      deadline=dict(week=26, label="20 topics + app shipped"),
      done=["20 topics completed with practicals", "study-quest shipped and written up as a case study"],
      notes=["Weighted toward AI/agent engineering, distributed systems and architecture, the areas employers report as gaps in 2026."],
      sources=[], items=content_other.FUTURE),
 dict(id="communication", castle="palace", hero="bard", title="Technical Communication", short="COMMS", color="neonGreen", icon="waveform",
      deadline=dict(week=26, label="4-week avg explain score 8/10+"),
      done=["4-week average explain score 8/10+", "Glossary terms used correctly in explanations"],
      notes=["Every topic in every goal adds terms to the glossary. Daily: one 60-second explanation drill."],
      sources=[], items=content_other.COMMS),
 dict(id="financial-literacy", castle="treasury", hero="king", title="Financial Literacy", short="MONEY", color="neonYellow", icon="banknote",
      deadline=dict(week=26, label="3 deliverables done"),
      done=["Emergency fund plan written", "Savings rate tracked monthly", "Investment Policy Statement written"],
      notes=["Education only, not financial advice. No practical asks you to buy anything.",
             "Nepal tax and fund rules change each fiscal year: always confirm on the official sites."],
      sources=[content_other.IRD, content_other.SSF, content_other.SEBON], items=content_other.FINANCE),
 dict(id="system-design", castle="harbor", hero="queen", bonus=True, title="System Design", short="SYS DESIGN", color="neonPurple", icon="square.stack.3d.up.fill",
      deadline=dict(week=6, label="Bonus line: 18 quests, play on 3-hour days"),
      done=["18 quests cleared", "6 Hello Interview problems talked through out loud"],
      notes=["Bonus quests are not on the calendar. Play them in order on long days. Missing them never hurts your party."],
      sources=[content_bonus.HI], items=content_bonus.SYSTEM_DESIGN),
 dict(id="system-architecture", castle="citadel", hero="rook", bonus=True, title="System Architecture", short="SYS ARCH", color="neonRed", icon="building.columns.fill",
      deadline=dict(week=5, label="Bonus line: 16 quests, play on 3-hour days"),
      done=["16 quests cleared", "Target architecture capstone published"],
      notes=["Bonus quests are not on the calendar. Play them in order on long days. Missing them never hurts your party."],
      sources=[], items=content_bonus.SYSTEM_ARCH),
 dict(id="lead-engineer", castle="royal", hero="captain", bonus=True, title="Lead Engineer Path", short="LEAD", color="neonYellow", icon="person.3.sequence.fill",
      deadline=dict(week=5, label="Bonus line: 16 quests, ties into your LE promotion"),
      done=["16 quests cleared", "3 impact stories written for the promotion packet"],
      notes=["Bonus quests are not on the calendar. Play them in order on long days. Missing them never hurts your party.",
             "Keep names and client details out of every exercise."],
      sources=[], items=content_bonus.LEAD),
 dict(id="ai-native", castle="nexus", hero="captain", bonus=True, title="AI-Native Engineer", short="AI-NATIVE", color="neonBlue", icon="cpu.fill",
      deadline=dict(week=4, label="Bonus line: 16 quests on where software engineering is going"),
      done=["16 quests cleared", "AI-native operating model published"],
      notes=["Bonus quests are not on the calendar. Play them in order on long days. Missing them never hurts your party.",
             "Researched December 2026. Numbers come from named studies; check each source for updates.",
             "Keep names and client details out of every exercise."],
      sources=[], items=content_ai_native.AI_NATIVE),
 dict(id="wealth-builder", castle="mint", hero="captain", bonus=True, title="Wealth Builder", short="WEALTH", color="neonLime", icon="chart.line.uptrend.xyaxis",
      deadline=dict(week=4, label="Bonus line: 16 quests on growing income and wealth in Nepal"),
      done=["16 quests cleared", "5-year wealth plan written (numbers kept private)"],
      notes=["Bonus quests are not on the calendar. Play them in order on long days. Missing them never hurts your party.",
             "Pairs with the Financial Literacy line: that line teaches the basics, this one grows income and wealth.",
             "Educational, not financial advice. Rates and rules change every fiscal year: confirm on IRD, NRB and SEBON.",
             "Researched December 2026 (Budget 2083/84). Keep your real numbers in your own notes, not in this app."],
      sources=[content_other.IRD, content_other.SEBON], items=content_wealth.WEALTH),
]

SCENES = {"flow", "sequence", "branch", "gate", "versus", "fanout", "surge", "dedupe", "loop", "layers",
          "cache", "queue", "split", "growth", "scale"}
RENAME = {"states": "sequence", "lock": "gate", "coins": "growth"}   # scene vocabulary v2

def parse_step(raw):
    # "scene[LABEL, LABEL]: Sentence. Sentence."  ->  {scene, labels, text}
    m = re.match(r"^\s*(\w+)(?:\[(.*?)\])?:\s*(.+)$", raw, re.S)
    assert m, f"bad step: {raw}"
    scene, labels, body = m.group(1), m.group(2), m.group(3)
    sentences = [x.strip() for x in re.split(r'(?<=[.!?"])\s+(?=[A-Z"0-9])', body.strip()) if x.strip()]
    return dict(scene=scene, labels=[l.strip() for l in labels.split(",")] if labels else None, text=sentences)

content_explain_le.R.update(content_ai_native.EXPLAIN)
content_explain_le.R.update(content_wealth.EXPLAIN)
EXPLAIN = {tid: [parse_step(r) for r in raws] for tid, raws in content_explain_le.R.items()}
MAX_WORDS = 25  # ASD-STE100 limit for descriptive sentences

def template_explain(t):
    """Short standard explanations for labs, practice sets and exam-day quests."""
    title = t["title"].lower()
    if "rest day" in title:
        raws = ["loop[REST, SLEEP, READY]: Do not study new topics today. Rest consolidates memory before the exam."]
    elif "logistics" in title:
        raws = ["states[ID, ROOM, SYSTEM TEST]: Check your ID and your room. Run the exam software test before the exam day."]
    elif t.get("kind") == "lab":
        raws = ["flow[AWS BILL, YOU, ALERT EMAIL]: Set a $1 budget alarm first. Then AWS sends an email before costs grow.",
                "states[BUILD, TEST, DELETE]: Build the lab step by step. Delete everything when you finish."]
    elif t.get("kind") == "exam":
        raws = ["states[READ, ANSWER, MARK]: Read each question two times. Mark hard questions and come back to them.",
                "loop[ANSWER, CHECK, NEXT]: Use about 90 seconds for each question. Never leave a question empty."]
    else:
        raws = ["states[READ, ANSWER, RULE]: Answer the questions with a timer. Use about 90 seconds for each question.",
                "loop[MISS, RULE, GLOSSARY]: For each wrong answer, write the rule you missed. Add new terms to the glossary."]
    return [parse_step(r) for r in raws]

# Pre-built resources: search links that never break, added at build time (nothing is generated on the phone).
DOC_SITES = {
    "claude-ccar-f": ("docs.claude.com", "Claude docs"),
    "aws-saa-c03": ("docs.aws.amazon.com", "AWS docs"),
    "system-design": ("hellointerview.com", "Hello Interview"),
    "system-architecture": ("martinfowler.com", "Martin Fowler"),
    "financial-literacy": ("sebon.gov.np OR site:nrb.org.np OR site:ird.gov.np", "Nepal official sites"),
}

def resources(goal_id, t):
    q = t["title"].split(":")[0] if t.get("kind") in ("lab",) else t["title"]
    out = []
    site = DOC_SITES.get(goal_id)
    if site:
        out.append(dict(title=f"Search {site[1]}: {q}",
                        url="https://www.google.com/search?q=" + urllib.parse.quote_plus(f"site:{site[0]} {q}")))
    out.append(dict(title=f"Videos: {q} explained",
                    url="https://www.youtube.com/results?search_query=" + urllib.parse.quote_plus(f"{q} explained")))
    return out
all_ids = {t["id"] for g in GOALS for (_, _, t) in g["items"]}
for tid in EXPLAIN:
    assert tid in all_ids, f"explanation for unknown topic {tid}"
# Exam-coverage additions (content_exam.py): key points, depth, extra explanation steps, written questions.
for tid in list(content_exam.KP_ADD) + list(content_exam.QUIZ) + list(content_exam.EXPLAIN_ADD):
    assert tid in all_ids, f"content_exam entry for unknown topic {tid}"
for g in GOALS:
    for (_, _, t) in g["items"]:
        t["keyPoints"] = t["keyPoints"] + content_exam.KP_ADD.get(t["id"], [])
        t["depth"] = content_exam.DEPTH.get(t["id"], t["depth"])
        t["questions"] = (t.get("questions") or []) + content_exam.QUIZ.get(t["id"], [])
        if t["id"] in content_exam.EXPLAIN_ADD:
            EXPLAIN[t["id"]] = EXPLAIN.get(t["id"], []) + [parse_step(r) for r in content_exam.EXPLAIN_ADD[t["id"]]]

def shuffled(qs):
    """Deterministic choice shuffle per question, so the right answer is not always in the same slot."""
    out = []
    for q in qs:
        q = copy.deepcopy(q)
        rng = random.Random(hashlib.sha256(q["q"].encode()).hexdigest())
        order = list(range(len(q["choices"])))
        rng.shuffle(order)
        q["answer"] = order.index(q["answer"])
        q["choices"] = [q["choices"][i] for i in order]
        out.append(q)
    return out

def fill_practice(g):
    """Practice sets and mock exams get real questions from the goal's own learn quests (the checkup trial)."""
    learn = [(w, t) for (w, _, t) in g["items"] if t.get("kind") == "learn" and t.get("questions")]
    if not learn:
        return
    pool = lambda pred: [q for (w, t) in learn if pred(w) for q in t["questions"]]
    for (w, _, t) in g["items"]:
        title, rng = t["title"].lower(), random.Random(t["id"])
        if t.get("questions") or t.get("kind") not in ("review", "exam", "learn"):
            continue
        if title.startswith("practice set: week"):
            this, past = pool(lambda x: x == w), pool(lambda x: x < w)
            picks = this + rng.sample(past, min(len(past), max(0, 15 - len(this))))
        elif "domain 1 practice set" in title:
            p = pool(lambda x: x < w); picks = rng.sample(p, min(20, len(p)))
        elif title.startswith(("full practice exam", "mock exam")):
            p = pool(lambda x: True); picks = rng.sample(p, min(65 if g["id"] == "aws-saa-c03" else 60, len(p)))
        elif any(k in title for k in ("rapid review", "weak domain", "final light review", "week review")):
            p = pool(lambda x: x <= w) if "week review" in title else pool(lambda x: True); picks = rng.sample(p, min(20, len(p)))
        elif False:
            p = pool(lambda x: True); picks = rng.sample(p, min(20, len(p)))
        else:
            continue
        t["questions"] = copy.deepcopy(picks)

for g in GOALS:
    fill_practice(g)
    for (_, _, t) in g["items"]:
        t["questions"] = shuffled(t.get("questions") or [])

APPLIED = set()
for g in GOALS:
    for (_, _, t) in g["items"]:
        t["explain"] = EXPLAIN.get(t["id"]) or template_explain(t)
        # Scene vocabulary v2: rename old scenes, then apply the per-step review (content_scenes.py).
        for i, st in enumerate(t["explain"]):
            st["scene"] = RENAME.get(st["scene"], st["scene"])
            key = f"{t['id']}:{i}"
            APPLIED.add(key)
            if key in content_scenes.SCENE_FIX:
                fixed = parse_step(content_scenes.SCENE_FIX[key] + ": x")
                st["scene"], st["labels"] = fixed["scene"], fixed["labels"]
            if key in content_scenes.TEXT_FIX:
                st["text"] = parse_step("flow: " + content_scenes.TEXT_FIX[key])["text"]
for key in list(content_scenes.SCENE_FIX) + list(content_scenes.TEXT_FIX):
    tid, idx = key.split(":")
    assert key in APPLIED, f"content_scenes: no step {key}"

for g in GOALS:
    for (_, _, t) in g["items"]:
        for st in t["explain"]:
            assert st["scene"] in SCENES, f"{t['id']}: bad scene {st['scene']}"
            for sentence in st["text"]:
                n = len(sentence.split())
                assert n <= MAX_WORDS, f"{t['id']}: STE sentence too long ({n} words): {sentence}"
        have = {l.get("url") for l in t.get("learn") or []}
        picked = [s for s in content_sources.sources_for(g["id"], t) if s["url"] not in have]
        have |= {s["url"] for s in picked}
        t["learn"] = picked + (t.get("learn") or []) + [r for r in resources(g["id"], t) if r["url"] not in have]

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
    plan = dict(schemaVersion=1, id=g["id"], castle=g["castle"], hero=g["hero"], bonus=g.get("bonus", False), title=g["title"], short=g["short"], color=g["color"], icon=g["icon"],
                deadline=g["deadline"], doneDefinition=g["done"], notes=g["notes"], sources=g["sources"], weeks=wl)
    fn = f"{g['id']}.json"
    with open(os.path.join(OUT, fn), "w") as f:
        json.dump(plan, f, indent=1, ensure_ascii=False)
    index["goals"].append(dict(id=g["id"], castle=g["castle"], hero=g["hero"], bonus=g.get("bonus", False), title=g["title"], short=g["short"], color=g["color"], icon=g["icon"], file=fn,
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

# Content evals: fail the build on errors (see evals.py for the rules).
import subprocess
rc = subprocess.call([sys.executable, os.path.join(os.path.dirname(__file__), "evals.py"), OUT])
if rc != 0:
    sys.exit(rc)
