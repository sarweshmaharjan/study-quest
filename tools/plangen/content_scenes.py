# Scene reassignments from the full review of every explanation step (Dec 2026).
# The old 10 scenes forced wrong metaphors: alternatives drawn as a sequence ("states"), and "lock"
# drew a POLICY CHECK + ALLOW/DENY into steps that have nothing to do with access control.
#
# Scene vocabulary v2 (verbs, one meaning each). Labels drive node icons and outcome glyphs.
#   flow[A, B, PAYLOAD, REPLY?]     A sends PAYLOAD to B; optional REPLY comes back
#   sequence[S1..S5]                steps that really happen in order
#   branch[SOURCE, OUT1..OUT4]      one input, mutually exclusive outcomes (each gets its own glyph)
#   gate[FROM, GUARD, TO?]          a control stops some things and passes others
#   versus[A, B]                    two concepts people confuse, side by side
#   fanout[SOURCE, HUB, TARGET, RESULT?]  one to many in parallel; results may return out of order
#   surge[CAUSE, VICTIM]            many requests hit one thing at once (stampede, hot key, storm)
#   dedupe[DUPLICATE, KEY]          the same message twice; the key makes the second one harmless
#   loop[S1..S4]                    a real cycle
#   layers[TOP..BOTTOM]             a stack or hierarchy
#   cache[APP, CACHE, STORE]  queue[PRODUCER, QUEUE, CONSUMER, DLQ]  split[SOURCE, ROUTER, TARGET]
#   growth[AXIS] or growth[BAR1..BAR5]  values that grow  ·  scale[A, B]  a trade-off
#
# Old names are renamed in build.py: states -> sequence, lock -> gate, coins -> growth.

SCENE_FIX = {
    # ---------- AWS ----------
    "aws-012:0": "gate[REQUEST, IAM EVALUATION, RESOURCE]",
    "aws-012:2": "gate[PRINCIPAL, CONDITION KEYS, RESOURCE]",
    "aws-016:1": "versus[TRUST POLICY, PERMISSIONS]",
    "aws-022:1": "gate[MEMBER ACCOUNT, SCP, ACTION]",
    "aws-026:2": "gate[VPC A, CIDR OVERLAP, VPC B]",
    "aws-032:0": "gate[TRAFFIC, SECURITY GROUP, ENI]",
    "aws-032:1": "gate[TRAFFIC, NACL, SUBNET]",
    "aws-036:2": "gate[PRINCIPAL, KEY POLICY, KMS KEY]",
    "aws-036:3": "flow[ACM, LOAD BALANCER, TLS CERT]",
    "aws-042:0": "gate[INTERNET, BLOCK PUBLIC, BUCKET]",
    "aws-042:2": "gate[REQUEST, BUCKET POLICY, BUCKET]",
    "aws-046:1": "flow[APP ROLE, SECRETS MANAGER, GET SECRET, SECRET]",
    "aws-052:2": "flow[CONSUMER VPC, YOUR SERVICE, PRIVATELINK]",
    "aws-056:0": "gate[REQUESTS, WAF, ALB]",
    "aws-062:2": "gate[CLIENT JWT, AUTHORIZER, API]",
    "aws-066:0": "flow[CLOUDTRAIL, LOG ACCOUNT, API EVENTS]",
    "aws-076:1": "gate[APP TIER, SG REFERENCE, DATA TIER]",
    "aws-092:1": "loop[METRIC, COMPARE TARGET, ADJUST]",
    "aws-102:0": "fanout[PUBLISHER, SNS, SQS QUEUE]",
    "aws-112:1": "versus[RESERVED CAP, PROVISIONED]",
    "aws-122:0": "fanout[WRITER, CLUSTER VOLUME, COPY]",
    "aws-132:1": "branch[RTO NEED, BACKUP, PILOT LIGHT, WARM, ACTIVE]",
    "aws-152:2": "sequence[RUNNING, STOP, DATA GONE]",
    "aws-161:0": "branch[ACCESS PATTERN, STANDARD, IA, GLACIER IR, DEEP ARCHIVE]",
    "aws-162:0": "fanout[LARGE OBJECT, MULTIPART, PART]",
    "aws-171:2": "surge[MASS EXPIRY, DATABASE]",
    "aws-172:1": "gate[BURST, THROTTLING, BACKEND]",
    "aws-191:2": "gate[ANALYST, LAKE FORMATION, TABLE]",
    "aws-201:2": "gate[VPC A, VPC B, VPC C]",
    "aws-211:1": "sequence[SPOT RUNS, 2-MIN NOTICE, RECLAIMED]",
    # ---------- Claude ----------
    "cc-01:0": "flow[YOUR APP, MESSAGES API, FULL HISTORY, RESPONSE]",
    "cc-01:1": "branch[RESPONSE, END_TURN, TOOL_USE, MAX_TOKENS]",
    "cc-01:2": "gate[CUT-OFF JSON, GUARD, PARSER]",
    "cc-01:3": "fanout[YOUR APP, BATCH API, CUSTOM_ID, RESULT]",
    "cc-02:2": "flow[TOOL, MODEL, IS_ERROR, NEW PLAN]",
    "cc-03:3": "branch[STORED SESSION, RESUME, FORK]",
    "cc-04:0": "fanout[TASK, ORCHESTRATOR, SUBAGENT, SUMMARY]",
    "cc-04:3": "flow[ORCHESTRATOR, SUBAGENT, FACTS IN PROMPT]",
    "cc-05:0": "gate[AGENT, ESCALATION RULE, HUMAN]",
    "cc-05:1": "gate[REFUND TOOL, APPROVAL GATE, PAYMENT]",
    "cc-05:3": "versus[EMPTY SUCCESS, ERROR + CONTEXT]",
    "cc-06:1": "gate[UNTRUSTED TEXT, DATA TAGS, MODEL]",
    "cc-06:3": "versus[WRITER, FRESH REVIEWER]",
    "cc-07:2": "branch[RETRIES OUT, FALLBACK, HUMAN REVIEW]",
    "cc-07:3": "branch[SOURCE FIELD, VALUE, NULL, OTHER]",
    "cc-10:1": "versus[CLAUDE.MD GUIDES, HOOK ENFORCES]",
    "cc-11:1": "gate[EDIT, PRETOOLUSE HOOK, FILE]",
    "cc-11:3": "versus[ALLOWED-TOOLS, CONTEXT: FORK]",
    "cc-12:1": "gate[CI RUNNER, MINIMUM TOOLS, REPOSITORY]",
    "cc-13:1": "branch[PROMPT PREFIX, SAME: HIT, CHANGED: MISS]",
    "cc-13:3": "layers[CASE FACTS, SUMMARY, RECENT TURNS]",
    "cc-14:3": "flow[CLAIM, SOURCE, CITATION]",
    # ---------- Communication ----------
    "com-02:2": "versus[VAGUE CLAIM, METRIC + WINDOW]",
    "com-03:0": "dedupe[REPEAT CALL, SAME STATE]",
    "com-04:1": "versus[NO ASK, CLEAR ASK]",
    "com-06:0": "sequence[WHAT FAILS, HOW DETECTED, HOW ROLLED BACK]",
    "com-07:0": "layers[DONE, NEXT, BLOCKED]",
    "com-11:1": "loop[ESTIMATE, LEARN, RE-ESTIMATE]",
    "com-12:0": "growth[P50, P95, P99]",
    "com-13:0": "versus[AUTHN: WHO, AUTHZ: WHAT]",
    "com-18:1": "scale[UPSIDES, DOWNSIDES]",
    "com-22:0": "versus[FACT, ASSUMPTION]",
    # ---------- Financial literacy ----------
    "fin-03:0": "gate[INCOME SHOCK, EMERGENCY FUND, INVESTMENTS]",
    "fin-04:1": "growth[START, 2X, 4X]",
    "fin-08:0": "gate[LARGE LOSS, INSURANCE, YOUR PLAN]",
    "fin-10:1": "scale[HIGH RATE, BANK HEALTH]",
    "fin-12:1": "growth[YEAR 1, YEAR 3, YEAR 5]",
    "fin-16:0": "gate[EMOTION, WRITTEN RULE, DECISION]",
    "fin-18:1": "gate[MARKET CRASH, YOUR RULE, PORTFOLIO]",
    "fin-20:1": "flow[CONVERSION, RECORDS, RATE + FEES]",
    "fin-26:0": "layers[FUND PLAN, SAVINGS RATE, IPS]",
    # ---------- Future-proofing ----------
    "fut-02:2": "gate[AGENT OUTPUT, REVIEW, MERGE]",
    "fut-05:2": "versus[KEYWORD: EXACT, VECTOR: FUZZY]",
    "fut-06:2": "gate[LOG LINE, REDACTION, LOG STORE]",
    "fut-07:0": "gate[UNTRUSTED TEXT, DATA BOUNDARY, AGENT]",
    "fut-07:1": "gate[AGENT, APPROVAL, HIGH-IMPACT TOOL]",
    "fut-09:0": "fanout[WRITE, PRIMARY, REPLICA]",
    "fut-10:1": "dedupe[DUPLICATE, IDEMPOTENCY KEY]",
    "fut-10:2": "growth[1S, 2S, 4S + JITTER]",
    "fut-11:2": "dedupe[DUPLICATE EVENT, CONSUMER]",
    "fut-13:0": "gate[CLIENT, RATE LIMITER, API]",
    "fut-14:1": "branch[STALE CACHE, TTL, EVENT, VERSIONED KEY]",
    "fut-14:2": "surge[HOT KEY EXPIRY, DATABASE]",
    "fut-15:1": "scale[ISOLATION, THROUGHPUT]",
    "fut-17:1": "gate[TERRAFORM PLAN, POLICY CHECK, APPLY]",
    "fut-17:2": "versus[DECLARED, ACTUAL]",
    "fut-18:1": "gate[ARTIFACT, SIGNATURE CHECK, DEPLOY]",
    "fut-18:2": "gate[CI TOKEN, LEAST PRIVILEGE, REPOSITORY]",
    "fut-19:1": "gate[STOLEN CODE, PKCE CHECK, TOKEN]",
    "fut-21:1": "sequence[ADR 1, SUPERSEDED, ADR 2]",
    "fut-22:1": "gate[NEW REQUEST, NON-GOALS, SCOPE]",
    "fut-24:0": "gate[USER, ACCESS CONTROL, SENSITIVE DATA]",
    # ---------- Lead Engineer / Architecture / Design ----------
    "le-02:1": "gate[IDEA, STRATEGY, ROADMAP]",
    "le-12:1": "gate[REQUEST, BACKLOG, TEAM]",
    "sa-01:0": "growth[COST OF CHANGE]",
    "sa-03:1": "gate[COMMIT, FITNESS CHECK, MAIN]",
    "sa-06:0": "fanout[PRODUCER, BROKER, CONSUMER]",
    "sa-08:0": "gate[OTHER SERVICE, API, OWNED DATA]",
    "sa-10:1": "gate[BREAKING CHANGE, CONTRACT TEST, CONSUMER]",
    "sa-12:0": "branch[REMOTE CALL, RESPONSE, TIMEOUT]",
    "sa-12:1": "loop[CLOSED, OPEN, HALF-OPEN]",
    "sd-03:1": "surge[LOAD, BOTTLENECK]",
    "sd-07:1": "surge[STAMPEDE, DATABASE]",
    "sd-08:1": "dedupe[DUPLICATE MSG, CONSUMER]",
    "sd-11:0": "gate[CLIENT, LIMITER, API]",
    "sd-13:1": "fanout[POST, FAN-OUT, TIMELINE]",
    "sd-15:0": "gate[BUYERS, SEAT LOCK, SEAT]",
    "sd-16:1": "gate[RIDERS, DRIVER LOCK, DRIVER]",
    "sd-17:0": "dedupe[RETRY, IDEMPOTENCY KEY]",
}

# Text fixes found in the same review.
TEXT_FIX = {
    "cc-01:1": "Each response carries one stop_reason, and your code branches on it. The end_turn value means the answer is complete, and tool_use means run the requested tools. The max_tokens value means the output hit your length limit.",
}
