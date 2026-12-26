"""A small sculpting kit. Characters are described as soft volumes (distance fields) attached to bones, blended like clay,
then turned into one dense, smoothly skinned mesh with baked contact shadows and edge wear.
Axes: +X forward, +Y up, +Z the character's right. Units match the game (a person is about 1.9 tall)."""
import json, struct
import numpy as np
from skimage.measure import marching_cubes
from scipy.ndimage import map_coordinates, gaussian_filter
import fast_simplification

V = lambda *a: np.array(a, float)
BONES = ["root", "hips", "spine", "chest", "neck", "head", "arm_r", "fore_r", "hand_r", "arm_l", "fore_l", "hand_l",
         "leg_r", "shin_r", "foot_r", "leg_l", "shin_l", "foot_l", "cape1", "cape2", "cape3", "skirt_f", "skirt_b", "hair", "prop", "float"]
PARENT = dict(root=None, hips="root", spine="hips", chest="spine", neck="chest", head="neck", arm_r="chest", fore_r="arm_r", hand_r="fore_r",
              arm_l="chest", fore_l="arm_l", hand_l="fore_l", leg_r="hips", shin_r="leg_r", foot_r="shin_r", leg_l="hips", shin_l="leg_l", foot_l="shin_l",
              cape1="chest", cape2="cape1", cape3="cape2", skirt_f="hips", skirt_b="hips", hair="head", prop="hand_r", float="root")
# surface kinds understood by hero.gdshader
SKIN, CLOTH, LEATHER, METAL, HAIR, STONE, GLOW, WOOD, GLASS, EYE = range(10)
ROUGH = [.55, .92, .62, .34, .70, .90, .5, .72, .08, .12]

def rot(axis, deg):
    a = np.radians(deg); c, s = np.cos(a), np.sin(a); x, y, z = np.array(axis, float) / np.linalg.norm(axis)
    return np.array([[c + x * x * (1 - c), x * y * (1 - c) - z * s, x * z * (1 - c) + y * s], [y * x * (1 - c) + z * s, c + y * y * (1 - c), y * z * (1 - c) - x * s], [z * x * (1 - c) - y * s, z * y * (1 - c) + x * s, c + z * z * (1 - c)]])
def wob(p, f, seed=0.0):
    x, y, z = p[:, 0] * f, p[:, 1] * f, p[:, 2] * f
    return (np.sin(x * 1.7 + 1.3 * np.sin(y * 1.1 + seed) + seed) + np.sin(y * 1.9 + 1.7 * np.sin(z * 1.3 + seed * 2)) + np.sin(z * 2.1 + 1.1 * np.sin(x * 1.5 + seed * 3))) / 3

class Sculpt:
    def __init__(s, **k):
        s.parts, s.joints, s.mats = [], {}, []
        s.body(**k)
    def mat(s, color, kind, glow=0.0, rough=None, metal=None):
        s.mats.append((np.array(color, float), kind, glow, ROUGH[kind] if rough is None else rough, (1.0 if kind == METAL else 0.0) if metal is None else metal)); return len(s.mats) - 1
    # ---- volumes. m = material, b = bone, k = how softly it melts into neighbours of the same material
    def add(s, fn, lo, hi, m, b, k=.03, cut=False, bone2=None, along=None): s.parts.append(dict(fn=fn, lo=np.minimum(lo, hi) - .0, hi=np.maximum(lo, hi), m=m, b=b, k=k, cut=cut, b2=bone2, along=along))
    def limb(s, a, b, ra, rb, m, bone, k=.03, bone2=None, flat=(1, 1, 1), cut=False):
        a, b, f = np.array(a, float), np.array(b, float), np.array(flat, float); R = max(ra, rb) * max(1 / min(f), 1)
        def fn(p):
            q = (p - a) * f; d = (b - a) * f; t = np.clip(q @ d / max(d @ d, 1e-9), 0, 1); return np.linalg.norm(q - t[:, None] * d, axis=1) - (ra + (rb - ra) * t)
        s.add(fn, np.minimum(a, b) - R, np.maximum(a, b) + R, m, bone, k, cut, bone2, (a, b))
    def ball(s, c, r, m, bone, k=.03, R=None, cut=False):
        c, r = np.array(c, float), np.broadcast_to(np.array(r, float), 3); M = np.eye(3) if R is None else R; e = np.abs(M) @ r
        def fn(p):
            q = (p - c) @ M; l = np.linalg.norm(q / r, axis=1); g = np.linalg.norm(q / (r * r), axis=1); return l * (l - 1) / np.maximum(g, 1e-6)
        s.add(fn, c - e, c + e, m, bone, k, cut)
    def slab(s, c, half, m, bone, k=.01, R=None, bevel=.012, cut=False, bend=0.0):
        c, h = np.array(c, float), np.array(half, float); M = np.eye(3) if R is None else R; e = np.abs(M) @ (h + .02) + abs(bend)
        def fn(p):
            q = (p - c) @ M
            if bend: q = q.copy(); q[:, 0] += bend * (q[:, 2] / h[2]) ** 2
            d = np.abs(q) - h + bevel; return np.linalg.norm(np.maximum(d, 0), axis=1) + np.minimum(d.max(1), 0) - bevel
        s.add(fn, c - e, c + e, m, bone, k, cut)
    def ring(s, c, R1, r, m, bone, k=.01, R=None, squash=(1, 1), cut=False):
        c = np.array(c, float); M = np.eye(3) if R is None else R; e = np.abs(M) @ V(R1 * squash[0] + r, r, R1 * squash[1] + r) + .01
        def fn(p):
            q = (p - c) @ M; l = np.hypot(q[:, 0] / squash[0], q[:, 2] / squash[1]) - R1; return np.hypot(l * min(squash), q[:, 1]) - r
        s.add(fn, c - e, c + e, m, bone, k, cut)
    def lathe(s, base, prof, m, bone, k=.01, R=None, thick=None, folds=0, amp=0.0, squash=(1, 1), open_front=0.0, bone2=None, seed=0.0):
        """Spin a profile [(height, radius), ...] around an axis. thick makes it a hollow shell; folds adds pleats that deepen toward the hem."""
        base = np.array(base, float); M = np.eye(3) if R is None else R; y = np.array([q[0] for q in prof], float); r = np.array([q[1] for q in prof], float)
        mr = r.max() + amp + .03; c = base + M @ V(0, (y.min() + y.max()) / 2, 0); e = np.abs(M) @ V(mr * squash[0], (y.max() - y.min()) / 2 + .03, mr * squash[1])
        yo = np.argsort(y); ys, rs = y[yo], r[yo]; span = max(1e-6, ys[-1] - ys[0]); slope = np.gradient(rs, ys) if len(ys) > 1 else np.zeros(1); cosn = 1 / np.sqrt(1 + np.median(np.abs(slope)) ** 2)
        def fn(p):
            q = (p - base) @ M; h = q[:, 1]; x, z = q[:, 0] / squash[0], q[:, 2] / squash[1]; l = np.hypot(x, z); t = np.arctan2(z, x); rr = np.interp(h, ys, rs)
            if folds: rr = rr + amp * np.clip((ys[-1] - h) / span, 0, 1) ** .8 * (np.sin(t * folds + seed + 1.3 * np.sin(h * 5 + seed)) * .7 + .3 * np.sin(t * folds * 2.3 + seed * 2))
            d = (l - rr) * cosn * min(squash)
            if thick: d = np.abs(d) - thick
            d = np.maximum(d, np.maximum(ys[0] - h, h - ys[-1]))
            return np.maximum(d, (open_front - np.abs(t)) * np.maximum(l, .05)) if open_front else d
        s.add(fn, c - e, c + e, m, bone, k, False, bone2, (base + M @ V(0, y.max(), 0), base + M @ V(0, y.min(), 0)))
    def sheet(s, base, prof, m, bone, over, off=.014, thick=.010, k=.008, back=False):
        """A piece of cloth lying on the body: the surface of material `over` (as sculpted so far, arms left out) moved out by `off` and cut to the outline
        prof = [(height, half width), ...] as seen from the front (or the back)."""
        base = np.array(base, float); y = np.array([q[0] for q in prof], float); w = np.array([q[1] for q in prof], float); z = -1 if back else 1
        under = [p for p in s.parts if p["m"] == over and p["b"] in ("chest", "spine", "hips") and not p["cut"]]
        def fn(p):
            f = np.full(len(p), 1.0)
            for u in under: d = u["fn"](p); q = max(u["k"], 1e-4); h = np.clip(.5 + .5 * (f - d) / q, 0, 1); f = f + (d - f) * h - q * h * (1 - h)
            q = p - base; edge = np.maximum(np.abs(q[:, 2]) - np.interp(q[:, 1], y, w), np.maximum(y[0] - q[:, 1], q[:, 1] - y[-1])); return np.maximum(np.maximum(np.abs(f - off) - thick, edge), -q[:, 0] * z)
        s.add(fn, base + V(-.6 if back else 0, y[0], -w.max()), base + V(0 if back else .6, y[-1], w.max()), m, bone, k)
    def skin(s, m, bone="head"):
        """The surface of material m on one bone (or several, in a tuple) as sculpted so far, hollows left out, as a distance function."""
        under = [p for p in s.parts if p["m"] == m and p["b"] in (bone if isinstance(bone, tuple) else (bone,)) and not p["cut"]]
        def fn(p):
            f = np.full(len(p), 1.0)
            for u in under: d = u["fn"](p); q = max(u["k"], 1e-4); h = np.clip(.5 + .5 * (f - d) / q, 0, 1); f = f + (d - f) * h - q * h * (1 - h)
            return f
        return fn
    def touch(s, m, frm, d, bone="head", reach=.16):
        """Where a line from frm along d meets that surface."""
        d = np.array(d, float) / np.linalg.norm(d); t = np.linspace(0, reach, int(reach * 4000)) * s.fk; f = s.skin(m, bone)(np.array(frm)[None] + t[:, None] * d); i = int(np.argmax(f < 0)); assert f[i] < 0, f"no surface from {np.round(frm, 3)} along {np.round(d, 2)} on {bone}"; return np.array(frm) + t[i] * d
    def mask(s, m, over, inside, lo, hi, off=.004, thick=.004, bone="head", k=.003):
        """A stiff film over the face where inside(p) is negative; p is measured from the middle of the head."""
        f = s.skin(over, bone); s.add(lambda p: np.maximum(np.abs(f(p) - off) - thick, inside((p - s.fc) / s.fk)), s.fc + V(*lo) * s.fk, s.fc + V(*hi) * s.fk, m, bone, k)
    def paint(s, m, over, inside, bone="chest", off=.0025, k=.001):
        """Colour the surface of material over (as sculpted so far) wherever inside(p) is negative: stripes, bands, war paint."""
        under = [p for p in s.parts if p["m"] == over and p["b"] == bone and not p["cut"]]; f = s.skin(over, bone)
        s.add(lambda p: np.maximum(f(p) - off, inside(p)), np.min([p["lo"] for p in under], 0) - .02, np.max([p["hi"] for p in under], 0) + .02, m, bone, k)
    # ---- hair
    @staticmethod
    def curve(P, n):
        """n points along a smooth line through P, with two directions across it at each."""
        P = np.array(P, float); Q = np.concatenate([[2 * P[0] - P[1]], P, [2 * P[-1] - P[-2]]]); t = np.linspace(0, len(P) - 1 - 1e-6, n); i = t.astype(int); u = (t - i)[:, None]; a, b, c, d = Q[i], Q[i + 1], Q[i + 2], Q[i + 3]
        C = .5 * (2 * b + (c - a) * u + (2 * a - 5 * b + 4 * c - d) * u ** 2 + (3 * b - a - 3 * c + d) * u ** 3); T = np.gradient(C, axis=0); T /= np.linalg.norm(T, axis=1)[:, None]; side = np.cross(T, V(.31, .17, .93)); side /= np.linalg.norm(side, axis=1)[:, None]; return C, side, np.cross(T, side)
    def lock(s, P, r, m, bone="hair", strands=3, turns=.6, tip=.25, k=.006, root=None):
        """A lock of hair along P: a few strands lying round each other, thick at the root and thin at the tip. More turns make a ringlet. root: the bone of the first third."""
        n = max(8, int(len(P) * 4 + turns * 9)); C, A, B = s.curve(P, n); f = np.linspace(0, 1, n); w = r * (1 - (1 - tip) * f ** 1.6)
        for j in range(strands):
            t = 6.283 * (j / strands + turns * f); L = C + (A * np.cos(t)[:, None] + B * np.sin(t)[:, None]) * (w * .52)[:, None]
            for i in range(n - 1): s.limb(L[i], L[i + 1], w[i] * .62, w[i + 1] * .62, m, root if root and f[i] < .33 else bone, k)
    def plait(s, P, r, m, bone="hair", knots=6, tip=.55, k=.004):
        """Three strands over and under each other, as somebody's grandmother does it."""
        n = knots * 9; C, A, B = s.curve(P, n); f = np.linspace(0, 1, n); w = r * (1 - (1 - tip) * f)
        for j in range(3):
            t = 6.283 * (j / 3 + knots * f / 2); L = C + (A * np.sin(t)[:, None] * .66 + B * np.sin(2 * t)[:, None] * .34) * w[:, None]
            for i in range(n - 1): s.limb(L[i], L[i + 1], w[i] * .50, w[i + 1] * .50, m, bone, k)
    # ---- skeleton and base body
    def body(s, height=1.9, shoulder=.215, hip=.10, arm=1.0, leg=1.0, legs=1.0, head=1.0, spread=40):
        k = height / 1.9; J = s.joints; lift = legs; a = np.radians(spread)
        J.update(root=V(0, 0, 0), hips=V(0, .96 * lift, 0), spine=V(-.01, .96 * lift + .14, 0), chest=V(-.01, .96 * lift + .32, 0), neck=V(-.01, .96 * lift + .565, 0), head=V(.0, .96 * lift + .66, 0))
        sy = .96 * lift + .49; el = V(-.02, sy - .30 * np.cos(a), shoulder + .30 * np.sin(a)); wr = el + V(.07, -.255 * np.cos(a * .85), .255 * np.sin(a * .85))
        J.update(arm_r=V(-.01, sy, shoulder), fore_r=el, hand_r=wr, leg_r=V(0, .92 * lift, hip), shin_r=V(.02, .50 * lift, hip + .015), foot_r=V(-.02, .09, hip + .02))
        for n in ("arm", "fore", "hand", "leg", "shin", "foot"): J[n + "_l"] = J[n + "_r"] * V(1, 1, -1)
        J.update(cape1=V(-.13, sy + .02, 0), cape2=V(-.20, sy - .38, 0), cape3=V(-.26, sy - .78, 0), skirt_f=V(.08, J["hips"][1], 0), skirt_b=V(-.08, J["hips"][1], 0), hair=J["head"] + V(-.08, .16, 0), prop=wr + V(.03, -.08, .04), float=V(0, 1.2, 0))
        for n in J: J[n] = J[n] * k
        s.k, s.ta, s.tl, s.hd = k, arm, leg, head
    def arms(s, m, r=(.062, .048, .044, .034), sides="rl", to=1.0, upper=True):
        for q in sides:
            a, e, w = (s.joints[n + "_" + q] for n in ("arm", "fore", "hand")); t = s.ta * s.k
            if upper: s.limb(a, e, r[0] * t, r[1] * t, m, "arm_" + q, .035)          # leave it out under a long sleeve
            s.limb(e, e + (w - e) * to, r[2] * t, (r[2] + (r[3] - r[2]) * to) * t, m, "fore_" + q, .035); s.ball(e + (w - e) * .28, V(.046, .07, .046) * t, m, "fore_" + q, .04)
            if to >= 1 and upper: s.ball(a + (e - a) * .42, V(.060, .10, .062) * t, m, "arm_" + q, .04)
    # how far each finger is bent at its root and in the middle, in degrees, and how far it stands off to the side; then the thumb: out, across, bend
    HANDS = dict(grip=None, fist=([(74, 172, 0)] * 4, (.25, 1.0, 1.6)), flat=([(4, 8, .16), (2, 6, .04), (4, 10, -.06), (8, 16, -.20)], (1.0, .15, .1)), easy=([(12, 34, .06), (20, 50, 0), (28, 62, 0), (34, 70, -.05)], (.7, .6, .6)),
        point=([(2, 4, .05), (78, 176, 0), (82, 178, 0), (86, 180, 0)], (.2, 1.1, 1.7)), horns=([(2, 6, .12), (80, 176, 0), (80, 176, 0), (4, 8, -.30)], (.1, 1.2, 1.7)), thumb=([(76, 174, 0)] * 4, (1.9, -.25, -.6)),
        dainty=([(46, 92, 0), (30, 66, 0), (12, 34, -.05), (-8, 4, -.26)], (.5, 1.1, 1.0)), spread=([(6, 14, .34), (4, 10, .10), (6, 14, -.14), (10, 20, -.42)], (1.7, .1, 0)), cup=([(34, 62, .10), (36, 64, .03), (38, 66, -.04), (42, 72, -.12)], (1.0, .7, .7)))
    def hand(s, q, m, grip="grip", big=1.0, slim=1.0):
        """grip: one of HANDS, or pinch: all finger tips together, the way Naples asks what on earth you want. big: the whole hand. slim: thickness of the fingers."""
        w, e = s.joints["hand_" + q], s.joints["fore_" + q]; d = (w - e) / np.linalg.norm(w - e); z = 1 if q == "r" else -1; k = s.k * (s.ta * .5 + .5) * big; u = V(1, 0, 0) - d * d[0]; u /= np.linalg.norm(u); v = np.cross(d, u); B = "hand_" + q; f = slim
        s.ball(w + d * .050 * k, V(.040, .048, .024) * k, m, B, .02, np.stack([u, d, v], 1)); pose = s.HANDS.get(grip); c = -v * z
        for i in range(4):
            o = w + d * .088 * k + u * (.030 - i * .020) * k; L = (.046, .052, .048, .038)[i] * k
            if grip == "pinch": tip = w + d * .172 * k + c * .034 * k + u * (.008 - i * .005) * k; p2 = tip; p1 = (o + tip) / 2 - c * .014 * k + u * (.010 - i * .007) * k
            elif pose is None: p1 = o + (d + c * .5) * L * .8; p2 = p1 + (d * .1 + c * 1.0) * L * .7
            else:
                a, b, off = pose[0][i]; a, b = np.radians(a), np.radians(b); p1 = o + (d * np.cos(a) + c * np.sin(a) + u * off) * L * .86; p2 = p1 + (d * np.cos(b) + c * np.sin(b) + u * off) * L * .78
            s.limb(o, p1, .0125 * k * f, .0115 * k * f, m, B, .008 if pose is None else .005); s.limb(p1, p2, .0115 * k * f, .0095 * k * f, m, B, .008 if pose is None else .005)
        t0 = w + (d * .03 + u * .036) * k
        if grip == "pinch": t1 = w + (d * .100 + u * .030 + c * .034) * k; t2 = w + (d * .166 + u * .012 + c * .046) * k
        elif pose is None: t1 = t0 + (d * .035 + u * .020 - v * z * .012) * k; t2 = t1 + (d * .024 - v * z * .016) * k
        else: a, b, g = pose[1]; t1 = t0 + (d * .034 + u * .020 * a + c * .018 * b) * k; t2 = t1 + (d * .024 * (1 - g * .4) + u * (.012 * a - .016 * g) + c * .020 * b) * k
        s.limb(t0, t1, .0150 * k * f, .0130 * k * f, m, B, .012); s.limb(t1, t2, .0130 * k * f, .0105 * k * f, m, B, .01)
    def legs(s, m, r=(.092, .062, .058, .038)):
        for q in "rl":
            a, n, f = (s.joints[x + "_" + q] for x in ("leg", "shin", "foot")); t = s.tl * s.k; s.limb(a, n, r[0] * t, r[1] * t, m, "leg_" + q, .05); s.limb(n, f, r[2] * t, r[3] * t, m, "shin_" + q, .04); s.ball(n + (f - n) * .28 - V(.018, 0, 0) * t, V(.055, .10, .052) * t, m, "shin_" + q, .04)
    def boots(s, m, sole, top=.30, cuff=None, big=1.0):
        for q in "rl":
            f, n = s.joints["foot_" + q], s.joints["shin_" + q]; B = "foot_" + q; t = s.k * big; up = f + (n - f) * (top / .42)
            s.limb(f + V(0, .02, 0), up, .056 * t, .070 * t * s.tl, m, "shin_" + q, .03); s.ball(f + V(.005, -.035, 0) * t, V(.066, .055, .050) * t, m, B, .03); s.limb(f + V(.03, -.038, 0) * t, f + V(.135, -.058, .008 * (1 if q == "r" else -1)) * t, .046 * t, .036 * t, m, B, .03, flat=(1, 1.15, .92))
            if top >= .25: s.ball(f + (n - f) * min(.62, top / .42 - .06) - V(.018, 0, 0) * s.tl * s.k, V(.070, .080, .067) * max(s.tl * s.k, t * .95), m, "shin_" + q, .03)          # a calf inside the boot, or the trousers come through when the knee bends
            s.slab(f + V(.055, -.084, 0) * t, V(.118, .010, .046) * t, sole, B, .01, bevel=.009)
            if cuff is not None: s.ring(up, .066 * t * s.tl, .016 * t, cuff, "shin_" + q, .01)
            for i in range(3): s.ring(f + (n - f) * (.05 + i * .10) + V(.004, 0, 0), .057 * t, .006 * t, sole, "shin_" + q if i else B, .004)
    def torso(s, m, chest=(.125, .17, .185), waist=(.10, .12, .135), hips=(.115, .10, .15), belly=0.0):
        J, k = s.joints, s.k; s.ball(J["chest"] + V(.005, .04, 0) * k, V(*chest) * k, m, "chest", .06); s.ball(J["spine"] + V(.0, .03, 0) * k, V(*waist) * k, m, "spine", .07); s.ball(J["hips"] + V(0, .01, 0) * k, V(*hips) * k, m, "hips", .06)
        s.limb(J["arm_r"] + V(0, .02, -.03) * k, J["arm_l"] + V(0, .02, .03) * k, .062 * k, .062 * k, m, "chest", .06)
        if belly: s.ball(J["spine"] + V(.05, .0, 0) * k, V(.13, .15, .16) * k * belly, m, "spine", .08)
    def grin(s, m, lp, c, k, g, skew=0.0, S=None, wide=1.0):
        """A laughing mouth: the corners go out and up, the teeth show, and the cheeks have to make room."""
        S = S or (lambda *a: V(*a) * k); B = "head"; w, up, op = (.030 + .009 * g) * wide, -.064 + .013 * g, .0050 + .0065 * g; dark, tooth = s.mat((.20, .05, .05), LEATHER, rough=.6), s.mat((.97, .95, .90), LEATHER, rough=.28)
        def line(y, x, rad, mt, kk, cut=False, bow=.30):          # from the middle to the corner in three stretches; bow: how early it turns upwards
            Q = {}
            for z in (1, -1): u = up + .0085 * skew * z; v = w * (1 + .16 * skew * z); Q[z] = [S(x + .1000, y, 0), S(x + .0975, y + (u - y) * bow * .25, v * .34), S(x + .0905, y + (u - y) * bow * 1.5, v * .70), S(x + .0790, u, v)]
            [s.limb(c + Q[z][i] * V(1, 1, z), c + Q[z][i + 1] * V(1, 1, z), rad[i] * k, rad[i + 1] * k, mt, B, kk, cut=cut) for i in range(3) for z in (1, -1)]
        for z in (1, -1): s.ball(c + S(.076, -.036 + .006 * g, .050 * z), S(.027, .021, .023), m, B, .022); s.limb(c + S(.100, -.034, .030 * z), c + S(.085, up + .004, (w + .009) * z), .0036 * k, .0030 * k, m, B, .008, cut=True)
        line(-.0715, .004, (op * 1.25, op * 1.2, op * .9, .0030), m, .004, True); line(-.0735, -.0065, (op * 1.05, op, op * .75, .0024), dark, .003)
        line(-.0672, .0010, (op * .66, op * .64, op * .50, .0014), tooth, .0015, bow=.42)
        line(-.0715 + op * 1.05, .0015, (.0044, .0048, .0040, .0022), lp, .004, bow=.42); line(-.0715 - op * 1.15, .0002, (.0064, .0060, .0048, .0022), lp, .005, bow=.24)

    def face(s, m, iris=(.25, .16, .08), nose=1.0, jaw=1.0, brow=1.0, lips=None, old=0.0, ears=True, eye=1.0, brows=None, lash=False, smile=.5, arch=.5, grin=0.0,
             wide=1.0, long=1.0, chin=1.0, cheek=1.0, hollow=0.0, kind="straight", gap=1.0, lid=(1.0, 0.0, 0.0), skew=0.0, mouth=1.0, quirk=0.0, knit=0.0, bags=0.0, fold=0.0, stick=1.0):
        """eye: size. brows: hair colour of thin eyebrows (leave out when the hero gets bushy ones). lash: painted lids. smile: -1 to 1, lips closed. grin: 0 to 1, teeth and all. arch: how high the brows go.
        wide, long: the face below the eyes. chin, cheek: size. hollow: sunken cheeks. kind: of nose (straight, hook, bulb, button, broad, long). gap: between the eyes. lid: opening of the eyes, how far the outer
        corners rise in degrees, how far the lid hangs. skew: one corner of the mouth higher (+ right). mouth: width. quirk: one brow higher (+ right). knit: brows drawn together. bags: under the eyes. fold: a double chin. stick: how far the ears stand off."""
        H = s.joints["head"]; k = s.k * s.hd; c = H + V(.012, .115, 0) * k; B = "head"; s.fc, s.fk = c, k; S = lambda x, y, z: V(x, y * long if y < 0 else y, z * wide if y < -.02 else z) * k
        s.limb(s.joints["neck"] - V(0, .03, 0) * s.k, H + S(-.004, .045, 0), .052 * s.k, .050 * k, m, "neck", .03)
        s.ball(c + S(-.018, .030, 0), V(.106, .108, .088) * k, m, B, .04); s.ball(c + S(.026, -.030, 0), V(.074, .092 * long, .070 * wide) * k, m, B, .04)                      # skull, face
        s.limb(c + S(-.005, -.070, .048 * jaw), c + S(.062, -.108, .012), .026 * k * jaw, .024 * k, m, B, .035); s.limb(c + S(-.005, -.070, -.048 * jaw), c + S(.062, -.108, -.012), .026 * k * jaw, .024 * k, m, B, .035)
        s.ball(c + S(.074, -.114, 0), V(.024, .020, .026 * jaw) * k * chin, m, B, .025)                                                                                 # chin
        E = .0225 * eye                                                                                                                                       # eyes a third too big, so they can be read from the street
        for z in (1, -1):
            s.ball(c + S(.066, -.036, .046 * z), V(.030, .025, .026) * k * cheek, m, B, .03); s.limb(c + S(.088, .037 - .007 * knit + .004 * quirk * z, .014 * z), c + S(.068, .041 + .004 * knit + .008 * quirk * z, .060 * z), .0125 * k * brow, .0095 * k * brow, m, B, .016)
            s.ball(c + S(.106, .004, .035 * z * gap), V(.020, .019 * eye, .028 * eye) * k, m, B, .018, cut=True)                                                       # eye sockets
            if ears: o = .008 * (stick - 1) * z; s.ball(c + S(-.012, -.006, .090 * z + o), V(.026, .036, .011) * k * (stick * .4 + .6), m, B, .012, rot((0, 1, 0), 24 * z * stick)); s.ball(c + S(-.006, -.004, .099 * z + o), V(.013, .020, .007) * k * (stick * .4 + .6), m, B, .006, rot((0, 1, 0), 24 * z * stick), cut=True)
            if hollow: s.ball(c + S(.070, -.068, .066 * z), V(.026, .026, .017) * k * hollow, m, B, .02, cut=True); s.limb(c + S(.078, -.030, .050 * z), c + S(.030, -.022, .080 * z), .013 * k, .010 * k, m, B, .02)
            if bags: s.limb(c + S(.092, -.022, .022 * z * gap), c + S(.084, -.024, .050 * z * gap), .0070 * k * bags, .0055 * k * bags, m, B, .006)
        if fold: s.ball(c + S(.036, -.122, 0), V(.050, .024, .050) * k * fold, m, B, .02)
        n0, n1, r0, r1, wing = dict(straight=((.096, .022), (.118 + .012 * nose, -.024), .0090, .0135 * nose, .012), hook=((.100, .020), (.119 + .012 * nose, -.036), .0085, .0110 * nose, .011), bulb=((.096, .014), (.112 + .008 * nose, -.020), .0085, .0120 * nose, .014),
            button=((.092, .012), (.112 + .006 * nose, -.017), .0075, .0118 * nose, .009), broad=((.096, .018), (.112 + .010 * nose, -.024), .0110, .0140 * nose, .020), long=((.096, .024), (.124 + .016 * nose, -.034), .0075, .0095 * nose, .009))[kind]
        s.limb(c + S(*n0, 0), c + S(*n1, 0), r0 * k, r1 * k, m, B, .014)
        if kind == "hook": s.limb(c + S(.106, .012, 0), c + S(.116 + .010 * nose, -.006, 0), .0085 * k, .0095 * k * nose, m, B, .010)
        if kind == "bulb": s.ball(c + S(.114 + .008 * nose, -.024, 0), V(.0155, .0150, .0170) * k * nose, m, B, .006)
        for z in (1, -1): s.ball(c + S(.108, -.029 if kind != "button" else -.022, wing * z), V(.011, .009, .009) * k * (nose if kind != "button" else .85), m, B, .009)
        if old:
            for z in (1, -1): s.limb(c + S(.100, -.030, .026 * z), c + S(.088, -.066, .040 * z), .004 * k * old, .003 * k * old, m, B, .01, cut=True)
        # mouth: an upper lip with two peaks, a fuller lower one, and the line between them, whose corners say how things are going
        lp = s.mat(lips, SKIN, rough=.42) if lips is not None else m
        if grin: s.grin(m, lp, c, k, grin, skew, S, mouth)
        else:
            S0 = S; S = lambda x, y, z: S0(x, y, z * mouth); Up = lambda z: .0085 * (smile + skew * z * .8)
            for z in (1, -1):
                up = Up(z)
                s.limb(c + S(.1010, -.0605, .0015 * z), c + S(.1020, -.0580, .0075 * z), .0055 * k, .0062 * k, lp, B, .004); s.limb(c + S(.1020, -.0580, .0075 * z), c + S(.0860, -.0635 + up, .0290 * z), .0062 * k, .0022 * k, lp, B, .004)
                s.limb(c + S(.1000, -.0735, 0), c + S(.0870, -.0660 + up, .0265 * z), .0092 * k, .0024 * k, lp, B, .005)
            for z in (1, -1): up = Up(z); s.limb(c + S(.1100, -.0665, 0), c + S(.0985, -.0665 + up * .5, .0175 * z), .0020 * k, .0020 * k, lp, B, .003, cut=True); s.limb(c + S(.0985, -.0665 + up * .5, .0175 * z), c + S(.0890, -.0650 + up * 1.2, .0315 * z), .0020 * k, .0016 * k, lp, B, .003, cut=True)
            S = S0
        s.iris = np.array(iris, float); s.eyes = [c + S(.0690, .004, .0345 * gap), c + S(.0690, .004, -.0345 * gap)]; s.eye_r = E * k
        if brows is not None or lash: hr = s.mat(brows if brows is not None else (.06, .035, .03), HAIR)
        F = lambda *a: V(*a) * k
        for e, z in zip(s.eyes, (1, -1)):
            s.ball(e, s.eye_r + .0036 * k, m, B, .007); s.ball(e + V(.90 * E, (-.05 - lid[2]) * E, .0012 * z) * k, V(.76 * E, .50 * E * lid[0], .83 * E) * k, m, B, .0022, rot((1, 0, 0), -(7 + lid[1]) * z), cut=True)          # lids, then the opening
            s.limb(e + F(.80 * E, .62 * E, -.62 * E * z), e + F(.58 * E, .60 * E, .80 * E * z), .0026 * k, .0022 * k, m, B, .003)                                                        # lid crease
            if lash: P = [e + F(.86 * E, .34 * E, -.66 * E * z), e + F(1.06 * E, .52 * E, 0), e + F(.74 * E, .40 * E, .84 * E * z), e + F(.36 * E, .62 * E, 1.28 * E * z)]; [s.limb(P[i], P[i + 1], (.0019, .0032, .0030)[i] * k, (.0032, .0030, .0008)[i] * k, hr, B, .002) for i in range(3)]
            if brows is not None: y = .0385 + .006 * arch + .0065 * quirk * z; P = [c + S(.1050, y - .004 * arch + .0075 * smile - .009 * knit, .0165 * z), c + S(.1000, y + .006 * arch, .040 * z), c + S(.0905, y + .004 * arch, .058 * z), c + S(.0740, y - .004, .076 * z)]; [s.limb(P[i], P[i + 1], (.0058, .0056, .0046)[i] * k, (.0056, .0046, .0018)[i] * k, hr, B, .003) for i in range(3)]
    # ---- mesh
    def fields(s, lo, hi, voxel):
        n = np.ceil((hi - lo) / voxel).astype(int) + 1; F = np.full((len(s.mats), *n), 1.0, np.float32)
        for p in s.parts:                                                                                                                                   # in the order they were sculpted
            i0 = np.clip(np.floor((p["lo"] - .07 - lo) / voxel).astype(int), 0, n); i1 = np.clip(np.ceil((p["hi"] + .07 - lo) / voxel).astype(int) + 1, 0, n)
            if np.any(i1 <= i0): continue
            sl = tuple(slice(i0[a], i1[a]) for a in range(3)); g = np.stack(np.meshgrid(*[np.arange(i0[a], i1[a]) for a in range(3)], indexing="ij"), -1); d = p["fn"](g.reshape(-1, 3) * voxel + lo).reshape(g.shape[:3]).astype(np.float32); cur = F[p["m"]][sl]; k = max(p["k"], 1e-4)
            if p["cut"]: h = np.clip(.5 - .5 * (cur + d) / k, 0, 1); F[p["m"]][sl] = cur + (-d - cur) * h + k * h * (1 - h)
            else: h = np.clip(.5 + .5 * (cur - d) / k, 0, 1); F[p["m"]][sl] = cur + (d - cur) * h - k * h * (1 - h)
        big = s.relief
        for m, (c, kind, *_) in enumerate(s.mats):                                                                                                          # surface relief; same pattern for every cloth so layers never tear through each other
            f = F[m].ravel(); near = np.flatnonzero(np.abs(f) < .05 * max(1, big)); q = np.stack(np.unravel_index(near, F[m].shape), 1) * voxel + lo
            if kind == CLOTH: f[near] += .0038 * wob(q * V(1.5, .45, 1.5), 13, 1) + .0010 * wob(q, 40, 1)
            elif kind == HAIR: f[near] += .0045 * wob(q * V(1.6, .30, 1.6), 34, 2)
            elif kind == STONE: f[near] += big * (.0060 * wob(q, 11 / big, 3) + .0030 * wob(q, 31 / big, 4))
            elif kind == LEATHER: f[near] += .0014 * wob(q, 26, 5)
            elif kind == WOOD: f[near] += .0020 * wob(q * V(1, .25, 1), 40, 6)
            elif kind == METAL: f[near] += .0009 * wob(q, 16, 7)
        return F
    def surface(s, F, lo, voxel, budgets, keep):
        nm = len(F); D = F.min(0); two = np.partition(F, 1, axis=0)[1] if nm > 1 else np.ones_like(D); own = F.argmin(0); hide = max(.008, 1.2 * voxel); raw = []
        at = lambda G, w: map_coordinates(G, w.T, order=1, mode="nearest")
        for m in range(nm):
            if F[m].min() >= 0 or F[m].max() <= 0: continue
            v, t, _, _ = marching_cubes(F[m], 0.0); other = np.where(own == m, two, D); buried = at(other, v) < -hide; t = t[~buried[t].all(1)]; t = t[keep(v[t].mean(1) * voxel + lo)]
            if len(t) < 4: continue
            u, t = np.unique(t, return_inverse=True); raw.append((m, v[u].astype(np.float32), t.reshape(-1, 3).astype(np.int32)))
        total = sum(len(t) for _, _, t in raw); res = []
        for budget in budgets:
            out = []; base = 0
            for m, v, t in raw:
                want = max(60, int(budget * len(t) / max(1, total)))
                for agg in (3, 5, 7, 9):                                                                                                                    # gentle first; push harder only if the budget is not met
                    if len(t) > want * 1.08: v, t = fast_simplification.simplify(v, t, 1 - want / len(t), agg=agg)
                P = v * voxel + lo; fn = np.cross(P[t[:, 1]] - P[t[:, 0]], P[t[:, 2]] - P[t[:, 0]]); gr = np.stack([at(np.roll(F[m], -1, a) - np.roll(F[m], 1, a), v) for a in range(3)], 1); L = np.linalg.norm(gr, axis=1)
                if (fn * gr[t].mean(1)).sum() < 0: t = t[:, ::-1]; fn = -fn
                av = np.zeros_like(P); [np.add.at(av, t[:, j], fn) for j in range(3)]; av /= np.maximum(np.linalg.norm(av, axis=1, keepdims=True), 1e-12)
                N = gr / np.maximum(L, 1e-9)[:, None]; weak = (L < .5 * voxel) | ((N * av).sum(1) < .2); N[weak] = av[weak]; bad = np.linalg.norm(N, axis=1) < .5; N[bad] = (0, 1, 0)   # never ship a zero normal
                ao = np.ones(len(v))
                for h, w in ((.03, .32), (.08, .30), (.18, .26)): h2 = h * max(1, s.relief * .6); ao -= w * np.clip(1 - at(D, v + N * h2 / voxel) / h2, 0, 1)
                curve = np.clip((at(gaussian_filter(F[m], .017 / voxel), v) - at(F[m], v)) / .0078 * 1.6, -1, 1)
                out.append((P, N, np.full(len(v), m), ao, curve, t[:, ::-1] + base)); base += len(v)                                                         # Godot front faces wind clockwise
            res.append(out)
        return res
    def build(s, path, voxel=.0078, faces=26000, extra=None, hi=True, relief=1.0):
        s.relief = relief; solid = [p for p in s.parts if not p["cut"]]; lo = np.min([p["lo"] for p in solid], 0) - .04; hi_ = np.max([p["hi"] for p in solid], 0) + .04; lo[1] = max(lo[1], getattr(s, "floor", -9.)); budgets = [faces] + ([120000] if hi else [])
        if hasattr(s, "fc"):
            a, b = s.fc - V(.20, .150, .175) * s.fk, s.fc + V(.20, .175, .175) * s.fk; inside = lambda c, pad: np.all((c > a - pad) & (c < b + pad), 1)
            body = s.surface(s.fields(lo, hi_, voxel), lo, voxel, [int(f * .72) for f in budgets], lambda c: ~inside(c, -.010)); fine = .0036 * s.fk
            face = s.surface(s.fields(a - .02, b + .02, fine), a - .02, fine, [int(f * .28) for f in budgets], lambda c: inside(c, 0.0)); parts = [x + y for x, y in zip(body, face)]
        else: parts = s.surface(s.fields(lo, hi_, voxel), lo, voxel, budgets, lambda c: np.ones(len(c), bool))
        return [s.finish(path.replace(".bin", x + ".bin"), g, extra) for x, g in zip(("", "_hi"), parts)]
    def finish(s, path, group, extra):
        n = 0; T = []
        for g in group: T.append(g[5] - g[5].min() + n); n += len(g[0])
        P, N, mi, ao, curve = (np.concatenate([g[i] for g in group]) for i in range(5)); t = np.concatenate(T)
        col = np.array([m[0] for m in s.mats])[mi]; kind = np.array([m[1] for m in s.mats])[mi]; glow = np.array([m[2] for m in s.mats])[mi]; rough = np.array([m[3] for m in s.mats], float)[mi]; metal = np.array([m[4] for m in s.mats], float)[mi]
        tone = 1 + .10 * wob(P, 7, 3) + .06 * wob(P, 23, 5); wear = np.clip(-curve, 0, 1); pit = np.clip(curve, 0, 1); col = col * tone[:, None]
        hard = np.isin(kind, (METAL, LEATHER, WOOD, STONE)); col = np.where(hard[:, None], col * (1 + .85 * wear[:, None]) * (1 - .45 * pit[:, None]), col * (1 - .22 * pit[:, None])); rough = np.where(kind == METAL, rough - .12 * wear + .25 * pit, rough)
        if hasattr(s, "eyes"):
            sk = kind == SKIN; c0, k0 = s.fc, s.fk; blush = sum(np.exp(-((P - (c0 + V(.075, -.035, .045 * z) * k0)) ** 2).sum(1) / (2 * (.022 * k0) ** 2)) for z in (1, -1)) + .7 * np.exp(-((P - (c0 + V(.13, -.026, 0) * k0)) ** 2).sum(1) / (2 * (.014 * k0) ** 2)); col[sk] = col[sk] * (1 + np.outer(blush[sk], [.10, -.16, -.16]))
            lash = sum(np.exp(-(((P - (q + V(.016, .013, 0) * k0)) / (V(.010, .0055, .022) * k0)) ** 2).sum(1) / 2) for q in s.eyes); col[sk] = col[sk] * (1 - .72 * np.clip(lash[sk], 0, 1))[:, None]
        if extra: col, rough, glow = extra(P, N, col, rough, glow, mi)
        W = np.zeros((len(P), len(BONES)), np.float32)                                                                                                     # skin weights from nearby volumes
        for p in s.parts:
            if p["cut"]: continue
            box = np.all((P > p["lo"] - .06) & (P < p["hi"] + .06), 1) & (mi == p["m"])
            if not box.any(): continue
            w = np.exp(-np.maximum(p["fn"](P[box]), -.02) / .020); b = BONES.index(p["b"])
            if p["b2"]:
                a0, a1 = p["along"]; ax = a1 - a0; f = np.clip((P[box] - a0) @ ax / max(ax @ ax, 1e-9), 0, 1); chain = [p["b"], *([p["b2"]] if isinstance(p["b2"], str) else p["b2"])]; x = f * (len(chain) - 1)
                for i, c in enumerate(chain): W[box, BONES.index(c)] += w * np.clip(1 - np.abs(x - i), 0, 1)
            else: W[box, b] += w
        W[W.sum(1) == 0, 0] = 1; top = np.argsort(-W, 1)[:, :4]; tw = np.take_along_axis(W, top, 1); tw /= tw.sum(1, keepdims=True)
        C = np.concatenate([np.clip(col, 0, 1) ** 2.2, np.clip(ao, .12, 1)[:, None]], 1); SF = np.stack([rough, metal], 1); KG = np.stack([kind, glow], 1).astype(float)
        if hasattr(s, "eyes"):
            seg = 20; ang = np.radians([0, 10, 20.5, 21, 32, 43, 43.5, 48, 49, 62, 80, 100]); dark = np.array(s.iris) * .35
            tint = [(.01,) * 3] * 3 + [tuple(np.array(s.iris) * .8), tuple(np.array(s.iris) * 1.35), tuple(s.iris), tuple(dark), tuple(dark), (.88, .85, .81), (.92, .90, .87), (.80, .72, .68), (.5, .36, .32)]
            for q in s.eyes:
                th = np.arange(seg) * 2 * np.pi / seg; d = np.stack([np.repeat(np.cos(ang), seg), np.outer(np.sin(ang), np.cos(th)).ravel(), np.outer(np.sin(ang), np.sin(th)).ravel()], 1); toe = -np.sign(q[2]) * .03; d = d @ rot((0, 1, 0), np.degrees(toe)).T; o = len(P)
                i, j = np.meshgrid(np.arange(len(ang) - 1), np.arange(seg), indexing="ij"); a0, a1 = i * seg + j, i * seg + (j + 1) % seg; b0, b1 = a0 + seg, a1 + seg; ft = np.concatenate([np.stack([a0, b0, b1], -1).reshape(-1, 3), np.stack([a0, b1, a1], -1).reshape(-1, 3)])
                nn = np.cross(d[ft[:, 1]] - d[ft[:, 0]], d[ft[:, 2]] - d[ft[:, 0]]); m0 = (nn * d[ft].mean(1)).sum(1); ft = np.where((m0 > 0)[:, None], ft[:, ::-1], ft)
                P = np.concatenate([P, q + d * s.eye_r]); N = np.concatenate([N, d]); shade = np.clip(1 - 1.1 * np.clip(d[:, 1] + .10, 0, 1), .25, 1); C = np.concatenate([C, np.concatenate([np.repeat(np.array(tint) ** 2.2, seg, 0), shade[:, None]], 1)]); k = len(d)
                SF = np.concatenate([SF, np.tile([.10, 0.], (k, 1))]); KG = np.concatenate([KG, np.tile([float(EYE), 0.], (k, 1))]); top = np.concatenate([top, np.tile([BONES.index("head"), 0, 0, 0], (k, 1))]); tw = np.concatenate([tw, np.tile([1., 0, 0, 0], (k, 1))]); t = np.concatenate([t, ft + o])
        return s.write(path, P, N, C, SF, KG, top, tw, t)
    def write(s, path, P, N, C, SF, KG, top, tw, t):
        head = json.dumps(dict(bones=[dict(name=b, parent=BONES.index(PARENT[b]) if PARENT[b] else -1, at=[round(float(x), 5) for x in s.joints[b]]) for b in BONES], verts=len(P), tris=len(t), **({"ink": [float(x) for x in s.ink]} if hasattr(s, "ink") else {}))).encode(); pr = np.zeros(len(P)); q = getattr(s, "print", pr); pr[:len(q)] = q
        with open(path, "wb") as f:
            f.write(struct.pack("<I", len(head))); f.write(head)
            for a, ty in ((P, "<f4"), (N, "<f4"), (C, "<f4"), (SF, "<f4"), (KG, "<f4"), (np.concatenate([P, pr[:, None]], 1), "<f4"), (top, "<i4"), (tw, "<f4"), (t, "<i4")): f.write(np.ascontiguousarray(a).astype(ty).tobytes())
        return len(P), len(t)
