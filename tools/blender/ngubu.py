"""Ngubu, the hippo who is his own ferry (Kinshasa). Measured off review/reference/ngubu.   tools/build_models.sh sculpted ngubu
blender -b --factory-startup --python-exit-code 1 --python tools/blender/ngubu.py -- <folder> [bare]      bare: without pole and bird, to compare with the sheet"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from clay import *
ARGS = sys.argv[sys.argv.index("--") + 1:]; BARE = "bare" in ARGS
S = 1.95 / 421                                      # metres in one point of sheet.jpg, where he is 421 high and stands at 478
H = lambda y: (478 - y) * S
HIDE, PALE, PINK = V(.385, .375, .475), V(.60, .51, .56), V(.80, .47, .50)
at = lambda x, y, z: V(x * S, H(y), z * S)          # forward from his middle, height on the sheet, to his right

J = dict(root=V(0, 0, 0), hips=at(0, 400, 0), spine=at(0, 372, 0), chest=at(0, 318, 0), neck=at(-2, 262, 0), head=at(0, 235, 0), cape1=at(-90, 280, 0), cape2=at(-100, 330, 0), cape3=at(-100, 380, 0), skirt_f=at(60, 400, 0), skirt_b=at(-60, 400, 0), hair=at(-6, 60, 0),
         jaw=at(14, 246, 0), tail1=at(-100, 352, 0), tail2=at(-112, 382, 0), float=V(0, 1.2, 0))
for q, z in (("r", 1), ("l", -1)): J.update({"arm_" + q: at(-13, 266, 97 * z), "fore_" + q: at(-10, 318, 133 * z), "hand_" + q: at(-6, 350, 155 * z), "leg_" + q: at(0, 402, 56 * z), "shin_" + q: at(3, 436, 57 * z), "foot_" + q: at(-2, 462, 58 * z)})
J["prop"] = at(-2, 384, 156)
f = Figure(J, dict(jaw="head", tail1="hips", tail2="tail1"))
row = lambda y, b, fr, w: (H(y), b * S, fr * S, w * S)
fold = lambda P, N, d, deep, wide: P - N * (deep * np.exp(-(d / wide) ** 2))[:, None]

# ---- the belly he is steered by
BODY = [row(246, -40, 40, 62), row(258, -60, 58, 92), row(290, -88, 88, 112), row(320, -100, 101, 122), row(350, -103, 107, 127), row(380, -100, 103, 125), row(405, -84, 86, 110), row(425, -54, 58, 78), row(438, -20, 22, 34)]
def belly(P, N):
    P = P + N * (.005 * noise(P, 6, 1))[:, None]; b = np.clip(-N[:, 0], 0, 1)
    for y, d in ((276, .013), (292, .010)): P = fold(P, N * b[:, None], P[:, 1] - H(y) - .05 * (P[:, 2] / .4) ** 2, d, .014)
    return P
def hide(P, N):
    under = smooth(.35, -.8, N[:, 1])[:, None]; return HIDE * (1 + .10 * smooth(.2, .9, N[:, 1])[:, None]) * (1 - .10 * under) + V(.05, .01, .02) * noise(P, 3.1, 7)[:, None] * .6
def front(P, N):
    d = np.sqrt((P[:, 2] / (80 * S)) ** 2 + ((P[:, 1] - H(356)) / (70 * S)) ** 2); t = (smooth(1.08, .92, d) * (P[:, 0] > 0))[:, None]; return hide(P, N) * (1 - t) + PALE * t
def trunk(P): a = smooth(H(330), H(285), P[:, 1]); b = smooth(H(392), H(425), P[:, 1]); return {"chest": a, "hips": b * (1 - a), "spine": (1 - a) * (1 - b)}
f.add(clay([tower(BODY, 2.25)], soft=4, shape=belly), front, SKIN, trunk, rough=.50)

# ---- head: a tall block with a sofa in front of it
def skull(P, N): 
    P = P + N * (.004 * noise(P, 8, 2))[:, None]; back = np.clip(-N[:, 0], 0, 1)
    for y in (224, 243): P = fold(P, N * back[:, None], P[:, 1] - H(y) - .04 * (P[:, 2] / .35) ** 2, .012, .013)
    dip = np.exp(-(P[:, 2] / (26 * S)) ** 2) * smooth(60 * S, 95 * S, P[:, 0]) * np.clip(N[:, 1], 0, 1) * smooth(H(215), H(190), P[:, 1]); P[:, 1] -= .036 * dip
    for z in (59, -59): d = np.sqrt((P[:, 2] / S - z) ** 2 + ((P[:, 1] - H(199)) / S * 1.25) ** 2); P = P - N * (.030 * smooth(17, 8, d) * (P[:, 0] > 115 * S))[:, None] + N * (.012 * np.exp(-((d - 19) / 6) ** 2) * (P[:, 0] > 115 * S))[:, None]
    return P
def face(P, N):
    c = hide(P, N); x = P[:, 0] / S
    for z in (59, -59): d = np.sqrt((P[:, 2] / S - z) ** 2 + ((P[:, 1] - H(199)) / S * 1.25) ** 2); t = (smooth(16, 10, d) * (x > 100))[:, None]; c = c * (1 - t) + V(.10, .06, .11) * t
    edge = ((x - 74) / 88) ** 4 + (P[:, 2] / (100 * S)) ** 4; t = (smooth(-.75, -.95, N[:, 1]) * (P[:, 1] < H(240)) * smooth(1.0, .72, edge))[:, None]; c = c * (1 - t) + V(.66, .28, .34) * t                       # the roof of his mouth
    warm = (smooth(H(262), H(232), P[:, 1]) * smooth(H(215), H(240), P[:, 1]) * (x > 40) * .30)[:, None]; c = c * (1 - warm) + PALE * warm
    return c
SKULL = [row(92, -30, 28, 45), row(103, -54, 52, 68), row(125, -63, 62, 75), row(150, -66, 72, 79), row(190, -67, 82, 86), row(225, -64, 84, 89), row(250, -52, 74, 84), row(268, -28, 50, 62)]
MUZZLE = [(0, 226, 246, 40), (12, 212, 254, 92), (40, 188, 259, 114), (80, 173, 261, 123), (120, 168, 261, 124), (150, 175, 259, 118), (167, 190, 250, 102), (175, 208, 242, 66)]
f.add(clay([tower(SKULL, 2.4), snout([(x * S, H(b), H(a), w * S) for x, a, b, w in MUZZLE], 2.35)] + [ball(at(122, 200, 60 * z), V(48, 33, 50) * S) for z in (1, -1)], voxel=.010, soft=7, shape=skull), face, SKIN, "head", rough=.46, share=1.5)
def inside(P, N): c = hide(P, N); edge = ((P[:, 0] / S - 66) / 78) ** 4 + (P[:, 2] / (78 * S)) ** 4; t = (smooth(.75, .95, N[:, 1]) * smooth(1.0, .72, edge))[:, None]; return c * (1 - t) + V(.66, .28, .34) * t
JAW = [(-8, 246, 262, 36), (8, 243, 278, 78), (50, 244, 290, 92), (100, 246, 291, 92), (134, 247, 287, 82), (150, 251, 278, 60), (155, 256, 270, 34)]
f.add(clay([snout([(x * S, H(b), H(a), w * S) for x, a, b, w in JAW], 2.6)], voxel=.010, soft=5), inside, SKIN, "jaw", rough=.46, share=1.2)
f.add(clay([ball(at(74, 247, 0), V(58, 8, 44) * S)], voxel=.010, soft=3), V(.80, .36, .42), SKIN, "jaw", rough=.35, share=.6)
IVORY = V(.97, .92, .80)
for z in (1, -1):
    f.add(tube([at(150, 238, 48 * z), at(157, 252, 48 * z), at(158, 264, 47 * z)], [7.5 * S, 7.8 * S, 5.4 * S], n=18, m=12), IVORY, LEATHER, "head", rough=.28)
    for x, w in ((136, 30), (140, 10)): f.add(tube([at(x, 254, w * z), at(x + 2, 238, w * z)], [5.5 * S, 4.6 * S], n=12, m=6), IVORY, LEATHER, "jaw", rough=.3, share=.6)
    e = at(-4, 114, 84 * z); M = rot((0, 1, 0), -14 * z)
    def ear(P, N, e=e, M=M): q = (P - e) @ M / S; d = np.sqrt((q[:, 1] / 1.05) ** 2 + q[:, 2] ** 2); P = P - N * (.034 * smooth(16, 6, d) * (q[:, 0] > 0))[:, None]; return P
    def lobe(P, N, e=e, M=M): q = (P - e) @ M / S; d = np.sqrt((q[:, 1] / 1.05) ** 2 + q[:, 2] ** 2); t = (smooth(16.5, 13, d) * (q[:, 0] > -2))[:, None]; return hide(P, N) * (1 - t) + PINK * t
    f.add(clay([ball(e, V(12, 26, 25) * S, M), ball(e - V(0, .02, .05 * z), V(10, 14, 16) * S)], voxel=.008, soft=3, shape=ear), lobe, SKIN, "head", rough=.5)
    c = at(57, 149, 37 * z); f.eye(c, 20.5 * S, V(1, -.06, .16 * z), (.30, .22, .13), wide=1.30)
    n = rot((0, 1, 0), -12 * z) @ rot((0, 0, 1), 8) @ rot((1, 0, 0), -11 * z) @ V(0, 1, 0); u = np.cross(n, V(0, 0, 1)); u /= np.linalg.norm(u); M = np.stack([u, n, np.cross(u, n)], 1); t = np.radians(np.linspace(4, 72, 16)); lid = [(np.cos(a) * 23.8 * S, np.sin(a) * 23.8 * S) for a in t]
    f.add(turned(c, lid + [(5.2 * S, 22.6 * S), (4.6 * S, 19 * S)], M, 36), lambda P, N: hide(P, N) * .93, SKIN, "head", rough=.5)
    n2 = -(rot((0, 0, 1), 22) @ V(0, 1, 0)); u = np.cross(n2, V(0, 0, 1)); u /= np.linalg.norm(u); M = np.stack([u, n2, np.cross(u, n2)], 1); f.add(turned(c, [(np.cos(a) * 22.4 * S, np.sin(a) * 22.4 * S) for a in np.radians(np.linspace(4, 50, 12))] + [(13 * S, 13 * S)], M, 36), lambda P, N: hide(P, N) * .90, SKIN, "head", rough=.5, share=.7)

# ---- the cap of a company that no longer exists
NAVY, WHITE, GOLD = V(.10, .20, .47), V(.96, .95, .92), V(1.0, .72, .14); LEAN = rot((0, 0, 1), -4); cap = at(3, 116, 0); sq = (.95, 1.03)
f.add(turned(cap, [(0, 58 * S), (2 * S, 61 * S), (13 * S, 62.5 * S), (24 * S, 61 * S), (26 * S, 57 * S)], LEAN, 56, sq), NAVY, CLOTH, "head", rough=.75)
f.add(clay([turned(cap, [(22 * S, 56 * S), (27 * S, 60 * S), (40 * S, 65 * S), (50 * S, 64 * S), (57 * S, 55 * S), (60 * S, 34 * S), (59 * S, 6 * S)], LEAN, 64, sq)], voxel=.010, soft=4, shape=lambda P, N: P + N * (.006 * noise(P * V(1, .4, 1), 11, 4))[:, None]), WHITE, CLOTH, "head", rough=.8)
a = np.radians(np.linspace(-72, 72, 25)); rim = lambda r, h: [cap + LEAN @ V(r * S * np.cos(t) * .95 + (r - 60) * .35 * S, h * S - (r - 60) * .22 * S * np.cos(t), r * S * np.sin(t) * 1.03) for t in a]
low, out = np.array(rim(56, 3.5)), np.array(rim(94, 3.5)); mid = 1 - (np.abs(a) / a.max()) ** 6; out = low + (out - low) * mid[:, None]
f.add(clay([grid([np.concatenate([[p + V(0, 4.6 * S, 0), (p + o) / 2 + V(0, 5.2 * S, 0), o + V(0, 2.6 * S, 0)], [o - V(0, 2.6 * S, 0), (p + o) / 2 - V(0, 3 * S, 0), p - V(0, 3.4 * S, 0)]]) for p, o in zip(low, out + (out - low) * .02)])], voxel=.006, soft=3), V(.06, .10, .27), LEATHER, "head", rough=.22)
f.add(tube([p + V(.012, 5.6 * S, 0) for p in rim(61, 1.5)[3:-3]], 2.3 * S, n=10, m=30), GOLD, METAL, "head", rough=.35, metal=.6, share=.6); f.add(ball(cap + LEAN @ V(60 * S, 15 * S, 0), V(4, 9.5, 9.5) * S, n=28), GOLD, METAL, "head", rough=.28, metal=.6)

# ---- a rope round his middle, and three tyres so that he does not scratch the quay
B = spline(BODY, 200)
def girth(t, y, off):
    k = np.array([np.interp(y, B[::-1, 0], B[::-1, i]) for i in (1, 2, 3)]); c, s = np.cos(t), np.sin(t); q = 2 / 2.25; return V((k[0] + k[1]) / 2 + (k[1] - k[0]) / 2 * np.sign(c) * abs(c) ** q, y, k[2] * np.sign(s) * abs(s) ** q) + V(c, 0, s) * off
T_ = np.linspace(0, 2 * np.pi, 40, endpoint=False); ROPE = [girth(t, H(339 + 11 * np.cos(2 * t)), 4 * S) for t in T_]; twist = lambda k, a: 1 + .17 * np.cos(3 * (a - k * 2 * np.pi * 26))
STRAW = V(.72, .55, .30); f.add(tube(ROPE, 7.6 * S, n=18, m=420, closed=True, around=twist), STRAW, CLOTH, "spine", rough=.9, share=3.2)
for t, y in ((0, 395), (.98, 383), (-.98, 383)):
    o = girth(t, H(y), (24 if t == 0 else 17) * S); M = rot((0, 1, 0), -np.degrees(t)); a = np.linspace(0, 2 * np.pi, 48, endpoint=False); mid = [o + M @ V(0, np.cos(x) * 29 * S, np.sin(x) * 29 * S) for x in a]
    def tread(k, p, o=o): return 1 + 0 * p
    f.add(tube(mid, 13.2 * S, n=20, m=64, closed=True), V(.17, .17, .23), LEATHER, "spine", rough=.62)
    for i in range(18): x = i * 2 * np.pi / 18; r = V(0, np.cos(x), np.sin(x)); f.add(box(o + M @ (r * 42 * S), V(9.5, 1.9, 3.6) * S, M @ np.stack([V(1, 0, 0), r, np.cross(V(1, 0, 0), r)], 1), .3), V(.15, .15, .20), LEATHER, "spine", rough=.7, fixed=True)
    f.add(tube([o + M @ V(q * S, np.cos(x) * 21 * S, np.sin(x) * 21 * S) for q, x in ((9.5, x) for x in a)], 1.6 * S, n=8, m=40, closed=True), V(.80, .78, .72), LEATHER, "spine", rough=.6, share=.5)      # a whitewall, long ago
    top = girth(t, H(y - 46), 9 * S); f.add(tube([top + M @ V(-3 * S, 9 * S, 0), top + M @ V(7 * S, 4 * S, 0), o + M @ V(15 * S, 30 * S, 0), o + M @ V(6 * S, 14 * S, 0), o + M @ V(-9 * S, 17 * S, 0)], 4.4 * S, n=12, m=26), STRAW * .94, CLOTH, "spine", rough=.9)
back = girth(np.pi, H(350), 7 * S); f.add(clay([ball(back, V(9, 10, 13) * S), tube([back, back + V(-.02, -.05, .05), back + V(-.01, -.12, .075)], [5 * S] * 3), tube([back, back + V(-.02, -.05, -.05), back + V(-.01, -.10, -.07)], [5 * S] * 3)], voxel=.008, soft=2), STRAW, CLOTH, "spine", rough=.9)
f.add(clay([tube([at(-92, 356, 0), at(-108, 362, 0), at(-113, 380, 0), at(-112, 398, 0)], [8 * S, 7 * S, 6 * S, 5 * S]), ball(at(-112, 404, 0), V(10, 13, 10) * S)], voxel=.008, soft=3), hide, SKIN, lambda P: {"tail1": smooth(H(385), H(372), P[:, 1]), "tail2": 1 - smooth(H(385), H(372), P[:, 1])}, rough=.5)

# ---- arms like bolsters, legs like bollards
NAIL = V(.95, .88, .80)
for q, z in (("r", 1), ("l", -1)):
    a, e, w = (J[n + "_" + q] for n in ("arm", "fore", "hand")); d = (w - e) / np.linalg.norm(w - e); d = V(0, -1, .10 * z); d /= np.linalg.norm(d); u = V(1, 0, 0); c = np.cross(d, u) * -z; c = c if c[2] * z < 0 else -c; R = lambda r: np.array(r) * S
    h = w + d * 22 * S; A = [a + V(0, .03, -.05 * z), a, (a + e) / 2 + V(0, .01, .01 * z), e, w]; parts = [tube(A, R([26, 33, 32, 30, 29])), ball(h, R((34, 28, 29)), np.stack([u, d, np.cross(u, d)], 1))]; nails = []
    for o in (-21, 0, 21): p0, p1, p2 = h + (d * 6 + u * o) * S, h + (d * 22 + u * o * 1.04 - c * 2) * S, h + (d * 30 + u * o + c * 10) * S; parts.append(tube([p0, p1, p2], R([15, 14, 11.5]))); nails.append(ball(p2 + (d * 5 - c * 7) * S, R((9.4, 9.4, 9.4)), n=24))
    parts.append(tube([w + (u * 26 + c * 6) * S, w + (d * 14 + u * 33 + c * 15) * S, w + (d * 32 + u * 27 + c * 24) * S], R([13, 13, 10.5])))
    def arm(P, a=a, e=e, w=w, q=q):
        t1 = smooth(-.22, .22, (P - e) @ ((w - a) / np.linalg.norm(w - a)) / .30); t2 = smooth(-.05, .05, (P - w) @ V(0, -1, 0)); return {"arm_" + q: 1 - t1, "fore_" + q: t1 * (1 - t2), "hand_" + q: t1 * t2}
    def elbow(P, N, e=e): return fold(P + N * (.004 * noise(P, 8, 5))[:, None], N, P[:, 1] - H(338), .007, .010)
    f.add(clay(parts, voxel=.010, soft=5, shape=elbow), hide, SKIN, arm, rough=.5, share=1.2, shade=.55, moves=True); [f.add(x, NAIL, LEATHER, "hand_" + q, rough=.3, share=.7, moves=True) for x in nails]
    LEG = [row(392, -34, 34, 34), row(410, -42, 42, 41), row(440, -45, 44, 41), row(460, -46, 47, 43), row(472, -46, 50, 45), row(478, -42, 46, 41)]; P, T = tower([(y, b, fr, k) for y, b, fr, k in LEG], 2.5, m=40); P = P + V(0, 0, 57 * z * S)
    def leg(P, q=q): x = smooth(H(424), H(448), P[:, 1]); y = smooth(H(454), H(466), P[:, 1]); return {"leg_" + q: 1 - x, "shin_" + q: x * (1 - y), "foot_" + q: x * y}
    f.add(clay([(P, T)], soft=3, shape=lambda P, N: fold(P, N, P[:, 1] - H(449), .008, .010)), hide, SKIN, leg, rough=.5, shade=.6)
    for o in (-26, 0, 26): f.add(ball(at(41 - abs(o) * .22, 463.5, 57 * z + o), V(12, 11.5, 13.5) * S, n=28), NAIL, LEATHER, "foot_" + q, rough=.3)

if not BARE:
    # ---- the pole, which he has never needed
    p = J["prop"]; f.add(tube([p + V(0, y, 0) for y in (-.56, 0, .6, 1.12)], [.030, .031, .029, .027], n=14, m=30), lambda P, N: V(.80, .56, .28) * (1 + .12 * np.sin(P[:, 1:2] * 22 + 3 * noise(P, 5)[:, None])), WOOD, "prop", rough=.7, moves=True)
    f.add(turned(p, [(-.66, .012), (-.63, .032), (-.44, .037), (-.42, .036)], None, 20), V(.72, .76, .84), METAL, "prop", rough=.35, metal=.8, moves=True); [f.add(tube([p + V(np.cos(x) * .031, y + x * .004, np.sin(x) * .031) for x in np.linspace(0, 6.2, 14)], .009, n=8, m=24), STRAW, CLOTH, "prop", rough=.9, share=.5, moves=True) for y in (.34, .37, .40)]
    # ---- the bird who checks the tickets
    k = .0041; o = J["hair"] + V(.00, .000, 0); YEL, ORG = V(1.0, .76, .13), V(.93, .50, .08); b = lambda x, y, z=0: o + V(x, y, z) * k
    f.add(clay([ball(b(0, 44), V(33, 25, 24) * k, rot((0, 0, 1), 12)), ball(b(22, 68), V(21, 20, 19) * k), tube([b(-20, 44), b(-44, 40), b(-62, 40)], [15 * k, 9 * k, 5 * k])], voxel=.0055, soft=3), lambda P, N: YEL * (1 - .16 * smooth(.1, -.8, N[:, 1])[:, None]), SKIN, "hair", rough=.7, share=1.3)
    f.add(turned(b(38, 67), [(0, 9 * k), (12 * k, 6.5 * k), (31 * k, .8 * k)], rot((0, 0, 1), -96), 18), V(.92, .20, .12), LEATHER, "hair", rough=.35)
    for z in (1, -1):
        f.add(ball(b(29, 73, 15.5 * z), V(5, 5.6, 4) * k, n=18), V(.03, .03, .05), LEATHER, "hair", rough=.1); f.add(ball(b(32, 75.5, 18.6 * z), V(1.7, 1.7, 1.4) * k, n=10), V(1, 1, 1), LEATHER, "hair", rough=.2, share=.4)
        f.add(clay([ball(b(-10, 47, 22 * z), V(27, 14, 6) * k, rot((0, 0, 1), 10))], voxel=.005, soft=2), ORG, SKIN, "hair", rough=.7); f.add(tube([b(2, 24, 9 * z), b(4, 2, 10 * z)], [2.6 * k, 2.4 * k], n=8, m=6), V(.62, .30, .10), LEATHER, "hair", share=.5)
        [f.add(tube([b(4, 1.5, 10 * z), b(4 + 11 * np.cos(x), 1.5, 10 * z + 11 * np.sin(x))], [2.4 * k, 1.8 * k], n=8, m=5), V(.62, .30, .10), LEATHER, "hair", share=.4) for x in (-.5, .5, np.pi)]
print("built ngubu", f.build(os.path.join(ARGS[0], "ngubu.bin")), flush=True)
