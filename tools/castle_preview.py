"""Castle art preview: a pycairo mirror of Views/Game/IsoArt.swift. Run: python3 tools/castle_preview.py → castle_sheet.png.
Swift is the source of truth; sketch new castles here, then port them line by line."""
import math, cairo, sys

def rgb(r, g, b, a=1.0): return (r, g, b, a)
def blend(c, t, k): return (c[0] + (t[0]-c[0])*k, c[1] + (t[1]-c[1])*k, c[2] + (t[2]-c[2])*k, c[3])
def shade(c, k): return (max(0, min(1, c[0]*k)), max(0, min(1, c[1]*k)), max(0, min(1, c[2]*k)), c[3])

class M:  # material: top, left, right
    def __init__(s, top, left, right): s.top, s.left, s.right = top, left, right
def mat(c): return M(shade(c, 1.12), c, shade(c, 0.74))

STONE = mat(rgb(0.70, 0.70, 0.75))
SAND_STONE = mat(rgb(0.66, 0.45, 0.37))
PLASTER = mat(rgb(0.90, 0.88, 0.84))
MARBLE = mat(rgb(0.88, 0.88, 0.92))
GOLD = mat(rgb(0.98, 0.76, 0.22))
SLATE = mat(rgb(0.33, 0.37, 0.56))
ROOF_ORANGE = mat(rgb(0.93, 0.47, 0.20))
ROOF_RED = mat(rgb(0.70, 0.22, 0.20))
WOOD = mat(rgb(0.55, 0.36, 0.22))
GLASS = M(rgb(0.78, 0.97, 1.0, 0.9), rgb(0.30, 0.72, 0.95, 0.78), rgb(0.12, 0.42, 0.78, 0.85))
DARK = rgb(0.10, 0.08, 0.16)
LIT = rgb(1.0, 0.80, 0.40)
WATER = rgb(0.20, 0.62, 0.92)
WATER_D = rgb(0.10, 0.42, 0.75)

class Painter:
    def __init__(s, ctx, W, H):
        s.c, s.W, s.H = ctx, W, H
        s.cx = W/2; s.a = W*0.46; s.b = s.a*0.5; s.y0 = H*0.66; s.t = H*0.075; s.depth = H*0.17
        s.k = s.a/2
        s.tint = None
    # geometry
    def at(s, u, v, h=0.0): return (s.cx + (u - v)*s.a/2, s.y0 + (u + v)*s.b/2 - h)
    def hh(s, f): return s.H*f            # height in px from a fraction of H
    def rr(s, ru): return ru*s.k*1.414    # screen radius of an iso circle with uv radius ru
    def col(s, c):
        if s.tint is None: return c
        return blend(c, s.tint, 0.55)
    # raw drawing
    def _path(s, pts):
        s.c.new_path(); s.c.move_to(*pts[0])
        for p in pts[1:]: s.c.line_to(*p)
        s.c.close_path()
    def poly(s, pts, c, edge=True, raw=False):
        s._path(pts); s.c.set_source_rgba(*(c if raw else s.col(c)))
        if edge:
            s.c.fill_preserve(); s.c.set_source_rgba(0, 0, 0, 0.28); s.c.set_line_width(0.6); s.c.stroke()
        else: s.c.fill()
    def grad(s, pts, c1, p1, c2, p2, edge=True, raw=False):
        s._path(pts)
        g = cairo.LinearGradient(p1[0], p1[1], p2[0], p2[1])
        g.add_color_stop_rgba(0, *(c1 if raw else s.col(c1))); g.add_color_stop_rgba(1, *(c2 if raw else s.col(c2)))
        s.c.set_source(g)
        if edge:
            s.c.fill_preserve(); s.c.set_source_rgba(0, 0, 0, 0.28); s.c.set_line_width(0.6); s.c.stroke()
        else: s.c.fill()
    def line(s, p, q, c, w=1.0, raw=False):
        s.c.new_path(); s.c.move_to(*p); s.c.line_to(*q); s.c.set_source_rgba(*(c if raw else s.col(c))); s.c.set_line_width(w); s.c.stroke()
    def ell(s, cx, cy, rx, ry, a0, a1, n=18):
        return [(cx + rx*math.cos(a0 + (a1-a0)*i/n), cy + ry*math.sin(a0 + (a1-a0)*i/n)) for i in range(n+1)]
    def oval(s, cx, cy, rx, ry, c, raw=False): s.poly(s.ell(cx, cy, rx, ry, 0, 2*math.pi, 28), c, edge=False, raw=raw)

    # iso primitives -----------------------------------------------------------
    def box(s, u0, v0, u1, v1, h, m, lift=0.0, top=True):
        L0, F, R0 = s.at(u0, v1, lift), s.at(u1, v1, lift), s.at(u1, v0, lift)
        L1, F1, R1, B1 = s.at(u0, v1, lift+h), s.at(u1, v1, lift+h), s.at(u1, v0, lift+h), s.at(u0, v0, lift+h)
        s.poly([L0, F, F1, L1], m.left)
        s.poly([F, R0, R1, F1], m.right)
        if top: s.poly([B1, R1, F1, L1], m.top)
    def merlons_box(s, u0, v0, u1, v1, lift, m, n=4):
        w = 0.06
        for i in range(n):
            u = u0 + (u1-u0)*(i+0.5)/n
            s.box(u-w, v1-w*1.4, u+w, v1, s.hh(0.03), m, lift)
        for i in range(n):
            v = v0 + (v1-v0)*(i+0.5)/n
            s.box(u1-w*1.4, v-w, u1, v+w, s.hh(0.03), m, lift)
    def cyl(s, u, v, ru, h, m, lift=0.0, top=True):
        r = s.rr(ru); g = s.at(u, v, lift); x, y = g
        side = [(x - r, y - h)] + s.ell(x, y, r, r/2, math.pi, 0) + [(x + r, y - h)]
        s.grad(side, shade(m.left, 1.08), (x - r, y), m.right, (x + r, y))
        if top: s.poly(s.ell(x, y - h, r, r/2, 0, 2*math.pi, 28), m.top)
    def merlons_cyl(s, u, v, ru, lift, m, n=7):
        r = s.rr(ru); x, y = s.at(u, v, lift)
        for i in range(n):  # front half only, back to front
            th = math.pi*(i+0.5)/n
            px, py = x + r*0.92*math.cos(th), y + r*0.46*math.sin(th)
            w = r*0.16; hh = s.hh(0.028)
            s.poly([(px-w, py-hh), (px+w, py-hh), (px+w, py), (px-w, py)], m.left)
            s.poly([(px-w, py-hh-w*0.4), (px+w, py-hh-w*0.4), (px+w, py-hh), (px-w, py-hh)], m.top)
    def cone(s, u, v, ru, h, m, lift):
        r = s.rr(ru); x, y = s.at(u, v, lift)
        pts = [(x - r, y), (x, y - h), (x + r, y)] + s.ell(x, y, r, r/2, 0, math.pi)
        s.grad(pts, shade(m.left, 1.15), (x - r, y), m.right, (x + r, y))
        s.line((x, y - h), (x - r*0.15, y + r*0.48), rgb(1, 1, 1, 0.18), 1.2)
        return (x, y - h)
    def dome(s, u, v, ru, m, lift, onion=False):
        r = s.rr(ru); x, y = s.at(u, v, lift)
        if onion:
            top = (x, y - r*1.9)
            pts = [(x - r, y)]
            for i in range(1, 13):
                t = i/12; a = math.pi*t
                bulge = math.sin(a*0.9 + 0.25)
                pts.append((x - r*bulge*(1 - t*0.85), y - r*1.9*t))
            pts.append(top)
            right = [(2*x - px, py) for (px, py) in reversed(pts[1:-1])]
            pts += right + [(x + r, y)] + s.ell(x, y, r, r/2, 0, math.pi)
        else:
            pts = s.ell(x, y, r, r*0.95, math.pi, 2*math.pi) + s.ell(x, y, r, r/2, 0, math.pi)
            top = (x, y - r*0.95)
        s.grad(pts, shade(m.left, 1.2), (x - r, y - r), m.right, (x + r, y))
        return top
    def pyramid(s, u0, v0, u1, v1, h, m, lift):
        apex = s.at((u0+u1)/2, (v0+v1)/2, lift + h)
        L, F, R = s.at(u0, v1, lift), s.at(u1, v1, lift), s.at(u1, v0, lift)
        s.poly([L, F, apex], m.left); s.poly([F, R, apex], m.right)
        return apex
    def gable(s, u0, v0, u1, v1, h, m, lift, along_u=True):
        if along_u:  # ridge runs along u; front slope faces +v, gable end faces +u
            vm = (v0+v1)/2
            r0, r1 = s.at(u0, vm, lift+h), s.at(u1, vm, lift+h)
            s.poly([s.at(u0, v1, lift), s.at(u1, v1, lift), r1, r0], m.top)
            s.poly([s.at(u1, v1, lift), s.at(u1, v0, lift), r1], m.right)
        else:        # ridge along v; front slope faces +u, gable end faces +v
            um = (u0+u1)/2
            r0, r1 = s.at(um, v0, lift+h), s.at(um, v1, lift+h)
            s.poly([s.at(u1, v0, lift), s.at(u1, v1, lift), r1, r0], m.right)
            s.poly([s.at(u0, v1, lift), s.at(u1, v1, lift), r1], m.left)
    def win_left(s, u0, u1, v, lift, n, hgt=0.05):  # windows on a +v face
        c = LIT if s.tint is not None else DARK
        for i in range(n):
            u = u0 + (u1-u0)*(i+0.5)/n; w = (u1-u0)/n*0.22
            s.poly([s.at(u-w, v, lift), s.at(u+w, v, lift), s.at(u+w, v, lift+s.hh(hgt)), s.at(u-w, v, lift+s.hh(hgt))], c, edge=False, raw=True)
    def win_right(s, v0, v1, u, lift, n, hgt=0.05):
        c = LIT if s.tint is not None else DARK
        for i in range(n):
            v = v0 + (v1-v0)*(i+0.5)/n; w = (v1-v0)/n*0.22
            s.poly([s.at(u, v-w, lift), s.at(u, v+w, lift), s.at(u, v+w, lift+s.hh(hgt)), s.at(u, v-w, lift+s.hh(hgt))], c, edge=False, raw=True)
    def win_cyl(s, u, v, ru, lift, n=2, hgt=0.05):
        c = LIT if s.tint is not None else DARK
        r = s.rr(ru); x, y = s.at(u, v, lift)
        for i in range(n):
            th = math.pi*(0.3 + 0.4*(i+0.5)/n)
            px, py = x + r*math.cos(th), y + r*0.5*math.sin(th)
            w = r*0.12
            s.poly([(px-w, py), (px+w, py), (px+w, py - s.hh(hgt)), (px-w, py - s.hh(hgt))], c, edge=False, raw=True)
    def flag(s, top, h=None, big=False):
        h = h or s.hh(0.09)
        x, y = top
        s.line((x, y), (x, y - h), rgb(0.95, 0.95, 0.95), 1.2, raw=True)
        c = s.tint if s.tint is not None else rgb(0.92, 0.92, 0.95)
        L = s.W*(0.11 if big else 0.08)
        s.poly([(x, y - h), (x + L, y - h + L*0.28), (x, y - h + L*0.55)], c, raw=True)

    # nature --------------------------------------------------------------------
    def pine(s, u, v, sc=1.0, snow=False):
        x, y = s.at(u, v); w = s.W*0.045*sc; hgt = s.H*0.07*sc
        s.poly([(x - w*0.15, y), (x + w*0.15, y), (x + w*0.15, y - hgt*0.25), (x - w*0.15, y - hgt*0.25)], rgb(0.4, 0.26, 0.16), edge=False, raw=True)
        for i in range(3):
            by = y - hgt*0.2 - i*hgt*0.25; ww = w*(1 - i*0.22)
            dark, light = rgb(0.10, 0.40, 0.25), rgb(0.18, 0.55, 0.32)
            s.poly([(x - ww, by), (x, by - hgt*0.42), (x, by)], light, edge=False, raw=True)
            s.poly([(x, by), (x, by - hgt*0.42), (x + ww, by)], dark, edge=False, raw=True)
            if snow:
                s.poly([(x - ww*0.45, by - hgt*0.23), (x, by - hgt*0.42), (x + ww*0.45, by - hgt*0.23)], rgb(0.95, 0.97, 1), edge=False, raw=True)
    def tree(s, u, v, sc=1.0, c=rgb(0.22, 0.62, 0.30)):
        x, y = s.at(u, v); r = s.W*0.045*sc
        s.poly([(x - r*0.15, y), (x + r*0.15, y), (x + r*0.15, y - r*1.2), (x - r*0.15, y - r*1.2)], rgb(0.42, 0.28, 0.16), edge=False, raw=True)
        s.oval(x, y - r*1.6, r, r*0.95, shade(c, 0.8), raw=True)
        s.oval(x - r*0.25, y - r*1.8, r*0.62, r*0.55, c, raw=True)
    def palm(s, u, v, sc=1.0):
        x, y = s.at(u, v); hgt = s.H*0.12*sc
        top = (x + s.W*0.025*sc, y - hgt)
        s.c.new_path(); s.c.move_to(x, y); s.c.curve_to(x - s.W*0.02*sc, y - hgt*0.5, top[0], top[1] + hgt*0.2, *top)
        s.c.set_source_rgba(0.55, 0.38, 0.22, 1); s.c.set_line_width(s.W*0.014*sc); s.c.stroke()
        for i, ang in enumerate([-160, -120, -60, -20, 20, 160]):
            a = math.radians(ang); L = s.W*0.075*sc
            tip = (top[0] + L*math.cos(a), top[1] + L*math.sin(a)*0.6 + L*0.35)
            mid = (top[0] + L*0.5*math.cos(a), top[1] + L*0.5*math.sin(a)*0.6 - L*0.12)
            nx, ny = -math.sin(a)*L*0.13, math.cos(a)*L*0.13
            c = rgb(0.20, 0.62, 0.28) if i % 2 == 0 else rgb(0.12, 0.48, 0.22)
            s.poly([top, (mid[0] + nx, mid[1] + ny), tip, (mid[0] - nx, mid[1] - ny)], c, edge=False, raw=True)
    def rock(s, u, v, sc=1.0):
        x, y = s.at(u, v); w = s.W*0.025*sc
        s.poly([(x - w, y), (x - w*0.6, y - w*0.8), (x + w*0.4, y - w), (x + w, y - w*0.2), (x + w*0.6, y + w*0.2)], rgb(0.55, 0.55, 0.6), raw=True)
    def crystal(s, u, v, sc=1.0, c=rgb(0.70, 0.45, 1.0)):
        x, y = s.at(u, v); w = s.W*0.022*sc; hgt = s.H*0.09*sc
        s.poly([(x - w, y), (x - w, y - hgt*0.7), (x, y - hgt), (x, y)], shade(c, 1.15), raw=True)
        s.poly([(x, y), (x, y - hgt), (x + w, y - hgt*0.7), (x + w, y)], shade(c, 0.7), raw=True)
    def boat(s, u, v, sc=1.0, cross=False):
        x, y = s.at(u, v); w = s.W*0.07*sc
        s.poly([(x - w, y - w*0.25), (x + w, y - w*0.25), (x + w*0.7, y + w*0.15), (x - w*0.7, y + w*0.15)], rgb(0.50, 0.32, 0.18), raw=True)
        s.line((x, y - w*0.25), (x, y - w*1.5), rgb(0.35, 0.22, 0.12), 1.2, raw=True)
        sail = [(x - w*0.55, y - w*1.35), (x + w*0.55, y - w*1.35), (x + w*0.5, y - w*0.4), (x - w*0.5, y - w*0.4)]
        s.poly(sail, rgb(0.96, 0.94, 0.88), raw=True)
        if cross:
            s.line((x, y - w*1.3), (x, y - w*0.45), rgb(0.85, 0.15, 0.15), 1.6, raw=True)
            s.line((x - w*0.45, y - w*0.88), (x + w*0.45, y - w*0.88), rgb(0.85, 0.15, 0.15), 1.6, raw=True)
    def water(s, pts_uv):
        pts = [s.at(u, v) for u, v in pts_uv]
        s.grad(pts, WATER, s.at(-1, -1), WATER_D, s.at(1, 1), edge=False, raw=True)
        s.c.new_path(); s._path(pts); s.c.set_source_rgba(1, 1, 1, 0.55); s.c.set_line_width(1.2); s.c.stroke()
    def iso_circle(s, u, v, ru, n=28):
        return [(u + ru*math.cos(2*math.pi*i/n), v + ru*math.sin(2*math.pi*i/n)) for i in range(n)]

# island ----------------------------------------------------------------------------
OUTLINE = [(1, -0.62), (1, 0.62), (0.62, 1), (-0.62, 1), (-1, 0.62), (-1, -0.62), (-0.62, -1), (0.62, -1)]

class Biome:
    def __init__(s, top, soil, rock, rim=None, band=None, speck=None):
        s.top, s.soil, s.rock, s.rim, s.band, s.speck = top, soil, rock, rim, band, speck

GRASS = Biome(rgb(0.36, 0.70, 0.34), rgb(0.55, 0.38, 0.24), rgb(0.33, 0.25, 0.20), band=rgb(0.30, 0.62, 0.30), speck=rgb(0.28, 0.58, 0.28))
LUSH = Biome(rgb(0.40, 0.76, 0.38), rgb(0.55, 0.38, 0.24), rgb(0.33, 0.25, 0.20), band=rgb(0.34, 0.66, 0.32), speck=rgb(0.50, 0.82, 0.45))
BEACH = Biome(rgb(0.48, 0.72, 0.36), rgb(0.80, 0.66, 0.46), rgb(0.50, 0.42, 0.36), rim=rgb(0.95, 0.85, 0.62), band=rgb(0.95, 0.85, 0.62), speck=rgb(0.88, 0.78, 0.55))
DESERT = Biome(rgb(0.93, 0.80, 0.52), rgb(0.82, 0.60, 0.38), rgb(0.60, 0.42, 0.30), band=rgb(0.90, 0.75, 0.48), speck=rgb(0.85, 0.70, 0.45))
SNOW = Biome(rgb(0.92, 0.95, 1.0), rgb(0.48, 0.52, 0.62), rgb(0.32, 0.35, 0.45), band=rgb(0.95, 0.97, 1.0), speck=rgb(0.80, 0.86, 0.95))
CIRCUIT = Biome(rgb(0.15, 0.17, 0.27), rgb(0.32, 0.34, 0.44), rgb(0.16, 0.17, 0.25), band=rgb(0.22, 0.26, 0.42), speck=rgb(0.35, 0.55, 1.0))
ARCANE = Biome(rgb(0.24, 0.22, 0.40), rgb(0.30, 0.24, 0.42), rgb(0.18, 0.14, 0.28), band=rgb(0.34, 0.30, 0.56), speck=rgb(0.45, 0.85, 1.0))

def rnd(seed):
    x = seed
    while True:
        x = (x * 1103515245 + 12345) & 0x7fffffff
        yield x / 0x7fffffff

def island(p, bio):
    t = p.t
    P = [p.at(-0.62, 1), p.at(0.62, 1), p.at(1, 0.62), p.at(1, -0.62)]
    dn = lambda q, d: (q[0], q[1] + d)
    # hanging rock
    cx = p.cx; base = p.y0 + p.b
    rockpts = [dn(P[0], t), dn(P[1], t), dn(P[2], t), dn(P[3], t),
               (P[3][0] - p.a*0.12, P[3][1] + t + p.depth*0.35), (cx + p.a*0.30, base + t + p.depth*0.55),
               (cx + p.a*0.08, base + t + p.depth*1.0), (cx - p.a*0.10, base + t + p.depth*0.70),
               (cx - p.a*0.32, base + t + p.depth*0.80), (P[0][0] + p.a*0.12, P[0][1] + t + p.depth*0.35)]
    p.poly(rockpts, bio.rock, raw=True)
    p.poly([dn(P[1], t), dn(P[2], t), dn(P[3], t), (P[3][0] - p.a*0.12, P[3][1] + t + p.depth*0.35),
            (cx + p.a*0.30, base + t + p.depth*0.55), (cx + p.a*0.08, base + t + p.depth*1.0)], shade(bio.rock, 0.75), edge=False, raw=True)
    # little floating rocks
    for (ox, oy, sc) in ((-0.62, 0.55, 1), (0.66, 0.45, 0.8)):
        x, y = cx + p.a*ox, base + t + p.depth*oy; w = p.W*0.022*sc
        p.poly([(x - w, y), (x, y - w*0.6), (x + w, y), (x, y + w*1.3)], bio.rock, raw=True)
    # sides
    p.poly([P[0], P[1], dn(P[1], t), dn(P[0], t)], bio.soil, raw=True)
    p.poly([P[1], P[2], dn(P[2], t), dn(P[1], t)], shade(bio.soil, 0.88), raw=True)
    p.poly([P[2], P[3], dn(P[3], t), dn(P[2], t)], shade(bio.soil, 0.72), raw=True)
    band = t*0.28
    p.poly([P[0], P[1], P[2], P[3], dn(P[3], band), dn(P[2], band), dn(P[1], band), dn(P[0], band)], bio.band, edge=False, raw=True)
    # top
    top = [p.at(u, v) for u, v in OUTLINE]
    p.poly(top, bio.rim or bio.top, raw=True)
    if bio.rim:
        p.poly([p.at(u*0.80, v*0.80) for u, v in OUTLINE], bio.top, edge=False, raw=True)
    r = rnd(7)
    for _ in range(26):
        u, v = next(r)*1.7 - 0.85, next(r)*1.7 - 0.85
        x, y = p.at(u, v); w = p.W*0.012
        p.poly([(x - w, y), (x, y - w*0.5), (x + w, y), (x, y + w*0.5)], bio.speck, edge=False, raw=True)
    return top

# styles ------------------------------------------------------------------------------
def fortress(p, pass_):
    if pass_ == 'ground':
        p.poly([p.at(0.62, 0.95), p.at(0.38, 0.95), p.at(0.38, 0.55), p.at(0.62, 0.55)], rgb(0.72, 0.58, 0.40), edge=False, raw=True)
        p.pine(-0.85, -0.2); p.pine(-0.2, -0.88); p.pine(-0.88, 0.25, 0.8)
        return
    if pass_ == 'front':
        p.tree(0.88, 0.2); p.tree(0.15, 0.88, 0.9); p.rock(-0.4, 0.88)
        return
    S, R = SAND_STONE, SLATE
    T = 0.62; rT = 0.2
    def round_tower(u, v):
        p.cyl(u, v, rT, p.hh(0.2), S)
        p.win_cyl(u, v, rT, p.hh(0.1), 2)
        tip = p.cone(u, v, rT*1.25, p.hh(0.15), R, p.hh(0.2))
        return tip
    tip = round_tower(-T, -T); p.flag(tip)
    p.box(-T, -T - 0.06, T, -T + 0.06, p.hh(0.12), S); p.box(-T - 0.06, -T, -T + 0.06, T, p.hh(0.12), S)
    round_tower(-T, T); round_tower(T, -T)
    # keep
    p.box(-0.3, -0.3, 0.26, 0.24, p.hh(0.32), S)
    p.win_left(-0.3, 0.26, 0.24, p.hh(0.18), 3); p.win_right(-0.3, 0.24, 0.26, p.hh(0.18), 3)
    p.merlons_box(-0.3, -0.3, 0.26, 0.24, p.hh(0.32), S)
    for (u, v) in ((-0.3, -0.3), (0.26, -0.3), (-0.3, 0.24), (0.26, 0.24)):
        p.cyl(u, v, 0.07, p.hh(0.06), S, p.hh(0.32))
        p.cone(u, v, 0.09, p.hh(0.08), R, p.hh(0.38))
    p.flag(p.at(-0.02, -0.03, p.hh(0.32)), p.hh(0.13), big=True)
    # front walls + gate
    p.box(-T, T - 0.06, T, T + 0.06, p.hh(0.11), S); p.merlons_box(-T, T - 0.06, T, T + 0.06, p.hh(0.11), S, 5)
    p.box(T - 0.06, -T, T + 0.06, T, p.hh(0.11), S); p.merlons_box(T - 0.06, -T, T + 0.06, T, p.hh(0.11), S, 5)
    g = 0.12
    p.poly([p.at(-g, T + 0.06), p.at(g, T + 0.06), p.at(g, T + 0.06, p.hh(0.07)), p.at(0, T + 0.06, p.hh(0.09)), p.at(-g, T + 0.06, p.hh(0.07))], DARK, raw=True)
    round_tower(T, T)

def royal(p, pass_):
    if pass_ == 'ground':
        lag = [(u, v) for (u, v) in p.iso_circle(-0.3, 0.62, 0.36)]
        p.water(lag)
        for (u, v) in ((-0.62, 0.42), (0.02, 0.46), (0.05, 0.75), (-0.55, 0.78)): p.rock(u, v, 1.1)
        p.palm(-0.82, -0.35)
        return
    if pass_ == 'front':
        p.boat(-0.3, 0.68, 0.7)
        p.palm(0.78, 0.5, 1.05); p.palm(-0.75, 0.2, 0.9)
        p.box(0.35, 0.72, 0.62, 0.95, p.hh(0.012), WOOD)
        return
    W_ = PLASTER
    # house with orange gable roof
    p.box(-0.62, -0.62, -0.08, -0.12, p.hh(0.22), W_, top=False)
    p.win_left(-0.62, -0.08, -0.12, p.hh(0.1), 2, 0.06); p.win_right(-0.62, -0.12, -0.08, p.hh(0.1), 2, 0.06)
    p.gable(-0.66, -0.66, -0.04, -0.08, p.hh(0.1), ROOF_ORANGE, p.hh(0.22))
    p.cyl(-0.5, -0.45, 0.08, p.hh(0.14), MARBLE, p.hh(0.27))
    p.flag(p.at(-0.5, -0.45, p.hh(0.41)))
    # big round tower on a crenellated drum
    u, v = 0.22, -0.12
    p.cyl(u, v, 0.48, p.hh(0.13), STONE)
    p.merlons_cyl(u, v, 0.48, p.hh(0.13), STONE, 9)
    p.cyl(u, v, 0.32, p.hh(0.22), PLASTER, p.hh(0.13))
    p.win_cyl(u, v, 0.32, p.hh(0.22), 2, 0.06)
    p.poly([p.at(u - 0.1, v + 0.47), p.at(u + 0.1, v + 0.47), p.at(u + 0.1, v + 0.47, p.hh(0.07)), p.at(u, v + 0.47, p.hh(0.09)), p.at(u - 0.1, v + 0.47, p.hh(0.07))], WOOD.left)
    tip = p.cone(u, v, 0.42, p.hh(0.2), ROOF_ORANGE, p.hh(0.35))
    p.flag(tip, big=True)

def crystal(p, pass_):
    if pass_ == 'ground':
        for (u, v) in ((-0.55, -0.55), (0.55, 0.55), (-0.55, 0.55), (0.55, -0.55)):
            p.line(p.at(u*0.4, v*0.4), p.at(u, v), rgb(0.45, 0.9, 1.0, 0.9), 1.4, raw=True)
        p.crystal(-0.8, -0.3); p.crystal(-0.2, -0.85, 0.8, rgb(0.45, 0.85, 1))
        return
    if pass_ == 'front':
        p.crystal(0.82, 0.25, 1.1, rgb(0.45, 0.85, 1)); p.crystal(0.2, 0.85, 0.9); p.crystal(-0.6, 0.75, 0.7, rgb(1, 0.5, 0.8))
        return
    G = GLASS
    def glass_box(u0, v0, u1, v1, h, lift):
        p.box(u0, v0, u1, v1, h, G, lift)
        p.line(p.at(u1, v1, lift), p.at(u1, v1, lift + h), rgb(1, 1, 1, 0.9), 1.2, raw=True)
        a0, a1 = p.at(u0 + (u1-u0)*0.2, v1, lift), p.at(u0 + (u1-u0)*0.45, v1, lift + h)
        p.line(a0, a1, rgb(1, 1, 1, 0.35), 2.5, raw=True)
    # obelisks
    glass_box(0.5, -0.72, 0.68, -0.54, p.hh(0.2), 0); p.pyramid(0.5, -0.72, 0.68, -0.54, p.hh(0.06), G, p.hh(0.2))
    glass_box(-0.72, 0.5, -0.54, 0.68, p.hh(0.16), 0); p.pyramid(-0.72, 0.5, -0.54, 0.68, p.hh(0.05), G, p.hh(0.16))
    # spire
    glass_box(-0.42, -0.42, 0.42, 0.42, p.hh(0.12), 0)
    p.win_left(-0.42, 0.42, 0.42, p.hh(0.03), 4, 0.05)
    glass_box(-0.28, -0.28, 0.28, 0.28, p.hh(0.15), p.hh(0.12))
    glass_box(-0.16, -0.16, 0.16, 0.16, p.hh(0.15), p.hh(0.27))
    apex = p.pyramid(-0.16, -0.16, 0.16, 0.16, p.hh(0.12), G, p.hh(0.42))
    x, y = apex
    glow = p.tint or rgb(0.5, 0.95, 1)
    for k, a in ((2.2, 0.15), (1.5, 0.3), (1.0, 1.0)):
        p.oval(x, y - 4, 4*k, 4*k, (glow[0], glow[1], glow[2], a), raw=True)

def palace(p, pass_):
    if pass_ == 'ground':
        p.water([(0.05, 0.55), (0.6, 0.55), (0.6, 0.85), (0.05, 0.85)])
        p.tree(-0.85, -0.3, 0.8); p.tree(-0.3, -0.85, 0.8)
        return
    if pass_ == 'front':
        for u in (-0.55, -0.25): p.box(u, 0.62, u + 0.2, 0.75, p.hh(0.03), mat(rgb(0.20, 0.55, 0.28)))
        for v in (0.1, 0.3): p.box(0.68, v, 0.8, v + 0.18, p.hh(0.03), mat(rgb(0.20, 0.55, 0.28)))
        p.tree(0.85, 0.65, 0.7, rgb(0.95, 0.55, 0.75))
        return
    W_ = PLASTER
    p.cyl(0.58, -0.58, 0.07, p.hh(0.34), W_); tip = p.dome(0.58, -0.58, 0.1, GOLD, p.hh(0.34), onion=True); p.line(tip, (tip[0], tip[1] - 6), GOLD.left, 1.2)
    p.box(-0.5, -0.48, 0.45, 0.3, p.hh(0.15), W_)
    p.box(-0.52, -0.5, 0.47, 0.32, p.hh(0.02), GOLD, p.hh(0.15))
    for i in range(5):
        u = -0.5 + 0.95*(i+0.5)/5; w = 0.05
        p.poly([p.at(u-w, 0.3, p.hh(0.03)), p.at(u+w, 0.3, p.hh(0.03)), p.at(u+w, 0.3, p.hh(0.09)), p.at(u, 0.3, p.hh(0.115)), p.at(u-w, 0.3, p.hh(0.09))], LIT if p.tint else DARK, edge=False, raw=True)
    p.win_right(-0.48, 0.3, 0.45, p.hh(0.05), 3, 0.06)
    p.cyl(-0.03, -0.1, 0.24, p.hh(0.07), W_, p.hh(0.17))
    tip = p.dome(-0.03, -0.1, 0.27, GOLD, p.hh(0.24), onion=True)
    p.flag(tip, big=True)
    p.cyl(-0.62, 0.42, 0.07, p.hh(0.3), W_); tip = p.dome(-0.62, 0.42, 0.1, GOLD, p.hh(0.3), onion=True); p.line(tip, (tip[0], tip[1] - 6), GOLD.left, 1.2)

def treasury(p, pass_):
    if pass_ == 'ground':
        p.palm(-0.85, -0.25, 0.9); p.palm(-0.2, -0.88, 0.8)
        return
    if pass_ == 'front':
        for (u, v, n) in ((0.62, 0.62, 3), (0.78, 0.42, 2), (0.45, 0.8, 2)):
            for i in range(n): p.cyl(u, v, 0.07, p.hh(0.012), GOLD, p.hh(0.012)*i)
        p.palm(0.85, -0.2, 1.0); p.palm(-0.55, 0.8, 0.85)
        return
    Mm = MARBLE
    p.box(-0.62, -0.58, 0.52, 0.5, p.hh(0.035), Mm)
    p.box(-0.52, -0.48, 0.44, 0.4, p.hh(0.035), Mm, p.hh(0.035))
    p.box(-0.42, -0.4, 0.3, 0.12, p.hh(0.2), Mm, p.hh(0.07))
    p.poly([p.at(-0.14, 0.12, p.hh(0.07)), p.at(0.02, 0.12, p.hh(0.07)), p.at(0.02, 0.12, p.hh(0.2)), p.at(-0.14, 0.12, p.hh(0.2))], DARK if not p.tint else LIT, raw=True)
    for i in range(5):
        u = -0.42 + 0.72*i/4
        p.cyl(u, 0.3, 0.045, p.hh(0.2), Mm, p.hh(0.07))
    for i in range(1, 4):
        v = -0.4 + 0.7*i/4
        p.cyl(0.3 + 0.0, v, 0.045, p.hh(0.2), Mm, p.hh(0.07))
    p.cyl(0.3, 0.3, 0.045, p.hh(0.2), Mm, p.hh(0.07))
    p.box(-0.48, -0.46, 0.36, 0.36, p.hh(0.035), GOLD, p.hh(0.27))
    p.gable(-0.48, -0.46, 0.36, 0.36, p.hh(0.1), GOLD, p.hh(0.305), along_u=False)
    x, y = p.at(-0.06, 0.36, p.hh(0.33))
    p.oval(x, y, 4, 3, rgb(1, 1, 1, 0.8), raw=True)
    p.flag(p.at(-0.06, -0.05, p.hh(0.405)))

def observatory(p, pass_):
    if pass_ == 'ground':
        p.pine(-0.85, -0.45, 1.0, True); p.pine(-0.45, -0.85, 0.9, True); p.pine(-0.88, 0.05, 0.8, True)
        return
    if pass_ == 'front':
        p.pine(0.65, 0.6, 1.0, True); p.pine(-0.3, 0.85, 0.85, True); p.pine(0.88, -0.25, 0.8, True)
        return
    S = STONE
    p.box(-0.68, -0.25, -0.12, 0.42, p.hh(0.12), S)
    p.win_left(-0.68, -0.12, 0.42, p.hh(0.05), 3)
    p.merlons_box(-0.68, -0.25, -0.12, 0.42, p.hh(0.12), S, 3)
    u, v = 0.18, -0.2
    p.cyl(u, v, 0.32, p.hh(0.3), S)
    p.win_cyl(u, v, 0.32, p.hh(0.08), 2); p.win_cyl(u, v, 0.32, p.hh(0.18), 2)
    p.cyl(u, v, 0.35, p.hh(0.02), S, p.hh(0.3))
    top = p.dome(u, v, 0.32, mat(rgb(0.90, 0.93, 0.98)), p.hh(0.32))
    x, y = p.at(u, v, p.hh(0.32))
    r = p.rr(0.32)
    p.poly([(x - r*0.12, y + r*0.2), (x - r*0.12, top[1] + 1), (x + r*0.12, top[1] + 1), (x + r*0.12, y + r*0.2)], DARK, edge=False, raw=True)
    p.c.save(); p.c.translate(x, y - r*0.55); p.c.rotate(math.radians(-35))
    p.poly([(-r*0.1, -r*0.12), (r*1.05, -r*0.09), (r*1.05, r*0.09), (-r*0.1, r*0.12)], rgb(0.72, 0.62, 0.40))
    p.c.restore()
    p.line(p.at(-0.4, 0.1, p.hh(0.15)), p.at(-0.4, 0.1, p.hh(0.27)), rgb(0.6, 0.6, 0.65), 1.2)
    p.flag(p.at(-0.4, 0.1, p.hh(0.15)))

def harbor(p, pass_):
    if pass_ == 'ground':
        p.water([(0.05, 0.25), (1, 0.25), (1, 0.62), (0.62, 1), (0.05, 1)])
        p.box(-0.02, 0.18, 0.05, 1.0, p.hh(0.02), STONE)
        p.box(0.05, 0.18, 1.0, 0.25, p.hh(0.02), STONE)
        return
    if pass_ == 'front':
        p.box(0.25, 0.25, 0.37, 0.75, p.hh(0.012), WOOD)
        p.boat(0.62, 0.55, 0.9, cross=True); p.boat(0.28, 0.85, 0.6)
        p.tree(-0.6, 0.75, 0.8); p.tree(-0.85, 0.35, 0.7)
        return
    S = STONE; R = SLATE
    a0, a1 = -0.82, 0.02
    def sq_tower(u, v):
        p.box(u - 0.1, v - 0.1, u + 0.1, v + 0.1, p.hh(0.2), S)
        p.win_left(u - 0.1, u + 0.1, v + 0.1, p.hh(0.12), 1)
        return p.pyramid(u - 0.13, v - 0.13, u + 0.13, v + 0.13, p.hh(0.1), R, p.hh(0.2))
    sq_tower(a0, a0)
    p.box(a0, a0 - 0.04, a1, a0 + 0.04, p.hh(0.1), S); p.box(a0 - 0.04, a0, a0 + 0.04, a1, p.hh(0.1), S)
    sq_tower(a0, a1); sq_tower(a1, a0)
    p.box(-0.55, -0.55, -0.22, -0.22, p.hh(0.3), S)
    p.win_left(-0.55, -0.22, -0.22, p.hh(0.18), 2); p.win_right(-0.55, -0.22, -0.22, p.hh(0.18), 2)
    tip = p.pyramid(-0.58, -0.58, -0.19, -0.19, p.hh(0.15), R, p.hh(0.3)); p.flag(tip, big=True)
    p.box(-0.15, -0.2, -0.02, -0.05, p.hh(0.08), PLASTER, top=False); p.gable(-0.17, -0.22, 0.0, -0.03, p.hh(0.05), R, p.hh(0.08))
    p.box(a0, a1 - 0.04, a1, a1 + 0.04, p.hh(0.1), S); p.box(a1 - 0.04, a0, a1 + 0.04, a1, p.hh(0.1), S)
    p.merlons_box(a0, a1 - 0.04, a1, a1 + 0.04, p.hh(0.1), S, 4); p.merlons_box(a1 - 0.04, a0, a1 + 0.04, a1, p.hh(0.1), S, 4)
    sq_tower(a1, a1)
    # houses by the quay
    p.box(-0.45, 0.35, -0.15, 0.6, p.hh(0.08), PLASTER, top=False); p.win_left(-0.45, -0.15, 0.6, p.hh(0.03), 2, 0.035)
    p.gable(-0.48, 0.32, -0.12, 0.63, p.hh(0.06), ROOF_RED, p.hh(0.08))

def citadel(p, pass_):
    if pass_ == 'ground':
        p.tree(-0.85, -0.45); p.tree(-0.4, -0.85, 0.9); p.tree(0.3, -0.85, 0.8)
        p.poly([p.at(0.62, 0.0), p.at(1.0, 0.0), p.at(1.0, -0.12), p.at(0.62, -0.12)], rgb(0.72, 0.62, 0.48), edge=False, raw=True)
        return
    if pass_ == 'front':
        p.tree(-0.7, 0.62); p.tree(0.15, 0.78, 0.9); p.tree(0.8, 0.55, 0.85)
        return
    S = STONE; R = SLATE
    p.cyl(-0.6, -0.05, 0.17, p.hh(0.15), S); p.cone(-0.6, -0.05, 0.19, p.hh(0.1), R, p.hh(0.15))
    p.box(-0.58, -0.25, 0.32, 0.15, p.hh(0.18), S, top=False)
    for i in range(4):
        u = -0.5 + 0.75*(i+0.5)/4
        p.poly([p.at(u - 0.04, 0.15, p.hh(0.06)), p.at(u + 0.04, 0.15, p.hh(0.06)), p.at(u + 0.04, 0.15, p.hh(0.13)), p.at(u, 0.15, p.hh(0.15)), p.at(u - 0.04, 0.15, p.hh(0.13))], LIT if p.tint else DARK, edge=False, raw=True)
    p.gable(-0.6, -0.27, 0.34, 0.17, p.hh(0.1), R, p.hh(0.18))
    p.box(0.3, -0.25, 0.62, 0.15, p.hh(0.36), S)
    x, y = p.at(0.46, 0.15, p.hh(0.24))
    p.oval(x, y, p.W*0.03, p.W*0.035, LIT if p.tint else rgb(0.3, 0.35, 0.6), raw=True)
    p.win_right(-0.25, 0.15, 0.62, p.hh(0.12), 2, 0.07)
    p.merlons_box(0.3, -0.25, 0.62, 0.15, p.hh(0.36), S, 3)
    tip = p.pyramid(0.33, -0.22, 0.59, 0.12, p.hh(0.22), R, p.hh(0.36))
    p.line(tip, (tip[0], tip[1] - p.hh(0.05)), rgb(0.95, 0.85, 0.4), 1.5)
    p.line((tip[0] - 3, tip[1] - p.hh(0.035)), (tip[0] + 3, tip[1] - p.hh(0.035)), rgb(0.95, 0.85, 0.4), 1.5)
    p.flag(p.at(-0.15, -0.05, p.hh(0.28)))


METAL = mat(rgb(0.30, 0.32, 0.42))
METAL_LIGHT = mat(rgb(0.55, 0.58, 0.68))
SOLAR = M(rgb(0.15, 0.25, 0.55), rgb(0.12, 0.18, 0.40), rgb(0.08, 0.12, 0.30))

def nexus(p, pass_):
    blue = rgb(0.35, 0.55, 1.0)
    if pass_ == 'ground':
        for (a, b) in (((-0.85, 0.2), (-0.4, 0.2)), ((-0.4, 0.2), (-0.4, 0.6)), ((0.2, -0.85), (0.2, -0.45)), ((0.5, 0.3), (0.85, 0.3)), ((0.5, 0.3), (0.5, 0.75))):
            p.line(p.at(*a), p.at(*b), blue, 1.4, raw=True)
            for q in (a, b):
                x, y = p.at(*q); p.oval(x, y, 2.2, 1.2, rgb(0.6, 0.8, 1.0), raw=True)
        for (u, v) in ((-0.75, -0.55), (-0.55, -0.75)):   # solar panels
            p.box(u - 0.1, v - 0.07, u + 0.1, v + 0.07, p.hh(0.02), SOLAR, p.hh(0.03))
            p.line(p.at(u, v - 0.07, p.hh(0.05)), p.at(u, v + 0.07, p.hh(0.05)), rgb(0.6, 0.7, 0.9, 0.7), 0.8, raw=True)
        return
    if pass_ == 'front':
        for (u, v, h) in ((0.75, 0.55, 0.30), (-0.2, 0.85, 0.26)):     # drones
            x, y = p.at(u, v, p.hh(h))
            p.oval(x, y + p.hh(h) * 0.9, 5, 2, rgb(0, 0, 0, 0.25), raw=True)
            p.box(u - 0.04, v - 0.04, u + 0.04, v + 0.04, 3, METAL_LIGHT, p.hh(h))
            for dx in (-7, 7):
                p.oval(x + dx, y - 4, 5, 1.6, rgb(0.6, 0.8, 1.0, 0.7), raw=True)
            p.oval(x, y - 1, 1.6, 1.6, rgb(1, 0.3, 0.3), raw=True)
        for (u, v) in ((0.85, -0.1), (-0.85, 0.55)):                    # data pylons
            p.box(u - 0.03, v - 0.03, u + 0.03, v + 0.03, p.hh(0.08), METAL, 0)
            x, y = p.at(u, v, p.hh(0.08)); p.oval(x, y - 2, 3, 3, blue, raw=True)
        return
    # side server blocks
    for (u, v) in ((-0.55, 0.1), (0.15, -0.6)):
        p.box(u - 0.14, v - 0.14, u + 0.14, v + 0.14, p.hh(0.12), METAL)
        for i in range(3):
            h = p.hh(0.03 + i * 0.03)
            p.line(p.at(u - 0.11, v + 0.14, h), p.at(u + 0.11, v + 0.14, h), p.tint or blue, 1.2, raw=True)
    # central tower: three stacked tiers
    tiers = ((0.24, 0.0, 0.14), (0.18, 0.14, 0.14), (0.12, 0.28, 0.12))
    for (w, l, h) in tiers:
        p.box(-w, -w, w, w, p.hh(h), METAL, p.hh(l))
        for f in (0.35, 0.7):
            hh_ = p.hh(l + h * f)
            p.line(p.at(-w, w, hh_), p.at(w, w, hh_), (p.tint or blue), 1.3, raw=True)
            p.line(p.at(w, w, hh_), p.at(w, -w, hh_), shade(p.tint or blue, 0.7), 1.3, raw=True)
    # holographic ring
    x, y = p.at(0, 0, p.hh(0.22)); r = p.rr(0.36)
    arc = p.ell(x, y, r, r / 2, 0, 2 * math.pi, 40)
    p.c.new_path(); p.c.move_to(*arc[0])
    for q in arc[1:]: p.c.line_to(*q)
    p.c.set_source_rgba(*(p.tint or blue)[:3], 0.8); p.c.set_line_width(1.6); p.c.stroke()
    # mast, dish, beacon
    top = p.at(0, 0, p.hh(0.40))
    p.line(top, (top[0], top[1] - p.hh(0.12)), rgb(0.8, 0.82, 0.9), 2, raw=True)
    dx, dy = top[0] + 10, top[1] - p.hh(0.05)
    p.poly(p.ell(dx, dy, 7, 4, 0, 2 * math.pi, 20), METAL_LIGHT.left)
    p.line((dx, dy), (dx + 6, dy - 5), rgb(0.8, 0.82, 0.9), 1.2, raw=True)
    bx, by = top[0], top[1] - p.hh(0.12)
    for k, a in ((3, 0.15), (2, 0.35), (1, 1.0)):
        p.oval(bx, by, 3 * k, 3 * k, (*(p.tint or rgb(1, 0.3, 0.3))[:3], a), raw=True)
    p.flag((top[0], top[1] - p.hh(0.06)))

def mint(p, pass_):
    gold = rgb(0.98, 0.78, 0.24)
    if pass_ == 'ground':
        p.poly([p.at(0.55, 0.95), p.at(0.35, 0.95), p.at(0.35, 0.55), p.at(0.55, 0.55)], rgb(0.78, 0.70, 0.52), edge=False, raw=True)
        p.tree(-0.85, -0.3, 0.9); p.tree(-0.35, -0.85, 0.8)
        return
    if pass_ == 'front':
        # money tree: trunk + canopy with gold coins
        x, y = p.at(0.8, 0.35)
        p.tree(0.8, 0.35, 1.1, rgb(0.25, 0.62, 0.32))
        for dx, dy in ((-5, -26), (4, -30), (7, -22), (-2, -20)):
            p.oval(x + dx, y + dy, 2.4, 2.4, gold, raw=True)
        for (u, v, n) in ((-0.62, 0.72, 4), (-0.45, 0.85, 3), (0.15, 0.85, 2)):   # coin stacks
            for i in range(n): p.cyl(u, v, 0.06, p.hh(0.012), GOLD, p.hh(0.012) * i)
        return
    S = MARBLE
    # back counting tower with a gold cone
    p.cyl(0.5, -0.55, 0.16, p.hh(0.30), S)
    p.win_cyl(0.5, -0.55, 0.16, p.hh(0.18), 2)
    tip = p.cone(0.5, -0.55, 0.2, p.hh(0.12), GOLD, p.hh(0.30)); p.flag(tip)
    # main vault hall
    p.box(-0.55, -0.45, 0.35, 0.35, p.hh(0.06), S)                          # plinth
    p.box(-0.45, -0.35, 0.25, 0.25, p.hh(0.18), S, p.hh(0.06))              # hall
    p.win_right(-0.35, 0.25, 0.25, p.hh(0.12), 3)
    # big round vault door on the front-left face
    cx, cy = p.at(-0.1, 0.25, p.hh(0.15)); r = p.W * 0.055
    p.c.save(); p.c.translate(cx, cy); p.c.scale(0.75, 1.0)
    for rr, col in ((r, shade(gold, 0.7)), (r * 0.82, gold), (r * 0.55, shade(gold, 0.85))):
        p.c.new_path(); p.c.arc(0, 0, rr, 0, 2 * math.pi); p.c.set_source_rgba(*(p.col(col))); p.c.fill()
    for k in range(6):   # spokes of the wheel
        a = k * math.pi / 3
        p.c.new_path(); p.c.move_to(0, 0); p.c.line_to(r * 0.5 * math.cos(a), r * 0.5 * math.sin(a))
        p.c.set_source_rgba(*(p.col(shade(gold, 0.5)))); p.c.set_line_width(1.2); p.c.stroke()
    p.c.restore()
    # gold dome on a drum
    p.cyl(-0.1, -0.05, 0.2, p.hh(0.05), S, p.hh(0.24))
    top = p.dome(-0.1, -0.05, 0.22, GOLD, p.hh(0.29))
    p.flag(top, big=True)
    # columns at the front corners
    for (u, v) in ((-0.45, 0.25), (0.25, 0.25), (0.25, -0.35)):
        p.cyl(u, v, 0.04, p.hh(0.18), S, p.hh(0.06))

STYLES = dict(mint=(mint, LUSH), nexus=(nexus, CIRCUIT), fortress=(fortress, GRASS), royal=(royal, BEACH), crystal=(crystal, ARCANE), palace=(palace, LUSH),
              treasury=(treasury, DESERT), observatory=(observatory, SNOW), harbor=(harbor, GRASS), citadel=(citadel, LUSH))

def render(style, progress, captured, color, W=200, out=None):
    H = W*1.15
    surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, int(W), int(H)); ctx = cairo.Context(surf)
    p = Painter(ctx, W, H)
    draw, bio = STYLES[style]
    # ground shadow
    p.oval(p.cx, H - 6, p.a*0.55, 3.5, rgb(0, 0, 0, 0.3), raw=True)
    top = island(p, bio)
    if captured:
        ctx.save(); p._path(top); ctx.set_source_rgba(color[0], color[1], color[2], 0.9); ctx.set_line_width(3); ctx.stroke(); ctx.restore()
    draw(p, 'ground')
    draw(p, 'castle')
    fill = 1.0 if captured else progress
    if fill > 0.01:
        top_y, bot_y = H*0.02, p.y0 + p.b
        y = bot_y - (bot_y - top_y)*fill
        ctx.save(); ctx.rectangle(0, y, W, H); ctx.clip()
        p.tint = color; draw(p, 'castle'); p.tint = None
        ctx.restore()
    draw(p, 'front')
    surf.write_to_png(out)

if __name__ == '__main__':
    from PIL import Image
    cols = dict(crystal=(1, 0.27, 0.68, 1), fortress=(1, 0.58, 0.18, 1), observatory=(0.18, 0.93, 1, 1), palace=(0.32, 1, 0.52, 1),
                treasury=(1, 0.82, 0.18, 1), harbor=(0.63, 0.42, 1, 1), citadel=(1, 0.3, 0.33, 1), royal=(1, 0.82, 0.18, 1))
    tiles = []
    for st in STYLES:
        row = []
        for (pr, cap) in ((0, False), (0.5, False), (1, True)):
            fn = f'/tmp/iso_{st}_{pr}.png'; render(st, pr, cap, cols[st], out=fn); row.append(Image.open(fn))
        tiles.append(row)
    W, H = tiles[0][0].size
    sheet = Image.new('RGBA', (W*3, H*len(tiles)), (20, 14, 50, 255))
    for i, row in enumerate(tiles):
        for j, im in enumerate(row): sheet.alpha_composite(im, (j*W, i*H))
    sheet.save('castle_sheet.png')
