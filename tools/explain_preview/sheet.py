import io, sys
from scenes import *
from PIL import Image
demo = [
 ("flow", ["YOUR APP","MESSAGES API","REQUEST","END_TURN"], 1.0),
 ("sequence", ["CONTEXT","OPTIONS","DECISION","REVIEW","COMMIT"], 4.0),
 ("branch", ["RESPONSE","END_TURN","TOOL_USE","MAX_TOKENS"], 1.2),
 ("gate", ["PRINCIPAL","IAM POLICY","S3 BUCKET"], 3.5),
 ("versus", ["SQS","SNS"], 0.5),
 ("fanout", ["BATCH","BATCH API","MODEL","RESULTS"], 3.3),
 ("surge", ["USERS","DATABASE"], 3.0),
 ("dedupe", ["PAYMENT","IDEMPOTENCY KEY"], 2.4),
 ("loop", ["MODEL","TOOL","RESULT","CONTEXT"], 1.6),
 ("layers", ["CLIENT","API GATEWAY","SERVICE","DATABASE"], 1.5),
 ("cache", ["CLIENT","CACHE","DATABASE"], 1.0),
 ("queue", ["PRODUCER","SQS","WORKER","DLQ"], 9.0),
 ("split", ["USERS","ALB","SERVER"], 1.8),
 ("growth", ["YEAR"], 4.5),
 ("scale", ["LATENCY","COST"], 1.4),
 ("gate", ["REQUEST","GUARD","RESOURCE"], 1.0),
]
which = sys.argv[1:] or None
ims = []
for sc, L, t in demo:
    if which and sc not in which: continue
    s = render(sc, L, CY, t); b = io.BytesIO(); s.write_to_png(b); b.seek(0); ims.append(Image.open(b).convert("RGB"))
W, H = ims[0].size; cols = 4 if len(ims) > 4 else len(ims); rows = (len(ims) + cols - 1)//cols
sh = Image.new("RGB", (cols*(W+6), rows*(H+6)), (20, 14, 50))
for i, im in enumerate(ims): sh.paste(im, ((i % cols)*(W+6), (i//cols)*(H+6)))
sh.save("explain_sheet.png")
