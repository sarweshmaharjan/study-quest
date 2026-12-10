# More EXPLANATION steps, same ASD-STE100 rules as content_explain.py.
# Compact form: each step is "scene[LABEL, LABEL]: Sentence one. Sentence two."
# (labels optional: "scene: Sentence."). build.py parses this into the plan JSON.

R = {}

def X(tid, *steps):
    R[tid] = list(steps)

# ---------------- AWS SAA (learn topics) ----------------
X("aws-052",
  "flow[PRIVATE APP, S3, INTERNET]: Without an endpoint, traffic to S3 goes out through the internet.",
  "flow[PRIVATE APP, S3, ENDPOINT]: A VPC endpoint is a private door to the service. The traffic stays inside AWS.",
  "scale[GATEWAY, INTERFACE]: Gateway endpoints are free and work for S3 and DynamoDB. Interface endpoints work for most services but cost money each hour.")
X("aws-056",
  "lock[ATTACKER, WEBSITE]: WAF checks web requests and blocks bad ones. Shield protects against floods of traffic.",
  "split[AWS ACCOUNT, GUARDS, ALERT]: GuardDuty looks for strange activity. Macie finds private data in S3. Inspector finds weak software.")
X("aws-062",
  "lock[USER, APP]: A Cognito user pool signs users in. It gives the app a token.",
  "flow[APP, AWS, TOKEN]: An identity pool changes that token into short-time AWS keys. Then the app can use AWS directly.")
X("aws-066",
  "states[CALL, LOG, BUCKET]: CloudTrail writes down every API call. It records who did what and when.",
  "scale[RULES, RESOURCES]: Config records how each resource is set up. Config rules tell you if a setup breaks your rules.")
X("aws-072",
  "layers[VERSIONS, OBJECT LOCK, BACKUP]: S3 versioning keeps old copies of files. Object Lock stops anyone from deleting them.",
  "flow[REGION A, REGION B, SNAPSHOT]: Copy snapshots to another region. Then a disaster in one region does not lose your data.",
  "split[AWS BACKUP, RULES, SERVICES]: AWS Backup sets one backup plan for many services.")
X("aws-076",
  "layers[LOAD BALANCER, APP, DATABASE]: Only the load balancer is public. The app and the database stay private.",
  "lock[APP, DATABASE]: Each layer allows traffic only from the layer above it. Use roles, not stored keys.")
X("aws-082",
  "states[READ, ANSWER, RULE]: Answer 20 security questions with a timer. For each wrong answer, write the rule you missed.")
X("aws-086",
  "loop[REDO, EXPLAIN, CHECK]: Study your three weakest security topics again. Explain each one out loud in 60 seconds.")
X("aws-091",
  "split[USERS, REGION, ZONE]: A region has many Availability Zones. Each zone is a separate data center.",
  "scale[MULTI-AZ, MULTI-REGION]: Multi-AZ survives the loss of one data center. Multi-region survives the loss of a whole region, but costs more.")
X("aws-092",
  "split[USERS, LOAD BALANCER, SERVER]: A load balancer shares traffic across servers. It sends traffic only to healthy servers.",
  "states[LOW, BUSY, MORE SERVERS]: Auto Scaling adds servers when traffic goes up. It removes servers when traffic goes down.",
  "scale[ALB, NLB]: Use ALB for web traffic and path rules. Use NLB for very fast TCP traffic and fixed IP addresses.")
X("aws-101",
  "queue[APP, QUEUE, WORKER, DLQ]: A queue holds messages until a worker takes them. The worker and the app do not wait for each other.",
  "states[TAKEN, HIDDEN, VISIBLE]: When a worker takes a message, the queue hides it for a time. If the worker fails, the message comes back.",
  "queue[APP, QUEUE, WORKER, DLQ]: After too many failures, the message goes to the dead-letter queue. You fix it and send it back.")
X("aws-102",
  "split[EVENT, SNS TOPIC, QUEUE]: SNS sends one message to many subscribers at the same time. This is fan-out.",
  "flow[EVENT, EVENTBRIDGE, RULE]: EventBridge sends each event to targets by rules. A rule matches the content of the event.")
X("aws-111",
  "states[START, STEP, DONE]: Step Functions runs your steps in order. It handles retries and errors for you.",
  "scale[WAIT STATE, TASK TOKEN]: A Wait state pauses for a set time. A task token pauses until an outside system replies.",
  "scale[STANDARD, EXPRESS]: Standard runs long and keeps a full history. Express runs short, fast and in high volume.")
X("aws-112",
  "loop[CALL, FAIL, RETRY]: Lambda retries some failed calls. Send the final failures to a destination or a dead-letter queue.",
  "lock[TRAFFIC, FUNCTION]: Reserved concurrency sets a limit for one function. Provisioned concurrency keeps functions warm and ready.",
  "states[START, 15 MIN, STOP]: A Lambda function runs for 15 minutes or less. Use Step Functions or containers for longer work.")
X("aws-121",
  "flow[MAIN DB, STANDBY, COPY]: Multi-AZ keeps a standby copy in another zone. If the main database fails, the standby takes over.",
  "split[APP, MAIN DB, READ REPLICA]: Read replicas take read traffic. They copy data a short time after the main database.")
X("aws-122",
  "split[WRITER, STORAGE, COPY]: Aurora keeps six copies of your data in three zones.",
  "split[APP, AURORA, READER]: You can add up to 15 readers. Global Database copies data to other regions fast.")
X("aws-131",
  "split[ITEM, TABLE, PARTITION]: The partition key decides where DynamoDB stores each item. Good keys spread items evenly.",
  "layers[TABLE, INDEX, QUERY]: Design the table for your questions first. An index lets you ask a second kind of question.",
  "cache[APP, DAX, DYNAMODB]: DAX is a cache in front of DynamoDB. It gives very fast reads.")
X("aws-132",
  "scale[CHEAP, FAST]: A faster recovery costs more money.",
  "states[BACKUP, PILOT LIGHT, WARM, ACTIVE]: Backup and restore is cheap but slow. Pilot light and warm standby are faster. Active-active is fastest and most expensive.",
  "lock[OUTAGE, DATA]: RTO is how long you can be down. RPO is how much data you can lose.")
X("aws-141",
  "split[USER, ROUTE 53, REGION]: Route 53 answers \"where is this website?\" It can send users to different places.",
  "scale[LATENCY, FAILOVER]: Latency routing sends users to the fastest region. Failover routing sends users away from an unhealthy region.")
X("aws-142",
  "cache[USER, EDGE, ORIGIN]: CloudFront keeps copies of your content near users. Users get content fast.",
  "flow[USER, AWS NETWORK, FIXED IP]: Global Accelerator gives fixed IP addresses. It sends traffic over the fast AWS network.")
X("aws-151",
  "split[WORKLOAD, CHOOSER, INSTANCE]: Each instance family fits a type of work. Some are for compute, some for memory, some for storage.",
  "scale[CLUSTER, SPREAD]: A cluster group puts servers close together for speed. A spread group puts servers apart for safety.")
X("aws-152",
  "scale[EBS, EFS]: EBS is a disk for one server in one zone. EFS is a shared folder for many servers.",
  "lock[STOP, INSTANCE STORE]: An instance store is very fast. But you lose its data when the server stops.")
X("aws-161",
  "states[HOT, COOL, COLD, FROZEN]: S3 has storage classes for each type of access. Cold classes cost less but are slower to get.",
  "states[30 DAYS, 90 DAYS, DELETE]: A lifecycle rule moves files to colder classes over time. It can also delete old files.")
X("aws-162",
  "split[BIG FILE, MULTIPART, PART]: Multipart upload sends a big file in parts at the same time. This is faster and safer.",
  "flow[FAR USER, EDGE, S3]: Transfer Acceleration sends uploads through a near AWS location first.")
X("aws-171",
  "cache[APP, ELASTICACHE, DATABASE]: ElastiCache keeps frequent data in memory. The database gets fewer requests.",
  "scale[LAZY LOAD, WRITE-THROUGH]: Lazy loading fills the cache on a miss. Write-through updates the cache on every write.")
X("aws-172",
  "lock[REQUESTS, BACKEND]: API Gateway is the front door to your API. It limits traffic so your backend stays safe.",
  "scale[HTTP API, REST API]: HTTP APIs are cheaper and simpler. REST APIs have more features, like caching and usage plans.")
X("aws-181",
  "layers[APP, CONTAINER, SERVER]: A container packs an app with everything it needs.",
  "scale[ECS, EKS]: ECS is the AWS way to run containers. EKS runs Kubernetes. Fargate runs both with no servers to manage.")
X("aws-182",
  "queue[EVENTS, STREAM, READER, STORE]: A stream holds events in order. Many readers can read the same events.",
  "scale[DATA STREAMS, FIREHOSE]: Kinesis Data Streams gives you full control. Firehose delivers data to storage with no code.")
X("aws-191",
  "layers[S3 LAKE, CATALOG, ATHENA]: A data lake keeps raw files in S3. Glue describes the files. Athena asks questions with SQL.",
  "coins[QUERY]: Athena charges for the data it reads. Parquet files and partitions make it read less.")
X("aws-192",
  "split[DATA, CHOOSER, DATABASE]: Each database fits one kind of data. Pick the database by the questions you ask.",
  "scale[RELATIONAL, KEY-VALUE]: Relational databases join tables. Key-value databases give fast answers at very large scale.")
X("aws-201",
  "scale[VPN, DIRECT CONNECT]: A VPN connects your office over the internet. Direct Connect is a private cable to AWS.",
  "split[OFFICE, TRANSIT GW, VPC]: Transit Gateway is a hub. It connects many VPCs and offices in one place.")
X("aws-202",
  "flow[OFFICE, AWS, DATASYNC]: DataSync copies files over the network. Snowball moves very large data in a box.",
  "flow[OLD DB, NEW DB, DMS]: DMS copies a database while it keeps running. MGN moves whole servers.")
X("aws-211",
  "scale[ON-DEMAND, SAVINGS PLAN]: On-Demand has no promise and costs most. A Savings Plan is a 1 or 3 year promise for a lower price.",
  "lock[SPOT, INTERRUPT]: Spot instances are very cheap. But AWS can take them back with a short warning.")
X("aws-212",
  "coins[MONTH]: Cost Explorer shows how your costs change. Budgets send an alert when costs pass a limit.",
  "split[BILL, TAGS, TEAM]: Tags show which team or app spends the money.")
X("aws-221",
  "coins[GB]: Data that leaves AWS costs money. Data that enters AWS is usually free.",
  "scale[NAT GATEWAY, ENDPOINT]: A NAT gateway charges for each gigabyte. A gateway endpoint to S3 is free.")
X("aws-222",
  "scale[LAMBDA, CONTAINER]: Lambda is cheap for low or uneven traffic. Steady, high traffic is often cheaper on containers.",
  "states[NEW, OLD, DELETE]: Old snapshots and unused disks still cost money. Delete them.")
X("aws-231",
  "layers[SECURITY, RELIABILITY, PERFORMANCE, COST]: The Well-Architected Framework has six pillars. Each pillar is a set of good habits.",
  "scale[ONE PILLAR, OTHER PILLAR]: Pillars can pull against each other. Choose the balance on purpose.")
X("aws-232",
  "flow[APP, CLOUDWATCH, METRIC]: CloudWatch collects metrics and logs. Alarms tell you when something is wrong.",
  "states[API, LAMBDA, DATABASE]: X-Ray follows one request across services. It shows where time is lost.")

# ---------------- Communication ----------------
X("com-05", "states[QUESTION, DISCUSS, DECIDE]: Say the one question at the start. Put other topics on a separate list for later.",
            "loop[TOPIC, DRIFT, BACK]: When the talk drifts, bring it back to the question. Summarize the decision at the end.")
X("com-06", "lock[DESIGN, QUESTION]: Good review questions find risk. Ask \"What happens when this fails?\"",
            "flow[YOU, AUTHOR, ONE QUESTION]: Ask one question at a time. Ask about limits and rollback.")
X("com-07", "states[DONE, NEXT, BLOCKED]: A good update has three parts: done, next and blocked.",
            "flow[YOU, TEAM, UPDATE]: Write results, not activity. Name who can remove a blocker.")
X("com-08", "states[IMPACT, ACTION, NEXT UPDATE]: Say the impact first. Then say the current action.",
            "loop[UPDATE, WORK, UPDATE]: Promise the time of the next update. Keep that promise.")
X("com-09", "scale[YOUR VIEW, DECISION]: Say your concern with facts. Offer an alternative.",
            "states[DISCUSS, DECIDE, COMMIT]: After the decision, support it fully.")
X("com-10", "scale[SPEED, COST]: Every choice gains one thing and loses another.",
            "flow[CHOICE, TEAM, TRADE-OFF]: Say it in one sentence: \"We get X, and we pay with Y.\"")
X("com-11", "scale[LOW, HIGH]: Give an estimate as a range, like 3 to 5 days.",
            "lock[ESTIMATE, UNKNOWN]: Name the biggest unknown. Change the estimate when you learn more.")
X("com-12", "states[P50, P95, P99]: Latency percentiles show slow requests. The average hides them.",
            "flow[REQUESTS, SERVER, PER SECOND]: Throughput is work per second. Saturation is how full a resource is.")
X("com-13", "lock[WHO, WHAT]: Authentication checks who you are. Authorization checks what you can do.",
            "split[FAILURE, SYSTEM, PART]: Blast radius is how much breaks when one part fails. Least privilege makes it small.")
X("com-14", "scale[OLTP, OLAP]: OLTP handles many small transactions. OLAP answers big questions about data.",
            "states[OLD DATA, NEW RULE, BACKFILL]: A backfill runs new logic on old data.")
X("com-15", "states[AGENDA, TALK, OWNERS]: Send an agenda with the decision you need. Give each item a time limit.",
            "flow[MEETING, TEAM, ACTIONS]: End with owners and dates for each action.")
X("com-16", "split[COMMENT, LABEL, TYPE]: Label each review comment: blocking, nit or question.",
            "flow[YOU, AUTHOR, WHY]: Explain why. Suggest how. Say what is good, too.")
X("com-17", "flow[ENGINEER, MANAGER, IMPACT]: Start with what changes for them. Use no jargon.",
            "scale[TECH WORDS, SIMPLE WORDS]: If you must use a term, explain it one time. One example helps more than many words.")
X("com-18", "states[CONTEXT, DECISION, RESULT]: An ADR records one decision. It gives the context, the options and the result.",
            "layers[TODAY, NEXT YEAR, NEW JOINER]: Write for a new person next year. Use short sentences.")
X("com-19", "scale[PERSON, SYSTEM]: Talk about the system, not the person. Say \"the alert did not fire.\"",
            "loop[FAILURE, LEARN, FIX]: Each action fixes the system so the failure does not happen again.")
X("com-20", "states[NEEDS, ENTITIES, API, DESIGN]: Start with the requirements. Then the entities, the API and the high-level design.",
            "loop[DESIGN, DEEP DIVE, CHECK IN]: Go deep on the hardest parts. Check in with the interviewer often.")
X("com-21", "split[THREAD, SUMMARY, LINE]: A summary has the decision, open questions, owners and dates.",
            "scale[HISTORY, DECISION]: Leave out history that does not change the decision.")
X("com-22", "lock[QUESTION, GUESS]: When you do not know, say so. Do not guess.",
            "states[DON'T KNOW, CHECK, REPLY]: Say what you will check and when you will reply. Then do it.")
X("com-23", "loop[RECORD, SCORE, FIX]: Record a 3-minute design explanation. Score clarity, terms and focus. Fix one thing.")
X("com-24", "scale[LAST TIME, THIS TIME]: Record a new topic. Compare the score with last time.")
X("com-25", "states[NEEDS, DESIGN, DEEP DIVE]: Do a full 45-minute mock interview. Use the same talk-track every time.")
X("com-26", "coins[WEEK]: Look at your explain scores for four weeks. The goal is 8 out of 10 or more.")

# ---------------- Financial literacy ----------------
X("fin-05", "scale[RETURN, INFLATION]: Inflation makes prices go up each year. Your money buys less.",
            "coins[YEAR]: Real return is your return minus inflation. A savings rate below inflation loses value.")
X("fin-06", "layers[LOW SLAB, MIDDLE SLAB, HIGH SLAB]: Nepal taxes income in slabs. Each slab has its own rate.",
            "flow[SALARY, EMPLOYER, TAX OFFICE]: Your employer takes tax each month. This is TDS. Check the current slabs on the IRD website.")
X("fin-07", "split[SALARY, RETIREMENT, FUND]: SSF, CIT and EPF save money for your retirement.",
            "scale[SAVE NOW, LESS TAX]: These savings can lower your taxable income, up to a limit. Know the rules for withdrawal first.")
X("fin-08", "lock[ACCIDENT, FAMILY]: Insurance protects you from a big loss.",
            "scale[TERM, ENDOWMENT]: Term insurance gives the most cover for the price. Endowment mixes saving and insurance, often with lower returns.")
X("fin-09", "coins[MONTH]: A loan costs interest every month. The EMI is the fixed monthly payment.",
            "scale[PAY EARLY, INVEST]: Paying off a high-interest loan early is a sure return.")
X("fin-10", "scale[SAVINGS, FIXED DEPOSIT]: A savings account is easy to use. A fixed deposit pays more but locks the money.",
            "lock[INTEREST, TAX]: Tax is taken from interest. Compare rates after tax.")
X("fin-11", "flow[YOU, BROKER, NEPSE]: You buy shares through a broker on NEPSE.",
            "layers[DEMAT, MEROSHARE, TMS]: A demat account holds your shares. Meroshare and TMS are the tools you use.")
X("fin-12", "split[COMPANY, NUMBERS, RATIO]: EPS is profit for each share. P/E compares the price with the profit.",
            "states[YEAR 1, YEAR 2, YEAR 3]: Look at many years, not one quarter.")
X("fin-13", "split[MONEY, FUND, COMPANIES]: A mutual fund puts many people's money into many companies.",
            "coins[MONTH]: A SIP puts in the same amount every month. You buy at many prices.")
X("fin-14", "split[MONEY, PLAN, ASSET]: Do not put all your money in one place. Spread it across types of assets.",
            "scale[SAFE, GROWTH]: Your mix decides most of your risk. Rebalance on a schedule.")
X("fin-15", "scale[SHORT TIME, LONG TIME]: Money for soon must stay safe. Money for later can take more risk.",
            "states[HIGH, DROP, RECOVER]: Prices go up and down. A long time lets prices recover.")
X("fin-16", "lock[FEELINGS, DECISION]: Feelings can cause bad money choices. Fear of loss and following the crowd are common.",
            "states[RULE, AUTO SAVE, CALM]: Write rules before you act. Save automatically.")
X("fin-17", "coins[YEAR]: A small yearly fee grows large over many years.",
            "scale[0.5% FEE, 1.5% FEE]: Compare the total cost, not only the returns.")
X("fin-18", "layers[GOALS, MIX, RULES]: An Investment Policy Statement is your own money rule book.",
            "lock[CRASH, PLAN]: Write what you do in a market crash before the crash happens.")
X("fin-19", "scale[LAND, FUND]: Land is hard to sell fast and costs a lot to buy and sell.",
            "coins[YEAR]: Gold can protect against inflation. It gives no income.")
X("fin-20", "flow[CLIENT, BANK, NPR]: Nepal Rastra Bank sets the rules for foreign currency. The rules change.",
            "lock[TRANSFER, RECORDS]: Know the conversion costs. Keep records for tax.")
X("fin-21", "coins[YEAR]: Retirement needs a large amount of money. It depends on spending, inflation and returns.",
            "scale[CAREFUL CASE, HOPEFUL CASE]: Calculate a careful case and a hopeful case. Plan for the careful one.")
X("fin-22", "split[INCOME, GOALS, GOAL]: Give each goal an amount, a date and a priority.",
            "scale[SOON, LATER]: Goals that come soon need safe places. Goals far away can take more risk.")
X("fin-23", "split[INCOME, BUDGET, SHARED]: Agree what is shared and what is personal.",
            "loop[TALK, PLAN, CHECK]: Have a short money talk every month.")
X("fin-24", "layers[INCOME, DEDUCTIONS, TAX]: Legal deductions lower your tax. Use them fully.",
            "states[RECEIPTS, FILE, DONE]: Keep receipts and file on time.")
X("fin-25", "loop[NET WORTH, SAVINGS, GOALS]: Once a year, check net worth, savings rate and goals. Make one change for next year.")
X("fin-26", "states[FUND PLAN, SAVINGS RATE, IPS]: Check the three deliverables: emergency fund plan, savings rate tracking and your rule book.")

# ---------------- Future-proofing ----------------
X("fut-05", "scale[KEYWORD, VECTOR]: Keyword search finds exact words. Vector search finds similar meaning.",
            "split[QUERY, HYBRID, RESULTS]: Hybrid search uses both. Codes and IDs need keyword search.")
X("fut-06", "flow[APP, MODEL, TRACE]: Log each model call: input, output, tokens, time and cost.",
            "lock[LOG, PRIVATE DATA]: Remove private data before you log it.")
X("fut-07", "lock[HIDDEN ORDER, AGENT]: Outside text can hide instructions for the model. Treat outside text as data only.",
            "lock[AGENT, BIG ACTION]: Give tools few permissions. A person approves big actions.")
X("fut-08", "cache[APP, CACHE, MODEL]: Caching, small models and batching lower cost.",
            "scale[COST, QUALITY]: Measure quality with evals before and after each change.")
X("fut-09", "split[WRITE, COPIES, COPY]: Data has copies in many places. The copies can disagree for a short time.",
            "scale[CONSISTENT, AVAILABLE]: When the network breaks, you choose correct data or an answer now. Payments need correct data.")
X("fut-10", "loop[SEND, NO REPLY, SEND AGAIN]: Networks fail, so clients retry. The server can get the same request two times.",
            "lock[REQUEST, SAME RESULT]: An idempotency key lets the server spot a repeat. It returns the first result again.",
            "states[1 SEC, 2 SEC, 4 SEC]: Wait longer between each retry. Add a little random time.")
X("fut-11", "scale[DATABASE, QUEUE]: Writing to a database and a queue separately can go wrong.",
            "queue[ORDER, OUTBOX, RELAY, DLQ]: Write the event to an outbox table in the same transaction. A relay sends it later.")
X("fut-12", "states[ORDER, PAY, SHIP]: A saga is a long business process across services.",
            "loop[FAIL, UNDO, UNDO]: If one step fails, earlier steps run their undo actions.")
X("fut-13", "lock[REQUESTS, SERVICE]: A rate limiter lets only a set number of requests through.",
            "queue[PRODUCER, BUFFER, CONSUMER, DROP]: Backpressure slows the sender when the receiver is full.")
X("fut-14", "cache[APP, CACHE, DATABASE]: A cache answers fast, but its data can be old.",
            "states[FRESH, OLD, REMOVE]: Remove old data by time or by events.")
X("fut-15", "layers[ROOT, BRANCH, LEAF]: An index is like a book index. The database finds rows without reading everything.",
            "lock[TRANSACTION, OTHER TRANSACTION]: Isolation levels decide what one transaction can see of another.")
X("fut-16", "scale[TARGET, ACTUAL]: An SLO is a target, like 99.9% of requests succeed.",
            "coins[WEEK]: The error budget is the failure you can allow. When it is used up, fix reliability first.")
X("fut-17", "layers[TEMPLATE, PIPELINE, SERVICE]: A platform gives teams ready paths to build and ship.",
            "lock[CODE, CLOUD]: Infrastructure as code describes your cloud in files. Policy as code checks the rules automatically.")
X("fut-18", "split[YOUR APP, LIBRARIES, LIBRARY]: Your app uses code from many other people.",
            "lock[BUILD, SIGNATURE]: Pin versions, scan them and sign what you build.")
X("fut-19", "flow[APP, LOGIN SERVER, CODE]: OAuth lets an app act for you without your password.",
            "lock[CODE, TOKEN]: PKCE protects mobile apps. OIDC adds an ID token that says who you are.")
X("fut-20", "layers[CONTEXT, CONTAINERS, COMPONENTS]: C4 draws a system at different zoom levels.",
            "split[SYSTEM, ZOOM, DIAGRAM]: Each diagram is for one audience. Add a legend.")
X("fut-21", "states[CONTEXT, DECISION, RESULT]: An ADR records one important decision and why you made it.",
            "lock[OLD ADR, NEW ADR]: Do not edit an old ADR. Write a new one that replaces it.")
X("fut-22", "layers[PROBLEM, GOALS, PROPOSAL, RISKS]: A design doc explains the problem, the goals and the plan.",
            "lock[SCOPE, NON-GOALS]: Non-goals say what you will not do. They stop extra work.")
X("fut-23", "scale[BATCH, STREAM]: Batch moves data on a schedule. Streaming moves it all the time.",
            "flow[DATABASE, PIPELINE, CHANGE]: Change data capture sends each database change as an event.")
X("fut-24", "lock[USER, PRIVATE DATA]: Regulated systems control access and encrypt data.",
            "states[ACCESS, LOG, AUDIT]: They log who saw what. Build these rules in from the start.")
X("fut-25", "split[REVIEW, LABEL, COMMENT]: Separate blocking problems from small style notes.",
            "loop[ASK, EXPLAIN, GROW]: Ask questions and explain why. This teaches, not only blocks.")
X("fut-26", "states[PROBLEM, DESIGN, RESULT]: Write the story of your app: the problem, the design and the result.")

# ---------------- Lead Engineer Path ----------------
X("le-01", "scale[MY OUTPUT, TEAM OUTCOME]: A senior engineer delivers work. A lead makes the whole team deliver.",
           "split[LEAD, TEAM, ENGINEER]: Your power comes from decisions, direction and helping others grow.")
X("le-02", "states[TODAY, BETS, NEXT YEAR]: A vision says where the team goes and why.",
           "lock[STRATEGY, NOT DOING]: A strategy picks a few bets. It also says what you will not do.")
X("le-03", "split[DECISION, ROLES, PERSON]: Say who decides, who gives input and who gets told.",
           "states[PROPOSE, DECIDE, COMMIT]: Write big decisions down. After the decision, everyone commits.")
X("le-04", "flow[YOU, ENGINEER, BRIEF]: Give the why, the limits and what done looks like.",
           "states[START, CHECK, DONE]: Agree check points. Do not watch every step.")
X("le-05", "flow[THEM, YOU, THEIR AGENDA]: A 1:1 is for the other person. Listen more than you talk.",
           "loop[ASK, LISTEN, COMMIT]: Ask questions before you give answers. Write down what each person will do.")
X("le-06", "states[SITUATION, BEHAVIOUR, IMPACT]: Good feedback says the situation, the behaviour and the impact.",
           "scale[PRAISE PUBLIC, FIX PRIVATE]: Give praise in public. Give corrections in private, and soon.")
X("le-07", "states[RISK FIRST, MILESTONE, SHIP]: Do the riskiest unknown first.",
           "split[PROJECT, MILESTONES, MILESTONE]: Each milestone ships something you can check.")
X("le-08", "scale[SCOPE, DATE]: Protect the date by cutting scope, not by working longer.",
           "flow[YOU, STAKEHOLDER, OPTIONS]: Tell people early when plans change. Give them options.")
X("le-09", "split[COMMANDER, ROLES, ROLE]: The incident commander coordinates. Other people fix.",
           "states[STOP HARM, UPDATE, ROOT CAUSE]: Stop the harm first. Find the root cause later.")
X("le-10", "flow[TEAM, BUSINESS, UPDATE]: Start with the impact on them.",
           "loop[UPDATE, WEEK, UPDATE]: Regular updates build trust. Bring problems with options.")
X("le-11", "layers[ANSWER, CONTEXT, OPTIONS, ASK]: Put the answer and the ask first.",
           "scale[ADJECTIVES, NUMBERS]: Keep it to one page. Use numbers, not adjectives.")
X("le-12", "scale[VALUE, DELAY COST]: Rank work by value and by the cost of waiting.",
           "lock[REQUEST, NOT NOW]: Say \"not now, because\" and give the trade-off.")
X("le-13", "layers[STANDARDS, CHECKS, REVIEWS]: Write standards down. Let tools check what they can.",
           "loop[REVIEW, TEACH, REPEAT]: Explain why, so others can review well too.")
X("le-14", "coins[MONTH]: Technical debt slows every change. It costs real money.",
           "scale[SMALL BUDGET, BIG REWRITE]: A small, steady budget for debt beats a big rewrite.")
X("le-15", "flow[YOU, SENIOR, STRETCH WORK]: Give stretch work with support.",
           "states[GOAL, PRACTICE, NEXT LEVEL]: Put their name forward. Make growth goals clear.")
X("le-16", "states[SITUATION, ACTION, RESULT]: Write three stories of your impact. Each has a measurable result.",
           "split[YOU, TEAM, BUSINESS]: Show impact beyond yourself: team, other teams and the business.")

# ---------------- System Architecture ----------------
X("sa-01", "lock[DECISION, CHANGE LATER]: Architecture is the set of decisions that are hard to change later.",
           "scale[OPTION A, OPTION B]: Every decision is a trade-off. Write down why you chose it.")
X("sa-02", "split[SYSTEM, QUALITIES, QUALITY]: Quality attributes are how well a system works, like speed and security.",
           "states[EVENT, RESPONSE, MEASURE]: Turn each one into a test with a number.")
X("sa-03", "loop[CHANGE, CHECK, PASS]: A fitness function is an automatic check of your architecture.",
           "lock[MODULE, WRONG CALL]: It runs in CI like a test. It stops a bad change early.")
X("sa-04", "layers[UI, LOGIC, DATA]: A monolith is one app that you deploy as one unit.",
           "split[MONOLITH, MODULES, MODULE]: Strong module walls inside it make later changes easy.")
X("sa-05", "split[SYSTEM, SERVICES, SERVICE]: Microservices split a system into small services.",
           "scale[FREEDOM, COMPLEXITY]: Teams deploy alone, but networks fail and data is harder. Use them only when you need them.")
X("sa-06", "flow[PRODUCER, CONSUMER, EVENT]: In event-driven systems, a service announces events. Others react.",
           "scale[LOOSE, HARD TO TRACE]: Events decouple services. But the flow is harder to see.")
X("sa-07", "split[BUSINESS, CONTEXTS, CONTEXT]: A bounded context is one area with one clear language.",
           "flow[CONTEXT A, CONTEXT B, TRANSLATE]: A context map shows how areas talk. A translation layer protects each model.")
X("sa-08", "lock[OTHER SERVICE, MY DATA]: Each service owns its data. Others ask through its API.",
           "scale[SHARED TABLE, OWN DATA]: Shared tables tie services together. Avoid them.")
X("sa-09", "split[TRAFFIC, FACADE, NEW SERVICE]: Put a front door before the old system.",
           "states[OLD, BOTH, NEW]: Move one feature at a time to the new system. Keep both paths until the new one works.")
X("sa-10", "scale[REST, GRPC]: REST works almost everywhere. gRPC is fast and typed for internal calls.",
           "lock[OLD CLIENT, NEW API]: Add new fields without breaking old clients. Make a new version only for breaking changes.")
X("sa-11", "scale[SYNC, ASYNC]: A direct call needs the other service to be up. An event can wait.",
           "split[CLIENT, GATEWAY, SERVICE]: An API gateway handles shared jobs. A BFF shapes the API for each client.")
X("sa-12", "lock[CALL, TIMEOUT]: Every remote call needs a time limit.",
           "states[CLOSED, OPEN, TRY AGAIN]: A circuit breaker stops calls to a failing service. It tries again later.")
X("sa-13", "layers[DIAGRAMS, SECTIONS, DECISIONS]: Use C4 for pictures and arc42 for the sections of the document.",
           "loop[CODE, DOCS, REVIEW]: Keep docs next to the code. Review them like code.")
X("sa-14", "states[SCENARIOS, TRADE-OFFS, RISKS]: Start a review from real scenarios.",
           "split[REVIEW, RISKS, OWNER]: The result is a list of risks with owners.")
X("sa-15", "scale[EASY TO UNDO, HARD TO UNDO]: Decide fast when you can undo. Decide slowly when you cannot.",
           "states[SMALL CHANGE, SMALL CHANGE, GOAL]: Many small changes beat one big rewrite.")
X("sa-16", "states[TODAY, GAPS, TARGET]: Describe today, the target and the gaps between them.",
           "states[PHASE 1, PHASE 2, PHASE 3]: Plan phases. Write an ADR for each key decision.")

# ---------------- System Design ----------------
X("sd-01", "states[NEEDS, ENTITIES, API, DESIGN]: Use the same order every time: needs, entities, API, design, deep dives.",
           "loop[DESIGN, NUMBERS, CHECK IN]: Write numbers down. Check in with the interviewer at each step.")
X("sd-02", "coins[DAY]: Users per day times actions, divided by 86,400 seconds, gives requests per second.",
           "scale[EXACT, ROUGH]: Round the numbers. The size of the number matters, not the exact value.")
X("sd-03", "layers[CDN, BALANCER, APP, DATABASE]: A system uses a few standard blocks.",
           "lock[PROBLEM, BLOCK]: Add a block only to fix a named problem.")
X("sd-04", "split[QUESTIONS, CHOOSER, DATABASE]: Start from the questions you ask the data.",
           "scale[SQL, NOSQL]: SQL is good for joins and transactions. NoSQL is good for simple access at large scale.")
X("sd-05", "split[DATA, SHARD KEY, SHARD]: Sharding splits data across machines by a key.",
           "loop[NODE, RING, NODE]: Consistent hashing moves only a few keys when a machine joins or leaves.")
X("sd-06", "flow[LEADER, FOLLOWER, COPY]: The leader takes writes. Followers copy the data.",
           "states[LEADER DOWN, ELECTION, NEW LEADER]: When the leader fails, the nodes choose a new leader.")
X("sd-07", "layers[BROWSER, CDN, APP CACHE, DATABASE]: Caches can sit at many layers.",
           "lock[MANY REQUESTS, DATABASE]: Stop many misses from hitting the database at once.")
X("sd-08", "queue[API, QUEUE, WORKER, DLQ]: Accept the request fast. Do the slow work later in a worker.",
           "loop[TRY, FAIL, RETRY]: Workers must handle the same message two times safely.")
X("sd-09", "scale[POLLING, WEBSOCKET]: Polling asks again and again. A WebSocket keeps one connection open.",
           "flow[SERVER, BROWSER, EVENT]: Server-Sent Events push updates one way, from server to browser.")
X("sd-10", "flow[LONG URL, SERVICE, SHORT CODE]: The service gives each long link a short code.",
           "cache[USER, CACHE, DATABASE]: Most traffic is reads. Cache the redirects.")
X("sd-11", "lock[USER, API]: Each user gets a set number of requests in each time window.",
           "split[SERVERS, SHARED STORE, COUNTER]: All servers share one fast counter. The update must be atomic.")
X("sd-12", "split[EVENT, PREFERENCES, CHANNEL]: Check each user's preferences, then send to push, email or SMS.",
           "queue[EVENT, QUEUE, SENDER, DLQ]: Each channel has a queue. Retry failures and remove duplicates.")
X("sd-13", "scale[PUSH ON WRITE, PULL ON READ]: Push puts each post in followers' feeds at once. Pull builds the feed when you open it.",
           "split[POST, MIX, FEED]: Use push for most users. Use pull for users with very many followers.")
X("sd-14", "flow[SENDER, GATEWAY, RECEIVER]: Each user keeps a connection to a gateway.",
           "states[SENT, DELIVERED, READ]: Sequence numbers keep messages in order. Receipts show the status.")
X("sd-15", "lock[TWO USERS, ONE SEAT]: Two people must not book the same seat.",
           "states[HOLD, PAY, CONFIRM]: Hold the seat for a short time. Confirm it after payment.")
X("sd-16", "split[MAP, CELLS, CELL]: Split the map into cells. Find drivers in near cells.",
           "lock[RIDER, DRIVER]: Lock a driver when you match. No driver gets two riders.")
X("sd-17", "lock[RETRY, SAME PAYMENT]: Every payment call has an idempotency key. A retry never charges two times.",
           "scale[DEBIT, CREDIT]: A double-entry ledger records each payment two times. The totals always match.")
X("sd-18", "states[ORDER, VERIFY, PACK, SHIP]: An order moves through clear states.",
           "loop[STEP, FAIL, RETRY]: Each step retries or undoes itself. You can see where each order is stuck.")
