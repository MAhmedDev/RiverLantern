"""Sculpts everything that is not a hero: candle-folk minions, jungle creatures, the two bosses, towers, the Great Lanterns and river lanterns.
They carry no skeleton. Each point stores which limb it belongs to and where that limb turns, and view/creature.gdshader does the rest.
uv run --with numpy --with scipy --with scikit-image --with fast-simplification python tools/make_creatures.py [key ...]"""
import os, sys, json, struct
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from concurrent.futures import ProcessPoolExecutor
from sculpt_lib import *
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "art", "creatures")
WAX = 10
BODY, ARM, OFF, LEG_A, LEG_B, HEAD, FLAME, CLOTHS, SPIN, WHEEL, REACH, RECOIL = 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12
PEOPLE = dict(root=0, hips=BODY, spine=BODY, chest=BODY, neck=BODY, head=HEAD, arm_r=ARM, fore_r=(ARM, "arm_r"), hand_r=(ARM, "arm_r"), prop=(ARM, "arm_r"), arm_l=OFF, fore_l=(OFF, "arm_l"), hand_l=(OFF, "arm_l"),
              leg_r=LEG_A, shin_r=(LEG_A, "leg_r"), foot_r=(LEG_A, "leg_r"), leg_l=LEG_B, shin_l=(LEG_B, "leg_l"), foot_l=(LEG_B, "leg_l"), cape1=CLOTHS, cape2=(CLOTHS, "cape1"), cape3=(CLOTHS, "cape1"), skirt_f=CLOTHS, skirt_b=CLOTHS, hair=FLAME, float=SPIN)
BEAST = dict(PEOPLE, arm_r=LEG_B, fore_r=(LEG_B, "arm_r"), hand_r=(LEG_B, "arm_r"), arm_l=LEG_A, fore_l=(LEG_A, "arm_l"), hand_l=(LEG_A, "arm_l"), prop=(HEAD, "head"), skirt_b=CLOTHS)
T = {0: dict(wax=(.94, .86, .69), cloth=(.80, .42, .10), flame=(1.0, .62, .20), core=(1.0, .86, .50), metal=(.74, .52, .24), dark=(.30, .22, .15), stone=(.76, .67, .54), stone2=(.60, .51, .40), roof=(.29, .42, .36)),
     1: dict(wax=(.50, .44, .63), cloth=(.34, .14, .58), flame=(.56, .36, 1.0), core=(.80, .72, 1.0), metal=(.36, .36, .44), dark=(.17, .14, .22), stone=(.40, .38, .48), stone2=(.27, .25, .34), roof=(.22, .16, .34))}

class Creature(Sculpt):
    """A sculpt whose limbs are turned by the shader. size scales the finished mesh, so big things can be sculpted at hand size."""
    def __init__(s, joints, limbs=PEOPLE, size=1.0, floor=-.02):
        s.parts, s.mats, s.k, s.ta, s.tl, s.hd = [], [], 1., 1., 1., 1.; s.size, s.limbs, s.floor, s.masonry, s.lit = size, limbs, floor, {}, []
        s.joints = {b: V(0, 0, 0) for b in BONES}; s.joints.update({k: V(*v) for k, v in joints.items()})
    def fields(s, lo, hi, voxel):
        F = super().fields(lo, hi, voxel)
        for m, (course, per, r0) in s.masonry.items():                                      # cut stone blocks: level courses with staggered upright joints
            f = F[m].ravel(); near = np.flatnonzero(np.abs(f) < .04); q = np.stack(np.unravel_index(near, F[m].shape), 1) * voxel + lo; row = np.floor(q[:, 1] / course); a = np.arctan2(q[:, 2], q[:, 0]) / (2 * np.pi) * per + .5 * (row % 2) + .13 * np.sin(row * 2.7)
            up = np.abs(q[:, 1] / course - np.rint(q[:, 1] / course)) * course; side = np.abs(a - np.rint(a)) * 2 * np.pi * r0 / per; f[near] += .0135 * np.clip(1 - np.minimum(up, side) / .0125, 0, 1) ** .8 + .0035 * np.sin(row * 12.9 + np.floor(a) * 78.2)
        return F
    def write(s, path, P, N, C, SF, KG, top, tw, t):
        ch = np.zeros(len(BONES)); pv = np.zeros((len(BONES), 3))
        for i, b in enumerate(BONES): r = s.limbs.get(b, 0); r = r if isinstance(r, tuple) else (r, b); ch[i] = r[0]; pv[i] = s.joints[r[1]]
        key = ch * 100 + np.array([BONES.index(s.limbs[b][1]) if isinstance(s.limbs.get(b), tuple) else i for i, b in enumerate(BONES)]); W = np.zeros((len(P), 4)); k4 = key[top]; c4 = ch[top]
        for j in range(4): W[:, j] = (tw * (k4 == k4[:, j:j + 1])).sum(1) * (c4[:, j] > 1)          # strongest moving limb; the body is what is left over
        j = W.argmax(1); r = np.arange(len(P)); w = W[r, j]; b = top[r, j]; still = w <= 0; chan = np.where(still, np.where((tw * (c4 == 0)).sum(1) > .5, 0, 1), ch[b]); w = np.where(still, 1., w)
        L = np.concatenate([pv[b] * s.size, (chan + np.clip(w, 0, 1) * .98)[:, None]], 1); K = KG.copy()
        for c, rad, g in s.lit: K[:, 1] = np.where((KG[:, 0] != GLOW), np.maximum(K[:, 1], g * np.exp(-np.linalg.norm(P - c, axis=1) / rad)), K[:, 1])      # light soaking into wax near a flame
        if s.masonry:                                                                      # every block a slightly different stone
            C = C.copy(); st = KG[:, 0] == STONE; course, per, _ = s.masonry[0]; q = P[st]; row = np.floor(q[:, 1] / course); a = np.floor(np.arctan2(q[:, 2], q[:, 0]) / (2 * np.pi) * per + .5 * (row % 2) + .13 * np.sin(row * 2.7))
            h = np.abs(np.sin(row * 12.9898 + a * 78.233) * 43758.5453) % 1; g = np.abs(np.sin(row * 39.35 + a * 11.13) * 24634.63) % 1
            C[st, :3] *= (.74 + .46 * h)[:, None] * (1 + (g - .5)[:, None] * np.array([.16, .02, -.16]))
        P = P * s.size; head = json.dumps(dict(verts=len(P), tris=len(t), hip=float(s.joints["hips"][1] * s.size), top=float(P[:, 1].max()))).encode()
        with open(path, "wb") as f:
            f.write(struct.pack("<I", len(head))); f.write(head)
            for a, ty in ((P, "<f4"), (N, "<f4"), (C, "<f4"), (SF, "<f4"), (K, "<f4"), (L, "<f4"), (t, "<i4")): f.write(np.ascontiguousarray(a).astype(ty).tobytes())
        return len(P), len(t)

def flame(s, c, h, m, core=None, bone="hair"):
    s.ball(c + V(0, h * .30, 0), V(h * .24, h * .30, h * .24), m, bone, h * .2); s.limb(c + V(0, h * .42, 0), c + V(-h * .04, h * 1.0, h * .02), h * .17, h * .012, m, bone, h * .2)
def octagon(s, y0, y1, r, m, bone="root", k=.004, bevel=.012):
    for i in range(4): s.slab(V(0, (y0 + y1) / 2, 0), V(r, (y1 - y0) / 2, r * .4142), m, bone, k, R=rot((0, 1, 0), 45 * i), bevel=bevel)
AROUND = lambda n, o=0.0: [(np.cos(o + i * 2 * np.pi / n), np.sin(o + i * 2 * np.pi / n)) for i in range(n)]

# ---------------------------------------------------------------- candle-folk
def candle(s, t, y0, y1, r, bone="chest", drips=9, seed=0, face=.62, pan=True, fh=.24):
    """A living candle: wax body with run-down drips, hollow lit eyes, a wick and a flame."""
    wax, wick, fl, ey = s.mat(t["wax"], WAX, rough=.42), s.mat((.07, .06, .06), LEATHER), s.mat(t["flame"], GLOW, glow=5.0), s.mat(t["core"], GLOW, glow=3.2); H = y1 - y0
    s.lathe(V(0, y0, 0), [(0, r * .96), (H * .10, r * 1.10), (H * .45, r * 1.02), (H * .90, r * .96), (H, r * .90)], wax, bone); s.ring(V(0, y1, 0), r * .80, r * .17, wax, bone, .03); s.ball(V(0, y1 + .012, 0), V(r * .66, r * .26, r * .66), wax, bone, .02, cut=True)
    g = np.random.default_rng(seed + 5)
    for i, (c, z) in enumerate(AROUND(drips, .2)):
        L = H * g.uniform(.16, .52) * (.45 if c > .55 else 1); q = V(c * r * .98, 0, z * r * .98); s.limb(q + V(0, y1 + .005, 0), q * V(1.05, 0, 1.05) + V(0, y1 - L, 0), r * .15, r * .11, wax, bone, .02); s.ball(q * V(1.07, 0, 1.07) + V(0, y1 - L, 0), V(r * .15, r * .21, r * .15), wax, bone, .015)
    fy = y0 + H * face
    for z in (1, -1): e = V(r * .93, fy, r * .40 * z); s.ball(e, V(r * .34, r * .27, r * .20), wax, bone, .012, rot((1, 0, 0), 16 * z), cut=True); s.ball(e - V(r * .17, .004, 0), V(r * .12, r * .15, r * .13), ey, bone, .002); s.limb(e + V(r * .10, r * .30, -r * .24 * z), e + V(r * .04, r * .38, r * .22 * z), r * .075, r * .055, wax, bone, .014)
    s.limb(V(r * 1.02, fy - r * .56, r * .20), V(r * 1.02, fy - r * .56, -r * .20), r * .07, r * .07, wax, bone, .008, cut=True); s.limb(V(0, y1 - .02, 0), V(.008, y1 + fh * .22, 0), .013, .010, wick, bone); s.joints["hair"] = V(0, y1 + fh * .10, 0); flame(s, V(0, y1 + fh * .10, 0), fh, fl); s.lit.append((V(0, y1 + .04, 0), r * 1.0, .85))
    if pan:                                                                                                                                                      # chamberstick saucer worn as a helmet, finger loop at the back
        br = s.mat(t["metal"], METAL); s.lathe(V(0, y1 - H * .13, 0), [(-.020, r * 1.20), (-.004, r * 1.42), (.022, r * 1.60), (.034, r * 1.58)], br, bone, thick=.007); s.ring(V(-r * 1.86, y1 - H * .10, 0), r * .30, .012, br, bone, R=rot((1, 0, 0), 90))
    return wax
def limbs(s, wax, dark, y, r, hip, sho, hand_r, hand_l, ar=.036):
    J = s.joints; J.update(hips=V(0, y, 0), leg_r=V(0, y, hip), leg_l=V(0, y, -hip), arm_r=V(*sho), arm_l=V(*sho) * V(1, 1, -1))
    for q, z in (("r", 1), ("l", -1)): s.limb(V(0, y + .02, hip * z), V(0, .055, hip * 1.05 * z), r, r * .8, wax, "leg_" + q, .02); s.ball(V(.030, .040, hip * 1.08 * z), V(r * 1.75, .044, r * 1.15), dark, "leg_" + q, .01); s.ring(V(.0, .085, hip * 1.05 * z), r * .92, .011, dark, "leg_" + q)
    for q, h in (("r", hand_r), ("l", hand_l)): a = J["arm_" + q]; h = V(*h); m = (a + h) / 2 + V(-.035, -.045, .035 * np.sign(h[2])); s.limb(a, m, ar, ar * .86, wax, "arm_" + q, .02); s.limb(m, h, ar * .86, ar * .8, wax, "arm_" + q, .02); s.ball(h, ar * 1.30, wax, "arm_" + q, .015); s.limb(h + V(.02, .012, 0), h + V(.038, .034, -.012 * np.sign(h[2])), .014, .010, wax, "arm_" + q, .01)
def scarf(s, t, y, r, tail=.26):
    c = s.mat(t["cloth"], CLOTH); s.lathe(V(0, y, 0), [(-.034, r * 1.16), (0, r * 1.24), (.034, r * 1.08)], c, "chest", thick=.012, folds=7, amp=.006); s.joints["cape1"] = V(-r * 1.1, y, 0)
    for z, L in ((.055, tail), (-.045, tail * .78)): s.slab(V(-r * 1.28 - .02, y - L * .5, z), V(.009, L * .5, .044), c, "cape1", bevel=.006, bend=.02, R=rot((0, 0, 1), -11))
def melee(team):
    t = T[team]; s = Creature({}); wax = candle(s, t, .19, .66, .175, seed=team, fh=.27); dk, ir, wd, br = s.mat(t["dark"], LEATHER), s.mat((.40, .40, .44), METAL), s.mat((.34, .22, .13), WOOD), s.mat(t["metal"], METAL)
    limbs(s, wax, dk, .20, .058, .088, (0, .43, .165), (.20, .36, .265), (.21, .35, -.235)); scarf(s, t, .385, .175); h = V(.20, .36, .265); R = rot((0, 0, 1), -14); up = R @ V(0, 1, 0)
    s.limb(h - up * .13, h + up * .30, .016, .015, wd, "arm_r"); s.ring(h + up * .10, .017, .007, ir, "arm_r", R=R); s.lathe(h + up * .26, [(0, .098), (.030, .090), (.10, .055), (.165, .022), (.19, .012)], ir, "arm_r", R=R, thick=.012); s.lathe(h + up * .25, [(0, .106), (.022, .102)], br, "arm_r", R=R, thick=.008); s.ball(h + up * .46, .020, br, "arm_r")
    c = V(.265, .35, -.225); R = rot((0, 0, 1), -90) @ rot((1, 0, 0), 8); s.lathe(c, [(-.022, .205), (-.004, .185), (.018, .11), (.030, .05)], ir, "arm_l", R=R, thick=.009); s.ring(c - V(.018, 0, 0), .203, .013, br, "arm_l", R=R); s.ball(c + V(.034, 0, 0), V(.030, .042, .042), br, "arm_l"); [s.ball(c + V(.004, a * .155, b * .155), .012, br, "arm_l", .002) for a, b in AROUND(8)]
    pc = s.mat(t["cloth"], CLOTH); [s.slab(c + V(.018, a * .085, b * .085), V(.010, .012, .036), pc, "arm_l", bevel=.006, R=rot((1, 0, 0), np.degrees(np.arctan2(a, b)))) for a, b in AROUND(4, .785)]
    return s, dict(voxel=.0066, faces=3400)
def ranged(team):
    t = T[team]; s = Creature({}); wax = candle(s, t, .24, .92, .118, seed=3 + team, face=.72, fh=.30); dk, wd, br, cl = s.mat(t["dark"], LEATHER), s.mat((.36, .24, .14), WOOD), s.mat(t["metal"], METAL), s.mat(t["cloth"], CLOTH)
    limbs(s, wax, dk, .22, .042, .062, (0, .60, .112), (.17, .52, .205), (.17, .50, -.150), ar=.028); s.joints["skirt_f"] = V(0, .50, 0); s.lathe(V(0, .13, 0), [(0, .235), (.16, .185), (.34, .142), (.42, .130)], cl, "chest", thick=.011, folds=8, amp=.020, bone2=["skirt_f"]); s.lathe(V(0, .125, 0), [(0, .243), (.030, .236)], br, "skirt_f", thick=.007, folds=8, amp=.020)
    s.ring(V(0, .515, 0), .132, .016, br, "chest"); scarf(s, t, .60, .122, .20); h = V(.17, .52, .205); s.limb(h + V(-.02, -.30, 0), h + V(.05, .48, 0), .014, .012, wd, "arm_r"); s.ring(h + V(.035, .30, 0), .016, .008, br, "arm_r"); s.ball(h + V(.052, .50, 0), V(.030, .042, .030), s.mat((.42, .10, .07), LEATHER), "arm_r"); c = s.mat(t["core"], GLOW, glow=5.0); flame(s, h + V(.053, .505, 0), .17, c, bone="arm_r"); s.ring(h + V(.052, .56, 0), .075, .007, br, "arm_r", R=rot((1, 0, 0), 90))
    b = V(.15, .485, -.150); s.slab(b, V(.055, .018, .075), s.mat(t["dark"], LEATHER), "arm_l", R=rot((0, 0, 1), 28), bevel=.008); s.slab(b + V(-.006, .014, 0), V(.048, .010, .068), s.mat((.88, .83, .70), CLOTH), "arm_l", R=rot((0, 0, 1), 28), bevel=.004)
    return s, dict(voxel=.0066, faces=3200)
def siege(team):
    t = T[team]; s = Creature(dict(cape1=(.16, .25, 0), cape2=(-.34, .20, 0), hips=(0, .4, 0), prop=(0, .5, 0)), dict(PEOPLE, cape1=WHEEL, cape2=WHEEL, prop=RECOIL)); wd, ir, br, dk, cl, em = s.mat((.42, .28, .16), WOOD), s.mat((.30, .30, .33), METAL), s.mat(t["metal"], METAL), s.mat(t["dark"], LEATHER), s.mat(t["cloth"], CLOTH), s.mat(t["flame"], GLOW, glow=5.0)
    X = rot((1, 0, 0), 90)
    for b, r in (("cape1", .250), ("cape2", .195)):
        c = s.joints[b]
        for z in (.315, -.315): q = c + V(0, 0, z); s.ring(q, r - .030, .026, wd, b, R=X, k=.004); s.lathe(q, [(-.026, r), (.026, r)], ir, b, R=X, thick=.007); s.lathe(q, [(-.05, .048), (.05, .048)], ir, b, R=X); [s.limb(q, q + V(a * (r - .03), e * (r - .03), 0), .017, .014, wd, b, .006) for a, e in AROUND(8)]; [s.ball(q + V(a * r, e * r, 0), .012, br, b, .002) for a, e in AROUND(8, .39)]
        s.limb(c - V(0, 0, .30), c + V(0, 0, .30), .022, .022, ir, "chest")
    s.slab(V(-.08, .345, 0), V(.46, .045, .235), wd, "chest", bevel=.014); [s.slab(V(-.08 + x, .350, 0), V(.022, .054, .248), ir, "chest", bevel=.006) for x in (-.40, -.05, .38)]
    for z in (.20, -.20): s.slab(V(.10, .455, z), V(.17, .10, .026), wd, "chest", bevel=.02, R=rot((0, 0, 1), 8)); s.ball(V(.10, .555, z * 1.12), V(.045, .045, .022), br, "chest")
    o, R = V(.02, .56, 0), rot((0, 0, 1), -63); s.lathe(o, [(-.24, .05), (-.20, .135), (-.08, .162), (.10, .150), (.30, .118), (.40, .110), (.43, .150), (.50, .158), (.53, .135)], br, "prop", R=R); ax = R @ V(0, 1, 0); s.limb(o + ax * .36, o + ax * .60, .092, .092, br, "prop", .008, cut=True); s.ball(o + ax * .44, V(.085, .085, .085), em, "prop", .01); s.joints["hair"] = o
    for y in (-.10, .08, .26): s.lathe(o, [(y - .016, .174 - max(0, y) * .13), (y + .016, .172 - max(0, y) * .13)], ir, "prop", R=R, thick=.008)
    s.limb(o - ax * .24, o - ax * .30, .032, .046, ir, "prop"); s.slab(V(.375, .43, 0), V(.016, .10, .17), cl, "chest", bevel=.008); s.slab(V(.385, .43, 0), V(.014, .055, .055), br, "chest", R=rot((1, 0, 0), 45), bevel=.008)
    # the gunner: a stub of candle riding the tail
    base = len(s.parts); keep = dict(s.joints); wax = candle(s, t, .40, .74, .118, seed=8 + team, face=.60, fh=.22, drips=7); off = V(-.40, 0, 0)
    for p in s.parts[base:]:
        f0 = p["fn"]; p["fn"] = (lambda q, f0=f0: f0(q - off)); p["lo"] = p["lo"] + off; p["hi"] = p["hi"] + off
        if p["along"]: p["along"] = tuple(x + off for x in p["along"])
    s.joints["hair"] = s.joints["hair"] + off; s.lit = [(c + off, r, g) for c, r, g in s.lit]; [s.limb(V(-.37, .58, .11 * z), V(-.20, .55, .13 * z), .026, .022, wax, "chest", .015) for z in (1, -1)]; [s.ball(V(-.14 + i * .10, .418, -.13), .044, ir, "chest") for i in range(2)]
    return s, dict(voxel=.0078, faces=5200)

# ---------------------------------------------------------------- jungle
def boar():
    s = Creature(dict(hips=(0, .62, 0), head=(.52, .80, 0), skirt_b=(-.78, .84, 0), arm_r=(.34, .56, .22), arm_l=(.34, .56, -.22), leg_r=(-.44, .54, .20), leg_l=(-.44, .54, -.20), hair=(0, 1.2, 0)), BEAST)
    fur, dark, tusk, hoof, em, coal = s.mat((.30, .20, .145), HAIR), s.mat((.17, .125, .105), HAIR), s.mat((.88, .82, .68), STONE, rough=.45), s.mat((.10, .085, .08), LEATHER), s.mat((1.0, .36, .07), GLOW, glow=4.2), s.mat((.13, .11, .115), STONE)
    s.ball(V(.24, .80, 0), V(.44, .40, .335), fur, "chest", .10); s.ball(V(-.36, .74, 0), V(.42, .335, .290), fur, "chest", .12); s.ball(V(.22, 1.03, 0), V(.33, .20, .17), fur, "chest", .10); s.limb(V(.42, .82, 0), V(.74, .72, 0), .27, .205, fur, "head", .10, bone2=None)
    s.limb(V(.72, .74, 0), V(1.06, .60, 0), .170, .108, fur, "head", .06); s.ball(V(1.115, .592, 0), V(.040, .092, .100), hoof, "head", .01); [s.ball(V(1.155, .592, .040 * z), V(.03, .026, .018), hoof, "head", .006, cut=True) for z in (1, -1)]; s.limb(V(.86, .54, 0), V(1.03, .49, 0), .075, .050, fur, "head", .03)
    for z in (1, -1):
        s.ball(V(.80, .845, .125 * z), V(.050, .036, .036), fur, "head", .02, cut=True); s.ball(V(.792, .842, .118 * z), .030, em, "head", .003); s.limb(V(.74, .90, .06 * z), V(.88, .885, .135 * z), .036, .026, dark, "head", .02); s.limb(V(.62, .93, .16 * z), V(.52, 1.12, .27 * z), .062, .012, fur, "head", .02, flat=(1, 1, 1.0))
        P = [V(.94, .52, .100 * z), V(1.04, .52, .215 * z), V(1.13, .62, .260 * z), V(1.15, .78, .235 * z)]; [s.limb(P[i], P[i + 1], .044 - i * .012, .034 - i * .012 if i < 2 else .004, tusk, "head", .012) for i in range(3)]; s.limb(V(1.0, .60, .115 * z), V(1.06, .72, .170 * z), .024, .004, tusk, "head", .01)
        for b, x, y, r in (("arm_", .34, .60, .150), ("leg_", -.44, .58, .165)):
            q = b + ("r" if z > 0 else "l"); k = 1 if b == "arm_" else -1; s.limb(V(x, y, .20 * z), V(x + .02 * k, .32, .215 * z), r, .082, fur, q, .07); s.limb(V(x + .02 * k, .32, .215 * z), V(x - .01, .10, .215 * z), .074, .056, dark, q, .04); s.ball(V(x + .025, .055, .215 * z), V(.085, .06, .068), hoof, q, .01); s.slab(V(x + .085, .045, .215 * z), V(.05, .05, .007), hoof, q, cut=True, bevel=.004)
    for i in range(11):                                                                                                                                         # coal plates with fire between them
        x = .50 - i * .115; y = 1.205 - .75 * max(0, abs(x - .20) - .12) ** 1.35; L = .26 * np.exp(-((x - .16) / .42) ** 2) + .07; s.limb(V(x, y - .06, 0), V(x - .10, y + L, .02 * np.sin(i * 2.1)), .062, .010, coal, "chest", .01, flat=(1, 1, .72)); s.ball(V(x - .055, y - .012, 0), V(.055, .040, .048), em, "chest", .012)
        for z in (1, -1): s.limb(V(x, y - .10, .10 * z), V(x - .10, y + L * .35, .17 * z), .042, .007, dark, "chest", .02)
    for i in range(16): a = i * 2.4; x = -.62 + (i % 8) * .13; z = (1 if i % 2 else -1) * (.24 + .05 * np.sin(a)); s.limb(V(x, .78 + .08 * np.sin(a * 1.3), z), V(x - .13, .60 + .06 * np.sin(a), z * 1.12), .055, .008, fur if i % 3 else dark, "chest", .035)
    s.limb(V(-.76, .84, 0), V(-.90, .72, .03), .030, .018, dark, "skirt_b", .02); s.ball(V(-.915, .67, .03), V(.030, .065, .030), dark, "skirt_b", .02); return s, dict(voxel=.0125, faces=8500)
def toad():
    s = Creature(dict(hips=(0, .4, 0), head=(.30, .52, 0), arm_r=(.32, .36, .34), arm_l=(.32, .36, -.34), leg_r=(-.34, .34, .40), leg_l=(-.34, .34, -.40), hair=(0, 1.1, 0)), BEAST)
    sk, belly, wart, eye, pup, cap, stem, lily = s.mat((.25, .36, .14), LEATHER, rough=.36), s.mat((.70, .68, .42), LEATHER, rough=.42), s.mat((.46, 1.0, .50), GLOW, glow=2.6), s.mat((1.0, .72, .16), GLOW, glow=1.5), s.mat((.03, .03, .03), LEATHER, rough=.2), s.mat((.62, .16, .10), LEATHER, rough=.4), s.mat((.84, .78, .64), STONE), s.mat((.17, .40, .15), CLOTH)
    s.ball(V(-.08, .50, 0), V(.62, .40, .52), sk, "chest", .10); s.ball(V(.34, .52, 0), V(.36, .29, .46), sk, "head", .12); s.ball(V(.28, .32, 0), V(.40, .24, .42), belly, "head", .08); s.ball(V(-.06, .30, 0), V(.52, .24, .46), belly, "chest", .08)
    P = [V(.36, .47, .455), V(.60, .455, .30), V(.705, .47, 0), V(.60, .455, -.30), V(.36, .47, -.455)]; [s.limb(P[i], P[i + 1], .022, .022, sk, "head", .014, cut=True) for i in range(4)]; [s.ball(V(.675, .62, .055 * z), .013, sk, "head", .008, cut=True) for z in (1, -1)]
    for z in (1, -1):
        s.ball(V(.30, .80, .250 * z), V(.155, .150, .135), sk, "head", .06); s.ball(V(.350, .835, .285 * z), .110, eye, "head", .003); s.slab(V(.418, .850, .322 * z), V(.05, .020, .062), pup, "head", R=rot((0, 1, 0), -36 * z), bevel=.018); s.ball(V(.31, .905, .262 * z), V(.145, .055, .130), sk, "head", .02, rot((0, 0, 1), -8))
        q = "r" if z > 0 else "l"; s.limb(V(.30, .38, .36 * z), V(.36, .20, .52 * z), .115, .075, sk, "arm_" + q, .05); s.limb(V(.36, .20, .52 * z), V(.44, .06, .48 * z), .070, .050, sk, "arm_" + q, .03); [s.limb(V(.44, .045, .48 * z), V(.60 - abs(i) * .03, .030, (.48 + i * .085) * z), .034, .026, sk, "arm_" + q, .02) or s.ball(V(.60 - abs(i) * .03, .034, (.48 + i * .085) * z), .034, sk, "arm_" + q, .01) for i in (-1, 0, 1)]
        s.ball(V(-.34, .36, .46 * z), V(.32, .235, .155), sk, "leg_" + q, .07, rot((0, 0, 1), 24)); s.limb(V(-.10, .26, .54 * z), V(-.42, .09, .60 * z), .095, .062, sk, "leg_" + q, .04); s.limb(V(-.42, .07, .60 * z), V(-.10, .050, .66 * z), .056, .046, sk, "leg_" + q, .03); [s.limb(V(-.12, .045, .66 * z), V(.08 - abs(i) * .03, .030, (.66 + i * .085) * z), .034, .026, sk, "leg_" + q, .02) for i in (-1, 0, 1)]
    g = np.random.default_rng(3)
    for i in range(30):
        a, r = g.uniform(0, 6.28), g.uniform(.15, .95); x, z = -.12 + np.cos(a) * r * .52, np.sin(a) * r * .46; y = .50 + .40 * np.sqrt(max(0, 1 - ((x + .08) / .62) ** 2 - (z / .52) ** 2)); R = g.uniform(.022, .050); s.ball(V(x, y, z), V(R * 1.2, R, R * 1.2), wart if i % 4 == 0 else sk, "chest", .025 if i % 4 else .004)
    for x, z, h, r in ((-.30, .10, .20, .115), (-.42, -.06, .14, .085), (-.20, -.13, .11, .070)): y = .86; s.limb(V(x, y - .06, z), V(x - .02, y + h, z), .030, .024, stem, "chest", .01); s.lathe(V(x - .02, y + h - .02, z), [(0, r), (.030, r * .92), (.075, r * .55), (.095, .01)], cap, "chest"); [s.ball(V(x - .02 + a * r * .62, y + h + .040, z + b * r * .62), V(.014, .010, .014), stem, "chest", .002) for a, b in AROUND(5, x * 9)]
    s.lathe(V(.02, .905, .06), [(0, .20), (.012, .19)], lily, "chest", R=rot((1, 0, 0), 10), open_front=.25); return s, dict(voxel=.0115, faces=8500)
def shell():
    s = Creature(dict(hips=(0, .5, 0), head=(.62, .46, 0), arm_r=(.44, .36, .42), arm_l=(.44, .36, -.42), leg_r=(-.48, .36, .42), leg_l=(-.48, .36, -.42), skirt_b=(-.80, .34, 0), hair=(-.06, 1.42, 0)), BEAST)
    hide, sh, rim, st, em, moss = s.mat((.45, .39, .28), LEATHER), s.mat((.34, .36, .33), STONE), s.mat((.50, .46, .37), STONE), s.mat((.62, .59, .52), STONE), s.mat((.40, .85, 1.0), GLOW, glow=3.4), s.mat((.17, .29, .08), CLOTH)
    s.ball(V(-.04, .44, 0), V(.78, .60, .66), sh, "chest", .02); s.slab(V(0, .10, 0), V(1.2, .26, 1.2), sh, "chest", .03, cut=True); s.ring(V(-.04, .42, 0), .685, .070, rim, "chest", squash=(1.13, .96)); s.ball(V(-.02, .34, 0), V(.68, .13, .56), hide, "chest", .04)
    for i in range(7): x = -.56 + i * .175; s.limb(V(x, .55, -.70), V(x, 1.10, 0), .016, .020, sh, "chest", .014, cut=True) if False else None
    for rr, n, o in ((.33, 6, .0), (.62, 10, .3)):
        for a, b in AROUND(n, o): y = .44 + .60 * np.sqrt(max(0, 1 - rr * rr)); c = V(-.04 + a * .78 * rr, y - .02, b * .66 * rr); s.ball(c, V(.165, .115, .150) * (1.0 if rr < .5 else .92), sh, "chest", .012)
    s.ball(V(-.04, 1.02, 0), V(.17, .085, .15), sh, "chest", .012); [s.slab(V(-.04 + a * .775, .435, b * .655), V(.075, .055, .10), rim, "chest", R=rot((0, 1, 0), -np.degrees(np.arctan2(b, a))), bevel=.03) for a, b in AROUND(16)]
    s.limb(V(.58, .42, 0), V(.92, .54, 0), .165, .130, hide, "head", .06); s.ball(V(1.02, .57, 0), V(.185, .135, .140), hide, "head", .05); s.limb(V(1.12, .575, 0), V(1.215, .510, 0), .070, .018, rim, "head", .02); s.limb(V(1.20, .515, .085), V(1.20, .515, -.085), .012, .012, hide, "head", .01, cut=True); s.ball(V(.98, .665, 0), V(.15, .05, .11), rim, "head", .02)
    for z in (1, -1):
        s.ball(V(1.095, .615, .098 * z), V(.038, .034, .032), hide, "head", .012, cut=True); s.ball(V(1.088, .612, .092 * z), .027, em, "head", .002)
        for b, x in (("arm_", .46), ("leg_", -.50)): q = b + ("r" if z > 0 else "l"); s.limb(V(x, .36, .40 * z), V(x + .04, .10, .54 * z), .165, .125, hide, q, .05); s.ball(V(x + .05, .065, .545 * z), V(.150, .070, .130), hide, q, .03); [s.ball(V(x + .165, .040, (.545 + i * .07) * z), V(.040, .032, .026), rim, q, .006) for i in (-1, 0, 1)]; [s.ball(V(x + .06 + a * .10, .24, .50 * z + b2 * .10), V(.035, .03, .035), hide, q, .012) for a, b2 in AROUND(6)]
    s.limb(V(-.74, .34, 0), V(-1.0, .20, .02), .085, .015, hide, "skirt_b", .04)
    # a forgotten wayside shrine still burning on its back
    b = V(-.06, 1.04, 0); s.slab(b + V(0, .02, 0), V(.20, .040, .17), st, "chest", bevel=.012); [s.slab(b + V(.115 * x, .175, .095 * z), V(.026, .13, .026), st, "chest", bevel=.008) for x in (1, -1) for z in (1, -1)]; s.slab(b + V(0, .315, 0), V(.185, .024, .155), st, "chest", bevel=.008); s.slab(b + V(0, .375, 0), V(.12, .045, .10), st, "chest", bevel=.03); s.ball(b + V(0, .44, 0), .032, st, "chest"); s.joints["hair"] = b + V(0, .05, 0); flame(s, b + V(0, .05, 0), .22, em)
    for i in range(12): a = i * 2.39; r = .20 + .40 * ((i * .618) % 1); x, z = -.04 + np.cos(a) * r, np.sin(a) * r * .85; y = .44 + .60 * np.sqrt(max(0, 1 - ((x + .04) / .78) ** 2 - (z / .66) ** 2)); s.ball(V(x, y + .01, z), V(.12, .045, .10), moss, "chest", .03)
    return s, dict(voxel=.0125, faces=8500)

# ---------------------------------------------------------------- bosses
def mire():
    s = Creature(dict(hips=(0, .35, 0), head=(.10, 1.36, 0), arm_r=(.04, 1.12, .34), arm_l=(.04, 1.12, -.34), fore_r=(.10, .80, .42), fore_l=(.10, .80, -.42), cape1=(-.10, 1.50, 0), hair=(0, 9, 0), skirt_f=(0, .5, 0)), dict(PEOPLE, arm_r=REACH, arm_l=REACH, hand_r=(REACH, "arm_r"), hand_l=(REACH, "arm_l"), fore_r=OFF, fore_l=OFF, hair=CLOTHS), size=2.1)
    mud, bark, lily, moss, eye, pet, gold, reed = s.mat((.145, .165, .115), LEATHER, rough=.30), s.mat((.25, .185, .125), WOOD), s.mat((.16, .38, .13), CLOTH, rough=.45), s.mat((.19, .30, .08), HAIR), s.mat((.60, 1.0, .40), GLOW, glow=4.5), s.mat((.95, .56, .74), CLOTH), s.mat((1.0, .80, .30), GLOW, glow=1.6), s.mat((.55, .43, .20), WOOD)
    s.lathe(V(0, 0, 0), [(0, .82), (.10, .70), (.30, .52), (.55, .37), (.80, .28)], mud, "root", folds=11, amp=.075, bone2=["chest"]); s.ball(V(.02, .86, 0), V(.23, .28, .25), mud, "chest", .10); s.ball(V(.04, 1.10, 0), V(.215, .20, .30), mud, "chest", .10); s.limb(V(.04, 1.15, .28), V(.04, 1.15, -.28), .11, .11, mud, "chest", .08); s.limb(V(.03, 1.18, 0), V(.09, 1.36, 0), .10, .085, mud, "head", .06)
    g = np.random.default_rng(11)
    for i in range(18): a = i * 2 * np.pi / 18 + g.uniform(-.1, .1); c = V(np.cos(a), 0, np.sin(a)); s.limb(c * .30 + V(0, .74 + g.uniform(-.1, .1), 0), c * (.52 + .1 * g.random()) + V(0, .30, 0), .030, .038, bark, "root", .02); s.limb(c * .54 + V(0, .30, 0), c * g.uniform(.80, 1.02) + V(0, .02, 0) + V(-c[2], 0, c[0]) * g.uniform(-.2, .2), .038, .014, bark, "root", .03)
    H = V(.12, 1.46, 0); s.ball(H, V(.155, .185, .150), bark, "head", .05); s.ball(H + V(.115, -.015, 0), V(.085, .125, .098), bark, "head", .03, cut=True); s.ball(H + V(.02, -.02, 0), V(.10, .13, .10), s.mat((.03, .04, .03), LEATHER), "head", .01)
    for y, z, r in ((.040, .046, .026), (.040, -.046, .026), (-.030, 0, .021)): s.ball(H + V(.112, y, z), V(r * .7, r, r), eye, "head", .002)
    for i in range(9): a = (i / 8 - .5) * 2.7; o = H + V(-.02 + .06 * np.cos(a), .13, .13 * np.sin(a)); e = o + V(-.10 * (1 - abs(a) * .3) - .04, .30 - .07 * abs(a), .22 * np.sin(a)); s.limb(o, (o + e) / 2 + V(0, .04, 0), .030, .022, bark, "head", .015); s.limb((o + e) / 2 + V(0, .04, 0), e, .022, .006, bark, "head", .01)                       # branch crown
    for i in range(15): a = np.pi + (i / 14 - .5) * 4.0; o = H + V(np.cos(a) * .13, .07, np.sin(a) * .14); L = g.uniform(.40, .78); m = o + V(np.cos(a) * .10, -L * .45, np.sin(a) * .11); s.limb(o, m, .034, .026, moss, "cape1", .02); s.limb(m, m + V(np.cos(a) * .02, -L * .55, .03 * np.sin(i * 2.2)), .026, .005, moss, "cape1", .015)
    def pad(c, r, R, b, bloom=False):
        s.lathe(c, [(-.006, r), (.006, r * .97)], lily, b, R=R, open_front=.22); [s.limb(c, c + R @ V(a * r * .9, .010, z * r * .9), .007, .004, lily, b, .006) for a, z in AROUND(7, .4)]
        if bloom:
            for k, (n, rr, up) in enumerate(((7, .090, .035), (6, .060, .070))): [s.ball(c + R @ V(a * rr, up, z * rr), V(.045, .013, .024), pet, b, .006, R @ rot((0, 1, 0), -np.degrees(np.arctan2(z, a))) @ rot((0, 0, 1), 34 + 22 * k)) for a, z in AROUND(n, k * .4)]
            s.ball(c + R @ V(0, .045, 0), .024, gold, b, .004)
    pad(V(.02, 1.285, .33), .20, rot((1, 0, 0), 26) @ rot((0, 0, 1), 6), "chest", True); pad(V(.0, 1.285, -.34), .19, rot((1, 0, 0), -28), "chest"); pad(V(-.17, 1.18, .10), .19, rot((0, 0, 1), 58), "chest"); pad(V(-.13, 1.67, -.02), .19, rot((0, 0, 1), 20), "head", True)
    for i, (a, r, y) in enumerate(((.5, .62, .24), (1.7, .66, .20), (2.9, .64, .24), (4.0, .66, .20), (5.3, .60, .26), (.0, .80, .09), (2.3, .84, .08), (4.7, .82, .08))): pad(V(np.cos(a) * r, y, np.sin(a) * r), .15 + .02 * (i % 3), rot((0, 0, 1), -np.cos(a) * 30) @ rot((1, 0, 0), np.sin(a) * 30), "root", i % 3 == 0)
    for z, q in ((1, "r"), (-1, "l")):
        P = [V(.04, 1.13, .33 * z), V(.20, .93, .58 * z), V(.56, .74, .60 * z), V(.72, .70, .58 * z)]; s.limb(P[0], P[1], .098, .072, mud, "arm_" + q, .05); s.limb(P[1], P[2], .070, .088, mud, "arm_" + q, .04); s.ball(P[3] - V(.06, 0, 0), V(.12, .075, .105), mud, "arm_" + q, .04)
        for j in range(4): o = P[3] + V(.02, .0, (j - 1.5) * .055 * z); k1 = o + V(.12, .03, (j - 1.5) * .025 * z); s.limb(o, k1, .034, .028, bark, "arm_" + q, .02); s.limb(k1, k1 + V(.10, -.13, 0), .027, .005, bark, "arm_" + q, .01)
        for t in np.linspace(.1, .95, 6): o = P[1] * (1 - t) + P[2] * t; s.limb(o + V(0, .05, 0), o + V(-.03, -.22 - .07 * np.sin(t * 9), .02 * z), .022, .004, moss, "arm_" + q, .012)
        P = [V(.12, .93, .22 * z), V(.30, .78, .36 * z), V(.46, .92, .22 * z)]; s.limb(P[0], P[1], .055, .040, mud, "fore_" + q, .04); s.limb(P[1], P[2], .040, .032, mud, "fore_" + q, .02); [s.limb(P[2], P[2] + V(.07, .05 - j * .03, (-.03 + j * .02) * z), .018, .005, bark, "fore_" + q, .01) for j in range(4)]
    for i in range(9): a = i * 2.4 + .3; r = .74 + .16 * ((i * .618) % 1); o = V(np.cos(a) * r, 0, np.sin(a) * r); L = g.uniform(.45, .8); s.limb(o, o + V(.03 * np.cos(a), L, .03 * np.sin(a)), .010, .007, moss, "skirt_f", .004); s.limb(o + V(.03 * np.cos(a), L - .02, .03 * np.sin(a)), o + V(.032 * np.cos(a), L + .13, .032 * np.sin(a)), .024, .022, reed, "skirt_f")
    return s, dict(voxel=.0120, faces=24000)
def king():
    s = Creature(dict(hips=(0, .92, 0), chest=(0, 1.2, 0), head=(.05, 1.66, 0), arm_r=(0, 1.46, .36), arm_l=(0, 1.46, -.36), leg_r=(0, .86, .15), leg_l=(0, .86, -.15), cape1=(-.18, 1.50, 0), skirt_f=(0, .90, 0), hair=(.04, 2.0, 0)), size=2.15)
    soot, robe, iron, bone, cold, wax, gold = s.mat((.115, .105, .125), LEATHER, rough=.62), s.mat((.105, .095, .165), CLOTH), s.mat((.25, .26, .32), METAL, rough=.42), s.mat((.50, .48, .50), STONE, rough=.6), s.mat((.42, .74, 1.0), GLOW, glow=5.0), s.mat((.20, .185, .225), WAX, rough=.34), s.mat((.50, .42, .28), METAL, rough=.5)
    for z, q in ((1, "r"), (-1, "l")): s.limb(V(0, .90, .14 * z), V(.05, .48, .17 * z), .13, .095, soot, "leg_" + q, .05); s.limb(V(.05, .48, .17 * z), V(0, .10, .18 * z), .088, .070, iron, "leg_" + q, .03); s.ball(V(.055, .49, .17 * z), V(.075, .095, .085), iron, "leg_" + q, .01); s.limb(V(0, .075, .18 * z), V(.17, .055, .195 * z), .078, .060, iron, "leg_" + q, .03); s.ring(V(.01, .22, .178 * z), .085, .014, gold, "leg_" + q)
    s.ball(V(0, .96, 0), V(.17, .16, .21), soot, "hips", .08); s.ball(V(0, 1.32, 0), V(.215, .26, .30), soot, "chest", .08); s.ball(V(.02, 1.08, 0), V(.15, .20, .19), soot, "spine", .08); s.limb(V(0, 1.47, .33), V(0, 1.47, -.33), .125, .125, soot, "chest", .06)
    s.ball(V(.17, 1.25, 0), V(.16, .22, .185), soot, "chest", .03, cut=True); s.ball(V(.03, 1.25, 0), V(.115, .17, .145), cold, "chest", .02)                                                             # hollow chest, one cold coal left
    for i in range(5): y = 1.40 - i * .072; [s.limb(V(.225 - i * .008, y - .02, .012 * z), V(.17, y, .155 * z), .017, .020, bone, "chest", .008) or s.limb(V(.17, y, .155 * z), V(.03, y + .035, .235 * z), .020, .022, bone, "chest", .01) for z in (1, -1)]
    s.limb(V(.225, 1.43, 0), V(.195, 1.08, 0), .022, .016, bone, "chest", .012); s.lathe(V(0, .28, 0), [(0, .40), (.30, .30), (.60, .225), (.70, .215)], robe, "chest", thick=.016, folds=9, amp=.055, open_front=.42, bone2=["skirt_f"]); s.lathe(V(0, .93, 0), [(-.045, .235), (.045, .228)], iron, "hips", thick=.016); s.slab(V(.235, .93, 0), V(.022, .062, .075), gold, "hips", bevel=.02); s.ball(V(.258, .93, 0), V(.014, .032, .032), cold, "hips", .003)
    s.lathe(V(-.05, .12, 0), [(0, .54), (.45, .42), (.95, .33), (1.36, .27)], robe, "chest", thick=.018, folds=10, amp=.075, open_front=1.75, bone2=["cape1", "cape2"]); g = np.random.default_rng(4)
    for i in range(16): a = 1.9 + i / 15 * 2.5; o = V(-.05 + np.cos(a) * .56, .16, np.sin(a) * .56); s.ball(o, V(.05, g.uniform(.06, .16), .05), robe, "cape1", .03, cut=True)
    for z, q in ((1, "r"), (-1, "l")):
        for i in range(3): s.ball(V(-.01, 1.545 - i * .070, (.375 + i * .040) * z), V(.165 - i * .012, .080, .135 - i * .010), iron, "arm_" + q if i else "chest", .006); s.ring(V(-.01, 1.505 - i * .070, (.385 + i * .040) * z), .150 - i * .010, .010, gold, "arm_" + q if i else "chest", R=rot((1, 0, 0), 20 * z))
        [s.limb(V(-.02 + d, 1.60, (.36 + e) * z), V(-.05 + d * 1.6, 1.78 - abs(d) * .7, (.44 + e * 2.0) * z), .032, .004, iron, "chest", .01) for d, e in ((0, .02), (.09, .0), (-.10, .0))]
        h = V(.32, .98, .52 * z); e = V(.03, 1.13, .56 * z); s.limb(V(0, 1.44, .40 * z), e, .092, .070, soot, "arm_" + q, .03); s.limb(e, h, .072, .058, iron, "arm_" + q, .02); s.ring(e + (h - e) * .2, .080, .013, gold, "arm_" + q, R=rot((0, 0, 1), 62)); s.ball(h + V(.03, 0, 0), V(.060, .055, .055), iron, "arm_" + q, .02)
        [s.limb(h + V(.06, .035 - j * .024, 0), h + V(.115, .02 - j * .026, -.045 * z), .019, .010, iron, "arm_" + q, .008) for j in range(4)]
    H = V(.06, 1.72, 0); s.limb(V(0, 1.55, 0), H, .085, .080, soot, "head", .04); s.ball(H + V(0, .04, 0), V(.125, .135, .112), bone, "head", .03); s.ball(H + V(.06, -.055, 0), V(.075, .085, .075), bone, "head", .03); [s.ball(H + V(.112, .035, .044 * z), V(.040, .030, .028), bone, "head", .008, rot((1, 0, 0), 18 * z), cut=True) or s.ball(H + V(.088, .032, .042 * z), .019, cold, "head", .002) for z in (1, -1)]; s.ball(H + V(.128, -.022, 0), V(.022, .026, .013), bone, "head", .006, cut=True); [s.slab(H + V(.128, -.075, z), V(.012, .017, .0045), bone, "head", bevel=.003, cut=True) for z in (-.036, -.018, 0, .018, .036)]
    for i in range(11): a = (i / 10 - .5) * 2.3; o = H + V(.050 + .058 * np.cos(a), -.095, .078 * np.sin(a)); L = .42 - .13 * abs(a) + .05 * np.sin(i * 2.7); s.limb(o, o + V(.035, -L * .6, 0), .026, .020, wax, "head", .02); s.limb(o + V(.035, -L * .6, 0), o + V(.03, -L, 0), .020, .008, wax, "head", .012); s.ball(o + V(.03, -L, 0), V(.012, .020, .012), wax, "head", .008)     # beard of cold wax
    s.lathe(H + V(-.005, .085, 0), [(0, .140), (.075, .152)], gold, "head", thick=.013); s.ring(H + V(-.005, .088, 0), .143, .013, gold, "head")
    for i, (a, b) in enumerate(AROUND(9)):                                                                                                                                                        # crown of dead candles; a few still burn cold
        o = H + V(-.005 + a * .150, .14, b * .150); L = (.24, .13, .19)[i % 3]; s.limb(o, o + V(a * .02, L, b * .02), .029, .025, wax, "head", .008); s.ring(o + V(a * .02, L, b * .02), .017, .009, wax, "head", .006); [s.limb(o + V(np.cos(j * 2.2) * .026, L * .95, np.sin(j * 2.2) * .026), o + V(np.cos(j * 2.2) * .031, L * (.55 - .15 * j), np.sin(j * 2.2) * .031), .010, .008, wax, "head", .008) for j in range(3)]
        if i % 3 != 1: flame(s, o + V(a * .02, L + .005, b * .02), .15, cold, bone="hair")
    s.joints["hair"] = H + V(0, .30, 0); h = V(.36, .98, .50); R = rot((0, 0, 1), -7); up = R @ V(0, 1, 0); s.limb(h - up * .78, h + up * .98, .026, .024, iron, "arm_r"); [s.ring(h + up * y, .028, .012, gold, "arm_r", R=R) for y in (-.70, -.18, .16, .60, .88)]
    c = h + up * .86; s.lathe(c, [(0, .250), (.035, .240), (.12, .180), (.26, .105), (.40, .050), (.47, .022)], iron, "arm_r", R=R, thick=.022); s.lathe(c, [(-.02, .268), (.020, .262)], gold, "arm_r", R=R, thick=.014); s.ball(c + up * .06, V(.12, .09, .12), cold, "arm_r", .01); s.ball(c + up * .49, .032, gold, "arm_r"); [s.limb(c + R @ V(a * .255, 0, b * .255), c + R @ V(a * .33, -.075, b * .33), .024, .004, iron, "arm_r", .008) for a, b in AROUND(8)]              # the great snuffer
    p = V(.33, .93, -.50)
    for i in range(8): s.ring(p + V(.02 * np.sin(i), -.045 * i, 0), .026, .008, iron, "arm_l", R=rot((0, 1, 0), 90 * (i % 2)) @ rot((1, 0, 0), 90))
    L = p + V(0, -.45, 0); s.lathe(L, [(-.13, .062), (.0, .072), (.03, .078)], iron, "arm_l", thick=.007); [s.slab(L + V(a * .066, -.05, b * .066), V(.008, .075, .008), iron, "arm_l", bevel=.003) for a, b in AROUND(6)]; s.lathe(L, [(.02, .085), (.07, .035), (.085, .01)], iron, "arm_l"); return s, dict(voxel=.0108, faces=26000)

# ---------------------------------------------------------------- buildings
def tower(team):
    t = T[team]; s = Creature(dict(hips=(0, 5, 0), cape1=(0, 1.22, 0), hair=(0, 1.62, 0)), size=2.6, floor=-.01); st, tr, br, rf, cl, fl, win, wd = s.mat(t["stone"], STONE), s.mat(t["stone2"], STONE), s.mat(t["metal"], METAL), s.mat(t["roof"], METAL if team == 0 else STONE, rough=.55, metal=.35), s.mat(t["cloth"], CLOTH), s.mat(t["flame"], GLOW, glow=6.0), s.mat(t["core"], GLOW, glow=2.4), s.mat(t["dark"], WOOD)
    octagon(s, -.02, .085, .60, tr); octagon(s, .085, .165, .52, st); s.lathe(V(0, .15, 0), [(0, .425), (.10, .385), (.55, .295), (1.02, .255), (1.08, .27)], st, "root"); s.masonry = {0: (.098, 15, .33), 1: (.105, 12, .5)}
    for a, b in AROUND(4, .785): R = rot((0, 1, 0), -np.degrees(np.arctan2(b, a))); s.slab(V(a * .42, .34, b * .42), V(.085, .26, .062), tr, "root", R=R, bevel=.02); s.slab(V(a * .375, .60, b * .375), V(.075, .13, .050), tr, "root", R=R @ rot((0, 0, 1), 20), bevel=.02); s.limb(V(a * .41, .62, b * .41), V(a * .41, .73, b * .41), .030, .004, br, "root", .01)
    for y, r in ((.52, .335), (.86, .292)): s.ring(V(0, y, 0), r, .026, tr, "root", .012)
    s.slab(V(.40, .29, 0), V(.055, .155, .098), tr, "root", bevel=.012); s.ball(V(.40, .445, 0), V(.055, .085, .098), tr, "root", .012); s.slab(V(.445, .265, 0), V(.03, .125, .064), tr, "root", bevel=.004, cut=True); s.ball(V(.445, .385, 0), V(.03, .064, .064), tr, "root", .004, cut=True); s.slab(V(.425, .27, 0), V(.010, .125, .062), wd, "root", bevel=.004); s.ball(V(.425, .385, 0), V(.010, .06, .060), win, "root", .003)
    for a, b in AROUND(4, 1.57): R = rot((0, 1, 0), -np.degrees(np.arctan2(b, a))); [s.slab(V(a * r, y, b * r), V(.05, .062, .022), st, "root", R=R, bevel=.012, cut=True) or s.slab(V(a * (r - .035), y, b * (r - .035)), V(.012, .058, .019), win, "root", R=R, bevel=.006) for y, r in ((.69, .300),)]
    for a, b in AROUND(12): R = rot((0, 1, 0), -np.degrees(np.arctan2(b, a))); s.slab(V(a * .305, 1.175, b * .305), V(.070, .040, .026), tr, "root", R=R @ rot((0, 0, 1), 22), bevel=.012)
    octagon(s, 1.205, 1.275, .405, st); octagon(s, 1.275, 1.300, .430, tr); [s.slab(V(a * .385, 1.345, b * .385), V(.035, .050, .060), st, "root", R=rot((0, 1, 0), -np.degrees(np.arctan2(b, a))), bevel=.012) for a, b in AROUND(8, .3927)]
    s.lathe(V(0, 1.29, 0), [(0, .19), (.06, .16), (.10, .20), (.13, .215)], br, "root"); s.joints["hair"] = V(0, 1.41, 0); flame(s, V(0, 1.40, 0), .46, fl); s.ball(V(0, 1.53, 0), V(.155, .165, .155), fl, "hair", .08)
    for a, b in AROUND(8): P = [V(a * .30, 1.29, b * .30), V(a * .335, 1.50, b * .335), V(a * .29, 1.80, b * .29)]; s.limb(P[0], P[1], .017, .015, br, "root", .006); s.limb(P[1], P[2], .015, .015, br, "root", .006); s.ball(P[1], .023, br, "root", .004)
    [s.ring(V(0, y, 0), r, .012, br, "root") for y, r in ((1.50, .335), (1.80, .295))]
    if team == 0: s.lathe(V(0, 1.79, 0), [(0, .43), (.035, .40), (.13, .27), (.27, .13), (.38, .055), (.42, .03)], rf, "root"); s.limb(V(0, 2.18, 0), V(0, 2.40, 0), .018, .004, br, "root"); s.ball(V(0, 2.23, 0), .038, br, "root"); [s.limb(V(a * .425, 1.80, b * .425), V(a * .05, 2.19, b * .05), .017, .012, br, "root", .004) for a, b in AROUND(8)] ; s.ring(V(0, 1.80, 0), .425, .018, br, "root")
    else: s.lathe(V(0, 1.79, 0), [(0, .41), (.04, .36), (.22, .20), (.45, .09), (.62, .02)], rf, "root"); [s.limb(V(a * .37, 1.79, b * .37), V(a * .47, 2.05, b * .47), .038, .004, rf, "root", .01) for a, b in AROUND(8)]; s.limb(V(0, 2.36, 0), V(0, 2.56, 0), .016, .003, br, "root"); s.ring(V(0, 2.44, 0), .055, .010, br, "root", R=rot((0, 0, 1), 90)); s.ring(V(0, 1.80, 0), .405, .018, br, "root")
    for a, b in AROUND(2, 1.5708) + AROUND(1): R = rot((0, 1, 0), -np.degrees(np.arctan2(b, a))); o = V(a * .455, 1.215, b * .455); s.limb(o + R @ V(0, 0, .115), o - R @ V(0, 0, .115), .012, .012, br, "root"); s.slab(o + V(a * .004, -.235, b * .004), V(.009, .225, .092), cl, "cape1", R=R, bevel=.005); s.slab(o + V(a * .012, -.20, b * .012), V(.007, .042, .042), br, "cape1", R=R @ rot((1, 0, 0), 45), bevel=.004); s.slab(o + V(0, -.485, 0), V(.03, .055, .055), cl, "cape1", R=R @ rot((1, 0, 0), 45), bevel=.004, cut=True)
    s.lit = [(V(0, 1.50, 0), .22, .55)]; return s, dict(voxel=.0092, faces=46000)
def core(team):
    t = T[team]; s = Creature(dict(hips=(0, 5, 0), hair=(0, .62, 0)), size=3.6, floor=-.01); st, tr, br, rf, fl, sm = s.mat(t["stone"], STONE), s.mat(t["stone2"], STONE), s.mat(t["metal"], METAL), s.mat(t["roof"], METAL if team == 0 else STONE, rough=.5, metal=.35), s.mat(t["flame"], GLOW, glow=6.0), s.mat(t["core"], GLOW, glow=4.0)
    s.masonry = {0: (.10, 26, .7), 1: (.10, 22, .8)}; octagon(s, -.02, .10, .92, tr); octagon(s, .10, .20, .78, st); octagon(s, .20, .30, .64, tr); s.lathe(V(0, .29, 0), [(0, .47), (.05, .43), (.12, .36), (.20, .42), (.24, .45), (.28, .45)], st, "root"); s.lathe(V(0, .53, 0), [(0, .40), (.05, .36), (.09, .39)], br, "root")
    for i in range(3): s.slab(V(.80 - i * .13, .05 + i * .075, 0), V(.13, .05 + i * .075, .17), st, "root", bevel=.008)
    s.joints["hair"] = V(0, .62, 0); flame(s, V(0, .60, 0), .86, fl); s.ball(V(0, .84, 0), V(.265, .29, .265), fl, "hair", .10); [flame(s, V(a * .17, .60, b * .17), .48, fl) for a, b in AROUND(5, .5)]
    for i, (a, b) in enumerate(AROUND(8, .3927)):
        P = [V(a * .43, .53, b * .43), V(a * .53, .78, b * .53), V(a * .52, 1.06, b * .52), V(a * .38, 1.32, b * .38), V(a * .16, 1.47, b * .16)]; [s.limb(P[j], P[j + 1], .027, .025, br, "root", .012) for j in range(4)]; [s.ball(p, .036, br, "root", .008) for p in P[1:4]]; s.limb(P[2] + V(a * .02, 0, b * .02), P[2] + V(a * .13, .13, b * .13), .022, .004, br, "root", .01)
    [s.ring(V(0, y, 0), r, .017, br, "root") for y, r in ((.78, .53), (1.06, .52), (1.32, .38))]; s.lathe(V(0, 1.44, 0), [(0, .27), (.03, .25), (.12, .15), (.26, .06), (.32, .03)], rf, "root"); s.ring(V(0, 1.84, 0), .085, .018, br, "root", R=rot((0, 0, 1), 90)); s.limb(V(0, 1.70, 0), V(0, 1.78, 0), .022, .022, br, "root")
    for a, b in AROUND(4, .785): c = V(a * .80, .10, b * .80); s.slab(c + V(0, .07, 0), V(.068, .09, .068), tr, "root", bevel=.012); s.limb(c + V(0, .14, 0), c + V(0, .40, 0), .034, .028, st, "root", .01); s.lathe(c + V(0, .38, 0), [(0, .035), (.04, .072), (.07, .078)], br, "root", thick=.01); s.ball(c + V(0, .43, 0), V(.055, .03, .055), sm, "root", .01); s.limb(c + V(0, .44, 0), c + V(0, .60, 0), .045, .004, sm, "root", .03)
    s.lit = [(V(0, .85, 0), .30, .5)]; return s, dict(voxel=.0098, faces=52000)
def post(_=0):
    s = Creature(dict(hips=(0, 5, 0), hair=(.0, 2.02, 0), cape1=(0, 2.3, 0)), floor=-.03); st, wd, ir, fl, rp, ms = s.mat((.52, .50, .46), STONE), s.mat((.30, .20, .125), WOOD), s.mat((.30, .27, .24), METAL), s.mat((1.0, 1.0, 1.0), GLOW, glow=5.0), s.mat((.62, .52, .34), CLOTH), s.mat((.18, .30, .08), CLOTH)
    g = np.random.default_rng(2); [s.ball(V(a * .34, .08, b * .34), V(.19, g.uniform(.12, .22), .17), st, "root", .02, rot((0, 1, 0), g.uniform(0, 90))) for a, b in AROUND(7)]; s.lathe(V(0, 0, 0), [(0, .36), (.16, .32), (.26, .20)], st, "root", .04); [s.ball(V(a * .33, .24, b * .33), V(.13, .035, .11), ms, "root", .03) for a, b in AROUND(4, .4)]
    P = [V(-.30, .18, 0), V(-.36, .90, .03), V(-.30, 1.60, -.02), V(-.38, 2.30, .0), V(-.20, 2.66, 0), V(.02, 2.70, 0)]; [s.limb(P[i], P[i + 1], (.092, .076, .066, .056, .046, .034)[i], (.076, .066, .056, .046, .034)[i], wd, "root", .03) for i in range(5)]; [s.ring(P[2] + V(-.01 * i, -.16 + i * .036, 0), .070, .019, rp, "root", R=rot((0, 0, 1), 6 * (-1) ** i)) for i in range(8)]; s.limb(P[3], P[3] + V(-.16, .18, .05), .034, .008, wd, "root", .02); s.limb(P[1], P[1] + V(-.13, .13, -.08), .032, .010, wd, "root", .02)
    [s.ring(V(.02, 2.655 - i * .042, 0), .022, .007, ir, "root", R=rot((0, 1, 0), 90 * (i % 2)) @ rot((1, 0, 0), 90)) for i in range(4)]; c = V(.02, 1.92, 0); s.lathe(c, [(-.02, .175), (.03, .20), (.05, .185)], ir, "root"); s.lathe(c, [(.44, .235), (.47, .215), (.55, .10), (.61, .035)], ir, "root"); [s.limb(c + V(a * .178, .03, b * .178), c + V(a * .195, .45, b * .195), .013, .013, ir, "root") for a, b in AROUND(6)]; s.ring(c + V(0, .24, 0), .188, .009, ir, "root"); s.joints["hair"] = c + V(0, .07, 0); flame(s, c + V(0, .06, 0), .34, fl); s.ball(c + V(0, .14, 0), V(.095, .10, .095), fl, "hair", .05)
    return s, dict(voxel=.0105, faces=6000)

# ---------------------------------------------------------------- things that fly (pointing along +X, about one unit long)
def p_wheel(_=0):
    s = Creature({}, size=1.0, floor=-9); st, ir, wd = s.mat((.62, .59, .53), STONE), s.mat((.36, .34, .36), METAL), s.mat((.34, .22, .13), WOOD); X = rot((1, 0, 0), 90); s.lathe(V(0, 0, 0), [(-.20, .90), (-.16, .98), (.16, .98), (.20, .90)], st, "root", R=X); s.lathe(V(0, 0, 0), [(-.24, .30), (.24, .30)], wd, "root", R=X); s.ring(V(0, 0, 0), .97, .035, ir, "root", R=X)
    for z in (1, -1): s.ring(V(0, 0, .21 * z), .31, .035, ir, "root", R=X); [s.limb(V(a * .38, b * .38, .215 * z), V(np.cos(np.arctan2(b, a) + .30) * .88, np.sin(np.arctan2(b, a) + .30) * .88, .215 * z), .024, .024, st, "root", .01, cut=True) for a, b in AROUND(12)]
    return s, dict(voxel=.018, faces=3200)
def p_arrow(_=0):
    s = Creature({}, floor=-9); wd, st, fe = s.mat((.42, .28, .16), WOOD), s.mat((.62, .63, .68), METAL), s.mat((.80, .16, .10), CLOTH); s.limb(V(-.55, 0, 0), V(.42, 0, 0), .020, .020, wd, "root"); s.limb(V(.40, 0, 0), V(.68, 0, 0), .060, .004, st, "root", flat=(1, 1, 2.0)); s.ring(V(.40, 0, 0), .022, .010, st, "root", R=rot((0, 0, 1), 90)); [s.slab(V(-.44, .058 * a, .058 * b), V(.12, .045, .006), fe, "root", R=rot((1, 0, 0), np.degrees(np.arctan2(b, a))), bevel=.005) for a, b in AROUND(3)]; return s, dict(voxel=.009, faces=900)
def p_dart(_=0):
    s = Creature({}, floor=-9); th, gr = s.mat((.52, .13, .20), LEATHER), s.mat((.24, .42, .12), CLOTH); s.limb(V(-.35, 0, 0), V(.60, 0, 0), .075, .006, th, "root"); [s.limb(V(-.20 + i * .16, 0, 0), V(-.36 + i * .16, .13 * np.cos(i * 2.2), .13 * np.sin(i * 2.2)), .034, .004, th, "root", .02) for i in range(5)]; [s.ball(V(-.42, .07 * a, .07 * b), V(.15, .030, .055), gr, "root", .01, rot((1, 0, 0), np.degrees(np.arctan2(b, a)))) for a, b in AROUND(4)]; return s, dict(voxel=.009, faces=1100)
def p_harpoon(_=0):
    s = Creature({}, floor=-9); wd, ir, br, em = s.mat((.38, .25, .14), WOOD), s.mat((.34, .34, .38), METAL), s.mat(BRASS2, METAL), s.mat((1.0, .56, .14), GLOW, glow=5.0); s.limb(V(-.75, 0, 0), V(.45, 0, 0), .032, .030, wd, "root"); s.limb(V(.40, 0, 0), V(.82, 0, 0), .050, .004, ir, "root"); [s.limb(V(.66, 0, 0), V(.46, .15 * a, .15 * b), .026, .005, ir, "root", .01) for a, b in AROUND(3)]; s.ring(V(.42, 0, 0), .040, .016, br, "root", R=rot((0, 0, 1), 90)); s.ball(V(.0, -.12, 0), V(.08, .10, .08), em, "root"); [s.ring(V(.0, y, 0), .072, .012, br, "root") for y in (-.05, -.20)]; [s.limb(V(a * .075, -.04, b * .075), V(a * .075, -.21, b * .075), .010, .010, br, "root") for a, b in AROUND(5)]; return s, dict(voxel=.010, faces=1500)
def p_shard(_=0):
    s = Creature({}, floor=-9); gl, pk = s.mat((.45, .80, 1.0), GLOW, glow=2.6), s.mat((.95, .55, 1.0), GLOW, glow=2.2); s.limb(V(-.42, 0, 0), V(.70, 0, 0), .135, .004, gl, "root", flat=(1, 2.2, 1)); s.limb(V(-.30, 0, 0), V(-.70, 0, 0), .10, .004, gl, "root", flat=(1, 2.2, 1)); [s.limb(V(-.15, 0, .14 * z), V(.30, .02, .30 * z), .050, .003, pk, "root", flat=(1, 1.6, 1)) for z in (1, -1)]; return s, dict(voxel=.010, faces=700)
def p_letter(_=0):
    s = Creature({}, floor=-9); pa, wx = s.mat((.92, .88, .76), CLOTH), s.mat((1.0, .85, .30), GLOW, glow=3.5); [s.slab(V(-.22 + i * .20, .05 * np.sin(i * 2.0), .06 * np.cos(i * 2.6)), V(.20, .010, .14), pa, "root", R=rot((1, .2 * i, .3), 40 * i - 30), bevel=.006) for i in range(4)]; s.ball(V(.10, 0, 0), .075, wx, "root"); return s, dict(voxel=.010, faces=800)
BRASS2 = (.72, .50, .22)

ALL = {f"{k}{t}": (f, t) for k, f in dict(melee=melee, ranged=ranged, siege=siege, tower=tower, core=core).items() for t in (0, 1)}
ALL.update({k: (f, None) for k, f in dict(boar=boar, toad=toad, shell=shell, mire=mire, king=king, post=post, p_wheel=p_wheel, p_arrow=p_arrow, p_dart=p_dart, p_harpoon=p_harpoon, p_shard=p_shard, p_letter=p_letter).items()})
def job(k):
    f, t = ALL[k]; s, o = f() if t is None else f(t); return k, s.build(f"{OUT}/{k}.bin", hi=False, **o)
if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    with ProcessPoolExecutor(5) as ex:
        for k, r in ex.map(job, sys.argv[1:] or list(ALL)): print("sculpted", k, r, flush=True)
