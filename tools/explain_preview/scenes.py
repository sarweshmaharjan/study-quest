"""The 15 explanation scenes in iso. static(p, L, col) is drawn once; frame(p, L, col, t) every frame."""
from isoexplain import *

def lab(L, i): return L[i] if i < len(L) else ""
def ph(t, period): return (t % period)/period

# ---- FLOW: A sends X to B; optional reply on its own lane ---------------------------
A, B = (-.72, .5), (.72, -.5)
OUT = [A, (A[0], B[1]), B]          # via the back
BACK = [B, (B[0], A[1]), A]         # via the front
def flow_static(p, L, col):
    lane_static(p, OUT, YE)
    if lab(L, 3): lane_static(p, BACK, GR)
    node(p, *A, lab(L, 0), col); node(p, *B, lab(L, 1), PU)
def flow_frame(p, L, col, t):
    reply = bool(lab(L, 3)); f = ph(t, 3.6 if reply else 2.4)
    if reply:
        if f < .45: packet(p, OUT, f/.45, YE, lab(L, 2))
        elif f < .5: halo(p, *B, .19, PU)
        elif f < .95: packet(p, BACK, (f-.5)/.45, GR, lab(L, 3))
        else: halo(p, *A, .19, col)
    else:
        if f < .8: packet(p, OUT, f/.8, YE, lab(L, 2))
        else: halo(p, *B, .19, PU)

# ---- SEQUENCE: numbered steps in real order -----------------------------------------
def seq_pts(n):
    st = {1: .6, 2: 1.0, 3: .82, 4: .68}.get(n, .58)
    pts = [(-.62, .62)]
    for i in range(1, n): u, v = pts[-1]; pts.append((u, v - st) if i % 2 else (u + st, v))
    cu = sum(u for u, _ in pts)/n; cv = sum(v for _, v in pts)/n
    return [(u - cu, v - cv) for u, v in pts]
def seq_static(p, L, col):
    n = max(1, min(len(L), 5)); pts = seq_pts(n)
    for a, b in zip(pts, pts[1:]): lane_static(p, [a, b], GR)
    for i, (u, v) in enumerate(pts): node(p, u, v, L[i], col, .16, f"{i+1}. {L[i]}")
def seq_frame(p, L, col, t):
    n = max(1, min(len(L), 5)); pts = seq_pts(n)
    pos = (t/1.5) % n; at = int(pos)
    for i in range(at):
        x, y = p.at(pts[i][0], pts[i][1], 5); badge(p, x - 22, y - 52, "✓", GR, 8)
    halo(p, *pts[at], .16, YE)
    if at < n - 1: packet(p, [pts[at], pts[at+1]], pos - at, YE)

# ---- BRANCH: one input, exactly one outcome per run ----------------------------------
SRC, J = (-.75, .15), (-.25, .15)
def br_outs(L):
    outs = L[1:5]; n = max(len(outs), 1)
    vs = [(-.78 + 1.56*(i + .5)/n) for i in range(n)]
    return outs, [((.5, v), [J, (J[0], v), (.5, v)]) for v in vs]
def br_static(p, L, col):
    outs, ends = br_outs(L)
    lane_static(p, [SRC, J], col)
    for (pos, route), o in zip(ends, outs): lane_static(p, route, OCOL[outcome_kind(o)])
    node(p, *SRC, lab(L, 0), col, .17)
    x, y = p.at(*J, 5)
    p.poly([(x, y - 9), (x + 14, y), (x, y + 9), (x - 14, y)], alpha(YE, .35), YE, 1.4)
    for (pos, route), o in zip(ends, outs):
        k = outcome_kind(o); c = OCOL[k]
        pad(p, *pos, .12, c)
        x, y = p.at(*pos, 5); badge(p, x, y - 22, GLYPH[k], c, 10)
        x, y = p.at(pos[0] + .12, pos[1] + .12, 0); p.text(x + 4, y + 10, o, c, 8.5, "l")
def br_frame(p, L, col, t):
    outs, ends = br_outs(L); period = 2.6; pick = int(t/period) % len(ends); f = ph(t, period)
    pos, route = ends[pick]; k = outcome_kind(outs[pick]); c = OCOL[k]
    if f < .3: packet(p, [SRC, J], f/.3, col)
    elif f < .6: packet(p, route, (f - .3)/.3, c, outs[pick][:10])
    else:
        halo(p, *pos, .12, c); x, y = p.at(*pos, 5); badge(p, x, y - 22 - 4*math.sin(min(1, (f - .6)*6)*math.pi), GLYPH[k], c, 12)
        if k == "tool" and f > .7:
            back = [pos, (pos[0], .9), (SRC[0], .9), SRC]
            lane_static(p, back, alpha(c, .6)); packet(p, back, (f - .7)/.3, c)

# ---- GATE: a control passes some, stops others ---------------------------------------
GA, GB = (-.78, 0), (.78, 0)
def gate_static(p, L, col):
    lane_static(p, [GA, (-.06, 0)], YE)
    if lab(L, 2): lane_static(p, [(.06, 0), GB], GR)
    node(p, *GA, lab(L, 0), col, .18)
    if lab(L, 2): node(p, *GB, lab(L, 2), PU, .18)
    brick_wall(p, -.95, .95, 0, 36, gate=(-.13, .13))
    x, y = p.at(0, -.13, 52); shield_badge(p, x, y)
    x, y = p.at(0, .95, 0); p.text(x - 4, y + 14, lab(L, 1), YE, 9)
def shield_badge(p, x, y):
    pts = [(x, y - 12), (x + 11, y - 8), (x + 10, y + 3), (x, y + 12), (x - 10, y + 3), (x - 11, y - 8)]
    p.glow(x, y, 20, 20, YE, 5); p.poly(pts, alpha(INK, .9), YE, 1.5); p.text(x, y + 4, "⚿", YE, 10)
def gate_frame(p, L, col, t):
    period = 2.4; f = ph(t, period); passes = int(t/period) % 2 == 0
    if f < .42: packet(p, [GA, (-.06, 0)], f/.42, YE)
    elif passes and lab(L, 2) and f < .85: packet(p, [(.06, 0), GB], (f - .42)/.43, GR)
    elif not passes and f < .78:
        # blocked: the wall flashes red, the packet bounces back
        for v0, v1 in ((-.95, -.13), (.13, .95)):
            pts = [p.at(.045, v0, 0), p.at(.045, v1, 0), p.at(.045, v1, 36), p.at(.045, v0, 36)]
            p.poly(pts, alpha(RD, .28 * (1 - (f - .42)/.36)))
        packet(p, [(-.06, 0), (-.4, 0)], (f - .42)/.36, RD)
        x, y = p.at(-.1, 0, 30); badge(p, x - 10, y - 10, "✕", RD, 11)
    if passes and lab(L, 2) and f > .85: halo(p, *GB, .18, GR); x, y = p.at(*GB, 5); badge(p, x, y - 60, "✓", GR, 10)

# ---- VERSUS: two confusable things ---------------------------------------------------
VA, VB = (-.55, .55), (.55, -.55)
def vs_static(p, L, col):
    node(p, *VA, lab(L, 0), col, .24); node(p, *VB, lab(L, 1), PK, .24)
    x, y = p.at(0, 0, 5); badge(p, x, y - 20, "≠", YE, 13)
def vs_frame(p, L, col, t):
    on = int(t/1.8) % 2; pos, c = (VA, col) if on == 0 else (VB, PK)
    halo(p, *pos, .24, c)

# ---- FANOUT: one to many; results return out of order ---------------------------------
FS, FH = (-.78, .38), (-.78, -.38)
FT = [(.48, v) for v in (-.78, -.26, .26, .78)]
def fan_routes(): return [[FH, (.02, FH[1]), (.02, v), (u, v)] for u, v in FT]
def fan_static(p, L, col):
    lane_static(p, [FS, FH], col)
    for r in fan_routes(): lane_static(p, r, GR)
    node(p, *FS, lab(L, 0), col, .15)
    pad(p, *FH, .2, YE); hub(p, *FH, YE, "", .15, 40)
    x, y = p.at(FH[0] + .2, FH[1] + .2, 0); p.text(x, y + 13, lab(L, 1), YE, 9)
    for i, (u, v) in enumerate(FT):
        pad(p, u, v, .12, GR); rack(p, u, v, GR, 30, .07)
        x, y = p.at(u + .12, v, 0); p.text(x + 6, y + 2, f"#{i+1}", rgb(1, 1, 1, .6), 8, "l")
    x, y = p.at(FT[-1][0] + .12, FT[-1][1] + .12, 0); p.text(x + 10, y + 14, f"{lab(L, 2)} ×4", GR, 9)
def fan_frame(p, L, col, t):
    rs = fan_routes()
    for i, r in enumerate(rs):
        f = ph(t + i*.37, 2.4)
        if f < .25: packet(p, [FS, FH], f/.25, YE)
        elif f < .5: packet(p, r, (f - .25)/.25, YE)
        elif f < .6: halo(p, *FT[i], .12, GR)
    if lab(L, 3):
        f = ph(t, 4.8)
        for slot, i in enumerate([2, 0, 3, 1]):
            st = .45 + slot*.11; g = (f - st)/.12
            if 0 < g < 1: packet(p, list(reversed(rs[i])) + [FS], g, CY, f"#{i+1}")
            if f > st + .12:
                x, y = p.at(*FS, 5); p.text(x - 30, y + 44 + slot*10, f"#{i+1} ✓", CY, 8, "l")
        x, y = p.at(*FS, 5); p.text(x, y - 46, lab(L, 3), CY, 9)

# ---- SURGE: everything at once; the victim overloads --------------------------------
SC, SV = (-.78, 0), (.62, 0)
def surge_static(p, L, col):
    for k in range(-2, 3): lane_static(p, [(SC[0] + .2, k*.08), (SV[0] - .2, k*.08)], alpha(OR, .5))
    node(p, *SC, lab(L, 0), OR, .2)
    pad(p, *SV, .2, PU)
    x, y = p.at(SV[0] + .2, SV[1] + .2, 0); p.text(x, y + 13, lab(L, 1), PU, 9)
def surge_frame(p, L, col, t):
    f = ph(t, 3.6); storm = f > .35; load = min(1, (f - .35)/.35) if storm else .12
    shake = 2.5*math.sin(t*50) if storm and load > .8 else 0
    p.c.save(); p.c.translate(shake, 0); rack(p, *SV, RD if load > .8 else PU, 44, .12); p.c.restore()
    for k in range(-2, 3):
        r = [(SC[0] + .2, k*.08), (SV[0] - .2, k*.08)]
        if storm:
            for j in range(2): packet(p, r, ph(t*1.6 + (k + 2)*.13 + j*.5, .9), OR)
        elif k == 0: packet(p, r, f/.35, GR)
    x, y = p.at(*SV, 70); w = 44
    p.poly([(x - w/2, y), (x + w/2, y), (x + w/2, y + 6), (x - w/2, y + 6)], rgb(1, 1, 1, .12))
    p.poly([(x - w/2, y), (x - w/2 + w*load, y), (x - w/2 + w*load, y + 6), (x - w/2, y + 6)], RD if load > .8 else YE)
    if load > .8: badge(p, x, y - 16, "✕", RD, 10)

# ---- DEDUPE: the same message twice; the key makes the repeat harmless --------------
DS, DK, DT = (-.8, 0), (0, 0), (.75, 0)
def dd_static(p, L, col):
    lane_static(p, [DS, DK], YE); lane_static(p, [DK, DT], GR)
    pad(p, *DS, .17, YE); envelope(p, *DS, YE); x, y = p.at(DS[0] + .17, DS[1] + .17, 0); p.text(x, y + 13, lab(L, 0), YE, 9)
    pad(p, *DK, .19, CY); scanner(p, *DK, CY); x, y = p.at(DK[0] + .19, DK[1] + .19, 0); p.text(x, y + 13, lab(L, 1), CY, 9)
    pad(p, *DT, .17, GR); clipboard(p, *DT, GR)
def dd_frame(p, L, col, t):
    f = ph(t, 4.4)
    if f < .22: packet(p, [DS, DK], f/.22, YE, "1ST")
    elif f < .42: packet(p, [DK, DT], (f - .22)/.2, GR, "1ST")
    if f > .42: x, y = p.at(*DT, 5); badge(p, x, y - 48, "✓", GR, 10)
    if .45 < f < .65: packet(p, [DS, DK], (f - .45)/.2, YE, "2ND")
    if .65 < f < .95:
        halo(p, *DK, .19, CY); packet(p, [DK, DS], (f - .65)/.3, CY, "SAME")

# ---- LOOP: steps that repeat --------------------------------------------------------
LOOPC = [(-.62, -.62), (.62, -.62), (.62, .62), (-.62, .62)]
def loop_static(p, L, col):
    lane_static(p, LOOPC + [LOOPC[0]], col)
    n = max(1, min(len(L), 4))
    for i in range(n): node(p, *LOOPC[i], L[i], col, .17)
    x, y = p.at(0, 0, 5); p.text(x, y + 8, "↻", alpha(col, .5), 26)
def loop_frame(p, L, col, t):
    n = max(1, min(len(L), 4)); f = ph(t, 4.8)
    packet(p, LOOPC + [LOOPC[0]], f, YE)
    seg = int(f*4) % 4
    if seg < n: halo(p, *LOOPC[seg], .17, YE)

# ---- LAYERS: stacked tiers ------------------------------------------------------------
def layers_geo(L):
    n = max(1, min(len(L), 4)); gap = 30
    return n, [(i, -22 + (n - 1 - i)*gap + (4 - n)*12) for i in range(n)]
def layers_static(p, L, col):
    n, ls = layers_geo(L)
    for i, lift in reversed(ls):
        c = [CY, PK, PU, YE][i % 4]
        p.box(-.34, -.34, .34, .34, 9, alpha(c, .35), alpha(shade(c, .7), .9), alpha(shade(c, .5), .9), lift, edge=alpha(c, 1))
        pts = [p.at(-.34, -.34, lift + 9), p.at(.34, -.34, lift + 9), p.at(.34, .34, lift + 9), p.at(-.34, .34, lift + 9)]
        p.path(pts); p.c.set_source_rgba(*c); p.c.set_line_width(1.3); p.c.stroke()
        x, y = p.at(0, 0, lift + 9); disc(p, x, y, c, kind_of(L[i]))
        x, y = p.at(.34, .34, lift + 4); p.line((x + 4, y), (x + 22, y), alpha(c, .7), 1); p.text(x + 26, y + 3, L[i], c, 9, "l")
def disc(p, x, y, c, k):
    p.oval(x, y, 16, 8, alpha(INK, .85)); p.path(p.ell(x, y, 16, 8, 0, 2*math.pi, 30)); p.c.set_source_rgba(*c); p.c.set_line_width(1.3); p.c.stroke()
    p.c.save(); p.c.translate(x, y); p.c.scale(1, .5); p.text(0, 5, ICON_GLYPH.get(k, "◆"), c, 14); p.c.restore()
ICON_GLYPH = dict(laptop="▭", rack="▤", chip="✦", ram="⚡", database="⛁", bucket="◒", person="☺", people="☺", paper="▤", hub="◈",
                  shield="⛨", coins="$", calendar="▦", cone="▲", clipboard="✓", signpost="⇄", target="◎", conveyor="▭", bin="✕", icon="◆")
def layers_frame(p, L, col, t):
    n, ls = layers_geo(L); f = ph(t, 1.3*n); act = int(f*n)
    i, lift = ls[act]
    pts = [p.at(-.34, -.34, lift + 9), p.at(.34, -.34, lift + 9), p.at(.34, .34, lift + 9), p.at(-.34, .34, lift + 9)]
    p.poly(pts, alpha(YE, .18)); p.path(pts); p.c.set_source_rgba(*YE); p.c.set_line_width(2.2); p.c.stroke()
    top, bot = ls[0][1] + 9, ls[-1][1] + 9
    x, y = p.at(.26, -.26, top + 4 - (top - bot)*((f*n) % n)/max(n - 1, 1) if n > 1 else top)
    p.glow(x, y, 10, 6, YE, 4); p.oval(x, y, 4, 2.4, mix(YE, WH, .3))

# ---- CACHE: memory first, database on a miss -----------------------------------------
CA, CC, CD = (-.75, .42), (-.05, -.28), (.72, -.28)
C1 = [CA, (CA[0], CC[1]), CC]; C2 = [CC, CD]
def cache_static(p, L, col):
    lane_static(p, C1, GR); lane_static(p, C2, OR)
    node(p, *CA, lab(L, 0), col, .18); node(p, *CC, lab(L, 1) or "CACHE", GR, .2)
    if lab(L, 2): node(p, *CD, lab(L, 2), PU, .18)
def cache_frame(p, L, col, t):
    f = ph(t, 6); miss = f < .55
    if miss:
        g = f/.55
        if g < .2: packet(p, C1, g/.2, OR, "GET")
        elif g < .4:
            x, y = p.at(*CC, 5); badge(p, x + 30, y - 40, "✂", OR, 10); packet(p, C2, (g - .2)/.2, OR, "MISS")
        elif g < .7: halo(p, *CD, .18, PU); packet(p, list(reversed(C2)), (g - .4)/.3, PU)
        else: packet(p, list(reversed(C1)), (g - .7)/.3, PU)
    else:
        g = (f - .55)/.45
        if g < .5: packet(p, C1, g/.5, GR, "GET")
        else: halo(p, *CC, .2, GR); packet(p, list(reversed(C1)), (g - .5)/.5, GR, "HIT")

# ---- QUEUE: buffer work, park failures ---------------------------------------------
QP, QW, QD = (-.82, -.35), (.72, -.35), (.72, .55)
QU0, QU1 = -.5, .38
def q_static(p, L, col):
    lane_static(p, [QP, (QU0, QP[1])], col); lane_static(p, [(QU1, QW[1]), QW], GR)
    if lab(L, 3): lane_static(p, [QW, QD], RD)
    node(p, *QP, lab(L, 0), col, .16)
    conveyor(p, QU0, QU1, QP[1])
    x, y = p.at((QU0 + QU1)/2, QP[1] + .1, 0); p.text(x, y + 14, lab(L, 1), YE, 9)
    if lab(L, 2): node(p, *QW, lab(L, 2), GR, .16)
    if lab(L, 3): pad(p, *QD, .14, RD); bin_(p, *QD); x, y = p.at(QD[0] + .14, QD[1] + .14, 0); p.text(x, y + 13, lab(L, 3), RD, 9)
def q_frame(p, L, col, t):
    cycle = int(t/3.6); f = ph(t, 3.6); fails = bool(lab(L, 3)) and cycle % 3 == 2
    depth = 1 + cycle % 4
    for i in range(depth):  # parcels waiting on the belt, nearest the worker first
        parcel(p, QU1 - .08 - i*.17, QP[1], YE if not (fails and i == 0) else RD, 16)
    if f < .3: packet(p, [QP, (QU0, QP[1])], f/.3, YE, "MSG")
    elif f < .58 and lab(L, 2): packet(p, [(QU1, QW[1]), QW], (f - .3)/.28, RD if fails else YE, "MSG")
    elif fails and f < .9: packet(p, [QW, QD], (f - .58)/.32, RD); x, y = p.at(*QW, 5); badge(p, x - 26, y - 40, "✕", RD, 9)
    elif not fails and lab(L, 2): x, y = p.at(*QW, 5); badge(p, x, y - 64, "✓", GR, 10)

# ---- SPLIT: a balancer spreads requests ---------------------------------------------
SU, SL = (-.78, .38), (-.78, -.38)
SS = [(.48, v) for v in (-.66, 0, .66)]
def split_routes(): return [[SL, (.02, SL[1]), (.02, v), (u, v)] for u, v in SS]
def split_static(p, L, col):
    lane_static(p, [SU, SL], col)
    for r in split_routes(): lane_static(p, r, GR)
    node(p, *SU, lab(L, 0), col, .17)
    pad(p, *SL, .2, YE); hub(p, *SL, YE, "", .15, 36); x, y = p.at(SL[0] + .2, SL[1] + .2, 0); p.text(x, y + 13, lab(L, 1), YE, 9)
    for i, (u, v) in enumerate(SS):
        pad(p, u, v, .14, GR); OBJ[kind_of(lab(L, 2))](p, u, v, GR) if kind_of(lab(L, 2)) not in ("hub", "icon") else rack(p, u, v, GR, 34, .08)
        x, y = p.at(u + .14, v, 0); p.text(x + 6, y + 2, f"#{i+1}", rgb(1, 1, 1, .6), 8, "l")
    x, y = p.at(SS[-1][0] + .14, SS[-1][1] + .14, 0); p.text(x + 10, y + 14, lab(L, 2), GR, 9)
def split_frame(p, L, col, t):
    f = ph(t, 2.6); tg = int(t/2.6) % 3
    if f < .4: packet(p, [SU, SL], f/.4, YE)
    else:
        packet(p, split_routes()[tg], (f - .4)/.55, YE)
        if f > .9: halo(p, *SS[tg], .14, GR)

# ---- GROWTH: values rising over time ---------------------------------------------------
def growth_static(p, L, col):
    named = len(L) > 1; n = min(len(L), 5) if named else 6
    p.line(p.at(-.85, .35, 5), p.at(.85, .35, 5), rgb(1, 1, 1, .3), 1)
    for i in range(n):
        u = -.75 + 1.5*i/(n - 1)
        pad(p, u, .15, .09, YE)
        x, y = p.at(u + .09, .24, 0)
        if named: p.text(x, y + 12, L[i], rgb(1, 1, 1, .8), 8)
    if not named: x, y = p.at(.2, .35, 0); p.text(x, y + 22, lab(L, 0) + " →", rgb(1, 1, 1, .7), 9)
def growth_frame(p, L, col, t):
    named = len(L) > 1; n = min(len(L), 5) if named else 6; f = ph(t, 6); maxh = 120
    for i in range(n):
        u = -.75 + 1.5*i/(n - 1)
        grow = 1.55**i/1.55**(n - 1); shown = min(1, max(0, f*n*1.2 - i)); h = maxh*grow*shown
        if h > 1: p.box(u-.065, .085, u+.065, .215, h, rgb(1, .9, .4), rgb(1, .72, .2), rgb(.8, .45, .1), 5)

# ---- SCALE: a trade-off on a balance ---------------------------------------------------
def scale_static(p, L, col):
    p.shadow(0, 0, .2)
    p.box(-.12, -.12, .12, .12, 10, rgb(.5, .52, .66), rgb(.38, .4, .52), rgb(.26, .28, .38))
    p.box(-.05, -.05, .05, .05, 62, rgb(.6, .62, .76), rgb(.45, .47, .6), rgb(.3, .32, .42), 10)
def scale_frame(p, L, col, t):
    tilt = math.sin(t*1.1)*.16
    piv = p.at(0, 0, 76); half = 118
    lp = (piv[0] - half*math.cos(tilt), piv[1] + half*math.sin(tilt)); rp = (piv[0] + half*math.cos(tilt), piv[1] - half*math.sin(tilt))
    p.line(lp, rp, rgb(.85, .85, .95), 3.4); p.oval(piv[0], piv[1], 4, 4, YE)
    for (q, lb, c, act) in ((lp, lab(L, 0), col, tilt > .05), (rp, lab(L, 1), PK, tilt < -.05)):
        p.line(q, (q[0], q[1] + 22), rgb(.8, .8, .9, .8), 1)
        # pan: a small pad hanging from the beam, translated in screen space
        u0, v0 = 0, 0; gx, gy = p.at(0, 0, 0)
        p.c.save(); p.c.translate(q[0] - gx, q[1] + 22 - gy - 5)
        pad(p, 0, 0, .14, c, act); k = kind_of(lb)
        if k == "hub": hub(p, 0, 0, c, "", .1, 26)
        else: OBJ[k](p, 0, 0, c)
        p.c.restore()
        p.text(q[0], q[1] + 22 + 36, lb, c, 9)

SCENES = dict(flow=(flow_static, flow_frame), sequence=(seq_static, seq_frame), branch=(br_static, br_frame),
              gate=(gate_static, gate_frame), versus=(vs_static, vs_frame), fanout=(fan_static, fan_frame),
              surge=(surge_static, surge_frame), dedupe=(dd_static, dd_frame), loop=(loop_static, loop_frame),
              layers=(layers_static, layers_frame), cache=(cache_static, cache_frame), queue=(q_static, q_frame),
              split=(split_static, split_frame), growth=(growth_static, growth_frame), scale=(scale_static, scale_frame))

def render(scene, L, col, t, W=360, H=250):
    surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, W, H); c = cairo.Context(surf)
    p = P(c, W, H); floor(p)
    st, fr = SCENES[scene]; st(p, L, col); fr(p, L, col, t)
    return surf
