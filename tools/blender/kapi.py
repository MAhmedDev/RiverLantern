"""Monsieur Kapi, the okapi who does not exist (Kinshasa). Measured off review/reference/kapi.   tools/build_models.sh sculpted kapi
blender -b --factory-startup --python-exit-code 1 --python tools/blender/kapi.py -- <folder> [bare]      bare: without the newspaper, to compare with the sheet"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from clay import *
from mathutils import Vector
from mathutils.bvhtree import BVHTree
ARGS = sys.argv[sys.argv.index("--") + 1:]; BARE = "bare" in ARGS
S = 1.90 / 440                                      # metres in one point of sheet.jpg, where he is 440 high and stands at 476
H = lambda y: (476 - y) * S
FUR, DARK, CREAM, CLOTH_, BELT, HOOF, WHITE = V(.27, .125, .075), V(.12, .055, .042), V(.78, .62, .47), V(.62, .43, .22), V(.36, .19, .08), V(.045, .028, .042), V(.84, .79, .70)
at = lambda x, y, z: V(x * S, H(y), z * S)          # forward from his middle, height on the sheet, to his right

J = dict(root=V(0, 0, 0), hips=at(-8, 352, 0), spine=at(-8, 324, 0), chest=at(-8, 276, 0), neck=at(-10, 220, 0), head=at(2, 168, 0), cape1=at(-70, 236, 0), cape2=at(-80, 280, 0), cape3=at(-80, 330, 0), skirt_f=at(50, 350, 0), skirt_b=at(-66, 346, 0), hair=at(0, 60, 0),
         jaw=at(30, 160, 0), tail1=at(-70, 334, 0), tail2=at(-87, 378, 0), float=V(0, 1.2, 0))
for q, z in (("r", 1), ("l", -1)): J.update({"arm_" + q: at(-10, 236, 60 * z), "fore_" + q: at(-14, 288, 104 * z), "hand_" + q: at(-7, 346, 134 * z), "leg_" + q: at(-6, 372, 40 * z), "shin_" + q: at(-5, 408, 41 * z), "foot_" + q: at(-8, 440, 43 * z)})
J["prop"] = at(2, 380, 138)
WORN = dict(wear_chest="chest", wear_spine="spine", wear_hips="hips", wear_arm_r="arm_r", wear_fore_r="fore_r", wear_arm_l="arm_l", wear_fore_l="fore_l"); J.update({k: J[v] for k, v in WORN.items()})          # the coat has bones of its own: the game makes them tiny when it comes off
f = Figure(J, dict(jaw="head", tail1="hips", tail2="tail1", **WORN))
row = lambda y, b, fr, w: (H(y), b * S, fr * S, w * S)

# ---- a trench coat, one size too big, so that nothing shows
COATR = [row(202, -36, 20, 36), row(214, -52, 34, 56), row(238, -62, 47, 70), row(270, -69, 59, 80), row(300, -72, 63, 85), row(322, -71, 64, 87), row(344, -74, 66, 93), row(370, -80, 70, 100), row(390, -84, 73, 106), row(399, -82, 71, 104), row(402, -72, 62, 94)]
B = spline(COATR, 220)
def skin(t, y, off=0.0):
    """A point on the coat: t round it from the front (towards his right), and which way is out there."""
    k = np.array([np.interp(H(y), B[::-1, 0], B[::-1, i]) for i in (1, 2, 3)]); c, s = np.cos(t), np.sin(t); q = 2 / 2.2; p = V((k[0] + k[1]) / 2 + (k[1] - k[0]) / 2 * np.sign(c) * abs(c) ** q, H(y), k[2] * np.sign(s) * abs(s) ** q)
    lean = np.interp(y, [202, 238, 300, 340, 400], [.9, .4, .06, -.12, -.2]); n = V(c, lean, s); n /= np.linalg.norm(n); return p + n * off * S, n
def on_front(y, z, off=0.0):
    k = np.interp(H(y), B[::-1, 0], B[::-1, 3]) / S; return skin(np.arcsin(np.clip(abs(z) / k, 0, .98) ** 1.1) * np.sign(z), y, off)
def drape(P, N):
    y, z = 476 - P[:, 1] / S, P[:, 2] / S; fr = P[:, 0] > 0; d = -.011 * fr * np.exp(-((z + 2) / 2.2) ** 2) * (y > 262) + .006 * fr * smooth(-6, 0, z) * smooth(26, 16, z) * (y > 262)       # buttoned over to one side
    d = d - .014 * ~fr * np.exp(-(z / 2.6) ** 2) * smooth(338, 352, y); a = np.arctan2(P[:, 2], P[:, 0])                                                               # the slit at the back
    d = d + .011 * np.sin(a * 7 + 1.3 * noise(P, 3, 2)) * smooth(330, 392, y) + .006 * np.sin(a * 13 + 2 * noise(P, 5, 7)) * np.exp(-((y - 325) / 20) ** 2) + .0045 * noise(P, 8, 5); return P + N * d[:, None]
def gabardine(P, N): return CLOTH_ * (1 - .16 * smooth(.2, -.8, N[:, 1])[:, None]) + V(.022, .018, .012) * noise(P, 5, 3)[:, None]
def neckline(P, N):
    y, z = 476 - P[:, 1] / S, np.abs(P[:, 2]) / S; t = ((P[:, 0] > 0) * smooth(2, -2, z - np.interp(y, [204, 262], [26, 1])) * (y < 262))[:, None]; return gabardine(P, N) * (1 - t) + FUR * t
def trunk(P): a = smooth(H(306), H(252), P[:, 1]); b = smooth(H(336), H(372), P[:, 1]); return {"wear_chest": a, "wear_hips": b * (1 - a), "wear_spine": (1 - a) * (1 - b)}
f.add(clay([tower(COATR, 2.2)], voxel=.0085, soft=3, shape=drape), neckline, CLOTH, trunk, rough=.85, worn=True, share=1.6)
# the collar: up. It begins in the front, goes all the way round the back, and hides half a face if he turns his head
def collar():
    R = []
    for a in np.linspace(.10, 2 * np.pi - .10, 72):
        d = min(a, 2 * np.pi - a); h = smooth(.10, .95, d) * (1 - .16 * smooth(1.2, 2.4, d)); yb = 238 + 30 * np.exp(-(d / .55) ** 2) - 6 * smooth(1.6, 3.1, d); p, n = skin(a, yb, 1.0); flare = 17 * smooth(2.4, .8, d) + 2; w = n * V(1, 0, 1); w /= np.linalg.norm(w); up = V(0, 1, 0)
        top = p + (up * (66 * h + 3) + w * flare * h - V(1, 0, 0) * 3 * h) * S; mid = p + (up * 35 * h + w * (flare * .25 - 3) * h) * S; th = 4.2 * S; R.append(np.array([p - w * th * .4, mid - w * th, top - w * th * .9, top + up * th * .7, top + w * th * .9, mid + w * th, p + w * th]))
    return grid(R)
f.add(clay([collar()], voxel=.007, soft=4, shape=lambda P, N: P + N * (.0025 * noise(P, 9, 4))[:, None]), lambda P, N: gabardine(P, N) * 1.10, CLOTH, "wear_chest", rough=.8, worn=True, share=1.5)
def flap():
    R = []
    for t in np.linspace(1.75, 2 * np.pi - 1.75, 40):
        e = 1 - abs((t - np.pi) / (np.pi - 1.75)); y1 = 290 + 9 * np.sin(np.clip(e, 0, 1) * np.pi / 2); up = [skin(t, y, o)[0] for y, o in ((236, 1.0), (252, 4.2), (270, 5.4), (y1 - 4, 6.4), (y1, 5.2), (y1 - 2, 1.5))]; R.append(up)
    return grid(R)
f.add(clay([flap()], voxel=.007, soft=2), lambda P, N: gabardine(P, N) * 1.05, CLOTH, "wear_chest", rough=.85, worn=True, share=.8)
# belt, buckle and buttons
def belt(P): b = smooth(H(330), H(344), P[:, 1]); return {"wear_spine": 1 - b * .5, "wear_hips": b * .5}
f.add(grid([np.array([skin(t, 326 + 2.4 * np.cos(t), 0)[0] + skin(t, 326)[1] * o * S + V(0, h, 0) * S for t in np.arange(90) * 2 * np.pi / 90]) for o, h in ((0, 10), (4.6, 10.5), (6.4, 8.5), (6.6, 0), (6.4, -8.5), (4.6, -10.5), (0, -10))]), BELT, LEATHER, belt, rough=.45, worn=True, share=.9)
p, n = on_front(328, 0, 11.5); M = np.stack([n, V(0, 1, 0), np.cross(n, V(0, 1, 0))], 1); 
for a, b, h, w in ((14, 0, 3.4, 20), (-14, 0, 3.4, 20), (0, 17, 17, 3.4), (0, -17, 17, 3.4)): f.add(box(p + M @ V(0, a, b) * S, V(3.2, h, w) * S, M), V(.95, .66, .20), METAL, belt, rough=.25, worn=True, metal=.8, share=.3)
f.add(box(p + M @ V(.5, 0, 6) * S, V(2, 2.2, 12) * S, M), V(.95, .66, .20), METAL, belt, rough=.25, worn=True, metal=.8, share=.4)
for y, z in ((292, 28), (292, -28), (368, 30), (368, -30)): p, n = on_front(y, z, 1.4); M = np.stack([np.cross(n, V(0, 0, 1)), n, V(0, 0, 1)], 1); f.add(turned(p, [(-2 * S, 6.4 * S), (1.6 * S, 6.8 * S), (2.8 * S, 5.4 * S), (1.6 * S, 4 * S)], M, 20), V(.20, .09, .045), LEATHER, trunk, rough=.3, worn=True, share=.7)

# ---- what is under it: the proof
STRIPE = lambda P, N: WHITE + V(.05, .04, .035) * noise(P * V(1, .3, 1), 38, 2)[:, None]
def wool(P, N, k=1.0): s = noise(P * V(1, .3, 1), 38, 2)[:, None]; return FUR * k * (1 - .28 * smooth(.2, -.7, N[:, 1])[:, None]) + V(.045, .022, .015) * s
fluff = lambda P, N: P + N * (.0028 * noise(P * V(1, .3, 1), 34, 3) + .002 * noise(P, 9, 1))[:, None]
BODY = [row(208, -30, 16, 26), row(224, -44, 28, 46), row(250, -54, 38, 57), row(284, -58, 46, 62), row(318, -60, 51, 65), row(346, -63, 50, 68), row(370, -58, 42, 64), row(386, -40, 26, 44), row(392, -18, 8, 20)]; BB = spline(BODY, 160)
def hide(t, y, off=0.0):
    k = np.array([np.interp(H(y), BB[::-1, 0], BB[::-1, i]) for i in (1, 2, 3)]); c, s = np.cos(t), np.sin(t); q = 2 / 2.2; n = V(c, 0, s); return V((k[0] + k[1]) / 2 + (k[1] - k[0]) / 2 * np.sign(c) * abs(c) ** q, H(y), k[2] * np.sign(s) * abs(s) ** q) + n * off * S
def under(P): a = smooth(H(306), H(252), P[:, 1]); b = smooth(H(336), H(372), P[:, 1]); return {"chest": a, "hips": b * (1 - a), "spine": (1 - a) * (1 - b)}
f.add(clay([tower(BODY, 2.2)], voxel=.010, soft=3, shape=fluff), wool, COAT, under, rough=.85, share=1.1, under=True)
for i, (y, t0, h) in enumerate(((300, 1.75, 3.6), (316, 1.35, 4.6), (332, 1.05, 5.2), (348, .85, 5.4), (364, .72, 5.2))):          # round the back and the flanks, thin at both ends
    R = []
    for t in np.linspace(t0, 2 * np.pi - t0, 56): e = float(np.clip((min(t, 2 * np.pi - t) - t0) / .55, 0, 1)); w = h * (.12 + .88 * e ** .6); m = y + 3.2 * np.sin(t * 5 + i * 2) + 7 * (1 - e); R.append([hide(t, m + a, o) for a, o in ((-w - 1.2, -2.5), (-w, 2.8), (0, 3.4), (w, 2.8), (w + 1.2, -2.5))])
    f.add(grid(R), STRIPE, COAT, under, rough=.85, share=.7, under=True)

# ---- a neck with nothing to hide; a head with everything to hide
f.add(clay([tube([at(-14, 262, 0), at(-8, 224, 0), at(4, 184, 0), at(12, 146, 0)], np.array([36, 35, 31, 32]) * S, n=36)], voxel=.010, soft=3, shape=fluff), wool, COAT, lambda P: {"head": smooth(H(205), H(165), P[:, 1]), "neck": 1 - smooth(H(205), H(165), P[:, 1])}, rough=.85, share=.7, shade=.6)
SKULL = [row(40, 10, 26, 14), row(47, -10, 48, 31), row(64, -25, 70, 46), row(96, -32, 80, 55), row(128, -32, 78, 50), row(150, -28, 72, 44), row(172, -14, 46, 34), row(181, 4, 24, 16)]
MUZ = [(28, 100, 184, 44), (60, 106, 189, 42), (92, 115, 195, 40.5), (122, 125, 197, 40), (144, 136, 194, 36), (156, 146, 185, 27), (162, 156, 174, 13)]
def face(P, N):
    x, y = P[:, 0] / S, 476 - P[:, 1] / S; t = smooth(-4, 4, x - 50 - np.maximum(0, 136 - y) * 1.5 + 3 * noise(P, 18, 3))[:, None]; c = CREAM * (1 - .16 * smooth(.2, -.8, N[:, 1])[:, None]) + V(.05, .04, .035) * noise(P * V(.4, 1, 1), 34, 2)[:, None]; return wool(P, N) * (1 - t) + c * t
line = lambda x: 184 - (152 - np.minimum(x, 152)) * .17 - 13 * np.clip((84 - x) / 34, 0, 1) ** 1.6                                             # his mouth from the side: it goes up at the end, he knows something
def head(P, N): P = fluff(P, N); x, y = P[:, 0] / S, 476 - P[:, 1] / S; return P - N * (.008 * np.exp(-((y - line(x)) / 3.0) ** 2) * smooth(52, 62, x))[:, None]
HEAD = clay([tower(SKULL, 2.15), snout([(x * S, H(b), H(a), w * S) for x, a, b, w in MUZ], 2.3)], voxel=.0085, soft=8, shape=head); f.add(HEAD, face, COAT, "head", rough=.8, share=1.7)
tree = BVHTree.FromPolygons(HEAD[0].tolist(), HEAD[1].tolist()); hit = lambda o, d: V(*(tree.ray_cast(Vector(o), Vector(d))[0] or o))
side = [hit(at(x, line(x), 200 * z), (0, 0, -z)) for z, xs in ((1, np.linspace(56, 140, 13)), (-1, np.linspace(140, 56, 13))) for x in xs]; front = [hit(at(260, 184, z), (-1, 0, 0)) for z in (22, 11, 0, -11, -22)]
f.add(tube(side[:13] + front + side[13:], np.concatenate([[.9], np.full(29, 2.1), [.9]]) * S, n=8, m=80), V(.10, .035, .04), LEATHER, "head", rough=.6, share=.7, shade=.3)
f.add(clay([ball(at(146, 148, 0), V(20, 19, 28) * S), ball(at(152, 158, 0), V(14, 14, 15) * S)], voxel=.007, soft=5), V(.14, .055, .062), LEATHER, "head", rough=.22, share=.9)
for z in (1, -1): f.add(ball(at(164, 146, 13 * z), V(3.4, 3.6, 5.4) * S, rot((0, 1, 0), -34 * z) @ rot((1, 0, 0), 22 * z), n=14), V(.02, .008, .012), LEATHER, "head", rough=.6, share=.4)
# sunglasses, for a face that nobody could describe afterwards
GLASS = V(.018, .022, .045)
for z in (1, -1):
    d = V(1, .02, .42 * z); d /= np.linalg.norm(d); w = np.cross(V(0, 1, 0), d); w /= np.linalg.norm(w); M = np.stack([d, np.cross(d, w), w], 1); c = at(72, 108, 35 * z)
    lens = lambda r, th: grid([np.array([c + M @ V(x * th, (r * 21 * np.sign(np.sin(a)) * abs(np.sin(a)) ** .8 - 3 * (np.cos(a) * z) * (np.sin(a) > 0)), r * 27 * np.sign(np.cos(a)) * abs(np.cos(a)) ** .8) * S for a in np.arange(40) * 2 * np.pi / 40]) for x, r in ((-1, .90), (-.4, 1), (.35, 1), (.85, .86), (1.15, .52), (1.25, .16))])
    f.add(lens(1.0, 8.0), GLASS, LEATHER, "head", rough=.05, share=.9)
    s_ = [c + M @ V(10.4 - .3 * abs(k) ** 2 * 6, 9 - 15 * (k + .5), (-9 + 11 * (k + .5)) * 1.0) * S for k in (-.5, -.2, .1, .4)]; f.add(tube(s_, np.array([.8, 2.0, 2.0, .8]) * S, n=8, m=14), V(.50, .66, .92), LEATHER, "head", rough=.3, glow=.15, share=.4)
    f.add(tube([c + M @ V(0, 6, 25 * z) * S, at(48, 99, 58 * z), at(16, 95, 58.5 * z), at(-16, 93, 55 * z)], np.array([4, 3.6, 3, 2.4]) * S, n=10, m=24), GLASS, LEATHER, "head", rough=.15, share=.5)
f.add(tube([at(84, 101, 13), at(90, 98, 0), at(84, 101, -13)], np.array([4, 3.6, 4]) * S, n=10, m=16), GLASS, LEATHER, "head", rough=.15, share=.4)
# two horns, politely short, and ears that hear everything
for z in (1, -1):
    f.add(clay([tube([at(6, 62, 19 * z), at(4, 40, 22 * z), at(1, 24, 25 * z)], np.array([11, 9, 8.4]) * S, n=16)], voxel=.007, soft=3), lambda P, N: wool(P, N, .9), COAT, "head", rough=.85, share=.5); f.add(ball(at(0, 19, 26 * z), V(11.5, 11.5, 11.5) * S, n=22), V(.82, .68, .46), LEATHER, "head", rough=.5, share=.6)
    E = spline([at(4, 78, 40 * z), at(-14, 66, 66 * z), at(-32, 54, 94 * z), at(-48, 42, 120 * z), at(-60, 32, 140 * z)], 40); u = np.linspace(0, 1, 40); half = np.interp(u, [0, .2, .45, .7, .9, 1], [14, 24, 30, 26, 15, 4]) * S; ax = E[-1] - E[0]; ax /= np.linalg.norm(ax); fw = V(.80, -.10, .58 * z); fw -= ax * (fw @ ax); fw /= np.linalg.norm(fw); wd = np.cross(ax, fw); a = np.arange(24) * 2 * np.pi / 24
    cup = np.interp(u, [0, .15, .5, .9, 1], [0, .5, 1, .6, 0]); ear = grid([E[i] + np.outer(np.cos(a), wd) * half[i] + np.outer(np.sin(a) * .26 * half[i] + (np.cos(a) ** 2) * .34 * cup[i] * half[i], fw) for i in range(40)])
    def inside(P, N, E=E, fw=fw, wd=wd, half=half):
        i = np.linalg.norm(P[:, None] - E[None], axis=2).argmin(1); r = np.abs((P - E[i]) @ wd) / half[i]; t = (smooth(.74, .58, r + .10 * noise(P, 30, 3)) * smooth(.1, .4, N @ fw) * smooth(3, 8, i) * smooth(38, 31, i))[:, None]; return wool(P, N) * (1 - t) + V(.72, .38, .30) * t
    f.add(clay([ear], voxel=.007, soft=2, shape=fluff), inside, COAT, "head", rough=.85, share=1.3)

# ---- where the coat ends, the evidence begins: stripes, hooves, a tail
for q, z in (("r", 1), ("l", -1)):
    LEG = [row(352, -36, 28, 30), row(380, -34, 27, 29), row(406, -31, 24, 26.5), row(430, -29, 22, 24.5), row(440, -28, 21, 24)]; P, T = tower(LEG, 2.2, m=40); P = P + V(0, 0, 40.5 * z * S); L = spline(LEG, 100)
    def leg(P, q=q): x = smooth(H(390), H(416), P[:, 1]); y = smooth(H(432), H(442), P[:, 1]); return {"leg_" + q: 1 - x, "shin_" + q: x * (1 - y), "foot_" + q: x * y}
    f.add(clay([(P, T)], voxel=.009, soft=3, shape=fluff), lambda P, N: wool(P, N, .85), COAT, leg, rough=.85, shade=.7)
    for y, h, k in ((390, 5.0, 1), (405, 5.2, -1), (420, 5.0, 1)):
        ring = []; a = np.arange(40) * 2 * np.pi / 40; w = 3.0 * np.sin(a * 2 + k) + 1.6 * np.cos(a * 3)
        for dy, o in ((-h - 1.4, -1.5), (-h, 3.0), (0, 3.4), (h, 3.0), (h + 1.4, -1.5)): b0, b1, hw = [np.interp(H(y + dy), L[::-1, 0], L[::-1, i]) for i in (1, 2, 3)]; e = 2 / 2.2; ring.append(np.stack([(b0 + b1) / 2 + ((b1 - b0) / 2 + o * S) * np.sign(np.cos(a)) * np.abs(np.cos(a)) ** e, H(y + dy + w * .7), 40.5 * z * S + (hw + o * S) * np.sign(np.sin(a)) * np.abs(np.sin(a)) ** e], 1))
        f.add(grid(ring), lambda P, N: WHITE + V(.05, .04, .035) * noise(P * V(1, .3, 1), 38, 2)[:, None], COAT, leg, rough=.85, share=.8, shade=.6)
    HF = [(-45, 440, 476, 22), (-30, 428, 476, 34), (4, 424, 476, 38), (30, 434, 476, 38), (46, 450, 476, 33), (54, 464, 476, 19)]; P, T = snout([(x * S, H(b), H(a), w * S) for x, a, b, w in HF], 2.8); P = P + V(0, 0, 43 * z * S)
    def cloven(P, N, z=z): return P - N * (.030 * np.exp(-((P[:, 2] / S - 43 * z) / 2.6) ** 2) * smooth(6, 20, P[:, 0] / S))[:, None]
    f.add(clay([(P, T)], voxel=.007, soft=4, shape=cloven), lambda P, N: HOOF + V(.02, .012, .012) * noise(P * V(.4, 2, .4), 14, 3)[:, None], LEATHER, "foot_" + q, rough=.28, share=.9, shade=.7)
def swish(P): t = smooth(H(366), H(392), P[:, 1]); return {"tail1": 1 - t, "tail2": t}
f.add(clay([tube([at(-62, 338, 0), at(-80, 350, 1), at(-88, 374, 2), at(-89, 398, 3)], np.array([8, 7.4, 6.4, 6]) * S, n=16)], voxel=.007, soft=3, shape=fluff), wool, COAT, swish, rough=.85, share=.5)
f.add(clay([tube([at(-89, 394, 3), at(-91, 410, 3), at(-88, 432, 3)], np.array([8, 12.5, 4]) * S, n=16)], voxel=.007, soft=3, shape=lambda P, N: P + N * (.006 * noise(P * V(1, .2, 1), 40, 3))[:, None]), DARK * .7, COAT, "tail2", rough=.85, share=.6)

# ---- sleeves, and two toes on each hand
for q, z in (("r", 1), ("l", -1)):
    a_, e, w = (J[n + "_" + q] for n in ("arm", "fore", "hand")); d = V(.02, -1, .16 * z); d /= np.linalg.norm(d); u = V(1, 0, 0); u -= d * (u @ d); u /= np.linalg.norm(u); c = np.cross(d, u); c = c if c[2] * z < 0 else -c; h = w + d * 21 * S; R = lambda r: np.array(r) * S
    def arm(P, a_=a_, e=e, w=w, q=q): t1 = smooth(-.20, .20, (P - e) @ ((w - a_) / np.linalg.norm(w - a_)) / .28); t2 = smooth(-.02, .035, (P - w) @ d); return {"wear_arm_" + q: 1 - t1, "wear_fore_" + q: t1}
    def rumple(P, N, a_=a_, w=w): l = (P - a_) @ ((w - a_) / np.linalg.norm(w - a_)) / np.linalg.norm(w - a_); return P + N * ((.007 * np.sin(l * 34 + 2.4 * noise(P, 8, 4)) * np.exp(-((l - .48) / .2) ** 2) + .003 * noise(P, 10, 2)))[:, None]
    f.add(clay([tube([a_ + V(0, .035, -.055 * z), a_, (a_ + e) / 2 + V(0, .012, .014 * z), e, w - d * 6 * S], R([24, 28.5, 27.5, 25, 24]), n=28)], voxel=.0085, soft=4, shape=rumple), gabardine, CLOTH, arm, rough=.85, worn=True, share=1.2, shade=.55, moves=True)
    def bare(P, a_=a_, e=e, w=w, q=q): t1 = smooth(-.20, .20, (P - e) @ ((w - a_) / np.linalg.norm(w - a_)) / .28); t2 = smooth(-.02, .035, (P - w) @ d); return {"arm_" + q: 1 - t1, "fore_" + q: t1 * (1 - t2), "hand_" + q: t1 * t2}
    f.add(clay([tube([a_ + V(0, .02, -.04 * z), a_, (a_ + e) / 2 + V(0, .006, .008 * z), e, w + d * 4 * S], R([17, 20.5, 19.5, 18, 17]), n=24)], voxel=.009, soft=3, shape=fluff), wool, COAT, bare, rough=.85, share=.8, moves=True, under=True)
    for A, B_, t, r_ in ((a_, e, .45, 20.4), (a_, e, .75, 19.9), (e, w, .15, 18.9), (e, w, .45, 18.6), (e, w, .75, 18.3)):
        ax = (A - B_) / np.linalg.norm(A - B_); x_ = V(1, 0, 0) - ax * ax[0]; x_ /= np.linalg.norm(x_); f.add(turned(A + (B_ - A) * t, [(-5.6 * S, (r_ - 3) * S), (-4.4 * S, (r_ + 1) * S), (4.4 * S, (r_ + 1.2) * S), (5.6 * S, (r_ - 3) * S)], np.stack([x_, ax, np.cross(x_, ax)], 1), 30), STRIPE, COAT, bare, rough=.85, share=.5, moves=True, under=True)
    M = np.stack([u, -d, np.cross(u, -d)], 1); f.add(turned(w - d * 1 * S, [(-6 * S, 18 * S), (-5.4 * S, 25 * S), (0, 27 * S), (17 * S, 27.4 * S), (19 * S, 25 * S)], M, 34), lambda P, N: gabardine(P, N) * .90, CLOTH, "wear_fore_" + q, rough=.8, worn=True, moves=True)
    hoof = [ball(h + c * 1 * S, R((24, 24, 19)), np.stack([u, d, c], 1)), tube([w - d * 2 * S, h], R([17, 21]))]
    for o_ in (-1, 1): hoof.append(tube([h + (d * 6 + u * 12 * o_) * S, h + (d * 22 + u * 13.5 * o_ - c * 1) * S, h + (d * 33 + u * 12.5 * o_ + c * 5) * S, h + (d * 34 + u * 11.5 * o_ + c * 13) * S], R([12.5, 12.6, 11, 8]), n=18, m=22))
    hoof.append(tube([h + (u * 17 - d * 8 + c * 5) * S, h + (u * 28 + d * 4 + c * 13) * S, h + (u * 25 + d * 17 + c * 19) * S], R([10, 9.6, 7]), n=16, m=18)); f.add(clay(hoof, voxel=.006, soft=2), lambda P, N: HOOF * 1.15 + V(.02, .012, .012) * noise(P, 9, 1)[:, None], LEATHER, "hand_" + q, rough=.3, share=1.2, shade=.6, moves=True)

if not BARE:
    # ---- today's paper, rolled up for the time being
    p = J["prop"]; PAPER, INK_ = V(.80, .76, .66), V(.07, .06, .10); o = p + V(0, -.16, 0); LONG = .66; turns = np.linspace(0, 4.2 * np.pi, 90); roll = lambda y, k=0.0: np.array([V(np.cos(t) * r, y, np.sin(t) * r) for t in turns for r in [.030 + .0042 * t / np.pi * 2 + k]])
    edge = lambda y: np.concatenate([roll(y, .0016), roll(y, -.0016)[::-1]])
    f.add(grid([o + edge(y) for y in np.linspace(0, LONG, 7)]), lambda P, N: PAPER + V(.02, .02, .02) * noise(P, 20, 1)[:, None], CLOTH, "prop", rough=.85, share=1.1, moves=True)
    R_ = .030 + .0042 * 8.4 + .0014; arc = lambda y0, y1, a0, a1, up=.0042: grid([np.array([o + V(np.cos(a) * (R_ + v), y, np.sin(a) * (R_ + v)) for y, v in ((y0, -.004), (y0, up), (y1, up), (y1, -.004))]) for a in np.linspace(a0, a1, 14)])
    f.add(arc(LONG - .10, LONG - .045, -1.9, 1.5), INK_, CLOTH, "prop", rough=.8, fixed=True, moves=True)
    for i in range(7): y = LONG - .16 - .030 * i; f.add(arc(y, y + .009, -1.8, .9 + .5 * (i % 3 != 1)), V(.36, .34, .38), CLOTH, "prop", rough=.8, fixed=True, moves=True)
    f.add(turned(o + V(0, .27, 0), [(-.008, R_ - .004), (-.006, R_ + .005), (.006, R_ + .005), (.008, R_ - .004)], None, 30), V(.80, .12, .08), LEATHER, "prop", rough=.4, share=.5, moves=True)
print("built kapi", f.build(os.path.join(ARGS[0], "kapi.bin")), flush=True)
