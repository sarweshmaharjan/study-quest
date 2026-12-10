# Hand-picked sources so you read and watch from the source instead of searching.
# Every URL here was taken from a live page or search result in Dec 2026 (no URL typed from memory):
#   AWS service doc landing pages: the index at docs.aws.amazon.com
#   Anthropic articles: the index at anthropic.com/engineering
#   Claude and Claude Code docs: search results on platform.claude.com and code.claude.com
#   Videos: search results on youtube.com (official AWS re:Invent and Anthropic channels)
# build.py puts these first in each topic's `learn`, before the docs-search and video-search links.
# Run `python3 tools/plangen/evals.py plans --online` somewhere with network access to re-check them.

def L(title, url, kind="doc"):
    return dict(title=title, url=url, kind=kind)

AWS_DOCS = "https://docs.aws.amazon.com/"
SERVICES = [
    # (keywords matched in the topic's title, terms and key points; link title; docs path)
    (["IAM", "policy evaluation", "permissions boundar", "AssumeRole", "STS"], "AWS docs: IAM", "iam/"),
    (["Identity Center", "SSO", "federation"], "AWS docs: IAM Identity Center", "singlesignon/"),
    (["Organizations", "SCP", "service control polic"], "AWS docs: Organizations", "organizations/"),
    (["Control Tower", "landing zone"], "AWS docs: Control Tower", "controltower/"),
    (["VPC", "subnet", "NAT gateway", "security group", "NACL", "PrivateLink", "endpoint", "Transit Gateway", "peering"], "AWS docs: Amazon VPC", "vpc/"),
    (["Direct Connect"], "AWS docs: Direct Connect", "directconnect/"),
    (["KMS", "envelope encryption", "key policy"], "AWS docs: KMS", "kms/"),
    (["Secrets Manager", "Parameter Store"], "AWS docs: Secrets Manager", "secretsmanager/"),
    (["ACM", "Certificate Manager", "TLS"], "AWS docs: Certificate Manager", "acm/"),
    (["S3", "bucket", "Object Lock", "Glacier", "presigned", "storage class", "Intelligent-Tiering", "multipart"], "AWS docs: Amazon S3", "s3/"),
    (["EBS", "gp3", "io2", "volume"], "AWS docs: Amazon EBS", "ebs/"),
    (["EFS"], "AWS docs: Amazon EFS", "efs/"),
    (["FSx"], "AWS docs: Amazon FSx", "fsx/"),
    (["Storage Gateway"], "AWS docs: Storage Gateway", "storagegateway/"),
    (["AWS Backup", "backup plan"], "AWS docs: AWS Backup", "aws-backup/"),
    (["WAF"], "AWS docs: AWS WAF", "waf/"),
    (["Shield"], "AWS docs: AWS Shield", "shield/"),
    (["GuardDuty"], "AWS docs: GuardDuty", "guardduty/"),
    (["Macie"], "AWS docs: Macie", "macie/"),
    (["Inspector"], "AWS docs: Inspector", "inspector/"),
    (["Security Hub"], "AWS docs: Security Hub", "securityhub/"),
    (["Cognito", "user pool", "identity pool"], "AWS docs: Cognito", "cognito/"),
    (["CloudTrail"], "AWS docs: CloudTrail", "cloudtrail/"),
    (["AWS Config", "Config rule"], "AWS docs: AWS Config", "config/"),
    (["CloudWatch", "alarm", "metric filter"], "AWS docs: CloudWatch", "cloudwatch/"),
    (["X-Ray", "tracing"], "AWS docs: X-Ray", "xray/"),
    (["SQS", "visibility timeout", "DLQ", "FIFO"], "AWS docs: Amazon SQS", "sqs/"),
    (["SNS", "fan-out", "fanout"], "AWS docs: Amazon SNS", "sns/"),
    (["EventBridge"], "AWS docs: EventBridge", "eventbridge/"),
    (["Amazon MQ", "JMS"], "AWS docs: Amazon MQ", "amazon-mq/"),
    (["Step Functions", "state machine"], "AWS docs: Step Functions", "step-functions/"),
    (["Lambda", "concurrency", "cold start"], "AWS docs: Lambda", "lambda/"),
    (["API Gateway", "usage plan", "authorizer"], "AWS docs: API Gateway", "apigateway/"),
    (["ECS", "Fargate", "container"], "AWS docs: Amazon ECS", "ecs/"),
    (["EKS", "Kubernetes"], "AWS docs: Amazon EKS", "eks/"),
    (["EC2", "instance famil", "placement group", "Spot"], "AWS docs: Amazon EC2", "ec2/"),
    (["Auto Scaling", "target tracking", "scaling polic"], "AWS docs: EC2 Auto Scaling", "autoscaling/"),
    (["load balanc", "ALB", "NLB", "ELB"], "AWS docs: Elastic Load Balancing", "elasticloadbalancing/"),
    (["RDS", "Aurora", "read replica", "Multi-AZ", "RDS Proxy"], "AWS docs: Amazon RDS and Aurora", "rds/"),
    (["DynamoDB", "partition key", "GSI", "DAX"], "AWS docs: DynamoDB", "dynamodb/"),
    (["ElastiCache", "Redis", "Valkey", "Memcached"], "AWS docs: ElastiCache", "elasticache/"),
    (["Neptune", "graph"], "AWS docs: Neptune", "neptune/"),
    (["OpenSearch", "full-text"], "AWS docs: OpenSearch Service", "opensearch-service/"),
    (["Redshift", "warehouse"], "AWS docs: Redshift", "redshift/"),
    (["Route 53", "DNS", "routing polic", "alias record"], "AWS docs: Route 53", "route53/"),
    (["CloudFront", "edge", "OAC", "origin access"], "AWS docs: CloudFront", "cloudfront/"),
    (["Global Accelerator", "anycast"], "AWS docs: Global Accelerator", "global-accelerator/"),
    (["Kinesis", "shard"], "AWS docs: Kinesis", "kinesis/"),
    (["Firehose"], "AWS docs: Data Firehose", "firehose/"),
    (["Athena", "Parquet"], "AWS docs: Athena", "athena/"),
    (["Glue", "data catalog"], "AWS docs: Glue", "glue/"),
    (["Lake Formation", "data lake"], "AWS docs: Lake Formation", "lake-formation/"),
    (["EMR", "Spark", "Hadoop"], "AWS docs: EMR", "emr/"),
    (["AWS Batch"], "AWS docs: AWS Batch", "batch/"),
    (["DMS", "database migration", "SCT"], "AWS docs: Database Migration Service", "dms/"),
    (["Snowball", "Snow Family", "Snowcone"], "AWS docs: Snowball", "snowball/"),
    (["DataSync"], "AWS docs: DataSync", "datasync/"),
    (["Application Migration Service", "MGN", "rehost"], "AWS docs: Application Migration Service", "mgn/"),
    (["Savings Plan", "Reserved Instance", "commitment"], "AWS docs: Savings Plans", "savingsplans/"),
    (["Compute Optimizer", "rightsiz", "right-siz"], "AWS docs: Compute Optimizer", "compute-optimizer/"),
    (["Well-Architected", "pillar"], "AWS docs: Well-Architected", "wellarchitected/"),
    (["CloudFormation", "infrastructure as code", "IaC"], "AWS docs: CloudFormation", "cloudformation/"),
    (["AgentCore"], "AWS docs: Bedrock AgentCore", "bedrock-agentcore/"),
    (["Bedrock"], "AWS docs: Amazon Bedrock", "bedrock/"),
]

AWS_VIDEOS = [
    (["IAM", "policy evaluation", "permissions boundar"],
     L("re:Invent 2022: IAM policies and Access Analyzer (SEC313)", "https://www.youtube.com/watch?v=x-Kh8hKVX74", "video")),
    (["SCP", "Organizations", "identity polic"],
     L("re:Invent 2020: Choosing the right mix of IAM policies", "https://www.youtube.com/watch?v=o1bfA0SIxBk", "video")),
    (["VPC", "subnet", "NAT gateway", "security group", "NACL"],
     L("re:Invent 2025: AWS networking fundamentals (NET208)", "https://www.youtube.com/watch?v=nXBqxnp5ybY", "video")),
    (["Transit Gateway", "peering"],
     L("re:Invent 2017: Networking many VPCs (NET404)", "https://www.youtube.com/watch?v=KGKrVO9xlqI", "video")),
    (["endpoint", "PrivateLink"],
     L("re:Invent 2021: Securing your data perimeter with VPC endpoints", "https://www.youtube.com/watch?v=iu0-o6hiPpI", "video")),
    (["DynamoDB", "partition key", "GSI"],
     L("re:Invent 2021: DynamoDB advanced design patterns", "https://www.youtube.com/watch?v=xfxBhvGpoa0", "video")),
]

AWS_BLOGS = [
    (["IAM", "KMS", "WAF", "GuardDuty", "Macie", "Security Hub", "Cognito", "encryption", "Secrets Manager", "SCP"],
     L("AWS Security Blog", "https://aws.amazon.com/blogs/security/", "blog")),
    (["Athena", "Glue", "Kinesis", "Lake Formation", "Redshift", "EMR", "QuickSight", "Firehose"],
     L("AWS Big Data Blog", "https://aws.amazon.com/blogs/big-data/", "blog")),
]

AGENTCORE = [
    L("AWS News Blog: Introducing Amazon Bedrock AgentCore", "https://aws.amazon.com/blogs/aws/introducing-amazon-bedrock-agentcore-securely-deploy-and-operate-ai-agents-at-any-scale", "blog"),
    L("AWS docs: Bedrock AgentCore", AWS_DOCS + "bedrock-agentcore/"),
    L("AWS ML Blog: all AgentCore posts", "https://aws.amazon.com/blogs/machine-learning/category/artificial-intelligence/amazon-machine-learning/amazon-bedrock/amazon-bedrock-agentcore/", "blog"),
]

P = "https://platform.claude.com/docs/en/"
CC = "https://code.claude.com/docs/en/"
A = "https://www.anthropic.com/research/"
TIPS_VIDEO = L("Anthropic: Tips for building AI agents", "https://www.youtube.com/watch?v=LP5OCa20Zpg", "video")
AGENTS_VIDEO = L("Anthropic: Building more effective AI agents", "https://www.youtube.com/watch?v=uhJJgc-0iTQ", "video")

# Claude topics: exact pages per quest.
BY_TOPIC = {
    "cc-01": [L("Stop reasons and fallback", P + "build-with-claude/handling-stop-reasons"),
              L("API usage primer for Claude", P + "claude_api_primer"),
              L("Batch processing (Message Batches API)", P + "build-with-claude/batch-processing")],
    "cc-02": [L("How tool use works (the agentic loop)", P + "agents-and-tools/tool-use/how-tool-use-works"),
              L("How to implement tool use", P + "agents-and-tools/tool-use/implement-tool-use"),
              L("Parallel tool use", P + "agents-and-tools/tool-use/parallel-tool-use")],
    "cc-03": [L("Agent SDK overview", CC + "agent-sdk/overview"),
              L("How the agent loop works", CC + "agent-sdk/agent-loop"),
              L("Work with sessions (resume, fork)", CC + "agent-sdk/sessions"),
              L("Effective harnesses for long-running agents", A + "effective-harnesses-for-long-running-agents", "blog"),
              TIPS_VIDEO] + AGENTCORE[:1],
    "cc-04": [L("Subagents in the SDK", CC + "agent-sdk/subagents"),
              L("Create custom subagents (Claude Code)", CC + "sub-agents"),
              L("Run agents in parallel", CC + "agents"),
              AGENTS_VIDEO],
    "cc-05": [L("Intercept and control agent behaviour with hooks", CC + "agent-sdk/hooks"),
              L("How we built Claude Code auto mode", A + "claude-code-auto-mode", "blog")],
    "cc-06": [L("Effective context engineering for AI agents", A + "effective-context-engineering-for-ai-agents", "blog"),
              L("API usage primer for Claude", P + "claude_api_primer")],
    "cc-07": [L("Define tools (strict schemas, tool_choice)", P + "agents-and-tools/tool-use/define-tools"),
              L("How to implement tool use", P + "agents-and-tools/tool-use/implement-tool-use")],
    "cc-08": [L("Writing effective tools for agents", A + "writing-tools-for-agents", "blog"),
              L("Introducing advanced tool use", A + "advanced-tool-use", "blog"),
              L("Define tools", P + "agents-and-tools/tool-use/define-tools")],
    "cc-09": [L("Connect Claude Code to tools via MCP", CC + "mcp"),
              L("Code execution with MCP", A + "code-execution-with-mcp", "blog")],
    "cc-10": [L("Manage Claude's memory (CLAUDE.md, rules)", CC + "memory")],
    "cc-11": [L("Agent Skills in Claude Code", CC + "skills"),
              L("Automate actions with hooks", CC + "hooks-guide"),
              L("Hooks reference", CC + "hooks"),
              L("Equipping agents with Agent Skills", A + "equipping-agents-for-the-real-world-with-agent-skills", "blog")],
    "cc-12": [L("Beyond permission prompts: Claude Code sandboxing", A + "claude-code-sandboxing", "blog"),
              L("Hooks reference", CC + "hooks")],
    "cc-13": [L("Prompt caching", P + "build-with-claude/prompt-caching"),
              L("Compaction at a token threshold", P + "build-with-claude/compaction-threshold"),
              L("Effective context engineering for AI agents", A + "effective-context-engineering-for-ai-agents", "blog")],
    "cc-14": [L("The components of agent memory", A + "components-of-agent-memory", "blog"),
              L("Demystifying evals for AI agents", A + "demystifying-evals-for-ai-agents", "blog")],
}

# Other quest lines: match by topic words.
KEYWORD_SOURCES = [
    (["eval"], [L("Demystifying evals for AI agents", A + "demystifying-evals-for-ai-agents", "blog")]),
    (["agentic coding", "coding agent"], [L("Harness design for long-running app development", A + "harness-design-long-running-apps", "blog"), TIPS_VIDEO]),
    (["prompt injection", "excessive agency"], [L("How we contain Claude across products", A + "how-we-contain-claude", "blog")]),
    (["prompt caching", "cost and latency"], [L("Prompt caching", P + "build-with-claude/prompt-caching"),
                                              L("Batch processing", P + "build-with-claude/batch-processing")]),
    (["agent", "AgentCore"], AGENTCORE[:2]),
]


def _text(t):
    return " ".join([t["title"], *t.get("terms", []), *t.get("keyPoints", [])])


def _has(text, words):
    low = text.lower()
    return any(w.lower() in low for w in words)


def sources_for(goal_id, t, limit=5):
    out = list(BY_TOPIC.get(t["id"], []))
    text = _text(t)
    if goal_id == "aws-saa-c03" and t.get("kind") == "learn":
        title = t["title"]
        # Services named in the title first, then the ones named in terms and key points.
        ranked = sorted(SERVICES, key=lambda s: not _has(title, s[0]))
        for words, name, path in ranked:
            if _has(text, words):
                out.append(L(name, AWS_DOCS + path))
            if len(out) >= 3:
                break
        out += [v for words, v in AWS_VIDEOS if _has(title, words)][:1]
        out += [b for words, b in AWS_BLOGS if _has(title, words)][:1]
    elif goal_id not in ("claude-ccar-f", "aws-saa-c03"):
        for words, links in KEYWORD_SOURCES:
            if _has(text, words):
                out += links
                break
    seen, uniq = set(), []
    for l in out:
        if l["url"] not in seen:
            seen.add(l["url"])
            uniq.append(l)
    return uniq[:limit]
