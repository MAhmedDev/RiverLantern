"""Sculpting in Blender for the game: soft shapes measured off a reference sheet, joined like clay, painted by rule, and written
in the game's own format (the same as tools/sculpt_lib.py: Sculpt.write). Axes here are the game's: +X forward, +Y up, +Z the character's right.
Blender's own numpy is all it needs. Used by the scripts beside it, one for each hero."""
import bpy, json, math, os, struct, sys
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

V = lambda *a: np.array(a, float)
PARENT = dict(root=None, hips="root", spine="hips", chest="spine", neck="chest", head="neck", arm_r="chest", fore_r="arm_r", hand_r="fore_r",
              arm_l="chest", fore_l="arm_l", hand_l="fore_l", leg_r="hips", shin_r="leg_r", foot_r="shin_r", leg_l="hips", shin_l="leg_l", foot_l="shin_l",
              cape1="chest", cape2="cape1", cape3="cape2", skirt_f="hips", skirt_b="hips", hair="head", prop="hand_r", float="root")
SKIN, CLOTH, LEATHER, METAL, HAIR, STONE, GLOW, WOOD, GLASS, EYE, COAT = range(11)          # COAT: fur

def rot(axis, deg):
    a = np.radians(deg); c, s = np.cos(a), np.sin(a); x, y, z = np.array(axis, float) / np.linalg.norm(axis)
    return np.array([[c + x * x * (1 - c), x * y * (1 - c) - z * s, x * z * (1 - c) + y * s], [y * x * (1 - c) + z * s, c + y * y * (1 - c), y * z * (1 - c) - x * s], [z * x * (1 - c) - y * s, z * y * (1 - c) + x * s, c + z * z * (1 - c)]])
def smooth(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def noise(p, f, seed=0.0):
    x, y, z = (p * f).T
    return (np.sin(x * 1.7 + 1.3 * np.sin(y * 1.1 + seed) + seed) + np.sin(y * 1.9 + 1.7 * np.sin(z * 1.3 + seed * 2)) + np.sin(z * 2.1 + 1.1 * np.sin(x * 1.5 + seed * 3))) / 3
def spline(P, n):
    """n rows on a smooth curve through the rows of P (numbers, not only places)."""
    P = np.array(P, float); d = np.concatenate([[0], np.cumsum(np.maximum(np.linalg.norm(np.diff(P[:, :3], axis=0), axis=1), 1e-6))]); m = np.gradient(P, d, axis=0) if len(P) > 2 else np.repeat((P[1:] - P[:1]) / d[1], 2, 0)
    t = np.linspace(0, d[-1], n); i = np.clip(np.searchsorted(d, t, "right") - 1, 0, len(P) - 2); h = (d[i + 1] - d[i])[:, None]; u = ((t - d[i]) / h[:, 0])[:, None]
    return (2 * u ** 3 - 3 * u ** 2 + 1) * P[i] + (u ** 3 - 2 * u ** 2 + u) * h * m[i] + (3 * u ** 2 - 2 * u ** 3) * P[i + 1] + (u ** 3 - u ** 2) * h * m[i + 1]

# ---- shapes: each gives (points, triangles), closed, facing outwards
def grid(rings, closed=False):
    """Rings of points, one after the other, joined into a closed skin; closed: the last ring joins the first."""
    R = np.array(rings); n, k = R.shape[:2]; P = R.reshape(-1, 3); i, j = np.meshgrid(np.arange(n if closed else n - 1), np.arange(k), indexing="ij"); a, b = i * k + j, i * k + (j + 1) % k; c, d = (a + k) % (n * k), (b + k) % (n * k)
    T = np.concatenate([np.stack([a, b, d], -1).reshape(-1, 3), np.stack([a, d, c], -1).reshape(-1, 3)])
    if not closed:
        m = len(P); P = np.concatenate([P, R[0].mean(0)[None], R[-1].mean(0)[None]]); q = np.arange(k); T = np.concatenate([T, np.stack([np.full(k, m), (q + 1) % k, q], 1), np.stack([np.full(k, m + 1), (n - 1) * k + q, (n - 1) * k + (q + 1) % k], 1)])
    A, B, C = P[T[:, 0]], P[T[:, 1]], P[T[:, 2]]
    return P, (T if (np.cross(A, B) * C).sum() > 0 else T[:, ::-1])
def circle(n, power=2.0):
    a = np.arange(n) * 2 * np.pi / n; c, s = np.cos(a), np.sin(a); return np.sign(c) * np.abs(c) ** (2 / power), np.sign(s) * np.abs(s) ** (2 / power)
def tower(rows, power=2.2, n=72, m=60):
    """Slices lying flat: each row is height, back, front, half width."""
    c, s = circle(n, power); return grid([np.stack([(b + f) / 2 + (f - b) / 2 * c, np.full(n, y), w * s], 1) for y, b, f, w in spline(rows, m)])
def snout(rows, power=2.3, n=72, m=50):
    """Slices standing up, one behind the other: each row is how far forward, bottom, top, half width."""
    c, s = circle(n, power); return grid([np.stack([np.full(n, x), (lo + hi) / 2 + (hi - lo) / 2 * c, w * s], 1) for x, lo, hi, w in spline(rows, m)])
def ball(c, r, R=None, n=40):
    t = np.linspace(0, np.pi, n // 2 + 2)[1:-1]; a = np.arange(n) * 2 * np.pi / n; P, T = grid([np.stack([np.full(n, np.cos(q)), np.sin(q) * np.cos(a), np.sin(q) * np.sin(a)], 1) for q in t])
    P = P * (V(1, 1, 1) * r); return (P if R is None else P @ np.array(R).T) + c, T
def tube(P, r, n=24, m=40, closed=False, around=None, ends=True):
    """A sausage along a curve; r: one radius for each point. around(k, a): makes the radius uneven, k runs 0..1 along it, a round it."""
    P = np.array(P, float); r = np.broadcast_to(np.array(r, float), len(P)); Q = np.concatenate([P, r[:, None]], 1)
    if closed: Q = np.concatenate([Q[-3:], Q, Q[:3]]); S = spline(Q, m * 4); d = np.linalg.norm(S[:, None, :3] - P[None, 0], axis=2)[:, 0]; h = len(S) // 2; i0, i1 = d[:h].argmin(), h + d[h:].argmin(); S = S[np.linspace(i0, i1, m + 1).round().astype(int)[:-1]]
    else: S = spline(Q, m)
    C, r = S[:, :3], S[:, 3]; D = np.roll(C, -1, 0) - np.roll(C, 1, 0) if closed else np.gradient(C, axis=0); D /= np.linalg.norm(D, axis=1, keepdims=True)
    u = np.cross(D[0], V(0, 0, 1) if abs(D[0][2]) < .9 else V(1, 0, 0)); a = np.arange(n) * 2 * np.pi / n; rings = []
    if ends and not closed:
        e = np.radians([80, 60, 40, 20]); f = lambda c, d, q, g: (np.concatenate([[c + d * q * np.sin(x)] for x in g]), q * np.cos(g))
        A, ra = f(C[0], -D[0], r[0], e); B, rb = f(C[-1], D[-1], r[-1], e[::-1]); C = np.concatenate([A, C, B]); r = np.concatenate([ra, r, rb]); D = np.concatenate([np.repeat(D[:1], 4, 0), D, np.repeat(D[-1:], 4, 0)])
    for i, (c, d, q) in enumerate(zip(C, D, r)):
        u = u - d * (u @ d); u /= np.linalg.norm(u); v = np.cross(d, u); q = q * (1 if around is None else around(i / len(C), a))[..., None] if around is not None else q; rings.append(c + (np.cos(a)[:, None] * u + np.sin(a)[:, None] * v) * q)
    return grid(rings, closed)
def turned(c, prof, R=None, n=48, squash=(1, 1)):
    """Off the lathe: rows of height and radius round the upright axis (or R's second column)."""
    a = np.arange(n) * 2 * np.pi / n; P, T = grid([np.stack([r * np.cos(a) * squash[0], np.full(n, h), r * np.sin(a) * squash[1]], 1) for h, r in prof]); return (P if R is None else P @ np.array(R).T) + c, T
def box(c, half, R=None, bevel=.2):
    s = V(1, 1, 1) * half; e = min(s) * bevel; prof = [(-s[1], s[0] - e, s[2] - e), (-s[1] + e, s[0], s[2]), (s[1] - e, s[0], s[2]), (s[1], s[0] - e, s[2] - e)]
    ring = lambda h, x, z: [(x, h, z - e), (x - e, h, z), (-x + e, h, z), (-x, h, z - e), (-x, h, -z + e), (-x + e, h, -z), (x - e, h, -z), (x, h, -z + e)]
    P, T = grid([ring(*p) for p in prof]); return (P if R is None else P @ np.array(R).T) + c, T

# ---- meshes in Blender and back
def _mesh(P, T):
    m = bpy.data.meshes.new("m"); m.from_pydata(np.stack([P[:, 0], -P[:, 2], P[:, 1]], 1).tolist(), [], T.tolist()); return m
def _worked(P, T, *mods):
    """The mesh after modifiers, as points, normals and triangles."""
    o = bpy.data.objects.new("o", _mesh(P, T)); bpy.context.collection.objects.link(o)
    for kind, a in mods:
        x = o.modifiers.new(kind, kind)
        for k, v in a.items(): setattr(x, k, v)
    e = o.evaluated_get(bpy.context.evaluated_depsgraph_get()); m = e.to_mesh(); m.calc_loop_triangles(); n = len(m.vertices); p, q = np.zeros(n * 3, np.float32), np.zeros(n * 3, np.float32); t = np.zeros(len(m.loop_triangles) * 3, np.int32)
    m.vertices.foreach_get("co", p); m.vertex_normals.foreach_get("vector", q); m.loop_triangles.foreach_get("vertices", t); e.to_mesh_clear(); d = o.data; bpy.data.objects.remove(o); bpy.data.meshes.remove(d)
    back = lambda a: np.stack([a[0::3], a[2::3], -a[1::3]], 1).astype(float); return back(p), back(q), t.reshape(-1, 3)
def join(shapes):
    n = 0; P, T = [], []
    for p, t in shapes: P.append(p); T.append(t + n); n += len(p)
    return np.concatenate(P), np.concatenate(T)
def clay(shapes, voxel=.011, soft=8, shape=None):
    """Overlapping shapes become one skin; soft: how far the joints melt. shape(P, N) may push the points about afterwards: folds, dents."""
    P, N, T = _worked(*join(shapes), ("REMESH", dict(mode="VOXEL", voxel_size=voxel, use_smooth_shade=True)), ("SMOOTH", dict(iterations=soft, factor=.5)))
    return (P if shape is None else shape(P, N)), T

class Figure:
    def __init__(s, joints, extra=None):
        s.parent = dict(PARENT, **(extra or {})); s.bones = list(s.parent); s.joints = joints; s.parts = []
    def add(s, shape, color, kind, bone, rough=.6, metal=0.0, glow=0.0, share=1.0, fixed=False, shade=1.0, moves=False, worn=False, under=False):
        """color: three numbers, or a function of (points, normals). bone: a name, or a function of points giving {bone: weight}. share: detail compared with the
        rest. fixed: keep every triangle. shade: how strongly the contact shadow shows.
        moves: an arm or a thing in the hand; it leaves no shadow on the others, because it will be somewhere else."""
        if not np.isfinite(shape[0]).all(): raise SystemExit("part %d has a point that is not a number" % len(s.parts))          # one of them would spoil the triangles of every part
        s.parts.append(dict(P=shape[0], T=shape[1], color=color, kind=kind, bone=bone, rough=rough, metal=metal, glow=glow, share=share, fixed=fixed, shade=shade, moves=moves, worn=worn, under=under))
    def eye(s, c, r, look, iris, bone="head", wide=1.0):
        """An eyeball whose rings lie round the line of sight, so that iris and pupil have clean edges."""
        ang = np.radians([4, 14, 21, 22, 32, 43, 44, 48, 50, 64, 84, 110, 140, 170]) ; ang[:8] *= wide; tint = [(.01,) * 3] * 3 + [np.array(iris) * .8, np.array(iris) * 1.35, iris, np.array(iris) * .3, np.array(iris) * .3, (.90, .87, .83)] + [(.93, .91, .88)] * 5
        look = np.array(look, float) / np.linalg.norm(look); u = np.cross(look, V(0, 1, 0)); u /= np.linalg.norm(u); v = np.cross(u, look); a = np.arange(28) * 2 * np.pi / 28
        P, T = grid([look * np.cos(q) + np.sin(q) * (np.cos(a)[:, None] * u + np.sin(a)[:, None] * v) for q in ang]); col = np.concatenate([np.repeat(np.array([np.array(t, float) for t in tint]), 28, 0), [tint[0], tint[-1]]])
        s.add((P * r + c, T), lambda p, n: col, EYE, bone, rough=.10, fixed=True, shade=.7)
    def _shadow(s, P, N, tree, rays=40, reach=.42):
        """How much of the open sky each point sees."""
        i = np.arange(rays) + .5; z = np.sqrt(1 - i / rays); f = i * 2.39996; base = np.stack([np.cos(f) * np.sqrt(i / rays), np.sin(f) * np.sqrt(i / rays), z], 1); out = np.ones(len(P)); cast = tree.ray_cast
        t = np.where(np.abs(N[:, :1]) < .8, V(1, 0, 0), V(0, 1, 0)); u = np.cross(N, t); u /= np.maximum(np.linalg.norm(u, axis=1, keepdims=True), 1e-9); w = np.cross(N, u)
        D = base[None, :, :1] * u[:, None] + base[None, :, 1:2] * w[:, None] + base[None, :, 2:] * N[:, None]; O = P + N * .006
        for k in range(len(P)):
            o = Vector(O[k]); lost = 0.0
            for d in D[k]:
                h = cast(o, Vector(d), reach)[3]
                if h is not None: lost += 1 - h / reach
            out[k] = 1 - lost / rays
        return out
    def build(s, path, budgets=(26000, 90000)):
        tree = lambda Q: BVHTree.FromPolygons(*(a.tolist() for a in join([(p["P"], p["T"]) for p in Q]))); whole, still = tree(s.parts), tree([p for p in s.parts if not p["moves"]]); bare = tree([p for p in s.parts if not p["worn"]])          # worn: can come off in the game; under: seen only then, so what is worn throws no shade on it
        fixed = sum(len(p["T"]) for p in s.parts if p["fixed"]); size = lambda p: np.linalg.norm(np.cross(p["P"][p["T"][:, 1]] - p["P"][p["T"][:, 0]], p["P"][p["T"][:, 2]] - p["P"][p["T"][:, 0]]), axis=1).sum() ** .75 * p["share"]; total = sum(size(p) for p in s.parts if not p["fixed"]); done = []
        for name, budget in zip(("", "_hi"), budgets):
            G = [[] for _ in range(9)]; base = 0
            for p in s.parts:
                want = (budget - fixed) * size(p) / total / len(p["T"]); P, N, T = _worked(p["P"], p["T"], *([] if p["fixed"] or want >= 1 else [("DECIMATE", dict(ratio=want))]))
                if len(P) != len(p["P"]) and p["fixed"]: raise SystemExit("a fixed part lost points")
                flat = np.linalg.norm(N, axis=1) < .5; N[flat] = (0, 1, 0); n = len(P); c = p["color"](P, N) if callable(p["color"]) else np.tile(np.array(p["color"], float), (n, 1))
                ao = 1 - p["shade"] * (1 - s._shadow(P, N, bare if p["under"] else whole if p["moves"] else still)); W = np.zeros((n, len(s.bones)))
                for b, w in (p["bone"](P) if callable(p["bone"]) else {p["bone"]: np.ones(n)}).items(): W[:, s.bones.index(b)] += w
                tone = 1 + .05 * noise(P, 7, 3) + .03 * noise(P, 23, 5) if p["kind"] != EYE else np.ones(n); G[0].append(P); G[8].append((np.abs(N[:, 0]) / (np.abs(N[:, 0]) + np.abs(N[:, 2]) + 1e-6) if p["kind"] == COAT else np.zeros(n))[:, None]); G[1].append(N); G[2].append(np.concatenate([np.clip(c * tone[:, None], 0, 1) ** 2.2, np.clip(ao, .12, 1)[:, None]], 1))
                G[3].append(np.tile([p["rough"], p["metal"]], (n, 1))); G[4].append(np.tile([float(p["kind"]), p["glow"]], (n, 1))); top = np.argsort(-W, 1)[:, :4]; tw = np.take_along_axis(W, top, 1); G[5].append(top); G[6].append(tw / tw.sum(1, keepdims=True)); G[7].append(T[:, ::-1] + base); base += n
            P, N, C, SF, KG, top, tw, T, way = (np.concatenate(g) for g in G); head = json.dumps(dict(bones=[dict(name=b, parent=s.bones.index(s.parent[b]) if s.parent[b] else -1, at=[round(float(x), 5) for x in s.joints[b]]) for b in s.bones], verts=len(P), tris=len(T))).encode()
            with open(path.replace(".bin", name + ".bin"), "wb") as f:
                f.write(struct.pack("<I", len(head))); f.write(head)
                for a, ty in ((P, "<f4"), (N, "<f4"), (C, "<f4"), (SF, "<f4"), (KG, "<f4"), (np.concatenate([P, way], 1), "<f4"), (top, "<i4"), (tw, "<f4"), (T, "<i4")): f.write(np.ascontiguousarray(a).astype(ty).tobytes())
            done.append((len(P), len(T)))
        return done
