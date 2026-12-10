"""Renders every explanation step in the plans (python3 allsteps.py sheets → all_steps_NN.png) and reports which object each label gets."""
import json, glob, io, collections, sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
from scenes import *
from PIL import Image
RENAME = dict(states="sequence", lock="gate", coins="growth")
DEF = dict(flow=["CLIENT","SERVER","REQUEST"], sequence=["START","WORKING","DONE"], branch=["INPUT","OPTION A","OPTION B"],
           gate=["REQUEST","GUARD","RESOURCE"], versus=["A","B"], fanout=["SOURCE","HUB","WORKER"], surge=["LOAD","SERVICE"],
           dedupe=["DUPLICATE","KEY"], loop=["THINK","ACT","CHECK"], layers=["TOP","MIDDLE","BOTTOM"], cache=["APP","CACHE","DATABASE"],
           queue=["PRODUCER","QUEUE","WORKER","DLQ"], split=["USERS","BALANCER","SERVER"], growth=["TIME"], scale=["OPTION A","OPTION B"])
steps = []
for f in sorted(glob.glob(os.path.join(HERE, '../../StudyQuest/Resources/Plans/*.json'))):
    if f.endswith('index.json'): continue
    g = json.load(open(f))
    for w in g['weeks']:
        for d in w['days']:
            for i, st in enumerate(d['topic'].get('explain') or []):
                sc = RENAME.get(st.get('scene'), st.get('scene') or 'flow')
                L = [l.upper() for l in (st.get('labels') or [])] or DEF[sc]
                steps.append((g['id'], d['topic']['id'], i, sc, L))
kinds = collections.Counter(); icon_labels = collections.Counter(); errors = 0
tiles = []
for n, (gid, tid, i, sc, L) in enumerate(steps):
    try:
        s = render(sc, L, CY, 1.7 + n*0.37, 360, 250)
    except Exception as e:
        errors += 1; print("ERR", tid, i, sc, L, e); continue
    for l in L: kinds[kind_of(l)] += 1
    for l in L:
        if kind_of(l) == "icon": icon_labels[l] += 1
    if len(sys.argv) > 1:
        b = io.BytesIO(); s.write_to_png(b); b.seek(0); tiles.append(Image.open(b).convert("RGB").resize((240, 167)))
print(len(steps), "steps;", errors, "errors")
print(kinds.most_common())
print("icon labels:", len(icon_labels), icon_labels.most_common(40))
if tiles:
    per = 48
    for k in range(0, len(tiles), per):
        chunk = tiles[k:k+per]; cols = 8; rows = (len(chunk)+cols-1)//cols
        sh = Image.new("RGB", (cols*244, rows*171), (20,14,50))
        for j, im in enumerate(chunk): sh.paste(im, ((j%cols)*244, (j//cols)*171))
        sh.save(os.path.join(HERE, f"all_steps_{k//per:02d}.png"))
