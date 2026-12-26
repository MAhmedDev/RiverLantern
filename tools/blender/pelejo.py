"""Pelejo, the sloth who delivers (Iquitos). Measured off review/reference/pelejo.   tools/build_models.sh sculpted pelejo
blender -b --factory-startup --python-exit-code 1 --python tools/blender/pelejo.py -- <folder> [bare]      bare: without the parcel, to compare with the sheet"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from clay import *
ARGS = sys.argv[sys.argv.index("--") + 1:]; BARE = "bare" in ARGS
S = 1.72 / 421                                      # metres in one point of sheet.jpg, where he is 421 high and stands at 476
H = lambda y: (476 - y) * S
FUR, DARK, CREAM, MASK, MOSS = V(.56, .42, .29), V(.36, .26, .20), V(.86, .74, .55), V(.33, .20, .15), V(.38, .52, .20)
at = lambda x, y, z: V(x * S, H(y), z * S)          # forward from his middle, height on the sheet, to his right

J = dict(root=V(0, 0, 0), hips=at(-4, 390, 0), spine=at(-4, 350, 0), chest=at(-6, 290, 0), neck=at(-8, 226, 0), head=at(-6, 204, 0), cape1=at(-90, 240, 0), cape2=at(-100, 290, 0), cape3=at(-100, 330, 0), skirt_f=at(50, 390, 0), skirt_b=at(-50, 390, 0), hair=at(-6, 60, 0), float=V(0, 1.2, 0))
for q, z in (("r", 1), ("l", -1)): J.update({"arm_" + q: at(-12, 234, 72 * z), "fore_" + q: at(-10, 294, 122 * z), "hand_" + q: at(-4, 350, 150 * z), "leg_" + q: at(-6, 396, 44 * z), "shin_" + q: at(-5, 432, 44 * z), "foot_" + q: at(-8, 460, 44 * z)})
J["prop"] = at(-2, 396, 152)
f = Figure(J)
row = lambda y, b, fr, w: (H(y), b * S, fr * S, w * S)
g = np.random.default_rng(5); FURRY = COAT

def lock(p, down, out, long, thick):
    """A lock of fur: it starts under the skin, runs downhill and lifts off at its tip."""
    p, down, out = (np.array(a, float) / (1 if i == 0 else np.linalg.norm(a)) for i, a in enumerate((p, down, out))); down = down - out * (down @ out); down /= np.linalg.norm(down); s = np.cross(down, out); a = np.arange(14) * 2 * np.pi / 14; rings = []
    for k, w, h, up in ((0, .5, .5, -.75), (.18, .95, .62, -.45), (.42, 1.0, .58, -.22), (.68, .74, .44, -.10), (.88, .38, .26, -.02), (1, .10, .08, .04)): rings.append(p + down * long * k + out * thick * up + thick * (w * 1.25 * np.cos(a)[:, None] * s + h * np.sin(a)[:, None] * out))
    return grid(rings)
def furred(P, N, deep=.004):
    """Strands that run downhill, pressed into the clay."""
    return P + N * (deep * noise(P * V(1, .22, 1), 34, 3) + .004 * noise(P * V(1, .5, 1), 11, 8))[:, None]
def coat(P, N):
    under = smooth(.3, -.8, N[:, 1])[:, None]; s = noise(P * V(1, .16, 1), 42, 2)[:, None]; low = (.35 * smooth(H(330), H(420), P[:, 1]))[:, None]
    c = FUR * (1 - .18 * under) + V(.09, .08, .06) * s; return c * (1 - low) + DARK * low

# ---- a body like a sack of post
BODY = [row(190, -34, 22, 42), row(208, -52, 42, 68), row(232, -66, 54, 84), row(260, -76, 64, 95), row(290, -82, 73, 101), row(330, -82, 76, 100), row(368, -74, 73, 90), row(394, -58, 58, 68), row(412, -34, 40, 42), row(419, -14, 18, 20)]
B = spline(BODY, 200)
def skin(t, y, off=0.0):
    """A point on his body: t round it from the front (towards his right), and which way is out there."""
    k = np.array([np.interp(H(y), B[::-1, 0], B[::-1, i]) for i in (1, 2, 3)]); c, s = np.cos(t), np.sin(t); q = 2 / 2.2; p = V((k[0] + k[1]) / 2 + (k[1] - k[0]) / 2 * np.sign(c) * abs(c) ** q, H(y), k[2] * np.sign(s) * abs(s) ** q)
    lean = np.interp(y, [190, 230, 290, 340, 400], [.9, .45, .1, -.1, -.8]); n = V(c, lean, s); n /= np.linalg.norm(n); return p + n * off * S, n
def moss(P, c):
    for t, y, r in ((2.6, 372, 15), (-2.5, 384, 12), (-1.9, 352, 10), (1.75, 366, 13), (.95, 388, 9)):
        d = np.linalg.norm(P - skin(t, y)[0], axis=1) / S + 3.5 * noise(P, 40, t); m = (smooth(r, r * .62, d) * .85)[:, None]; c = c * (1 - m) + (MOSS + V(.10, .10, .04) * noise(P, 55, 1)[:, None]) * m
    return c
def front(P, N):
    d = np.sqrt((P[:, 2] / (62 * S)) ** 2 + ((P[:, 1] - H(312)) / (90 * S)) ** 2) + .05 * noise(P * V(1, .3, 1), 40, 6); t = (smooth(1.05, .93, d) * (P[:, 0] > 0))[:, None]
    return moss(P, coat(P, N) * (1 - t) + (CREAM + V(.05, .05, .05) * noise(P * V(1, .16, 1), 42, 2)[:, None]) * t)
def trunk(P): a = smooth(H(325), H(270), P[:, 1]); b = smooth(H(382), H(412), P[:, 1]); return {"chest": a, "hips": b * (1 - a), "spine": (1 - a) * (1 - b)}
tufts = []
for y in (284, 306, 328, 350, 372, 392, 406):
    for t in np.arange(-3.0, 3.1, .33) + g.uniform(-.15, .15):
        if abs(t) < .62 and y < 400: continue
        p, n = skin(t + g.uniform(-.1, .1), y + g.uniform(-13, 13)); tufts.append(lock(p, V(-.1 * n[0], -1, .1 * n[2]), n, g.uniform(34, 54) * S, g.uniform(9, 16) * S))
f.add(clay([tower(BODY, 2.2)] + tufts, voxel=.0095, soft=3, shape=furred), front, FURRY, trunk, rough=.85, share=1.3)

# ---- head: the calmest face in the city
def groove(P): return (P[:, 1] - H(183 - 13 * (np.minimum(np.abs(P[:, 2]) / S, 46) / 46) ** 2)) / S                                             # his smile, as the height above it
def patch(P, z): x, y = P[:, 2] / S * z - 46, (H(148) - P[:, 1]) / S; a = .42; u, v = x * np.cos(a) + y * np.sin(a), y * np.cos(a) - x * np.sin(a); return np.sqrt((u / 31) ** 2 + (v / 15) ** 2)
def head(P, N):
    fur = smooth(.2, -.5, N[:, 0]) + smooth(60 * S, 74 * S, np.abs(P[:, 2])); P = P + N * (.0035 * noise(P * V(1, .22, 1), 34, 3) * np.clip(fur, 0, 1) + .003 * noise(P, 9, 4))[:, None]
    on = (np.abs(P[:, 2]) < 50 * S) * (P[:, 0] > 30 * S); return P - N * (.008 * np.exp(-(groove(P) / 4.5) ** 2) * on)[:, None]
def face(P, N):
    c = coat(P, N); d = np.sqrt((P[:, 2] / (74 * S)) ** 2 + ((P[:, 1] - H(158)) / (52 * S)) ** 2) + .03 * noise(P, 38, 6); t = (smooth(1.04, .95, d) * smooth(18 * S, 34 * S, P[:, 0]))[:, None]; c = c * (1 - t) + CREAM * t
    for z in (1, -1): t = (smooth(1.08, .92, patch(P, z) + .03 * noise(P, 38, 6)) * (P[:, 0] > 20 * S) * (P[:, 2] * z > 0))[:, None]; c = c * (1 - t) + MASK * t
    return c
SKULL = [row(56, -26, 14, 34), row(70, -58, 34, 64), row(92, -76, 52, 82), row(140, -85, 62, 95), row(176, -78, 62, 86), row(202, -54, 44, 62), row(219, -20, 16, 28)]
MUZZLE = [(20, 116, 208, 70), (50, 128, 206, 62), (72, 142, 202, 50), (88, 150, 195, 36), (97, 157, 186, 20)]
cheeks = [lock(at(x, y, z * w), V(-.25, -1, .30 * z), V(.1, -.1, z), l * S, k * S) for z in (1, -1) for x, y, w, l, k in ((24, 150, 79, 40, 13), (2, 152, 88, 44, 15), (-22, 156, 90, 42, 15), (-46, 158, 82, 40, 14), (14, 174, 74, 36, 13), (-10, 178, 76, 36, 14), (-34, 180, 72, 34, 14))] + [lock(at(x, 168, z), V(0, -1, 0), V(-1, 0, .3 * np.sign(z)), 40 * S, 15 * S) for x, z in ((-80, 0), (-78, 30), (-78, -30), (-70, 56), (-70, -56))]
HEAD = clay([tower(SKULL, 2.25), snout([(x * S, H(b), H(a), w * S) for x, a, b, w in MUZZLE], 2.1)] + [ball(at(44, 180, 34 * z), V(28, 20, 24) * S) for z in (1, -1)] + cheeks, voxel=.0085, soft=4, shape=head); f.add(HEAD, face, FURRY, "head", rough=.8, share=1.7)
on_face = BVHTree.FromPolygons(HEAD[0].tolist(), HEAD[1].tolist()); smile = [on_face.ray_cast(Vector(at(200, 183 - 13 * (abs(z) / 46) ** 2, z)), Vector((-1, 0, 0)))[0] for z in np.linspace(-47, 47, 19)]
f.add(tube([V(*p) + V(.0005, 0, 0) for p in smile], np.concatenate([[1.0], np.linspace(1.7, 2.3, 9), np.linspace(2.2, 1.7, 8), [1.0]]) * S, n=10, m=60), V(.24, .11, .11), LEATHER, "head", rough=.6, share=.8, shade=.3)
f.add(clay([ball(at(95, 157, 0), V(11, 12, 20) * S), ball(at(94, 152, 0), V(12, 9, 16) * S)], voxel=.006, soft=4, shape=lambda P, N: P - N * sum(.012 * np.exp(-(((P[:, 2] / S - 9 * z) / 4) ** 2 + ((P[:, 1] - H(162)) / S / 3.4) ** 2)) for z in (1, -1))[:, None]), V(.16, .10, .13), LEATHER, "head", rough=.22)
for z in (1, -1):
    c = at(49, 146, 38 * z); f.eye(c, 18 * S, V(1, -.05, .20 * z), (.27, .17, .10), wide=1.3)
    for tilt, a1, r, up in ((14, 80, 19.8, 1), (14, 56, 19.2, -1)):                                                                              # half shut, and in no hurry to change that
        n = rot((0, 1, 0), -14 * z) @ rot((0, 0, 1), tilt) @ rot((1, 0, 0), 9 * z * up) @ V(0, up, 0); u = np.cross(n, V(0, 0, 1)); u /= np.linalg.norm(u); M = np.stack([u, n, np.cross(u, n)], 1); t = np.radians(np.linspace(4, a1, 16))
        f.add(turned(c, [(np.cos(a) * r * S, np.sin(a) * r * S) for a in t] + [(np.cos(t[-1]) * r * S - .8 * S, (np.sin(t[-1]) * r - 2.6) * S)], M, 36), V(.45, .31, .22), SKIN, "head", rough=.6)

# ---- a crash helmet. You never know
def ribbon(P, N, wide, thick, m=60, power=3.2, k=16, ends=.5):
    """A flat band along points P that lies on a surface whose outside is N."""
    Q = spline(np.concatenate([np.array(P, float), np.array(N, float)], 1), m); C, n = Q[:, :3], Q[:, 3:]; d = np.gradient(C, axis=0); d /= np.linalg.norm(d, axis=1, keepdims=True); n = n - d * (n * d).sum(1, keepdims=True); n /= np.linalg.norm(n, axis=1, keepdims=True); s = np.cross(d, n); c, e = circle(k, power)
    w = np.ones(m); w[0] = w[-1] = ends; return grid([C[i] + n[i] * c[:, None] * thick * w[i] + s[i] * e[:, None] * wide * w[i] for i in range(m)])
def shell(a, u, grow=0.0):
    """a: round his head from the front; u: 0 at the crown, 1 at the rim, which sits high over the brow and low behind the ears."""
    c, s = np.cos(a), np.sin(a); rim = 100 + 32 * smooth(1.0, -.25, c) + 12 * smooth(-.2, -1, c); mid = 112.0; w = u * (np.arccos((mid - rim) / 88) if rim < mid else np.pi / 2 + (rim - mid) / 88)
    y = mid - (88 + grow) * np.cos(w) if w < np.pi / 2 else mid + (w - np.pi / 2) * 88; r = np.sin(w) ** .86 if w < np.pi / 2 else 1 - .25 * (w - np.pi / 2) ** 2
    q = 2 / 2.2; return at(-6 + (90 + grow) * r * np.sign(c) * abs(c) ** q * (.93 if c > 0 else 1.0), y, (102 + grow) * r * np.sign(s) * abs(s) ** q)
A = np.arange(88) * 2 * np.pi / 88; U = np.concatenate([[.02], np.linspace(.07, 1, 34)])
f.add(grid([np.array([shell(a, u) for a in A]) for u in U] + [np.array([shell(a, u, -7) for a in A]) for u in U[::-1]], closed=True), lambda P, N: V(.98, .66, .05) * (1 - .14 * smooth(H(60), H(125), P[:, 1])[:, None]), LEATHER, "head", rough=.22, share=1.1)
f.add(tube([shell(a, 1.0, -2.5) for a in A[::2]], 4.2 * S, n=12, m=88, closed=True), V(.17, .19, .28), LEATHER, "head", rough=.6)
over = [(0.0, u) for u in np.linspace(.94, .06, 9)] + [(np.pi, u) for u in np.linspace(.06, .92, 12)]; P0 = np.array([shell(a, u, 1.5) for a, u in over]); N0 = P0 - at(-6, 118, 0); f.add(ribbon(P0, N0, 16.5 * S, 4.6 * S, m=70), V(.90, .17, .11), LEATHER, "head", rough=.3)
for z in (1, -1):
    f.add(ball(shell(z * 1.62, .93, 1), V(8, 8, 4) * S, n=20), V(.75, .77, .82), METAL, "head", rough=.35, metal=.7)
    f.add(ribbon([at(2, 124, 97 * z), at(8, 150, 97.5 * z), at(20, 180, 90 * z), at(34, 204, 62 * z), at(43, 219, 26 * z), at(44, 222, 0)], [V(0, 0, z), V(.1, 0, z), V(.3, -.4, z), V(.5, -.9, .6 * z), V(.4, -1, .1 * z), V(.4, -1, 0)], 5 * S, 2.6 * S, m=34), V(.17, .19, .28), CLOTH, "head", rough=.7)
f.add(box(at(44, 221, 0), V(6, 9, 20) * S, rot((0, 0, 1), -22), .35), V(.17, .19, .28), LEATHER, "head", rough=.4)

# ---- the box: hot when it left
RED, REDD = V(.90, .20, .13), V(.62, .10, .09); mid = at(-134, 252, 0)
def bag(P, N): seam = smooth(4.5, 2.5, np.abs(P[:, 1] / S - H(316) / S))[:, None]; return RED * (1 - .16 * smooth(H(270), H(336), P[:, 1])[:, None]) * (1 - .45 * seam)
f.add(clay([box(mid, V(43, 84, 97) * S, None, .16)], voxel=.012, soft=3, shape=lambda P, N: P + N * (.006 * noise(P, 7, 9))[:, None]), bag, CLOTH, "chest", rough=.6, share=.9)
f.add(clay([box(at(-134, 156, 0), V(41, 11.5, 94) * S, None, .4)], voxel=.010, soft=3), V(.95, .93, .88), LEATHER, "chest", rough=.45, share=.8)
for y in (170, 334): f.add(tube([mid * V(1, 0, 1) + V(0, H(y), 0) + V(x * 41, 0, z * 94.5) * S for x, z in ((1, .88), (.78, 1), (-.78, 1), (-1, .88), (-1, 0), (-1, -.88), (-.78, -1), (.78, -1), (1, -.88), (1, 0))], 3.4 * S, n=8, m=70, closed=True), REDD, CLOTH, "chest", rough=.8)
f.add(clay([box(at(-78, 262, 0), V(17, 56, 62) * S, None, .5)], voxel=.013, soft=4), V(.17, .19, .28), CLOTH, "chest", rough=.85, share=.5)
C0 = at(-178, 252, 0); BACK = np.stack([V(0, 1, 0), V(-1, 0, 0), V(0, 0, 1)], 1)                                                                # a clock that has stopped, on the side he cannot see
f.add(turned(C0, [(0, 50 * S), (4 * S, 50 * S), (6 * S, 47 * S)], BACK, 56), V(.17, .19, .28), LEATHER, "chest", rough=.4); f.add(turned(C0, [(3 * S, 45.5 * S), (6.6 * S, 45.5 * S), (7 * S, 44 * S)], BACK, 48), V(.97, .95, .90), LEATHER, "chest", rough=.5)
hand = lambda ang, r0, r1, w: f.add(box(C0 + V(-8.4 * S, np.cos(ang) * (r0 + r1) / 2 * S, -np.sin(ang) * (r0 + r1) / 2 * S), V(1.2, (r1 - r0) / 2, w) * S, np.stack([V(1, 0, 0), V(0, np.cos(ang), -np.sin(ang)), V(0, np.sin(ang), np.cos(ang))], 1), .3), V(.12, .10, .14), LEATHER, "chest", rough=.5, fixed=True)
hand(0, -6, 34, 2.8); hand(np.radians(115), -5, 24, 3.4); [hand(np.radians(30 * i), 36 if i % 3 else 33, 41, 1.3 if i % 3 else 2.2) for i in range(12)]; f.add(ball(C0 + V(-9 * S, 0, 0), V(3, 5, 5) * S, n=16), RED, LEATHER, "chest", rough=.4)

# ---- straps
YEL = V(.96, .62, .08)
for z in (1, -1):
    down = [skin(z * t, y, 3.2 + 6 * smooth(320, 345, y)) for t, y in ((.98, 214), (.86, 236), (.66, 264), (.58, 292), (.66, 320), (.92, 344), (1.35, 352), (1.9, 346), (2.45, 336))]
    f.add(ribbon([at(-88, 210, 56 * z), at(-58, 199, 58 * z), at(-24, 196, 60 * z)] + [p for p, n in down], [V(-.4, 1, 0), V(-.2, 1, 0), V(.1, 1, .1 * z)] + [n for p, n in down], 10.5 * S, 3.4 * S, m=90), YEL, CLOTH, trunk, rough=.75, share=1.3)
    p, n = skin(z * .58, 288, 5); u = np.cross(V(0, 1, 0), n); u /= np.linalg.norm(u); f.add(box(p, V(4.5, 11, 15) * S, np.stack([n, np.cross(u, n) * 1.0, u], 1), .35), V(.17, .19, .28), LEATHER, "chest", rough=.4)

# ---- arms as long as his patience, claws as long as a delivery
CLAW = V(.96, .90, .76)
for q, z in (("r", 1), ("l", -1)):
    a, e, w = (J[n + "_" + q] for n in ("arm", "fore", "hand")); d = V(0, -1, .16 * z); d /= np.linalg.norm(d); u = V(.86, 0, .5 * z); u -= d * (u @ d); u /= np.linalg.norm(u); c = np.cross(d, u); c = c if c[2] * z < 0 else -c; h = w + d * 12 * S; long = (w - a) / np.linalg.norm(w - a)
    locks = [lock(a + (w - a) * k + s * r * S, long, s, g.uniform(28, 44) * S, g.uniform(9, 13) * S) for k, r in ((.30, 27), (.52, 26), (.74, 24), (.93, 22)) for x in np.arange(0, 6.2, .8) for s in [np.cos(x + k * 7) * V(1, 0, 0) + np.sin(x + k * 7) * np.cross(long, V(1, 0, 0))]]
    parts = [tube([a + V(0, .02, -.06 * z), a, (a + e) / 2 + V(0, .01, .012 * z), e, w, h], np.array([24, 29, 29, 27.5, 24.5, 20]) * S), ball(h, V(24, 23, 20) * S, np.stack([u, d, np.cross(u, d)], 1))]
    def arm(P, a=a, e=e, w=w, q=q): t1 = smooth(-.22, .22, (P - e) @ ((w - a) / np.linalg.norm(w - a)) / .28); t2 = smooth(-.045, .045, (P - w) @ V(0, -1, 0)); return {"arm_" + q: 1 - t1, "fore_" + q: t1 * (1 - t2), "hand_" + q: t1 * t2}
    f.add(clay(parts + locks, voxel=.009, soft=3, shape=furred), coat, FURRY, arm, rough=.85, share=1.2, shade=.55, moves=True)
    for o in (-15, 0, 15): f.add(tube([h + (d * 8 + u * o) * S, h + (d * 28 + u * o * 1.12 - c * 5) * S, h + (d * 45 + u * o * 1.08 - c * 1) * S, h + (d * 56 + u * o * .95 + c * 9) * S], np.array([7.6, 7.2, 5.6, 1.8]) * S, n=14, m=22), lambda P, N: CLAW * (1 - .16 * smooth(H(385), H(366), P[:, 1])[:, None]), LEATHER, "hand_" + q, rough=.3, moves=True)
    LEG = [row(384, -32, 24, 28), row(408, -38, 28, 32), row(438, -39, 28, 32), row(458, -39, 32, 33), row(470, -37, 33, 33), row(476, -32, 28, 29)]; P, T = tower(LEG, 2.4, m=40); P = P + V(0, 0, 44 * z * S)
    def leg(P, q=q): x = smooth(H(420), H(444), P[:, 1]); y = smooth(H(452), H(464), P[:, 1]); return {"leg_" + q: 1 - x, "shin_" + q: x * (1 - y), "foot_" + q: x * y}
    f.add(clay([(P, T)] + [lock(at(-4 + 33 * np.cos(x), y, 44 * z + 31 * np.sin(x)), V(0, -1, 0), V(np.cos(x), 0, np.sin(x)), g.uniform(26, 38) * S, g.uniform(9, 13) * S) for y in (396, 412, 428) for x in np.arange(.2, 6.2, .62)], voxel=.009, soft=3, shape=lambda P, N: np.maximum(furred(P, N), V(-9, 0, -9))), coat, FURRY, leg, rough=.85, shade=.6)
    for o in (-19, 0, 19): f.add(tube([at(20, 459, 44 * z + o), at(38, 461, 44 * z + o * 1.12), at(56, 473.8, 44 * z + o * 1.2)], np.array([7.4, 7.0, 2.0]) * S, n=14, m=16), CLAW, LEATHER, "foot_" + q, rough=.3)

if not BARE:
    # ---- the parcel, by its string. It ticks
    o = J["prop"] + V(0, -.150, 0); half = V(.150, .098, .115); R = rot((0, 1, 0), 8); CARD, TAPE = V(.80, .58, .32), V(.88, .20, .14)
    f.add(clay([box(o, half, R, .10)], voxel=.008, soft=2, shape=lambda P, N: P + N * (.004 * noise(P, 13, 2))[:, None]), lambda P, N: CARD * (1 + .05 * noise(P, 60, 4)[:, None]), CLOTH, "prop", rough=.85, moves=True)
    f.add(clay([box(o, half * V(1.03, 1.045, .20), R, .10)], voxel=.006, soft=1), V(.95, .90, .74), CLOTH, "prop", rough=.5, share=.6, moves=True); f.add(clay([box(o, half * V(.16, 1.055, 1.045), R, .10)], voxel=.006, soft=1), TAPE, CLOTH, "prop", rough=.5, share=.6, moves=True)
    f.add(box(o + R @ (half * V(.62, .30, 1.0)), V(.040, .028, .004), R, .3), V(.97, .96, .92), CLOTH, "prop", rough=.7, fixed=True, moves=True); [f.add(box(o + R @ (half * V(.62, .30, 1.0) + V(-x, y, .0045)), V(.028 - x, .0028, .001), R, .3), V(.16, .13, .18), CLOTH, "prop", fixed=True, moves=True) for y, x in ((.013, 0), (.002, .006), (-.010, .003))]
    top = o + V(0, half[1], 0); f.add(tube([top + R @ V(-.03, -.004, 0), top + V(-.022, .035, 0), top + V(0, .058, 0), top + V(.022, .035, 0), top + R @ V(.03, -.004, 0)], .0062, n=10, m=26), V(.86, .74, .52), CLOTH, "prop", rough=.9, moves=True)
    f.add(clay([ball(top + V(0, .004, 0), V(.016, .010, .014))] + [tube([top, top + V(.03 * k, .018, .024 * k), top + V(.052 * k, .004, .03 * k)], .0055, n=8, m=10) for k in (1, -1)], voxel=.004, soft=1), V(.86, .74, .52), CLOTH, "prop", rough=.9, moves=True)
print("built pelejo", f.build(os.path.join(ARGS[0], "pelejo.bin")), flush=True)
