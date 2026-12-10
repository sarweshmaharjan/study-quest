"""Spec + preview for the isometric explanation scenes (mirrors Views/Game/IsoExplain.swift + IsoScenes.swift).
Each scene has a STATIC part (drawn once, cached) and a FRAME part (packets, highlights) drawn every frame."""
import math, cairo

def rgb(r, g, b, a=1.0): return (r, g, b, a)
def shade(c, k): return (min(max(c[0]*k, 0), 1), min(max(c[1]*k, 0), 1), min(max(c[2]*k, 0), 1), c[3])
def alpha(c, a): return (c[0], c[1], c[2], a)
def mix(c, t, k): return (c[0]+(t[0]-c[0])*k, c[1]+(t[1]-c[1])*k, c[2]+(t[2]-c[2])*k, c[3])

CY = rgb(.18, .93, 1); PK = rgb(1, .27, .68); YE = rgb(1, .82, .18); GR = rgb(.32, 1, .52)
PU = rgb(.63, .42, 1); OR = rgb(1, .58, .18); RD = rgb(1, .3, .33); WH = rgb(1, 1, 1)
INK = rgb(.03, .03, .10)

class P:
    """Iso painter. Ground point (u, v) in [-1, 1]; h = pixels above the floor."""
    def __init__(s, ctx, W, H):
        s.c, s.W, s.H = ctx, W, H
        s.cx = W/2; s.a = W*0.60; s.b = s.a*0.5; s.y0 = H*0.53; s.k = s.a/2
    def at(s, u, v, h=0.0): return (s.cx + (u - v)*s.a/2, s.y0 + (u + v)*s.b/2 - h)
    def rr(s, ru): return ru*s.k*1.414
    # raw
    def path(s, pts):
        s.c.new_path(); s.c.move_to(*pts[0])
        for q in pts[1:]: s.c.line_to(*q)
        s.c.close_path()
    def poly(s, pts, col, edge=None, w=0.7):
        s.path(pts); s.c.set_source_rgba(*col)
        if edge: s.c.fill_preserve(); s.c.set_source_rgba(*edge); s.c.set_line_width(w); s.c.stroke()
        else: s.c.fill()
    def grad(s, pts, c1, p1, c2, p2, edge=None):
        s.path(pts); g = cairo.LinearGradient(*p1, *p2); g.add_color_stop_rgba(0, *c1); g.add_color_stop_rgba(1, *c2)
        s.c.set_source(g)
        if edge: s.c.fill_preserve(); s.c.set_source_rgba(*edge); s.c.set_line_width(0.7); s.c.stroke()
        else: s.c.fill()
    def line(s, a, b, col, w=1.0, dash=None):
        s.c.new_path(); s.c.move_to(*a); s.c.line_to(*b); s.c.set_source_rgba(*col); s.c.set_line_width(w)
        s.c.set_line_cap(cairo.LINE_CAP_ROUND)
        if dash: s.c.set_dash(*dash)
        s.c.stroke(); s.c.set_dash([])
    def ell(s, x, y, rx, ry, a0, a1, n=20):
        return [(x + rx*math.cos(a0 + (a1-a0)*i/n), y + ry*math.sin(a0 + (a1-a0)*i/n)) for i in range(n+1)]
    def oval(s, x, y, rx, ry, col): s.poly(s.ell(x, y, rx, ry, 0, 2*math.pi, 32), col)
    def glow(s, x, y, rx, ry, col, layers=5):
        for i in range(layers, 0, -1):
            f = i/layers; s.oval(x, y, rx*f, ry*f, alpha(col, col[3]*0.22*(1 - f) + 0.02))
    def shadow(s, u, v, ru, h=0):
        x, y = s.at(u, v, h); r = s.rr(ru)
        for i in range(6, 0, -1):
            f = i/6; s.oval(x + 3, y + 2, r*(0.9 + f*0.5), r*0.5*(0.9 + f*0.5), rgb(0, 0, 0, 0.07))
    def text(s, x, y, t, col=rgb(1, 1, 1, .92), size=9.0, anchor="c"):
        c = s.c; c.select_font_face("DejaVu Sans Mono", 0, 1); c.set_font_size(size)
        e = c.text_extents(t)
        dx = -e.width/2 - e.x_bearing if anchor == "c" else (0 if anchor == "l" else -e.width)
        c.set_source_rgba(0, 0, 0, .55); c.move_to(x + dx + 1, y + 1); c.show_text(t)
        c.set_source_rgba(*col); c.move_to(x + dx, y); c.show_text(t)
    def tag(s, x, y, t, col):
        c = s.c; c.select_font_face("DejaVu Sans Mono", 0, 1); c.set_font_size(8.5); e = c.text_extents(t); w = e.width + 12
        s.poly([(x-w/2-3, y-10), (x+w/2+3, y-10), (x+w/2+3, y+10), (x-w/2-3, y+10)], alpha(col, .22))
        s.poly([(x-w/2, y-7), (x+w/2, y-7), (x+w/2, y+7), (x-w/2, y+7)], col)
        c.set_source_rgba(*INK); c.move_to(x - e.width/2 - e.x_bearing, y + 3.2); c.show_text(t)

    # solids with shading ------------------------------------------------------------
    def box(s, u0, v0, u1, v1, h, top, left, right, lift=0.0, edge=rgb(0, 0, 0, .35), hi=True, draw_top=True):
        L0, F0, R0 = s.at(u0, v1, lift), s.at(u1, v1, lift), s.at(u1, v0, lift)
        L1, F1, R1, B1 = s.at(u0, v1, lift+h), s.at(u1, v1, lift+h), s.at(u1, v0, lift+h), s.at(u0, v0, lift+h)
        s.grad([L0, F0, F1, L1], left, (0, L1[1]), shade(left, 0.72), (0, L0[1]), edge)
        s.grad([F0, R0, R1, F1], right, (0, R1[1]), shade(right, 0.70), (0, R0[1]), edge)
        if draw_top:
            s.grad([B1, R1, F1, L1], shade(top, 1.08), B1, shade(top, 0.92), F1, edge)
        if hi:
            s.line(L1, F1, rgb(1, 1, 1, .35), 0.8); s.line(F1, R1, rgb(1, 1, 1, .22), 0.8)
        return (L0, F0, R0, L1, F1, R1, B1)
    def mbox(s, u0, v0, u1, v1, h, col, lift=0.0, **kw):
        return s.box(u0, v0, u1, v1, h, shade(col, 1.15), col, shade(col, 0.7), lift, **kw)
    def cyl(s, u, v, ru, h, col, lift=0.0, top=True):
        r = s.rr(ru); x, y = s.at(u, v, lift)
        side = [(x - r, y - h)] + s.ell(x, y, r, r/2, math.pi, 0) + [(x + r, y - h)]
        g = cairo.LinearGradient(x - r, 0, x + r, 0)
        g.add_color_stop_rgba(0, *shade(col, .95)); g.add_color_stop_rgba(.35, *shade(col, 1.15)); g.add_color_stop_rgba(1, *shade(col, .55))
        s.path(side); s.c.set_source(g); s.c.fill_preserve(); s.c.set_source_rgba(0, 0, 0, .35); s.c.set_line_width(.7); s.c.stroke()
        if top: s.poly(s.ell(x, y - h, r, r/2, 0, 2*math.pi, 32), shade(col, 1.2), rgb(0, 0, 0, .3))
        return (x, y - h)

# ===================================================================================
# Objects. Each draws on its own pad at (u, v). s = footprint half-size in uv.
# ===================================================================================

def pad(p, u, v, s, col, lit=False):
    p.shadow(u, v, s*0.9)
    p.box(u-s, v-s, u+s, v+s, 5, rgb(.13, .15, .28), rgb(.10, .11, .22), rgb(.06, .07, .15), hi=False)
    pts = [p.at(u-s, v-s, 5), p.at(u+s, v-s, 5), p.at(u+s, v+s, 5), p.at(u-s, v+s, 5)]
    p.path(pts); p.c.set_source_rgba(*alpha(col, .95)); p.c.set_line_width(1.4); p.c.stroke()
    inner = [p.at(u-s*.78, v-s*.78, 5), p.at(u+s*.78, v-s*.78, 5), p.at(u+s*.78, v+s*.78, 5), p.at(u-s*.78, v+s*.78, 5)]
    p.poly(inner, alpha(col, .10 if not lit else .3))
    # front rim glow strip
    p.line(p.at(u-s, v+s, 2.5), p.at(u+s, v+s, 2.5), alpha(col, .45), 1.2)
    p.line(p.at(u+s, v+s, 2.5), p.at(u+s, v-s, 2.5), alpha(col, .3), 1.2)

LIFT = 5  # objects stand on the pad top

def laptop(p, u, v, col):
    p.shadow(u, v, .12, LIFT)
    p.box(u-.15, v-.11, u+.15, v+.11, 3, rgb(.80, .82, .88), rgb(.62, .64, .72), rgb(.45, .47, .55), LIFT)
    for i in range(4):
        vv = v - .07 + i*.04
        p.line(p.at(u-.11, vv, LIFT+3), p.at(u+.09, vv, LIFT+3), rgb(.3, .32, .4, .6), 1)
    p.poly([p.at(u-.05, v+.07, LIFT+3), p.at(u+.05, v+.07, LIFT+3), p.at(u+.05, v+.1, LIFT+3), p.at(u-.05, v+.1, LIFT+3)], rgb(.5, .52, .6))
    a, b = LIFT + 3, LIFT + 44
    lid = [p.at(u-.15, v-.11, a), p.at(u+.15, v-.11, a), p.at(u+.15, v-.14, b), p.at(u-.15, v-.14, b)]
    p.grad(lid, rgb(.70, .72, .80), lid[3], rgb(.5, .52, .6), lid[0], rgb(0, 0, 0, .4))
    scr = [p.at(u-.135, v-.11, a+3), p.at(u+.135, v-.11, a+3), p.at(u+.135, v-.135, b-3), p.at(u-.135, v-.135, b-3)]
    p.grad(scr, rgb(.06, .10, .20), scr[3], rgb(.03, .05, .1), scr[0])
    def q(a0, a1, h0, h1, c):
        f0 = (h0 - a)/(b - a); f1 = (h1 - a)/(b - a)
        p.poly([p.at(a0, v-.11-.025*f0, h0), p.at(a1, v-.11-.025*f0, h0), p.at(a1, v-.11-.025*f1, h1), p.at(a0, v-.11-.025*f1, h1)], c)
    q(u-.11, u+.11, b-10, b-6, col)
    q(u-.11, u-.015, a+8, b-13, alpha(col, .35))
    q(u+.005, u+.11, a+16, b-13, alpha(col, .6))
    q(u+.005, u+.11, a+8, a+13, alpha(col, .35))
    p.line(p.at(u-.13, v-.135, b-4), p.at(u-.02, v-.135, b-4), rgb(1, 1, 1, .25), 2)  # screen glare

def rack(p, u, v, col, h=46, s=.11):
    p.shadow(u, v, s*1.1, LIFT)
    L0, F0, R0, L1, F1, R1, B1 = p.box(u-s, v-s, u+s, v+s, h, rgb(.30, .32, .44), rgb(.20, .21, .30), rgb(.13, .14, .21), LIFT)
    n = max(3, int(h/9))
    for i in range(n):
        y0 = LIFT + 4 + i*(h-7)/n; y1 = y0 + (h-7)/n - 2
        f = [p.at(u-s*.86, v+s, y0), p.at(u+s*.86, v+s, y0), p.at(u+s*.86, v+s, y1), p.at(u-s*.86, v+s, y1)]
        p.grad(f, rgb(.09, .10, .16), f[3], rgb(.05, .05, .09), f[0])
        for j in range(3):
            uu = u - s*.72 + j*s*.3
            p.line(p.at(uu, v+s, (y0+y1)/2), p.at(uu+s*.2, v+s, (y0+y1)/2), rgb(.42, .45, .58), 1.2)
        x, y = p.at(u+s*.66, v+s, (y0+y1)/2)
        led = GR if i % 3 else col
        p.oval(x, y, 3, 2.2, alpha(led, .3)); p.oval(x, y, 1.4, 1.4, led)
    for i in range(7):
        yy = LIFT + h*.18 + i*h*.1
        p.line(p.at(u+s, v-s*.7, yy), p.at(u+s, v+s*.5, yy), rgb(0, 0, 0, .45), 1)
    p.line(L1, F1, alpha(col, .95), 1.6); p.line(F1, R1, alpha(col, .95), 1.6)
    # top vents
    for i in range(3):
        uu = u - s*.5 + i*s*.5
        p.line(p.at(uu, v-s*.6, LIFT+h), p.at(uu, v+s*.6, LIFT+h), rgb(0, 0, 0, .35), 1.2)

def hub(p, u, v, col, name="", s=.17, h=44):
    """Glass cube: see-through faces, back edges visible, specular streaks, glowing core, floor reflection."""
    x, y = p.at(u, v, LIFT)
    p.glow(x, y, p.rr(s)*1.6, p.rr(s)*0.8, alpha(col, .9))
    B0, L0, F0, R0 = p.at(u-s, v-s, LIFT), p.at(u-s, v+s, LIFT), p.at(u+s, v+s, LIFT), p.at(u+s, v-s, LIFT)
    B1, L1, F1, R1 = [(q[0], q[1]-h) for q in (B0, L0, F0, R0)]
    # back faces (seen through the glass)
    p.poly([B0, L0, L1, B1], alpha(shade(col, .5), .18)); p.poly([B0, R0, R1, B1], alpha(shade(col, .4), .18))
    for a, b in ((B0, B1), (B0, L0), (B0, R0)): p.line(a, b, alpha(col, .35), 0.8)
    # core
    cs = s*.42; ch = h*.45; cl = LIFT + h*.22
    cx, cy = p.at(u, v, cl + ch/2)
    p.glow(cx, cy, 26, 22, alpha(col, 1), 7)
    p.mbox(u-cs, v-cs, u+cs, v+cs, ch, mix(col, WH, .15), cl, edge=alpha(WH, .5))
    # front glass faces
    p.grad([L0, F0, F1, L1], alpha(mix(col, WH, .3), .34), L1, alpha(col, .14), L0, alpha(WH, .55))
    p.grad([F0, R0, R1, F1], alpha(shade(col, .8), .30), R1, alpha(shade(col, .5), .16), R0, alpha(WH, .45))
    p.grad([B1, R1, F1, L1], alpha(mix(col, WH, .5), .40), B1, alpha(col, .18), F1, alpha(WH, .7))
    # specular streaks on the left face
    for (f0, f1, w, a) in ((.12, .34, .09, .30), (.42, .52, .04, .18)):
        q0 = p.at(u-s + 2*s*f0, v+s, LIFT); q1 = p.at(u-s + 2*s*(f0+w), v+s, LIFT)
        q2 = p.at(u-s + 2*s*(f1+w), v+s, LIFT+h); q3 = p.at(u-s + 2*s*f1, v+s, LIFT+h)
        p.poly([q0, q1, q2, q3], rgb(1, 1, 1, a))
    # bright rims
    for a, b in ((L1, F1), (F1, R1), (F0, F1), (B1, L1), (B1, R1)): p.line(a, b, rgb(1, 1, 1, .9), 1.1)
    p.line(L0, F0, alpha(WH, .6), .9); p.line(F0, R0, alpha(WH, .5), .9)
    if name:
        nx, ny = p.at(u, v+s, LIFT + h*.82)
        p.text(nx - 6, ny + 2, name, WH, 8.5)

def chip(p, u, v, col):
    s = .14
    p.shadow(u, v, s, LIFT)
    p.box(u-s, v-s, u+s, v+s, 7, rgb(.20, .21, .30), rgb(.12, .13, .20), rgb(.08, .08, .14), LIFT)
    for i in range(7):
        f = -s + .025 + i*(2*s - .05)/6
        p.line(p.at(u+f, v+s, LIFT+5), p.at(u+f, v+s+.045, LIFT+1), rgb(.98, .80, .35), 1.6)
        p.line(p.at(u+s, v+f, LIFT+5), p.at(u+s+.045, v+f, LIFT+1), rgb(.85, .64, .22), 1.6)
    die = [p.at(u-s*.58, v-s*.58, LIFT+7), p.at(u+s*.58, v-s*.58, LIFT+7), p.at(u+s*.58, v+s*.58, LIFT+7), p.at(u-s*.58, v+s*.58, LIFT+7)]
    p.grad(die, rgb(.32, .33, .45), die[0], rgb(.18, .19, .28), die[2], rgb(0, 0, 0, .4))
    for i in range(3):  # circuit traces on the die
        f = -.35 + i*.35
        p.line(p.at(u + s*f, v - s*.5, LIFT+7), p.at(u + s*f, v + s*.5, LIFT+7), alpha(col, .35), .8)
    x, y = p.at(u, v, LIFT+8)
    p.glow(x, y, 22, 12, col, 6); p.oval(x, y, 6, 3.4, mix(col, WH, .4))
    p.text(x, y - 12, "✦", mix(col, WH, .3), 12)

def ram(p, u, v, col):
    t = .03; L = .19; h = 30
    p.shadow(u, v, .14, LIFT)
    p.box(u-L-.02, v-.06, u+L+.02, v+.06, 6, rgb(.25, .26, .34), rgb(.18, .19, .26), rgb(.12, .12, .18), LIFT)  # slot
    p.box(u-L, v-t, u+L, v+t, h, rgb(.20, .62, .36), rgb(.12, .50, .27), rgb(.08, .34, .18), LIFT+3)
    for i in range(4):
        a = u - L + .025 + i*(2*L - .05)/4; b = a + (2*L - .05)/4 - .025
        q = [p.at(a, v+t, LIFT+13), p.at(b, v+t, LIFT+13), p.at(b, v+t, LIFT+29), p.at(a, v+t, LIFT+29)]
        p.grad(q, rgb(.12, .12, .16), q[3], rgb(.04, .04, .07), q[0])
        p.line(q[3], q[2], rgb(1, 1, 1, .2), .8)
    for i in range(16):
        a = u - L + .02 + i*(2*L - .04)/16
        p.line(p.at(a, v+t, LIFT+6), p.at(a, v+t, LIFT+10), rgb(1, .82, .35), 1.1)
    x, y = p.at(u, v, LIFT + h + 18)
    p.glow(x, y, 16, 16, col, 6)
    p.oval(x, y, 9, 9, alpha(INK, .9)); p.c.set_source_rgba(*col); p.c.set_line_width(1.4); p.c.arc(x, y, 9, 0, 2*math.pi); p.c.stroke()
    p.poly([(x+1.5, y-6), (x-3.5, y+1), (x-.5, y+1), (x-1.5, y+6), (x+3.5, y-1), (x+.5, y-1)], col)

def database(p, u, v, col, s=.13):
    p.shadow(u, v, s, LIFT)
    body = rgb(.32, .33, .46)
    for i in range(3):
        top = p.cyl(u, v, s, 13, body, LIFT + i*15, top=(i == 2))
        x, y = p.at(u, v, LIFT + i*15 + 6); r = p.rr(s)
        arc = p.ell(x, y, r, r/2, math.pi*.12, math.pi*.88, 14)
        p.c.new_path(); p.c.move_to(*arc[0])
        for q in arc[1:]: p.c.line_to(*q)
        p.c.set_source_rgba(*alpha(col, .9)); p.c.set_line_width(1.4); p.c.stroke()
        lx, ly = p.at(u + s*.55, v + s*.55, LIFT + i*15 + 6)
        p.oval(lx, ly, 1.5, 1.5, GR)
    x, y = p.at(u, v, LIFT + 43); r = p.rr(s)
    for k in (.3, .55, .8):
        p.path(p.ell(x, y, r*k, r*k/2, 0, 2*math.pi, 24)); p.c.set_source_rgba(1, 1, 1, .16); p.c.set_line_width(.8); p.c.stroke()
    p.oval(x, y, 2, 1, alpha(col, .9))

def bucket(p, u, v, col):
    s = .14; h = 34
    p.shadow(u, v, s, LIFT)
    x, y = p.at(u, v, LIFT); r0 = p.rr(s*.75); r1 = p.rr(s)
    side = [(x - r1, y - h)] + p.ell(x, y, r0, r0/2, math.pi, 0) + [(x + r1, y - h)]
    g = cairo.LinearGradient(x - r1, 0, x + r1, 0)
    g.add_color_stop_rgba(0, .78, .30, .22, 1); g.add_color_stop_rgba(.35, .92, .42, .30, 1); g.add_color_stop_rgba(1, .45, .14, .10, 1)
    p.path(side); p.c.set_source(g); p.c.fill_preserve(); p.c.set_source_rgba(0, 0, 0, .35); p.c.set_line_width(.7); p.c.stroke()
    for f in (.35, .7):
        rr = r0 + (r1 - r0)*f; yy = y - h*f
        arc = p.ell(x, yy, rr, rr/2, math.pi*.05, math.pi*.95, 14); p.c.new_path(); p.c.move_to(*arc[0])
        for q in arc[1:]: p.c.line_to(*q)
        p.c.set_source_rgba(0, 0, 0, .25); p.c.set_line_width(1.2); p.c.stroke()
    p.poly(p.ell(x, y - h, r1, r1/2, 0, 2*math.pi, 32), rgb(.30, .10, .08), rgb(.95, .55, .45, 1), 1.4)
    for i in range(3):
        bx, by = x - 6 + i*6, y - h + 1
        p.oval(bx, by, 3.5, 2, rgb(.9, .9, .95)); p.oval(bx, by - 1, 3, 1.4, rgb(1, 1, 1))

def conveyor(p, u0, u1, v):
    p.shadow((u0+u1)/2, v, (u1-u0)/2, 0)
    for i in range(5):
        uu = u0 + .04 + (u1 - u0 - .08)*i/4
        p.box(uu-.015, v+.05, uu+.015, v+.08, 10, rgb(.4, .42, .52), rgb(.3, .32, .42), rgb(.2, .22, .3), 0)
    p.box(u0, v-.09, u1, v+.09, 6, rgb(.16, .17, .22), rgb(.30, .32, .42), rgb(.22, .23, .32), 10)
    n = 16
    for i in range(n + 1):
        uu = u0 + (u1 - u0)*i/n; p.line(p.at(uu, v-.085, 16), p.at(uu, v+.085, 16), rgb(.35, .36, .45), 1)
    for side in (-1, 1):
        p.line(p.at(u0, v + side*.09, 17), p.at(u1, v + side*.09, 17), rgb(1, .82, .18, .8), 1.2)

def parcel(p, u, v, col, lift=16):
    p.box(u-.05, v-.05, u+.05, v+.05, 12, rgb(.88, .70, .45), rgb(.75, .56, .34), rgb(.56, .40, .24), lift)
    p.line(p.at(u-.05, v, lift+12), p.at(u+.05, v, lift+12), col, 2)
    p.line(p.at(u, v+.05, lift+12), p.at(u, v+.05, lift), alpha(col, .8), 1.4)

def bin_(p, u, v):
    s = .1
    p.shadow(u, v, s, LIFT)
    p.box(u-s, v-s, u+s, v+s, 24, rgb(.30, .10, .12), rgb(.62, .20, .22), rgb(.42, .12, .15), LIFT)
    for i in range(4):
        uu = u - s*.6 + i*s*.4
        p.line(p.at(uu, v+s, LIFT+4), p.at(uu, v+s, LIFT+20), rgb(0, 0, 0, .3), 1.2)
    x, y = p.at(u, v, LIFT + 44)
    p.glow(x, y, 14, 14, RD, 5); p.text(x, y + 5, "✕", RD, 14)

def person(p, u, v, col, dx=0.0):
    x, y = p.at(u, v, LIFT); x += dx
    p.oval(x + 2, y + 1, 10, 4, rgb(0, 0, 0, .35))
    c = p.c
    g = cairo.LinearGradient(x - 10, 0, x + 10, 0); g.add_color_stop_rgba(0, *mix(col, WH, .15)); g.add_color_stop_rgba(1, *shade(col, .45))
    c.new_path(); c.move_to(x - 10, y); c.curve_to(x - 11, y - 24, x + 11, y - 24, x + 10, y); c.close_path(); c.set_source(g); c.fill()
    c.set_source_rgba(1, 1, 1, .25); c.set_line_width(1); c.move_to(x - 4, y - 16); c.line_to(x, y - 10); c.line_to(x + 4, y - 16); c.stroke()
    g = cairo.RadialGradient(x - 2, y - 32, 1, x, y - 29, 7); g.add_color_stop_rgba(0, 1, .9, .78, 1); g.add_color_stop_rgba(1, .85, .66, .5, 1)
    c.new_path(); c.arc(x, y - 29, 6.5, 0, 2*math.pi); c.set_source(g); c.fill()
    c.new_path(); c.arc(x, y - 31, 6.8, math.pi*1.05, math.pi*1.95); c.set_source_rgba(.22, .14, .09, 1); c.fill()

def people(p, u, v, col):
    person(p, u, v - .05, shade(col, .8), -9); person(p, u + .02, v + .05, col, 8)

def paper(p, u, v, col):
    p.shadow(u, v, .12, LIFT)
    for i in range(4):
        du = (i % 2)*.01
        p.box(u-.1+du, v-.13, u+.1+du, v+.13, 2, rgb(.97, .97, .99), rgb(.80, .80, .86), rgb(.64, .64, .72), LIFT + i*3, hi=False)
    top = LIFT + 12
    p.poly([p.at(u-.07, v-.1, top), p.at(u+.07, v-.1, top), p.at(u+.07, v-.06, top), p.at(u-.07, v-.06, top)], alpha(col, .9))
    for j in range(5):
        vv = v - .02 + j*.03; ww = .07 if j % 3 else .04
        p.line(p.at(u-.07, vv, top), p.at(u-.07 + 2*ww, vv, top), rgb(.45, .47, .58), 1.1)
    # pen
    p.line(p.at(u+.12, v+.02, top+2), p.at(u+.02, v+.14, top+2), rgb(.2, .2, .3), 2.6)
    p.line(p.at(u+.12, v+.02, top+2), p.at(u+.10, v+.045, top+2), col, 2.6)

def signpost(p, u, v, col):
    x, y = p.at(u, v, LIFT)
    p.oval(x + 2, y + 1, 8, 3, rgb(0, 0, 0, .35))
    p.line((x, y), (x, y - 52), rgb(.50, .34, .20), 3.4); p.line((x - 1, y), (x - 1, y - 52), rgb(.65, .46, .28), 1)
    for (dy, d, cl) in ((-48, 1, GR), (-34, -1, OR), (-21, 1, CY)):
        pts = [(x, y + dy), (x + d*24, y + dy + d*3), (x + d*30, y + dy + d*3 + 5), (x + d*24, y + dy + d*3 + 10), (x, y + dy + 10)]
        p.poly(pts, cl, rgb(0, 0, 0, .4))
        p.line((x + d*4, y + dy + 4), (x + d*18, y + dy + d*2 + 4), rgb(0, 0, 0, .3), 1)

def target(p, u, v, col):
    x, y = p.at(u, v, LIFT)
    p.oval(x + 2, y + 1, 10, 4, rgb(0, 0, 0, .35))
    p.line((x - 6, y), (x, y - 20), rgb(.5, .34, .2), 2.4); p.line((x + 6, y), (x, y - 20), rgb(.4, .27, .16), 2.4)
    cx, cy = x, y - 30
    for r, cl in ((16, RD), (12, WH), (8, RD), (4, WH), (1.8, RD)):
        p.c.save(); p.c.translate(cx, cy); p.c.scale(.72, 1); p.c.arc(0, 0, r, 0, 2*math.pi); p.c.restore()
        p.c.set_source_rgba(*cl); p.c.fill()
    p.line((cx + 16, cy - 12), (cx + 1, cy), rgb(.35, .25, .15), 1.6)
    p.poly([(cx + 16, cy - 12), (cx + 21, cy - 15), (cx + 19, cy - 9)], YE)

def coins(p, u, v, n=4, col=YE):
    for i in range(n):
        p.cyl(u, v, .055, 3.2, rgb(.98, .78, .26), LIFT + i*3.4)
    x, y = p.at(u, v, LIFT + n*3.4 + 3.2); p.text(x, y + 2, "$", rgb(.6, .4, .05), 6)

def coin_pile(p, u, v, col):
    p.shadow(u, v, .13, LIFT)
    coins(p, u - .06, v - .05, 5); coins(p, u + .06, v - .05, 3); coins(p, u, v + .07, 4)

def calendar(p, u, v, col):
    s = .12
    p.shadow(u, v, s, LIFT)
    L0, F0, R0, L1, F1, R1, B1 = p.box(u-s, v-.05, u+s, v+.05, 34, rgb(.95, .95, .98), rgb(.88, .88, .93), rgb(.66, .66, .74), LIFT)
    p.poly([p.at(u-s, v+.05, LIFT+26), p.at(u+s, v+.05, LIFT+26), p.at(u+s, v+.05, LIFT+34), p.at(u-s, v+.05, LIFT+34)], RD)
    for r in range(3):
        for k in range(4):
            uu = u - s*.75 + k*s*.5; hh = LIFT + 6 + r*7
            p.poly([p.at(uu, v+.05, hh), p.at(uu+.04, v+.05, hh), p.at(uu+.04, v+.05, hh+4), p.at(uu, v+.05, hh+4)],
                   alpha(col, .9) if (r, k) == (1, 2) else rgb(.55, .57, .68))
    for k in (-.5, .5):
        p.line(p.at(u + s*k, v, LIFT+38), p.at(u + s*k, v+.05, LIFT+30), rgb(.3, .3, .38), 2)

def clipboard(p, u, v, col):
    s = .11
    p.shadow(u, v, s, LIFT)
    p.box(u-s, v-.14, u+s, v+.14, 3, rgb(.62, .44, .26), rgb(.50, .34, .20), rgb(.36, .24, .14), LIFT)
    p.box(u-s*.85, v-.12, u+s*.85, v+.12, 1, rgb(.97, .97, .99), rgb(.8, .8, .86), rgb(.6, .6, .7), LIFT+3, hi=False)
    p.box(u-.04, v-.15, u+.04, v-.1, 3, rgb(.75, .77, .85), rgb(.6, .62, .7), rgb(.45, .47, .55), LIFT+4)
    for j in range(3):
        vv = v - .06 + j*.06
        x, y = p.at(u - s*.55, vv, LIFT+4)
        p.line((x - 2, y), (x, y + 2), GR, 1.6); p.line((x, y + 2), (x + 4, y - 3), GR, 1.6)
        p.line(p.at(u - s*.3, vv, LIFT+4), p.at(u + s*.6, vv, LIFT+4), rgb(.45, .47, .58), 1.1)

def cone(p, u, v, col):
    p.shadow(u, v, .11, LIFT)
    p.box(u-.11, v-.11, u+.11, v+.11, 4, rgb(1, .45, .15), rgb(.85, .35, .1), rgb(.6, .22, .06), LIFT)
    x, y = p.at(u, v, LIFT+4); r = p.rr(.07)
    pts = [(x - r, y), (x - 2, y - 38), (x + 2, y - 38), (x + r, y)] + p.ell(x, y, r, r/2, 0, math.pi)
    g = cairo.LinearGradient(x - r, 0, x + r, 0); g.add_color_stop_rgba(0, 1, .55, .2, 1); g.add_color_stop_rgba(.4, 1, .65, .3, 1); g.add_color_stop_rgba(1, .7, .25, .05, 1)
    p.path(pts); p.c.set_source(g); p.c.fill()
    for f in (.35, .65):
        yy = y - 38*f; w = r*(1 - f) + 2*f
        p.poly([(x - w, yy - 3), (x + w, yy - 3), (x + w*.96, yy + 3), (x - w*.96, yy + 3)], rgb(.97, .97, 1))

def shield(p, u, v, col):
    p.shadow(u, v, .12, LIFT)
    p.box(u-.1, v-.1, u+.1, v+.1, 8, rgb(.40, .42, .55), rgb(.30, .32, .44), rgb(.2, .22, .32), LIFT)
    x, y = p.at(u, v, LIFT + 8)
    sy = y - 30
    pts = [(x, sy - 16), (x + 14, sy - 11), (x + 13, sy + 4), (x, sy + 16), (x - 13, sy + 4), (x - 14, sy - 11)]
    g = cairo.LinearGradient(x - 14, 0, x + 14, 0); g.add_color_stop_rgba(0, *mix(col, WH, .25)); g.add_color_stop_rgba(1, *shade(col, .5))
    p.glow(x, sy, 24, 24, col, 5)
    p.path(pts); p.c.set_source(g); p.c.fill_preserve(); p.c.set_source_rgba(1, 1, 1, .8); p.c.set_line_width(1.2); p.c.stroke()
    p.c.new_path(); p.c.arc(x, sy - 3, 4, math.pi, 2*math.pi); p.c.set_source_rgba(*INK); p.c.set_line_width(2); p.c.stroke()
    p.poly([(x - 6, sy - 3), (x + 6, sy - 3), (x + 6, sy + 6), (x - 6, sy + 6)], INK)
    p.line((x, sy), (x, y), rgb(.55, .57, .7), 2)

def envelope(p, u, v, col):
    p.shadow(u, v, .12, LIFT)
    p.box(u-.12, v-.08, u+.12, v+.08, 6, rgb(.98, .96, .90), rgb(.85, .82, .76), rgb(.66, .63, .58), LIFT)
    a, b, c = p.at(u-.12, v-.08, LIFT+6), p.at(u, v, LIFT+6), p.at(u+.12, v-.08, LIFT+6)
    p.line(p.at(u-.12, v+.08, LIFT+6), b, rgb(.6, .58, .5), 1); p.line(p.at(u+.12, v+.08, LIFT+6), b, rgb(.6, .58, .5), 1)
    p.poly([a, b, c], rgb(.92, .89, .82), rgb(.6, .58, .5))
    x, y = b; p.oval(x, y + 1, 3.5, 2, RD)

def scanner(p, u, v, col):
    """Checkpoint arch: two posts and a beam with a scanning light (dedupe key check)."""
    p.shadow(u, v, .15, LIFT)
    for vv in (v - .13, v + .13):
        p.box(u-.04, vv-.03, u+.04, vv+.03, 40, rgb(.45, .47, .6), rgb(.32, .34, .46), rgb(.22, .24, .34), LIFT)
    p.box(u-.05, v-.16, u+.05, v+.16, 8, rgb(.5, .52, .66), rgb(.36, .38, .5), rgb(.25, .26, .36), LIFT+40)
    a, b = p.at(u, v - .1, LIFT + 39), p.at(u, v + .1, LIFT + 39)
    p.poly([a, b, p.at(u, v + .1, LIFT), p.at(u, v - .1, LIFT)], alpha(col, .14))
    p.line(a, b, col, 2)
    x, y = p.at(u, v + .16, LIFT + 44); p.text(x + 2, y + 3, "⚿", col, 10)

def brick_wall(p, v0, v1, u, h, gate=None):
    """Red brick wall along v at u (thickness .07). gate=(va, vb): an opening the lane passes through."""
    t = .045
    spans = [(v0, v1)] if gate is None else [(v0, gate[0]), (gate[1], v1)]
    for (a, b) in spans:
        p.shadow(u, (a+b)/2, (b-a)/2*.8)
        L0, F0, R0, L1, F1, R1, B1 = p.box(u-t, a, u+t, b, h, rgb(.70, .30, .22), rgb(.62, .24, .18), rgb(.48, .17, .13), 0, hi=False)
        # bricks on the +u face (visible right/front face): rows along v
        rows = int(h/6)
        for r in range(rows):
            h0 = r*h/rows; h1 = (r + 1)*h/rows
            n = max(2, int((b - a)/.09)); off = (r % 2)*.5
            for k in range(-1, n + 1):
                va = a + (k + off)*(b - a)/n; vb = va + (b - a)/n
                va, vb = max(a, va), min(b, vb)
                if vb - va < .005: continue
                sh = 0.85 + 0.3*(((r*7 + k*13) % 5)/5)
                q = [p.at(u+t, va + .004, h0 + .8), p.at(u+t, vb - .004, h0 + .8), p.at(u+t, vb - .004, h1 - .8), p.at(u+t, va + .004, h1 - .8)]
                p.poly(q, shade(rgb(.78, .30, .22), sh))
        # front end face bricks (+v side of this span)
        for r in range(rows):
            h0 = r*h/rows; h1 = (r + 1)*h/rows
            q = [p.at(u-t + .004, b, h0 + .8), p.at(u+t - .004, b, h0 + .8), p.at(u+t - .004, b, h1 - .8), p.at(u-t + .004, b, h1 - .8)]
            p.poly(q, shade(rgb(.66, .24, .18), .9 + .2*(r % 2)))
        # coping stones
        p.box(u-t-.012, a-.012, u+t+.012, b+.012, 4, rgb(.82, .80, .78), rgb(.70, .68, .66), rgb(.52, .50, .50), h)
        for k in range(int((b - a)/.08)):
            vv = a + (k + 1)*.08
            p.line(p.at(u+t+.012, vv, h), p.at(u+t+.012, vv, h + 4), rgb(0, 0, 0, .25), .8)

def icontile(p, u, v, col, glyph="◆"):
    p.shadow(u, v, .08, LIFT)
    p.box(u-.075, v-.075, u+.075, v+.075, 10, mix(col, WH, .2), shade(col, .75), shade(col, .5), LIFT)
    x, y = p.at(u, v, LIFT + 10)
    p.glow(x, y - 14, 16, 16, col, 5)
    p.oval(x, y - 14, 11, 11, alpha(INK, .85)); p.c.set_source_rgba(*col); p.c.set_line_width(1.3); p.c.arc(x, y - 14, 11, 0, 2*math.pi); p.c.stroke()
    p.text(x, y - 10, glyph, col, 11)

# label -> object -------------------------------------------------------------------
RULES = [
    ("ram", ["CACHE", "REDIS", "DAX", "MEMCACHED", "ELASTICACHE"]),
    ("bin", ["DLQ"]),
    ("conveyor", ["QUEUE", "SQS", "KAFKA", "STREAM", "KINESIS", "BUFFER", "BACKLOG", "FIFO"]),
    ("shield", ["IAM", "POLICY", "SCP", "GUARD", "GUARDRAIL", "WAF", "SG", "SECURITY", "KMS", "KEY", "SECRET", "SECRETS", "JWT", "TOKEN", "PERMISSION", "PERMISSIONS", "CONTROL", "ISOLATION"]),
    ("database", ["DB", "DATABASE", "RDS", "AURORA", "DYNAMODB", "TABLE", "SQL", "PRIMARY", "REPLICA", "STANDBY", "LEDGER", "WAREHOUSE", "REDSHIFT", "ATHENA", "RELATIONAL", "STORE"]),
    ("bucket", ["S3", "BUCKET", "STORAGE", "EBS", "EFS", "ARCHIVE", "GLACIER", "BACKUP", "SNAPSHOT"]),
    ("chip", ["MODEL", "CLAUDE", "LLM", "AGENT", "AI", "SUBAGENT"]),
    ("hub", ["API", "GATEWAY", "ALB", "NLB", "ELB", "LB", "BALANCER", "ROUTER", "PROXY", "BROKER", "EVENTBRIDGE", "SNS", "HUB", "ORCHESTRATOR", "ENDPOINT", "CLOUDFRONT", "EDGE", "CDN"]),
    ("envelope", ["EMAIL", "MAIL", "MESSAGE", "NOTIFY", "NOTIFICATION", "INVITE"]),
    ("people", ["USERS", "TEAM", "PEOPLE", "CUSTOMERS", "STAKEHOLDERS", "STAKEHOLDER", "PEERS"]),
    ("person", ["YOU", "USER", "HUMAN", "LEAD", "ENGINEER", "REVIEWER", "MANAGER", "CUSTOMER", "ADMIN", "OWNER", "WRITER", "ANALYST", "PRINCIPAL", "DRIVER"]),
    ("laptop", ["CLIENT", "APP", "BROWSER", "FRONTEND", "CALLER", "SENDER", "PUBLISHER", "PHONE", "MOBILE"]),
    ("rack", ["SERVER", "SERVICE", "SERVICES", "WORKER", "WORKERS", "LAMBDA", "EC2", "CONTAINER", "BACKEND", "HOST", "NODE", "INSTANCE", "CONSUMER", "PRODUCER", "FUNCTION", "ECS", "EKS", "FARGATE", "SYSTEM", "TARGETS", "RUNNER", "MONOLITH", "WORKLOAD", "ORIGIN", "WRITER"]),
    ("coins", ["MONEY", "COST", "BILL", "PAYMENT", "FEE", "FEES", "TAX", "BUDGET", "SAVINGS", "SPEND", "LOAN", "DEBT", "INCOME", "PRICE", "CASH", "FUND", "FUNDS"]),
    ("calendar", ["MONTH", "YEAR", "WEEK", "DAY", "TIME", "DEADLINE", "MILESTONE", "SCHEDULE", "TTL"]),
    ("cone", ["RISK", "RISKS", "PROBLEM", "FAIL", "FAILURE", "ERROR", "INCIDENT", "BLAST", "OUTAGE", "THREAT", "BUG"]),
    ("clipboard", ["TEST", "TESTS", "EVAL", "EVALS", "CHECK", "VERIFY", "DONE", "PASS", "RETEST", "SCORE", "GRADER"]),
    ("signpost", ["DECISION", "DECIDE", "OPTIONS", "CHOOSER", "CHOICE", "OPTION"]),
    ("target", ["GOAL", "GOALS", "TARGET", "OUTCOME", "IMPACT", "OBJECTIVE"]),
    ("paper", ["DOC", "FILE", "LOG", "LOGS", "REPORT", "ADR", "RFC", "SPEC", "NOTE", "NOTES", "SUMMARY", "PROMPT", "SCHEMA", "TEMPLATE", "RULES", "RULE",
               "CONTEXT", "PLAN", "ROADMAP", "SCOPE", "DESIGN", "REVIEW", "COMMENT", "ANSWER", "OUTPUT", "RESULT", "REQUIREMENTS", "GLOSSARY", "CLOUDTRAIL", "SUMMARY"]),
]

def kind_of(label):
    up = label.upper()
    tokens = set("".join(ch if ch.isalnum() or ch in "._-" else " " for ch in up).split())
    for k, words in RULES:
        if any(w in tokens or (len(w) >= 5 and w in up) for w in words): return k
    return "icon"

OBJ = dict(laptop=laptop, rack=rack, chip=chip, ram=ram, database=database, bucket=bucket, bin=lambda p, u, v, c: bin_(p, u, v),
           person=person, people=people, paper=paper, signpost=signpost, target=target, coins=coin_pile, calendar=calendar,
           clipboard=clipboard, cone=cone, envelope=lambda p, u, v, c: envelope(p, u, v, c), shield=shield, icon=icontile,
           conveyor=lambda p, u, v, c: (parcel(p, u - .06, v, YE, LIFT), parcel(p, u + .06, v + .02, PK, LIFT)))

def node(p, u, v, label, col, s=.19, name=None):
    """A pad with the right object for its label and the label underneath."""
    pad(p, u, v, s, col)
    k = kind_of(label)
    if k == "hub": hub(p, u, v, col, "", s*.78, 40)
    else: OBJ[k](p, u, v, col)
    x, y = p.at(u + s, v + s, 0)
    p.text(x, y + 13, name if name is not None else label, alpha(col, 1) if col != WH else WH, 9)

# lanes -------------------------------------------------------------------------------
def lane_static(p, pts, col, h=5):
    q = [p.at(u, v, h) for u, v in pts]
    for a, b in zip(q, q[1:]):
        p.line(a, b, alpha(col, .16), 6); p.line(a, b, alpha(col, .7), 1.6)
        L = math.dist(a, b); n = max(1, int(L/32)); ang = math.atan2(b[1]-a[1], b[0]-a[0])
        for i in range(n):
            f = (i + .5)/n; x = a[0] + (b[0]-a[0])*f; y = a[1] + (b[1]-a[1])*f
            p.c.new_path()
            for sd in (-1, 1):
                p.c.move_to(x + 4.5*math.cos(ang), y + 4.5*math.sin(ang)); p.c.line_to(x + 4.5*math.cos(ang + sd*2.5), y + 4.5*math.sin(ang + sd*2.5))
            p.c.set_source_rgba(*alpha(col, .95)); p.c.set_line_width(1.5); p.c.stroke()
    for m in q[1:-1]: p.oval(m[0], m[1], 3.2, 2, col)

def lane_point(p, pts, f, h=5):
    q = [p.at(u, v, h) for u, v in pts]; Ls = [math.dist(a, b) for a, b in zip(q, q[1:])]; T = sum(Ls)
    d = min(max(f, 0), 1)*T
    for (a, b), l in zip(zip(q, q[1:]), Ls):
        if d <= l: return (a[0] + (b[0]-a[0])*d/l, a[1] + (b[1]-a[1])*d/l)
        d -= l
    return q[-1]

def packet(p, pts, f, col, label=None, h=5):
    if f < 0 or f > 1: return
    for k in range(1, 5):
        x, y = lane_point(p, pts, f - k*.03, h); p.oval(x, y, 4.6 - k*.7, 2.8 - k*.4, alpha(col, .5 - k*.1))
    x, y = lane_point(p, pts, f, h)
    p.glow(x, y, 12, 7, col, 4); p.oval(x, y, 4.4, 2.8, mix(col, WH, .35))
    if label: p.tag(x, y - 14, label, col)

def halo(p, u, v, s, col):
    pts = [p.at(u-s, v-s, 5), p.at(u+s, v-s, 5), p.at(u+s, v+s, 5), p.at(u-s, v+s, 5)]
    p.poly(pts, alpha(col, .25))
    p.path(pts); p.c.set_source_rgba(*col); p.c.set_line_width(2.4); p.c.stroke()

def badge(p, x, y, glyph, col, r=11):
    p.glow(x, y, r*2, r*2, col, 5)
    p.oval(x, y, r, r, alpha(INK, .9)); p.c.set_source_rgba(*col); p.c.set_line_width(1.6); p.c.arc(x, y, r, 0, 2*math.pi); p.c.stroke()
    p.text(x, y + 4.5, glyph, col, 12)

def floor(p):
    c = p.c
    g = cairo.LinearGradient(0, 0, 0, p.H); g.add_color_stop_rgb(0, .05, .06, .14); g.add_color_stop_rgb(1, .02, .03, .08); c.set_source(g); c.paint()
    x, y = p.at(0, 0); p.glow(x, y, p.a*1.0, p.b*1.0, rgb(.3, .35, .8, .5), 6)
    for i in range(-6, 7):
        f = i/6*1.1
        p.line(p.at(f, -1.15), p.at(f, 1.15), rgb(1, 1, 1, .05), 1); p.line(p.at(-1.15, f), p.at(1.15, f), rgb(1, 1, 1, .05), 1)

GLYPH = dict(done="✓", tool="⚙", cut="✂", stop="✕", pause="Ⅱ", fork="⑂", plain="●")
OCOL = dict(done=GR, tool=CY, cut=OR, stop=RD, pause=YE, fork=PU, plain=PK)
def outcome_kind(label):
    u = label.upper()
    def has(ws): return any(w in u for w in ws)
    if has(["TOOL_USE", "TOOL", "RUN", "EXECUTE"]): return "tool"
    if has(["MAX_TOKENS", "TRUNCAT", "MISS", "TIMEOUT", "CUT", "STOP_SEQUENCE"]): return "cut"
    if has(["REFUSAL", "DENY", "DENIED", "BLOCK", "REJECT", "RETRIES OUT"]): return "stop"
    if has(["PAUSE", "WAIT", "HUMAN", "REVIEW", "FALLBACK"]): return "pause"
    if has(["FORK", "BRANCH"]): return "fork"
    if has(["END_TURN", "DONE", "HIT", "RESPONSE", "SUCCESS", "VALUE", "RESUME", "COMPLETE", "PASS"]): return "done"
    return "plain"
