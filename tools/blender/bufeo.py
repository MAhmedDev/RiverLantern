"""Señor Bufeo, who is certainly not a dolphin (Iquitos). Measured off review/reference/bufeo.   tools/build_models.sh sculpted bufeo
blender -b --factory-startup --python-exit-code 1 --python tools/blender/bufeo.py -- <folder> [bare]      bare: without the rose, to compare with the sheet"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from clay import *
from mathutils.bvhtree import BVHTree
from mathutils import Vector
ARGS = sys.argv[sys.argv.index("--") + 1:]; BARE = "bare" in ARGS
S = 1.82 / 426                                      # metres in one point of sheet.jpg, where he is 426 high and stands at 476
H = lambda y: (476 - y) * S
PINK, DEEP, LINEN, SHIRT, WINE, RED = V(.88, .33, .42), V(.66, .17, .28), V(.76, .71, .61), V(.90, .26, .45), V(.23, .07, .16), V(.86, .13, .13)
at = lambda x, y, z: V(x * S, H(y), z * S)          # forward from his middle, height on the sheet, to his right

J = dict(root=V(0, 0, 0), hips=at(-6, 352, 0), spine=at(-6, 318, 0), chest=at(-6, 268, 0), neck=at(-6, 214, 0), head=at(-4, 196, 0), cape1=at(-70, 230, 0), cape2=at(-80, 280, 0), cape3=at(-80, 330, 0), skirt_f=at(50, 350, 0), skirt_b=at(-60, 350, 0), hair=at(-2, 92, 0),
         jaw=at(8, 180, 0), tail1=at(-66, 356, 0), tail2=at(-134, 372, 0), float=V(0, 1.2, 0))
for q, z in (("r", 1), ("l", -1)): J.update({"arm_" + q: at(-8, 228, 70 * z), "fore_" + q: at(-9, 284, 109 * z), "hand_" + q: at(-4, 344, 141 * z), "leg_" + q: at(-5, 368, 40 * z), "shin_" + q: at(-4, 406, 41 * z), "foot_" + q: at(-6, 446, 42 * z)})
J["prop"] = at(2, 372, 146)
f = Figure(J, dict(jaw="head", tail1="hips", tail2="tail1"))
row = lambda y, b, fr, w: (H(y), b * S, fr * S, w * S)

# ---- a linen jacket over a belly full of fish
JACKET = [row(190, -40, 32, 48), row(206, -53, 40, 67), row(230, -63, 52, 79), row(264, -73, 66, 88), row(300, -79, 71, 92), row(336, -81, 73, 93), row(360, -79, 70, 91), row(378, -76, 66, 88), row(384, -70, 60, 82)]
B = spline(JACKET, 200)
def skin(t, y, off=0.0):
    """A point on the jacket: t round it from the front (towards his right), and which way is out there."""
    k = np.array([np.interp(H(y), B[::-1, 0], B[::-1, i]) for i in (1, 2, 3)]); c, s = np.cos(t), np.sin(t); q = 2 / 2.2; p = V((k[0] + k[1]) / 2 + (k[1] - k[0]) / 2 * np.sign(c) * abs(c) ** q, H(y), k[2] * np.sign(s) * abs(s) ** q)
    lean = np.interp(y, [190, 230, 290, 340, 384], [.9, .4, .1, 0, -.1]); n = V(c, lean, s); n /= np.linalg.norm(n); return p + n * off * S, n
def on_front(y, z, off=0.0):
    """The same, by its distance from the middle instead of the angle."""
    k = np.interp(H(y), B[::-1, 0], B[::-1, 3]) / S; r = np.clip(abs(z) / k, 0, .98); return skin(np.arcsin(r ** 1.1) * np.sign(z), y, off)
gap = lambda y: np.interp(y, [190, 206, 250, 300, 342], [30, 33, 25, 12, 0])          # half the width of what the jacket leaves open
def drape(P, N):
    y, z = 476 - P[:, 1] / S, P[:, 2] / S; open_ = (P[:, 0] > 0) * smooth(3, -2, np.abs(z) - gap(y)) * (y < 344); d = -.012 * open_
    back = np.clip(-N[:, 0], 0, 1); d = d - .007 * back * np.exp(-(z / 2.6) ** 2) * smooth(210, 225, y)                                         # the seam down the back
    d = d - .010 * (P[:, 0] > 0) * np.exp(-((z - 2 - np.maximum(y - 344, 0) * .12) / 2.4) ** 2) * (y > 342)                                    # where it is buttoned
    d = d + (.0055 * np.sin((y * .11 + np.abs(z) * .050 + 2.2 * noise(P, 4, 2)) * 2.0) * smooth(270, 330, y) * smooth(18, 50, np.abs(z)) + .004 * noise(P, 9, 5)) * (1 - open_); return P + N * d[:, None]
def linen(P, N): return LINEN * (1 - .10 * smooth(.2, -.8, N[:, 1])[:, None]) + V(.012, .012, .02) * noise(P, 5, 3)[:, None]
def jacket(P, N):
    y, z = 476 - P[:, 1] / S, P[:, 2] / S; c = linen(P, N); t = ((P[:, 0] > 0) * smooth(1.6, -.6, np.abs(z) - gap(y)) * (y < 343))[:, None]; return c * (1 - t) + SHIRT * t
def trunk(P): a = smooth(H(306), H(252), P[:, 1]); b = smooth(H(338), H(376), P[:, 1]); return {"chest": a, "hips": b * (1 - a), "spine": (1 - a) * (1 - b)}
COATED = clay([tower(JACKET, 2.2)], voxel=.0085, soft=3, shape=drape); f.add(COATED, jacket, CLOTH, trunk, rough=.85, share=1.7)
def plate(rows, thick=2.6, k=9):
    """A flap of cloth lying on the jacket: each row is a height and where it begins and ends, measured from the middle."""
    R = []
    for y, a, b in rows:
        u = np.linspace(0, 1, k); up = [on_front(y, a + (b - a) * x, thick * (.55 + .9 * np.sin(np.pi * min(x * .8 + .2, 1)))) for x in u]; R.append([p for p, n in up] + [on_front(y, a + (b - a) * x, -3)[0] for x in u[::-1]])
    return grid(R)
SHIRTFRONT = BVHTree.FromPolygons(COATED[0].tolist(), COATED[1].tolist())
for y, z in ((246, -9), (246, 9), (262, 0), (278, -9), (278, 9), (294, 0), (310, -4), (322, 3)):
    p, n = SHIRTFRONT.ray_cast(Vector(at(200, y, z)), Vector((-1, 0, 0)))[:2]; p, n = V(*p), V(*n); m = V(0, 1, 0) - n * n[1]; m /= np.linalg.norm(m); f.add(ball(p, V(4.8, 4.8, 1.2) * S, np.stack([np.cross(m, n), m, n], 1), n=14), V(.97, .74, .80), CLOTH, trunk, rough=.8, share=.35)          # dots, on the cloth itself
for z in (1, -1):
    yy = np.array([200, 212, 226, 240, 252, 258, 264, 280, 300, 320, 336, 343.]); wide = np.interp(yy, [200, 226, 252, 257, 262, 300, 343], [14, 25, 33, 34, 27, 19, 3])
    f.add(plate([(y, (gap(y) - 1) * z, (gap(y) + w) * z) for y, w in zip(yy, wide)], 3.4), linen, CLOTH, trunk, rough=.8, share=.9)                                               # lapels
    f.add(plate([(y, 40 * z, 74 * z) for y in (326, 329, 334, 339, 341)], 3.0), linen, CLOTH, trunk, rough=.85, share=.5)                                                        # pockets with nothing dry in them
HORN = V(.42, .22, .12)
for y in (350, 368):
    p, n = on_front(y, 8, 3); M = np.stack([np.cross(n, V(0, 0, 1)), n, V(0, 0, 1)], 1); f.add(turned(p, [(-2 * S, 5.6 * S), (1.4 * S, 6 * S), (2.6 * S, 4.6 * S), (1.6 * S, 3.4 * S)], M, 22), HORN, LEATHER, trunk, rough=.3)
p, n = on_front(258, 60, 1.5); f.add(plate([(y, 46, 74) for y in (259, 261, 265, 267)], 3.2), linen, CLOTH, "chest", rough=.8, share=.4)
f.add(clay([tube([p + V(-.012, -.02, (o - 2) * S), p + V(.006, 9 * S, (o + s) * S), p + V(.004, (17 + 3 * i) * S, (o + 2.2 * s) * S)], [5.5 * S, 5.5 * S, 1.6 * S], n=10, m=10) for i, (o, s) in enumerate(((-8, -1.5), (0, 0), (8, 2)))], voxel=.005, soft=1), SHIRT * 1.05, CLOTH, "chest", rough=.7, share=.6)

# ---- trousers, wet to the knee; two-tone shoes, never dry
for q, z in (("r", 1), ("l", -1)):
    LEG = [row(352, -38, 27, 36), row(380, -40, 30, 37), row(410, -40, 32, 37.5), row(434, -40, 33, 38), row(446, -38, 32, 36)]; P, T = tower(LEG, 2.4, m=40); P = P + V(0, 0, 43 * z * S)
    def leg(P, q=q): x = smooth(H(392), H(420), P[:, 1]); y = smooth(H(438), H(447), P[:, 1]); return {"leg_" + q: 1 - x, "shin_" + q: x * (1 - y), "foot_" + q: x * y}
    def cloth(P, N): c = linen(P, N); t = (.42 * smooth(H(398) + .02 * 1, H(412), P[:, 1] + .018 * noise(P, 14, 4)))[:, None]; return c * (1 - t) + V(.42, .44, .52) * t
    def crease(P, N, z=z): y = 476 - P[:, 1] / S; return P + N * (.010 * np.exp(-((P[:, 2] / S - 43 * z) / 3) ** 2) * np.abs(N[:, 0]) + .0055 * np.sin((y * .16 + .05 * P[:, 0] / S + 2 * noise(P, 5, 6)) * 2) * smooth(390, 425, y))[:, None]
    f.add(clay([(P, T)], voxel=.009, soft=3, shape=crease), cloth, CLOTH, leg, rough=.8, shade=.7)
    sole = lambda x: 24 + 6.5 * np.sin(np.clip((x + 38) / 112, 0, 1) * np.pi) ** .7
    SHOE = [(-48, 440, 471, 22), (-34, 428, 471, 32), (0, 424, 471, 36), (28, 428, 471, 37.5), (54, 437, 471, 36.5), (72, 446, 471, 30), (82, 456, 471, 17)]; P, T = snout([(x * S, H(b), H(a), w * S) for x, a, b, w in SHOE], 2.5); P = P + V(0, 0, 45 * z * S)
    BAND = [(x, a - 1.6, b, w + 1.6) for x, a, b, w in ((-4, 424, 471, 36), (0, 424, 471, 36), (14, 425.6, 471, 37), (24, 427.4, 471, 37.4), (28, 428, 471, 37.5))]; Q, U = snout([(x * S, H(b), H(a), w * S) for x, a, b, w in BAND], 2.5); lean_ = Q[:, 1] - H(450); Q = Q + V(0, 0, 45 * z * S) + np.outer(-lean_ * .45, V(1, 0, 0)); f.add(clay([(Q, U)], voxel=.006, soft=2), V(.80, .74, .62), LEATHER, "foot_" + q, rough=.3, share=.8)
    f.add(clay([(P, T)], voxel=.006, soft=3), V(.29, .13, .05), LEATHER, "foot_" + q, rough=.22, shade=.7)
    SOLE = [(-50, 467, 476, 22), (-36, 467, 476, 33), (24, 467, 476, 38.5), (56, 467, 476, 38), (76, 467, 476, 30), (86, 468, 475.6, 15)]; P, T = snout([(x * S, H(b), H(a), w * S) for x, a, b, w in SOLE], 5); f.add((P + V(0, 0, 45 * z * S), T), V(.93, .88, .76), LEATHER, "foot_" + q, rough=.6, share=.6)

# ---- a head that has never been under water, he says
SKULL = [row(74, -22, 18, 32), row(86, -46, 38, 56), row(108, -60, 54, 68), row(140, -65, 62, 73), row(170, -62, 64, 71), row(194, -50, 48, 56), row(211, -24, 20, 30)]
BEAK = [(20, 132, 186, 52), (52, 137, 184, 43), (80, 140, 182, 37), (112, 143, 181, 32), (148, 146, 179, 29), (176, 149, 177, 25), (190, 156, 173, 14)]
JAW = [(10, 178, 208, 45), (50, 179, 207, 39), (84, 179.5, 203, 31), (118, 179, 202, 29), (150, 177.5, 197, 25), (174, 176.5, 192, 18.5), (183, 178, 187, 9)]
def wet(P, N):
    under = smooth(.2, -.8, N[:, 1])[:, None]; top = smooth(H(150), H(110), P[:, 1])[:, None]; c = PINK * (1 - .10 * top) + V(.05, .02, .03) * noise(P, 4.5, 7)[:, None]; c = c + V(.06, .10, .10) * under
    grey = (.20 * smooth(.35, .8, noise(P, 9, 2)) * smooth(H(170), H(120), P[:, 1]))[:, None]; return c * (1 - grey) + V(.66, .48, .56) * grey                                         # old river dolphins have freckles. He has freckles
def skull(P, N):
    x, y, z = P[:, 0] / S, 476 - P[:, 1] / S, P[:, 2] / S; brow = np.exp(-((y - 116) / 9) ** 2) * np.exp(-((np.abs(z) - 44) / 17) ** 2) * (x > 10); return P + N * (.010 * brow + .0025 * noise(P, 7, 2) - .010 * np.exp(-((y - 180.5 + (x - 30) * .03 + 24 * (np.clip(50 - x, 0, 40) / 34) ** 1.7) / 2.3) ** 2) * smooth(14, 20, x))[:, None]
f.add(clay([tower(SKULL, 2.15), snout([(x * S, H(b), H(a), w * S) for x, a, b, w in BEAK], 2.2), ball(at(40, 128, 0), V(34, 27, 44) * S)], voxel=.0085, soft=7, shape=skull), wet, SKIN, "head", rough=.26, share=1.7)
def lip(P, N): c = wet(P, N) + V(.03, .06, .06); t = (smooth(.6, .9, N[:, 1]) * (P[:, 0] > 30 * S))[:, None]; return c * (1 - t) + V(.55, .16, .24) * t
f.add(clay([snout([(x * S, H(b), H(a), w * S) for x, a, b, w in JAW], 2.3)], voxel=.008, soft=4), lip, SKIN, "jaw", rough=.28, share=1.1)
for z in (1, -1):
    for x in np.arange(70, 162, 13.0):
        w = np.interp(x, [80, 112, 148, 174], [37, 32, 29, 25]) - 5; f.add(turned(at(x, 177, w * z), [(0, 2.6 * S), (4 * S, 2 * S), (7.6 * S, .4 * S)], rot((1, 0, 0), 180), 10), V(.98, .96, .90), LEATHER, "head", rough=.25, share=.5)
    c = at(37, 133, 50 * z); f.eye(c, 17.5 * S, V(1, -.02, .62 * z), (.16, .40, .72), wide=1.25)
    n = rot((0, 1, 0), -32 * z) @ rot((0, 0, 1), 6) @ rot((1, 0, 0), 9 * z) @ V(0, 1, 0)
    for up, a1, r in ((1, 74, 19.8), (-1, 50, 19.2)):
        m = n * up; u = np.cross(m, V(0, 0, 1)); u /= np.linalg.norm(u); M = np.stack([u, m, np.cross(u, m)], 1); t = np.radians(np.linspace(4, a1, 16)); f.add(turned(c, [(np.cos(a) * r * S, np.sin(a) * r * S) for a in t] + [(np.cos(t[-1]) * r * S - .8 * S, (np.sin(t[-1]) * r - 2.6) * S)], M, 36), PINK * .90, SKIN, "head", rough=.3)
    f.add(tube([at(56, 112, 26 * z), at(57, 107, 42 * z), at(44, 109, 60 * z)], [2.6 * S, 4.2 * S, 1.6 * S], n=12, m=20), WINE, HAIR, "head", rough=.6, share=.7)
    # the moustache he is proudest of
    f.add(clay([tube([at(176, 148, 1 * z), at(170, 151, 13 * z), at(152, 155, 27 * z), at(132, 157, 36 * z), at(114, 152, 43 * z), at(104, 141, 49 * z), at(106, 131, 50 * z)], np.array([6.5, 10.5, 11, 9, 6.4, 4, 2.4]) * S, n=18, m=48)], voxel=.0048, soft=3, shape=lambda P, N: P + N * (0 * P[:, 0])[:, None]), WINE * .8, HAIR, "head", rough=.6, share=1.6)

# ---- the hat. It stays on
STRAW = V(.80, .64, .37); o = at(-2, 92, 0); LEAN = rot((1, 0, 0), 2.5) @ rot((0, 0, 1), -2); sq = (.96, 1.04)
def dent(P, N):
    q = (P - o) @ LEAN / S; top = smooth(34, 60, q[:, 1]); P = P - V(0, 1, 0) * ((17 * np.exp(-(q[:, 2] / 13) ** 2) * top) * S)[:, None]; pinch = np.exp(-((q[:, 0] - 44) / 22) ** 2 - ((np.abs(q[:, 2]) - 34) / 15) ** 2) * smooth(16, 44, q[:, 1]); return P - N * (.030 * pinch + .003 * np.abs(noise(P, 6, 8)))[:, None]
def straw(P, N): q = (P - o) @ LEAN / S; r = np.hypot(q[:, 0], q[:, 2]); rings = np.sin(np.where(np.abs(N[:, 1]) > .6, r, q[:, 1]) * 1.15); return STRAW * (1 + .07 * rings[:, None]) + V(.02, .02, .03) * noise(P, 12, 3)[:, None]
f.add(clay([turned(o, [(-14 * S, 68 * S), (6 * S, 71 * S), (30 * S, 69 * S), (50 * S, 63 * S), (62 * S, 49 * S), (67 * S, 22 * S)], LEAN, 64, sq)], voxel=.0085, soft=4, shape=dent), straw, CLOTH, "hair", rough=.8, share=1.3)
a = np.arange(80) * 2 * np.pi / 80; rim = lambda r, up: np.array([o + LEAN @ V(r * np.cos(t) * .96 * S, (up + 14 * ((r - 60) / 56) ** 2 * (.55 + .45 * np.sin(t) ** 2) - 9 * max((r - 60) / 56, 0) * max(np.cos(t), 0) ** 2) * S, r * np.sin(t) * 1.02 * S) for t in a])
f.add(grid([rim(r, h) for r, h in ((62, -1), (76, -3), (90, -3.4), (104, -2.6), (112, -1), (116, -5), (112, -9.6), (100, -11), (84, -11), (70, -11), (62, -10))], closed=True), straw, CLOTH, "hair", rough=.8, share=1.2)
f.add(turned(o, [(-5 * S, 71 * S), (-3 * S, 74 * S), (18 * S, 74.4 * S), (21 * S, 71.6 * S)], LEAN, 64, sq), WINE, CLOTH, "hair", rough=.6); f.add(clay([ball(o + LEAN @ V(-12, 7, 77) * S, V(9, 6, 3) * S), ball(o + LEAN @ V(8, 7, 78) * S, V(9, 6, 3) * S), ball(o + LEAN @ V(-2, 7, 79) * S, V(3.4, 7, 3.4) * S)], voxel=.005, soft=1), WINE * 1.1, CLOTH, "hair", rough=.6, share=.6)

# ---- a red neckerchief
t = np.linspace(0, 2 * np.pi, 24, endpoint=False); f.add(clay([tube([at(-4 + 54 * np.cos(x), 211 + 11 * np.cos(x), 61 * np.sin(x)) for x in t], (11 + 1.6 * np.sin(t * 5)) * S, n=18, m=90, closed=True)], voxel=.008, soft=2, shape=lambda P, N: P + N * (.005 * np.sin(np.arctan2(P[:, 2], P[:, 0]) * 9 + P[:, 1] / S * .5 + 2 * noise(P, 8)))[:, None]), RED, CLOTH, "chest", rough=.75, share=1.1)
kn = at(58, 226, 0); f.add(clay([ball(kn, V(10, 11, 12) * S)], voxel=.006, soft=2), RED * .86, CLOTH, "chest", rough=.75, share=.6)
for z in (1, -1): f.add(clay([tube([kn + V(-2, -4, 4 * z) * S, kn + V(6, -18, 17 * z) * S, kn + V(5, -34, 26 * z) * S], [6 * S, 10 * S, 11 * S], n=14, m=16)], voxel=.006, soft=2, shape=lambda P, N, z=z: kn + (P - kn) * V(.62, 1, 1) + V(1, 0, 0) * (.006 * np.sin(P[:, 2] / S * .55))[:, None]), RED, CLOTH, "chest", rough=.75, share=.7)

# ---- what he would rather you did not mention
def tail(P, N): c = wet(P, N); t = (.55 * smooth(-170 * S, -190 * S, P[:, 0]))[:, None]; return c * (1 - t) + DEEP * t
def swim(P): t = smooth(-110 * S, -146 * S, P[:, 0]); return {"tail1": 1 - t, "tail2": t}
root, up = at(-156, 356, 0), V(-.62, .785, 0); nn = V(up[1], -up[0], 0); fl = []
for s in np.linspace(-1, 1, 41): b = abs(s); mid = root + up * (16 + 32 * b ** 1.5 - 9 * np.exp(-(s / .12) ** 2)) * S + V(0, 0, 148 * s * S); half, th = (29 * (1 - b ** 2.2) ** .75 + 2) * S, (9.4 * (1 - b ** 1.6) + 2.2) * S; r = np.arange(20) * 2 * np.pi / 20; fl.append(mid + np.cos(r)[:, None] * up * half + np.sin(r)[:, None] * nn * th)
f.add(clay([tube([at(-40, 340, 0), at(-74, 360, 0), at(-108, 376, 0), at(-136, 374, 0), at(-158, 354, 0), at(-168, 338, 0)], np.array([29, 27, 20, 14, 11, 8]) * S, n=24, m=50), grid(fl)], voxel=.0085, soft=4), tail, SKIN, swim, rough=.26, share=1.3)

# ---- sleeves and gentle hands
for q, z in (("r", 1), ("l", -1)):
    a_, e, w = (J[n + "_" + q] for n in ("arm", "fore", "hand")); d = V(.02, -1, .16 * z); d /= np.linalg.norm(d); u = V(1, 0, 0); u -= d * (u @ d); u /= np.linalg.norm(u); c = np.cross(d, u); c = c if c[2] * z < 0 else -c; h = w + d * 23 * S; R = lambda r: np.array(r) * S
    def arm(P, a_=a_, e=e, w=w, q=q): t1 = smooth(-.20, .20, (P - e) @ ((w - a_) / np.linalg.norm(w - a_)) / .28); t2 = smooth(-.02, .035, (P - w) @ d); return {"arm_" + q: 1 - t1, "fore_" + q: t1 * (1 - t2), "hand_" + q: t1 * t2}
    def rumple(P, N, a_=a_, w=w): l = (P - a_) @ ((w - a_) / np.linalg.norm(w - a_)) / np.linalg.norm(w - a_); return P + N * ((.007 * np.sin(l * 34 + 2.4 * noise(P, 8, 4)) * np.exp(-((l - .5) / .22) ** 2) + .003 * noise(P, 10, 2)))[:, None]
    f.add(clay([tube([a_ + V(0, .035, -.055 * z), a_, (a_ + e) / 2 + V(0, .012, .014 * z), e, w - d * 6 * S], R([24, 29, 28, 25.5, 24]), n=28)], voxel=.0085, soft=4, shape=rumple), linen, CLOTH, arm, rough=.85, share=1.2, shade=.55, moves=True)
    M = np.stack([u, -d, np.cross(u, -d)], 1); f.add(turned(w - d * 1 * S, [(-7 * S, 17 * S), (-6.4 * S, 22 * S), (6 * S, 22.6 * S), (7.4 * S, 20 * S)], M, 32), V(.86, .84, .80), CLOTH, "fore_" + q, rough=.7, moves=True)
    f.add(ball(w + (V(0, 0, 1) * z * 22.6 - d * 0) * S, V(3.4, 3.4, 3.4) * S, n=14), V(1.0, .74, .18), METAL, "fore_" + q, rough=.3, metal=.7, moves=True)
    hand = [ball(h + (c * 1) * S, R((29, 26, 20)), np.stack([u, d, c], 1)), tube([w - d * 2 * S, h], R([19, 22]))]
    for i, o_ in enumerate((-20, -6.8, 6.8, 20)): L = (26, 31, 31, 25)[i]; hand.append(tube([h + (d * 10 + u * o_ * .92) * S, h + (d * (10 + L * .55) + u * o_ * 1.06 - c * 1.5) * S, h + (d * (10 + L * .92) + u * o_ * 1.04 + c * 5) * S, h + (d * (8 + L * .98) + u * o_ + c * 13) * S], R([9.6, 9.4, 8.8, 7.6]), n=14, m=20))
    hand.append(tube([h + (u * 21 - d * 9 + c * 5) * S, h + (u * 34 + d * 5 + c * 13) * S, h + (u * 31 + d * 22 + c * 20) * S], R([10.6, 10, 8.4]), n=14, m=18)); f.add(clay(hand, voxel=.0052, soft=3), lambda P, N: PINK * .97 + V(.04, .02, .03) * noise(P, 9, 1)[:, None], SKIN, "hand_" + q, rough=.32, share=1.4, shade=.6, moves=True)

if not BARE:
    # ---- a rose for somebody
    p = J["prop"]; top = p + V(.03, .47, 0); GREEN = V(.16, .48, .20); f.add(tube([p + V(-.01, -.20, 0), p, p + V(.02, .24, .01), top], [.0085, .0095, .009, .011], n=10, m=24), GREEN, LEATHER, "prop", rough=.55, moves=True)
    for y, s_ in ((.16, 1), (.27, -1)):
        o_ = p + V(.014, y, 0); g = V(.25, .55, .80 * s_); g /= np.linalg.norm(g); f.add(clay([tube([o_, o_ + g * .045, o_ + g * .10, o_ + g * .15], [.006, .034, .030, .003], n=16, m=20)], voxel=.004, soft=1, shape=lambda P, N, o_=o_, g=g: o_ + (P - o_) - np.outer((P - o_) @ np.cross(g, V(1, 0, 0)), np.cross(g, V(1, 0, 0))) * .8), GREEN * 1.1, LEATHER, "prop", rough=.5, share=.6, moves=True)
    for j, (r, n_, tilt, col) in enumerate(((.034, 3, 10, (.74, .05, .12)), (.054, 4, 24, (.80, .07, .15)), (.074, 5, 40, (.87, .10, .19)), (.090, 5, 58, (.93, .15, .25)))):
        for i in range(n_):
            b = i * 2 * np.pi / n_ + j * .7; out = V(np.cos(b), 0, np.sin(b)); up_ = V(0, 1, 0) * np.cos(np.radians(tilt)) + out * np.sin(np.radians(tilt)); side = np.cross(up_, out); side /= np.linalg.norm(side); nn_ = np.cross(side, up_); c_ = top + V(0, .012, 0) + out * r * .42 + up_ * (.050 - .004 * j); f.add(ball(c_, V(r * .92, .050 + .006 * j, .011), np.stack([side, up_, nn_], 1), n=20), V(*col), CLOTH, "prop", rough=.55, share=.8, moves=True)
    f.add(turned(top, [(-.022, .006), (-.008, .030), (.016, .040), (.024, .030)], None, 18), GREEN, LEATHER, "prop", rough=.55, share=.5, moves=True)
print("built bufeo", f.build(os.path.join(ARGS[0], "bufeo.bin")), flush=True)
