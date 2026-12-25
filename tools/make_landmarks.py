"""Sculpts the places on the map: every hero's home, the two sides' gates and lamp walls, and what stands around the boss pits.
They face +X and are sculpted at hand size; size scales the finished mesh. view/landmarks.gd loads and places them.
uv run --with numpy --with scipy --with scikit-image --with fast-simplification python tools/make_landmarks.py [key ...]"""
import os, sys, json, struct
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from concurrent.futures import ProcessPoolExecutor
from sculpt_lib import *
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "art", "landmarks")
CREAM = (1.0, .86, .60)      # light nobody owns
GOLD, VIOLET = (1.0, .62, .20), (.56, .36, 1.0)

def around(n, a0=0.0, arc=2 * np.pi): return [(np.cos(a0 + arc * i / n), np.sin(a0 + arc * i / n)) for i in range(n)]
def turn(a, b): return rot((0, 1, 0), -np.degrees(np.arctan2(b, a)))
def hsh(*k): return np.abs(np.sin(sum(np.asarray(v) * c for v, c in zip(k, (12.9898, 78.233, 37.719)))) * 43758.5453) % 1

class Prop(Sculpt):
    """A sculpt without a skeleton. blocks[m] = (course height, stones per turn, radius) carves round masonry; bricks[m] = (course, length) carves flat walls."""
    def __init__(s, size=3.0, floor=-.12):
        s.parts, s.mats, s.k, s.ta, s.tl, s.hd = [], [], 1., 1., 1., 1.; s.size, s.floor, s.blocks, s.bricks, s.lit = size, floor, {}, {}, []
        s.joints = {b: V(0, 0, 0) for b in BONES}
    def fields(s, lo, hi, voxel):
        F = super().fields(lo, hi, voxel)
        for m in {**s.blocks, **s.bricks}:
            f = F[m].ravel(); near = np.flatnonzero(np.abs(f) < .04); q = np.stack(np.unravel_index(near, F[m].shape), 1) * voxel + lo; up, side, r = s.courses(m, q)
            f[near] += .0125 * np.clip(1 - np.minimum(up, side) / .012, 0, 1) ** .8 + .006 * (r - .5)
        return F
    def courses(s, m, q):
        """Distance to the nearest level joint and upright joint, and a random number per stone."""
        course = (s.blocks.get(m) or s.bricks.get(m))[0]; row = np.floor(q[:, 1] / course); up = np.abs(q[:, 1] / course - np.rint(q[:, 1] / course)) * course
        if m in s.blocks: _, per, r0 = s.blocks[m]; a = np.arctan2(q[:, 2], q[:, 0]) / (2 * np.pi) * per + .5 * (row % 2) + .13 * np.sin(row * 2.7); w = 2 * np.pi * r0 / per
        else: w = s.bricks[m][1]; a = (q[:, 2] + q[:, 0] * .7) / w + .5 * (row % 2) + .13 * np.sin(row * 2.7)
        return up, np.abs(a - np.rint(a)) * w, hsh(row, np.floor(a))
    def write(s, path, P, N, C, SF, KG, top, tw, t):
        C, K = C.copy(), KG.copy()
        for c, rad, g in s.lit: K[:, 1] = np.where((KG[:, 0] != GLOW) & (KG[:, 0] != GLASS) & (KG[:, 1] >= 0), np.maximum(K[:, 1], g * np.exp(-np.linalg.norm(P - c, axis=1) / rad)), K[:, 1])
        for m, q in s.owner.items():
            if m in s.blocks or m in s.bricks: r = s.courses(m, P[q])[2]; C[q, :3] *= (.72 + .5 * r)[:, None] * (1 + (hsh(r * 91.0) - .5)[:, None] * np.array([.18, .02, -.18]))
        P = P * s.size; head = json.dumps(dict(verts=len(P), tris=len(t), top=float(P[:, 1].max()), foot=float(np.hypot(P[P[:, 1] < .8][:, 0], P[P[:, 1] < .8][:, 2]).max()))).encode()
        with open(path, "wb") as f:
            f.write(struct.pack("<I", len(head))); f.write(head)
            for a, ty in ((P, "<f4"), (N, "<f4"), (C, "<f4"), (SF, "<f4"), (K, "<f4"), (t, "<i4")): f.write(np.ascontiguousarray(a).astype(ty).tobytes())
        return len(P), len(t), round(float(P[:, 1].max()), 1)
    def finish(s, path, group, extra):
        mi = np.concatenate([g[2] for g in group]); s.owner = {m: np.flatnonzero(mi == m) for m in range(len(s.mats))}
        return super().finish(path, group, extra)
    # ---- things used more than once
    def lamp(s, c, r, iron, fl, hook=True):
        """A small caged lantern hanging from c."""
        c = V(*c); s.limb(c, c - V(0, r * .6, 0), r * .10, r * .10, iron, "root"); o = c - V(0, r * 1.9, 0); s.lathe(o, [(r * .9, r * .95), (r * 1.05, r * .8), (r * 1.4, r * .15)], iron, "root"); s.lathe(o, [(-r * 1.05, r * .75), (-r * .9, r * .8)], iron, "root")
        s.ball(o, V(r * .72, r * .95, r * .72), fl, "root"); [s.limb(o + V(a * r * .8, -r, b * r * .8), o + V(a * r * .9, r, b * r * .9), r * .08, r * .08, iron, "root", .004) for a, b in around(4, .78)]; s.lit.append((o, r * 1.8, .5))
    def octagon(s, y0, y1, r, m, n=8):
        def fn(p):
            a = np.arctan2(p[:, 2], p[:, 0]); l = np.hypot(p[:, 0], p[:, 2]); w = 2 * np.pi / n; q = (a + w / 2) % w - w / 2; d = np.maximum(l * np.cos(q) - r, np.abs(p[:, 1] - (y0 + y1) / 2) - (y1 - y0) / 2); return d
        s.add(fn, V(-r * 1.1, y0, -r * 1.1), V(r * 1.1, y1, r * 1.1), m, "root", .01)

# ---------------------------------------------------------------- homes in the autumn north
def mill():
    s = Prop(3.3); st, tr, wd, sh, ir, win = s.mat((.74, .66, .54), STONE), s.mat((.52, .45, .37), STONE), s.mat((.36, .24, .14), WOOD), s.mat((.44, .27, .15), WOOD), s.mat((.30, .27, .25), METAL), s.mat(CREAM, GLOW, glow=3.2)
    s.blocks = {st: (.105, 22, .55), tr: (.12, 18, .7)}; s.octagon(-.12, .10, .76, tr); s.lathe(V(0, .08, 0), [(0, .62), (.12, .59), (.9, .47), (1.45, .41), (1.50, .44)], st, "root")
    s.lathe(V(0, 1.53, 0), [(0, .54), (.05, .52), (.28, .36), (.46, .18), (.54, .05)], sh, "root", folds=22, amp=.012); [s.ring(V(0, 1.55 + y, 0), r, .016, sh, "root") for y, r in ((.0, .535), (.13, .46), (.26, .375), (.38, .27))]; s.ball(V(0, 2.08, 0), .05, ir, "root")
    s.slab(V(.56, .33, .12), V(.06, .25, .15), tr, "root", R=rot((0, 1, 0), -12), bevel=.02); s.slab(V(.615, .31, .13), V(.03, .21, .11), wd, "root", R=rot((0, 1, 0), -12)); s.limb(V(.40, 1.66, 0), V(.72, 1.70, 0), .055, .05, wd, "root")
    for a, y, r in ((.0, .95, .465), (-.75, .72, .50), (.85, 1.22, .44), (2.2, .9, .47)): d = V(np.cos(a), 0, np.sin(a)); R = turn(d[0], d[2]); s.slab(d * r + V(0, y, 0), V(.035, .11, .085), tr, "root", R=R); s.slab(d * (r + .025) + V(0, y, 0), V(.02, .082, .058), win, "root", R=R); s.limb(d * (r + .05) + V(0, y - .08, 0), d * (r + .05) + V(0, y + .08, 0), .008, .008, wd, "root"); s.lit.append((d * r + V(0, y, 0), .10, .35))
    for i, (x, z, a, r) in enumerate(((.62, -.42, 62, .25), (.50, .62, 74, .20), (.83, -.30, 8, .22))): R = rot((0, 1, 0), [40, -50, 0][i]) @ rot((0, 0, 1), a); c = V(x, r * np.sin(np.radians(a)) * .8 + .04, z); s.lathe(c, [(-.05, r), (.05, r)], tr if i == 2 else st, "root", R=R); s.lathe(c, [(-.08, .05), (.08, .05)], ir, "root", R=R)
    g = np.random.default_rng(3); [s.ball(V(.45 + .1 * i, .09, .78 - .05 * i), V(.09, .10, .075), s.sack, "root") for i in range(0)]; return s, dict(voxel=.0105, faces=15000)
def mill_sails():
    s = Prop(3.3, floor=-9); wd, cl, ir = s.mat((.40, .28, .17), WOOD), s.mat((.86, .77, .60), CLOTH), s.mat((.30, .27, .25), METAL); s.lathe(V(-.04, 0, 0), [(-.05, .085), (.08, .06), (.13, .02)], ir, "root", R=rot((0, 0, 1), -90))
    for i in range(4):
        R = rot((1, 0, 0), 90 * i + 8); q = lambda *a: R @ V(*a); s.limb(q(0, 0, 0), q(0, 1.18, 0), .030, .018, wd, "root"); s.slab(q(-.012, .70, .115), V(.007, .42, .095), cl, "root", R=R @ rot((0, 1, 0), 14), bend=.0); [s.limb(q(.0, y, -.02), q(-.01, y, .225), .010, .008, wd, "root") for y in np.linspace(.30, 1.10, 6)]; s.limb(q(-.012, .28, .22), q(-.012, 1.13, .22), .011, .010, wd, "root")
    return s, dict(voxel=.0098, faces=5200)
def kiln():
    s = Prop(2.9); br, st, ir, gl, wd, pot = s.mat((.62, .30, .18), STONE), s.mat((.50, .44, .38), STONE), s.mat((.26, .23, .22), METAL), s.mat((1.0, .42, .10), GLOW, glow=5.0), s.mat((.40, .27, .17), WOOD), s.mat((.66, .36, .20), LEATHER, rough=.5)
    s.blocks = {br: (.075, 26, .7), st: (.11, 18, .85)}; s.octagon(-.12, .09, .92, st); s.lathe(V(0, .07, 0), [(0, .72), (.30, .76), (.62, .70), (.95, .47), (1.22, .29), (1.60, .215), (1.66, .245), (1.74, .245)], br, "root"); s.lathe(V(0, 1.55, 0), [(0, .15), (.5, .15)], br, "root", cut=False) if False else None
    s.ball(V(0, 1.86, 0), V(.17, .16, .17), br, "root", .01, cut=True); s.ball(V(0, 1.72, 0), V(.15, .05, .15), gl, "root")
    [s.ring(V(0, y, 0), r + .012, .020, ir, "root") for y, r in ((.42, .765), (.74, .685), (1.08, .43), (1.42, .262))]
    for a, w in ((0, 1.0), (1.9, .62), (-1.9, .62)):
        d = V(np.cos(a), 0, np.sin(a)); R = turn(d[0], d[2]); s.limb(d * .80 + V(0, .16, 0), d * .80 + V(0, .16 + .22 * w, 0), .215 * w, .20 * w, st, "root", flat=(1, 1, 1)); s.limb(d * .92 + V(0, .10, 0), d * .92 + V(0, .15 + .22 * w, 0), .165 * w, .15 * w, st, "root", .006, cut=True); s.limb(d * .60 + V(0, .10, 0), d * .60 + V(0, .15 + .22 * w, 0), .19 * w, .17 * w, br, "root", .006, cut=True); s.ball(d * .66 + V(0, .20, 0), V(.13, .14, .15) * w, gl, "root"); s.lit.append((d * .80 + V(0, .22, 0), .20 * w, .9))
    g = np.random.default_rng(1); [s.limb(V(.30 + .02 * g.random(), .06 + .085 * r, .86 + .088 * c + .044 * (r % 2)), V(.78, .06 + .085 * r, .86 + .088 * c + .044 * (r % 2)), .043, .043, wd, "root", .004) for r in range(4) for c in range(4 - r)]
    for x, z, k in ((.92, -.52, 1.0), (1.05, -.36, .7), (.74, -.72, .8)): s.lathe(V(x, 0, z), [(0, .06 * k), (.05 * k, .10 * k), (.14 * k, .12 * k), (.22 * k, .075 * k), (.25 * k, .085 * k)], pot, "root")
    return s, dict(voxel=.0105, faces=15000)
def window():
    s = Prop(3.1); st, tr, ld, gl = s.mat((.56, .54, .60), STONE), s.mat((.42, .40, .47), STONE), s.mat((.20, .20, .24), METAL), s.mat((1.0, 1.0, 1.0), GLASS, glow=1.7); s.bricks = {st: (.115, .20)}
    s.slab(V(0, -.02, 0), V(.30, .09, .98), tr, "root", bevel=.02); [s.slab(V(0, .60, z), V(.145, .62, .15), st, "root", bevel=.015) for z in (-.76, .76)]; [s.slab(V(0, h, z), V(.18, .035, .185), tr, "root", bevel=.012) for z in (-.76, .76) for h in (.14, 1.20)]; [s.slab(V(-.20, .40, z), V(.14, .42, .10), st, "root", R=rot((0, 0, 1), -9), bevel=.02) for z in (-.76, .76)]
    arc = lambda sg, t: V(0, 1.22 + 1.10 * np.sin(t), sg * (.76 - 1.52 * (1 - np.cos(t)) * .98)); T = np.linspace(0, .86, 9)
    for sg, n in ((1, 9), (-1, 6)): P = [arc(sg, t) for t in T[:n]]; [s.slab((P[i] + P[i + 1]) / 2, V(.125, np.linalg.norm(P[i + 1] - P[i]) * .53, .115), st, "root", R=rot((1, 0, 0), np.degrees(np.arctan2((P[i + 1] - P[i])[2], (P[i + 1] - P[i])[1]))), bevel=.018) for i in range(n - 1)]
    c = V(0, 1.42, 0); X = rot((0, 0, 1), 90); s.ring(c, .50, .050, tr, "root", R=X); s.ring(c, .17, .026, ld, "root", R=X); [s.limb(c + V(0, np.sin(a) * .17, np.cos(a) * .17), c + V(0, np.sin(a) * .49, np.cos(a) * .49), .020, .020, ld, "root") for a in np.linspace(0, 2 * np.pi, 9)[:8] + .39]
    s.lathe(c, [(-.012, .485), (.012, .485)], gl, "root", R=X); s.slab(c + V(0, .33, -.40), V(.06, .20, .16), gl, "root", R=rot((1, 0, 0), 38), cut=True)            # one pane already fallen out
    s.slab(V(0, .50, 0), V(.012, .40, .56), gl, "root"); s.ball(V(0, .30, .60), V(.05, .34, .20), gl, "root", cut=True); [s.limb(V(0, .08, z), V(0, .93, z), .028, .028, tr, "root") for z in (-.30, .0, .30)]; s.limb(V(0, .92, -.62), V(0, .92, .62), .035, .035, tr, "root"); [s.limb(V(0, y, -.6), V(0, y, .6), .011, .011, ld, "root") for y in (.34, .62)]
    g = np.random.default_rng(6); [s.slab(V(g.uniform(.25, .75), .05, z), V(*g.uniform(.05, .12, 3)), st, "root", R=rot(g.normal(size=3), g.uniform(0, 70)), bevel=.012) for z in g.uniform(-1.0, -.35, 6)]; [s.slab(V(g.uniform(.35, .8), .03, z), V(.008, .06, .05), gl, "root", R=rot(g.normal(size=3), 60)) for z in g.uniform(-.8, .5, 7)]
    s.lit = [(c, .30, .16)]; return s, dict(voxel=.0098, faces=16000)
def weather():
    s = Prop(2.9); st, tr, rf, br, win, pa, wd = s.mat((.50, .50, .58), STONE), s.mat((.36, .36, .43), STONE), s.mat((.25, .26, .38), STONE), s.mat((.70, .52, .24), METAL), s.mat(CREAM, GLOW, glow=3.0), s.mat((.90, .86, .74), CLOTH), s.mat((.34, .24, .16), WOOD); s.bricks = {st: (.10, .19)}
    s.octagon(-.12, .08, .62, tr); L = rot((1, 0, 0), 4); q = lambda x, y, z: L @ V(x, y, z); s.slab(q(0, .60, 0), V(.36, .60, .36), st, "root", R=L, bevel=.02); s.slab(q(0, 1.22, 0), V(.43, .045, .43), tr, "root", R=L); s.slab(q(.0, 1.52, 0), V(.33, .28, .33), st, "root", R=L @ rot((0, 1, 0), 6), bevel=.02); s.slab(q(0, 1.82, 0), V(.42, .04, .42), tr, "root", R=L)
    def roof(p): d = (p - q(0, 1.85, 0)) @ L; h = d[:, 1]; w = np.interp(h, [0, .12, .62, .95], [.46, .33, .13, .015]); return np.maximum(np.maximum(np.abs(d[:, 0]), np.abs(d[:, 2])) - w, np.maximum(-h, h - .95)) * .8
    s.add(roof, q(-.6, 1.8, -.6), q(.6, 2.9, .6), rf, "root", .01); s.bricks[rf] = (.075, .11)
    c = q(.345, 1.53, 0); X = L @ rot((0, 0, 1), 90); s.lathe(c, [(-.03, .215), (.03, .215)], win, "root", R=X); s.ring(c + V(-.02, 0, 0), .225, .026, br, "root", R=X); [s.limb(c + V(.03, 0, 0), c + V(.03, np.sin(a) * k, np.cos(a) * k), .014, .006, wd, "root") for a, k in ((1.1, .19), (3.0, .14))]; [s.ball(c + V(.03, np.sin(a) * .175, np.cos(a) * .175), .014, br, "root") for a in np.linspace(0, 6.28, 9)[:8]]
    [s.slab(q(.36, y, z), V(.012, .05, .042), wd, "root", R=L) for y in (.86, 1.02) for z in (-.24, -.12, 0, .12, .24)]; g = np.random.default_rng(4); [s.slab(q(.375, y + g.uniform(-.01, .02), z), V(.03, .006, .032), pa, "root", R=L @ rot((1, 0, 0), g.uniform(-25, 25))) for y in (.86, 1.02) for z in (-.24, -.12, .12)]
    s.slab(q(.37, .30, .05), V(.03, .24, .13), wd, "root", R=L); s.slab(q(.365, .55, .05), V(.05, .03, .17), tr, "root", R=L); s.slab(q(0, .58, .365), V(.10, .15, .012), win, "root", R=L); s.lit += [(c, .20, .35), (q(0, .58, .37), .14, .3)]
    P = [q(0, 2.72, 0), q(.02, 2.95, .02), q(-.08, 3.06, .04), q(.03, 3.18, .02), q(-.03, 3.42, .03)]; [s.limb(P[i], P[i + 1], .018, .014, br, "root") for i in range(4)]; s.limb(q(.42, 1.86, -.42), q(.50, 2.30, -.50), .018, .016, br, "root"); [s.slab(V(g.uniform(.5, .95), .012, g.uniform(-.7, .7)), V(.055, .006, .04), pa, "root", R=rot((0, 1, 0), g.uniform(0, 180))) for _ in range(9)]
    return s, dict(voxel=.0105, faces=15000)
def weather_cups():
    s = Prop(2.9, floor=-9); br = s.mat((.74, .55, .26), METAL); s.ball(V(0, 0, 0), .035, br, "root")
    for a, b in around(3): s.limb(V(0, 0, 0), V(a * .25, 0, b * .25), .010, .010, br, "root"); s.ball(V(a * .27, 0, b * .27), .062, br, "root"); s.ball(V(a * .27, 0, b * .27) + V(b, 0, -a) * .035, .052, br, "root", .004, cut=True)
    return s, dict(voxel=.0085, faces=900)

# ---------------------------------------------------------------- homes in the southern marsh
def stagtree():
    s = Prop(3.2); bk, ir, fl, ms = s.mat((.80, .76, .68), WOOD), s.mat((.30, .27, .24), METAL), s.mat(CREAM, GLOW, glow=4.0), s.mat((.20, .30, .10), CLOTH); g = np.random.default_rng(12); tips = []
    [s.limb(V(0, .28, 0), V(a * .55, -.08, b * .55), .13, .035, bk, "root", .06) for a, b in around(7, .2)]; P = [V(0, 0, 0), V(.03, .45, .03), V(-.02, .85, -.02)]; [s.limb(P[i], P[i + 1], (.19, .145)[i], (.145, .125)[i], bk, "root", .05) for i in range(2)]
    for sg in (1, -1):                                                                 # two antlers, each a sweeping beam with tines
        B = [P[2], V(.02, 1.08, .28 * sg), V(-.04, 1.42, .55 * sg), V(-.02, 1.82, .62 * sg), V(.06, 2.12, .48 * sg)]; [s.limb(B[i], B[i + 1], (.10, .082, .064, .046)[i], (.082, .064, .046, .014)[i], bk, "root", .04) for i in range(4)]
        for i, d in ((1, V(.34, .20, .10 * sg)), (2, V(.30, .34, .16 * sg)), (2, V(-.22, .30, .22 * sg)), (3, V(.24, .30, .20 * sg)), (3, V(-.16, .34, -.02 * sg))): m = B[i] + d * .55 + V(0, -.03, 0); s.limb(B[i], m, .045, .034, bk, "root", .03); s.limb(m, B[i] + d * 1.15, .034, .007, bk, "root", .02); tips.append(m)
        tips.append(B[2]); tips.append(B[4] - V(.0, .12, 0))
    for i, p in enumerate(tips):
        l = g.uniform(.10, .30); s.limb(p, p - V(0, l, 0), .005, .005, ir, "root"); s.lamp(p - V(0, l, 0), .036 + .012 * (i % 3), ir, fl)
    [s.ball(V(a * .16, .22 + .5 * g.random(), b * .16), V(.07, .10, .07), ms, "root") for a, b in around(5)]; [s.ball(V(a * .62, .02, b * .62), V(.11, .07, .09), ms, "root") for a, b in around(6, .5)]; return s, dict(voxel=.0105, faces=15000)
def butts():
    s = Prop(2.7); sw, wd, sh, fe, cl = s.mat((.80, .64, .36), CLOTH), s.mat((.38, .26, .16), WOOD), s.mat((.50, .34, .20), WOOD), s.mat((.84, .40, .24), CLOTH), s.mat((.88, .78, .58), CLOTH); g = np.random.default_rng(5); s.faces_ = []
    for x, z, r, h, yaw in ((.12, -.62, .40, .66, 6), (-.12, .22, .50, .92, -5), (.22, .92, .30, .50, -16)):
        R = rot((0, 1, 0), yaw) @ rot((0, 0, 1), 24); c = V(x, h, z); X = R @ rot((0, 0, 1), -90); s.lathe(c, [(-.09, r * .97), (-.03, r), (.03, r), (.075, r * .96)], sw, "root", R=X); s.faces_.append((c, R, r))
        [s.ring(c + R @ V(k, 0, 0), r * .985, .020, wd, "root", R=X) for k in (-.06, .045)]; [s.limb(c + R @ V(-.09, r * .7, z2 * r * .5), V(x + .10, -.1, z + z2 * r * 1.05), .034, .040, wd, "root") for z2 in (-1, 1)]; s.limb(c + R @ V(-.10, r * .7, 0), V(x - .62, -.1, z), .034, .038, wd, "root")
        for i in range(5): a, l = g.uniform(0, 6.28), r * .75 * g.random() ** .7; p = c + R @ V(.07, np.sin(a) * l, np.cos(a) * l); d = R @ V(1, g.uniform(-.1, .1), g.uniform(-.1, .1)); s.limb(p, p + d * .26, .0085, .0085, sh, "root"); s.ball(p + d * .25, V(.045, .018, .018), fe, "root", R=R)
    s.limb(V(-.45, -.1, -1.15), V(-.40, 1.75, -1.15), .045, .034, wd, "root"); s.limb(V(-.45, -.1, 1.30), V(-.42, 1.55, 1.30), .045, .034, wd, "root"); A, B = V(-.40, 1.68, -1.15), V(-.42, 1.48, 1.30); r_ = lambda t: A + (B - A) * t - V(0, .30 * np.sin(np.pi * t), 0); [s.limb(r_(i / 14), r_((i + 1) / 14), .008, .008, wd, "root") for i in range(14)]
    [s.slab(r_((i + .5) / 11) - V(0, .075, 0), V(.006, .075, .055), fe if i % 2 else cl, "root", R=rot((1, 0, 0), g.uniform(-14, 14))) for i in range(11)]
    def paint(P, N, col, rough, glow, mi):
        q = np.flatnonzero(mi == sw)
        for c, R, r in s.faces_:
            d = (P[q] - c) @ R; l = np.hypot(d[:, 1], d[:, 2]) / r; on = (l < .985) & (d[:, 0] > .05) & (d[:, 0] < .14); glow[q[on]] = -.01 - l[on]      # read by the shader, which paints the rings
        return col, rough, glow
    return s, dict(voxel=.0105, faces=13000, extra=paint)
def bell():
    s = Prop(3.0); bz, ir, wd, ms, st = s.mat((.60, .46, .24), METAL, rough=.42), s.mat((.24, .22, .22), METAL), s.mat((.32, .22, .14), WOOD), s.mat((.17, .27, .09), CLOTH), s.mat((.46, .46, .44), STONE); R = rot((0, 0, 1), -52) @ rot((1, 0, 0), 10); o = V(-.18, .10, 0)
    prof = [(-.30, .80), (-.24, .78), (-.10, .64), (.15, .545), (.50, .47), (.80, .40), (.96, .26), (1.0, .06)]; s.lathe(o, [(h, r) for h, r in prof], bz, "root", R=R); s.lathe(o, [(h - .07, max(.02, r - .055)) for h, r in prof[:7]], bz, "root", R=R) if False else None
    def inner(p): q = (p - o) @ R; l = np.hypot(q[:, 0], q[:, 2]); return np.maximum(l - np.interp(q[:, 1], [h - .05 for h, _ in prof], [max(.01, r - .075) for _, r in prof]), q[:, 1] - .88) * .85
    s.add(inner, V(-1.4, -.6, -1.1), V(1.4, 1.6, 1.1), bz, "root", .006, cut=True); [s.ring(o + R @ V(0, y, 0), r + .004, .018, bz, "root", R=R) for y, r in ((-.13, .665), (-.06, .625), (.58, .455), (.66, .437), (.86, .355))]
    J = [R @ V(0, y, 0) + o + R @ V(np.sin(y * 9) * .05 + .60 - y * .22, 0, .16 + np.cos(y * 7) * .04) for y in np.linspace(-.34, .42, 7)]; [s.limb(J[i], J[i + 1], .030 - i * .003, .027 - i * .003, bz, "root", .004, cut=True) for i in range(6)]      # the crack that silenced it
    s.limb(o + R @ V(0, .3, 0), o + R @ V(.10, -.36, .05), .035, .045, ir, "root"); s.ball(o + R @ V(.11, -.42, .05), .115, ir, "root"); s.slab(o + R @ V(0, 1.10, 0), V(.10, .09, .62), wd, "root", R=R @ rot((1, 0, 0), 6), bevel=.02); [s.ring(o + R @ V(0, 1.06, z), .115, .022, ir, "root", R=R @ rot((1, 0, 0), 90)) for z in (-.16, .16)]
    s.slab(V(-.62, .55, -.95), V(.075, .72, .075), wd, "root", R=rot((1, 0, 0), 13)); s.slab(V(-.70, .28, .98), V(.075, .42, .075), wd, "root", R=rot((1, 0, 0), -22)); s.slab(V(.30, .05, .98), V(.50, .07, .07), wd, "root", R=rot((0, 1, 0), 24)); g = np.random.default_rng(8); [s.ball(V(a * .95, -.02, b * .95), V(.17, .13, .15) * g.uniform(.6, 1.2), st, "root") for a, b in around(8, .3)]
    [s.ball(o + R @ V(np.cos(a) * r, y, np.sin(a) * r), V(.13, .05, .13), ms, "root", R=R) for a, y, r in ((2.6, .62, .44), (3.4, .2, .52), (2.9, -.12, .64))]
    def paint(P, N, col, rough, glow, mi):
        q = mi == bz; k = np.clip(.5 + .9 * wob(P[q], 5, 2) + .5 * N[q, 1], 0, 1)[:, None] * .62; col[q] = col[q] * (1 - k) + np.array([.26, .46, .40]) * k; rough[q] = rough[q] + .3 * k[:, 0]; return col, rough, glow
    return s, dict(voxel=.0105, faces=14000, extra=paint)
def boat():
    s = Prop(3.0); hl, tr, wd, cl, ir, fl, rp = s.mat((.20, .42, .43), WOOD), s.mat((.78, .60, .34), WOOD), s.mat((.38, .26, .16), WOOD), s.mat((.72, .62, .46), CLOTH), s.mat((.28, .26, .26), METAL), s.mat(CREAM, GLOW, glow=4.0), s.mat((.55, .44, .28), CLOTH)
    R = rot((1, 0, 0), -9) @ rot((0, 0, 1), 3); c = V(0, .62, 0); Q = lambda *a: c + R @ V(*a)      # long axis is Z here so the side faces the camera
    def hull(p, k=0.0): q = (p - c) @ R; z = q[:, 2] / 1.25; w = .40 * np.sqrt(np.clip(1 - z ** 2, 0, 1)) - k; keel = -.40 + .34 * np.abs(z) ** 2.6; h = q[:, 1]; t = np.clip((h - keel) / (.12 - keel + .10 * z ** 2), 0, 1); return np.maximum(np.abs(q[:, 0]) - w * (.30 + .70 * t ** .55), np.maximum(keel + k - h, h - (.14 + .20 * z ** 2))) * .7 if k else np.maximum(np.maximum(np.abs(q[:, 0]) - w * (.30 + .70 * t ** .55), np.maximum(keel - h, h - (.14 + .20 * z ** 2))), np.abs(z) - .965) * .7
    s.add(hull, V(-.75, .0, -1.4), V(.75, 1.4, 1.4), hl, "root", .006); s.add(lambda p: hull(p - R @ V(0, .06, 0), .055), V(-.75, .0, -1.4), V(.75, 1.4, 1.4), hl, "root", .006, cut=True)
    edge = lambda z, sg: Q(sg * .395 * np.sqrt(max(0, 1 - (z / 1.25) ** 2)), .15 + .20 * (z / 1.25) ** 2, z); Z = np.linspace(-1.22, 1.22, 15); [s.limb(edge(Z[i], sg), edge(Z[i + 1], sg), .030, .030, tr, "root") for i in range(14) for sg in (1, -1)]; [s.slab(Q(0, .06, z), V(.34, .018, .085), tr, "root", R=R) for z in (-.55, .30)]
    s.limb(Q(0, -.3, -.12), Q(.02, 1.55, -.12), .045, .030, wd, "root"); s.limb(Q(0, .48, -.12), Q(.10, .80, .95), .028, .020, wd, "root"); [s.limb(Q(0, .50 + .30 * t, -.12 + 1.05 * t), Q(.05, .30 + .24 * t, -.10 + 1.02 * t), .055, .055, cl, "root", .05) for t in np.linspace(.08, .92, 7)]; [s.limb(Q(.02, 1.5, -.12), Q(0, .30, z), .007, .007, rp, "root") for z in (-1.20, 1.20)]; s.limb(Q(.02, 1.46, -.12), Q(.26, 1.50, -.12), .016, .012, wd, "root"); s.lamp(Q(.26, 1.49, -.12), .085, ir, fl)
    for x, z, k in ((.62, .75, 1.0), (.78, .42, .85), (.55, -1.05, .9)): s.lathe(V(x, -.02, z), [(0, .12 * k), (.14 * k, .155 * k), (.28 * k, .12 * k)], tr, "root"); [s.ring(V(x, y * k, z), .142 * k, .011, ir, "root") for y in (.05, .20)]
    [s.limb(V(.42 * a, -.1, z), V(-.30 * a, .50, z), .038, .038, wd, "root") for z in (-.72, .72) for a in (1, -1)]; [s.limb(edge(-.8 + .22 * i, 1) + V(.02, .02, 0), V(.62 + .03 * i, .0, -.86 + .22 * i), .010, .010, rp, "root") for i in range(6)]; [s.limb(V(.50, .02 + .30 * (1 - t), -.88 + 1.1 * 0), V(.52, .02, .2), .008, .008, rp, "root") for t in (0,)]
    s.ring(V(.80, .02, -.42), .17, .030, rp, "root"); s.ring(V(.80, .07, -.42), .15, .028, rp, "root")
    def paint(P, N, col, rough, glow, mi):
        q = mi == hl; h = ((P[q] - c) @ R)[:, 1]; j = np.abs(h / .085 - np.rint(h / .085)) * .085; col[q] *= (.55 + .45 * np.clip(j / .009, 0, 1))[:, None]; low = h < -.16; w = np.flatnonzero(q)[low]; col[w] = col[w] * .4 + np.array([.42, .20, .14]) * .6; return col, rough, glow
    return s, dict(voxel=.0105, faces=16000, extra=paint)

# ---------------------------------------------------------------- along the river
def lamphouse():
    s = Prop(2.7); st, tr, th, wd, ir, fl, win = s.mat((.66, .60, .52), STONE), s.mat((.46, .42, .37), STONE), s.mat((.60, .46, .25), HAIR), s.mat((.36, .25, .15), WOOD), s.mat((.27, .25, .24), METAL), s.mat(CREAM, GLOW, glow=4.4), s.mat(CREAM, GLOW, glow=3.0); s.blocks = {st: (.10, 24, .6)}
    s.octagon(-.12, .07, .80, tr); s.lathe(V(0, .05, 0), [(0, .60), (.65, .55), (.70, .57)], st, "root"); s.lathe(V(0, .66, 0), [(0, .84), (.04, .83), (.30, .58), (.62, .30), (.86, .13), (.92, .05)], th, "root", folds=30, amp=.014); [s.ring(V(0, .70 + y, 0), r, .020, th, "root") for y, r in ((.0, .84), (.27, .60), (.56, .345))]
    s.limb(V(0, 1.4, 0), V(0, 1.78, 0), .030, .022, wd, "root"); s.limb(V(0, 1.74, 0), V(.20, 1.80, 0), .018, .014, ir, "root"); s.lamp(V(.20, 1.80, 0), .10, ir, fl); s.slab(V(.575, .30, 0), V(.05, .25, .15), wd, "root", bevel=.01); s.slab(V(.60, .42, 0), V(.045, .06, .08), win, "root")
    for a in (-.95, .95): d = V(np.cos(a), 0, np.sin(a)); s.slab(d * .57 + V(0, .38, 0), V(.045, .11, .10), tr, "root", R=turn(d[0], d[2])); s.slab(d * .60 + V(0, .38, 0), V(.03, .08, .07), win, "root", R=turn(d[0], d[2])); s.lit.append((d * .62 + V(0, .38, 0), .14, .4))
    [s.lamp(V(a * .78, .70, b * .78), (.058, .048, .066)[i % 3], ir, fl) for i, (a, b) in enumerate(around(9, .35))]; L0, L1 = V(.98, -.05, .55), V(.40, 1.25, .32); [s.limb(L0 + V(0, 0, z), L1 + V(0, 0, z), .018, .018, wd, "root") for z in (-.10, .10)]; [s.limb(L0 + (L1 - L0) * t - V(0, 0, .10), L0 + (L1 - L0) * t + V(0, 0, .10), .013, .013, wd, "root") for t in np.linspace(.12, .92, 8)]
    return s, dict(voxel=.0105, faces=16000)
def briar():
    s = Prop(3.0); vn, th, bd = s.mat((.27, .20, .13), WOOD), s.mat((.50, .17, .24), LEATHER), s.mat((.20, .34, .12), CLOTH); g = np.random.default_rng(9)
    for k, (z0, z1, h, x, r) in enumerate(((-.95, .55, 1.70, 0, .105), (-.55, 1.0, 1.35, .22, .085), (-1.15, .10, 1.05, .36, .070), (.05, 1.25, 1.95, -.24, .095), (-.80, 1.15, .75, .52, .055))):
        t = np.linspace(0, 1, 17); P = np.stack([x + .16 * np.sin(t * 9 + k * 2), h * np.sin(np.pi * t) ** .8 - .1 + .06 * np.sin(t * 14 + k), z0 + (z1 - z0) * t + .14 * np.sin(t * 12.6 + k)], 1)
        for i in range(16):
            q = r * (.65 + .5 * np.sin(np.pi * t[i])); s.limb(P[i], P[i + 1], q, q, vn, "root", .02); d = P[i + 1] - P[i]; d /= np.linalg.norm(d); u = np.cross(d, g.normal(size=3)); u /= np.linalg.norm(u); s.limb(P[i], P[i] + (u + d * .4) * (q + .13 + .10 * g.random()), q * .55, .004, th, "root", .01)
            if g.random() < .35: v = np.cross(d, u); s.ball(P[i] + v * (q + .04), V(.09, .035, .07), bd, "root", R=rot(u, g.uniform(0, 90)))
    return s, dict(voxel=.0115, faces=15000)
def pillar(kind):
    """The drowned court: pillars that once held lamps, snuffed. 0 stands, 1 is broken, 2 lies where it fell."""
    s = Prop(2.6); st, tr, ir, ms = s.mat((.38, .40, .47), STONE), s.mat((.28, .29, .36), STONE), s.mat((.19, .18, .21), METAL), s.mat((.13, .20, .14), CLOTH); R = np.eye(3) if kind < 2 else rot((1, 0, 0), 82); o = V(0, 0, 0) if kind < 2 else V(0, .20, -.75); H = (1.75, .95, 1.5)[kind]; q = lambda *a: o + R @ V(*a)
    if kind < 2: s.octagon(-.12, .10, .42, tr); s.octagon(.10, .19, .34, st)
    s.lathe(o, [(.15, .245), (.25, .215), (H, .185)], st, "root", R=R, folds=0); [s.limb(q(a * .245, .24, b * .245), q(a * .213, H, b * .213), .030, .028, st, "root", .012, cut=True) for a, b in around(11)]; s.ring(q(0, .20, 0), .24, .035, tr, "root", R=R)
    if kind == 0:
        s.ring(V(0, H - .02, 0), .20, .035, tr, "root"); s.octagon(H, H + .10, .30, tr); [s.limb(V(a * .24, H + .08, b * .24), V(a * .30, H + .36, b * .30), .026, .016, ir, "root") for a, b in around(6)]; s.lathe(V(0, H + .10, 0), [(0, .13), (.20, .11), (.24, .03)], ir, "root"); s.lathe(V(.03, H + .20, 0), [(0, .27), (.03, .25), (.22, .11), (.42, .015)], ir, "root", R=rot((0, 0, 1), -8))
    else:
        g = np.random.default_rng(kind); top = q(0, H, 0); [s.ball(top + g.normal(size=3) * .14, g.uniform(.10, .16), st, "root", .008, cut=True) for _ in range(5)]; [s.slab(V(a * .5, .02, b * .5) * g.uniform(.9, 1.5), V(*g.uniform(.05, .13, 3)), st, "root", R=rot(g.normal(size=3), g.uniform(0, 60)), bevel=.012) for a, b in around(5, 1.)]
    [s.ball(V(a * .30, .10, b * .30) if kind < 2 else q(a * .15, .3 + .22 * i, b * .15), V(.12, .05, .10), ms, "root") for i, (a, b) in enumerate(around(5, .8))]; return s, dict(voxel=.0098, faces=5200)
def lotus():
    """Mother Mire's garden: a flower as wide as a cart among knotted roots."""
    s = Prop(2.2); pt, pi, yl, rt, lf = s.mat((.80, .52, .60), CLOTH, rough=.55), s.mat((.90, .74, .74), CLOTH, rough=.5), s.mat(CREAM, GLOW, glow=2.2), s.mat((.30, .20, .13), WOOD), s.mat((.20, .42, .15), CLOTH, rough=.6); g = np.random.default_rng(3); c = V(0, .44, 0)
    for n, tilt, l, w, m, a0 in ((9, 22, .44, .155, pt, 0), (8, 46, .37, .135, pt, .3), (6, 68, .27, .10, pi, .1)):
        for a, b in around(n, a0): R = turn(a, b) @ rot((0, 0, 1), tilt); s.ball(c + R @ V(l * .62, 0, 0), V(l * .5, .030, w), m, "root", .006, R); s.ball(c + R @ V(l * .62, .040, 0), V(l * .42, .028, w * .78), m, "root", .006, R, cut=True)
    s.ball(c + V(0, .09, 0), V(.085, .08, .085), yl, "root"); s.lit = [(c + V(0, .1, 0), .16, .30)]; [s.limb(V(0, .32, 0), V(a * .75, -.1, b * .75) + V(0, .05, 0), .085, .03, rt, "root", .05) for a, b in around(6, .4)]; [s.limb(V(a * .55, -.1, b * .55), V(a * .82 + .1, .62 * g.uniform(.5, 1), b * .82), .05, .012, rt, "root", .02) for a, b in around(4, 1.0)]; [s.ball(V(a * .72, .06, b * .72), V(.24, .022, .24), lf, "root") for a, b in around(5, .1)]
    return s, dict(voxel=.0098, faces=7000)

def source():
    """Where the river begins: a dam behind Ridge Road with the first lantern above it. Faces the road."""
    s = Prop(3.4, floor=-.4); st, tr, br, fl, rf, dk = s.mat((.60, .57, .54), STONE), s.mat((.44, .42, .41), STONE), s.mat((.50, .44, .32), METAL), s.mat(CREAM, GLOW, glow=3.4), s.mat((.27, .36, .36), METAL, rough=.55, metal=.35), s.mat((.08, .09, .10), STONE); s.bricks = {st: (.12, .26)}
    s.slab(V(-.05, .16, 0), V(.20, .56, 1.75), st, "root", bevel=.015); s.slab(V(-.05, .76, 0), V(.25, .045, 1.78), tr, "root", bevel=.016); s.slab(V(-.20, .10, 0), V(.03, .40, 1.6), dk, "root")
    for z in (-.98, 0, .98): s.slab(V(.05, .26, z), V(.22, .15, .27), st, "root", bevel=.004, cut=True); s.limb(V(-.17, .41, z), V(.30, .41, z), .27, .27, st, "root", .004, cut=True); [s.slab(V(.15, .41 + .32 * np.sin(a), z + .32 * np.cos(a)), V(.05, .055, .045), tr, "root", R=rot((1, 0, 0), -np.degrees(a) + 90), bevel=.01) for a in np.linspace(0, np.pi, 8)]; s.slab(V(.15, .09, z), V(.12, .035, .33), tr, "root", bevel=.012)
    for z in (-1.62, -.49, .49, 1.62): s.slab(V(.12, .20, z), V(.13, .62, .115), tr, "root", bevel=.02); s.slab(V(.10, .86, z), V(.17, .05, .16), st, "root", bevel=.015); s.lathe(V(.10, .90, z), [(0, .05), (.08, .035), (.10, .10), (.13, .11)], br, "root"); s.ball(V(.10, 1.10, z), V(.075, .10, .075), fl, "root"); s.lathe(V(.10, 1.17, z), [(0, .13), (.05, .09), (.16, .02)], rf, "root"); s.lit.append((V(.12, 1.04, z), .16, .5))
    b = V(-.12, .80, 0); s.octagon(.78, .92, .42, tr); s.lathe(b, [(.10, .33), (.30, .27), (.34, .31)], st, "root"); c = b + V(0, .72, 0); s.ball(c, V(.25, .31, .25), fl, "root"); s.lathe(b, [(.33, .30), (.40, .20)], br, "root")
    for a, d in around(8, .39): P = [b + V(a * .28, .34, d * .28), b + V(a * .36, .70, d * .36), b + V(a * .28, 1.06, d * .28)]; s.limb(P[0], P[1], .020, .018, br, "root"); s.limb(P[1], P[2], .018, .018, br, "root")
    [s.ring(b + V(0, y, 0), r, .016, br, "root") for y, r in ((.70, .355), (1.04, .295))]; s.lathe(b, [(1.04, .40), (1.09, .36), (1.24, .20), (1.44, .07), (1.52, .02)], rf, "root"); s.ring(b + V(0, 1.60, 0), .07, .014, br, "root", R=rot((0, 0, 1), 90)); s.lit += [(c, .45, .45)]; return s, dict(voxel=.0115, faces=17000)
def kerb():
    """The side of a bridge: low enough to step over, with three arches for the river. Runs along Z, eleven units long."""
    s = Prop(2.6, floor=-.42); st, tr = s.mat((.62, .56, .49), STONE), s.mat((.50, .45, .40), STONE); s.bricks = {st: (.085, .20)}; k = 2.6; hump = lambda z: .30 * (lambda t: t * t * (3 - 2 * t))(np.clip((7.0 - np.abs(z * k)) / 4.0, 0, 1))
    def side(p): top = (hump(p[:, 2]) + .10) / k; return np.maximum(np.maximum(np.abs(p[:, 0]) - .055, np.abs(p[:, 2]) - 2.18), np.maximum(p[:, 1] - top, -.42 - p[:, 1]))
    s.add(side, V(-.1, -.42, -2.2), V(.1, .2, 2.2), st, "root", .004)
    def cap(p): top = (hump(p[:, 2]) + .13) / k; d = np.stack([np.abs(p[:, 0]) - .085, np.abs(p[:, 2]) - 2.20, np.abs(p[:, 1] - top) - .020], 1); j = np.abs(p[:, 2] / .20 - np.rint(p[:, 2] / .20)) * .20; return np.linalg.norm(np.maximum(d + .01, 0), axis=1) + np.minimum((d + .01).max(1), 0) - .01 + .010 * np.clip(1 - j / .012, 0, 1)
    s.add(cap, V(-.1, .0, -2.22), V(.1, .2, 2.22), tr, "root", .004)
    for z in (-1.02, 0, 1.02): y0 = -.13; s.add(lambda p, z=z: np.maximum(np.hypot((p[:, 2] - z) / .40, (p[:, 1] - y0) / .205) - 1, y0 * 3 - p[:, 1]) * .2, V(-.2, -.42, z - .45), V(.2, .15, z + .45), st, "root", .004, cut=True)
    return s, dict(voxel=.0105, faces=6000)

# ---------------------------------------------------------------- the two sides
SIDE = {0: dict(stone=(.78, .69, .55), dark=(.60, .50, .39), metal=(.74, .52, .24), roof=(.29, .42, .36), cloth=(.82, .43, .11), fire=GOLD), 1: dict(stone=(.43, .41, .52), dark=(.29, .27, .37), metal=(.42, .42, .52), roof=(.22, .16, .34), cloth=(.36, .16, .60), fire=VIOLET)}
def gate(team):
    """Behind each Great Lantern: Dawn's rising sun, Dusk's horned moon."""
    t = SIDE[team]; s = Prop(3.4); st, tr, br, fl, rf = s.mat(t["stone"], STONE), s.mat(t["dark"], STONE), s.mat(t["metal"], METAL), s.mat(t["fire"], GLOW, glow=3.0), s.mat(t["roof"], METAL, rough=.55, metal=.35); X = rot((0, 0, 1), 90); s.bricks = {tr: (.11, .22)}; c = V(0, 1.12, 0)
    s.slab(V(0, .02, 0), V(.42, .13, 1.30), tr, "root", bevel=.02); s.slab(V(.08, .17, 0), V(.32, .06, 1.12), st, "root", bevel=.02)
    if team == 0:
        s.ring(c, .80, .135, st, "root", R=X); [s.limb(c + V(0, np.sin(a) * .68, np.cos(a) * .68), c + V(0, np.sin(a) * .94, np.cos(a) * .94), .012, .012, st, "root", .012, cut=True) for a in np.linspace(0, 2 * np.pi, 25)[:24]]; s.ring(c + V(.10, 0, 0), .80, .030, br, "root", R=X); s.ring(c, .655, .022, br, "root", R=X)
        for i, a in enumerate(np.linspace(-.35, np.pi + .35, 13)): d = V(0, np.sin(a), np.cos(a)); s.limb(c + d * .93, c + d * (1.32 if i % 2 == 0 else 1.13), .062, .012, br, "root", .01); s.ball(c + d * .93, .05, br, "root")
        [s.slab(V(0, .42, z), V(.20, .32, .17), tr, "root", bevel=.02) for z in (-.86, .86)]; [s.limb(c + V(0, np.sin(a) * .64, np.cos(a) * .64), c + V(0, np.sin(a) * .20, np.cos(a) * .20), .012, .012, br, "root") for a in np.linspace(0, 2 * np.pi, 13)[:12]]; s.ring(c, .20, .022, br, "root", R=X); s.ball(c, V(.10, .165, .165), fl, "root"); s.lit = [(c, .25, .30)]
    else:
        def moon(p): q = p - c; l = np.hypot(q[:, 1], q[:, 2]); l2 = np.hypot(q[:, 1] - .30, q[:, 2]); d = np.maximum(l - .92, .74 - l2); return np.hypot(np.maximum(d + .05, 0), np.maximum(np.abs(q[:, 0]) - .10, 0)) - .05 + np.minimum(np.maximum(d, np.abs(q[:, 0]) - .15), 0) * .5
        s.add(moon, c - V(.3, 1.1, 1.1), c + V(.3, 1.1, 1.1), st, "root", .01); [s.limb(c + V(0, np.sin(a) * .88, np.cos(a) * .88), c + V(0, np.sin(a) * k, np.cos(a) * k), .055, .006, br, "root", .01) for a, k in ((3.5, 1.22), (3.9, 1.14), (5.9, 1.22), (5.5, 1.14), (3.1, 1.30), (6.32, 1.30))]
        [s.limb(V(0, .15, z), V(0, .62, z * .82), .13, .10, tr, "root") for z in (-.62, .62)]; h = c + V(0, .16, 0); s.limb(c + V(0, -.60, 0), h - V(0, .34, 0), .030, .022, br, "root"); s.lathe(h, [(-.34, .05), (-.24, .15), (-.20, .16)], br, "root"); s.ball(h, V(.13, .20, .13), fl, "root"); [s.limb(h + V(a * .16, -.22, b * .16), h + V(a * .05, .34, b * .05), .014, .010, br, "root") for a, b in around(6)]; s.limb(h + V(0, .30, 0), h + V(0, .62, 0), .035, .004, rf, "root"); s.lit = [(h, .25, .30)]
    [s.lathe(V(.20, .10, z), [(0, .17), (.10, .13), (.42, .11), (.50, .17), (.56, .18)], st, "root") for z in (-1.12, 1.12)]; [s.ball(V(.20, .76, z), V(.10, .15, .10), fl, "root") for z in (-1.12, 1.12)]; s.lit += [(V(.2, .72, z), .14, .5) for z in (-1.12, 1.12)]; return s, dict(voxel=.0105, faces=17000)
def wall(team):
    """One stretch of the low wall around a base, with a lamp at its end. Three units long."""
    t = SIDE[team]; s = Prop(2.0); st, tr, br, fl, rf = s.mat(t["stone"], STONE), s.mat(t["dark"], STONE), s.mat(t["metal"], METAL), s.mat(t["fire"], GLOW, glow=3.6), s.mat(t["roof"], METAL, rough=.55, metal=.35); s.bricks = {st: (.12, .24)}
    s.slab(V(0, .20, 0), V(.13, .32, .78), st, "root", bevel=.012); s.slab(V(0, .54, 0), V(.17, .035, .80), tr, "root", bevel=.014); s.slab(V(0, .36, -.80), V(.20, .48, .20), tr, "root", bevel=.02); s.slab(V(0, .86, -.80), V(.24, .035, .24), st, "root", bevel=.014); b = V(0, .90, -.80)
    if team == 0: [s.ball(V(0, .57, z), V(.075, .10, .13), st, "root") for z in (-.35, .0, .35)]; s.lathe(b, [(.36, .20), (.39, .18), (.48, .09), (.54, .025)], rf, "root")
    else: [s.limb(V(0, .55, z), V(0, .82, z), .055, .006, tr, "root") for z in (-.42, -.14, .14, .42)]; s.lathe(b, [(.36, .19), (.40, .15), (.58, .06), (.80, .008)], rf, "root")
    s.ball(b + V(0, .18, 0), V(.105, .15, .105), fl, "root"); [s.limb(b + V(a * .15, 0, c * .15), b + V(a * .165, .37, c * .165), .014, .014, br, "root") for a, c in around(4, .785)]; s.lit = [(b + V(0, .16, 0), .18, .5)]; return s, dict(voxel=.0098, faces=3000)

ALL = {f.__name__: (f, None) for f in (mill, mill_sails, kiln, window, weather, weather_cups, stagtree, butts, bell, boat, lamphouse, briar, lotus, source, kerb)}
ALL.update({f"pillar{k}": (pillar, k) for k in range(3)}); ALL.update({f"{n}{t}": (f, t) for n, f in (("gate", gate), ("wall", wall)) for t in (0, 1)})
def job(k):
    f, a = ALL[k]; s, o = f() if a is None else f(a); return k, s.build(f"{OUT}/{k}.bin", hi=False, **o)
if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    with ProcessPoolExecutor(6) as ex:
        for k, r in ex.map(job, sys.argv[1:] or list(ALL)): print("sculpted", k, r, flush=True)
