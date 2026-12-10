"""Content evals for Study Quest plans.

Runs automatically at the end of build.py and in CI (knowledge repo). Exit code 1 on any ERROR.

  python3 tools/plangen/evals.py StudyQuest/Resources/Plans            # rule-based evals (fast, free)
  python3 tools/plangen/evals.py StudyQuest/Resources/Plans --online   # + check hand-picked links respond
  python3 tools/plangen/evals.py StudyQuest/Resources/Plans --llm 20   # + Claude grades 20 random explanations
                                                                        #   (needs ANTHROPIC_API_KEY; costs a few cents)

Checks (ERROR blocks the build, WARN is reported):
  schedule   every scheduled day has exactly one quest; bonus lines are ordered
  shape      required fields, 2-4 key points, 1+ terms, 1-4 explanation steps, 1-3 sentences per step
  STE        sentences <= 25 words; flags passive voice, future tense, idioms, vague words
  level      explanation uses at least one of the topic's terms (Lead Engineer precision)
  coverage   explanation and key points overlap (the explanation teaches the topic, not something else)
  scenes     valid v2 scene names, label count per scene, alternatives never drawn as a sequence, labels <= 16 chars
  quiz       4 choices max/2 min, answer index valid, explanation present
  links      https only; hand-picked links on an allowlist of domains (no random blogs)
  safety     no names from your private blocklist (blocklist.local.txt), no patient-data words, in the plans
             AND in the repo's own docs and code (README, CLAUDE.md, tools, Swift), since both repos are public
  secrets    no API keys, tokens or private keys in any text file of the repo (always on, CI included)

  python3 tools/plangen/evals.py --repo-only    # just the repo scan (names + secrets): the pre-commit hook runs this
  exam       certification lines: every exam-guide objective in blueprint.py is taught by a learn quest,
             every learn quest has written questions, practice/mock quests are filled, answer slots are not biased
"""

import glob, json, os, random, re, sys, urllib.request

SCENES = {"flow", "sequence", "branch", "gate", "versus", "fanout", "surge", "dedupe", "loop", "layers",
          "cache", "queue", "split", "growth", "scale"}
# Label count per scene (min, max). growth takes one axis label or 2-5 bar labels.
LABELS = {"flow": (3, 4), "sequence": (2, 5), "branch": (3, 5), "gate": (2, 3), "versus": (2, 2), "fanout": (3, 4),
          "surge": (2, 2), "dedupe": (2, 2), "loop": (2, 4), "layers": (2, 4), "cache": (2, 3), "queue": (2, 4),
          "split": (3, 3), "growth": (1, 5), "scale": (2, 2)}
# Outcomes that exclude each other. Drawing them in order teaches the wrong model.
ALTERNATIVES = [{"END_TURN", "TOOL_USE", "MAX_TOKENS", "STOP_SEQUENCE", "PAUSE_TURN", "REFUSAL"},
                {"STANDARD", "IA", "GLACIER IR", "DEEP ARCHIVE", "INTELLIGENT-TIERING"},
                {"BACKUP", "PILOT LIGHT", "WARM", "WARM STANDBY", "ACTIVE"},
                {"RESUME", "FORK"}, {"TTL", "EVENT", "VERSIONED KEY"}]
# Words a scene must never invent: they belong in labels, not in Swift.
CHECK_WORDS = re.compile(r"\b(\w+) means\b.*\b(\w+) means\b", re.I)
MAX_WORDS = 25
# Client/employer-internal names to block are NOT kept in this file (it is public in the knowledge repo).
# Put one regex per line in tools/plangen/blocklist.local.txt (gitignored) or point STUDYQUEST_BLOCKLIST at a file.
def _load_blocklist():
    path = os.environ.get("STUDYQUEST_BLOCKLIST") or os.path.join(os.path.dirname(__file__), "blocklist.local.txt")
    try:
        with open(path) as f:
            return [line.strip() for line in f if line.strip() and not line.startswith("#")]
    except OSError:
        return []

BANNED_NAMES = _load_blocklist()
PATIENT_WORDS = [r"\bpatient name\b", r"\bdate of birth\b", r"\bssn\b", r"\bmrn\b"]
IDIOMS = ["piece of cake", "at the end of the day", "low-hanging fruit", "move the needle", "boil the ocean",
          "silver bullet", "game changer", "rule of thumb"]
VAGUE = [r"\bvery\b", r"\breally\b", r"\bbasically\b", r"\bsimply\b", r"\bjust\b", r"\bthings\b", r"\bstuff\b", r"\betc\b"]
PASSIVE = re.compile(r"\b(is|are|was|were|be|been|being)\s+(\w+ed|built|done|made|sent|kept|held|given|taken|shown|written|run)\b", re.I)
FUTURE = re.compile(r"\bwill\b", re.I)
LINK_DOMAINS = ["docs.claude.com", "aws.amazon.com/blogs/", "platform.claude.com", "code.claude.com", "youtube.com/watch?v=", "anthropic.com", "anthropic.skilljar.com", "modelcontextprotocol.io",
                "docs.aws.amazon.com", "skillbuilder.aws", "genai.owasp.org", "c4model.com", "arc42.org",
                "hellointerview.com", "ird.gov.np", "ssf.gov.np", "nepalstock.com", "sebon.gov.np", "nrb.org.np",
                "google.com/search", "youtube.com/results",
                # AI-native line (Dec 2026): research, standards bodies and engineering publications
                "metr.org", "dora.dev", "stackoverflow.blog", "arxiv.org", "claude.com/", "github.blog", "addyosmani.com",
                "oreilly.com/radar", "martinfowler.com", "docs.temporal.io", "workos.com/blog", "aaif.io", "vercel.com/i/",
                "infoworld.com", "sitepoint.com", "dzone.com", "venturebeat.com", "digital-strategy.ec.europa.eu",
                "softwareimprovementgroup.com", "cov.com", "thenewstack.io", "leaddev.com", "pragmaticengineer.com", "cio.com",
                # Wealth Builder line (Dec 2026): Nepal regulators, budget briefs, financial press, negotiation research
                "myrepublica.nagariknetwork.com", "thehimalayantimes.com", "sharesansar.com", "nepalsaas.com",
                "kharchapatra.com", "nbsm.com.np", "ekantipur.com", "pioneerlaw.com", "kathmandupost.com", "b360nepal.com",
                "mondaq.com", "anderson-review.ucla.edu", "pon.harvard.edu", "builtin.com"]
TEMPLATE_KINDS = {"lab", "review", "exam"}


class Report:
    def __init__(self):
        self.errors, self.warns, self.checked = [], [], 0

    def err(self, tid, msg):
        self.errors.append(f"ERROR {tid}: {msg}")

    def warn(self, tid, msg):
        self.warns.append(f"WARN  {tid}: {msg}")


def words(text):
    return re.findall(r"[a-z0-9_]+", text.lower())


def sentences_of(topic):
    for st in topic.get("explain") or []:
        for s in st.get("text", []):
            yield s


def check_topic(r, goal, t):
    tid = t.get("id", "?")
    r.checked += 1
    for f in ["id", "title", "depth", "outcome", "keyPoints", "terms", "build"]:
        if not t.get(f):
            r.err(tid, f"missing field '{f}'")
    kp_max = 5 if t.get("depth") == "deep" else 4
    if not 2 <= len(t.get("keyPoints", [])) <= kp_max and t.get("kind") not in TEMPLATE_KINDS:
        r.warn(tid, f"{len(t.get('keyPoints', []))} key points (want 2-{kp_max})")
    if t.get("depth") not in ("intro", "working", "deep"):
        r.err(tid, f"bad depth '{t.get('depth')}'")

    # explanation shape + scenes
    steps = t.get("explain") or []
    if not steps:
        r.err(tid, "no explanation")
    if len(steps) > 4:
        r.warn(tid, f"{len(steps)} explanation steps (want 1-4: short attention)")
    for i, st in enumerate(steps, 1):
        if st.get("scene") not in SCENES:
            r.err(tid, f"step {i}: unknown scene '{st.get('scene')}'")
        labels = st.get("labels") or []
        lo, hi = LABELS.get(st.get("scene"), (2, 4))
        if labels and not lo <= len(labels) <= hi:
            r.err(tid, f"step {i}: {st.get('scene')} takes {lo}-{hi} labels, got {len(labels)}")
        up = {l.upper() for l in labels or []}
        if st.get("scene") in ("sequence", "loop", "layers") and any(len(up & alt) >= 2 for alt in ALTERNATIVES):
            r.err(tid, f"step {i}: labels are alternatives, but '{st.get('scene')}' draws them in order; use branch")
        if st.get("scene") in ("sequence", "loop") and CHECK_WORDS.search(" ".join(st.get("text") or [])):
            r.warn(tid, f"step {i}: text defines alternatives ('X means... Y means'); consider branch or versus")
        for l in labels:
            if len(l) > 16:
                r.warn(tid, f"step {i}: label '{l}' longer than 16 chars (crowds the scene)")
        if not 1 <= len(st.get("text", [])) <= 3:
            r.err(tid, f"step {i}: {len(st.get('text', []))} sentences (want 1-3)")

    # STE rules
    for s in sentences_of(t):
        n = len(s.split())
        if n > MAX_WORDS:
            r.err(tid, f"sentence has {n} words (> {MAX_WORDS}): {s}")
        low = s.lower()
        if PASSIVE.search(s):
            r.warn(tid, f"passive voice? '{PASSIVE.search(s).group(0)}' in: {s}")
        if FUTURE.search(s):
            r.warn(tid, f"future tense ('will') in: {s}")
        for idiom in IDIOMS:
            if idiom in low:
                r.err(tid, f"idiom '{idiom}' in: {s}")
        for v in VAGUE:
            m = re.search(v, low)
            if m:
                r.warn(tid, f"vague word '{m.group(0)}' in: {s}")

    # level + coverage (skip short template quests)
    if t.get("kind") not in TEMPLATE_KINDS and steps:
        text = " ".join(sentences_of(t)).lower() + " " + " ".join(l.lower() for st in steps for l in (st.get("labels") or []))
        if not any(term.lower() in text for term in t.get("terms", [])):
            r.warn(tid, "explanation uses none of the topic's terms (too generic for Lead Engineer level)")
        kp = set(w for w in words(" ".join(t.get("keyPoints", []))) if len(w) > 4)
        ex = set(w for w in words(text) if len(w) > 4)
        overlap = len(kp & ex) / max(len(kp), 1)
        if overlap < 0.15:
            r.warn(tid, f"explanation shares only {overlap:.0%} of key-point vocabulary (off-topic?)")

    # quiz
    for q in t.get("questions") or []:
        ch = q.get("choices", [])
        if not 2 <= len(ch) <= 4:
            r.err(tid, f"quiz has {len(ch)} choices")
        if not 0 <= q.get("answer", -1) < len(ch):
            r.err(tid, "quiz answer index out of range")
        if not q.get("why"):
            r.err(tid, "quiz answer has no explanation")
        if len({c.strip().lower() for c in ch}) != len(ch):
            r.err(tid, f"quiz has duplicate choices: {q.get('q', '')[:60]}")

    # links
    for l in t.get("learn") or []:
        url = l.get("url")
        if not url:
            continue
        if not url.startswith("https://"):
            r.err(tid, f"non-https link {url}")
        if not any(d in url for d in LINK_DOMAINS):
            r.warn(tid, f"link outside the allowlist: {url}")

    # safety
    blob = json.dumps(t).lower()
    for pat in BANNED_NAMES:
        if re.search(pat, blob):
            r.err(tid, f"client/employer-internal name matched /{pat}/")
    for pat in PATIENT_WORDS:
        if re.search(pat, blob):
            r.err(tid, f"patient-data word matched /{pat}/")


REPO_EXTS = {".md", ".py", ".swift", ".json", ".yml", ".yaml", ".txt", ".plist", ".xcprivacy", ".entitlements",
             ".pbxproj", ".sh", ".env", ".cfg", ".toml", ".ini", ""}
# Credentials that must never be committed. Patterns match the real formats, not the words "API key".
SECRETS = {
    "Anthropic API key": r"sk-ant-[A-Za-z0-9_\-]{20,}",
    "OpenAI API key": r"\bsk-(?:proj-)?[A-Za-z0-9]{32,}",
    "AWS access key id": r"\b(?:AKIA|ASIA)[0-9A-Z]{16}\b",
    "AWS secret key": r"(?i)aws_secret_access_key\s*[=:]\s*['\"]?[A-Za-z0-9/+]{40}",
    "GitHub token": r"\b(?:ghp|gho|ghs|ghr|ghu)_[A-Za-z0-9]{30,}|\bgithub_pat_[A-Za-z0-9_]{40,}",
    # Split so this file never contains a key header itself. Covers PEM, OpenSSH and Apple .p8 keys.
    "private key": "-----" + r"BEGIN (?:RSA |EC |OPENSSH |DSA |PGP |ENCRYPTED )?PRIVATE" + " KEY-----",
    "Slack token": r"\bxox[baprs]-[A-Za-z0-9-]{10,}",
    "Google API key": r"\bAIza[0-9A-Za-z_\-]{35}\b",
    "JWT": r"\beyJ[A-Za-z0-9_\-]{10,}\.eyJ[A-Za-z0-9_\-]{10,}\.[A-Za-z0-9_\-]{10,}",
}
SKIP_DIRS = {".git", "__pycache__", "DerivedData", "build", "xcuserdata", "Assets.xcassets"}


def check_repo_names(r):
    """Secrets (always) and blocklisted names (where blocklist.local.txt exists: your Mac, so the names
    never leave it) anywhere in the repo's text files: docs, tools, app code, not only in plans."""
    root = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
    me = os.path.abspath(os.environ.get("STUDYQUEST_BLOCKLIST") or os.path.join(os.path.dirname(__file__), "blocklist.local.txt"))
    for d, dirs, files in os.walk(root):
        dirs[:] = [x for x in dirs if x not in SKIP_DIRS]
        for fn in files:
            path = os.path.join(d, fn)
            if os.path.splitext(fn)[1] not in REPO_EXTS or os.path.abspath(path) == me:
                continue
            try:
                text = open(path, encoding="utf-8", errors="ignore").read().lower()
            except OSError:
                continue
            rel = os.path.relpath(path, root)
            for pat in BANNED_NAMES:
                if re.search(pat, text):
                    r.err(rel, f"client/employer-internal name matched /{pat}/")
            raw = open(path, encoding="utf-8", errors="ignore").read()
            for what, pat in SECRETS.items():
                if re.search(pat, raw):
                    r.err(rel, f"looks like a committed secret ({what}). Remove it and rotate the key.")


def check_schedule(r, plans):
    grid = {}
    for g in plans:
        if g.get("bonus"):
            stages = [w["week"] for w in g["weeks"]]
            if stages != sorted(stages):
                r.err(g["id"], "bonus stages out of order")
            continue
        for w in g["weeks"]:
            for d in w["days"]:
                key = (w["week"], d["weekday"])
                if key in grid:
                    r.err(g["id"], f"week {key[0]} day {key[1]} clashes with {grid[key]}")
                grid[key] = d["topic"]["id"]
    if plans and grid:
        weeks = max(k[0] for k in grid)
        missing = [(w, d) for w in range(1, weeks + 1) for d in range(1, 8) if (w, d) not in grid]
        if missing:
            r.err("schedule", f"{len(missing)} empty days, first {missing[:3]}")


def topic_text(t):
    parts = [t["title"], t.get("outcome", ""), *t.get("keyPoints", []), *t.get("terms", [])]
    for q in t.get("questions") or []:
        parts += [q["q"], *q["choices"], q["why"]]
    for st in t.get("explain") or []:
        parts += st.get("text", [])
    return "\n".join(parts)


def check_exam(r, plans):
    sys.path.insert(0, os.path.dirname(__file__))
    from blueprint import BLUEPRINTS
    for g in plans:
        bp = BLUEPRINTS.get(g["id"])
        if not bp:
            continue
        topics = [d["topic"] for w in g["weeks"] for d in w["days"]]
        learn = [t for t in topics if t.get("kind") in ("learn", "lab")]
        texts = [topic_text(t) for t in learn]
        covered = total = 0
        for dom, objs in bp.items():
            for name, pats in objs.items():
                total += 1
                if any(re.search(p, tx) for tx in texts for p in pats):
                    covered += 1
                else:
                    r.err(g["id"], f"exam objective not taught: [{dom}] {name}")
        for t in topics:
            if t.get("kind") == "learn" and not t.get("questions"):
                r.err(t["id"], "certification learn quest has no written questions")
            title = t["title"].lower()
            if (title.startswith(("practice set", "full practice exam", "mock exam")) or "practice set" in title) and len(t.get("questions") or []) < 10:
                r.err(t["id"], f"practice/mock quest has only {len(t.get('questions') or [])} questions (want 10+)")
        answers = [q["answer"] for t in topics if t.get("kind") == "learn" for q in t.get("questions") or []]
        if answers:
            top = max(answers.count(i) for i in set(answers)) / len(answers)
            if top > 0.4:
                r.warn(g["id"], f"{top:.0%} of answers sit in one slot (guessable); shuffle choices")
        n = len(answers)
        print(f"EXAM  {g['id']}: {covered}/{total} exam-guide objectives taught · {n} written questions")


def check_links_online(r, plans):
    seen = set()
    for g in plans:
        for w in g["weeks"]:
            for d in w["days"]:
                for l in d["topic"].get("learn") or []:
                    url = l.get("url") or ""
                    if not url or "google.com/search" in url or "youtube.com/results" in url or url in seen:
                        continue
                    seen.add(url)
                    try:
                        req = urllib.request.Request(url, method="HEAD", headers={"User-Agent": "study-quest-evals"})
                        code = urllib.request.urlopen(req, timeout=10).status
                        if code >= 400:
                            r.err(d["topic"]["id"], f"link returns {code}: {url}")
                    except Exception as e:  # noqa: BLE001
                        r.warn(d["topic"]["id"], f"link check failed ({e.__class__.__name__}): {url}")


LLM_RUBRIC = """You review study content for a senior software engineer preparing to become a Lead Engineer.
Grade the EXPLANATION against the KEY POINTS. Reply with JSON only:
{"accuracy": 1-5, "level": 1-5, "ste": 1-5, "coverage": 1-5, "issues": ["short issue", ...]}
accuracy: every claim is technically correct (5 = no errors).
level: precise enough for a Lead Engineer, not simplified for beginners (5 = right level).
ste: ASD-STE100 style: short sentences, active voice, one idea per sentence, consistent terms.
coverage: the explanation teaches the key points (5 = all of them)."""


def llm_eval(r, plans, n):
    try:
        import anthropic  # pip install anthropic
    except ImportError:
        print("LLM eval skipped: pip install anthropic"); return
    if not os.environ.get("ANTHROPIC_API_KEY"):
        print("LLM eval skipped: set ANTHROPIC_API_KEY"); return
    client = anthropic.Anthropic()
    topics = [d["topic"] for g in plans for w in g["weeks"] for d in w["days"] if d["topic"].get("kind") not in TEMPLATE_KINDS]
    sample = random.sample(topics, min(n, len(topics)))
    scores = []
    for t in sample:
        body = (f"TOPIC: {t['title']}\nKEY POINTS:\n- " + "\n- ".join(t["keyPoints"]) +
                "\nEXPLANATION:\n" + "\n".join(" ".join(st["text"]) for st in t["explain"]))
        msg = client.messages.create(model=os.environ.get("EVAL_MODEL", "claude-sonnet-5-5"), max_tokens=400,
                                     system=LLM_RUBRIC, messages=[{"role": "user", "content": body}])
        try:
            g = json.loads(re.search(r"\{.*\}", msg.content[0].text, re.S).group(0))
        except Exception:  # noqa: BLE001
            r.warn(t["id"], "LLM grader returned unparsable output"); continue
        scores.append(g)
        low = {k: g[k] for k in ("accuracy", "level", "ste", "coverage") if g.get(k, 5) < 4}
        if g.get("accuracy", 5) <= 2:
            r.err(t["id"], f"LLM: accuracy {g['accuracy']}/5: {'; '.join(g.get('issues', []))}")
        elif low:
            r.warn(t["id"], f"LLM: {low}: {'; '.join(g.get('issues', []))}")
    if scores:
        avg = {k: sum(s.get(k, 0) for s in scores) / len(scores) for k in ("accuracy", "level", "ste", "coverage")}
        print("LLM averages over", len(scores), "topics:", {k: round(v, 2) for k, v in avg.items()})


def main():
    args = sys.argv[1:]
    if "--repo-only" in args:
        r = Report()
        check_repo_names(r)
        for line in r.errors:
            print(line)
        print(f"REPO SCAN: {len(r.errors)} errors")
        sys.exit(1 if r.errors else 0)
    folder = args[0] if args and not args[0].startswith("--") else "StudyQuest/Resources/Plans"
    plans = []
    for f in sorted(glob.glob(os.path.join(folder, "*.json"))):
        if os.path.basename(f) == "index.json":
            continue
        plans.append(json.load(open(f)))
    r = Report()
    check_repo_names(r)
    check_schedule(r, plans)
    check_exam(r, plans)
    for g in plans:
        for w in g["weeks"]:
            for d in w["days"]:
                check_topic(r, g, d["topic"])
    if "--online" in args:
        check_links_online(r, plans)
    if "--llm" in args:
        i = args.index("--llm")
        llm_eval(r, plans, int(args[i + 1]) if i + 1 < len(args) else 10)

    for line in r.errors + r.warns:
        print(line)
    print(f"\nEVALS: {r.checked} topics · {len(r.errors)} errors · {len(r.warns)} warnings")
    sys.exit(1 if r.errors else 0)


if __name__ == "__main__":
    main()
