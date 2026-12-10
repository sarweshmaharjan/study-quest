# Bonus quest line: AI-Native Engineer (researched December 2026).
# Where software engineering is going and what a lead engineer needs to know and practise.
# Every URL below came from a live search result in December 2026, not from memory.
# Keep it complementary to future-proofing (LLM basics, evals, RAG, prompt injection live there).
from content_bonus import mk
from content_sources import L

METR_25 = L("METR: early-2025 AI and experienced open-source developers", "https://metr.org/blog/2025-07-10-early-2025-ai-experienced-os-dev-study/", "blog")
METR_26 = L("METR: 2026 uplift update", "https://metr.org/blog/2026-02-24-uplift-update/", "blog")
DORA = L("DORA 2025: State of AI-assisted Software Development", "https://dora.dev/dora-report-2025/")
SO_25 = L("Stack Overflow Developer Survey 2025: AI results", "https://stackoverflow.blog/2025/07/29/developers-remain-willing-but-reluctant-to-use-ai-the-2025-developer-survey-results-are-here", "blog")
LEADDEV = L("Agents writing and reviewing their own code (LeadDev report)", "https://venturebeat.com/technology/nearly-half-of-surveyed-engineers-and-leaders-say-the-ai-agents-that-write-their-code-also-review-it", "blog")
GH_REVIEW = L("GitHub: agent pull requests are everywhere, how to review them", "https://github.blog/ai-and-ml/generative-ai/agent-pull-requests-are-everywhere-heres-how-to-review-them/", "blog")
BOTTLENECK = L("The review bottleneck: more PRs, slower shipping", "https://dzone.com/articles/ai-code-review-bottlenecks", "blog")
COMP_DEBT = L("Addy Osmani: comprehension debt", "https://addyosmani.com/blog/comprehension-debt/", "blog")
COMP_OREILLY = L("O'Reilly: comprehension debt, the hidden cost of AI code", "https://www.oreilly.com/radar/comprehension-debt-the-hidden-cost-of-ai-generated-code/", "blog")
COMP_PAPER = L("Comprehension debt in GenAI-assisted projects (paper)", "https://arxiv.org/html/2604.13277")
SKILLS = L("Anthropic: how AI assistance impacts coding skill formation", "https://www.anthropic.com/research/AI-assistance-coding-skills", "blog")
SKILLS_PAPER = L("How AI Impacts Skill Formation (paper)", "https://www.arxiv.org/pdf/2601.20245")
SDD_PAPER = L("Spec-driven development: from code to contract (paper)", "https://arxiv.org/html/2602.00180")
SDD_VERCEL = L("What is spec-driven development?", "https://vercel.com/i/spec-driven-development", "blog")
HARNESS = L("Anthropic: effective harnesses for long-running agents", "https://anthropic.com/engineering/effective-harnesses-for-long-running-agents", "blog")
HARNESS_APPS = L("Anthropic: harness design for long-running app development", "https://anthropic.com/engineering/harness-design-long-running-apps", "blog")
HARNESS_PATTERNS = L("Agent harness design: 3 patterns", "https://claude.com/resources/articles/harnessing-claudes-intelligence", "blog")
TRENDS = L("Anthropic: 2026 Agentic Coding Trends Report", "https://resources.anthropic.com/2026-agentic-coding-trends-report")
TRENDS_BLOG = L("Eight trends defining how software gets built in 2026", "https://claude.com/blog/eight-trends-defining-how-software-gets-built-in-2026", "blog")
AGENT_REVIEW = L("Addy Osmani: agentic code review", "https://addyosmani.com/blog/agentic-code-review/", "blog")
PBT = L("Validating AI models and agents with property-based testing", "https://www.infoworld.com/article/4227859/validating-ai-models-and-agents-with-property-based-testing.html", "blog")
TEST_AI = L("Testing AI-generated code", "https://www.sitepoint.com/testing-ai-generated-code/", "blog")
DURABLE = L("Martin Fowler site: long-horizon agents and durable execution", "https://martinfowler.com/articles/durable-execution-agents.html", "blog")
TEMPORAL = L("Temporal docs: durable AI", "https://docs.temporal.io/ai")
MCP_AUTH = L("MCP specification 2026-07-28: authorization", "https://modelcontextprotocol.io/specification/2026-07-28/basic/authorization#token-handling")
MCP_AUTH_EXPLAINED = L("What is MCP authorization? OAuth for AI agents", "https://workos.com/blog/what-is-mcp-authorization", "blog")
AGENT_ID = L("Agent identity and delegated access in MCP systems", "https://aaif.io/blog/agent-identity-and-delegated-access-in-mcp-systems", "blog")
OWASP_AGENTIC = L("OWASP Top 10 for Agentic Applications 2026", "https://genai.owasp.org/top-10-for-agentic-applications-2026/")
OWASP_BLOG = L("OWASP: the benchmark for agentic security", "https://genai.owasp.org/2025/12/09/owasp-top-10-for-agentic-applications-the-benchmark-for-agentic-security-in-the-age-of-autonomous-ai/", "blog")
EU_FAQ = L("European Commission: navigating the AI Act", "https://digital-strategy.ec.europa.eu/en/faqs/navigating-ai-act")
EU_SUMMARY = L("EU AI Act summary after the Digital Omnibus", "https://www.softwareimprovementgroup.com/eu-ai-act-summary/", "blog")
FDA_CDS = L("FDA's revised clinical decision support guidance (2026)", "https://www.cov.com/en/news-and-insights/insights/2026/01/5-key-takeaways-from-fdas-revised-clinical-decision-support-cds-software-guidance", "blog")
EXPERTISE = L("Anthropic: agentic coding and persistent returns to expertise", "https://anthropic.com/research/claude-code-expertise", "blog")
FDE = L("Why the forward-deployed engineer is tech's hottest job", "https://thenewstack.io/why-the-forward-deployed-engineer-is-techs-hottest-job/", "blog")
STAFF = L("How AI is changing my work as a staff+ engineer", "https://leaddev.com/ai/how-ai-is-changing-my-work-as-a-staff-engineer", "blog")
STAFF_2027 = L("The Pragmatic Engineer: the Staff Engineer role in 2027", "https://newsletter.pragmaticengineer.com/p/the-pulse-what-will-the-staff-engineer", "blog")
JUNIOR = L("How do you go from junior to staff when AI writes the code?", "https://www.cio.com/article/4196339/how-do-you-go-from-junior-to-staff-engineer-when-ai-writes-the-code.html", "blog")
SKILLS_FUTURE = L("Skills for the future software profession (2026 roundtables)", "https://arxiv.org/html/2606.21894v1")

AI_NATIVE = mk("ai", "AI-Native Engineering", [
 [  # Stage 1: the shift. Read the evidence, not the hype.
  ("The evidence on AI and productivity", "Quote what the research shows about AI and speed, not the hype.",
   ["METR 2025 trial: experienced developers were 19% slower with AI tools, but believed they were about 20% faster.",
    "METR early-2026 update: developers are likely faster now, but selection effects hide the true size.",
    "DORA 2025: about 90% use AI; AI amplifies a team's strengths and weaknesses and raises throughput with more instability.",
    "Stack Overflow 2025: 84% use or plan to use AI, 46% distrust its accuracy; 'almost right' code is the top frustration."],
   ["perception gap", "amplifier", "throughput", "instability"],
   "Free: time 5 of your own tasks with and without an agent; compare your estimate with the clock.",
   [METR_25, METR_26, DORA, SO_25]),
  ("The bottleneck moved to verification", "Explain why review, not typing, now limits delivery.",
   ["Agents raise the volume and size of code; human reading speed stays the same.",
    "LeadDev 2026: 45% name review capacity as the biggest bottleneck; 67% see larger pull requests.",
    "Only 14% have clear, consistently applied standards for reviewing AI-generated code.",
    "Fix the system: smaller changes, risk-tiered review, automated checks before a human looks."],
   ["review capacity", "risk tier", "verification", "time to first review"],
   "Free: measure median PR size and time to first review on a repo you know for one month.",
   [LEADDEV, BOTTLENECK, GH_REVIEW]),
  ("Comprehension debt", "Spot and pay down the gap between code and understanding.",
   ["Comprehension debt is the gap between how much code exists and how much any human understands.",
    "Unlike technical debt it hides: the code looks clean, so it breeds false confidence.",
    "Storey's triple debt model: technical debt in code, cognitive debt in people, intent debt in missing rationale.",
    "Pay it down: written intent (specs, ADRs), an explanation gate before merge, rotating ownership."],
   ["comprehension debt", "cognitive debt", "intent debt", "explanation gate"],
   "Free: pick one module an agent wrote; explain it from memory, then list what you missed.",
   [COMP_DEBT, COMP_OREILLY, COMP_PAPER]),
  ("Keep your skills while you use AI", "Use AI in a way that builds skill instead of replacing it.",
   ["Anthropic 2026 trial: the AI group scored about 17% lower on a follow-up quiz (50% vs 65%) with no significant time saving.",
    "The biggest drop was in debugging; code reading and concepts also fell.",
    "People who used AI for conceptual questions and explanations kept their mastery.",
    "Delegate skills you already have; learn new ones with AI as a tutor, not a ghostwriter."],
   ["skill formation", "cognitive offloading", "conceptual question", "full delegation"],
   "Free: for your next unfamiliar library, ask the AI only why and how, then write the code yourself.",
   [SKILLS, SKILLS_PAPER]),
 ],
 [  # Stage 2: directing agents
  ("Spec-driven development", "Write a spec an agent can build from and a reviewer can check.",
   ["The spec states intent; code becomes a generated, verifiable artifact.",
    "Three levels: spec-first, spec-anchored (kept up to date) and spec-as-source.",
    "Never jump from spec to code: review the plan, then the tasks, then the code.",
    "A kept spec needs an owner and an update rule, or it drifts from the code."],
   ["spec-first", "spec-anchored", "spec-as-source", "acceptance criteria"],
   "Free: write SPEC.md, PLAN.md and TASKS.md for one small feature before you prompt an agent.",
   [SDD_PAPER, SDD_VERCEL]),
  ("Harness engineering", "Design the environment that keeps an agent on track for hours.",
   ["A harness is the scaffolding around a model: tools, context, feedback loops, checks and hand-off artifacts.",
    "Long tasks span many context windows; each session leaves artifacts (progress file, tests) for the next.",
    "Separate the agent that does the work from the agent that judges it, and tune the judge to be skeptical.",
    "A harness encodes assumptions about what the model cannot do; remove scaffolding as models improve."],
   ["harness", "handoff artifact", "evaluator", "feedback loop"],
   "Free: add a progress file and one test command to a repo so an agent can resume in a new session.",
   [HARNESS, HARNESS_APPS, HARNESS_PATTERNS]),
  ("Orchestrating parallel agents", "Split work into a task graph that several agents can run safely.",
   ["Break work into a task graph with clear dependencies, not a flat checklist.",
    "Give each agent an isolated workspace (branch or worktree) and its own area of files.",
    "Ask for verifiers and tests before code, so each agent has a target.",
    "Merge through one integration step that runs the full test suite."],
   ["task graph", "worktree", "integration step", "verifier"],
   "Free: split one feature into 3 independent tasks and run them as parallel agent sessions.",
   [TRENDS, TRENDS_BLOG]),
  ("Reviewing agent code", "Run a review process that scales with agent output.",
   ["Keep changes small: large AI pull requests fail first review far more often.",
    "Layer the review: tests, static analysis, security scans, independent AI review, then a human by risk.",
    "Never let the agent that wrote the code be its only reviewer.",
    "Review intent first: does the change match the spec and the ticket?"],
   ["independent review", "layered review", "size limit", "intent"],
   "Free: write a one-page review policy: size limits, risk tiers and who must approve.",
   [AGENT_REVIEW, GH_REVIEW, LEADDEV]),
 ],
 [  # Stage 3: verify and operate agents
  ("Tests as the oracle", "Use property-based and mutation testing to check code you did not write.",
   ["Write acceptance criteria before the prompt: the test oracle must be something the coding model does not control.",
    "Property-based tests check an invariant over many generated inputs (Hypothesis, fast-check).",
    "Mutation testing plants small faults; each surviving mutant marks a weak test.",
    "Watch for agents that edit or delete tests to make them pass."],
   ["test oracle", "property-based testing", "mutation score", "invariant"],
   "Free: add 2 property tests and one mutation run to a module an agent wrote.",
   [PBT, TEST_AI]),
  ("Durable execution for agents", "Keep long-running agents correct through crashes and long waits.",
   ["Agent loops that run for hours or days meet crashes, timeouts, deploys and waits for people.",
    "Durable execution records each step in an event history and resumes after a failure.",
    "Make side effects idempotent; run LLM and tool calls as recorded activities.",
    "A human approval becomes a durable wait, not a blocked process."],
   ["durable execution", "event history", "activity", "idempotency key"],
   "Free: sketch an agent that waits two days for approval; mark each step that must not run twice.",
   [DURABLE, TEMPORAL]),
  ("Agent identity and delegated access", "Give agents scoped, auditable access instead of shared keys.",
   ["Treat each agent action as delegated user access, never as blanket agent access.",
    "Interactive agents use user-delegated OAuth (authorization code + PKCE); headless agents use their own workload identity.",
    "Exchange tokens for downstream calls (RFC 8693) instead of passing the raw user token.",
    "MCP authorization (2026-07-28 spec) uses OAuth 2.1 with audience-bound tokens for one server."],
   ["delegated access", "PKCE", "token exchange", "audience-bound token"],
   "Free: draw the token path for an agent that reads a user's tickets and posts a comment.",
   [MCP_AUTH, MCP_AUTH_EXPLAINED, AGENT_ID]),
  ("OWASP Top 10 for agentic apps", "Threat-model an agent with the OWASP agentic list.",
   ["ASI01 Agent Goal Hijack and ASI02 Tool Misuse: untrusted input redirects goals or tools.",
    "ASI03 Identity and Privilege Abuse, ASI04 Agentic Supply Chain, ASI05 Unexpected Code Execution.",
    "ASI06 Memory and Context Poisoning, ASI07 Insecure Inter-Agent Communication, ASI08 Cascading Failures.",
    "ASI09 Human-Agent Trust Exploitation, ASI10 Rogue Agents. Start with least privilege and a human gate on irreversible actions."],
   ["goal hijack", "tool misuse", "memory poisoning", "least privilege"],
   "Free: threat-model one agent you use: list its tools, its data and the worst action each tool allows.",
   [OWASP_AGENTIC, OWASP_BLOG]),
 ],
 [  # Stage 4: your career and context
  ("AI rules in regulated domains", "Know which AI rules touch work in health care and in the EU.",
   ["The EU AI Act applies where outputs are used in the EU; obligations depend on the risk tier.",
    "Article 50 transparency duties apply from 2 Aug 2026; stand-alone high-risk (Annex III) moved to 2 Dec 2027, product-embedded (Annex I) to 2 Aug 2028.",
    "US FDA: clinical decision support stays outside device rules only if it meets four criteria, including that a clinician can independently review the basis.",
    "FDA relaxed parts of its CDS guidance in January 2026, while many US states pass their own health-AI laws."],
   ["risk tier", "transparency duty", "high-risk", "clinical decision support"],
   "Free: classify 3 AI features you know by EU AI Act risk tier and by the FDA CDS criteria.",
   [EU_FAQ, EU_SUMMARY, FDA_CDS]),
  ("Problem understanding beats typing", "Grow the skills agents reward: domain, product and customer sense.",
   ["Anthropic's study of about 400,000 Claude Code sessions: people decide what to build; the agent decides how.",
    "Success depended on how well a person understood the problem, not on coding training.",
    "Forward-deployed engineers sit with customers and turn models into working outcomes; postings rose sharply in 2026.",
    "Deep domain knowledge (for example eligibility and claims workflows) is leverage that an agent cannot supply."],
   ["problem framing", "forward-deployed engineer", "domain knowledge", "outcome"],
   "Free: write the problem statement, users and success metric for one feature before any code.",
   [EXPERTISE, FDE]),
  ("Staff+ and juniors in the agent era", "Lead a team where agents write much of the code.",
   ["Execution is no longer the bottleneck; verification and clear specs are.",
    "Staff+ work moves to standards, safe agent infrastructure and explicit definitions of done (SLOs, rollback).",
    "Junior hiring fell, but cutting the pipeline creates a future senior shortage; build it on purpose.",
    "Teach juniors with agents: larger well-specified tasks, an explanation before merge, reviews as lessons."],
   ["definition of done", "talent pipeline", "verification", "agent infrastructure"],
   "Free: write a one-page onboarding plan for a junior that uses agents but builds judgment.",
   [STAFF, STAFF_2027, JUNIOR]),
  ("Capstone: your AI-native operating model", "Write the operating model you would propose to a team.",
   ["Personal: which tasks you delegate, which you learn, and how you verify.",
    "Team: spec template, PR size limit, review tiers and test oracle rules.",
    "Safety: agent permissions, secrets, human gates and audit.",
    "Measure: time to first review, change failure rate, incidents and comprehension checks."],
   ["operating model", "review policy", "agent permissions", "change failure rate"],
   "Free: publish a 2-page AI-native operating model for a generic team (no client names).",
   [DORA, TRENDS, SKILLS_FUTURE]),
 ],
])

# Explanation steps: "scene[LABELS]: sentence. sentence." ASD-STE100: 25 words max, active voice, present tense.
EXPLAIN = {
 "ai-01": [
  "versus[FELT SPEED, MEASURED]: In METR's 2025 trial, experienced developers expected a 24% speedup. The clock showed them 19% slower with AI tools.",
  "layers[TEAM, AI, DELIVERY]: DORA calls AI an amplifier. It magnifies what a team already does well and what it already does badly.",
  "scale[THROUGHPUT, STABILITY]: AI adoption raises delivery throughput. DORA also links it to more instability when tests and small batches are weak.",
  "gate[SPEED CLAIM, MEASUREMENT, DECISION]: A lead lets a speed claim into a decision only with a measurement behind it. A self-reported gain does not pass.",
 ],
 "ai-02": [
  "surge[AGENT PRS, REVIEWERS]: Agents open more and larger pull requests. Reviewer capacity stays flat, so review becomes the new queue.",
  "queue[AGENTS, REVIEW QUEUE, REVIEWER]: Work now waits in review, not in coding. A lead tracks time to first review, not the commit count.",
  "gate[CHANGE, RISK TIER, MERGE]: Route each change by its risk tier. Automated checks clear low-risk changes; high-risk changes get a deep human review.",
 ],
 "ai-03": [
  "versus[TECH DEBT, COMPREHENSION]: Technical debt slows you with friction. Comprehension debt hides, because the code looks clean but nobody can explain it.",
  "layers[CODE, PEOPLE, INTENT]: Storey's triple debt model has three layers. Technical debt lives in code, cognitive debt in people, intent debt in missing rationale.",
  "gate[AI CODE, EXPLAIN, MERGE]: An explanation gate asks the author to explain the change before merge. If nobody can explain it, it does not merge.",
 ],
 "ai-04": [
  "versus[DELEGATE, ASK WHY]: Full delegation finished the task but lowered quiz scores. A conceptual question kept understanding high.",
  "scale[SPEED, MASTERY]: In Anthropic's trial, the AI group finished about two minutes faster, which is not significant. It scored about 17% lower on the quiz.",
  "branch[NEW TASK, KNOWN SKILL, NEW SKILL]: Sort each task first. Delegate a known skill to the agent, and use AI as a tutor for a new skill.",
 ],
 "ai-05": [
  "sequence[SPEC, PLAN, TASKS, CODE]: Review each artifact before you start the next one. An error costs less to fix in the plan than in the code.",
  "scale[RIGOR, UPKEEP]: Spec-as-source gives the most control and needs the most upkeep. Pick the lowest level that the risk needs, often spec-first.",
  "gate[CODE, SPEC CHECK, MERGE]: A check compares the code with the acceptance criteria in the spec. If they disagree, the merge stops.",
 ],
 "ai-06": [
  "loop[PLANNER, GENERATOR, EVALUATOR]: Anthropic's long-running harness uses a planner, a generator and an evaluator. The loop repeats until the evaluator accepts the work.",
  "flow[SESSION 1, SESSION 2, PROGRESS FILE]: Each session starts with no memory. The previous session leaves a progress file and tests, and the next session reads them first.",
  "versus[SELF-GRADE, EVALUATOR]: A model is lenient when it grades its own work. A separate, skeptical evaluator finds more defects.",
 ],
 "ai-07": [
  "fanout[LEAD, TASK GRAPH, AGENT, RESULTS]: The lead splits work into a task graph. Independent tasks run on agents at the same time, and results return in any order.",
  "sequence[VERIFIER, CODE, TESTS PASS]: Each agent writes the verifier first. The code then has a target, and the agent stops when the tests pass.",
  "gate[RESULTS, FULL SUITE, MAIN]: Results merge through one integration step. The full test suite decides what reaches the main branch.",
 ],
 "ai-08": [
  "layers[TESTS, SCANS, AI REVIEW, HUMAN]: Each layer catches a different class of defect. The human layer reviews intent and risk, not style.",
  "versus[SAME AGENT, INDEPENDENT]: An agent that reviews its own code repeats its own blind spots. An independent review uses different context and finds more.",
  "scale[PR SIZE, REVIEW DEPTH]: Reviewers skim large changes. A size limit keeps each review deep enough to catch logic errors.",
 ],
 "ai-09": [
  "fanout[PROPERTY, GENERATOR, INPUT, FAILURES]: A property-based test generates many inputs and checks one invariant on each. A failing input comes back as a small example.",
  "gate[MUTANT, TEST SUITE, SURVIVOR]: Mutation testing plants small faults in the code. A strong test suite stops them, and each survivor marks a weak test.",
  "versus[COVERAGE, MUTATION SCORE]: Coverage shows which lines ran. The mutation score shows whether the tests notice wrong behavior.",
 ],
 "ai-10": [
  "loop[LLM CALL, TOOL, RECORD]: Each agent step runs as an activity, and its result goes into the event history. After a crash, the workflow replays the history and continues.",
  "flow[AGENT, HUMAN, REQUEST, APPROVAL]: The agent asks a human for approval and waits durably. The wait survives restarts and deploys, even for days.",
  "dedupe[TOOL CALL, IDEMPOTENCY KEY]: A retry after a crash can repeat a side effect. An idempotency key makes the repeat harmless.",
 ],
 "ai-11": [
  "flow[AGENT, AUTH SERVER, CONSENT, TOKEN]: The user consents, and the authorization server returns a scoped token. The agent never holds the user's password.",
  "gate[TOKEN, MCP SERVER, TOOL]: The authorization server binds each token to one MCP server audience. A token for one server fails on another.",
  "sequence[USER, AGENT, SUBAGENT, API]: Each hop uses token exchange to get a narrower token. Audit logs then show which user each agent acted for, through delegated access.",
 ],
 "ai-12": [
  "versus[DATA, INSTRUCTION]: Goal hijack happens when an agent treats untrusted data as an instruction. Keep the two in separate channels.",
  "gate[AGENT, POLICY, TOOL]: Least privilege limits which tools an agent can call. A human gate stops each irreversible action.",
  "sequence[AGENT A, AGENT B, AGENT C]: In a chain, one hallucination flows into the next agent. Validate output at each hand-off to stop a cascading failure.",
 ],
 "ai-13": [
  "branch[AI SYSTEM, PROHIBITED, HIGH-RISK, LIMITED, MINIMAL]: The EU AI Act puts each AI system in one risk tier. The tier decides the obligations.",
  "sequence[AUG 2026, DEC 2027, AUG 2028]: Transparency duties apply from August 2026. High-risk rules follow in December 2027 for stand-alone systems and August 2028 for products.",
  "gate[CDS SOFTWARE, 4 CRITERIA, NON-DEVICE]: Clinical decision support avoids FDA device rules only when it meets all four criteria. A clinician must be able to review the basis independently.",
 ],
 "ai-14": [
  "versus[WHAT, HOW]: People decide what to build, and the agent decides how. Your judgment adds the most value in the what.",
  "flow[CUSTOMER, ENGINEER, PROBLEM, OUTCOME]: A forward-deployed engineer works inside the customer's workflow. The engineer returns a working outcome, not a feature list.",
  "growth[YEARS]: Domain knowledge compounds over time. An agent writes code fast, but it cannot supply years of context about your users.",
 ],
 "ai-15": [
  "versus[EXECUTION, VERIFICATION]: Agents make execution cheap. Staff+ value moves to verification, standards and safe agent infrastructure.",
  "sequence[SPEC, AGENT, EXPLAIN, MERGE]: A junior specs the task, runs the agent and explains the result before merge. Each step builds judgment.",
  "growth[YEARS]: Seniors grow from juniors over years. A team that stops hiring juniors today has a thin talent pipeline later.",
 ],
 "ai-16": [
  "layers[PERSONAL, TEAM, SAFETY, METRICS]: The operating model has four layers. Each layer states rules that a reviewer can check.",
  "loop[MEASURE, ADJUST, RUN]: Review the model each quarter. Measure time to first review, change failure rate and incidents, then adjust the rules.",
 ],
}
