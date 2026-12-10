# EXPLANATION steps at Lead Engineer level, written to ASD-STE100 (Simplified Technical English):
# active voice, present tense, one idea per sentence, precise terms, sentences of 25 words or fewer.
# Each topic: 1) how it works, 2) the trade-off or failure mode, 3) how a lead decides / says it.
# Compact form: "scene[LABEL, LABEL]: Sentence. Sentence."  Scenes: flow, queue, cache, split, layers,
# lock, coins, states, loop, scale. Labs, practice sets and exam days use templates in build.py.

R = {}

def X(tid, *steps):
    R[tid] = list(steps)

# ======================= Claude Certified Architect =======================
X("cc-01",
  "flow[YOUR APP, MESSAGES API, REQUEST]: A request carries the model, max_tokens, a system prompt and alternating user and assistant turns. The API is stateless, so you send the full history every call.",
  "states[END_TURN, TOOL_USE, MAX_TOKENS]: stop_reason drives your control flow. end_turn means complete, tool_use means execute tools, max_tokens means truncated output.",
  "lock[TRUNCATED, PARSER]: Never parse a max_tokens response as complete JSON. Treat refusal and pause_turn as explicit branches, not as errors.")
X("cc-02",
  "loop[TOOL_USE, EXECUTE, TOOL_RESULT]: On tool_use, your code runs each requested tool. You return tool_result blocks that match each tool_use_id in the next user turn.",
  "scale[AUTO, FORCED TOOL]: tool_choice auto lets the model decide. Forcing a named tool guarantees structured output through that tool's input schema.",
  "lock[TOOL FAILURE, IS_ERROR]: Return failures as tool_result with is_error true. The model can then retry or change plan instead of breaking the loop.")
X("cc-03",
  "layers[AGENT SDK, LOOP, TOOLS]: The Agent SDK packages the same loop Claude Code uses. It handles tool execution, permissions, context management and subagents.",
  "loop[THINK, ACT, OBSERVE]: An unbounded loop is the most common agent failure. Cap turns and cost, and detect repeated identical tool calls.",
  "states[SESSION, PERSIST, RESUME]: Decide which session state you persist for resume. Without persistence, a crash loses all intermediate work.")
X("cc-04",
  "split[TASK, ORCHESTRATOR, SUBAGENT]: An orchestrator decomposes work and delegates to subagents. Each subagent runs in its own context window and returns a summary.",
  "scale[ISOLATION, TOKEN COST]: Isolation keeps exploration noise out of the orchestrator's context. It costs more tokens and loses detail that the summary drops.",
  "scale[ONE AGENT, MULTI-AGENT]: Start with one agent. Move to multi-agent only for parallelizable work or when context pollution measurably hurts quality.")
X("cc-05",
  "states[AGENT, THRESHOLD, HUMAN]: Escalation triggers must be explicit: a policy gap, repeated failure, a user request or a high-impact action. Self-reported confidence is poorly calibrated, so it never triggers alone.",
  "lock[REFUND TOOL, APPROVAL GATE]: Enforce high-impact actions in code with an approval gate. A system prompt instruction is guidance, not a control.",
  "flow[AGENT, HUMAN, HANDOFF]: A handoff carries goal, actions taken, current state and the open question. A good handoff means the human never re-reads the transcript.")
X("cc-06",
  "layers[SYSTEM PROMPT, USER TURN, DATA]: The system prompt holds role, rules and output format. Task data goes in the user turn.",
  "lock[INSTRUCTIONS, UNTRUSTED TEXT]: Wrap untrusted content in tags and state that it is data. This reduces prompt injection and instruction confusion.",
  "split[EXAMPLES, MODEL, FORMAT]: Few-shot examples steer format strongly. Vary them, or the model copies content instead of structure.")
X("cc-07",
  "flow[MODEL, VALIDATOR, JSON]: Define the output contract as a JSON schema or a forced tool input schema. Validate every response in code.",
  "loop[GENERATE, VALIDATE, RETRY]: On failure, send the validation error back and retry. Bound retries, usually two or three.",
  "states[RETRY LIMIT, FALLBACK, REVIEW]: When retries run out, route to a fallback or human review. Log every failure, because the rate is a quality metric.")
X("cc-08",
  "flow[MODEL, TOOL, DESCRIPTION]: The tool description is the model's only documentation. State when to use the tool, when not to, and what each parameter means.",
  "scale[ONE TOOL + MODES, FOCUSED TOOLS]: Mode flags cause selection errors. Several small deterministic tools give more reliable routing.",
  "flow[TOOL, MODEL, COMPACT RESULT]: Large tool outputs consume context and money. Return compact, structured results and explicit error contracts.")
X("cc-09",
  "split[MCP SERVER, PROTOCOL, CLIENT]: MCP standardizes how servers expose tools, resources and prompts to any compliant client.",
  "scale[STDIO, STREAMABLE HTTP]: Use stdio for local servers. Use streamable HTTP for remote, shared servers with authentication.",
  "scale[MCP SERVER, DIRECT TOOL]: Build an MCP server when many clients reuse the capability. Keep app-specific logic as a direct tool.")
X("cc-10",
  "layers[USER, PROJECT, FOLDER]: CLAUDE.md files load hierarchically: user, project and subdirectory. The team commits project memory to the repository.",
  "lock[CLAUDE.MD, ENFORCEMENT]: CLAUDE.md guides behaviour but does not enforce it. Keep it short: commands, conventions and known traps.",
  "states[EXPLORE, PLAN, EDIT]: Plan Mode is read-only exploration followed by a proposed plan. Use it for broad or risky changes before any edit.")
X("cc-11",
  "layers[SKILL, FRONTMATTER, BODY]: A skill loads by its description first, then the full body on demand. This progressive disclosure saves context.",
  "lock[PRETOOLUSE HOOK, BLOCKED EDIT]: Hooks run your scripts on lifecycle events and can block actions. Use them for rules that must never break.",
  "split[NEED, CHOOSER, EXTENSION]: Choose by intent: skill for packaged know-how, hook for enforcement, subagent for isolated work, slash command for repeated prompts.")
X("cc-12",
  "flow[CI JOB, CLAUDE CODE, PROMPT]: Headless mode runs claude -p with a prompt. --output-format json gives machine-readable results.",
  "lock[CI RUNNER, REPOSITORY]: In CI, allow the minimum tools. Never grant broad write, network or secret access by default.",
  "states[GENERATE, REVIEW, MERGE]: Treat output as a reviewable artifact, like a PR comment or patch. A human merges, not the pipeline.")
X("cc-13",
  "cache[REQUEST, PROMPT CACHE, MODEL]: Prompt caching reuses a stable prefix marked with cache_control. Cached reads are much cheaper and faster.",
  "lock[PREFIX CHANGE, CACHE MISS]: Any byte change before the breakpoint invalidates the cache. A timestamp in the system prompt kills the hit rate.",
  "layers[TOOLS, SYSTEM, DOCS, CHAT]: Order content stable-first. Compact or summarize old turns before the context window fills.")
X("cc-14",
  "layers[CONTEXT, NOTES FILE, STORE]: Agents keep long-horizon state in external memory, like files or a database. Chat history alone does not survive sessions.",
  "loop[CHANGE, EVAL SUITE, SCORE]: An eval suite is a fixed, realistic case set with automated graders. Run it on every prompt, model or tool change.",
  "scale[BASELINE, CANDIDATE]: Gate releases on eval regressions. Track quality, cost and latency together, because a fix in one often hurts another.")
X("cc-15",
  "split[EXAM, SCENARIOS, QUESTION]: The exam reportedly uses six production scenarios. Questions test architectural judgment, not API trivia.",
  "scale[FAILURE MODE, CONTROL]: For every option, ask what fails and what catches the failure. The best answer usually puts the control in code.")
X("cc-16",
  "states[MOCK, TAG MISSES, FIX]: Take a timed mock under exam conditions. Tag each miss by domain to find the weakest area.",
  "loop[PRACTICE, REMEDIATE, RETEST]: Book the exam after two mocks at 80% or more. One good score can be luck.")

# ======================= AWS SAA-C03 =======================
X("aws-012",
  "lock[REQUEST, EVALUATION]: IAM evaluates identity, resource, boundary, session and SCP policies together. An explicit deny anywhere ends the evaluation.",
  "layers[SCP, BOUNDARY, IDENTITY POLICY]: The effective permission is the intersection of all applicable layers. An allow in one layer does not override a missing allow in another.",
  "lock[PRINCIPAL, CONDITIONS]: Tighten access with condition keys like aws:PrincipalOrgID and aws:SourceVpce. Least privilege is a design default, not a cleanup task.")
X("aws-016",
  "flow[PRINCIPAL, STS, ASSUMEROLE]: A role gives temporary credentials through STS AssumeRole. No long-lived access keys exist.",
  "lock[TRUST POLICY, PERMISSIONS]: The trust policy controls who can assume the role. The permission policy controls what the role can do.",
  "flow[ACCOUNT A, ACCOUNT B, CROSS-ACCOUNT]: For third parties, require an external ID to prevent the confused deputy problem. For EC2, use instance profiles.")
X("aws-022",
  "layers[ORGANIZATION, OU, ACCOUNT]: Organizations groups accounts into OUs. SCPs attach to OUs and set the maximum available permissions.",
  "lock[SCP, ACCOUNT]: SCPs never grant permissions. They do not restrict the management account, so keep workloads out of it.",
  "states[LANDING ZONE, GUARDRAILS, ACCOUNTS]: Control Tower automates a landing zone with preventive and detective guardrails.")
X("aws-026",
  "layers[VPC, SUBNET, ROUTE TABLE]: A subnet lives in one AZ. Its route table makes it public, with a route to an internet gateway, or private.",
  "flow[PRIVATE SUBNET, NAT GATEWAY, EGRESS]: A NAT gateway gives private subnets outbound-only internet access. It has hourly and per-GB costs.",
  "lock[CIDR, PEERING]: Plan CIDR ranges up front. Overlapping ranges block peering, Transit Gateway routing and hybrid connectivity later.")
X("aws-032",
  "lock[SECURITY GROUP, ENI]: Security groups are stateful and attach to ENIs. They support allow rules only, and return traffic is automatic.",
  "lock[NACL, SUBNET]: NACLs are stateless, ordered and subnet-wide. You must allow ephemeral return ports explicitly.",
  "scale[SG REFERENCE, NACL DENY]: Use SG-to-SG references for tier-to-tier rules. Use NACLs for coarse subnet-wide denies, like blocking a CIDR.")
X("aws-036",
  "layers[KMS KEY, DATA KEY, DATA]: KMS uses envelope encryption. A data key encrypts data, and the KMS key encrypts the data key.",
  "scale[AWS MANAGED, CUSTOMER MANAGED]: Customer managed keys give you key policies, rotation control, cross-account use and audit. AWS managed keys give convenience.",
  "lock[KEY POLICY, PRINCIPAL]: Key policies are resource policies. A principal needs both the key policy and IAM to allow use.")
X("aws-042",
  "lock[INTERNET, BUCKET]: Enable Block Public Access at the account level. Use bucket owner enforced to disable ACLs.",
  "flow[OWNER, CLIENT, PRESIGNED URL]: Presigned URLs grant time-limited access to one object. They carry the signer's permissions, so sign with a scoped role.",
  "lock[BUCKET POLICY, CONDITIONS]: Restrict buckets by VPC endpoint or organization with policy conditions. Default to SSE-KMS for sensitive data.")
X("aws-046",
  "scale[SECRETS MANAGER, PARAMETER STORE]: Secrets Manager adds native rotation and cross-region replication at a per-secret cost. Parameter Store SecureString is cheaper but has no native rotation.",
  "lock[CODE, SECRET]: Never store secrets in code, AMIs or images. Fetch them at runtime with a scoped role, and cache them briefly.")
X("aws-052",
  "flow[PRIVATE SUBNET, S3, ENDPOINT]: VPC endpoints keep service traffic on the AWS network. Traffic does not need a NAT gateway or internet gateway.",
  "scale[GATEWAY EP, INTERFACE EP]: Gateway endpoints serve S3 and DynamoDB through route tables at no charge. Interface endpoints are ENIs with hourly and per-GB costs.",
  "split[CONSUMER VPC, PRIVATELINK, SERVICE]: PrivateLink exposes your own service privately to other VPCs. It avoids peering and overlapping-CIDR problems.")
X("aws-056",
  "lock[REQUESTS, WAF]: WAF filters layer-7 requests on CloudFront, ALB and API Gateway. Shield Standard is automatic; Advanced adds DDoS response and cost protection.",
  "split[ACCOUNT, DETECTORS, FINDING]: GuardDuty detects threats from logs. Macie classifies sensitive S3 data. Inspector scans for vulnerabilities.",
  "states[FINDING, SECURITY HUB, RESPONSE]: Security Hub aggregates findings. Route high-severity findings to an automated or on-call response.")
X("aws-062",
  "flow[USER, USER POOL, JWT]: A Cognito user pool handles sign-up and sign-in. It issues JWTs to the app.",
  "flow[JWT, IDENTITY POOL, AWS CREDENTIALS]: An identity pool exchanges tokens for temporary AWS credentials. The client can then call AWS services directly.",
  "lock[API GATEWAY, AUTHORIZER]: API Gateway validates JWTs with a Cognito or Lambda authorizer. Authorization logic stays out of each backend.")
X("aws-066",
  "states[API CALL, CLOUDTRAIL, S3]: CloudTrail records API activity. An organization trail to a locked, separate log account resists tampering.",
  "scale[CLOUDTRAIL, CONFIG]: CloudTrail answers who did what. Config answers what the configuration was and whether it complied.",
  "loop[CHANGE, CONFIG RULE, REMEDIATE]: Config rules evaluate compliance continuously. Pair them with automatic remediation for common drift.")
X("aws-072",
  "layers[VERSIONING, OBJECT LOCK, REPLICATION]: Versioning protects against overwrite. Object Lock gives WORM retention. Cross-region replication protects against regional loss.",
  "flow[REGION A, REGION B, SNAPSHOT COPY]: EBS and RDS snapshots are incremental. Copy them cross-region and cross-account for ransomware resilience.",
  "split[AWS BACKUP, POLICY, SERVICES]: AWS Backup centralizes backup plans and vault lock across services. Test restores, because an untested backup is a hope.")
X("aws-076",
  "layers[ALB, APP TIER, DATA TIER]: Only the load balancer is internet-facing. App and data tiers sit in private subnets.",
  "lock[APP TIER, DATA TIER]: Allow each tier only from the tier above with SG references. Use roles, encryption and logging at every layer.",
  "split[BREACH, TIERS, BLAST RADIUS]: Defense in depth limits blast radius. One compromised tier must not give direct access to data.")
X("aws-082",
  "states[TIMED SET, MISSES, RULES]: Answer 20 domain-1 questions at 90 seconds each. Find the key word in each question stem, and eliminate the distractor options first.")
X("aws-086",
  "loop[WEAK TOPIC, EXPLAIN, RETEST]: Review the three weakest security topics. Explain each out loud with the exact terms, then retest.")
X("aws-091",
  "split[REGION, AZS, AZ]: An AZ is one or more isolated data centers. Multi-AZ survives a facility failure inside one region.",
  "scale[MULTI-AZ, MULTI-REGION]: Multi-region survives a regional outage but adds data replication, routing and cost complexity.",
  "scale[TARGET, COST]: Derive the topology from the availability target and RTO/RPO. Stateless tiers make every option cheaper.")
X("aws-092",
  "scale[ALB, NLB]: ALB routes HTTP by host and path. NLB handles TCP and UDP at high throughput with static IPs.",
  "states[METRIC, TARGET TRACKING, CAPACITY]: Target tracking keeps a metric, like CPU or requests per target, at a set value. It is the default scaling policy.",
  "loop[HEALTH CHECK, REPLACE, SERVE]: Health checks plus multiple AZs give self-healing. Tune deregistration delay and warm-up to avoid flapping.")
X("aws-101",
  "queue[PRODUCER, SQS, CONSUMER, DLQ]: SQS decouples producers from consumers and absorbs spikes. Standard queues give at-least-once delivery; FIFO gives ordered, exactly-once processing per group.",
  "states[RECEIVE, INVISIBLE, VISIBLE]: Received messages become invisible for the visibility timeout. Set the timeout above the maximum processing time, or you get duplicates.",
  "queue[PRODUCER, SQS, CONSUMER, DLQ]: maxReceiveCount moves poison messages to a DLQ. Alarm on DLQ depth and use redrive after the fix.")
X("aws-102",
  "split[PUBLISHER, SNS, SQS]: SNS fans out one message to many subscribers. SNS to SQS fan-out gives each consumer a durable, independent queue.",
  "flow[SOURCE, EVENTBRIDGE, TARGET]: EventBridge routes events by content-based rules. It supports SaaS sources, schedules, archive and replay.",
  "scale[SNS, EVENTBRIDGE]: Use SNS for high-throughput simple fan-out. Use EventBridge for routing by content across many producers and consumers.")
X("aws-111",
  "states[TASK, CHOICE, END]: Step Functions orchestrates steps as a state machine. Built-in Retry and Catch replace custom error-handling code.",
  "scale[WAIT STATE, TASK TOKEN]: A Wait state pauses for a duration or timestamp. .waitForTaskToken pauses until an external system calls back with the token.",
  "scale[STANDARD, EXPRESS]: Standard workflows run up to a year with exactly-once execution and full history. Express workflows suit high-volume, short-lived events.")
X("aws-112",
  "loop[ASYNC INVOKE, FAIL, RETRY]: Asynchronous invocations retry twice by default. Route final failures to an on-failure destination or DLQ.",
  "lock[REGION POOL, FUNCTION]: Reserved concurrency caps one function and protects downstream systems. Provisioned concurrency removes cold starts at a cost.",
  "states[START, 15 MIN, TIMEOUT]: The 15-minute limit is a design signal. Use Step Functions or containers for long or stateful work.")
X("aws-121",
  "flow[PRIMARY, STANDBY, SYNC REPLICATION]: Multi-AZ keeps a synchronous standby for automatic failover. The classic standby serves no reads.",
  "split[APP, PRIMARY, READ REPLICA]: Read replicas use asynchronous replication for read scaling and cross-region DR. Reads can be stale by the replication lag.",
  "flow[LAMBDA, RDS PROXY, DATABASE]: RDS Proxy pools connections. It protects the database from Lambda connection storms and shortens failover impact.")
X("aws-122",
  "split[WRITER, CLUSTER VOLUME, COPIES]: Aurora separates compute from a shared storage volume with six copies across three AZs. Failover is fast because all instances share one storage volume.",
  "flow[PRIMARY REGION, SECONDARY, GLOBAL DATABASE]: Global Database replicates to other regions in about a second. It supports low-latency global reads and fast regional recovery.",
  "scale[PROVISIONED, SERVERLESS V2]: Serverless v2 scales capacity in fine steps. It suits variable load; steady load is often cheaper provisioned.")
X("aws-131",
  "split[ITEMS, PARTITION KEY, PARTITION]: The partition key decides data distribution. A low-cardinality key creates hot partitions and throttling.",
  "layers[ACCESS PATTERNS, KEYS, INDEXES]: Design keys from access patterns first. A GSI adds a second access pattern with eventual consistency.",
  "cache[APP, DAX, DYNAMODB]: DAX gives microsecond reads for read-heavy workloads. Streams emit item changes for event-driven processing.")
X("aws-132",
  "scale[RTO/RPO, COST]: RTO is acceptable downtime. RPO is acceptable data loss. Both drive the DR strategy and its cost.",
  "states[BACKUP, PILOT LIGHT, WARM, ACTIVE]: Backup and restore is cheapest with hours of RTO. Pilot light, warm standby and active-active trade cost for faster recovery.",
  "loop[PLAN, GAME DAY, FIX]: Teams that skip regular failover tests do not know their real RTO. Run game days and measure the real RTO.")
X("aws-141",
  "split[DNS QUERY, ROUTE 53, ENDPOINT]: Route 53 policies include simple, weighted, latency, failover, geolocation, geoproximity and multivalue.",
  "states[HEALTHY, CHECK FAILS, FAILOVER]: Health checks drive failover routing. DNS TTL limits how fast clients follow a change.",
  "flow[APEX, ALIAS, AWS RESOURCE]: Alias records point the zone apex to AWS resources at no query cost.")
X("aws-142",
  "cache[USER, EDGE, ORIGIN]: CloudFront caches at edge locations. Origin access control keeps the S3 origin private.",
  "flow[CLIENT, ANYCAST IP, AWS BACKBONE]: Global Accelerator gives static anycast IPs and routes over the AWS backbone. It fits non-HTTP traffic and fast regional failover.",
  "scale[CLOUDFRONT, GLOBAL ACCEL.]: Choose CloudFront for cacheable HTTP content. Choose Global Accelerator for TCP/UDP, static IPs or instant failover.")
X("aws-151",
  "split[WORKLOAD, FAMILY, INSTANCE]: Instance families target compute, memory, storage or accelerated workloads. Graviton often gives better price-performance.",
  "scale[CLUSTER, SPREAD]: Cluster placement gives low latency inside one AZ. Spread placement isolates instances on separate hardware.",
  "split[LARGE SYSTEM, PARTITION GROUP, RACK]: Partition placement isolates groups of instances by rack. It suits HDFS, Cassandra and Kafka.")
X("aws-152",
  "scale[EBS, EFS]: EBS is block storage for one instance in one AZ, with gp3 as the default. EFS is a shared NFS file system across AZs.",
  "split[WORKLOAD, FSX, FILE SYSTEM]: FSx gives managed Windows, Lustre, NetApp ONTAP and OpenZFS. Choose by protocol and performance needs.",
  "lock[STOP, INSTANCE STORE]: Instance store gives the highest IOPS but loses data on stop. Use it only for caches, buffers and replicated data.")
X("aws-161",
  "states[STANDARD, IA, GLACIER IR, DEEP ARCHIVE]: Storage classes trade storage price against retrieval cost and latency. Intelligent-Tiering fits unknown access patterns.",
  "states[30 DAYS, 90 DAYS, EXPIRE]: Lifecycle rules transition and expire objects automatically. Watch minimum storage durations and per-object transition fees.",
  "coins[MONTH]: Small objects in IA classes can cost more than Standard. Model the cost before you apply a rule.")
X("aws-162",
  "split[LARGE OBJECT, MULTIPART, PARTS]: Multipart upload parallelizes large uploads and retries only failed parts. Byte-range fetches parallelize downloads.",
  "flow[DISTANT CLIENT, EDGE, BUCKET]: Transfer Acceleration routes uploads through edge locations. It helps long-distance uploads, not nearby ones.",
  "split[REQUESTS, PREFIXES, PREFIX]: S3 scales request rates per prefix. Spread high request rates across many prefixes.")
X("aws-171",
  "scale[REDIS/VALKEY, MEMCACHED]: Redis-compatible engines give replication, persistence and data structures. Memcached is simple, multithreaded and has no persistence.",
  "scale[LAZY LOADING, WRITE-THROUGH]: Lazy loading caches on a miss and can serve stale data. Write-through keeps data fresh but caches unread data.",
  "lock[MASS EXPIRY, DATABASE]: Set TTLs with jitter and coalesce requests. Otherwise a cache stampede overloads the database.")
X("aws-172",
  "scale[HTTP API, REST API]: HTTP APIs are cheaper and lower latency. REST APIs add usage plans, API keys, request validation and caching.",
  "lock[TRAFFIC, THROTTLING]: Throttling and usage plans protect backends from bursts and abusive clients.",
  "flow[API GATEWAY, VPC LINK, PRIVATE SERVICE]: VPC Link connects API Gateway to private load balancers. Services stay out of public subnets.")
X("aws-181",
  "scale[ECS, EKS]: ECS is AWS-native and simpler to operate. EKS gives Kubernetes portability and its ecosystem, with more operational overhead.",
  "scale[FARGATE, EC2 LAUNCH]: Fargate removes server management and bills per task. The EC2 launch type gives GPUs, custom AMIs and better cost at steady scale.")
X("aws-182",
  "queue[PRODUCERS, KDS SHARDS, CONSUMERS, ARCHIVE]: Kinesis Data Streams orders records per shard and supports replay within retention. Each shard has fixed write and read limits.",
  "flow[STREAM, FIREHOSE, DESTINATION]: Firehose buffers and delivers to S3, Redshift or OpenSearch with no consumer code. It cannot replay.",
  "scale[KINESIS, MSK]: Choose MSK when you need Kafka APIs or ecosystem tools. Choose Kinesis for a fully managed AWS-native stream.")
X("aws-191",
  "layers[S3 LAKE, GLUE CATALOG, ATHENA]: S3 stores the data, Glue catalogs the schema and Athena queries with serverless SQL.",
  "coins[QUERY]: Athena bills per byte scanned. Columnar Parquet and partitioning reduce cost and latency.",
  "lock[ANALYST, TABLE]: Lake Formation gives column- and row-level permissions. Redshift fits heavy, repeated warehouse workloads.")
X("aws-192",
  "split[ACCESS PATTERN, CHOOSER, ENGINE]: Choose a purpose-built database by access pattern and consistency need, not by habit.",
  "scale[RELATIONAL, PURPOSE-BUILT]: Relational engines fit OLTP joins and transactions; Redshift fits OLAP. DynamoDB, Neptune, OpenSearch and Timestream fit key-value, graph, search and time series.")
X("aws-201",
  "scale[SITE-TO-SITE VPN, DIRECT CONNECT]: VPN is fast to set up over the internet. Direct Connect gives private, consistent bandwidth but takes weeks to provision.",
  "split[OFFICE, TRANSIT GATEWAY, VPCS]: Transit Gateway is a regional hub for VPCs and on-premises networks. It replaces a mesh of peering connections.",
  "lock[VPC A, VPC C]: VPC peering is non-transitive. Traffic cannot pass through a middle VPC.")
X("aws-202",
  "scale[DATASYNC, SNOWBALL]: DataSync moves files online with scheduling and verification. Snow devices move multi-terabyte data sets offline.",
  "flow[SOURCE DB, DMS, TARGET DB]: DMS migrates databases with change data capture for minimal downtime. SCT converts schemas between engines.",
  "flow[SERVERS, MGN, AWS]: Application Migration Service rehosts servers with continuous replication and a short cutover.")
X("aws-211",
  "scale[ON-DEMAND, SAVINGS PLANS]: On-Demand gives flexibility at full price. Savings Plans and Reserved Instances discount a one- or three-year commitment.",
  "lock[SPOT, INTERRUPTION]: Spot gives deep discounts but AWS reclaims capacity with a two-minute notice. Use it for fault-tolerant, stateless work.",
  "layers[SPOT BURST, ON-DEMAND, COMMITTED BASE]: Commit the steady baseline, burst on On-Demand and run batch on Spot. Right-size before you commit.")
X("aws-212",
  "coins[MONTH]: Cost Explorer shows trends. Budgets alert on thresholds. The Cost and Usage Report gives line-item detail.",
  "split[BILL, COST TAGS, TEAM]: Cost allocation tags attribute spend to teams and products. Without them, no one owns the bill.",
  "loop[DATA, RECOMMEND, ACT]: Compute Optimizer and Trusted Advisor recommend right-sizing. Review them on a fixed schedule.")
X("aws-221",
  "coins[GB]: Egress to the internet and cross-AZ traffic cost money. Ingress is usually free.",
  "scale[NAT GATEWAY, GATEWAY ENDPOINT]: NAT gateway processing charges per GB. Route S3 and DynamoDB traffic through free gateway endpoints.",
  "flow[ORIGIN, CLOUDFRONT, USERS]: CloudFront egress is often cheaper than direct S3 egress for web content.")
X("aws-222",
  "scale[LAMBDA, CONTAINERS]: Lambda is cheapest for low or spiky load. At steady state, containers or EC2 often win. Find the break-even point with real traffic.",
  "coins[MONTH]: DynamoDB on-demand fits unpredictable traffic. Provisioned capacity with auto scaling is cheaper for predictable traffic.",
  "states[UNUSED, ORPHANED, DELETE]: Orphaned resources, like unattached volumes and old snapshots, cost money every month. Hunt them on a schedule.")
X("aws-231",
  "layers[OPS, SECURITY, RELIABILITY, PERFORMANCE]: The Well-Architected Framework has six pillars, including cost and sustainability. Each pillar has design principles and review questions.",
  "scale[ONE PILLAR, ANOTHER PILLAR]: Pillars conflict. Make the trade-off explicit and record it.",
  "loop[REVIEW, RISKS, IMPROVE]: Run reviews per workload. The output is a prioritized list of high-risk issues.")
X("aws-232",
  "flow[SERVICES, CLOUDWATCH, ALARM]: CloudWatch collects metrics and logs. Alarm on symptoms like latency and error rate, not only on CPU.",
  "states[API, LAMBDA, DYNAMODB]: X-Ray traces a request across services and shows where latency accumulates.",
  "split[METRICS, COMPOSITE ALARM, PAGE]: Composite alarms reduce noise. Metric filters turn log patterns into metrics.")

# ======================= Future-proofing =======================
X("fut-01",
  "flow[TEXT, TOKENIZER, TOKENS]: Models process tokens, not characters. Cost, latency and limits are all measured in tokens.",
  "loop[CONTEXT, PREDICT, APPEND]: The model predicts one token at a time from everything in the context window.",
  "scale[LOW TEMPERATURE, HIGH TEMPERATURE]: Temperature trades determinism for variety. Use low values for extraction and code.")
X("fut-02",
  "states[PLAN, IMPLEMENT, VERIFY]: Agentic coding works best as plan, small steps, then verification with tests.",
  "layers[CONTEXT, CHECKS, REVIEW]: Give the agent context and automated checks. Your leverage moves to direction, review and verification.",
  "lock[AGENT OUTPUT, MERGE]: Review agent code like a junior engineer's PR. Speed without verification only ships bugs faster.")
X("fut-03",
  "loop[CHANGE, EVAL SET, SCORE]: An eval is a fixed set of real cases with pass criteria and automated graders.",
  "split[OUTPUT, GRADERS, GRADER]: Mix code checks, rubric grading by a model and human spot checks. Calibrate the model grader against humans.",
  "scale[BASELINE, CANDIDATE]: Run evals on every prompt or model change. Block releases on regressions.")
X("fut-04",
  "flow[QUERY, RETRIEVER, CHUNKS]: RAG retrieves relevant chunks, then puts them in the prompt for the model to answer from.",
  "split[DOCUMENT, CHUNKER, CHUNK]: Chunk size and boundaries decide what retrieval can find. Bad chunking causes most bad answers.",
  "scale[RETRIEVAL RECALL, ANSWER QUALITY]: Measure retrieval recall separately from answer quality. You cannot fix generation if the right chunk never arrives.")
X("fut-05",
  "scale[BM25, VECTORS]: Keyword search matches exact terms. Vector search matches meaning.",
  "split[QUERY, HYBRID, RE-RANKER]: Hybrid search combines both and re-ranks the merged results.",
  "lock[CODES AND IDS, VECTOR SEARCH]: Exact identifiers, like drug codes, need keyword matching. Embeddings blur them.")
X("fut-06",
  "flow[APP, MODEL, TRACE]: Trace every model call: prompt version, inputs, outputs, tool calls, tokens, latency and cost.",
  "states[REQUEST, SPANS, DASHBOARD]: OpenTelemetry GenAI conventions are emerging as the standard span format.",
  "lock[LOGS, SENSITIVE DATA]: Redact sensitive data before logging. In regulated domains, logs are part of your compliance scope.")
X("fut-07",
  "lock[UNTRUSTED TEXT, AGENT]: Prompt injection hides instructions in content the model reads. Treat all retrieved and user content as data.",
  "lock[AGENT, HIGH-IMPACT TOOL]: Excessive agency is the real risk. Limit tool permissions and gate high-impact actions behind approval.",
  "split[THREATS, OWASP LLM TOP 10, CONTROL]: Use the OWASP Top 10 for LLM applications as the review checklist.")
X("fut-08",
  "cache[REQUEST, PROMPT CACHE, MODEL]: Prompt caching, batching and shorter outputs cut cost without changing models.",
  "split[REQUEST, ROUTER, MODEL]: Route easy steps to small models and hard steps to large ones.",
  "scale[COST, QUALITY]: Prove each optimization with evals. A cheaper pipeline that fails silently is more expensive.")
X("fut-09",
  "split[WRITE, REPLICAS, REPLICA]: Replicas can disagree for a time. Consistency models define what readers can see.",
  "scale[CONSISTENCY, AVAILABILITY]: CAP: during a partition you choose consistency or availability. PACELC: otherwise you trade latency for consistency.",
  "scale[STRONG, EVENTUAL]: Choose per feature. Payments and inventory need strong consistency; feeds and counters tolerate eventual consistency.")
X("fut-10",
  "loop[REQUEST, TIMEOUT, RETRY]: Timeouts are ambiguous: the server may have done the work. Clients retry, so servers receive duplicates.",
  "lock[DUPLICATE, IDEMPOTENCY KEY]: An idempotency key stores the first result and replays it for duplicates. Exactly-once delivery is a myth; exactly-once effect is the goal.",
  "states[1S, 2S, 4S + JITTER]: Use exponential backoff with jitter. Synchronized retries create retry storms that extend outages.")
X("fut-11",
  "scale[DB WRITE, QUEUE PUBLISH]: Dual writes to a database and a broker can diverge when one fails.",
  "queue[TRANSACTION, OUTBOX TABLE, RELAY, BROKER]: The outbox pattern writes the event in the same transaction. A relay or CDC publishes it later.",
  "lock[DUPLICATE EVENT, CONSUMER]: The relay delivers at least once. Consumers must be idempotent.")
X("fut-12",
  "states[ORDER, PAYMENT, FULFILLMENT]: A saga splits a business transaction into local transactions across services. There is no global lock.",
  "loop[STEP FAILS, COMPENSATE, CONSISTENT]: Each step has a compensating action. Compensation is semantic undo, not rollback.",
  "scale[ORCHESTRATION, CHOREOGRAPHY]: Orchestration centralizes flow and visibility. Choreography decouples services but hides the end-to-end flow.")
X("fut-13",
  "lock[CLIENT, RATE LIMITER]: Token bucket allows bursts up to a limit. Sliding window gives smoother, fairer limits.",
  "queue[PRODUCER, BOUNDED BUFFER, CONSUMER, SHED]: Backpressure slows producers when consumers fall behind. Bounded queues prevent memory blowups.",
  "flow[SERVICE, CLIENT, HTTP 429]: Return 429 with Retry-After. Shed low-priority load first to protect critical paths.")
X("fut-14",
  "scale[CACHE-ASIDE, WRITE-THROUGH]: Cache-aside is simple and tolerant of cache failure. Write-through keeps cache fresh at write cost.",
  "states[TTL, EVENT, VERSIONED KEY]: Invalidate by TTL, by events or with versioned keys. Each trades freshness for complexity.",
  "lock[HOT KEY EXPIRY, DATABASE]: Protect against stampedes with request coalescing and jittered TTLs.")
X("fut-15",
  "scale[B-TREE, LSM TREE]: B-trees favour reads and in-place updates. LSM trees favour write throughput with compaction cost.",
  "lock[TRANSACTION A, TRANSACTION B]: Isolation levels trade anomalies for throughput: dirty reads, non-repeatable reads, phantoms and write skew.",
  "flow[QUERY, PLANNER, EXPLAIN]: EXPLAIN shows whether the planner uses your index. Measure before you add indexes, because each one slows writes.")
X("fut-16",
  "layers[SLI, SLO, ERROR BUDGET]: An SLI measures user experience. An SLO sets the target. The error budget is the allowed unreliability.",
  "states[BURN RATE, ALERT, ACTION]: Alert on error-budget burn rate, not on every error. This cuts alert fatigue.",
  "scale[FEATURES, RELIABILITY]: When the budget is spent, reliability work takes priority. This turns a debate into a policy.")
X("fut-17",
  "layers[GOLDEN PATH, TEMPLATES, PIPELINES]: Platform engineering gives teams paved roads with sensible defaults. Developer experience is the product.",
  "lock[TERRAFORM PLAN, POLICY]: Reusable IaC modules encode standards. Policy as code enforces them before apply.",
  "states[DECLARED, ACTUAL, DRIFT]: Detect drift between code and the real environment. Manual changes are the main cause.")
X("fut-18",
  "split[YOUR CODE, DEPENDENCIES, PACKAGE]: Most of your attack surface is dependencies and the build pipeline.",
  "lock[ARTIFACT, SIGNATURE]: Pin versions, generate SBOMs, sign artifacts and verify signatures at deploy time.",
  "lock[CI TOKEN, REPOSITORY]: Give CI tokens least privilege and short lifetimes. SLSA levels give a maturity path.")
X("fut-19",
  "flow[APP, AUTH SERVER, AUTH CODE]: OAuth 2.0 delegates authorization. The authorization code flow exchanges a code for tokens on the back channel.",
  "lock[PUBLIC CLIENT, PKCE]: PKCE protects public clients like mobile apps from code interception.",
  "scale[ACCESS TOKEN, ID TOKEN]: OIDC adds an ID token for identity. Access tokens are for APIs; ID tokens are for the client.")
X("fut-20",
  "layers[CONTEXT, CONTAINER, COMPONENT]: C4 gives four zoom levels: context, containers, components and code. Most teams need only the first two.",
  "split[AUDIENCE, DIAGRAM, LEVEL]: Each diagram targets one audience. Use a legend and consistent notation.")
X("fut-21",
  "states[CONTEXT, DECISION, CONSEQUENCES]: An ADR records context, options, the decision and its consequences.",
  "lock[ACCEPTED ADR, EDIT]: ADRs are immutable. A new ADR supersedes an old one, so history stays readable.")
X("fut-22",
  "layers[PROBLEM, GOALS, PROPOSAL, RISKS]: A design doc states problem, goals, non-goals, proposal, alternatives and risks.",
  "lock[SCOPE, NON-GOALS]: Non-goals prevent scope creep. Ask reviewers for specific feedback, not general approval.")
X("fut-23",
  "scale[BATCH, STREAMING]: Batch is simpler and cheaper. Streaming gives lower latency with more operational cost.",
  "flow[OLTP DB, CDC, PIPELINE]: Change data capture streams database changes without dual writes.",
  "layers[GOLD, SILVER, BRONZE]: Medallion layers separate raw, cleaned and business-ready data.")
X("fut-24",
  "lock[USER, SENSITIVE DATA]: Regulated systems need access control, encryption, integrity checks and audit logs.",
  "states[ACCESS, AUDIT LOG, REVIEW]: Apply minimum necessary access and log who accessed what.",
  "scale[DESIGNED IN, BOLTED ON]: Compliance designed in is cheap. Compliance bolted on later is a rewrite.")
X("fut-25",
  "split[REVIEW, LABELS, COMMENT]: Separate blocking issues from nits and questions. Reviewers then know what must change.",
  "loop[ASK, EXPLAIN, DELEGATE]: Ask questions and explain the why. Reviews that teach scale your judgment across the team.")
X("fut-26",
  "states[PROBLEM, ARCHITECTURE, RESULTS]: A case study shows problem, constraints, architecture, decisions and measured results. Link the ADRs and diagrams.")

# ======================= Communication =======================
X("com-01",
  "states[CONCLUSION, REASON, DETAIL]: BLUF puts the conclusion first, then the reason, then detail. Readers who stop after one line still get the answer.",
  "scale[NARRATIVE, BLUF]: Engineers often narrate chronologically. Leaders read for the decision, so lead with it.")
X("com-02",
  "layers[AVAILABILITY, DURABILITY, RESILIENCE]: Availability is the share of time a system serves requests. Durability is the probability data survives.",
  "scale[RESILIENCE, FAULT TOLERANCE]: Resilience is recovery after failure. Fault tolerance keeps the system operating during a failure.",
  "lock[CLAIM, METRIC]: Never say a system is reliable without the metric and the window.")
X("com-03",
  "loop[OPERATION, REPEAT, SAME STATE]: Idempotent means repeated execution leaves the same state. Eventual consistency means replicas converge after writes stop.",
  "split[WRITE, QUORUM, NODE]: A quorum is the minimum agreeing nodes for a read or write. A partition is a network split between nodes.")
X("com-04",
  "states[CONTEXT, PROBLEM, OPTIONS, ASK]: Present a design in 90 seconds: one-line context, one-line problem, two options with trade-offs, recommendation, ask.",
  "lock[EXPLANATION, CLEAR ASK]: End with a clear ask. Without one, the meeting produces discussion, not a decision.")
X("com-05",
  "states[QUESTION, DISCUSS, DECISION]: State the single question at the start. Capture side topics in a parking lot with owners.",
  "loop[DRIFT, REDIRECT, DECIDE]: Redirect drift politely and summarize decisions at the end. This is facilitation, not control.")
X("com-06",
  "lock[DESIGN, FAILURE QUESTION]: Strong review questions expose risk: what fails, how do we detect it, how do we roll back?",
  "flow[REVIEWER, AUTHOR, ONE QUESTION]: Ask about assumptions and limits, one question at a time. Curiosity gets better answers than challenge.")
X("com-07",
  "states[DONE, NEXT, BLOCKED]: Status updates report outcomes, the single next priority and blockers with an owner who can unblock.",
  "scale[ACTIVITY, OUTCOME]: \"Worked on X\" is activity. \"X shipped, error rate down 30%\" is outcome.")
X("com-08",
  "states[IMPACT, MITIGATION, NEXT UPDATE]: Incident updates lead with customer impact, then current mitigation, then the next update time.",
  "loop[UPDATE, WORK, UPDATE]: Keep a fixed cadence even with no news. Silence makes stakeholders assume the worst.")
X("com-09",
  "scale[CONCERN, EVIDENCE]: Disagree with evidence and an alternative, not with preference.",
  "states[DEBATE, DECISION, COMMIT]: After the decision, commit fully and visibly. Relitigating erodes trust.")
X("com-10",
  "scale[OPTIMIZE X, COST Y]: Frame every decision as optimizing one property at the cost of another. \"Best\" without context is not an argument.",
  "flow[DECISION, STAKEHOLDERS, TRADE-OFF]: Naming the cost up front prevents surprise and shows judgment.")
X("com-11",
  "scale[LOW, HIGH]: Give estimates as ranges with a confidence level. Single numbers hide uncertainty.",
  "lock[ESTIMATE, KEY UNKNOWN]: Name the biggest unknown and the date you expect to resolve it. Re-estimate as you learn.")
X("com-12",
  "states[P50, P95, P99]: Report latency as percentiles. Averages hide the tail that users feel.",
  "flow[REQUESTS, SERVICE, THROUGHPUT]: Throughput is work per second. Saturation is how full a resource is, and it predicts latency spikes.")
X("com-13",
  "lock[IDENTITY, PERMISSION]: Authentication proves identity. Authorization decides permitted actions.",
  "split[COMPROMISE, SYSTEM, BLAST RADIUS]: Blast radius is the damage scope of one failure or breach. Least privilege reduces it.")
X("com-14",
  "scale[OLTP, OLAP]: OLTP serves many small transactional reads and writes. OLAP serves large analytical scans.",
  "states[SCHEMA CHANGE, MIGRATE, BACKFILL]: Schema evolution changes structure without breaking readers. A backfill applies new logic to historical data.")
X("com-15",
  "states[AGENDA, TIMEBOX, OUTCOMES]: Send an agenda that names the decision needed. Timebox each item.",
  "flow[MEETING, ACTION ITEMS, OWNERS]: Close with owners and dates. A meeting without them was a conversation.")
X("com-16",
  "split[COMMENT, LABEL, TYPE]: Label review comments as blocking, nit or question. Authors then prioritize correctly.",
  "flow[REVIEWER, AUTHOR, WHY]: Explain the why and suggest the how. Specific praise reinforces good patterns.")
X("com-17",
  "flow[ENGINEER, STAKEHOLDER, IMPACT]: Lead with the impact on the listener's goals. Define any necessary term once.",
  "scale[JARGON, ANALOGY]: One good analogy beats three technical paragraphs. Check understanding by asking them to restate it.")
X("com-18",
  "states[CONTEXT, OPTIONS, DECISION]: Write ADRs for a reader one year from now. Put options in a table with trade-offs.",
  "lock[CONSEQUENCES, HONESTY]: List negative consequences too. Hidden costs make the ADR useless later.")
X("com-19",
  "scale[PERSON, SYSTEM]: Blameless language describes systems and decisions, not people.",
  "loop[INCIDENT, FACTORS, ACTIONS]: Identify contributing factors, not one root cause. Actions change the system, not the people.")
X("com-20",
  "states[REQUIREMENTS, ENTITIES, API, DESIGN]: Drive the interview: functional and non-functional requirements, entities, API, high-level design, deep dives.",
  "loop[ASSUME, STATE, CHECK IN]: State assumptions and numbers out loud. Check in at each transition.")
X("com-21",
  "split[THREAD, SUMMARY, ITEM]: Summarize a long thread as decision, open questions, owners and dates, with a link to the source.",
  "scale[HISTORY, DECISION]: Drop history that does not change the decision.")
X("com-22",
  "lock[QUESTION, GUESS]: Say \"I don't know yet\" instead of guessing. Separate facts from assumptions.",
  "states[UNKNOWN, CHECK, FOLLOW-UP]: Commit to what you check next and when you reply. Then reply on time.")
X("com-23", "loop[RECORD, SCORE, FIX]: Record a three-minute design explanation. Score clarity, precision and focus, then fix one thing.")
X("com-24", "scale[PREVIOUS, CURRENT]: Record a new topic and compare scores. Track the trend, not one result.")
X("com-25", "states[REQUIREMENTS, DESIGN, DEEP DIVE]: Run a full 45-minute mock with the same talk-track. Score yourself on the rubric afterwards.")
X("com-26", "coins[WEEK]: The exit criterion is a four-week average explain score of 8/10 or more.")

# ======================= Financial literacy =======================
X("fin-01",
  "scale[ASSETS, LIABILITIES]: Net worth is assets minus liabilities. Track the trend monthly, not one snapshot.",
  "flow[INCOME, SPENDING, CASH FLOW]: Cash flow is income minus spending. Positive cash flow funds every other goal.")
X("fin-02",
  "coins[MONTH]: Savings rate is money saved divided by take-home pay. Early on, it matters more than investment returns.",
  "loop[TRACK, REVIEW, ADJUST]: Measure it from real expense data every month. Small, consistent increases compound.")
X("fin-03",
  "lock[INCOME SHOCK, EMERGENCY FUND]: An emergency fund covers three to six months of essential expenses. It prevents forced selling and high-interest debt.",
  "scale[LIQUIDITY, RETURN]: Keep it liquid and safe, in savings or short fixed deposits. It is insurance, not an investment.")
X("fin-04",
  "coins[YEAR]: Compounding grows returns on past returns. Time in the market drives most of the outcome.",
  "states[START, DOUBLE, DOUBLE AGAIN]: The rule of 72 estimates doubling time: 72 divided by the annual rate. Fees and inflation compound too.")
X("fin-05",
  "scale[NOMINAL RETURN, INFLATION]: Real return is roughly nominal return minus inflation.",
  "coins[YEAR]: A deposit rate below inflation loses purchasing power. Use Nepal Rastra Bank CPI data for the inflation figure.")
X("fin-06",
  "layers[SLAB 1, SLAB 2, SLAB 3]: Nepal taxes income in progressive slabs. Only the income inside each slab pays that slab's rate.",
  "flow[SALARY, EMPLOYER, IRD]: Employers withhold TDS monthly. Verify the current fiscal year's slabs on ird.gov.np, because they change.")
X("fin-07",
  "split[SALARY, SCHEMES, SSF/CIT/EPF]: SSF, CIT and EPF are retirement schemes with employer and employee contributions.",
  "scale[TAX DEDUCTION, LIQUIDITY]: Contributions reduce taxable income up to a cap. Check withdrawal rules before you increase contributions.")
X("fin-08",
  "lock[LARGE LOSS, INSURANCE]: Insurance transfers large, unlikely losses. Insure what would damage your plan, not small costs.",
  "scale[TERM, ENDOWMENT]: Term life gives the most cover per rupee. Endowment bundles savings with insurance, usually at lower returns.")
X("fin-09",
  "coins[MONTH]: EMI depends on principal, rate and tenure. Compare loans by total interest paid, not the EMI alone.",
  "scale[PREPAY, INVEST]: Prepaying high-interest debt is a guaranteed return equal to the interest rate.")
X("fin-10",
  "scale[SAVINGS, FIXED DEPOSIT]: Fixed deposits pay more for locked money. Compare rates after withholding tax.",
  "lock[RATE, BANK HEALTH]: The highest rate can signal a weak bank. Check its financial health too.")
X("fin-11",
  "flow[INVESTOR, BROKER TMS, NEPSE]: You trade on NEPSE through a broker's TMS. A demat account holds shares, and Meroshare manages IPO applications.",
  "coins[TRADE]: Brokerage, SEBON fees, DP charges and capital gains tax reduce returns. Include them in every calculation.")
X("fin-12",
  "split[COMPANY, RATIOS, RATIO]: EPS is profit per share. P/E compares price with earnings. P/B compares price with book value.",
  "states[YEAR 1, YEAR 3, YEAR 5]: Read multi-year trends. One quarter tells you little.")
X("fin-13",
  "split[INVESTORS, FUND, HOLDINGS]: A mutual fund pools money into a diversified portfolio. Open-ended funds trade at NAV; closed-ended funds trade on the exchange.",
  "coins[MONTH]: An SIP invests a fixed amount monthly and averages the purchase price. Compare expense ratios and long-term records.")
X("fin-14",
  "split[PORTFOLIO, ASSET CLASSES, CLASS]: Asset allocation decides most of long-term risk and return.",
  "loop[TARGET MIX, DRIFT, REBALANCE]: Rebalance on a schedule back to the target mix. This sells high and buys low by rule.")
X("fin-15",
  "scale[SHORT HORIZON, LONG HORIZON]: Money needed soon belongs in safe, liquid assets. Long horizons can absorb volatility.",
  "states[PEAK, DRAWDOWN, RECOVERY]: Maximum drawdown shows the worst fall. Ask whether you can hold through it.")
X("fin-16",
  "lock[EMOTION, DECISION]: Loss aversion, herding, overconfidence and recency bias drive bad decisions.",
  "states[RULE, AUTOMATE, REVIEW]: Rules beat willpower. Automate saving and write decisions down before acting.")
X("fin-17",
  "coins[YEAR]: Fee drag compounds: a 1% annual fee creates a large gap over 20 years.",
  "scale[LOW COST, HIGH COST]: Compare total cost, including brokerage and taxes. A higher fee must earn its cost with evidence.")
X("fin-18",
  "layers[GOALS, ALLOCATION, RULES]: An Investment Policy Statement records goals, horizon, allocation and the actions you allow and forbid.",
  "lock[MARKET CRASH, YOUR RULE]: Write your crash behaviour before the crash. It replaces emotion with a policy.")
X("fin-19",
  "scale[REAL ESTATE, FUNDS]: Land and property have low liquidity, high transaction cost and concentration risk.",
  "coins[YEAR]: Gold can hedge inflation in some periods but pays no income. Count every cost before comparing returns.")
X("fin-20",
  "flow[FOREIGN CLIENT, BANK, NPR ACCOUNT]: Nepal Rastra Bank sets foreign-currency rules for individuals, and they change.",
  "lock[CONVERSION, RECORDS]: Track conversion costs and limits, and keep records for tax.")
X("fin-21",
  "coins[YEAR]: The retirement corpus depends on spending, inflation and returns. Small assumption changes move it a lot.",
  "scale[CONSERVATIVE, OPTIMISTIC]: The 4% rule is US-based. Model conservative and optimistic cases, and plan on the conservative one.")
X("fin-22",
  "split[INCOME, GOALS, GOAL]: Give each goal an amount, a date and a priority.",
  "scale[NEAR GOAL, FAR GOAL]: Near goals need safe assets. Far goals can take equity risk.")
X("fin-23",
  "split[HOUSEHOLD INCOME, BUDGET, SHARED]: Agree a shared budget, personal spending limits and joint goals. A joint account for shared costs keeps it simple.",
  "loop[MONTHLY TALK, REVIEW, ADJUST]: A short monthly money review prevents most conflict.")
X("fin-24",
  "layers[GROSS INCOME, DEDUCTIONS, TAXABLE]: Use every legal deduction within its cap.",
  "states[RECEIPTS, CALCULATE, FILE]: Keep statements and file on time. Missed deadlines cost more than the tax saved.")
X("fin-25", "loop[NET WORTH, SAVINGS RATE, ALLOCATION]: Once a year, review net worth, savings rate, allocation drift and goals. Change one thing.")
X("fin-26", "states[FUND PLAN, SAVINGS RATE, IPS]: Confirm the three deliverables: emergency fund plan, monthly savings-rate tracking and a written IPS.")

# ======================= Lead Engineer Path =======================
X("le-01",
  "scale[OUTPUT, OUTCOME]: A senior engineer owns output. A lead owns the team's outcomes.",
  "split[LEAD, LEVERAGE, TEAM]: Leverage comes from decisions, direction and growing others. Your own code becomes a smaller share of your impact.")
X("le-02",
  "states[TODAY, BETS, 12 MONTHS]: A technical vision states where the team aims to be in a year, and why.",
  "lock[STRATEGY, NON-GOALS]: Strategy picks a few bets and names the work you reject. Tie each big decision back to it.")
X("le-03",
  "split[DECISION, ROLES, ROLE]: Define who decides, who gives input and who receives the result. DACI and RAPID formalize this.",
  "states[RFC, DECIDE, COMMIT]: Use RFCs for expensive, hard-to-reverse decisions. Make small decisions fast.")
X("le-04",
  "flow[LEAD, ENGINEER, BRIEF]: Delegate with the why, the constraints and the definition of done.",
  "states[KICKOFF, CHECKPOINT, DONE]: Agree checkpoints instead of watching constantly. Match tasks to each person's growth edge.")
X("le-05",
  "flow[REPORT, LEAD, THEIR AGENDA]: A 1:1 belongs to the other person. Listen more than you talk.",
  "loop[ASK, REFLECT, COMMIT]: Ask coaching questions before giving answers. Track commitments on both sides.")
X("le-06",
  "states[SITUATION, BEHAVIOUR, IMPACT]: The SBI model names the situation, the behaviour and its impact. It makes feedback actionable.",
  "scale[PRAISE: PUBLIC, FIX: PRIVATE]: Praise in public, correct in private, and do both soon. Ask for feedback on your own leadership.")
X("le-07",
  "states[RISKIEST FIRST, MILESTONE, SHIP]: Sequence work so the riskiest unknown resolves first.",
  "split[PROJECT, MILESTONES, MILESTONE]: Each milestone ships something verifiable. Make dependencies and owners visible.")
X("le-08",
  "scale[SCOPE, DATE]: Protect dates by cutting scope, not by adding hours.",
  "flow[LEAD, STAKEHOLDER, OPTIONS]: Communicate changes early with options and their trade-offs.")
X("le-09",
  "split[COMMANDER, ROLES, RESPONDER]: The incident commander coordinates and does not debug. Assign comms, operations and scribe roles.",
  "states[MITIGATE, UPDATE, ROOT CAUSE]: Mitigate first, investigate later. Keep a fixed update cadence.")
X("le-10",
  "flow[TEAM, STAKEHOLDER, IMPACT]: Lead with business impact, not technical detail.",
  "loop[UPDATE, WEEK, UPDATE]: Predictable updates build more trust than heroic recoveries. Bring problems with options.")
X("le-11",
  "layers[BLUF, CONTEXT, OPTIONS, ASK]: A leadership one-pager puts the bottom line and the ask first.",
  "scale[ADJECTIVES, NUMBERS]: Use numbers, not adjectives. One page, readable in five minutes.")
X("le-12",
  "scale[VALUE, COST OF DELAY]: Prioritize by value and cost of delay.",
  "lock[REQUEST, NOT NOW]: Say \"not now, because\" with the trade-off. A visible backlog makes the cost of yes obvious.")
X("le-13",
  "layers[STANDARDS, AUTOMATION, REVIEW]: Write standards down and automate what tools can check.",
  "loop[REVIEW, TEACH, SCALE]: Review for design and risk, not style. Teach the why so others can review too.")
X("le-14",
  "coins[MONTH]: Frame technical debt as cost: incidents, lead time or cloud spend.",
  "scale[STEADY BUDGET, BIG REWRITE]: A steady debt budget beats a big rewrite. Report results after each payment.")
X("le-15",
  "flow[LEAD, SENIOR, STRETCH WORK]: Grow seniors with a stretch assignment and active support.",
  "states[GOALS, SPONSOR, PROMOTION]: Sponsorship means you put their names on visible work. Map growth goals to the career ladder and review them.")
X("le-16",
  "states[SITUATION, ACTION, RESULT]: Write three STAR impact stories with measurable results.",
  "split[YOU, TEAM, BUSINESS]: Show scope beyond yourself: team, cross-team and business impact. Keep client details generic.")

# ======================= System Architecture =======================
X("sa-01",
  "lock[DECISION, COST OF CHANGE]: Architecture is the set of decisions that are expensive to change.",
  "scale[OPTION A, OPTION B]: Every decision is a trade-off. Document the reasoning, not only the result.")
X("sa-02",
  "split[SYSTEM, QUALITIES, ATTRIBUTE]: Quality attributes define how well a system works: availability, performance, security, modifiability and cost.",
  "states[STIMULUS, RESPONSE, MEASURE]: Write each as a scenario with a measurable response. Prioritize, because you cannot maximize all.")
X("sa-03",
  "loop[COMMIT, FITNESS FUNCTION, PASS]: A fitness function is an automated check of an architectural characteristic.",
  "lock[DEPENDENCY RULE, VIOLATION]: Examples are dependency rules, latency budgets and bundle-size limits. They run in CI like tests.")
X("sa-04",
  "layers[MODULE A, MODULE B, ONE DEPLOYABLE]: A modular monolith is one deployable with enforced module boundaries.",
  "scale[MODULAR MONOLITH, MICROSERVICES]: Most systems should start here. Clean boundaries make later extraction cheap.")
X("sa-05",
  "split[SYSTEM, SERVICES, SERVICE]: Microservices give independent deployment and scaling, and team autonomy.",
  "scale[AUTONOMY, OPS COST]: The cost is network failure, distributed data and operational overhead. Conway's law ties boundaries to team structure.")
X("sa-06",
  "flow[PRODUCER, BROKER, CONSUMERS]: Event-driven systems decouple producers from consumers in time and knowledge.",
  "scale[DECOUPLING, VISIBILITY]: Events hide the end-to-end flow. Serverless removes servers but adds limits and cold starts.")
X("sa-07",
  "split[DOMAIN, BOUNDED CONTEXTS, CONTEXT]: A bounded context is a model with one consistent language.",
  "flow[UPSTREAM, ACL, DOWNSTREAM]: A context map shows relationships. An anti-corruption layer protects your model from another context's model.")
X("sa-08",
  "lock[OTHER SERVICE, OWNED DATA]: Each service owns its data. Others access it only through its API or events.",
  "scale[SHARED DATABASE, DATA OWNERSHIP]: A shared database couples services at the schema level. Replicate read-only reference data instead.")
X("sa-09",
  "split[TRAFFIC, FACADE, NEW SERVICE]: The strangler fig routes traffic through a facade and moves one capability at a time.",
  "states[OLD, PARALLEL RUN, CUTOVER]: Keep both paths until the new one proves itself. Data synchronization is the hardest part.")
X("sa-10",
  "scale[REST, GRPC]: REST gives broad compatibility. gRPC gives typed, fast internal calls. GraphQL gives client-shaped reads.",
  "lock[CONSUMER, BREAKING CHANGE]: Prefer backward-compatible changes and version only on breaking changes. Consumer-driven contract tests catch breaks.")
X("sa-11",
  "scale[SYNC CALL, ASYNC EVENT]: Synchronous calls couple availability. Asynchronous events couple schemas.",
  "split[CLIENTS, GATEWAY/BFF, SERVICES]: An API gateway handles cross-cutting concerns. A BFF tailors APIs to each client type.")
X("sa-12",
  "lock[REMOTE CALL, TIMEOUT]: Every remote call needs a timeout. Retries need backoff and a budget.",
  "states[CLOSED, OPEN, HALF-OPEN]: A circuit breaker stops calls to a failing dependency. Bulkheads isolate failures to one resource pool.")
X("sa-13",
  "layers[C4 DIAGRAMS, ARC42 SECTIONS, ADRS]: C4 provides diagrams and arc42 provides a section template.",
  "loop[CODE, DOCS, REVIEW]: Keep docs next to code and review them in pull requests.")
X("sa-14",
  "states[SCENARIOS, TRADE-OFFS, RISKS]: A lightweight ATAM review starts from quality attribute scenarios.",
  "split[ANALYSIS, RISKS, OWNER]: The output is sensitivity points, trade-offs and risks with owners.")
X("sa-15",
  "scale[REVERSIBLE, IRREVERSIBLE]: Make reversible decisions fast and irreversible ones carefully.",
  "states[INCREMENT, INCREMENT, TARGET]: Track debt by cost of delay. Incremental change beats big rewrites.")
X("sa-16",
  "states[CURRENT, GAPS, TARGET]: A target architecture shows current state, target state and the gaps.",
  "states[PHASE 1, PHASE 2, PHASE 3]: Deliver it as a phased roadmap with ADRs, success metrics and risks.")

# ======================= System Design =======================
X("sd-01",
  "states[REQUIREMENTS, ENTITIES, API, DESIGN]: Use a fixed order: requirements, core entities, API, high-level design, deep dives.",
  "loop[NUMBERS, DESIGN, CHECK IN]: Write the numbers down and check in at each step. You drive the session.")
X("sd-02",
  "coins[DAY]: QPS is daily actions divided by 86,400. Peak is two to ten times the average.",
  "scale[PRECISION, MAGNITUDE]: Storage is items times size times retention. The order of magnitude decides the design.")
X("sd-03",
  "layers[CDN, LOAD BALANCER, SERVICES, DATA]: The core blocks are load balancer, cache, CDN, queue, databases, blob storage and search.",
  "lock[BOTTLENECK, BLOCK]: Add a block only to fix a named bottleneck: latency, throughput, durability or coupling.")
X("sd-04",
  "split[ACCESS PATTERNS, CHOOSER, DATABASE]: Start from queries, not entities.",
  "scale[RELATIONAL, NOSQL]: Relational fits joins and transactions. Key-value and wide-column fit simple access at scale. Denormalize deliberately.")
X("sd-05",
  "split[DATA, SHARD KEY, SHARD]: The shard key decides balance and query cost. Cross-shard queries are expensive.",
  "loop[NODE, HASH RING, NODE]: Consistent hashing moves few keys when nodes change. Hot keys need splitting or caching.")
X("sd-06",
  "flow[LEADER, FOLLOWERS, REPLICATION]: Leader-follower is simple and scales reads but needs failover. Replication lag causes stale reads.",
  "split[WRITE, QUORUM, REPLICA]: With R plus W greater than N, reads see the latest write. Leader election uses Raft or a coordination service.")
X("sd-07",
  "layers[CLIENT, CDN, APP CACHE, DB CACHE]: Caches exist at every layer. Track the cache hit ratio and the eviction policy at each one.",
  "lock[STAMPEDE, DATABASE]: Choose cache-aside or write-through by read/write ratio. Request coalescing and jittered TTLs prevent stampedes.")
X("sd-08",
  "queue[API, QUEUE, WORKERS, DLQ]: Accept fast, process asynchronously, notify on completion. Queues absorb spikes and workers scale independently.",
  "lock[DUPLICATE MSG, CONSUMER]: Design for at-least-once delivery: retries, DLQs and idempotent consumers.")
X("sd-09",
  "scale[POLLING, WEBSOCKETS]: Polling is simple but wasteful. WebSockets are bidirectional but stateful.",
  "split[CONNECTIONS, PUB/SUB, GATEWAYS]: Server-Sent Events fit one-way streams. Stateful connections need sticky routing or a pub/sub layer.")
X("sd-10",
  "flow[LONG URL, ID GENERATOR, SHORT CODE]: Generate codes with a counter and base62, or a hash with collision checks.",
  "cache[CLIENT, CACHE/CDN, DATABASE]: Reads dominate, so cache redirects. Choose 301 for cacheability or 302 for analytics, and process analytics asynchronously.")
X("sd-11",
  "lock[CLIENT, LIMITER]: Use a token bucket or sliding window in a shared fast store.",
  "split[API NODES, REDIS, COUNTER]: Use atomic operations to avoid races. Decide fail-open or fail-closed and justify it.")
X("sd-12",
  "split[EVENT, PREFERENCES, CHANNEL QUEUE]: Pipeline: ingest, check preferences, then per-channel queues to providers.",
  "queue[EVENT, CHANNEL QUEUE, PROVIDER, DLQ]: Deduplicate and rate-limit per user. Track delivery status and retry with backoff.")
X("sd-13",
  "scale[FAN-OUT ON WRITE, FAN-OUT ON READ]: Fan-out on write gives fast reads but is expensive for celebrity accounts.",
  "split[POST, HYBRID, TIMELINES]: Use a hybrid: push for most accounts, pull for high-follower accounts. Ranking can be a separate service.")
X("sd-14",
  "flow[SENDER, GATEWAY, RECIPIENT]: Persistent connections terminate at gateways that route by user.",
  "states[SENT, DELIVERED, READ]: Per-conversation sequence numbers keep order. Store messages for offline delivery and emit receipts as events.")
X("sd-15",
  "lock[BUYERS, SEAT]: Prevent double booking with locks or conditional writes.",
  "states[HOLD, PAY, CONFIRM]: Use a time-limited hold, then confirm on payment. A virtual waiting room absorbs on-sale spikes.")
X("sd-16",
  "split[MAP, GEOHASH CELLS, CELL]: Index driver locations with geohash, quadtrees or S2 cells. Location data is high-write and short-lived.",
  "lock[MATCH, DRIVER LOCK]: Lock the driver during matching to prevent double assignment.")
X("sd-17",
  "lock[RETRY, IDEMPOTENCY KEY]: Put an idempotency key on every external payment call. Retries must never double-charge.",
  "scale[DEBITS, CREDITS]: A double-entry ledger is the source of truth. Reconcile with provider reports to catch drift.")
X("sd-18",
  "states[PLACED, VERIFIED, PACKED, SHIPPED]: Model the order as an explicit state machine with allowed transitions.",
  "loop[STEP, FAIL, COMPENSATE]: Each step is asynchronous with retries and compensation. Per-order observability shows where each order is stuck.")
