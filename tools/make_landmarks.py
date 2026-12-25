"""Sculpts the places on the map: ten corners of the city, the gates and walls of the two pizzerias, and what stands around the boss pits.
They face +X and are sculpted at hand size; size scales the finished mesh. view/landmarks.gd loads and places them.
uv run --with numpy --with scipy --with scikit-image --with fast-simplification python tools/make_landmarks.py [key ...]"""
import os, sys, json, struct
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from concurrent.futures import ProcessPoolExecutor
from sculpt_lib import *
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "art", "landmarks")
CREAM = (1.0, .80, .48)      # lamplight
FIRE = (1.0, .42, .10)
X, Y, Z = (1, 0, 0), (0, 1, 0), (0, 0, 1)
AROUND = lambda n, o=0.0: [(np.cos(o + i * 2 * np.pi / n), np.sin(o + i * 2 * np.pi / n)) for i in range(n)]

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
    def well(s, o, y0, y1, r, m):
        """Cuts an upright round hole."""
        s.add(lambda p: np.maximum(np.hypot(p[:, 0] - o[0], p[:, 2] - o[2]) - r, np.abs(p[:, 1] - o[1] - (y0 + y1) / 2) - (y1 - y0) / 2), o + V(-r, y0, -r), o + V(r, y1, r), m, "root", .004, cut=True)
    def octagon(s, y0, y1, r, m, n=8):
        def fn(p):
            a = np.arctan2(p[:, 2], p[:, 0]); l = np.hypot(p[:, 0], p[:, 2]); w = 2 * np.pi / n; q = (a + w / 2) % w - w / 2; d = np.maximum(l * np.cos(q) - r, np.abs(p[:, 1] - (y0 + y1) / 2) - (y1 - y0) / 2); return d
        s.add(fn, V(-r * 1.1, y0, -r * 1.1), V(r * 1.1, y1, r * 1.1), m, "root", .01)

# ---------------------------------------------------------------- the hill
def glaze(s, c, m=None): return s.mat(c, LEATHER, rough=.16)
def awning(s, o, w, d, drop, a, b, n=8, R=None):
    """A striped cloth sloping toward +X from o, w wide (along Z)."""
    M = np.eye(3) if R is None else R
    for i in range(n): z = (i + .5 - n / 2) * w / n; s.limb(o + M @ V(0, 0, z), o + M @ V(d, -drop, z), w / n * .20, w / n * .20, a if i % 2 else b, "root", .003, flat=(1, 1, 1)); s.slab(o + M @ V(d * .5, -drop * .5, z), V(np.hypot(d, drop) * .5, .012, w / n * .5), a if i % 2 else b, "root", .003, R=M @ rot(Z, -np.degrees(np.arctan2(drop, d))), bevel=.004); s.slab(o + M @ V(d, -drop - .035, z), V(.010, .045, w / n * .46), a if i % 2 else b, "root", .003, R=M, bevel=.008)
def lemon(s, c, r, ye, gr, R=None):
    M = np.eye(3) if R is None else R; s.ball(c, V(r * 1.18, r, r), ye, "root", .02, M); s.ball(c + M @ V(r * 1.12, 0, 0), V(r * .30, r * .26, r * .26), ye, "root", r * .3, M); s.ball(c - M @ V(r * 1.08, 0, 0), V(r * .22, r * .20, r * .20), ye, "root", r * .3, M); s.ball(c - M @ V(r * 1.25, -r * .25, -r * .25), V(r * .45, r * .05, r * .22), gr, "root", .004, M @ rot(Z, 25))
def funicular():
    """The little train up the hill, stepped like the street it saves you from climbing."""
    s = Prop(3.0); tu, tr, ir, ye, cr, win, wd, fl, br = s.mat((.80, .62, .38), STONE), s.mat((.42, .40, .40), STONE), s.mat((.22, .22, .24), METAL), glaze(s, (.96, .60, .10)), glaze(s, (.96, .92, .80)), s.mat((1.0, .82, .52), GLOW, glow=1.5), s.mat((.40, .26, .15), WOOD), s.mat(CREAM, GLOW, glow=4.0), s.mat((.76, .56, .26), METAL)
    s.bricks = {tu: (.10, .22)}; up = 24; S = rot(X, -up); base = V(0, .42, 0); q = lambda x, y, z: base + S @ V(x, y, z)      # runs along Z, climbing to -Z... its side faces the street
    def ramp(p): t = (p - base) @ S; return np.maximum(np.maximum(np.abs(p[:, 0]) - .36, np.abs(p[:, 2]) - 1.02), np.maximum(t[:, 1] + .03, -.12 - p[:, 1])) * .9
    s.add(ramp, V(-.4, -.12, -1.1), V(.4, 1.1, 1.1), tu, "root", .006); [s.limb(V(-.5, .10, z), V(.5, .10, z), r, r, tu, "root", .004, cut=True) for z, r in ((-.68, .24), (-.12, .17), (.34, .09))]
    [s.slab(q(x, .0, 0), V(.028, .030, 1.06), ir, "root", R=S, bevel=.006) for x in (-.22, .22)]; [s.slab(q(0, -.03, z), V(.33, .022, .035), wd, "root", R=S, bevel=.006) for z in np.linspace(-1.0, 1.0, 13)]; s.limb(q(0, .03, -1.05), q(0, .03, .2), .012, .012, ir, "root")
    for i in range(3):      # three cabins, each a step above the last
        z = .50 - .42 * i; f = q(0, 0, z)[1] + .12; c = V(0, f, z); s.slab(c + V(0, .02, 0), V(.27, .10, .205), ye, "root", .004, bevel=.03); s.slab(c + V(0, .26, 0), V(.265, .17, .20), ye, "root", .004, bevel=.03); s.slab(c + V(0, .455, 0), V(.29, .030, .215), cr, "root", .004, bevel=.02); s.slab(c + V(0, .115, 0), V(.280, .012, .207), cr, "root", .003, bevel=.004)
        for sg in (1, -1): [s.slab(c + V(sg * .262, .285, dz), V(.010, .095, .070), win, "root", .002, bevel=.02) for dz in (-.092, .092)]; [s.slab(c + V(sg * .275, .285, dz), V(.007, .11, .012), cr, "root", .002, bevel=.004) for dz in (-.175, 0, .175)]
    f = q(0, 0, .50)[1] + .12; s.slab(V(0, f + .285, .705), V(.18, .095, .012), win, "root", .002, bevel=.02); [s.ball(V(x, f + .02, .715), V(.035, .035, .02), fl, "root") for x in (-.17, .17)]; [s.limb(q(x, .05, z), q(x * 1.18, .05, z), .055, .055, ir, "root") for x in (-.22, .22) for z in (.62, .30, -.10, -.42)]
    for sg in (1, -1): s.slab(V(.52 * sg, .02, .86), V(.12, .14, .16), tr, "root", bevel=.02)
    s.limb(V(.46, .0, .92), V(.46, 1.18, .92), .024, .018, ir, "root"); s.ball(V(.46, 1.26, .92), V(.075, .085, .075), fl, "root"); s.lathe(V(.46, 1.31, .92), [(0, .085), (.05, .03)], ir, "root"); s.slab(V(.48, .80, .92), V(.012, .11, .20), glaze(s, (.10, .32, .58)), "root", bevel=.02); s.slab(V(.492, .80, .92), V(.006, .025, .15), cr, "root", bevel=.004)
    s.lit = [(V(.3, .8, .4), .4, .12), (V(.46, 1.2, .92), .15, .5)]; return s, dict(voxel=.0100, faces=20000)
def friggitoria():
    """Fried things, by the bucket. The pan came first and the shop was built round it."""
    s = Prop(2.9); cu, ir, oil, st, fl, do, wd, wh, red, cr = s.mat((.80, .42, .20), METAL, rough=.28), s.mat((.16, .15, .16), METAL), s.mat((.92, .56, .10), LEATHER, rough=.06), s.mat((.46, .43, .42), STONE), s.mat(FIRE, GLOW, glow=4.5), s.mat((.90, .60, .26), LEATHER, rough=.6), s.mat((.46, .30, .17), WOOD), glaze(s, (.96, .95, .92)), s.mat((.84, .16, .10), CLOTH), s.mat((.96, .92, .82), CLOTH); g = np.random.default_rng(5)
    s.blocks = {st: (.10, 20, .6)}; s.octagon(-.12, .10, .82, st); s.lathe(V(0, .08, 0), [(0, .52), (.24, .50), (.28, .53)], st, "root")
    [s.slab(V(a * .50, .20, b * .50), V(.10, .09, .13), st, "root", R=turn(a, b), cut=True) for a, b in around(6)]; [s.ball(V(a * .44, .17, b * .44), V(.07, .07, .11), fl, "root", .02, turn(a, b)) for a, b in around(6)]
    p = V(0, .36, 0); prof = [(0, .44), (.05, .58), (.16, .74), (.30, .83), (.36, .86)]; s.lathe(p, prof, cu, "root")
    def inner(q): l = np.hypot(q[:, 0], q[:, 2]); return np.maximum(l - np.interp(q[:, 1] - p[1], [h + .04 for h, _ in prof], [r - .04 for _, r in prof]), .40 - q[:, 1]) * .8
    s.add(inner, V(-.9, .38, -.9), V(.9, .9, .9), cu, "root", .004, cut=True); s.lathe(p, [(.10, .60), (.245, .775)], oil, "root"); s.ring(p + V(0, .36, 0), .86, .022, cu, "root")
    for sg in (1, -1): c = p + V(0, .30, sg * .90); [s.limb(c + V(np.cos(t) * .13, .0, sg * np.sin(t) * .13), c + V(np.cos(t + .45) * .13, 0, sg * np.sin(t + .45) * .13), .026, .026, ir, "root") for t in np.linspace(0, np.pi - .45, 6)]
    for i, (a, b) in enumerate(around(9, .2)): r = .50 if i % 3 else .22; c = p + V(a * r, .275, b * r); s.ball(c, V(.155, .070, .105), do, "root", .004, turn(np.cos(i * 2.1), np.sin(i * 2.1))); [s.ball(c + V(*(g.uniform(-1, 1, 3) * (.09, .0, .06))) + V(0, .060, 0), .022, do, "root", .012) for _ in range(4)]
    [s.ball(p + V(np.cos(t) * r, .25, np.sin(t) * r), g.uniform(.012, .030), oil, "root", .004) for t, r in zip(g.uniform(0, 6.28, 40), g.uniform(.1, .74, 40))]
    a, b = p + V(-.20, .26, .30), V(-.95, 1.55, .55); s.limb(a, b, .028, .024, ir, "root"); s.ring(a, .15, .016, ir, "root", R=rot(X, 12)); [s.limb(a + V(-.14, 0, z), a + V(.14, 0, z), .007, .007, ir, "root", .002) for z in (-.09, -.045, 0, .045, .09)]
    for sg in (1, -1): s.limb(V(-.62, .05, sg * .66), V(-.62, 1.75, sg * .66), .040, .034, wd, "root")
    s.limb(V(-.62, 1.70, -.70), V(-.62, 1.70, .70), .034, .034, wd, "root"); awning(s, V(-.66, 1.80, 0), 1.56, .62, .26, red, cr, 8); s.slab(V(-.60, 1.42, 0), V(.022, .13, .46), wh, "root", bevel=.03); [s.ball(V(-.572, 1.42, z), V(.012, .050, .075), do, "root", .003) for z in (-.28, 0, .28)]
    [s.lamp(V(-.10, 1.52, z), .075, ir, s.mat(CREAM, GLOW, glow=4.0)) for z in (-.60, .60)]; k = V(.74, .10, .74); s.lathe(k, [(0, .10), (.16, .13)], s.mat((.94, .88, .72), CLOTH), "root"); [s.ball(k + V(np.cos(t) * .06, .18, np.sin(t) * .06), V(.05, .035, .05), do, "root") for t in range(5)]
    s.lit += [(V(a * .5, .18, b * .5), .16, .6) for a, b in around(6)]; return s, dict(voxel=.0105, faces=20000)
def majolica():
    """A corner of a tiled cloister: painted pillars, a vine overhead, a bench nobody gives up."""
    s = Prop(2.7); wh, bl, ye, gr, st, wd, lf, le = glaze(s, (.94, .92, .84)), glaze(s, (.10, .30, .62)), glaze(s, (.95, .72, .16)), glaze(s, (.16, .46, .28)), s.mat((.72, .62, .48), STONE), s.mat((.44, .29, .17), WOOD), s.mat((.22, .42, .13), HAIR), s.mat((1.0, .82, .12), LEATHER, rough=.4); g = np.random.default_rng(12); s.bricks = {st: (.12, .26)}
    s.slab(V(0, .0, 0), V(.92, .10, 1.02), st, "root", bevel=.02); [s.slab(V(x, .104, z), V(.075, .008, .075), bl if (i + j) % 2 else wh, "root", .002, bevel=.004) for i, x in enumerate(np.linspace(-.80, .80, 11)) for j, z in enumerate(np.linspace(-.88, .88, 12))]
    P = [(x, z) for x in (-.68, .62) for z in (-.78, 0, .78)]
    for x, z in P:
        o = V(x, .10, z); s.lathe(o, [(0, .17), (.10, .17), (.12, .13)], st, "root")
        def oct_(p, o=o): a = np.arctan2(p[:, 2] - o[2], p[:, 0] - o[0]); l = np.hypot(p[:, 0] - o[0], p[:, 2] - o[2]) * np.cos((a + np.pi / 8) % (np.pi / 4) - np.pi / 8); return np.maximum(l - .105, np.abs(p[:, 1] - .72) - .56)
        s.add(oct_, o + V(-.13, 0, -.13), o + V(.13, 1.3, .13), wh, "root", .004)
        for k in range(7): y = .24 + k * .15; a0 = k * .8; [s.ball(o + V(np.cos(a0 + t) * .102, y + .024 * t, np.sin(a0 + t) * .102), V(.030, .034, .030), (ye, gr, bl)[(k + j) % 3], "root", .003) for j, t in enumerate(np.linspace(0, 6.28, 8)[:7])]
        [s.ring(o + V(0, y, 0), .106, .012, bl, "root") for y in (.16, 1.17)]; s.slab(o + V(0, 1.24, 0), V(.16, .05, .16), st, "root", bevel=.02)
    [s.limb(V(x, 1.43, -1.02), V(x, 1.43, 1.02), .040, .040, wd, "root") for x in (-.68, .62)]; [s.limb(V(-.92, 1.50, z), V(.86, 1.50, z), .030, .030, wd, "root") for z in np.linspace(-.9, .9, 7)]
    for i in range(46): x, z = g.uniform(-.85, .80), g.uniform(-.95, .95); s.ball(V(x, 1.56 + g.uniform(-.03, .06), z), V(g.uniform(.09, .15), .045, g.uniform(.08, .13)), lf, "root", .012, rot(g.normal(size=3), 25))
    [lemon(s, V(x, 1.42, z), .055, le, lf, rot(Z, -80)) for x, z in zip(g.uniform(-.75, .75, 12), g.uniform(-.9, .9, 12))]
    for z in (-.39, .39): s.slab(V(.62, .27, z), V(.13, .17, .27), wh, "root", bevel=.02); s.slab(V(.62, .455, z), V(.16, .022, .29), bl, "root", bevel=.01); [s.slab(V(.752, .28, z + dz), V(.006, .11, .075), (ye, gr, bl)[j], "root", .002, bevel=.02) for j, dz in enumerate((-.17, 0, .17))]; [s.ball(V(.762, .28, z + dz), V(.008, .05, .035), wh, "root", .002) for dz in (-.17, 0, .17)]
    c = V(0, .10, 0); s.lathe(c, [(0, .13), (.30, .07), (.34, .24), (.40, .27)], wh, "root"); s.lathe(c, [(.36, .20), (.395, .235)], s.mat((.20, .62, .70), LEATHER, rough=.05), "root"); s.ring(c + V(0, .40, 0), .265, .020, bl, "root"); return s, dict(voxel=.0098, faces=24000)
def limonata():
    """A lemonade stand in the shape of its only argument."""
    s = Prop(2.8); ye, gr, wd, ir, wh, cl, cr, fl, st, dk = s.mat((.98, .78, .10), LEATHER, rough=.45), s.mat((.20, .46, .16), LEATHER, rough=.5), s.mat((.50, .32, .18), WOOD), s.mat((.76, .56, .28), METAL), glaze(s, (.97, .96, .92)), s.mat((.20, .52, .26), CLOTH), s.mat((.97, .95, .86), CLOTH), s.mat(CREAM, GLOW, glow=3.0), s.mat((.56, .53, .50), STONE), s.mat((.10, .07, .05), WOOD); g = np.random.default_rng(3)
    s.octagon(-.12, .08, .84, st); s.ball(V(0, .86, 0), V(.66, .80, .66), ye, "root"); s.ball(V(0, 1.66, 0), V(.17, .16, .17), ye, "root", .14); s.lathe(V(0, .02, 0), [(0, .52), (.14, .54)], wd, "root")
    [s.ball(V(np.cos(a) * np.sin(b) * .66, .86 + np.cos(b) * .80, np.sin(a) * np.sin(b) * .66), .020, ye, "root", .012, cut=True) for a, b in zip(g.uniform(0, 6.28, 110), np.arccos(g.uniform(-.6, .95, 110)))]
    s.limb(V(0, 1.76, 0), V(.05, 2.02, .04), .045, .035, wd, "root"); [s.ball(V(.04 + a * .26, 1.96 + .02 * i, b * .26), V(.25, .028, .12), gr, "root", .006, turn(a, b) @ rot(Z, -14)) for i, (a, b) in enumerate(around(3, .5))]
    s.slab(V(.55, .92, 0), V(.32, .24, .36), ye, "root", .01, cut=True, bevel=.10); s.slab(V(.26, .92, 0), V(.02, .26, .38), dk, "root", bevel=.01); s.slab(V(.62, .66, 0), V(.17, .025, .46), wd, "root", bevel=.012); s.slab(V(.60, .40, 0), V(.030, .25, .40), wd, "root", bevel=.012); [s.slab(V(.632, .40, z), V(.010, .24, .035), cl, "root", bevel=.004) for z in np.linspace(-.32, .32, 5)]
    awning(s, V(.46, 1.40, 0), .96, .46, .16, cl, cr, 7); [s.limb(V(.74, .68, z), V(.88, 1.24, z), .016, .016, ir, "root") for z in (-.44, .44)]
    for z in (-.30, -.12): s.lathe(V(.66, .685, z), [(0, .035), (.10, .045), (.105, .040)], wh, "root"); s.ball(V(.66, .79, z), V(.035, .02, .035), ye, "root")
    s.lathe(V(.66, .685, .20), [(0, .07), (.05, .10), (.16, .09), (.22, .05), (.26, .06)], wh, "root"); s.ring(V(.66, .81, .33), .045, .012, wh, "root", R=rot(Z, 90) @ rot(X, 90)); s.lamp(V(.60, 1.28, .0), .070, ir, fl)
    for x, z in ((.30, -.86), (-.10, .92)): s.slab(V(x, .12, z), V(.17, .12, .13), wd, "root", R=rot(Y, x * 60), bevel=.01); [lemon(s, V(x, .26, z) + V(*(g.uniform(-1, 1, 3) * (.10, .02, .07))), .055, ye, gr, rot(g.normal(size=3), 90)) for _ in range(7)]
    s.lit.append((V(.5, 1.1, 0), .3, .25)); return s, dict(voxel=.0102, faces=20000)
# ---------------------------------------------------------------- the seafront
def castle():
    """A small stubborn castle that has seen off everyone but the pigeons."""
    s = Prop(3.1); tu, tr, dk, wd, ir, fl, cl, cr, win = s.mat((.84, .67, .42), STONE), s.mat((.66, .50, .31), STONE), s.mat((.42, .40, .40), STONE), s.mat((.36, .22, .13), WOOD), s.mat((.20, .19, .20), METAL), s.mat(FIRE, GLOW, glow=4.0), s.mat((.14, .40, .66), CLOTH), s.mat((.95, .90, .76), CLOTH), s.mat(CREAM, GLOW, glow=2.2); s.blocks = {tu: (.095, 24, .5)}; s.bricks = {tr: (.095, .20)}
    g = np.random.default_rng(6); [s.ball(V(a * .78, -.02, b * .78), V(.24, .15, .20) * g.uniform(.7, 1.2), dk, "root", .02, turn(a, b)) for a, b in around(11)]; s.lathe(V(0, -.10, 0), [(0, .80), (.30, .68), (.34, .70)], dk, "root")
    def tower_(o, h, r):
        s.lathe(o, [(0, r * 1.18), (h * .35, r), (h, r * .97)], tu, "root"); [s.ball(o + V(a * r * 1.0, h - .02, b * r * 1.0), V(r * .16, .07, r * .10), tu, "root", .006, turn(a, b)) for a, b in around(12)]; s.lathe(o, [(h, r * 1.16), (h + .10, r * 1.20)], tu, "root"); [s.slab(o + V(a * r * 1.10, h + .16, b * r * 1.10), V(r * .11, .075, r * .19), tu, "root", R=turn(a, b), bevel=.012) for a, b in around(8, .2)]; s.well(o, h + .06, h + .20, r * .95, tu)
        [s.slab(o + V(a * r * .98, h * y, b * r * .98), V(.05, .075, .026), win, "root", R=turn(a, b), bevel=.02) for a, b, y in ((np.cos(.5), np.sin(.5), .74), (np.cos(-.6), np.sin(-.6), .56), (np.cos(.1), np.sin(.1), .42))]
    tower_(V(-.08, .18, -.34), 1.32, .33); tower_(V(-.12, .18, .42), .92, .27); s.slab(V(.10, .44, .06), V(.24, .34, .36), tr, "root", bevel=.01); [s.slab(V(.32, .82, z), V(.035, .06, .06), tr, "root", bevel=.01) for z in (-.24, -.04, .16, .36)]
    s.slab(V(.33, .36, .08), V(.05, .20, .13), wd, "root", bevel=.02); s.ball(V(.33, .56, .08), V(.05, .13, .13), wd, "root", .004); [s.slab(V(.385, y, .08), V(.008, .014, .12), ir, "root", bevel=.004) for y in (.28, .44, .58)]; s.slab(V(.56, .17, .08), V(.26, .025, .13), wd, "root", bevel=.01)
    f = V(-.08, 1.62, -.34); s.limb(f, f + V(0, .62, 0), .018, .012, wd, "root"); [s.slab(f + V(.02 * np.sin(k), .52 - .02 * k, .06 + .075 * k), V(.008, .10 - .006 * k, .042), cl if k % 2 else cr, "root", .004, bevel=.004) for k in range(5)]
    for z in (-.20, .36): s.lamp(V(.42, .72, z), .055, ir, fl)
    return s, dict(voxel=.0108, faces=22000)
def campanile():
    """Rings the hour, more or less."""
    s = Prop(3.0); tu, tr, wh, bz, ye, gr, wd, dk, win = s.mat((.86, .66, .40), STONE), s.mat((.60, .55, .50), STONE), s.mat((.95, .88, .72), STONE), s.mat((.74, .54, .24), METAL, rough=.3), glaze(s, (.95, .72, .14)), glaze(s, (.12, .42, .30)), s.mat((.34, .22, .13), WOOD), s.mat((.09, .07, .06), WOOD), s.mat(CREAM, GLOW, glow=2.2); s.bricks = {tu: (.085, .19)}
    s.slab(V(0, .0, 0), V(.52, .12, .52), tr, "root", bevel=.02); s.slab(V(0, .60, 0), V(.38, .56, .38), tu, "root", bevel=.01); [s.slab(V(0, y, 0), V(.44, .030, .44), wh, "root", bevel=.012) for y in (.15, 1.18, 1.82)]; s.slab(V(0, 1.50, 0), V(.34, .32, .34), tu, "root", bevel=.01)
    for ax in (0, 1):
        R = rot(Y, 90 * ax); s.slab(V(0, 1.44, 0), V(.5, .17, .15) if ax == 0 else V(.15, .17, .5), tu, "root", cut=True, bevel=.004); s.limb(R @ V(-.5, 1.61, 0), R @ V(.5, 1.61, 0), .15, .15, tu, "root", .004, cut=True)
    [s.slab(V(a * .37, y, b * .37), V(.03, .10, .055), win, "root", R=turn(a, b), bevel=.02) for a, b in around(4)[1:] for y in (.72,)]; [s.slab(V(a * .385, .72, b * .385), V(.012, .125, .080), wh, "root", R=turn(a, b), bevel=.01) for a, b in around(4)[1:]]
    for a, e in around(4):                                                                                             # a clock on every side: twenty past seven, for ever
        T = turn(a, e); P = lambda x, y, z: V(0, .98, 0) + T @ V(x, y, z)
        s.lathe(P(.36, 0, 0), [(0, .140), (.050, .140), (.054, .02)], wh, "root", R=T @ rot(Z, -90)); s.ring(P(.41, 0, 0), .140, .018, bz, "root", R=T @ rot(Z, 90))
        [s.ball(P(.412, .108 * np.cos(h), .112 * np.sin(h)), (.014 if i % 3 else .019), dk, "root", .002) for i, h in enumerate(np.linspace(0, 2 * np.pi, 13)[:12])]
        s.limb(P(.416, 0, 0), P(.420, -.050, .092), .016, .011, dk, "root", .003); s.limb(P(.416, 0, 0), P(.420, -.060, -.036), .018, .013, dk, "root", .003)
    b = V(0, 1.34, 0); s.lathe(b, [(0, .135), (.03, .12), (.12, .085), (.18, .07), (.21, .03)], bz, "root"); s.well(b, -.03, .08, .09, bz); s.ball(b + V(0, -.01, 0), .030, dk, "root"); s.limb(V(0, 1.58, -.36), V(0, 1.58, .36), .025, .025, wd, "root")
    c = V(0, 1.85, 0); s.octagon(1.84, 1.98, .30, wh); prof = [(.13 + np.sin(t) * .36, .30 * np.cos(t) + .01) for t in np.linspace(0, 1.45, 8)]; s.lathe(c, prof, ye, "root"); [s.limb(c + V(a * prof[i][1], prof[i][0], e * prof[i][1]), c + V(a * prof[i + 1][1], prof[i + 1][0], e * prof[i + 1][1]), .020, .018, gr, "root", .003) for a, e in around(8, .39) for i in range(7)]; s.lathe(c, [(.47, .06), (.56, .05), (.60, .07), (.70, .015)], wh, "root"); s.limb(c + V(0, .66, 0), c + V(0, .86, 0), .010, .008, bz, "root"); s.ball(c + V(0, .76, 0), .026, bz, "root")
    [s.lathe(V(a * .38, 1.84, e * .38), [(0, .045), (.05, .05), (.12, .015)], wh, "root") for a, e in around(4, .785)]; s.slab(V(.40, .30, 0), V(.03, .18, .10), wd, "root", bevel=.01); return s, dict(voxel=.0100, faces=20000)
def lighthouse():
    """Leads every boat home, and most of the scooters."""
    s = Prop(2.7); wh, red, st, ir, fl, wd, bl = glaze(s, (.95, .93, .88)), glaze(s, (.82, .16, .12)), s.mat((.50, .48, .48), STONE), s.mat((.18, .18, .20), METAL), s.mat((1.0, .86, .50), GLOW, glow=5.0), s.mat((.30, .18, .11), WOOD), s.mat((.92, .46, .10), CLOTH); g = np.random.default_rng(2); s.blocks = {st: (.11, 18, .7)}
    s.octagon(-.12, .12, .74, st); r = lambda y: .40 - .13 * y; Y_ = np.linspace(.10, 1.60, 7)
    for i in range(6): s.lathe(V(0, 0, 0), [(Y_[i], r(Y_[i])), (Y_[i + 1], r(Y_[i + 1]))], red if i % 2 else wh, "root", .002)
    s.lathe(V(0, 1.58, 0), [(0, .24), (.05, .33), (.09, .33)], ir, "root"); [s.limb(V(a * .31, 1.64, b * .31), V(a * .31, 1.80, b * .31), .010, .010, ir, "root") for a, b in around(12)]; [s.ring(V(0, y, 0), .31, .010, ir, "root") for y in (1.74, 1.80)]
    s.lathe(V(0, 1.66, 0), [(0, .13), (.34, .13)], fl, "root"); [s.limb(V(a * .16, 1.64, b * .16), V(a * .16, 2.02, b * .16), .013, .013, ir, "root") for a, b in around(8)]; s.lathe(V(0, 2.00, 0), [(0, .24), (.03, .23), (.15, .10), (.22, .03)], red, "root"); s.ball(V(0, 2.24, 0), .035, ir, "root")
    s.slab(V(.40, .32, 0), V(.045, .20, .10), wd, "root", bevel=.02); [s.slab(V(np.cos(t) * (r(y) + .0), y, np.sin(t) * r(y)), V(.03, .055, .035), s.mat(CREAM, GLOW, glow=2.4), "root", R=turn(np.cos(t), np.sin(t)), bevel=.012) for t, y in ((.5, .74), (-.4, 1.05), (.2, 1.34))]
    s.ring(V(.44, .70, -.02) * V(.9, 1, 1), .075, .024, bl, "root", R=rot(Z, 84)); [s.lathe(V(x, .10, z), [(0, .07), (.10, .085), (.20, .07)], wd, "root") for x, z in ((.30, .52), (.46, .42))]; s.lit = [(V(0, 1.85, 0), .4, .55)]; return s, dict(voxel=.0100, faces=15000)
# ---------------------------------------------------------------- by the river
def cornicello():
    """The biggest lucky horn in the city. Everybody touches it. Nobody admits it."""
    s = Prop(2.9); red, go, wh, st, fl, gr = s.mat((.86, .05, .04), LEATHER, rough=.10), s.mat((.92, .68, .24), METAL, rough=.22), s.mat((.90, .87, .82), STONE), s.mat((.46, .44, .45), STONE), s.mat((1.0, .62, .26), GLOW, glow=3.6), s.mat((.22, .44, .16), HAIR); s.blocks = {st: (.10, 18, .7)}
    s.octagon(-.12, .10, .80, st); s.octagon(.10, .20, .62, wh); s.octagon(.20, .52, .36, wh); s.octagon(.52, .59, .43, wh); s.slab(V(.355, .36, 0), V(.012, .09, .17), go, "root", bevel=.02)
    P = [V(.02 + .20 * np.sin(t * 4.6), 1.98 - t * 1.32, .16 * np.sin(t * 3.0 + .4) - .02) for t in np.linspace(0, 1, 26)]; W = [.255 * (1 - t) ** .62 * (1 if t > .04 else .9) + .020 for t in np.linspace(0, 1, 26)]
    P = [V(p[0], 2.62 - p[1] + .02, p[2]) for p in P]; [s.limb(P[i], P[i + 1], W[i], W[i + 1], red, "root", .03) for i in range(25)]      # fat end down in its crown, tip curling at the sky
    c = P[0]; s.lathe(V(c[0], .57, c[2]), [(0, .30), (.05, .33), (.10, .285), (.16, .30)], go, "root"); [s.ball(V(c[0] + a * .30, .76, c[2] + b * .30), V(.045, .085, .045), go, "root", .02) for a, b in around(9)]; [s.ball(V(c[0] + a * .315, .67, c[2] + b * .315), .030, red, "root") for a, b in around(9, .35)]
    for a, b in around(4, .785): o = V(a * .66, .10, b * .66); s.lathe(o, [(0, .10), (.12, .13), (.16, .13)], st, "root"); [s.ball(o + V(np.cos(t) * .06, .20, np.sin(t) * .06), V(.07, .05, .07), gr, "root", .02) for t in range(6)]
    for i, (a, b) in enumerate(around(10, .15)): o = V(a * .50, .20, b * .50); s.lathe(o, [(0, .022), (.05 + .02 * (i % 3), .020)], wh, "root"); s.ball(o + V(0, .09 + .02 * (i % 3), 0), V(.016, .030, .016), fl, "root"); s.lit.append((o + V(0, .1, 0), .12, .45))
    return s, dict(voxel=.0100, faces=15000)
def presepe():
    """A nativity scene that got out of hand: a cork mountain with a whole town in it, lights on, bread in the oven."""
    s = Prop(2.9); ck, dk, w1, w2, w3, rf, fl, wd, ms, em, wa = s.mat((.50, .35, .21), HAIR, rough=.95), s.mat((.13, .09, .07), STONE), s.mat((.92, .80, .58), CLOTH), s.mat((.86, .54, .36), CLOTH), s.mat((.74, .76, .70), CLOTH), s.mat((.66, .30, .18), WOOD), s.mat(CREAM, GLOW, glow=3.0), s.mat((.32, .20, .12), WOOD), s.mat((.24, .38, .13), HAIR), s.mat(FIRE, GLOW, glow=4.5), s.mat((.24, .56, .72), LEATHER, rough=.06); g = np.random.default_rng(9)
    for i in range(34): t = g.uniform(0, 6.28); h = g.uniform(0, 1) ** 1.3; r = (1 - h) * .78; s.ball(V(-.16 + np.cos(t) * r * .85, h * 1.36, np.sin(t) * r * 1.12), V(.24, .20, .24) * g.uniform(.7, 1.25) * (1.1 - .45 * h), ck, "root", .05)
    s.lathe(V(-.12, -.12, 0), [(0, .82), (.4, .66), (.9, .40), (1.45, .14)], ck, "root", .05, squash=(.9, 1.15), folds=11, amp=.05); [s.limb(V(-.05 + a * .72, .05, b * .85), V(-.12 + a * .16, 1.4, b * .16), .022, .012, ck, "root", .02, cut=True) for a, b in around(13, .2)]
    s.ball(V(.52, .26, .06), V(.36, .30, .36), ck, "root", .02, cut=True); s.ball(V(.26, .26, .06), V(.10, .27, .32), dk, "root"); s.ball(V(.42, .20, .06), V(.05, .05, .05), fl, "root"); s.lit = [(V(.44, .22, .06), .34, .55)]
    [s.limb(V(.68, -.05, z), V(.60, .54, z * .9 + .006), .030, .024, wd, "root") for z in (-.22, .34)]; s.limb(V(.60, .53, -.26), V(.60, .53, .38), .028, .028, wd, "root"); s.slab(V(.56, .60, .06), V(.16, .02, .34), rf, "root", R=rot(Z, -20), bevel=.008)
    for i, (x, y, z, w, h) in enumerate(((.34, .74, -.44, .13, .17), (.20, .92, .36, .14, .20), (.12, 1.14, -.14, .13, .20), (.52, .42, -.62, .13, .16), (.46, .50, .62, .13, .18), (.36, .72, .12, .11, .13), (-.02, 1.38, .10, .10, .16), (.10, 1.02, .66, .10, .14), (.08, .96, -.62, .10, .14))):
        m = (w1, w2, w3)[i % 3]; R = rot(Y, (z * -38)); c = V(x, y, z); s.slab(c, V(w * .85, h, w), m, "root", R=R, bevel=.006); [s.slab(c + R @ V(0, h + .035, sg * w * .50), V(w * 1.0, .014, w * .66), rf, "root", R=R @ rot(X, sg * 32), bevel=.006) for sg in (1, -1)]; [s.slab(c + R @ V(w * .86, dy, dz), V(.012, .032, .022), fl, "root", R=R, bevel=.004) for dy, dz in ((.35 * h, -.42 * w), (.35 * h, .42 * w), (-.40 * h, .42 * w))]; s.slab(c + R @ V(w * .86, -.55 * h, -.35 * w), V(.010, h * .36, .028), wd, "root", R=R, bevel=.004); s.lit.append((c + R @ V(w, 0, 0), .10, .12))
    for i in range(9): s.slab(V(.70 - .055 * i, .12 + .075 * i, .30 + .02 * i), V(.045, .02, .09), dk, "root", bevel=.006)
    W = [V(.30, .98, .10), V(.44, .66, -.12), V(.60, .34, -.24), V(.74, .02, -.34)]; [s.limb(W[i], W[i + 1], .035, .040, wa, "root", flat=(1, .5, 1)) for i in range(3)]; s.ball(V(.82, .0, -.40), V(.20, .03, .24), wa, "root"); [s.ball(V(x, y, z), V(.10, .05, .09), ms, "root", .02) for x, y, z in ((.60, .62, -.40), (.44, .92, .20), (.20, 1.24, .28), (.62, .30, .48), (.24, .98, -.40), (.0, 1.46, -.14))]
    o = V(-.10, 1.72, .02); s.ball(o, .045, fl, "root"); [s.limb(o, o + V(0, np.sin(t) * .15, np.cos(t) * .15), .022, .003, fl, "root") for t in np.linspace(0, 6.28, 6)[:5] + np.pi / 2]; s.limb(o, V(-.12, 1.30, .02), .012, .012, wd, "root"); return s, dict(voxel=.0098, faces=26000)
def lava(kind):
    """What stands round The Mountain's bed: basalt columns with the heat still in them."""
    s = Prop(2.4); st, hot = s.mat((.17, .155, .165), STONE), s.mat(FIRE, GLOW, glow=2.6); g = np.random.default_rng(kind + 4)
    for i in range((9, 7, 11)[kind]):
        x, z = g.normal(size=2) * .23; h = max(.18, (1.25, .85, .60)[kind] * (1 - 1.5 * np.hypot(x, z)) * g.uniform(.75, 1.2)); R = rot(V(z, 0, -x) + 1e-6, g.uniform(2, 14)); r = g.uniform(.12, .17); a0 = g.uniform(0, 1)
        def hexa(p, x=x, z=z, h=h, R=R, r=r, a0=a0): q = (p - V(x, 0, z)) @ R; a = np.arctan2(q[:, 2], q[:, 0]) + a0; w = np.pi / 3; l = np.hypot(q[:, 0], q[:, 2]) * np.cos((a % w) - w / 2); j = np.abs(q[:, 1] / .23 - np.rint(q[:, 1] / .23)) * .23; return np.maximum(l - r + .008 * np.clip(1 - j / .015, 0, 1), np.abs(q[:, 1] - h / 2 + .1) - h / 2 - .1)
        s.add(hexa, V(x - .55, -.12, z - .55), V(x + .55, h + .15, z + .55), st, "root", .003)
    [s.ball(V(np.cos(t) * r, .02, np.sin(t) * r), V(.15, .10, .13) * g.uniform(.5, 1.2), st, "root", .01) for t, r in zip(g.uniform(0, 6.28, 12), g.uniform(.35, .62, 12))]; s.lathe(V(0, -.05, 0), [(0, .40), (.30, .13)], hot, "root"); s.lit = [(V(0, .05, 0), .22, .8)]; return s, dict(voxel=.0098, faces=6000)
def albero():
    """The Christmas tree, dressed by two pizzerias who could not agree on anything else either."""
    s = Prop(4.3); fir, fir2, pot, red, gold, ye, gr, bulb, star, dough, sauce, wh = s.mat((.07, .26, .12), CLOTH, rough=.9), s.mat((.10, .34, .15), CLOTH, rough=.9), s.mat((.70, .36, .22), STONE), glaze(s, (.86, .07, .05)), s.mat((.95, .72, .26), METAL, rough=.2), glaze(s, (.98, .80, .14)), s.mat((.14, .46, .16), CLOTH), s.mat((1.0, .80, .42), GLOW, glow=3.4), s.mat((1.0, .82, .34), GLOW, glow=4.2), s.mat((.88, .62, .32), CLOTH), glaze(s, (.82, .12, .06)), s.mat((.97, .94, .86), CLOTH)
    s.lathe(V(0, 0, 0), [(-.03, .125), (.10, .165), (.115, .175), (.135, .172)], pot, "root"); s.ring(V(0, .105, 0), .172, .012, red, "root"); s.limb(V(0, .1, 0), V(0, .3, 0), .034, .030, s.mat((.30, .20, .12), WOOD), "root")
    tiers = [(.17, .255, .20), (.315, .215, .19), (.45, .172, .175), (.575, .130, .16), (.69, .088, .15)]          # height of the hem, its radius, how far up it goes
    for i, (y, r, h) in enumerate(tiers):
        s.lathe(V(0, y, 0), [(0, r), (h * .35, r * .70), (h, r * .16)], fir if i % 2 else fir2, "root", folds=9 + i, amp=.020)
        for a, b in AROUND(11 - i, i * .4): s.limb(V(a * r * .62, y + .055, b * r * .62), V(a * r * 1.06, y - .012, b * r * 1.06), .034 - .003 * i, .012, fir if i % 2 else fir2, "root", .012)
    n = 0
    for i, (y, r, h) in enumerate(tiers):
        for j, (a, b) in enumerate(AROUND(8 - i, .25 + i * .7)):
            q = V(a * r * 1.02, y + .030, b * r * 1.02); d = V(a, .25, b); d /= np.linalg.norm(d); w = np.cross(V(0, 1, 0), d); w /= np.linalg.norm(w); M = np.stack([w, d, np.cross(w, d)], 1); n += 1
            if n % 4 == 0:                                                                             # a pizza, small
                s.ball(q, V(.040, .012, .040), dough, "root", .002, M); s.ball(q + d * .007, V(.031, .010, .031), sauce, "root", .001, M); [s.ball(q + d * .015 + M @ V(e * .015, 0, f * .015), V(.008, .005, .008), wh if k else gr, "root", .001, M) for k, (e, f) in enumerate(AROUND(4))]
            elif n % 4 == 1: s.limb(q, q + V(a * .008, -.040, b * .008), .019, .013, red, "root", .006); s.limb(q + V(a * .008, -.040, b * .008), q + V(a * .016 + b * .012, -.080, b * .016 - a * .012), .013, .003, red, "root", .006); s.ring(q + V(0, .012, 0), .013, .006, gold, "root")          # a horn, for luck
            elif n % 4 == 2: lemon(s, q, .024, ye, gr)
            else: s.ball(q, V(.028, .028, .028), gold if i % 2 else red, "root", .001)
    for f in np.linspace(0, 1, 44): t = 6.283 * 5.2 * f; y = .20 + .56 * f; r = np.interp(y, [.17, .315, .45, .575, .69, .84], [.262, .222, .180, .138, .096, .03]); s.ball(V(np.cos(t) * r, y + .045, np.sin(t) * r), V(.0125, .0125, .0125), bulb, "root", .001)
    c = V(0, .895, 0); s.ball(c, V(.030, .030, .030), star, "root", .004)
    for M in (np.eye(3), rot(Y, 90)):
        for i in range(5): t = np.pi / 2 + 6.283 * i / 5; s.limb(c, c + M @ V(np.cos(t) * .078, np.sin(t) * .078, 0), .022, .005, star, "root", .008)
    return s, dict(voxel=.0058, faces=14000)
def quay(kind):
    """Harbour clutter round the siren's bay: mooring posts and nets, or lobster pots and floats."""
    s = Prop(2.2); wd, rp, nt, red, ye, wh, tc = s.mat((.38, .27, .18), WOOD), s.mat((.72, .60, .40), CLOTH), s.mat((.14, .42, .46), CLOTH), glaze(s, (.86, .20, .12)), glaze(s, (.96, .70, .14)), glaze(s, (.94, .92, .86)), s.mat((.72, .40, .26), STONE); g = np.random.default_rng(kind)
    if kind == 0:
        for x, z, h in ((0, 0, 1.0), (.26, .20, .78), (-.12, .34, .62)): R = rot(g.normal(size=3), 5); s.limb(V(x, -.1, z), V(x, 0, z) + R @ V(0, h, 0), .095, .085, wd, "root", .004); s.lathe(V(x, 0, z) + R @ V(0, h, 0), [(0, .092), (.04, .085), (.05, .04)], wh, "root", R=R); [s.ring(V(x, 0, z) + R @ V(0, h * .62 + .035 * k, 0), .098, .020, rp, "root", R=R) for k in range(3)]
        # the net, thrown down in a heap: a dark mound with the mesh laid over it knot by knot, a line of floats round the edge
        dn, ln = s.mat((.05, .20, .24), CLOTH), s.mat((.20, .62, .62), CLOTH); o = V(-.36, 0, -.34)
        lumps = [(V(0, -.02, 0), V(.46, .22, .50)), (V(-.10, .06, .12), V(.24, .22, .22)), (V(.10, .04, -.14), V(.22, .20, .24)), (V(.16, .0, .18), V(.20, .17, .18))]
        [s.ball(o + a, r, dn, "root", .05) for a, r in lumps]
        def top(x, z): return max([a[1] + r[1] * np.sqrt(q) for a, r in lumps for q in [1 - ((x - a[0]) / r[0]) ** 2 - ((z - a[2]) / r[2]) ** 2] if q > 0], default=-1.0)
        for sg in (1, -1):
            for d in np.arange(-.66, .67, .094):
                run = [V((d + w) * .7071, 0, sg * (w - d) * .7071) for w in np.arange(-.70, .71, .047)]; run = [q + V(0, top(q[0], q[2]) + .012, 0) for q in run]
                [s.limb(o + a, o + b, .0125, .0125, ln, "root", .004) for a, b in zip(run, run[1:]) if min(a[1], b[1]) > .0]
        [s.ball(o + V(np.cos(t) * .49, .045, np.sin(t) * .53), V(.052, .046, .052), (red, ye, wh)[i % 3], "root", .003) for i, t in enumerate(np.linspace(0, 6.28, 14)[:-1])]
        # a bucket, and an octopus who has read the menu and is leaving
        zn, oc, wt, ey = s.mat((.62, .66, .70), METAL, rough=.35), glaze(s, (.74, .30, .36)), glaze(s, (.20, .50, .56)), glaze(s, (.96, .94, .86)); b = V(.40, 0, -.34)
        s.lathe(b, [(0, .125), (.27, .175)], zn, "root", thick=.012); s.ball(b + V(0, .01, 0), V(.125, .014, .125), zn, "root"); s.ball(b + V(0, .215, 0), V(.155, .014, .155), wt, "root"); s.ring(b + V(0, .27, 0), .176, .015, zn, "root")
        s.ball(b + V(-.02, .37, .01), V(.088, .110, .092), oc, "root", .03); s.ball(b + V(.03, .285, 0), V(.092, .060, .092), oc, "root", .03)
        for z in (1, -1): s.ball(b + V(.100, .325, .050 * z), .036, ey, "root", .002); s.ball(b + V(.130, .327, .054 * z), .017, wd, "root", .001)
        for i, t in enumerate(np.linspace(.35, 6.63, 8)[:-1]):
            c, z = np.cos(t), np.sin(t); arm = [(.05, .27), (.14, .295), (.195, .275), (.215, .19), (.225 + .02 * (i % 2), .11 - .03 * (i % 3)), (.265 + .02 * (i % 2), .075 - .03 * (i % 3))]; rr = (.034, .031, .027, .022, .017, .011)
            [s.limb(b + V(c * a[0], a[1], z * a[0]), b + V(c * e[0], e[1], z * e[0]), rr[k], rr[k + 1], oc, "root", .008) for k, (a, e) in enumerate(zip(arm, arm[1:]))]
    else:
        for x, y, z, a in ((0, .15, 0, 10), (.10, .44, .04, -20), (-.40, .15, .30, 50)):
            R = rot(Y, a); c = V(x, y, z); [s.limb(c + R @ V(sx * .20, sy * .13, -.27), c + R @ V(sx * .20, sy * .13, .27), .016, .016, wd, "root") for sx in (1, -1) for sy in (1, -1)]; [s.limb(c + R @ V(sx * .20, -.13, dz), c + R @ V(sx * .20, .13, dz), .016, .016, wd, "root") for sx in (1, -1) for dz in (-.27, -.09, .09, .27)]; [s.limb(c + R @ V(-.20, sy * .13, dz), c + R @ V(.20, sy * .13, dz), .016, .016, wd, "root") for sy in (1, -1) for dz in (-.27, -.09, .09, .27)]; s.slab(c - V(0, .055, 0), V(.170, .050, .245), nt, "root", R=R, bevel=.02)
            for dz, tw in ((-.12, 25), (.11, -40)):                                                                    # two lobsters each, not amused
                L = R @ rot(Y, tw); q = c + R @ V(0, .035, dz); s.ball(q, V(.095, .042, .045), red, "root", .01, L); [s.ball(q + L @ V(-.09 - .035 * k, .004, 0), V(.030, .026, .040 - .006 * k), red, "root", .006, L) for k in range(3)]
                for sg in (1, -1): s.limb(q + L @ V(.07, 0, .03 * sg), q + L @ V(.13, .02, .07 * sg), .012, .014, red, "root", .004); s.ball(q + L @ V(.16, .025, .075 * sg), V(.042, .020, .026), red, "root", .004, L)
        for x, z, k in ((.44, -.20, 1), (.50, .24, .8)): s.lathe(V(x, -.04, z), [(0, .06 * k), (.20 * k, .16 * k), (.38 * k, .13 * k), (.46 * k, .055 * k), (.56 * k, .075 * k)], tc, "root"); [s.ring(V(x, .40 * k, z + sg * .10 * k), .06 * k, .016, tc, "root", R=rot(X, 90)) for sg in (1, -1)]
        [s.ball(V(-.20 + .12 * i, .06, -.44 + .03 * (i % 2)), .062, (red, wh, ye)[i % 3], "root", .003) for i in range(5)]
    return s, dict(voxel=.0098, faces=8000 if kind else 13000)
def boat(kind):
    """A gozzo pulled up on the quay to be painted. Again."""
    s = Prop(3.0); hl, tr, wd, cl, ir, fl, rp = s.mat(((.12, .40, .66), (.84, .22, .14))[kind], WOOD), s.mat((.95, .92, .84), WOOD), s.mat((.38, .26, .16), WOOD), s.mat(((.92, .34, .20), (.96, .80, .30))[kind], CLOTH), s.mat((.28, .26, .26), METAL), s.mat(CREAM, GLOW, glow=4.0), s.mat((.55, .44, .28), CLOTH)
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
def source():
    """Where the river begins: an old tuff aqueduct behind the Hundred Steps, with a lamp above it. Faces the road."""
    s = Prop(3.4, floor=-.4); st, tr, br, fl, rf, dk = s.mat((.80, .64, .40), STONE), s.mat((.60, .46, .28), STONE), s.mat((.50, .44, .32), METAL), s.mat(CREAM, GLOW, glow=3.4), s.mat((.70, .36, .22), METAL, rough=.55, metal=.35), s.mat((.08, .09, .10), STONE); s.bricks = {st: (.12, .26)}
    s.slab(V(-.05, .16, 0), V(.20, .56, 1.75), st, "root", bevel=.015); s.slab(V(-.05, .76, 0), V(.25, .045, 1.78), tr, "root", bevel=.016); s.slab(V(-.20, .10, 0), V(.03, .40, 1.6), dk, "root")
    for z in (-.98, 0, .98): s.slab(V(.05, .26, z), V(.22, .15, .27), st, "root", bevel=.004, cut=True); s.limb(V(-.17, .41, z), V(.30, .41, z), .27, .27, st, "root", .004, cut=True); [s.slab(V(.15, .41 + .32 * np.sin(a), z + .32 * np.cos(a)), V(.05, .055, .045), tr, "root", R=rot((1, 0, 0), -np.degrees(a) + 90), bevel=.01) for a in np.linspace(0, np.pi, 8)]; s.slab(V(.15, .09, z), V(.12, .035, .33), tr, "root", bevel=.012)
    for z in (-1.62, -.49, .49, 1.62): s.slab(V(.12, .20, z), V(.13, .62, .115), tr, "root", bevel=.02); s.slab(V(.10, .86, z), V(.17, .05, .16), st, "root", bevel=.015); s.lathe(V(.10, .90, z), [(0, .05), (.08, .035), (.10, .10), (.13, .11)], br, "root"); s.ball(V(.10, 1.10, z), V(.075, .10, .075), fl, "root"); s.lathe(V(.10, 1.17, z), [(0, .13), (.05, .09), (.16, .02)], rf, "root"); s.lit.append((V(.12, 1.04, z), .16, .5))
    b = V(-.12, .80, 0); s.octagon(.78, .92, .42, tr); s.lathe(b, [(.10, .33), (.30, .27), (.34, .31)], st, "root"); c = b + V(0, .72, 0); s.ball(c, V(.25, .31, .25), fl, "root"); s.lathe(b, [(.33, .30), (.40, .20)], br, "root")
    for a, d in around(8, .39): P = [b + V(a * .28, .34, d * .28), b + V(a * .36, .70, d * .36), b + V(a * .28, 1.06, d * .28)]; s.limb(P[0], P[1], .020, .018, br, "root"); s.limb(P[1], P[2], .018, .018, br, "root")
    [s.ring(b + V(0, y, 0), r, .016, br, "root") for y, r in ((.70, .355), (1.04, .295))]; s.lathe(b, [(1.04, .40), (1.09, .36), (1.24, .20), (1.44, .07), (1.52, .02)], rf, "root"); s.ring(b + V(0, 1.60, 0), .07, .014, br, "root", R=rot((0, 0, 1), 90)); s.lit += [(c, .45, .45)]; return s, dict(voxel=.0115, faces=17000)
def kerb():
    """The side of a bridge: a low wall with arches for the river, open in the middle, where wide steps go down into the water (toward +X).
    Runs along Z, eleven units long. World measures are divided by k."""
    k = 2.6; s = Prop(k, floor=-.42); st, tr, sp, ir, lamp = s.mat((.78, .62, .40), STONE), s.mat((.56, .54, .54), STONE), s.mat((.60, .56, .52), STONE), s.mat((.20, .18, .18), METAL), s.mat(CREAM, GLASS, glow=1.2); s.bricks = {st: (.085, .20), sp: (9.0, .46)}
    hump = lambda z: .30 * (lambda t: t * t * (3 - 2 * t))(np.clip((7.0 - np.abs(z * k)) / 4.0, 0, 1)); gap = .90
    def side(p): top = (hump(p[:, 2]) + .10) / k; z = np.abs(p[:, 2]); return np.maximum(np.maximum(np.abs(p[:, 0]) - .055, np.maximum(z - 2.18, gap - z)), np.maximum(p[:, 1] - top, -.42 - p[:, 1]))
    s.add(side, V(-.1, -.42, -2.2), V(.1, .2, 2.2), st, "root", .004)
    def cap(p): top = (hump(p[:, 2]) + .13) / k; z = np.abs(p[:, 2]); d = np.stack([np.abs(p[:, 0]) - .085, np.maximum(z - 2.20, gap - z), np.abs(p[:, 1] - top) - .020], 1); j = np.abs(p[:, 2] / .20 - np.rint(p[:, 2] / .20)) * .20; return np.linalg.norm(np.maximum(d + .01, 0), axis=1) + np.minimum(d.max(1), 0) - .01 + .010 * np.clip(1 - j / .010, 0, 1)
    s.add(cap, V(-.1, .0, -2.22), V(.1, .2, 2.22), tr, "root", .004)
    for z in (-1.42, 1.42): y0 = -.13; s.add(lambda p, z=z: np.maximum(np.hypot((p[:, 2] - z) / .36, (p[:, 1] - y0) / .205) - 1, y0 * 3 - p[:, 1]) * .2, V(-.2, -.42, z - .45), V(.2, .15, z + .45), st, "root", .004, cut=True)
    for i in range(5): y1 = (.30 - .17 * i) / k; x0, x1 = (-.10 + .40 * i) / k, (.36 + .40 * i) / k; w = (gap * k - .10 + .12 * i) / k; s.slab(V((x0 + x1) / 2, (y1 - .42) / 2, 0), V((x1 - x0) / 2 + .004, (y1 + .42) / 2, w), sp, "root", bevel=.003)      # five steps, a little wider each time
    for g in (1, -1): c = V(0, 0, g * gap); s.slab(c + V(0, -.10, 0), V(.105, .30, .105), st, "root", bevel=.012); s.slab(c + V(0, .215, 0), V(.125, .022, .125), tr, "root", bevel=.010); s.ball(c + V(0, .30, 0), V(.075, .075, .075), lamp, "root"); s.ring(c + V(0, .245, 0), .055, .014, ir, "root")
    return s, dict(voxel=.0105, faces=9000)

# ---------------------------------------------------------------- the two sides
SIDE = {0: dict(stone=(.88, .76, .54), dark=(.62, .52, .40), metal=(.80, .60, .28), a=(.10, .46, .22), b=(.96, .92, .82)), 1: dict(stone=(.80, .46, .32), dark=(.46, .26, .20), metal=(.76, .48, .24), a=(.84, .14, .08), b=(.98, .84, .56))}
def gate(team):
    """The sign over each pizzeria's yard: a pizza you could park a scooter on. Margherita with basil, Marinara with garlic and no cheese."""
    t = SIDE[team]; s = Prop(3.4); st, tr, br, a, b, cru, sau, che, lea, gar, fl = s.mat(t["stone"], STONE), s.mat(t["dark"], STONE), s.mat(t["metal"], METAL), s.mat(t["a"], CLOTH), s.mat(t["b"], CLOTH), s.mat((.86, .58, .28), LEATHER, rough=.7), s.mat((.80, .12, .05), LEATHER, rough=.22), s.mat((.98, .94, .82), LEATHER, rough=.35), s.mat((.12, .44, .12), LEATHER, rough=.4), s.mat((.96, .92, .78), LEATHER, rough=.4), s.mat(CREAM, GLOW, glow=3.4)
    s.bricks = {st: (.11, .22)}; Q = rot(Z, -90); g = np.random.default_rng(team + 1)
    for z in (-.98, .98): s.slab(V(0, .02, z), V(.28, .14, .24), tr, "root", bevel=.02); s.slab(V(0, .56, z), V(.18, .46, .15), st, "root", bevel=.014); s.slab(V(0, 1.05, z), V(.23, .045, .20), tr, "root", bevel=.014); s.lathe(V(0, 1.09, z), [(0, .10), (.12, .15), (.17, .15)], tr, "root"); [s.ball(V(np.cos(k) * .08, 1.32, z + np.sin(k) * .08), V(.10, .08, .10), lea if team == 0 else sau, "root", .02) for k in range(6)]
    c = V(0, 1.30, 0)
    s.lathe(c, [(-.09, .84), (-.03, .90), (.05, .90)], cru, "root", R=Q); K = np.linspace(0, 2 * np.pi, 31)[:30]; [s.ball(c + V(.04, np.sin(k) * .86, np.cos(k) * .86), V(.11, .115, .115) * g.uniform(.85, 1.15), cru, "root", .05) for k in K]; s.lathe(c, [(.03, .76), (.085, .75)], sau, "root", R=Q)
    if team == 0:
        [s.ball(c + V(.09, np.sin(k) * r, np.cos(k) * r), V(.035, .13, .12) * g.uniform(.8, 1.2), che, "root", .03) for k, r in ((.4, .50), (1.5, .52), (2.6, .46), (3.7, .52), (4.7, .50), (5.6, .48), (1.0, .16), (3.9, .12))]
        for k in np.linspace(0, 2 * np.pi, 6)[:5] + .6: d = V(0, np.sin(k), np.cos(k)); [s.ball(c + V(.13, 0, 0) + d * (.30 + .02 * j) + np.cross(V(1, 0, 0), d) * o, V(.022, .055, .13), lea, "root", .01, rot(X, -np.degrees(k) + e)) for j, o, e in ((0, 0, 0), (1, .08, 24), (1, -.08, -24))]
    else:
        for k, r in ((.2, .48), (1.2, .54), (2.1, .42), (3.0, .54), (4.0, .46), (5.0, .54), (5.7, .30), (2.6, .12)): o = c + V(.10, np.sin(k) * r, np.cos(k) * r); s.ring(o, .065, .024, gar, "root", R=Q)
        [s.ball(c + V(.095, np.sin(k) * r, np.cos(k) * r), V(.014, .020, .034), lea, "root", .003, rot(X, g.uniform(0, 180))) for k, r in zip(g.uniform(0, 6.28, 46), .70 * np.sqrt(g.uniform(0, 1, 46)))]; [s.ball(c + V(.085, np.sin(k) * r, np.cos(k) * r), V(.03, .09, .08), sau, "root", .03) for k, r in zip(g.uniform(0, 6.28, 12), .6 * np.sqrt(g.uniform(0, 1, 12)))]
    [s.limb(V(-.02, .98, z * .98), c + V(-.04, -.42, z * .70), .050, .050, br, "root") for z in (1, -1)]; [s.limb(V(-.12, .1, z), c + V(-.10, .2, z * .5), .050, .040, br, "root") for z in (.55, -.55)]
    n = 10; [s.slab(V(.10, .34 - .05 * np.sin(np.pi * (i + .5) / n), (i + .5 - n / 2) * .155), V(.016, .10, .074), a if i % 2 else b, "root", .003, bevel=.006) for i in range(n)]
    for k in np.linspace(0, 2 * np.pi, 15)[:14]: o = c + V(.06, np.sin(k) * 1.02, np.cos(k) * 1.02); s.ball(o, .038, fl, "root"); s.lit.append((o, .12, .35))
    return s, dict(voxel=.0108, faces=24000)
def wall(team):
    """One stretch of the low wall round a yard, a lamp and a flowerpot at its end. Three units long."""
    t = SIDE[team]; s = Prop(2.0); st, tr, br, a, b, fl, lf = s.mat(t["stone"], STONE), s.mat(t["dark"], STONE), s.mat((.14, .14, .15), METAL), glaze(s, t["a"]), glaze(s, t["b"]), s.mat(CREAM, GLOW, glow=3.6), s.mat((.18, .42, .12) if team == 0 else (.80, .14, .10), HAIR); s.bricks = {st: (.12, .24)}
    s.slab(V(0, .20, 0), V(.13, .32, .78), st, "root", bevel=.012); s.slab(V(0, .54, 0), V(.17, .030, .80), tr, "root", bevel=.014); s.slab(V(0, .36, -.80), V(.20, .48, .20), tr, "root", bevel=.02); s.slab(V(0, .86, -.80), V(.24, .035, .24), st, "root", bevel=.014)
    [s.slab(V(x, .40, z), V(.012, .055, .055), a if i % 2 else b, "root", .002, R=rot(X, 45), bevel=.004) for i, z in enumerate(np.linspace(-.50, .68, 9)) for x in (-.132, .132)]
    for z in (-.20, .40): s.lathe(V(0, .56, z), [(0, .075), (.13, .105), (.155, .105)], s.mat((.72, .38, .24), STONE), "root"); [s.ball(V(np.cos(k) * .06, .76, z + np.sin(k) * .06), V(.07, .06, .07), lf, "root", .02) for k in range(5)]
    o = V(0, .89, -.80); s.limb(o, o + V(0, .30, 0), .026, .020, br, "root"); s.ball(o + V(0, .40, 0), V(.095, .115, .095), fl, "root"); s.lathe(o + V(0, .48, 0), [(0, .115), (.03, .10), (.10, .02)], br, "root"); s.lathe(o, [(.27, .03), (.31, .08)], br, "root"); s.lit = [(o + V(0, .38, 0), .22, .4)]; return s, dict(voxel=.0098, faces=4500)

def ruin(team):
    """What is left of an oven that has been put out: the foot of the wall, a heap of brick, ash, and one last ember. Low, because people walk through it."""
    T = SIDE[team]; s = Prop(3.0); st, br, ash, gl, ir, hot = s.mat(T["stone"], STONE), s.mat((.58, .30, .19), STONE), s.mat((.10, .09, .09), STONE), glaze(s, T["a"]), s.mat((.24, .22, .22), METAL), s.mat(FIRE, GLOW, glow=1.5); s.blocks = {st: (.062, 13, .50)}; g = np.random.default_rng(team + 21)
    def wall(p): a = np.arctan2(p[:, 2], p[:, 0]); l = np.hypot(p[:, 0], p[:, 2]); top = .075 + .055 * np.sin(a * 2 + 1.1 + team) + .035 * np.sin(a * 5 + .7) - .10 * (np.abs(a) < .55); top = np.rint(top / .062) * .062 + .004; return np.maximum(np.abs(l - .50) - .068, np.maximum(p[:, 1] - top, -.1 - p[:, 1])) * .8
    s.add(wall, V(-.62, -.1, -.62), V(.62, .25, .62), st, "root", .006); s.ball(V(-.04, -.055, 0), V(.45, .105, .45), ash, "root", .02)
    for i in range(46):
        r, t = .10 + .72 * g.random() ** .8, g.uniform(0, 6.283); y = max(.0, .055 - .10 * abs(r - .22)) + (.035 if .43 < r < .57 else 0); c = V(np.cos(t) * r, y + .012, np.sin(t) * r)
        s.slab(c, V(.052, .022, .028) * g.uniform(.75, 1.15), (br, br, br, st, gl)[i % 5], "root", R=rot(Y, g.uniform(0, 360)) @ rot(X, g.uniform(-26, 26)) @ rot(Z, g.uniform(-20, 20)), bevel=.006)
    o = V(-.22, .10, .16); d = V(.82, .10, -.56); d /= np.linalg.norm(d); u = np.cross(V(0, 1, 0), d); u /= np.linalg.norm(u); R = np.stack([np.cross(d, u), d, u], 1)
    s.lathe(o, [(0, .098), (.16, .088), (.30, .080)], br, "root", R=R, thick=.022); s.ring(o + d * .30, .092, .017, gl, "root", R=R); s.ring(o + d * .10, .100, .010, ir, "root", R=R)      # the chimney, lying down
    s.lathe(V(.34, .035, .40), [(0, .115), (.012, .125)], ir, "root", R=rot(V(1, 0, .4), 16)); s.limb(V(-.62, .03, -.38), V(-.16, .10, -.34), .013, .013, s.mat((.40, .28, .18), WOOD), "root"); s.slab(V(-.08, .108, -.335), V(.085, .008, .075), ir, "root", R=rot(Z, 9), bevel=.004)
    [s.ball(V(*q), .024, hot, "root", .002) for q in ((.06, .052, .05), (.13, .046, -.09), (-.10, .054, -.05))]; s.lit = [(V(.03, .05, -.02), .13, .55)]
    def soot(P, N, col, rough, glow, mi): r = np.hypot(P[:, 0], P[:, 2]); k = np.clip(1.15 - r / .62, 0, .8) * (glow <= 0 if np.ndim(glow) == 1 else 1); col[:, :3] *= (1 - k)[:, None]; return col, rough, glow
    return s, dict(voxel=.0088, faces=7000, extra=soot)

ALL = {f.__name__: (f, None) for f in (funicular, friggitoria, majolica, limonata, castle, campanile, lighthouse, cornicello, presepe, albero, source, kerb)}
ALL.update({f"{n}{k}": (f, k) for n, f, c in (("lava", lava, 3), ("quay", quay, 2), ("boat", boat, 2), ("gate", gate, 2), ("wall", wall, 2), ("ruin", ruin, 2)) for k in range(c)})
COARSE = float(os.environ.get("COARSE", 1))      # 1.6 makes a quick draft
def job(k):
    f, a = ALL[k]; s, o = f() if a is None else f(a); o["voxel"] *= COARSE; return k, s.build(f"{OUT}/{k}.bin", hi=False, **o)
if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    with ProcessPoolExecutor(int(os.environ.get("JOBS", 6))) as ex:
        for k, r in ex.map(job, sys.argv[1:] or list(ALL)): print("sculpted", k, r, flush=True)
