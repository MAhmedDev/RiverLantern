"""What the makers of landmarks share: a sculpt without a skeleton, masonry, lamps, awnings."""
import json, struct
from sculpt_lib import *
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
        P = (P + V(0, getattr(s, 'lift', 0.0), 0)) * s.size; head = json.dumps(dict(verts=len(P), tris=len(t), top=float(P[:, 1].max()), foot=float(np.hypot(P[P[:, 1] < .8][:, 0], P[P[:, 1] < .8][:, 2]).max(initial=0.0)))).encode()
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
def glaze(s, c, m=None): return s.mat(c, LEATHER, rough=.16)
def awning(s, o, w, d, drop, a, b, n=8, R=None):
    """A striped cloth sloping toward +X from o, w wide (along Z)."""
    M = np.eye(3) if R is None else R
    for i in range(n): z = (i + .5 - n / 2) * w / n; s.limb(o + M @ V(0, 0, z), o + M @ V(d, -drop, z), w / n * .20, w / n * .20, a if i % 2 else b, "root", .003, flat=(1, 1, 1)); s.slab(o + M @ V(d * .5, -drop * .5, z), V(np.hypot(d, drop) * .5, .012, w / n * .5), a if i % 2 else b, "root", .003, R=M @ rot(Z, -np.degrees(np.arctan2(drop, d))), bevel=.004); s.slab(o + M @ V(d, -drop - .035, z), V(.010, .045, w / n * .46), a if i % 2 else b, "root", .003, R=M, bevel=.008)
