# Claude Certified Architect - Foundations (CCAR-F) prep. 16 sessions, weeks 1-8, Mon + Thu.
# Domain weights per third-party summaries of the official guide (verify against the official PDF):
# Agentic architecture 27, Claude Code 20, Prompting/structured output 20, Tools/MCP 18, Context/reliability 15.

DOCS = "https://docs.claude.com"
ACADEMY = "https://anthropic.skilljar.com"

T = []  # (week, weekday, topic dict)

def t(week, wd, id, title, depth, outcome, points, terms, build, learn, questions=None, explain=None, kind="learn", domain=""):
    T.append((week, wd, dict(id=id, title=title, depth=depth, outcome=outcome, keyPoints=points, terms=terms,
                             build=build, learn=learn, questions=questions or [], explainPrompt=explain or f"Explain {title.lower()} to a teammate in 60 seconds.",
                             kind=kind, domain=domain)))

def q(text, choices, answer, why):
    return dict(q=text, choices=choices, answer=answer, why=why)

t(1, 1, "cc-01", "Messages API and the request loop", "working",
  "Describe a Messages API call end to end and name every stop_reason you must handle.",
  ["A request has model, max_tokens, system, messages (alternating user/assistant) and optional tools.",
   "stop_reason tells you why generation stopped: end_turn, tool_use, max_tokens, stop_sequence, pause_turn, refusal.",
   "Your code owns the loop: Claude never runs anything itself; you decide what to do with each stop_reason."],
  ["stop_reason", "system prompt", "content block", "max_tokens"],
  "Free: write a 30-line script (any language) with a fake model response JSON and a switch on stop_reason. No API key needed.",
  [dict(title="Claude API docs: Messages", url=DOCS + "/en/api/messages"), dict(title="Anthropic Academy: Building with the Claude API", url=ACADEMY)],
  [q("A response ends with stop_reason 'max_tokens'. What is the safest default handling?",
     ["Treat it as a finished answer", "Continue or retry with a larger max_tokens, and never parse it as complete JSON", "Send a tool_result", "Raise the temperature"], 1,
     "The output was cut off. Anything structured in it may be incomplete."),
   q("Which component actually executes a tool call?", ["Claude", "Your application code", "The MCP spec", "Anthropic's servers always"], 1,
     "Claude only requests a tool; client tools run in your code and you return the result.")],
  domain="Agentic architecture")

t(1, 4, "cc-02", "Tool use loop and tool_choice", "working",
  "Draw the tool-use loop and pick the right tool_choice for a scenario.",
  ["On stop_reason tool_use: run each tool_use block, reply with a user message of tool_result blocks matched by tool_use_id.",
   "tool_choice: auto (model decides), any (must use some tool), tool (force one named tool), none (no tools).",
   "Return errors as tool_result with is_error true so the model can recover instead of crashing the loop."],
  ["tool_use_id", "tool_result", "tool_choice", "is_error"],
  "Free: extend Monday's script with two fake tools and a loop that stops on end_turn or after 5 iterations.",
  [dict(title="Tool use overview", url=DOCS + "/en/docs/agents-and-tools/tool-use/overview")],
  [q("You need Claude to always return data through your 'extract_invoice' tool. Which tool_choice?",
     ["auto", "any", "{type: tool, name: extract_invoice}", "none"], 2, "Forcing a specific tool guarantees that schema is used."),
   q("A tool times out. Best response to the model?", ["Drop the turn", "Return a tool_result with is_error true and a short reason", "Restart the conversation", "Return an empty string"], 1,
     "An explicit error contract lets the model retry or choose another path.")],
  domain="Tool design & MCP")

t(2, 1, "cc-03", "Agent SDK loop and session state", "working",
  "Explain what the Agent SDK gives you over a hand-written loop, and where session state lives.",
  ["The Agent SDK packages the agent loop Claude Code uses: tool execution, permissions, context handling, subagents.",
   "Session state (conversation, tool results) must be persisted if you want to resume; design what is saved and why.",
   "Bound every loop: max turns, budget, and a clear exit condition, or agents can spin."],
  ["agent loop", "session", "permission mode", "max turns"],
  "Free: read the SDK overview and write a one-page design note: which tools, which permissions, what stops the loop.",
  [dict(title="Agent SDK overview", url=DOCS + "/en/api/agent-sdk/overview")],
  [q("Your agent occasionally loops forever calling the same search tool. First fix?",
     ["Raise max_tokens", "Add a max-turns limit plus a repeat-call check and escalation", "Remove the system prompt", "Use a bigger model"], 1,
     "Hard bounds and loop detection are architectural guards; model size does not fix control flow.")],
  domain="Agentic architecture")

t(2, 4, "cc-04", "Orchestration patterns and subagents", "deep",
  "Choose between single agent, hub-and-spoke and multi-agent for a scenario and justify it.",
  ["Start with a single agent; add more only when tasks are parallel or need isolated context.",
   "Hub-and-spoke: an orchestrator delegates to subagents that each get a fresh context and return a short summary.",
   "Subagent isolation keeps the main context clean but costs tokens and loses shared detail: pass exactly what they need."],
  ["orchestrator", "subagent", "context isolation", "fan-out"],
  "Free: sketch (paper or Excalidraw) a multi-agent research system: orchestrator, 3 subagents, what each receives and returns.",
  [dict(title="Anthropic engineering blog: building effective agents", url="https://www.anthropic.com/engineering")],
  [q("Why give a subagent its own context window?",
     ["It is cheaper in every case", "It keeps exploratory noise out of the orchestrator's context", "Subagents cannot use tools otherwise", "It removes the need for prompts"], 1,
     "Isolation is the main benefit; it usually costs more tokens, not fewer.")],
  domain="Agentic architecture")

t(3, 1, "cc-05", "Escalation and human-in-the-loop", "working",
  "Define escalation rules and a structured handoff for a support agent.",
  ["Escalate on explicit criteria: a policy gap, repeated failure, an explicit user request or a high-impact action. Self-reported confidence is poorly calibrated, so never use it alone.",
   "A handoff carries a structured summary: goal, what was tried, current state, open question.",
   "Irreversible or high-impact actions need approval gates, not just a prompt instruction."],
  ["escalation", "handoff", "approval gate", "calibration"],
  "Free: write the escalation policy (one page) for a pharmacy-support style agent using made-up, generic data only.",
  [dict(title="Claude docs: guardrails and reducing hallucinations", url=DOCS + "/en/docs/test-and-evaluate/strengthen-guardrails/reduce-hallucinations")],
  [q("An agent can issue refunds. Most reliable control for refunds above a limit?",
     ["Tell it in the system prompt to be careful", "Enforce a code-level approval step before the refund tool executes", "Lower temperature", "Add few-shot examples"], 1,
     "Deterministic enforcement beats instructions for high-impact actions.")],
  domain="Agentic architecture")

t(3, 4, "cc-06", "System prompts and instruction hierarchy", "working",
  "Write a production system prompt with role, rules, format and examples, and explain the priority order.",
  ["Put stable role, rules and output format in the system prompt; put task data in user turns.",
   "Use XML-style tags to separate instructions from data so the model does not confuse them.",
   "Few-shot examples steer format strongly; make them varied so the model does not copy one example's content."],
  ["system prompt", "few-shot", "XML tags", "instruction hierarchy"],
  "Free: rewrite one vague prompt you use at work (no client data) into a tagged prompt with 2 examples.",
  [dict(title="Prompt engineering overview", url=DOCS + "/en/docs/build-with-claude/prompt-engineering/overview")],
  [q("Where should untrusted user-supplied document text go?",
     ["Inside the system prompt as rules", "In the user turn, wrapped in clear tags and treated as data", "In tool descriptions", "Nowhere"], 1,
     "Separating data from instructions reduces prompt injection and confusion.")],
  domain="Prompting & structured output")

t(4, 1, "cc-07", "Structured output with validation and retry", "deep",
  "Build a JSON-extraction pipeline that validates against a schema and retries with the error.",
  ["Define a JSON schema (or a forced tool's input_schema) for the output.",
   "Validate in code; on failure send the validation error back and retry a bounded number of times.",
   "Log failures and fall back (human review or a default) when retries run out."],
  ["JSON schema", "validation", "bounded retry", "fallback"],
  "Free: write a validator for a 'medication order' JSON (fake data) and a retry function that feeds errors back.",
  [dict(title="Structured outputs / tool use for JSON", url=DOCS + "/en/docs/agents-and-tools/tool-use/overview")],
  [q("Extraction returns invalid JSON 3% of the time. Best design?",
     ["Ignore failures", "Validate, retry with the validation error up to N times, then route to fallback", "Ask the model to 'be careful'", "Disable tools"], 1,
     "Validation plus bounded retries plus fallback is the standard reliability pattern.")],
  domain="Prompting & structured output")

t(4, 4, "cc-08", "Designing tools: descriptions and error contracts", "deep",
  "Write a tool definition a model will use correctly on the first try.",
  ["The description is the model's only manual: say when to use it, when not to, and what each parameter means.",
   "Keep tools small and deterministic; prefer several clear tools over one tool with a mode flag.",
   "Return compact, structured results and explicit errors; huge outputs waste context."],
  ["input_schema", "tool description", "error contract", "idempotent tool"],
  "Free: write 3 tool definitions (JSON) for a ticketing system and have a friend or Claude critique the descriptions.",
  [dict(title="Tool use: define tools", url=DOCS + "/en/docs/agents-and-tools/tool-use/overview")],
  [q("The model keeps calling 'search_orders' when it should call 'get_order'. Best first fix?",
     ["Increase temperature", "Clarify both descriptions with when-to-use and when-not-to-use", "Remove get_order", "Use tool_choice none"], 1,
     "Tool selection quality comes mostly from descriptions.")],
  domain="Tool design & MCP")

t(5, 1, "cc-09", "Model Context Protocol (MCP)", "deep",
  "Explain MCP's client-server model and when to use an MCP server versus a direct tool or a skill.",
  ["MCP standardizes how apps expose tools, resources and prompts to models through servers.",
   "Transports: stdio for local servers, streamable HTTP for remote ones.",
   "Use MCP when the capability should be reusable across clients; a plain tool for app-specific logic; a skill for packaged instructions."],
  ["MCP server", "MCP client", "resource", "transport"],
  "Free: run an open-source MCP server locally (stdio) and connect it to Claude Code or Claude Desktop.",
  [dict(title="modelcontextprotocol.io", url="https://modelcontextprotocol.io"), dict(title="Anthropic Academy: Introduction to MCP", url=ACADEMY)],
  [q("You want one integration usable by Claude Code, Claude Desktop and your own agent. Best choice?",
     ["Hard-code a tool in each app", "Build an MCP server", "Put the API docs in CLAUDE.md", "Use a bigger context window"], 1,
     "MCP is the reuse layer across clients.")],
  domain="Tool design & MCP")

t(5, 4, "cc-10", "Claude Code: CLAUDE.md and Plan Mode", "working",
  "Configure a repo so Claude Code follows team rules, and know when to use Plan Mode.",
  ["Memory files stack: user-level (~/.claude/CLAUDE.md), project (CLAUDE.md, committed), and nested folder files loaded when relevant.",
   "Keep CLAUDE.md short and specific: commands, conventions, gotchas. It is guidance, not enforcement.",
   "Plan Mode explores read-only and proposes a plan before any edit: use it for risky or broad changes."],
  ["CLAUDE.md", "memory hierarchy", "Plan Mode", "project settings"],
  "Free: write a CLAUDE.md for your study-quest repo (build commands, style rules) and test it with Plan Mode.",
  [dict(title="Claude Code memory", url=DOCS + "/en/docs/claude-code/memory"), dict(title="Anthropic Academy: Claude Code in Action", url=ACADEMY)],
  [q("Team-wide coding conventions belong in:", ["~/.claude/CLAUDE.md", "The project's committed CLAUDE.md", "A prompt you paste each time", "Environment variables"], 1,
     "Project memory is shared through version control.")],
  domain="Claude Code")

t(6, 1, "cc-11", "Claude Code: skills, hooks and subagents", "deep",
  "Pick the right extension point: skill, hook, slash command or subagent.",
  ["Skills: folders with SKILL.md; the frontmatter description decides when they load (progressive disclosure).",
   "Hooks run your scripts on events like PreToolUse/PostToolUse and can block actions: deterministic enforcement.",
   "Subagents run a task in a separate context with their own tools and prompt."],
  ["skill frontmatter", "PreToolUse hook", "subagent", "progressive disclosure"],
  "Free: add a PreToolUse hook that blocks edits to a 'migrations/' folder in a toy repo.",
  [dict(title="Claude Code hooks", url=DOCS + "/en/docs/claude-code/hooks")],
  [q("Rule: never edit files in /migrations. Most reliable mechanism?",
     ["A line in CLAUDE.md", "A PreToolUse hook that rejects matching edits", "A skill", "Plan Mode"], 1,
     "Hooks enforce; CLAUDE.md only guides.")],
  domain="Claude Code")

t(6, 4, "cc-12", "Claude Code headless mode in CI/CD", "working",
  "Design a CI step that runs Claude Code non-interactively and safely.",
  ["Headless runs use 'claude -p' with a prompt; structured output via --output-format json.",
   "Restrict tools and permissions explicitly in CI; never give broad write or network access by default.",
   "Treat output as a reviewable artifact (PR comment, patch), not something merged automatically."],
  ["headless mode", "-p flag", "allowed tools", "CI gate"],
  "Free: write a GitHub Actions YAML (don't run it) that reviews a PR diff with claude -p and posts a comment.",
  [dict(title="Claude Code overview", url=DOCS + "/en/docs/claude-code/overview")],
  [q("Safest default for Claude Code in CI?", ["Full permissions to move fast", "Minimal allowed tools, read-mostly, output reviewed by humans", "Auto-merge its changes", "Run it on production servers"], 1,
     "Least privilege plus human review.")],
  domain="Claude Code")

t(7, 1, "cc-13", "Context windows, compaction and prompt caching", "deep",
  "Reduce cost and latency of a long-running agent with caching and context management.",
  ["Prompt caching reuses a stable prefix (tools, system, early messages) marked with cache_control; changes before the breakpoint invalidate it.",
   "Order content stable-first: tools, system prompt, reference docs, then the changing conversation.",
   "When context grows, summarize or compact old turns and keep only what future steps need."],
  ["prompt caching", "cache_control", "context window", "compaction"],
  "Free: take a long prompt you use, mark which parts are stable vs per-request, and redesign its order for caching.",
  [dict(title="Prompt caching", url=DOCS + "/en/docs/build-with-claude/prompt-caching")],
  [q("Cache hit rate dropped after a deploy. Likely cause?",
     ["A timestamp was added to the start of the system prompt", "Fewer users", "Lower max_tokens", "A shorter final user message"], 0,
     "Any change inside the cached prefix breaks the cache.")],
  domain="Context & reliability")

t(7, 4, "cc-14", "Long-horizon memory, evals and reliability", "working",
  "Explain how an agent keeps state across sessions and how you prove it works.",
  ["Long tasks need external memory: files, notes or a store the agent reads and updates, not just chat history.",
   "Evals: a fixed set of realistic cases with graders (code checks, rubrics, model-graded) run on every change.",
   "Track success rate, cost and latency per version; regressions block release."],
  ["eval set", "grader", "regression", "external memory"],
  "Free: write 10 eval cases for your study app's explanation scorer (input, expected key points, pass rule).",
  [dict(title="Define success criteria and build evaluations", url=DOCS + "/en/docs/test-and-evaluate/develop-tests")],
  [q("What makes an eval set useful for release decisions?",
     ["It changes every run", "It is fixed, realistic, graded automatically and run on every change", "It only has happy paths", "It is run once a year"], 1,
     "Stable, representative and automated.")],
  domain="Context & reliability")

t(8, 1, "cc-15", "Scenario drill: the six exam scenarios", "deep",
  "Walk through each scenario and name the key decision in each.",
  ["Scenarios reported: customer support agent, code generation with Claude Code, multi-agent research, developer productivity tooling, Claude Code in CI/CD, structured data extraction.",
   "For each: what is the loop, which tools, what is enforced in code, what escalates to a human.",
   "Exam questions test trade-offs, not trivia: always ask 'what fails, and what catches it?'"],
  ["scenario", "trade-off", "failure mode", "guardrail"],
  "Free: for each of the 6 scenarios, write 3 lines: architecture, main risk, guardrail.",
  [dict(title="Official exam guide (Anthropic Academy)", url=ACADEMY)],
  kind="review", domain="All domains")

t(8, 4, "cc-16", "Mock exam and weak-domain fix", "deep",
  "Score at least 80% on a timed 60-question mock and fix the weakest domain.",
  ["Do one timed mock (120 minutes) in exam conditions.",
   "Tag every miss by domain; redo the weakest domain's sessions in the app.",
   "Book the exam only after two mocks at 80% or more."],
  ["mock exam", "weak domain", "time management"],
  "Free: use the free questions from Anthropic Academy and community practice sets; log scores in the app.",
  [dict(title="Anthropic Academy", url=ACADEMY)],
  kind="exam", domain="All domains")
