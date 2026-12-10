# EXPLANATION steps: the idea for a 10-year-old, written to ASD-STE100 (Simplified Technical English) rules:
#   short sentences (20 words or fewer), active voice, present tense, one idea per sentence,
#   simple words, the same word for the same thing, no idioms.
# Each step: (scene, labels, [sentences]). Scenes: flow, queue, cache, split, layers, lock, coins, states, loop, scale.
# Topics without an entry get an on-device explanation in the app.

E = {}

def ex(topic_id, *steps):
    E[topic_id] = [dict(scene=s, labels=l, text=t) for (s, l, t) in steps]

# ---------------- Claude Certified Architect ----------------
ex("cc-01",
   ("flow", ["YOUR APP", "CLAUDE", "MESSAGE"], ["Your app sends a message to Claude.", "Claude reads the message and writes an answer."]),
   ("flow", ["YOUR APP", "CLAUDE", "ANSWER"], ["The answer comes back with a label.", "The label is the stop reason. It tells you why Claude stopped."]),
   ("states", ["END TURN", "TOOL USE", "MAX TOKENS"], ["\"end_turn\" means the answer is complete.", "\"tool_use\" means Claude wants a tool.", "\"max_tokens\" means the answer is cut off."]),
   ("loop", ["SEND", "READ LABEL", "DECIDE"], ["Your code reads the label every time.", "Your code decides the next step. Claude does not run anything itself."]))
ex("cc-02",
   ("flow", ["CLAUDE", "YOUR CODE", "TOOL CALL"], ["Claude cannot use a tool by itself.", "Claude asks your code to use the tool."]),
   ("loop", ["CLAUDE ASKS", "CODE RUNS", "RESULT BACK"], ["Your code runs the tool.", "Your code sends the result back with the same ID.", "Then Claude continues."]),
   ("scale", ["AUTO", "FORCED"], ["\"auto\" lets Claude choose a tool or no tool.", "A forced tool choice makes Claude use one named tool."]),
   ("lock", ["TOOL", "ERROR"], ["Sometimes a tool fails.", "Send the failure back as an error result. Then Claude can try another way."]))
ex("cc-03",
   ("loop", ["THINK", "USE TOOL", "CHECK"], ["An agent is a loop.", "It thinks, uses a tool, and checks the result. Then it starts again."]),
   ("layers", ["AGENT SDK", "LOOP", "TOOLS"], ["The Agent SDK gives you this loop ready to use.", "It also gives you tools, permissions and memory of the session."]),
   ("states", ["START", "TURN 5", "STOP"], ["A loop can go on forever.", "Set a limit on the number of turns. Stop when the job is done."]))
ex("cc-04",
   ("split", ["TASK", "BOSS AGENT", "HELPER"], ["A big task can need more than one agent.", "A boss agent gives parts of the task to helper agents."]),
   ("layers", ["BOSS NOTES", "HELPER NOTES"], ["Each helper has its own clean notebook.", "The helper notes do not fill the boss notebook."]),
   ("flow", ["HELPER", "BOSS AGENT", "SHORT SUMMARY"], ["Each helper sends back a short summary.", "The boss puts the summaries together."]),
   ("scale", ["ONE AGENT", "MANY AGENTS"], ["More agents cost more.", "Start with one agent. Add helpers only when the work can run side by side."]))
ex("cc-05",
   ("states", ["AGENT", "STUCK", "HUMAN"], ["Sometimes an agent must stop and ask a person.", "This is escalation."]),
   ("lock", ["AGENT", "REFUND"], ["Some actions are big, like a refund.", "Your code blocks the action until a person says yes."]),
   ("flow", ["AGENT", "HUMAN", "SUMMARY"], ["The agent gives the person a short report.", "The report tells the goal, the steps so far, and the question."]))
ex("cc-06",
   ("layers", ["SYSTEM PROMPT", "USER MESSAGE"], ["The system prompt gives Claude its job and its rules.", "The user message gives the task for now."]),
   ("lock", ["RULES", "DATA"], ["Put outside text inside tags, like <document>.", "Tags tell Claude: this is data, not an instruction."]),
   ("flow", ["EXAMPLE", "CLAUDE", "SAME FORMAT"], ["Examples show Claude the shape of a good answer.", "Use different examples. Then Claude copies the shape, not the words."]))
ex("cc-07",
   ("flow", ["CLAUDE", "CHECKER", "JSON"], ["Claude writes data in JSON.", "Your code checks the JSON against a schema."]),
   ("loop", ["WRITE", "CHECK", "FIX"], ["If the check fails, send the error back.", "Claude fixes the JSON. Try only a few times."]),
   ("states", ["TRY 1", "TRY 3", "HUMAN"], ["After the last try, stop.", "Send the item to a person or use a safe default."]))
ex("cc-08",
   ("flow", ["CLAUDE", "TOOL", "DESCRIPTION"], ["Claude reads the tool description like a manual.", "A clear manual helps Claude choose the correct tool."]),
   ("scale", ["ONE BIG TOOL", "SMALL TOOLS"], ["Small tools with one job are easy to choose.", "One big tool with many modes is easy to misuse."]),
   ("flow", ["TOOL", "CLAUDE", "SHORT RESULT"], ["Send back short, clear results.", "Long results fill Claude's memory and cost more."]))
ex("cc-09",
   ("split", ["MCP SERVER", "PLUG", "APP"], ["MCP is like one plug shape for all apps.", "You build a server one time. Many apps can use it."]),
   ("layers", ["TOOLS", "RESOURCES", "PROMPTS"], ["A server can give tools, resources and prompts.", "Tools do actions. Resources give data. Prompts give ready text."]),
   ("scale", ["LOCAL", "REMOTE"], ["A local server talks through stdio.", "A remote server talks through HTTP."]))
ex("cc-10",
   ("layers", ["MY RULES", "TEAM RULES", "FOLDER RULES"], ["CLAUDE.md files give Claude Code your rules.", "Your rules, team rules and folder rules stack together."]),
   ("lock", ["CLAUDE.MD", "GUIDE"], ["CLAUDE.md guides Claude.", "It does not force Claude. Keep it short and clear."]),
   ("states", ["LOOK", "PLAN", "EDIT"], ["Plan Mode looks and plans first.", "It does not change files. Use it before big or risky changes."]))
ex("cc-11",
   ("split", ["NEED", "CHOOSER", "TOOL"], ["Claude Code has three helpers: skills, hooks and subagents.", "Each helper does a different job."]),
   ("layers", ["SKILL", "DESCRIPTION", "FILES"], ["A skill is a folder of instructions.", "Claude reads the description first. It loads the rest only when needed."]),
   ("lock", ["EDIT", "MIGRATIONS"], ["A hook runs your script before an action.", "The hook can block the action. This is a hard rule, not advice."]))
ex("cc-12",
   ("flow", ["CI PIPELINE", "CLAUDE CODE", "PROMPT"], ["Claude Code can run with no person at the keyboard.", "The \"-p\" flag gives it a prompt and gets the answer."]),
   ("lock", ["CI", "REPO"], ["In CI, give Claude Code only the tools it needs.", "Do not give wide access."]),
   ("states", ["CLAUDE", "COMMENT", "HUMAN"], ["Claude Code writes a comment or a patch.", "A person reads it and decides."]))
ex("cc-13",
   ("cache", ["CLAUDE", "CACHE", "FULL READ"], ["Claude reads your whole prompt every time.", "A cache keeps the start of the prompt ready. Then the next call is faster and cheaper."]),
   ("layers", ["TOOLS", "SYSTEM", "CHAT"], ["Put the parts that do not change at the start.", "Put the parts that change at the end."]),
   ("lock", ["CHANGE", "CACHE"], ["One change near the start breaks the cache.", "For example, a clock time at the start breaks it every call."]),
   ("states", ["LONG CHAT", "SUMMARY", "SHORT CHAT"], ["Long chats fill the memory.", "Make a summary of old turns. Keep only what you need."]))
ex("cc-14",
   ("layers", ["CHAT", "NOTES FILE", "STORE"], ["An agent forgets between sessions.", "Give it notes in a file or a store. It reads them next time."]),
   ("loop", ["CHANGE", "RUN TESTS", "SCORE"], ["Evals are tests for AI answers.", "Run the same test cases after every change."]),
   ("scale", ["OLD SCORE", "NEW SCORE"], ["Compare the new score with the old score.", "If the score drops, do not release."]))
ex("cc-15",
   ("split", ["EXAM", "SCENARIO", "QUESTION"], ["The exam uses six real situations.", "Each question asks for the best design choice."]),
   ("scale", ["WHAT FAILS", "WHAT CATCHES"], ["For each situation, ask two questions.", "What can fail? What catches the failure?"]))
ex("cc-16",
   ("states", ["MOCK 1", "FIX", "MOCK 2"], ["Do a full practice exam with a timer.", "Mark each wrong answer by its domain."]),
   ("loop", ["PRACTICE", "FIX WEAK", "REPEAT"], ["Study the weakest domain again.", "Book the real exam after two scores of 80% or more."]))

# ---------------- AWS SAA, weeks 1-4 ----------------
ex("aws-012",
   ("lock", ["USER", "S3 BUCKET"], ["AWS checks every request against rules called policies.", "A request needs an \"allow\" to pass."]),
   ("scale", ["ALLOW", "DENY"], ["Sometimes one rule allows and another rule denies.", "A deny always wins."]),
   ("layers", ["SCP", "BOUNDARY", "POLICY"], ["Some rules set limits from above.", "The request passes only if all layers allow it."]))
ex("aws-016",
   ("lock", ["APP", "ROLE"], ["A role is like a visitor badge.", "An app puts on the role and gets short-time keys."]),
   ("flow", ["ACCOUNT A", "ACCOUNT B", "ASSUME ROLE"], ["Account A can use a role in account B.", "The trust policy says who can use the badge."]),
   ("states", ["GET KEYS", "USE", "EXPIRE"], ["The keys stop working after a short time.", "No long-time keys stay in your code."]))
ex("aws-022",
   ("layers", ["ORGANIZATION", "TEAM GROUP", "ACCOUNT"], ["An organization holds many AWS accounts.", "You put accounts into groups."]),
   ("lock", ["ACCOUNT", "OTHER REGION"], ["An SCP sets the most an account can do.", "An SCP never gives permission. It only takes it away."]))
ex("aws-026",
   ("layers", ["VPC", "SUBNET", "SERVER"], ["A VPC is your private network in AWS.", "Subnets are rooms inside it. Each room is in one data center."]),
   ("flow", ["PUBLIC SUBNET", "INTERNET", "ROUTE"], ["A public subnet has a road to the internet.", "A route table is the map of roads."]),
   ("flow", ["PRIVATE SUBNET", "NAT", "OUT ONLY"], ["A private subnet has no road in.", "A NAT gateway lets it go out, but nobody comes in."]))
ex("aws-032",
   ("lock", ["TRAFFIC", "SERVER"], ["A security group is a guard at each server.", "It remembers who went out. It lets the answer come back."]),
   ("lock", ["TRAFFIC", "SUBNET"], ["A network ACL is a guard at the room door.", "It does not remember. You must allow both directions."]),
   ("scale", ["SECURITY GROUP", "NETWORK ACL"], ["Use security groups for most rules.", "Use network ACLs to block a bad address for the whole room."]))
ex("aws-036",
   ("lock", ["DATA KEY", "DATA"], ["A data key locks your data.", "KMS keeps the master key that locks the data key."]),
   ("layers", ["MASTER KEY", "DATA KEY", "DATA"], ["This is envelope encryption.", "The master key never leaves KMS."]),
   ("scale", ["AWS KEY", "YOUR KEY"], ["AWS can manage the key for you.", "Your own key gives you more control and its own rules."]))
ex("aws-042",
   ("lock", ["INTERNET", "BUCKET"], ["Block Public Access keeps buckets private.", "Turn it on for the whole account."]),
   ("flow", ["YOU", "FRIEND", "SHORT LINK"], ["A presigned URL shares one file for a short time.", "After that time, the link stops working."]))
ex("aws-046",
   ("lock", ["APP", "SECRET"], ["Never put passwords in your code.", "Keep them in a secret store."]),
   ("scale", ["SECRETS MANAGER", "PARAMETER STORE"], ["Secrets Manager changes passwords for you on a schedule.", "Parameter Store is cheaper but does not change them."]))

# ---------------- Future-proofing, weeks 1-4 ----------------
ex("fut-01",
   ("flow", ["TEXT", "TOKENS", "SPLIT"], ["A model cuts text into small pieces called tokens.", "It reads tokens, not letters."]),
   ("loop", ["READ", "GUESS NEXT", "ADD"], ["The model guesses the next token.", "It adds that token and guesses again."]),
   ("layers", ["CONTEXT WINDOW", "TEXT"], ["The context window is all the text the model can see at one time.", "Text outside the window is lost."]))
ex("fut-02",
   ("states", ["PLAN", "BUILD", "CHECK"], ["First, make a plan with the agent.", "Then build in small steps.", "Then check with tests."]),
   ("loop", ["AGENT WRITES", "YOU REVIEW", "TESTS RUN"], ["The agent writes code fast.", "You check that the code is correct. Tests help you check."]))
ex("fut-03",
   ("loop", ["CHANGE", "RUN EVALS", "SCORE"], ["An eval is a test for an AI feature.", "It uses real examples and a pass rule."]),
   ("scale", ["BEFORE", "AFTER"], ["Run the evals before and after each change.", "Keep the change only if the score stays good."]))
ex("fut-04",
   ("flow", ["QUESTION", "NOTES", "SEARCH"], ["RAG finds the correct notes first.", "Then the model reads the notes and answers."]),
   ("split", ["DOCUMENT", "CHUNKER", "CHUNK"], ["Long documents are cut into chunks.", "The search finds the best chunks."]),
   ("scale", ["FIND", "ANSWER"], ["Most bad answers come from a bad search.", "Test the search on its own."]))

# ---------------- Communication, weeks 1-4 ----------------
ex("com-01",
   ("states", ["ANSWER", "REASON", "DETAIL"], ["Say the answer first.", "Then say why. Then give the details."]),
   ("scale", ["ANSWER LAST", "ANSWER FIRST"], ["Busy people read the first line only.", "Put the most important thing there."]))
ex("com-02",
   ("split", ["WORD", "MEANING", "TERM"], ["Each reliability word has one meaning.", "Use the correct word every time."]),
   ("layers", ["AVAILABLE", "DURABLE", "RESILIENT"], ["Available: the system answers now.", "Durable: the data is not lost.", "Resilient: the system recovers after a failure."]))
ex("com-03",
   ("loop", ["SEND", "SEND AGAIN", "SAME RESULT"], ["Idempotent means: do it two times, get the same result.", "This makes retries safe."]),
   ("split", ["WRITE", "REPLICA", "COPY"], ["Eventual consistency means copies agree after a short time.", "For a short time, a copy can be old."]))
ex("com-04",
   ("states", ["CONTEXT", "PROBLEM", "OPTIONS", "ASK"], ["Give one sentence of context.", "Give one sentence for the problem.", "Give two options. Then ask for a decision."]))

# ---------------- Financial literacy, weeks 1-4 ----------------
ex("fin-01",
   ("scale", ["ASSETS", "DEBTS"], ["Net worth is what you own minus what you owe.", "Watch how it changes each month."]),
   ("flow", ["INCOME", "SPENDING", "MONTH"], ["Cash flow is money in minus money out.", "Positive cash flow means you save."]))
ex("fin-02",
   ("coins", ["MONTH"], ["Savings rate is the part of your pay that you keep.", "Divide what you save by what you earn."]),
   ("scale", ["SAVE MORE", "EARN MORE"], ["Early on, the savings rate matters more than returns.", "Your expense tracker gives you the numbers."]))
ex("fin-03",
   ("lock", ["SURPRISE BILL", "SAVINGS"], ["An emergency fund protects you from surprise bills.", "Keep three to six months of basic costs."]),
   ("scale", ["SAFE", "RISKY"], ["Keep this money safe and easy to get.", "It is protection, not an investment."]))
ex("fin-04",
   ("coins", ["YEAR"], ["Compound growth means your money earns money.", "Then that money also earns money."]),
   ("states", ["START", "DOUBLE", "DOUBLE AGAIN"], ["Divide 72 by the yearly rate.", "The answer is about the years to double your money."]))
