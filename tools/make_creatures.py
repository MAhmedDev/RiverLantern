"""Sculpts everything that is not a hero: kitchen hands, street animals, the two bosses, brick ovens, the Great Ovens, coffee bars, the scooter
and things that fly.
They carry no skeleton. Each point stores which limb it belongs to and where that limb turns, and view/creature.gdshader does the rest.
tools/build_models.sh creatures [key ...]"""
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
T = {0: dict(cloth=(.10, .46, .24), cloth2=(.95, .93, .85), skin=(.80, .56, .41), hair=(.10, .07, .05), metal=(.78, .56, .26), brick=(.74, .40, .25), stone=(.82, .72, .52), stone2=(.62, .52, .37), tile=(.10, .44, .30)),
     1: dict(cloth=(.84, .20, .06), cloth2=(.97, .84, .58), skin=(.70, .45, .32), hair=(.30, .13, .06), metal=(.46, .42, .42), brick=(.52, .25, .20), stone=(.50, .45, .44), stone2=(.35, .31, .31), tile=(.80, .26, .08))}
FIRE, HOT, TOMATO, BASIL, CREAM = (1.0, .50, .13), (1.0, .72, .32), (.82, .12, .06), (.13, .42, .12), (.95, .92, .84)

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
        P = P * s.size; lit = chan == 7; fires = [[float(x), float(z), float((P[q, 1] - L[q, 1]).max())] for x, z in np.unique(L[lit][:, [0, 2]], axis=0) for q in [lit & (L[:, 0] == x) & (L[:, 2] == z)]]          # where every fire stands and how high it burns
        head = json.dumps(dict(verts=len(P), tris=len(t), fires=fires, hip=float(s.joints["hips"][1] * s.size), top=float(P[:, 1].max()))).encode()
        with open(path, "wb") as f:
            f.write(struct.pack("<I", len(head))); f.write(head)
            for a, ty in ((P, "<f4"), (N, "<f4"), (C, "<f4"), (SF, "<f4"), (K, "<f4"), (L, "<f4"), (t, "<i4")): f.write(np.ascontiguousarray(a).astype(ty).tobytes())
        return len(P), len(t)

def flame(s, c, h, m, core=None, bone="hair"):
    if h < .25: s.ball(c + V(0, h * .30, 0), V(h * .24, h * .30, h * .24), m, bone, h * .2); s.limb(c + V(0, h * .42, 0), c + V(-h * .04, h * 1.0, h * .02), h * .17, h * .012, m, bone, h * .2); return
    s.ball(c + V(0, h * .20, 0), V(h * .23, h * .22, h * .23), m, bone, h * .05)
    for i, (a, b) in enumerate([(0, 0)] + AROUND(6, .5)):                                   # one tall tongue and six round it, bent like an S, no two as high, with air between them
        t = [1.30, .72, 1.02, .62, .90, .70, .98][i]; r = .0 if i == 0 else 1.; w = 1.25 if i == 0 else 1.; g = (i % 2 * 2 - 1) * .05
        q0, q1, q2, q3 = (c + V(a * h * x * r - b * h * g * z, h * t * y, b * h * x * r + a * h * g * z) for x, y, z in ((.10, .12, 0), (.25, .42, 0), (.27, .70, 1), (.20, 1.0, 2.2)))
        if i == 0: q2 += V(h * .06, 0, 0); q3 += V(-h * .05, 0, h * .03)
        s.limb(q0, q1, h * .10 * w, h * .098 * w, m, bone, h * .03); s.limb(q1, q2, h * .098 * w, h * .058 * w, m, bone, h * .015); s.limb(q2, q3, h * .058 * w, h * .006, m, bone, h * .01)
def octagon(s, y0, y1, r, m, bone="root", k=.004, bevel=.012):
    for i in range(4): s.slab(V(0, (y0 + y1) / 2, 0), V(r, (y1 - y0) / 2, r * .4142), m, bone, k, R=rot((0, 1, 0), 45 * i), bevel=bevel)
AROUND = lambda n, o=0.0: [(np.cos(o + i * 2 * np.pi / n), np.sin(o + i * 2 * np.pi / n)) for i in range(n)]

X, Y, Z = (1, 0, 0), (0, 1, 0), (0, 0, 1)
def out(a, b): return rot(Y, -np.degrees(np.arctan2(b, a)))

# ---------------------------------------------------------------- the kitchen staff
# Who lives there instead, in the other cities: the same trades, other people. Skin, hair, scarf, coat.
LOCAL = {"iquitos": dict(sweeper=((.58, .37, .24), (.50, .48, .47), (.94, .50, .16), (.12, .46, .44)), signora=((.54, .33, .21), (.60, .58, .57), (.96, .74, .20), (.20, .44, .66)), player=((.52, .32, .20), (.34, .32, .31), (.10, .44, .30), (.95, .90, .76)),
        musician=((.60, .39, .26), (.05, .04, .04), (.86, .20, .30), (.93, .62, .18)), supporter=((.56, .35, .23), (.05, .04, .04), (.88, .16, .10), (.95, .93, .88)), strillone=((.62, .41, .27), (.06, .05, .04), (.16, .50, .34), (.96, .84, .50)),
        kid_a=((.55, .34, .22), (.05, .04, .04), (.95, .93, .86), None), kid_b=((.62, .41, .28), (.06, .05, .04), (.95, .93, .86), None), taxi=((.50, .31, .20), (.06, .05, .04), (.90, .30, .16), None), customer=((.60, .38, .26), (.06, .05, .04), (.95, .93, .86), None)),
    "kinshasa": dict(sweeper=((.36, .215, .14), (.46, .45, .45), (.96, .62, .12), (.16, .30, .62)), signora=((.40, .245, .16), (.52, .51, .50), (.20, .60, .52), (.88, .36, .12)), player=((.31, .185, .12), (.42, .41, .41), (.92, .66, .16), (.90, .92, .95)),
        musician=((.38, .23, .15), (.035, .03, .03), (.96, .76, .16), (.44, .16, .46)), supporter=((.33, .195, .125), (.035, .03, .03), (.92, .74, .14), (.14, .48, .78)), strillone=((.42, .26, .17), (.035, .03, .03), (.86, .22, .14), (.30, .62, .52)),
        kid_a=((.34, .20, .13), (.035, .03, .03), (.95, .93, .86), None), kid_b=((.41, .25, .165), (.04, .03, .03), (.95, .93, .86), None), taxi=((.32, .19, .125), (.035, .03, .03), (.16, .46, .70), None), customer=((.39, .235, .155), (.035, .03, .03), (.95, .93, .86), None))}
HERE = None          # the row of LOCAL that is being made
def cook(s, t, y0, h, r, hr=.150, bone="chest", mous=True, seed=0, coat=CREAM, kind=0.0):
    """A small round cook: jacket, neckerchief, a head too big for the body. mous: moustache, False a plain mouth, None nothing (see lips). kind lifts the brows. Returns the head's centre."""
    if HERE: t = {**t, "skin": HERE[0], "hair": HERE[1], "cloth": HERE[2]}; coat = HERE[3] or coat
    ja, sk, ha, cl, ey, bt = s.mat(coat, CLOTH), s.mat(t["skin"], SKIN), s.mat(t["hair"], HAIR), s.mat(t["cloth"], CLOTH), s.mat((.03, .02, .02), LEATHER, rough=.15), s.mat(t["metal"], METAL)
    s.lathe(V(0, y0, 0), [(-.02, r * .55), (h * .06, r * .92), (h * .32, r * 1.06), (h * .72, r * .88), (h, r * .50)], ja, bone, .02); [s.ball(V(r * (1.02 - .06 * i), y0 + h * (.40 + .17 * i), z * .042), .012, bt, bone, .002) for i in range(3) for z in (1, -1)]
    s.lathe(V(0, y0 + h * .90, 0), [(-.035, r * .80), (.0, r * .80), (.045, r * .52)], cl, bone, thick=.014, folds=6, amp=.008); s.limb(V(r * .72, y0 + h * .88, 0), V(r * 1.02, y0 + h * .60, .03), .034, .010, cl, bone, .01); s.limb(V(r * .72, y0 + h * .88, 0), V(r * 1.00, y0 + h * .66, -.05), .030, .010, cl, bone, .01)
    c = V(.015, y0 + h + hr * .80, 0); k = hr / .150; s.joints["head"] = V(0, y0 + h, 0); s.ball(c, V(.140, .150, .140) * k, sk, "head", .03); s.ball(c + V(.035, -.050, 0) * k, V(.115, .095, .120) * k, sk, "head", .03); s.ball(c + V(.150, -.012, 0) * k, V(.042, .036, .038) * k, sk, "head", .012)
    s.ball(c + V(-.045, .030, 0) * k, V(.120, .128, .134) * k, ha, "head", .02)
    for z in (1, -1):
        s.ball(c + V(.118, .036, .050 * z) * k, V(.020, .026, .017) * k, ey, "head", .002); s.limb(c + V(.128, .082 + .022 * kind, .026 * z) * k, c + V(.106, .076 - .006 * kind, .088 * z) * k, .013 * k, .009 * k, ha, "head", .006); s.ball(c + V(.0, -.010, .138 * z) * k, V(.026, .036, .016) * k, sk, "head", .01)
        if mous: s.limb(c + V(.140, -.050, .008 * z) * k, c + V(.122, -.055, .066 * z) * k, .021 * k, .017 * k, ha, "head", .01); s.limb(c + V(.122, -.055, .066 * z) * k, c + V(.108, -.020, .108 * z) * k, .016 * k, .004 * k, ha, "head", .01)
    if mous is False: s.limb(c + V(.145, -.072, .034) * k, c + V(.145, -.072, -.034) * k, .009 * k, .009 * k, ey, "head", .003); [s.limb(c + V(.145, -.072, .034 * z) * k, c + V(.134, -.060, .052 * z) * k, .009 * k, .006 * k, ey, "head", .003) for z in (1, -1)]
    return c, dict(ja=ja, sk=sk, ha=ha, cl=cl, bt=bt)
def limbs(s, m, sk, dark, y, r, hip, sho, hand_r, hand_l, ar=.044):
    J = s.joints; J.update(hips=V(0, y, 0), leg_r=V(0, y, hip), leg_l=V(0, y, -hip), arm_r=V(*sho), arm_l=V(*sho) * V(1, 1, -1)); tr = s.mat((.24, .25, .31), CLOTH)
    for q, z in (("r", 1), ("l", -1)): s.limb(V(0, y + .05, hip * z), V(0, .070, hip * 1.05 * z), r, r * .85, tr, "leg_" + q, .02); s.ball(V(.036, .042, hip * 1.10 * z), V(r * 1.65, .046, r * 1.15), dark, "leg_" + q, .01)
    for q, h in (("r", hand_r), ("l", hand_l)): a = J["arm_" + q]; h = V(*h); e = (a + h) / 2 + V(-.035, -.040, .030 * np.sign(h[2])); s.limb(a, e, ar * 1.12, ar, m, "arm_" + q, .02); s.limb(e, a * .2 + h * .8, ar, ar * .92, m, "arm_" + q, .02); s.ball(h, ar * 1.12, sk, "arm_" + q, .015)
def toque(s, c, m, band, k=1.0, tall=.13):
    b = c + V(-.012, .085, 0) * k; s.lathe(b, [(-.012, .128 * k), (tall * k, .126 * k)], m, "head"); s.lathe(b, [(-.014, .134 * k), (.030 * k, .133 * k)], band, "head", thick=.007); [s.ball(b + V(a * .072, tall + .030, z * .072) * k, V(.078, .066, .078) * k, m, "head", .03) for a, z in AROUND(6)]; s.ball(b + V(0, tall + .055, 0) * k, V(.10, .060, .10) * k, m, "head", .03)

# Three faces for each job, so that a wave looks like a crew: skin and hair, then what face() adds
CREW = {"zia": dict(skin=(.76, .52, .38), hair=(.24, .10, .06)), "nonno": dict(skin=(.84, .60, .47), hair=(.90, .89, .86)), "ninnella": dict(skin=(.62, .41, .28), hair=(.07, .05, .05)), "spilungone": dict(skin=(.80, .57, .43), hair=(.50, .24, .09))}
def face(s, who, c, m, k):
    ha, cl, gd = m["ha"], m["cl"], s.mat((.95, .70, .24), METAL, rough=.22)
    if who in ("zia", "ninnella"):
        lp, bk = s.mat((.72, .12, .14), SKIN, rough=.35), s.mat((.03, .02, .02), LEATHER, rough=.2); s.ball(c + V(.146, -.076, 0) * k, V(.013, .015, .030) * k, lp, "head", .003)
        for z in (1, -1): s.ring(c + V(.010, -.066, .150 * z) * k, .024 * k, .006 * k, gd, "head"); s.limb(c + V(.130, .050, .058 * z) * k, c + V(.118, .064, .084 * z) * k, .006 * k, .003 * k, bk, "head", .002)
    if who == "zia":                                    # scarf knotted on top, a bun behind, a curl that got away
        s.ball(c + V(-.018, .066, 0) * k, V(.138, .104, .146) * k, cl, "head", .02, rot(Z, 14)); s.ball(c + V(-.165, .060, 0) * k, V(.066, .066, .070) * k, ha, "head", .01); s.ball(c + V(.085, .152, 0) * k, V(.026, .024, .026) * k, cl, "head", .008)
        [s.limb(c + V(.085, .152, .012 * z) * k, c + V(.090, .205, .070 * z) * k, .014 * k, .030 * k, cl, "head", .008, flat=(1, 1, .8)) for z in (1, -1)]; s.limb(c + V(.112, .100, .050) * k, c + V(.136, .064, .082) * k, .016 * k, .006 * k, ha, "head", .006)
    if who == "nonno":                                  # a moustache with its own opinions, eyebrows to match, glasses
        for z in (1, -1): s.limb(c + V(.142, -.050, .010 * z) * k, c + V(.128, -.074, .085 * z) * k, .032 * k, .024 * k, ha, "head", .012); s.limb(c + V(.128, -.074, .085 * z) * k, c + V(.108, -.030, .140 * z) * k, .022 * k, .005 * k, ha, "head", .012); s.limb(c + V(.134, .086, .018 * z) * k, c + V(.112, .094, .092 * z) * k, .021 * k, .012 * k, ha, "head", .006); s.ring(c + V(.146, .030, .052 * z) * k, .036 * k, .006 * k, gd, "head", R=rot(Z, -90))
        s.limb(c + V(.150, .032, .018) * k, c + V(.150, .032, -.018) * k, .005 * k, .005 * k, gd, "head", .002)
    if who == "ninnella":                               # bunches, tied with whatever was in the drawer
        for z in (1, -1): a = c + V(-.055, .030, .135 * z) * k; s.ring(a, .030 * k, .013 * k, cl, "head", R=rot(X, 90)); s.limb(a, a + V(-.020, -.030, .075 * z) * k, .036 * k, .052 * k, ha, "head", .01); s.limb(a + V(-.020, -.030, .075 * z) * k, a + V(-.030, -.150, .080 * z) * k, .050 * k, .010 * k, ha, "head", .01)
        s.limb(c + V(.095, .096, .06) * k, c + V(.095, .096, -.06) * k, .030 * k, .030 * k, ha, "head", .02)
    if who == "spilungone":                             # all beard
        s.ball(c + V(.062, -.105, 0) * k, V(.090, .070, .102) * k, ha, "head", .02); s.limb(c + V(.085, -.130, 0) * k, c + V(.105, -.225, 0) * k, .060 * k, .014 * k, ha, "head", .02); s.ball(c + V(.146, -.068, 0) * k, V(.012, .011, .030) * k, s.mat((.55, .20, .16), SKIN), "head", .003)
        for z in (1, -1): s.limb(c + V(.142, -.046, .006 * z) * k, c + V(.118, -.052, .078 * z) * k, .019 * k, .008 * k, ha, "head", .008); s.limb(c + V(.02, .02, .132 * z) * k, c + V(.050, -.085, .105 * z) * k, .022 * k, .030 * k, ha, "head", .02)

def pizza(s, c, R, r, team, bone):
    """What the whole quarrel is about, lying with its face along R's Y: mozzarella and basil for Margherita, garlic and oregano for Marinara."""
    at = lambda a, d, y: c + R @ V(np.cos(a) * d * r, y, np.sin(a) * d * r); dough = s.mat((.88, .62, .32), CLOTH, rough=.75)
    s.ball(c, V(r * .96, .016, r * .96), dough, bone, .004, R); s.ring(c + R @ V(0, .008, 0), r * .92, r * .105, dough, bone, R=R)
    for a, w in ((.4, .15), (1.7, .13), (2.6, .16), (4.1, .14), (5.3, .15)): s.ball(at(a, .92, .017), V(r * w, r * .11, r * w), dough, bone, .01, R)      # the bubbles in the rim
    sauce = s.mat((.80, .10, .05) if team == 0 else (.86, .20, .05), LEATHER, rough=.35); s.ball(c + R @ V(0, .010, 0), V(r * .87, .016, r * .87), sauce, bone, .002, R)
    if team == 0:
        cheese, leaf = s.mat((.98, .95, .86), LEATHER, rough=.4), s.mat(BASIL, CLOTH)
        for a, d, w in ((.2, .45, .23), (1.5, .52, .20), (2.7, .46, .24), (3.9, .54, .19), (5.2, .50, .22)): s.ball(at(a, d, .023), V(r * w, .009, r * w * .85), cheese, bone, .004, R)
        for i in range(3): s.ball(at(i * 2.094 + .6, .13, .032), V(r * .20, .007, r * .11), leaf, bone, .001, R @ rot(Y, -np.degrees(i * 2.094 + .6)))
    else:
        garlic, herb = s.mat((.98, .93, .78), LEATHER, rough=.5), s.mat((.20, .36, .12), CLOTH)
        for a, d in ((.3, .52), (1.4, .30), (2.3, .60), (3.4, .36), (4.4, .60), (5.4, .40)): s.ball(at(a, d, .025), V(r * .115, .008, r * .070), garlic, bone, .001, R @ rot(Y, a * 97))
        for a, d in ((.9, .56), (1.9, .55), (2.9, .20), (3.9, .62), (4.9, .44), (5.9, .62), (.1, .22)): s.ball(at(a, d, .025), V(r * .062, .007, r * .062), herb, bone, .001, R)
def melee(team, who=""):
    """Rolling pin in one hand, a pizza on its tray in the other. Nobody would dare hit it."""
    t = dict(T[team], **CREW.get(who, {})); s = Creature({}); c, m = cook(s, t, .19, .32, .178, mous=not who, seed=team); face(s, who, c, m, 1.0); dk, ir, wd = s.mat((.12, .10, .10), LEATHER), s.mat((.66, .66, .70), METAL, rough=.28), s.mat((.68, .47, .26), WOOD); wh = s.mat(CREAM, CLOTH)
    if who != "zia": toque(s, c, wh, m["cl"], tall=.075 if who else .13)
    limbs(s, m["ja"], m["sk"], dk, .20, .062, .085, (0, .43, .150), (.22, .36, .260), (.22, .35, -.235)); s.joints["skirt_f"] = V(0, .33, 0); s.lathe(V(.0, .13, 0), [(0, .215), (.14, .205), (.22, .195)], m["cl"], "chest", thick=.011, folds=5, amp=.014, R=rot(Y, 180), open_front=1.75, bone2=["skirt_f"])
    h = V(.22, .36, .260); u = rot(Z, -20) @ V(0, 1, 0); s.limb(h - u * .06, h + u * .06, .017, .017, m["cl"], "arm_r"); s.limb(h + u * .09, h + u * .40, .056, .056, wd, "arm_r", 0); s.limb(h + u * .42, h + u * .50, .019, .015, m["cl"], "arm_r")
    c = V(.315, .41, -.215); R = rot(Z, -38) @ rot(X, -10); up = R @ V(0, 1, 0); s.ball(c - up * .014, V(.212, .015, .212), ir, "arm_l", .003, R); s.ring(c - up * .018, .205, .016, m["cl"], "arm_l", R=R); pizza(s, c + up * .004, R, .186, team, "arm_l")          # leaning back like a waiter's, so the street can see what it is
    return s, dict(voxel=.0066, faces=3600)
def ranged(team, who=""):
    """The thrower: a crate of tomatoes past their best."""
    t = dict(T[team], **CREW.get(who, {})); s = Creature({}); u = dict(spilungone=.13, ninnella=-.065).get(who, 0.); R = dict(spilungone=.118, ninnella=.150).get(who, .128); w = R / .128          # one long, one round, one in between
    c, m = cook(s, t, .27 + u, .40, R, hr=.142, mous=False, seed=team); face(s, who, c, m, .142 / .150); dk, wd, tm, lf, pa = s.mat((.12, .10, .10), LEATHER), s.mat((.62, .44, .25), WOOD), s.mat(TOMATO, LEATHER, rough=.25, glow=.25), s.mat(BASIL, CLOTH), s.mat(CREAM, CLOTH)
    limbs(s, m["ja"], m["sk"], dk, .27 + u, .046, .060, (0, .60 + u, .112 * w), (.13, .74 + u, .245), (.20, .46 + u, -.130), ar=.036); s.joints["skirt_f"] = V(0, .42 + u, 0); s.lathe(V(0, .16 + u * .6, 0), [(0, .178 * w), (.16 + u * .4, .155 * w), (.30 + u * .4, .138 * w)], m["cl"], "chest", thick=.011, folds=6, amp=.016, bone2=["skirt_f"])
    if who == "spilungone": toque(s, c, pa, m["cl"], k=.90, tall=.20)
    elif who == "ninnella":          # a scarf over the hair, knotted at the back
        s.ball(c + V(-.030, .066, 0), V(.138, .102, .142), m["cl"], "head", .006, rot(Z, 14)); k = c + V(-.158, .020, 0); s.ball(k, V(.030, .026, .030), m["cl"], "head", .01); [s.limb(k, k + V(-.070, -.075, .055 * z), .018, .034, m["cl"], "head", .01, flat=(1, 1, .6)) for z in (1, -1)]; [s.ball(c + V(-.030 + .125 * np.cos(a) * np.cos(e), .075 + .094 * np.sin(e), .133 * np.sin(a) * np.cos(e)), V(.013, .013, .013), pa, "head", .001) for a, e in ((.2, .5), (-.5, .9), (1.0, .8), (-1.2, .4), (1.7, .3), (2.4, .8), (-2.0, .9), (0, 1.3))]
    else: s.slab(c + V(-.015, .118, 0), V(.112, .042, .070), pa, "head", bevel=.02, R=rot(Z, 8)); s.slab(c + V(-.018, .098, 0), V(.128, .020, .098), m["cl"], "head", bevel=.012, R=rot(Z, 8))
    h = V(.145, .82 + u, .250); s.ball(h, V(.074, .066, .074), tm, "arm_r"); [s.limb(h + V(0, .062, 0), h + V(a * .045, .066, b * .045), .010, .005, lf, "arm_r", .004) for a, b in AROUND(5)]
    b = V(.20, .50 + u, -.03); [s.slab(b + V(0, y, 0), V(.105, .022, .165), wd, "arm_l", bevel=.006) for y in (-.045, .012)]; s.slab(b + V(0, -.06, 0), V(.100, .010, .160), wd, "arm_l"); [s.ball(b + V(x, .045 + .02 * ((i * 7) % 3 == 0), z), V(.050, .044, .050), tm, "arm_l", .002) for i, (x, z) in enumerate([(x, z) for x in (-.05, .05) for z in (-.11, -.035, .04, .115)])]; [s.ball(b + V(x, .092, z), V(.020, .006, .020), lf, "arm_l") for x, z in ((-.05, -.11), (.05, .04), (-.05, .04), (.05, -.035))]
    return s, dict(voxel=.0066, faces=3600)
def siege(team):
    """A street cart whose oven throws calzoni, with its umbrella up in all weathers."""
    t = T[team]; s = Creature(dict(cape1=(.20, .25, 0), cape2=(-.36, .20, 0), hips=(0, .4, 0), prop=(0, .5, 0)), dict(PEOPLE, cape1=WHEEL, cape2=WHEEL, prop=RECOIL)); wd, ir, br, cl, cr, em, bk, dk = s.mat((.50, .33, .18), WOOD), s.mat((.24, .23, .25), METAL), s.mat((.80, .46, .24), METAL, rough=.28), s.mat(t["cloth"], CLOTH), s.mat(CREAM, CLOTH), s.mat(FIRE, GLOW, glow=5.0), s.mat(t["brick"], STONE), s.mat(t["cloth"], WOOD, rough=.4); R9 = rot(X, 90)
    for b, r in (("cape1", .250), ("cape2", .195)):
        c = s.joints[b]
        for z in (.325, -.325): q = c + V(0, 0, z); s.ring(q, r - .030, .026, dk, b, R=R9, k=.004); s.lathe(q, [(-.024, r), (.024, r)], ir, b, R=R9, thick=.007); s.lathe(q, [(-.05, .046), (.05, .046)], br, b, R=R9); [s.limb(q, q + V(a * (r - .03), e * (r - .03), 0), .016, .013, cr, b, .006) for a, e in AROUND(8)]
        s.limb(c - V(0, 0, .31), c + V(0, 0, .31), .022, .022, ir, "chest")
    s.slab(V(-.08, .35, 0), V(.48, .055, .245), wd, "chest", bevel=.014); [s.slab(V(-.08, .40, z), V(.48, .030, .016), dk, "chest", bevel=.006) for z in (.24, -.24)]; [s.slab(V(-.08 + x, .385, z * .258), V(.050, .042, .006), cr, "chest", bevel=.004) for x in (-.36, -.18, .0, .18, .36) for z in (1, -1)]
    o, R = V(.06, .60, 0), rot(Z, -66); ax = R @ V(0, 1, 0); s.lathe(o, [(-.26, .06), (-.20, .170), (-.06, .205), (.12, .190), (.26, .145), (.40, .125), (.44, .165), (.52, .168)], br, "prop", R=R); s.limb(o + ax * .36, o + ax * .62, .098, .098, br, "prop", .008, cut=True); s.ball(o + ax * .43, V(.090, .090, .090), em, "prop", .01); [s.lathe(o, [(y - .015, q), (y + .015, q)], ir, "prop", R=R, thick=.008) for y, q in ((-.08, .212), (.08, .204), (.30, .144))]; s.limb(o + V(-.10, .14, 0), o + V(-.14, .34, 0), .036, .030, ir, "prop"); s.lathe(o + V(-.14, .33, 0), [(0, .058), (.05, .010)], ir, "prop")
    for z in (.20, -.20): s.slab(V(.10, .47, z), V(.16, .10, .026), bk, "chest", bevel=.02)
    # umbrella
    P = V(-.42, .40, 0); s.limb(P, P + V(.02, .98, 0), .016, .014, wd, "chest"); U = P + V(.02, .88, 0)
    for i, (a, b) in enumerate(AROUND(10)): s.limb(U + V(0, .14, 0), U + V(a * .40, -.015, b * .40), .030, .125, cl if i % 2 else cr, "chest", .004, flat=(1, 3.2, 1))
    s.ball(U + V(0, .175, 0), .026, br, "chest"); s.joints["head"] = V(-.40, .8, 0)
    # the one who lights it
    base = len(s.parts); c, m = cook(s, t, .40, .24, .115, hr=.105, seed=8 + team); off = V(-.30, 0, 0)
    for p in s.parts[base:]:
        f0 = p["fn"]; p["fn"] = (lambda q, f0=f0: f0(q - off)); p["lo"] = p["lo"] + off; p["hi"] = p["hi"] + off
        if p["along"]: p["along"] = tuple(x + off for x in p["along"])
    s.joints["head"] = V(-.30, .64, 0); [s.limb(V(-.29, .58, .10 * z), V(-.12, .60, .15 * z), .030, .026, m["ja"], "chest", .015) or s.ball(V(-.11, .60, .155 * z), .032, m["sk"], "chest") for z in (1, -1)]; s.slab(c + off + V(-.01, .085, 0), V(.085, .032, .055), cl, "head", bevel=.014)
    return s, dict(voxel=.0078, faces=6200)

# ---------------------------------------------------------------- the alleys
def gatto():
    """The cat that runs the quarter. One ear and a half."""
    s = Creature(dict(hips=(0, .62, 0), head=(.42, .92, 0), skirt_b=(-.58, .86, 0), arm_r=(.32, .60, .17), arm_l=(.32, .60, -.17), leg_r=(-.40, .58, .18), leg_l=(-.40, .58, -.18), hair=(0, 9, 0)), BEAST)
    fur, stripe, pale, nose, eye, pup, claw, red, gold = s.mat((.60, .29, .075), HAIR), s.mat((.17, .065, .025), HAIR), s.mat((.93, .84, .70), HAIR), s.mat((.72, .32, .30), LEATHER), s.mat((.62, .92, .20), GLOW, glow=1.3), s.mat((.02, .02, .02), LEATHER, rough=.1), s.mat((.95, .92, .84), STONE, rough=.4), s.mat((.75, .10, .12), LEATHER), s.mat((.95, .72, .26), METAL)
    s.ball(V(.20, .78, 0), V(.34, .30, .255), fur, "chest", .10); s.ball(V(-.28, .74, 0), V(.40, .30, .285), fur, "chest", .12); s.ball(V(-.05, .60, 0), V(.42, .20, .22), pale, "chest", .06); s.ball(V(.42, .74, 0), V(.16, .21, .17), pale, "chest", .06)
    h = V(.60, 1.06, 0); s.limb(V(.32, .88, 0), h, .20, .19, fur, "head", .08); s.ball(h, V(.235, .215, .255), fur, "head", .05); [s.ball(h + V(.14, -.075, .085 * z), V(.105, .078, .098), pale, "head", .025) for z in (1, -1)]; s.ball(h + V(.15, -.145, 0), V(.07, .05, .07), pale, "head", .02); s.ball(h + V(.245, -.035, 0), V(.022, .020, .028), nose, "head", .004); [s.ball(h + V(.02, -.10, .205 * z), V(.10, .11, .08), fur, "head", .04) for z in (1, -1)]
    for z in (1, -1):
        s.ball(h + V(.175, .045, .105 * z), V(.046, .044, .046), eye, "head", .002); s.slab(h + V(.216, .045, .116 * z), V(.012, .036, .010), pup, "head", bevel=.006, R=rot(Y, -24 * z)); s.limb(h + V(.205, .100, .045 * z), h + V(.165, .085, .165 * z), .026, .020, stripe, "head", .01)
        T1 = h + V(-.02, .37 if z > 0 else .27, .19 * z); s.limb(h + V(0, .12, .13 * z), T1, .092, .012 if z > 0 else .048, fur, "head", .03, flat=(1.3, 1, 1)); s.limb(h + V(.045, .15, .135 * z), T1 + V(.030, -.05, 0), .052, .010, nose, "head", .01); [s.limb(h + V(.20, -.07, .09 * z), h + V(.23, -.05 - .045 * i, .31 * z), .0125, .0085, claw, "head", .002) for i in range(3)]
        for b, x, y, r in (("arm_", .32, .64, .125), ("leg_", -.40, .62, .165)):
            q = b + ("r" if z > 0 else "l"); s.limb(V(x, y, .16 * z), V(x + (.02 if b == "arm_" else -.10), .30, .185 * z), r, .080, fur, q, .06); s.limb(V(x + (.02 if b == "arm_" else -.10), .30, .185 * z), V(x + .02, .09, .185 * z), .076, .062, fur, q, .04); s.ball(V(x + .055, .060, .185 * z), V(.105, .062, .080), pale, q, .02); [s.limb(V(x + .13, .045, (.185 + d) * z), V(x + .185, .020, (.185 + d) * z), .014, .003, claw, q, .003) for d in (-.04, 0, .04)]; s.ring(V(x + (.01 if b == "arm_" else -.04), .22, .186 * z), .070, .018, stripe, q)
    # stripes are colour, not rope: they run down from the spine, waver, and come to a point before the belly
    def coat(p):
        a = np.arctan2(np.abs(p[:, 2]), p[:, 1] - .72); x = p[:, 0] + .030 * np.sin(a * 5 + 1.3) + .05 * a; u = (x / .145) % 1 - .5; return (np.abs(u) - .25 * np.clip(1.25 - a / 1.55, 0, 1)) * .145
    s.paint(stripe, fur, coat, "chest", .005); s.paint(stripe, fur, lambda p: np.abs(p[:, 2]) - .030 + .010 * np.sin(p[:, 0] * 40) + np.maximum(.86 - p[:, 1], 0), "chest", .005)
    for q, x in (("arm_r", .32), ("arm_l", .32), ("leg_r", -.42), ("leg_l", -.42)): s.paint(stripe, fur, lambda p, x=x: np.maximum(np.abs((p[:, 1] + .25 * np.abs(p[:, 0] - x)) % .125 - .062) - .021, p[:, 1] - .50), q, .005)
    def brow(p):                                        # the letter every tabby has on its forehead, and two lines back from the eyes
        q = p - h; z = np.abs(q[:, 2]); f = np.maximum(np.minimum(np.abs(z - .030) - .013, np.abs(z - .085 - .10 * (q[:, 1] - .15)) - .013), .105 - q[:, 1]); return np.minimum(f, np.maximum(np.abs(q[:, 1] - .015 + .5 * q[:, 0]) - .014, np.maximum(q[:, 0] - .10, .15 - z)))
    s.paint(stripe, fur, brow, "head", .005)
    for z in (1, -1): [s.limb(h + V(.045 - .035 * i, -.075 - .020 * i, .195 * z), h + V(-.030 - .050 * i, -.135 - .045 * i, (.300 - .022 * i) * z), .046, .006, fur if i else pale, "head", .02) for i in range(3)]      # whiskery cheeks
    [s.limb(V(.505, .80 - .05 * (i % 2), z), V(.600 - .35 * abs(z), .625 - .05 * (i % 2), z * 1.25), .050, .006, pale, "chest", .02) for i, z in enumerate((-.12, -.075, -.03, .03, .075, .12))]; s.lathe(V(.44, .93, 0), [(-.028, .205), (.028, .200)], red, "head", R=rot(Z, -38), thick=.016); s.ball(V(.60, .79, 0), .050, gold, "head"); s.slab(V(.638, .775, 0), V(.012, .006, .026), pup, "head", bevel=.004)
    C, _, _ = s.curve([V(-.56, .82, 0), V(-.76, .88, .02), V(-.87, 1.10, .05), V(-.82, 1.34, .06), V(-.90, 1.56, .02)], 13); w = lambda i: .066 + .026 * np.sin(np.pi * min(i / 12, 1)) ; [s.limb(C[i], C[i + 1], w(i), w(i + 1), stripe if i % 3 == 2 else fur, "skirt_b", .012) for i in range(11)]; s.limb(C[11], C[12], .078, .030, pale, "skirt_b", .02)
    return s, dict(voxel=.0105, faces=10500)
def gabbiano():
    """A gull with someone else's lunch."""
    s = Creature(dict(hips=(0, .4, 0), head=(.22, .90, 0), arm_r=(9, 0, 0), arm_l=(9, 0, 0), leg_r=(-.02, .40, .14), leg_l=(-.02, .40, -.14), skirt_b=(-.40, .72, 0), hair=(0, 9, 0)), BEAST)
    wh, gr, bk, bl, red, eye, leg, dough, sauce, chz = s.mat((.95, .95, .93), HAIR), s.mat((.50, .55, .62), HAIR), s.mat((.06, .06, .08), HAIR), s.mat((1.0, .66, .08), LEATHER, rough=.35), s.mat((.85, .12, .06), LEATHER), s.mat((.98, .86, .30), GLASS, glow=.5), s.mat((.98, .56, .34), LEATHER), s.mat((.88, .62, .32), CLOTH), s.mat(TOMATO, LEATHER, rough=.35, glow=.3), s.mat((.99, .95, .82), LEATHER, rough=.4)
    gr2, gr3 = s.mat((.42, .47, .55), HAIR), s.mat((.60, .65, .71), HAIR)
    s.ball(V(-.04, .68, 0), V(.44, .31, .30), wh, "chest", .08, rot(Z, 14)); s.ball(V(.16, .74, 0), V(.25, .28, .26), wh, "chest", .08); s.limb(V(.18, .84, 0), V(.30, 1.16, 0), .165, .125, wh, "head", .07); H = V(.33, 1.23, 0); s.ball(H, V(.170, .150, .145), wh, "head", .05)
    s.limb(H + V(.12, -.005, 0), H + V(.33, -.010, 0), .058, .046, bl, "head", .01); s.limb(H + V(.33, -.010, 0), H + V(.375, -.085, 0), .044, .012, bl, "head", .01); s.limb(H + V(.11, -.075, 0), H + V(.30, -.105, 0), .040, .022, bl, "head", .01); s.ball(H + V(.300, -.108, 0), V(.030, .022, .026), red, "head")
    for z in (1, -1):
        s.ball(H + V(.085, .040, .105 * z), .034, eye, "head", .002); s.ball(H + V(.103, .040, .126 * z), .015, bk, "head", .001); s.limb(H + V(.135, .085, .070 * z), H + V(.045, .070, .135 * z), .022, .016, gr, "head", .01)
        s.ball(V(-.04, .81, .232 * z), V(.33, .15, .082), gr, "chest", .03, rot(Z, 16) @ rot(X, 14 * z)); [s.limb(V(-.24 - i * .05, .66 - i * .035, (.262 - .012 * i) * z), V(-.66 - i * .015, .50 + .030 * i, (.13 - .01 * i) * z), .050, .018, bk if i > 1 else gr, "chest", .01, flat=(1, 1, 1.4)) for i in range(5)]; [s.ball(V(-.60 - i * .015, .515 + .030 * i, .150 * z), V(.022, .014, .014), wh, "chest", .002) for i in (2, 3, 4)]
        W = rot(Z, 16) @ rot(X, 14 * z)                                                                          # rows of feathers, each lying over the next
        for y, x0, n, long, w in ((-.060, .20, 7, .270, .050), (.030, .24, 6, .210, .052)):                       # long ones below, shorter ones over them
            for i in range(n):
                a, b = V(x0 - i * .068, y, 0), V(x0 - i * .068 - long * .92, y - long * .30 + .012 * i, 0)
                for e in (a, b): e[2] = .095 * max(.02, 1 - (e[0] / .47) ** 2 - (e[1] / .26) ** 2) ** .5 + (.010 if y < -.05 else .020) - .0022 * i
                s.limb(V(-.08, .76, .235 * z) + W @ (a * V(1, 1, z)), V(-.08, .76, .235 * z) + W @ (b * V(1, 1, z)), w * .9, w * .62, (gr2 if i % 2 else gr3) if y < -.05 else (gr if i % 2 else gr3), "chest", .002, flat=(1, 1, 2.6))
        q = "r" if z > 0 else "l"; s.limb(V(-.02, .50, .14 * z), V(-.01, .34, .145 * z), .085, .040, wh, "leg_" + q, .03); s.limb(V(-.01, .36, .145 * z), V(0, .05, .150 * z), .026, .024, leg, "leg_" + q, .01); [s.limb(V(0, .035, .150 * z), V(.21 - .03 * abs(i), .022, (.150 + .085 * i) * z), .026, .018, leg, "leg_" + q, .01) for i in (-1, 0, 1)]; s.slab(V(.09, .020, .150 * z), V(.075, .008, .055), leg, "leg_" + q, .02)
    s.limb(V(-.34, .68, 0), V(-.72, .58, 0), .13, .06, wh, "skirt_b", .04, flat=(1, 1.8, 1))
    c = H + V(.40, -.10, 0); R = rot(Y, 12) @ rot(X, 22) @ rot(Z, -20)
    for i in range(5): w = .165 - i * .034; s.slab(c + R @ V(.05 + i * .062, 0, 0), V(.036, .014, w), sauce if i else dough, "head", .02, R=R, bevel=.010)
    s.limb(c + R @ V(.0, .012, -.17), c + R @ V(.0, .012, .17), .038, .038, dough, "head", .01); [s.ball(c + R @ V(x, .018, z), V(.034, .012, .030), chz, "head", .004, R=R) for x, z in ((.09, .07), (.13, -.05), (.21, .02))]; s.limb(c + R @ V(.12, -.01, .08), c + R @ V(.12, 0, .08) + V(0, -.16, 0), .012, .016, chz, "head", .01); return s, dict(voxel=.0105, faces=8500)
def granchio():
    """A harbour crab the size of a table, wearing the net that failed to hold it."""
    s = Creature(dict(hips=(0, .4, 0), head=(.28, .48, 0), arm_r=(.12, .40, .42), arm_l=(.12, .40, -.42), leg_r=(-.20, .40, .42), leg_l=(-.20, .40, -.42), hair=(0, 9, 0)), BEAST)
    sh, un, spot, tip, eye, pup, rope, cork = s.mat((.82, .24, .09), LEATHER, rough=.38), s.mat((.95, .72, .46), LEATHER, rough=.45), s.mat((.98, .48, .18), LEATHER, rough=.4), s.mat((.20, .07, .06), LEATHER, rough=.3), s.mat((.95, .94, .88), LEATHER, rough=.15), s.mat((.02, .02, .02), LEATHER, rough=.1), s.mat((.55, .45, .30), CLOTH), s.mat((.24, .46, .66), LEATHER, rough=.3)
    s.ball(V(-.06, .50, 0), V(.46, .25, .62), sh, "chest", .08); s.ball(V(-.04, .40, 0), V(.44, .18, .56), un, "chest", .04); [s.limb(V(.34 - .30 * abs(z) ** 2, .53, z * .60), V(.41 - .30 * abs(z) ** 2, .57, z * .66), .050, .010, sh, "chest", .02) for z in np.linspace(-1, 1, 9)]
    g = np.random.default_rng(5); [s.ball(V(x, .50 + .245 * np.sqrt(max(0, 1 - ((x + .06) / .46) ** 2 - (z / .62) ** 2)), z), V(q * 1.2, q * .6, q * 1.2), spot, "chest", .012) for x, z, q in zip(g.uniform(-.38, .2, 16), g.uniform(-.44, .44, 16), g.uniform(.025, .060, 16))]
    for z in (1, -1):
        s.limb(V(.32, .58, .13 * z), V(.42, .80, .15 * z), .034, .030, sh, "head", .02); s.ball(V(.43, .83, .15 * z), .070, eye, "head", .004); s.ball(V(.487, .835, .158 * z), V(.026, .038, .032), pup, "head", .002); s.ball(V(.42, .875, .15 * z), V(.076, .035, .076), sh, "head", .01, rot(X, 18 * z) @ rot(Z, -14)); s.limb(V(.38, .42, .05 * z), V(.44, .36, .08 * z), .030, .018, un, "head", .01)
        big = 1.25 if z > 0 else .92; e = V(.48, .46, .74 * z); w = V(.78, .56, .46 * z); s.limb(V(.18, .46, .46 * z), e, .085, .080, sh, "head", .03); s.limb(e, w, .078, .095 * big, sh, "head", .03); s.ball(w + V(.10, .02, -.02 * z), V(.185, .145, .110) * big, sh, "head", .04)
        for up, L in ((1, .30), (-1, .26)): a = w + V(.22, .065 * up, -.03 * z) * big; b = a + V(L * .55, .060 * up, -.03 * z) * big; s.limb(a, b, .066 * big, .046 * big, sh, "head", .02); s.limb(b, b + V(L * .50, -.075 * up, -.02 * z) * big, .044 * big, .008, tip, "head", .01); [s.ball(a + (b - a) * f + V(.02, -.050 * up * big, 0), .015, un, "head", .004) for f in (.3, .7, 1.1)]
        for i, x in enumerate((.10, -.10, -.30)): q = ("arm_" if i % 2 else "leg_") + ("r" if z > 0 else "l"); k = V(x * 1.35, .56, .88 * z); f = V(x * 1.75, .02, 1.06 * z); s.limb(V(x, .44, .50 * z), k, .064, .050, sh, q, .03); s.limb(k, (k + f) / 2 + V(0, .04, .06 * z), .048, .036, sh, q, .02); s.limb((k + f) / 2 + V(0, .04, .06 * z), f, .036, .007, tip, q, .01)
    for i in range(5): P = [V(-.50 + .10 * j, .50 + .262 * np.sqrt(max(0, 1 - ((-.44 + .10 * j) / .46) ** 2 - ((-.36 + i * .18 + .03 * j) / .62) ** 2)), -.36 + i * .18 + .03 * j) for j in range(5)]; [s.limb(P[j], P[j + 1], .012, .012, rope, "chest", .003) for j in range(4)]
    for j in range(4): P = [V(-.46 + .10 * j, .50 + .262 * np.sqrt(max(0, 1 - ((-.40 + .10 * j) / .46) ** 2 - (z / .62) ** 2)), z) for z in np.linspace(-.44, .44, 8)]; [s.limb(P[i], P[i + 1], .012, .012, rope, "chest", .003) for i in range(7)]
    s.ball(V(-.36, .72, .26), .070, cork, "chest"); s.ring(V(-.36, .72, .26), .070, .010, rope, "chest"); return s, dict(voxel=.0112, faces=9500)

# ---------------------------------------------------------------- the two bosses
def siren():
    """Parthenope, who sang to a ship once and has kept the bay ever since."""
    s = Creature(dict(hips=(0, .35, 0), head=(.06, 1.42, 0), arm_r=(.02, 1.20, .25), arm_l=(.02, 1.20, -.25), cape1=(-.10, 1.52, 0), hair=(0, 9, 0), skirt_f=(0, .5, 0)), dict(PEOPLE, arm_r=REACH, arm_l=REACH, hand_r=(REACH, "arm_r"), hand_l=(REACH, "arm_l"), hair=CLOTHS), size=2.1)
    sea, foam, scale, fin, sk, hr, gold, coral, shell, pearl, eye, robe = s.mat((.05, .34, .40), GLASS, rough=.10), s.mat((.88, .96, .96), CLOTH, rough=.5), s.mat((.04, .46, .44), METAL, rough=.26), s.mat((.22, .78, .72), GLASS, glow=.55), s.mat((.62, .74, .68), SKIN), s.mat((.05, .13, .19), HAIR), s.mat((.95, .72, .30), METAL, rough=.25), s.mat((.96, .30, .22), LEATHER, rough=.4), s.mat((.96, .80, .68), LEATHER, rough=.28), s.mat((.94, .96, .94), GLASS, glow=.7), s.mat((.50, 1.0, .92), GLOW, glow=4.0), s.mat((.10, .56, .56), CLOTH, rough=.4)
    s.lathe(V(0, 0, 0), [(0, .86), (.08, .74), (.18, .55), (.30, .44), (.38, .40)], sea, "root", folds=9, amp=.085)
    for i in range(13): a = i * 2 * np.pi / 13; q = V(np.cos(a), 0, np.sin(a)); T1 = V(-q[2], 0, q[0]); P = [q * .74 + V(0, .04, 0), q * .62 + V(0, .24, 0) + T1 * .08, q * .72 + V(0, .38, 0) + T1 * .22, q * .84 + V(0, .33, 0) + T1 * .30]; [s.limb(P[j], P[j + 1], (.095, .070, .042)[j], (.070, .042, .020)[j], sea, "root", .05) for j in range(3)]; s.ball(P[3], V(.055, .042, .055), foam, "root", .02); s.ball(P[2] + V(0, .025, 0), V(.050, .030, .050), foam, "root", .02)
    # tail coiled once, then out behind
    P = [V(.02, .98, 0), V(.03, .72, .02), V(.10, .50, .16), V(-.04, .36, .36), V(-.32, .34, .26), V(-.42, .42, -.10), V(-.24, .50, -.40), V(-.30, .78, -.62), V(-.46, 1.06, -.70)]; W = (.185, .215, .200, .180, .160, .135, .105, .075, .045); [s.limb(P[i], P[i + 1], W[i], W[i + 1], scale, "chest", .05) for i in range(8)]
    for i in range(8):
        d = P[i + 1] - P[i]; n = max(2, int(np.linalg.norm(d) / .085)); d1 = d / np.linalg.norm(d); u = np.cross(d1, V(.2, .3, 1)); u /= np.linalg.norm(u); R = np.stack([u, d1, np.cross(u, d1)], 1)
        for j in range(n): w = W[i] + (W[i + 1] - W[i]) * j / n; s.ring(P[i] + d * j / n, w * .985, .011, fin if j % 2 == 0 and i % 2 else scale, "chest", .010, R=R)
    e = P[8]; [s.limb(e, e + V(-.10 + .05 * abs(i), .34 - .035 * i * i, .105 * i), .040, .060, fin, "cape1", .02, flat=(2.2, 1, 1)) or s.limb(e, e + V(-.11 + .05 * abs(i), .40 - .035 * i * i, .115 * i), .016, .006, gold, "cape1", .01) for i in range(-3, 4)]
    # body: a high-necked bodice, a capelet of scales with a pearl hem, a fishing net worn as a sash
    s.ball(V(.02, 1.04, 0), V(.130, .17, .155), robe, "chest", .06); s.ball(V(.02, 1.18, 0), V(.135, .14, .185), robe, "chest", .06); s.limb(V(.01, 1.235, .20), V(.01, 1.235, -.20), .072, .072, robe, "chest", .05); s.limb(V(.01, 1.24, 0), V(.05, 1.44, 0), .066, .058, sk, "head", .04)
    s.lathe(V(.02, .90, 0), [(-.05, .215), (.03, .185), (.06, .170)], gold, "chest", thick=.012, folds=9, amp=.02); [s.ball(V(.02 + .215 * a, .855, .215 * b), V(.026, .034, .026), pearl, "chest", .003) for a, b in AROUND(12)]
    s.lathe(V(.02, 1.06, 0), [(0, .285), (.07, .262), (.15, .215), (.215, .130), (.265, .082), (.315, .078)], scale, "chest", .02, folds=11, amp=.012, squash=(.80, 1.0))
    for y, r, m, w in ((1.062, .290, gold, .013), (1.150, .252, fin, .010), (1.225, .190, fin, .009), (1.372, .080, gold, .012)): s.ring(V(.02, y, 0), r, w, m, "chest", .004, squash=(.80, 1.0))
    [s.ball(V(.02 + .232 * a, 1.032, .290 * b), .021, pearl, "chest", .002) for a, b in AROUND(18)]; s.ball(V(.185, 1.262, 0), V(.030, .046, .046), coral, "chest", .004); [s.limb(V(.190, 1.262, 0), V(.186, 1.262 + .070 * np.sin(q), .070 * np.cos(q)), .013, .007, gold, "chest", .004) for q in np.linspace(0, 5.24, 6)]
    H = V(.09, 1.56, 0); s.ball(H + V(-.01, .02, 0), V(.112, .128, .100), sk, "head", .03); s.ball(H + V(.025, -.055, 0), V(.075, .078, .066), sk, "head", .03); s.limb(H + V(.100, .02, 0), H + V(.122, -.028, 0), .011, .016, sk, "head", .012); s.limb(H + V(.096, -.072, .020), H + V(.096, -.072, -.020), .011, .011, coral, "head", .008); [s.ball(H + V(.090, .016, .040 * z), V(.020, .015, .022), eye, "head", .002) or s.limb(H + V(.106, .044, .016 * z), H + V(.080, .052, .070 * z), .009, .006, hr, "head", .004) for z in (1, -1)]
    s.ball(H + V(-.045, .045, 0), V(.125, .132, .122), hr, "head", .03)
    for i in range(15):
        a = .85 + i / 14 * (2 * np.pi - 1.7); o = H + V(-.04 + .115 * np.cos(a), .03, .120 * np.sin(a)); L = .78 - .16 * abs(np.cos(a / 2 + np.pi / 2)); w1 = o + V(.05 * np.cos(a) - .05, -L * .35, .075 * np.sin(a) + .03 * np.sin(i * 2)); w2 = w1 + V(.05 * np.cos(a) - .07, -L * .35, .05 * np.sin(a) - .04 * np.sin(i * 2)); w3 = w2 + V(-.06, -L * .28, .06 * np.sin(a) + .05 * np.sin(i * 1.7)); s.limb(o, w1, .042, .046, hr, "head", .025); s.limb(w1, w2, .046, .038, hr, "cape1", .025); s.limb(w2, w3, .038, .008, hr if i % 4 else fin, "cape1", .02)
    s.ring(H + V(-.02, .095, 0), .122, .013, gold, "head", R=rot(Z, -10))
    for i, q in enumerate(np.linspace(-1.5, 1.5, 7)): o = H + V(-.02 + .122 * np.cos(q), .105 - .01 * abs(q), .122 * np.sin(q)); L = .24 - .05 * abs(q); m = o + V(.02 * np.cos(q), L * .55, .03 * np.sin(q)); s.limb(o, m, .020, .015, coral, "head", .01); s.limb(m, m + V(.01, L * .45, .03 * np.sin(q) + .02), .014, .006, coral, "head", .008); s.limb(m, m + V(0, L * .30, .03 * np.sin(q) - .035), .012, .005, coral, "head", .008); s.ball(o + V(.012, .010, 0), .019, pearl, "head", .002)
    for q, z in (("r", 1), ("l", -1)):
        a = V(.02, 1.225, .22 * z); e = V(.10, 1.00, .42 * z); h = V(.38, 1.06, .46 * z); s.limb(a, e, .058, .046, sk, "arm_" + q, .03); s.limb(e, h, .045, .032, sk, "arm_" + q, .03); s.ball(h + V(.035, 0, 0), V(.045, .034, .030), sk, "arm_" + q, .02); s.ring(a + (e - a) * .45, .056, .012, gold, "arm_" + q, R=rot(X, -40 * z)); s.ring(e + (h - e) * .78, .038, .014, gold, "arm_" + q, R=rot(Z, 80)); [s.limb(e + (h - e) * f + V(0, -.02, .02 * z), e + (h - e) * f + V(-.07, -.13, .05 * z), .030, .006, fin, "arm_" + q, .01, flat=(1, 1, 1.6)) for f in (.05, .30, .55)]
        if z < 0: [s.limb(h + V(.06, .012 * j, .016 * j), h + V(.125, .035 + .016 * j, .022 * j), .012, .007, sk, "arm_l", .006) for j in (-1, 0, 1)]; s.ball(h + V(.13, .115, 0), .075, pearl, "arm_l")
    h = V(.42, 1.06, .46); u = rot(Z, -8) @ V(0, 1, 0); s.limb(h - u * .80, h + u * .72, .020, .020, gold, "arm_r"); c = h + u * .72; s.ball(c, V(.045, .035, .070), gold, "arm_r"); s.limb(c - V(0, 0, .13), c + V(0, 0, .13), .018, .018, gold, "arm_r", .01); [s.limb(c + V(0, 0, z), c + V(0, 0, z) + u * (.36 if z == 0 else .28), .019, .010, gold, "arm_r", .01) or s.limb(c + V(0, 0, z) + u * (.34 if z == 0 else .26), c + V(0, 0, z) + u * (.46 if z == 0 else .37), .034, .002, fin, "arm_r", .004) for z in (-.13, 0, .13)]
    s.lit = [(V(.22, 1.18, -.46), .25, .3)]; return s, dict(voxel=.0108, faces=26000)
def mountain():
    """The volcano, out for a walk. Someone's vineyard is still on its shoulders."""
    s = Creature(dict(hips=(0, .80, 0), chest=(0, 1.1, 0), head=(.10, 1.42, 0), arm_r=(0, 1.36, .46), arm_l=(0, 1.36, -.46), leg_r=(0, .72, .22), leg_l=(0, .72, -.22), cape1=(-.18, 1.50, 0), skirt_f=(0, .90, 0), hair=(-.02, 1.98, 0)), size=2.15)
    rock, dark, lava, hot, green, trunk, wall, roof, vine, tooth = s.mat((.29, .24, .235), STONE), s.mat((.17, .14, .145), STONE), s.mat((1.0, .31, .015), GLOW, glow=1.7), s.mat((1.0, .56, .08), GLOW, glow=2.8), s.mat((.17, .33, .10), HAIR), s.mat((.33, .21, .14), WOOD), s.mat((.95, .80, .56), STONE, rough=.8), s.mat((.72, .28, .15), STONE, rough=.8), s.mat((.36, .48, .14), HAIR), s.mat((.86, .78, .66), STONE, rough=.7); g = np.random.default_rng(12)
    def crag(c, r, bone, n=9, k=.035, m=rock):
        """A lump of broken rock: a soft core with slabs set into it."""
        c, r = np.array(c, float), np.array(r, float); s.ball(c, r * .92, m, bone, k)
        for _ in range(n): d = g.normal(size=3); d /= np.linalg.norm(d); s.slab(c + d * r * .72, r * g.uniform(.28, .46, 3), m if g.random() < .7 else dark, bone, .018, R=rot(g.normal(size=3), g.uniform(0, 90)), bevel=.03)
    crag((0, 1.18, 0), (.36, .40, .46), "chest", 18); crag((-.02, .86, 0), (.28, .24, .34), "hips", 10); s.ball(V(-.10, 1.40, 0), V(.32, .26, .44), rock, "chest", .08)
    for z, q in ((1, "r"), (-1, "l")):
        crag((.02, .60, .23 * z), (.175, .22, .175), "leg_" + q, 6); crag((.02, .28, .25 * z), (.165, .24, .165), "leg_" + q, 6); crag((.09, .08, .26 * z), (.235, .11, .185), "leg_" + q, 6); s.ring(V(.02, .44, .24 * z), .135, .030, lava, "leg_" + q, .01)
        crag((0, 1.42, .52 * z), (.22, .20, .20), "arm_" + q, 8); crag((.06, 1.12, .64 * z), (.150, .22, .150), "arm_" + q, 6); crag((.22, .78, .64 * z), (.180, .24, .175), "arm_" + q, 8); crag((.34, .52, .60 * z), (.185, .17, .175), "arm_" + q, 7); [s.limb(V(.44, .50 - .02 * abs(j), (.60 + .075 * j) * z), V(.50, .37, (.59 + .070 * j) * z), .056, .042, dark, "arm_" + q, .015) for j in (-1, 0, 1)]; s.ball(V(.12, .95, .645 * z), V(.13, .045, .13), lava, "arm_" + q, .01)
    # fire showing through the cracks
    for i in range(11):
        a = g.uniform(-1.9, 1.9); y = g.uniform(.86, 1.26); p = V(np.cos(a) * .345, y, np.sin(a) * .43)
        for _ in range(3): a += g.uniform(-.28, .28); y -= g.uniform(.05, .11); q2 = V(np.cos(a) * .355, y, np.sin(a) * .445); s.limb(p, q2, .026, .020, lava, "chest", .006); p = q2
    # head: a cone with a crater, and no patience
    H = V(.12, 1.62, 0); s.lathe(V(-.02, 1.38, 0), [(0, .37), (.16, .31), (.36, .225), (.54, .160), (.60, .150)], rock, "head", .04); [s.slab(V(-.02 + np.cos(a) * (.33 - .28 * f), 1.40 + f * .58, np.sin(a) * (.33 - .28 * f)), g.uniform(.035, .080, 3), rock if g.random() < .6 else dark, "head", .016, R=rot(g.normal(size=3), g.uniform(0, 90)), bevel=.018) for a, f in zip(g.uniform(0, 6.28, 34), g.uniform(0, 1, 34)) if not (abs(np.arctan2(np.sin(a), np.cos(a))) < .75 and f < .62)]
    s.ball(V(-.02, 2.02, 0), V(.115, .11, .115), dark, "head", .02, cut=True); s.ball(V(-.02, 1.95, 0), V(.115, .045, .115), hot, "head", .005); [s.limb(V(-.02 + a * .135, 1.985, b * .135), V(-.02 + a * (.17 + .11 * L), 1.985 - L, b * (.17 + .11 * L)), .032, .024, lava, "head", .01) for (a, b), L in zip(AROUND(7, .9), (.16, .34, .12, .26, .18, .38, .22))]
    # the face leans back a little, so that it can be read from above: round eyes, a scowl, a mouth full of fire and square teeth
    s.ball(H + V(.02, -.02, 0), V(.250, .230, .290), rock, "head", .05)
    for z in (1, -1):
        s.ball(H + V(.205, .095, .118 * z), V(.075, .082, .085), dark, "head", .012); s.ball(H + V(.238, .105, .116 * z), V(.060, .066, .068), hot, "head", .003); s.ball(H + V(.290, .118, .100 * z), V(.018, .026, .024), dark, "head", .002)
        s.limb(H + V(.285, .140, .028 * z), H + V(.205, .262, .235 * z), .046, .058, dark, "head", .012)
    s.ball(H + V(.285, .010, 0), V(.070, .066, .078), rock, "head", .025); s.ball(H + V(.222, -.130, 0), V(.090, .078, .188), lava, "head", .004)
    s.limb(H + V(.262, -.232, .170), H + V(.300, -.240, 0), .056, .066, rock, "head", .03); s.limb(H + V(.262, -.232, -.170), H + V(.300, -.240, 0), .056, .066, rock, "head", .03); s.limb(H + V(.275, -.045, 0), H + V(.215, -.075, .20), .036, .034, dark, "head", .02); s.limb(H + V(.275, -.045, 0), H + V(.215, -.075, -.20), .036, .034, dark, "head", .02)
    [s.slab(H + V(.300 - 1.6 * z * z, -.096, z), V(.022, .034, .026), tooth, "head", bevel=.007) for z in (-.105, .035, .105)]; [s.slab(H + V(.310 - 1.6 * z * z, -.172, z), V(.022, .032, .028), tooth, "head", bevel=.007) for z in (-.070, .075)]
    # what lives on it: umbrella pines, two houses, a terrace of vines
    for x, y, z, h, r, b in ((-.12, 1.58, .54, .30, .155, "arm_r"), (.04, 1.57, .62, .20, .110, "arm_r"), (-.22, 1.62, -.30, .30, .150, "chest"), (-.32, 1.50, .16, .24, .130, "chest")): o = V(x, y - .06, z); s.limb(o, o + V(.02, h, 0), .022, .016, trunk, b); [s.limb(o + V(.02, h * .75, 0), o + V(.02 + a * r * .55, h + .01, c * r * .55), .012, .008, trunk, b, .006) for a, c in AROUND(4)]; s.ball(o + V(.02, h + .040, 0), V(r, r * .42, r), green, b, .02); [s.ball(o + V(.02 + a * r * .58, h + .055, c * r * .58), V(r * .46, r * .32, r * .46), green, b, .02) for a, c in AROUND(6)]
    for x, y, z, k, a in ((-.02, 1.64, -.52, 1.0, 20), (.08, 1.60, -.66, .74, -15)): o = V(x, y, z); R = rot(Y, a); s.slab(o, V(.075, .080, .065) * k, wall, "arm_l", R=R, bevel=.006); [s.slab(o + R @ V(0, .098 * k, .036 * d * k), V(.086, .012, .046) * k, roof, "arm_l", R=R @ rot(X, 34 * d), bevel=.004) for d in (1, -1)]; s.slab(o + R @ V(.076 * k, -.02 * k, 0), V(.006, .040, .020) * k, trunk, "arm_l", R=R); [s.slab(o + R @ V(.076 * k, .035 * k, .038 * d * k), V(.006, .016, .013) * k, hot, "arm_l", R=R) for d in (1, -1)]
    for i in range(3): [s.ball(V(-.36 + .03 * i, 1.30 + i * .10, z), V(.045, .045, .050), vine, "chest", .012) for z in np.linspace(-.30, .24 - .1 * i, 8)]
    s.joints["hair"] = V(-.02, 1.94, 0); flame(s, V(-.02, 1.93, 0), .62, hot); [flame(s, V(-.02 + a * .06, 1.94, b * .06), .36, lava) for a, b in AROUND(4)]; s.lit = [(V(-.02, 1.98, 0), .16, .6)]; return s, dict(voxel=.0112, faces=30000)

# ---------------------------------------------------------------- buildings
def mouth(s, o, a, b, w, h, bk, em, dk, wd, frame=.030, bone="root"):
    """An arched oven mouth facing (a, b) with the fire inside it and a stone sill."""
    R = out(a, b); d = V(a, 0, b); s.slab(o + d * .015 + V(0, h * .30, 0), V(.05, h * .62 + frame, w + frame), bk, bone, .01, R=R, bevel=w * .62); s.slab(o + d * .055 + V(0, h * .32, 0), V(.05, h * .60, w), bk, bone, .004, R=R, bevel=w * .60, cut=True); s.slab(o + d * .005 + V(0, h * .30, 0), V(.022, h * .58, w * .98), em, bone, R=R, bevel=w * .58)
    [s.limb(o + d * .050 + R @ V(0, -h * .10 + .012 * i, z - .05), o + d * .050 + R @ V(0, -h * .02, z + .05), .014, .014, wd, bone) for i, z in enumerate((-w * .35, w * .25))]; s.slab(o + d * .070 + V(0, -h * .36, 0), V(.060, .016, w * 1.35), dk, bone, R=R, bevel=.006)
def awning(s, o, a, b, w, d, cl, cr, bone="root"):
    """Striped cloth on two iron arms."""
    R = out(a, b); n = 7
    for i in range(n): z = (i - (n - 1) / 2) * 2 * w / n; s.slab(o + R @ V(d * .5, -d * .22, z), V(d * .54, .009, w / n), cl if i % 2 == 0 else cr, bone, .002, R=R @ rot(Z, -24), bevel=.004); s.ball(o + R @ V(d * 1.0, -d * .47, z), V(.008, .030, w / n), cl if i % 2 == 0 else cr, bone, .002, R=R)
def tower(team):
    """A wood oven built like a watchtower: tufa below, brick dome with the fire at every window, chimney alight."""
    t = T[team]; s = Creature(dict(hips=(0, 5, 0), cape1=(0, 1.02, 0), hair=(0, 2.0, 0)), size=2.6, floor=-.01); st, bk, tr, br, tl, em, wd, cl, cr, fl = s.mat(t["stone"], STONE), s.mat(t["brick"], STONE), s.mat(t["stone2"], STONE), s.mat(t["metal"], METAL), s.mat(t["tile"], LEATHER, rough=.18), s.mat(FIRE, GLOW, glow=4.0), s.mat((.36, .23, .13), WOOD), s.mat(t["cloth"], CLOTH), s.mat(t["cloth2"], CLOTH), s.mat(HOT, GLOW, glow=6.0)
    octagon(s, -.02, .085, .60, tr); octagon(s, .085, .165, .52, st); s.lathe(V(0, .15, 0), [(0, .435), (.10, .395), (.45, .325), (.80, .300)], st, "root"); s.masonry = {0: (.105, 14, .34), 1: (.050, 26, .42)}
    for a, b in AROUND(4, .785): R = out(a, b); s.slab(V(a * .42, .34, b * .42), V(.080, .26, .060), tr, "root", R=R @ rot(Z, 7), bevel=.02); s.lathe(V(a * .44, .56, b * .44), [(0, .035), (.045, .062), (.075, .058)], br, "root"); s.ball(V(a * .44, .655, b * .44), V(.072, .050, .072), s.mat(BASIL, HAIR) if (a > 0) == (b > 0) else s.mat((.80, .10, .10), HAIR), "root", .02)
    s.slab(V(.375, .33, 0), V(.055, .190, .115), tr, "root", bevel=.05); s.slab(V(.420, .30, 0), V(.03, .160, .080), tr, "root", bevel=.004, cut=True); s.slab(V(.396, .30, 0), V(.012, .160, .078), wd, "root", bevel=.004); [s.slab(V(.410, .20 + .10 * i, 0), V(.006, .008, .074), br, "root", bevel=.002) for i in range(3)]; s.ball(V(.414, .30, .050), .013, br, "root")
    # working balcony, tiles round its edge
    for a, b in AROUND(12): s.slab(V(a * .36, .905, b * .36), V(.085, .045, .028), tr, "root", R=out(a, b) @ rot(Z, 24), bevel=.012)
    octagon(s, .945, 1.005, .500, st); octagon(s, 1.005, 1.030, .520, tr)
    for i in range(8):
        a, b = AROUND(8)[i]; R = out(a, b); [s.slab(V(a * .505, .974, b * .505) + R @ V(0, 0, (j - 2) * .080), V(.012, .024, .036), tl if j % 2 == 0 else cr, "root", R=R @ rot(X, 45 if j % 2 else 0) if False else R, bevel=.004) for j in range(5)]
    [s.limb(V(a * .47, 1.02, b * .47), V(a * .47, 1.16, b * .47), .012, .012, br, "root") for a, b in AROUND(16, .196)]; s.ring(V(0, 1.165, 0), .472, .014, br, "root")
    # the oven
    s.lathe(V(0, 1.02, 0), [(0, .375), (.20, .385), (.36, .350), (.50, .275), (.60, .180), (.66, .120)], bk, "root", .01); s.ring(V(0, 1.035, 0), .385, .026, tr, "root"); [s.ring(V(0, y, 0), r, .016, tl, "root") for y, r in ((1.42, .345), (1.53, .270))]; [mouth(s, V(a * .355, 1.17, b * .355), a, b, .115, .19, tr, em, st, wd) for a, b in AROUND(4)]
    s.lathe(V(0, 1.64, 0), [(0, .135), (.04, .125), (.28, .098), (.30, .125), (.35, .130)], bk, "root", .01); s.ring(V(0, 1.965, 0), .118, .020, br, "root"); s.ball(V(0, 1.99, 0), V(.095, .06, .095), bk, "root", .004, cut=True); s.joints["hair"] = V(0, 1.95, 0); flame(s, V(0, 1.94, 0), .50, fl); s.ball(V(0, 2.03, 0), V(.110, .115, .110), fl, "hair", .05)
    for a, b in AROUND(2, 1.5708) + AROUND(2): R = out(a, b); o = V(a * .525, .985, b * .525); s.limb(o + R @ V(0, 0, .12), o - R @ V(0, 0, .12), .012, .012, br, "root"); s.slab(o + V(a * .004, -.19, b * .004), V(.009, .18, .100), cl, "cape1", R=R, bevel=.005); s.slab(o + V(a * .012, -.19, b * .012), V(.006, .18, .032), cr, "cape1", R=R, bevel=.004); s.slab(o + V(0, -.395, 0), V(.03, .055, .055), cl, "cape1", R=R @ rot(X, 45), bevel=.004, cut=True)
    s.lit = [(V(0, 2.0, 0), .14, .6)] + [(V(a * .42, 1.20, b * .42), .14, .55) for a, b in AROUND(4)]; return s, dict(voxel=.0092, faces=46000)
def core(team):
    """The Great Oven: a tiled dome the size of a chapel, burning since somebody's great-grandmother."""
    t = T[team]; s = Creature(dict(hips=(0, 5, 0), hair=(0, 1.72, 0), cape1=(0, .9, 0)), dict(PEOPLE, arm_r=7, arm_l=7, leg_r=7, leg_l=7), size=3.6, floor=-.01); st, tl, tr, br, em, fl, bk, wd, cr, cl = s.mat(t["stone"], STONE), s.mat(t["tile"], LEATHER, rough=.16), s.mat(t["stone2"], STONE), s.mat((.92, .68, .28), METAL, rough=.25), s.mat(FIRE, GLOW, glow=4.4), s.mat(HOT, GLOW, glow=6.0), s.mat(t["brick"], STONE), s.mat((.40, .25, .14), WOOD), s.mat(t["cloth2"], LEATHER, rough=.2), s.mat(t["cloth"], CLOTH)
    s.masonry = {0: (.10, 26, .7), 2: (.10, 22, .8), 6: (.045, 40, .6)}; octagon(s, -.02, .08, .94, tr); octagon(s, .08, .16, .82, st); octagon(s, .16, .22, .74, tr); s.lathe(V(0, .20, 0), [(0, .66), (.34, .64), (.38, .68), (.42, .68)], st, "root"); [s.slab(V(.88 - i * .10, .035 + i * .04, 0), V(.10, .035 + i * .04, .24), st, "root", bevel=.008) for i in range(3)]
    # dome in rows of glazed tiles, two colours
    prof = lambda h: .64 * np.sqrt(max(0, 1 - (h / .78) ** 2)); s.lathe(V(0, .60, 0), [(h, prof(h)) for h in np.linspace(0, .72, 9)], tl, "root")
    for r in range(8):
        h = .05 + r * .085; q = prof(h); n = int(2 * np.pi * q / .115); tilt = np.degrees(np.arctan2(prof(h - .03) - prof(h + .03), .06))
        for i, (a, b) in enumerate(AROUND(n, .5 * (r % 2) * 2 * np.pi / n)): s.slab(V(a * q, .60 + h, b * q), V(.014, .040, .050), cr if (i + r) % 3 == 0 else tl, "root", .003, R=out(a, b) @ rot(Z, tilt), bevel=.010)
    s.ring(V(0, .605, 0), .655, .034, br, "root"); [s.ring(V(0, .60 + h, 0), prof(h) + .012, .016, br, "root") for h in (.35, .60)]
    torch = iter(["arm_r", "arm_l", "leg_r", "leg_l"])
    for a, b in AROUND(4): mouth(s, V(a * .665, .36, b * .665), a, b, .165, .24, bk, em, tr, wd, frame=.055)
    for i, (a, b) in enumerate(AROUND(4, .785)):
        c = V(a * .80, .16, b * .80); s.slab(c + V(0, .06, 0), V(.085, .08, .085), tr, "root", bevel=.012, R=out(a, b)); s.limb(c + V(0, .12, 0), c + V(0, .50, 0), .046, .040, st, "root", .01); s.lathe(c + V(0, .48, 0), [(0, .045), (.03, .078), (.06, .082)], br, "root"); q = next(torch); s.joints[q] = c + V(0, .54, 0); flame(s, c + V(0, .53, 0), .30, fl, bone=q)
        g = AROUND(4, .785)[(i + 1) % 4]; e = V(g[0] * .80, .66, g[1] * .80); o = c + V(0, .50, 0); P = [o * (1 - f) + e * f + V(0, -.16 * np.sin(np.pi * f), 0) for f in np.linspace(0, 1, 8)]
        if i != 3: [s.ball(P[j], V(.020, .026, .020), (cl, cr, wd)[j % 3], "root", .002) for j in range(1, 7)]; [s.limb(P[j], P[j + 1], .005, .005, wd, "root", .002) for j in range(7)]
    # stacked wood, chimney with a crown of iron
    for a, b in AROUND(2, 2.36): R = out(a, b); [s.limb(V(a * .60, .27 + .05 * j, b * .60) + R @ V(.13, 0, -.10 + .05 * i + .025 * (j % 2)), V(a * .60, .27 + .05 * j, b * .60) + R @ V(.26, 0, -.10 + .05 * i + .025 * (j % 2)), .024, .024, wd, "root", .002) for j in range(3) for i in range(5 - j)]
    s.lathe(V(0, 1.28, 0), [(0, .23), (.05, .185), (.26, .150), (.29, .205), (.35, .215)], bk, "root", .01); s.ball(V(0, 1.68, 0), V(.155, .10, .155), bk, "root", .004, cut=True); s.ring(V(0, 1.62, 0), .205, .022, br, "root"); [s.limb(V(a * .205, 1.62, b * .205), V(a * .245, 1.76, b * .245), .020, .004, br, "root", .01) for a, b in AROUND(8)]
    s.joints["hair"] = V(0, 1.60, 0); flame(s, V(0, 1.58, 0), .66, fl); s.ball(V(0, 1.72, 0), V(.165, .18, .165), fl, "hair", .08); [flame(s, V(a * .09, 1.60, b * .09), .40, fl) for a, b in AROUND(4, .5)]
    s.lit = [(V(0, 1.66, 0), .16, .6)] + [(V(a * .74, .40, b * .74), .20, .5) for a, b in AROUND(4)]; return s, dict(voxel=.0098, faces=56000)
def post(_=0):
    """A coffee bar for one: marble counter, striped roof, and on top of it a pot that would do for the whole street."""
    s = Creature(dict(hips=(0, 5, 0), hair=(0, 2.02, 0), cape1=(0, 2.3, 0)), floor=-.03); wd, mar, br, st, cr, red, blk, cof, cup, fl, sac = s.mat((.34, .17, .09), WOOD, rough=.4), s.mat((.92, .90, .86), LEATHER, rough=.16), s.mat((.85, .60, .26), METAL, rough=.25), s.mat((.80, .81, .84), METAL, rough=.18), s.mat((.95, .92, .83), CLOTH), s.mat((.66, .30, .14), CLOTH), s.mat((.08, .07, .08), LEATHER, rough=.3), s.mat((.16, .07, .03), LEATHER, rough=.15), s.mat((.97, .96, .94), LEATHER, rough=.12), s.mat((1.0, 1.0, 1.0), GLOW, glow=5.0), s.mat((.72, .58, .38), CLOTH)
    octagon(s, -.03, .07, .74, s.mat((.40, .38, .40), STONE)); octagon(s, .07, .82, .50, wd); [s.slab(V(a * .505, .44, b * .505), V(.012, .27, .135), red, "root", R=out(a, b), bevel=.01) for a, b in AROUND(8)]; octagon(s, .82, .88, .62, mar); s.ring(V(0, .20, 0), .60, .018, br, "root"); [s.limb(V(a * .50, .20, b * .50), V(a * .60, .20, b * .60), .012, .012, br, "root") for a, b in AROUND(8)]
    for a, b in AROUND(4, .785): s.limb(V(a * .44, .85, b * .44), V(a * .44, 1.62, b * .44), .026, .024, br, "root")
    for i, (a, b) in enumerate(AROUND(16)): s.limb(V(a * .10, 1.86, b * .10), V(a * .80, 1.56, b * .80), .030, .150, cr if i % 2 else red, "root", .003, flat=(1, 3.4, 1)); s.ball(V(a * .88, 1.50, b * .88), V(.030, .085, .125), cr if i % 2 else red, "root", .003, R=out(a, b))
    s.lathe(V(0, 1.80, 0), [(0, .22), (.05, .24), (.09, .23)], br, "root"); [s.limb(V(a * .20, 1.86, b * .20), V(a * .26, 2.14, b * .26), .018, .016, blk, "root") for a, b in AROUND(4, .4)]; s.ring(V(0, 2.14, 0), .26, .018, blk, "root"); s.joints["hair"] = V(0, 1.88, 0); [flame(s, V(a * .10, 1.88, b * .10), .24, fl) for a, b in AROUND(5)]; s.ball(V(0, 1.96, 0), V(.15, .07, .15), fl, "hair", .05)
    P = V(0, 2.15, 0)
    def facet(prof, m):
        ys, rs = np.array(prof).T
        def fn(p): q = p - P; a = np.arctan2(q[:, 2], q[:, 0]); l = np.hypot(q[:, 0], q[:, 2]) * np.cos((a + np.pi / 8) % (np.pi / 4) - np.pi / 8); return np.maximum((l - np.interp(q[:, 1], ys, rs)) * .85, np.maximum(ys[0] - q[:, 1], q[:, 1] - ys[-1]))
        R = rs.max() * 1.1; s.add(fn, P + V(-R, ys[0], -R), P + V(R, ys[-1], R), m, "root", .006)
    facet([(0, .30), (.05, .31), (.36, .205)], st); s.ring(P + V(0, .375, 0), .200, .026, br, "root"); facet([(.39, .20), (.72, .30)], st); s.lathe(P, [(.72, .31), (.755, .27), (.80, .06)], st, "root"); s.ball(P + V(0, .85, 0), V(.05, .06, .05), blk, "root"); s.limb(P + V(.25, .58, 0), P + V(.42, .74, 0), .080, .030, st, "root", .03); s.limb(P + V(-.27, .68, 0), P + V(-.50, .66, 0), .034, .034, blk, "root", .02); s.limb(P + V(-.50, .66, 0), P + V(-.46, .30, 0), .034, .030, blk, "root", .02); s.ball(P + V(.26, .20, .10), V(.02, .026, .026), br, "root")
    for i, (a, b) in enumerate(AROUND(6, .2)): c = V(a * .50, .885, b * .50); s.lathe(c, [(0, .060), (.010, .066)], cup, "root"); s.lathe(c, [(.008, .026), (.055, .042)], cup, "root"); s.lathe(c, [(.050, .034), (.057, .034)], cof, "root")
    s.lathe(V(-.30, .07, .66), [(0, .13), (.12, .16), (.24, .13), (.29, .09)], sac, "root", .02); s.ball(V(-.30, .34, .66), V(.075, .03, .075), cof, "root", .004); s.lathe(V(-.02, .06, .74), [(0, .10), (.10, .125), (.18, .11)], sac, "root", .02); s.ball(V(-.02, .235, .74), V(.085, .03, .085), cof, "root", .004)
    s.lit = [(V(0, 1.95, 0), .30, .5)]; return s, dict(voxel=.0125, faces=15000)
def lotto(_=0):
    """The lottery table: a cloth to the ground, the wicker basket the numbers come out of, a card of tiles, coins, beans to cover them, and a lucky horn."""
    s = Creature(dict(hips=(0, 5, 0), hair=(0, 9, 0), cape1=(0, .62, 0)), floor=-.02); wd, red, cr, wk, wk2, br, tl, bn, grn, hn = s.mat((.40, .22, .11), WOOD, rough=.5), s.mat((.74, .10, .10), CLOTH), s.mat((.95, .92, .84), CLOTH), s.mat((.80, .58, .30), WOOD, rough=.6), s.mat((.60, .38, .17), WOOD, rough=.6), s.mat((.96, .74, .28), METAL, rough=.22), s.mat((.97, .95, .88), LEATHER, rough=.25), s.mat((.42, .20, .10), LEATHER, rough=.3), s.mat(BASIL, LEATHER, rough=.4), s.mat((.90, .06, .05), LEATHER, rough=.12)
    s.lathe(V(0, .70, 0), [(0, .80), (.035, .82), (.06, .80)], cr, "root"); prof = [(-.70, .92), (-.45, .84), (-.02, .80), (.02, .80)]
    def skirt(p): q = p - V(0, .70, 0); a = np.arctan2(q[:, 2], q[:, 0]); r = np.hypot(q[:, 0], q[:, 2]); h = q[:, 1]; R = np.interp(h, [b[0] for b in prof], [b[1] for b in prof]) + .045 * np.sin(a * 14) * np.clip(-h / .5, 0, 1); return np.maximum((r - R) * .75, np.maximum(-.70 - h, h - .02))
    s.add(skirt, V(-1.05, 0, -1.05), V(1.05, .74, 1.05), red, "root", .004); s.ring(V(0, .715, 0), .815, .026, br, "root"); [s.ball(V(a * .885, .20, b * .885), V(.07, .07, .025), cr, "root", .003, R=out(b, -a)) for a, b in AROUND(14, .22)]; [s.limb(V(a * .815, .70, b * .815), V(a * .835, .60, b * .835), .020, .030, br, "root") for a, b in AROUND(20)]
    B = V(-.18, .75, -.12); s.lathe(B, [(0, .20), (.10, .29), (.26, .33), (.40, .27), (.50, .20)], wk, "root", .01); [s.ring(B + V(0, h, 0), r, .020, wk2 if i % 2 else wk, "root") for i, (h, r) in enumerate([(.02, .22), (.08, .275), (.14, .312), (.20, .330), (.26, .335), (.32, .315), (.38, .285), (.44, .245)])]; [s.limb(B + V(a * .30, .06, b * .30), B + V(a * .345, .26, b * .345), .013, .013, wk2, "root") for a, b in AROUND(16)]; [s.limb(B + V(a * .345, .26, b * .345), B + V(a * .215, .50, b * .215), .013, .013, wk2, "root") for a, b in AROUND(16)]
    s.ring(B + V(0, .50, 0), .205, .034, wk2, "root"); s.ball(B + V(0, .56, 0), V(.17, .13, .17), s.mat((.10, .07, .05), CLOTH), "root", .01, cut=True); [s.slab(B + V(a * .085, .49 + .03 * (i % 2), b * .085), V(.055, .020, .055), tl, "root", R=rot(X, 24 * a) @ rot(Z, 26 * b) @ rot(Y, 40 * i), bevel=.014) for i, (a, b) in enumerate(AROUND(5))]; [s.limb(B + V(0, .50 + .22 * np.sin(q), .20 * np.cos(q)), B + V(0, .50 + .22 * np.sin(q + .314), .20 * np.cos(q + .314)), .020, .020, wk2, "root") for q in np.arange(0, 3.1, .314)]
    C = V(.36, .768, .30); R = rot(Y, 24); s.slab(C, V(.24, .010, .34), cr, "root", R=R, bevel=.006); [s.slab(C + R @ V(.05 * (i - 1.5) * 2.1, .014, .062 * (j - 2) * 2), V(.040, .008, .050), tl if (i * 3 + j) % 4 else s.mat((.98, .80, .30), LEATHER, rough=.3), "root", R=R, bevel=.006) for i in range(4) for j in range(5)]; [s.ball(C + R @ V(a, .034, b), V(.022, .015, .030), bn, "root", R=rot(Y, 70 * k)) for k, (a, b) in enumerate([(-.15, -.24), (.05, .0), (.15, .24), (-.05, .12), (.16, -.12)])]
    for k, (a, b, n) in enumerate([(.10, .58, 4), (-.04, .62, 2), (.48, -.22, 5), (.60, -.12, 3), (.40, -.38, 2)]): [s.lathe(V(a, .765 + .020 * j, b) + V(.006 * (j % 2), 0, .005 * (j % 3)), [(0, .050), (.014, .050)], br, "root") for j in range(n)]
    [s.slab(V(a, .785, b), V(.050, .018, .050), tl, "root", R=rot(Y, q), bevel=.014) for a, b, q in ((-.52, .28, 20), (-.38, .44, 60), (-.60, .06, 5), (-.22, .52, 80))]
    # the horn on its stand
    H = V(.52, .76, -.46); s.lathe(H, [(0, .10), (.02, .11), (.05, .05)], br, "root"); s.limb(H, H + V(0, .52, 0), .016, .014, br, "root"); s.limb(H + V(0, .52, 0), H + V(-.16, .50, .10), .013, .010, br, "root"); P = [H + V(-.16, .46, .10), H + V(-.15, .36, .10), H + V(-.18, .26, .11), H + V(-.25, .17, .13), H + V(-.33, .14, .16)]; [s.limb(P[i], P[i + 1], (.060, .056, .044, .026)[i], (.056, .044, .026, .006)[i], hn, "root", .012) for i in range(4)]; s.ring(H + V(-.16, .47, .10), .058, .014, br, "root")
    return s, dict(voxel=.0095, faces=15000)
# ---------------------------------------------------------------- the neighbours. They take no part, but they live here
def lips(s, c, k, wide=.030, col=(.70, .24, .20), shout=0.0):
    """A mouth for somebody in the street. shout opens it."""
    if HERE and sum(HERE[0]) < 1.0: col = (.46, .20, .17)
    if shout: s.ball(c + V(.132, -.082, 0) * k, V(.020, .016 + .020 * shout, .034) * k, s.mat((.20, .04, .04), LEATHER, rough=.6), "head", .002); s.ball(c + V(.146, -.066, 0) * k, V(.008, .006, .024) * k, s.mat((.97, .95, .90), LEATHER, rough=.3), "head", .001); s.ball(c + V(.142, -.100, 0) * k, V(.010, .008, .018) * k, s.mat((.82, .30, .28), SKIN, rough=.4), "head", .002)
    else: m = s.mat(col, SKIN, rough=.4); s.limb(c + V(.147, -.080, .4 * wide) * k, c + V(.147, -.080, -.4 * wide) * k, .0095 * k, .0095 * k, m, "head", .004); [s.limb(c + V(.147, -.080, .4 * wide * z) * k, c + V(.136, -.070, 1.25 * wide * z) * k, .0090 * k, .0045 * k, m, "head", .004) for z in (1, -1)]
def flat_cap(s, c, m, k): s.ball(c + V(-.022, .100, 0) * k, V(.168, .072, .166) * k, m, "head", .02); s.ball(c + V(.125, .072, 0) * k, V(.080, .016, .104) * k, m, "head", .02); s.ball(c + V(-.02, .172, 0) * k, V(.018, .010, .018) * k, m, "head", .004)
def sweeper(_=0):
    """Somebody's grandmother. The step in front of her door has been clean since 1961."""
    t = dict(skin=(.80, .57, .43), hair=(.72, .71, .72), cloth=(.36, .16, .38), metal=(.30, .10, .10)); s = Creature({}); c, m = cook(s, t, .22, .34, .160, hr=.140, mous=None, coat=(.20, .30, .46)); dk, ap, wd, st, shawl = s.mat((.16, .11, .10), LEATHER), s.mat((.93, .88, .78), CLOTH), s.mat((.56, .36, .19), WOOD), s.mat((.86, .68, .34), HAIR), m["cl"]
    limbs(s, m["ja"], m["sk"], dk, .20, .050, .065, (0, .47, .135), (.24, .40, .10), (.20, .47, -.11), ar=.038); s.lathe(V(0, .06, 0), [(0, .225), (.12, .200), (.26, .150)], m["ja"], "root", thick=.012, folds=9, amp=.014); s.lathe(V(.012, .085, 0), [(0, .228), (.12, .204), (.25, .158)], ap, "root", thick=.010, folds=5, amp=.010, R=rot(Y, 180), open_front=2.2)
    s.lathe(V(0, .40, 0), [(0, .190), (.08, .165), (.16, .085)], shawl, "chest", thick=.014, folds=8, amp=.010); s.ball(c + V(-.118, .070, 0), V(.066, .062, .066), m["ha"], "head", .012); [s.ball(c + V(-.03 + .03 * i, .118 - .02 * i, 0), V(.10, .03, .11), m["ha"], "head", .02) for i in range(2)]
    k = .140 / .150; gd = s.mat((.95, .70, .24), METAL, rough=.22); lips(s, c, k); [s.ring(c + V(.010, -.066, .150 * z) * k, .024 * k, .009 * k, gd, "head") or s.ring(c + V(.150, .030, .052 * z) * k, .038 * k, .0085 * k, gd, "head", R=rot(Z, -90)) for z in (1, -1)]; s.limb(c + V(.154, .032, .018) * k, c + V(.154, .032, -.018) * k, .0085 * k, .0085 * k, gd, "head", .002)
    a, b = V(.17, .66, .08), V(.36, .10, .13); s.limb(a, b, .014, .014, wd, "arm_r"); d = (b - a) / np.linalg.norm(b - a); s.limb(b - d * .05, b + d * .02, .026, .034, m["cl"], "arm_r"); [s.limb(b, b + d * .085 + V(0, 0, z), .022, .017, st, "arm_r", .01) for z in (-.055, -.028, 0, .028, .055)]
    return s, dict(voxel=.0054, faces=5600)
def signora(_=0):
    """Somebody else's grandmother, on her balcony. The stairs are not what they were, so what goes out goes out on a rope."""
    t = dict(skin=(.78, .55, .41), hair=(.86, .85, .84), cloth=(.14, .36, .50), metal=(.30, .10, .10)); s = Creature({}, floor=-.12); c, m = cook(s, t, .22, .34, .165, hr=.140, mous=None, coat=(.60, .16, .26), kind=1.0); k = .140 / .150; gd, st, ir, gr, gr2, dk, pot, leaf, fl = s.mat((.95, .70, .24), METAL, rough=.22), s.mat((.74, .68, .58), STONE), s.mat((.09, .10, .11), METAL, rough=.5), s.mat((.13, .38, .26), WOOD, rough=.55), s.mat((.09, .28, .19), WOOD, rough=.55), s.mat((.05, .05, .07), WOOD, rough=.9), s.mat((.68, .33, .18), CLOTH), s.mat((.16, .40, .12), CLOTH), s.mat((.88, .10, .14), CLOTH)
    limbs(s, m["ja"], m["sk"], dk, .20, .050, .065, (0, .47, .135), (.335, .47, .035), (.300, .41, -.040), ar=.040); s.lathe(V(0, .0, 0), [(0, .235), (.14, .205), (.32, .155)], m["ja"], "root", thick=.012, folds=9, amp=.014); s.lathe(V(0, .40, 0), [(0, .195), (.08, .168), (.16, .085)], m["cl"], "chest", thick=.014, folds=8, amp=.010)
    lips(s, c, k, wide=.050); [s.ring(c + V(.010, -.066, .150 * z) * k, .026 * k, .012 * k, gd, "head") or s.ring(c + V(.150, .030, .052 * z) * k, .040 * k, .0115 * k, gd, "head", R=rot(Z, -90)) for z in (1, -1)]; s.limb(c + V(.154, .032, .018) * k, c + V(.154, .032, -.018) * k, .0115 * k, .0115 * k, gd, "head", .002)
    rosy = s.mat((.90, .42, .36), SKIN); [s.ball(c + V(.116, -.034, .078 * z) * k, V(.022, .024, .028) * k, rosy, "head", .012) for z in (1, -1)]
    # her hair is up for the evening: a row of curlers from the brow to the neck, and a shorter one at each side
    s.ball(c + V(-.020, .062, 0) * k, V(.128, .100, .132) * k, m["ha"], "head", .012); pink, sky = s.mat((.95, .36, .52), LEATHER, rough=.4), s.mat((.30, .62, .82), LEATHER, rough=.4)
    for i, g in enumerate((36, 68, 100, 132, 162)):
        g = np.radians(g); at = c + V(-.020, .050, 0) * k + V(np.cos(g) * .148, np.sin(g) * .134, 0) * k; w = [.050, .062, .064, .060, .050][i]; col = pink if i % 2 == 0 else sky
        s.limb(at + V(0, 0, w + .012), at - V(0, 0, w + .012), .029 * k, .029 * k, col, "head", .001); [s.limb(at + V(0, 0, (w * .52 + .009) * z), at + V(0, 0, (w * .52 - .009) * z), .037 * k, .037 * k, m["ha"], "head", .001) for z in (1, -1)]
    for z in (1, -1):
        for x, y in ((.045, .072), (-.030, .080), (-.100, .055)): at = c + V(x, y, .128 * z) * k; s.limb(at + V(.034, 0, 0), at - V(.034, 0, 0), .026 * k, .026 * k, sky if x < 0 else pink, "head", .001); s.limb(at + V(.009, 0, 0), at - V(.009, 0, 0), .034 * k, .034 * k, m["ha"], "head", .001)
    ap, mid = s.mat((.95, .92, .84), CLOTH), s.mat((.98, .74, .16), CLOTH); s.lathe(V(.014, .020, 0), [(0, .240), (.14, .212), (.31, .163)], ap, "root", thick=.010, folds=5, amp=.008, R=rot(Y, 180), open_front=2.1)
    for j, (a, y) in enumerate(((-.62, .07), (-.20, .05), (.24, .08), (.64, .06), (-.42, .16), (.02, .17), (.45, .18), (-.22, .26), (.25, .27))):
        r = np.interp(y, (.02, .16, .33), (.252, .224, .175)); p = V(.014 + np.cos(a) * r, y, np.sin(a) * r); [s.ball(p + V(-np.sin(a) * np.cos(q), np.sin(q), np.cos(a) * np.cos(q)) * .014, V(.011, .011, .011), fl if j % 2 else m["cl"], "root", .001) for q in np.arange(5) * 1.257]; s.ball(p + V(np.cos(a), 0, np.sin(a)) * .006, V(.009, .009, .009), mid, "root", .001)
    # the balcony, its door and what grows on it
    s.slab(V(.10, -.045, 0), V(.31, .035, .50), st, "root", bevel=.012); s.slab(V(.10, -.090, 0), V(.27, .020, .46), st, "root", bevel=.010); s.limb(V(.38, .315, -.47), V(.38, .315, .47), .015, .015, ir, "root"); [s.limb(V(-.18, .315, .47 * z), V(.38, .315, .47 * z), .015, .015, ir, "root") for z in (1, -1)]
    [s.limb(V(.38, 0, z), V(.38, .315, z), .0085, .0085, ir, "root") for z in np.linspace(-.47, .47, 13)]; [s.limb(V(x, 0, .47 * z), V(x, .315, .47 * z), .0085, .0085, ir, "root") for x in (-.10, 0, .10, .20, .29) for z in (1, -1)]
    s.slab(V(-.205, .36, 0), V(.010, .37, .21), dk, "root", bevel=.004); [s.slab(V(-.185, .36, .335 * z), V(.016, .38, .125), gr, "root", bevel=.005) for z in (1, -1)]; [s.slab(V(-.168, .08 + .062 * i, .335 * z), V(.010, .018, .095), gr2, "root", R=rot(Z, 24), bevel=.003) for i in range(10) for z in (1, -1)]
    for i, z in enumerate((-.36, .33)): s.lathe(V(.27, -.01, z), [(0, .050), (.09, .066), (.105, .070)], pot, "root"); [s.ball(V(.27 + .055 * a, .125 + .03 * (j % 2), z + .060 * b), V(.034, .024, .034), leaf, "root", .004) for j, (a, b) in enumerate(AROUND(7))]; [s.ball(V(.28 + .050 * a, .175 + .014 * (j % 3), z + .052 * b), V(.023, .020, .023), fl, "root", .003) for j, (a, b) in enumerate(AROUND(6, .4 + i))]
    return s, dict(voxel=.0052, faces=16000)
def panaro(_=0):
    """The basket. Goes down empty with a list in it, or full for whoever happens to be standing there."""
    s = Creature({}, floor=-9); wk, wk2, rp, bd, bd2, cl, cl2, le, lf, sa, ch = s.mat((.80, .58, .30), WOOD, rough=.6), s.mat((.58, .36, .16), WOOD, rough=.6), s.mat((.86, .74, .50), CLOTH), s.mat((.84, .54, .24), CLOTH, rough=.6), s.mat((.95, .78, .50), CLOTH), s.mat((.95, .93, .88), CLOTH), s.mat((.80, .12, .12), CLOTH), s.mat((.98, .82, .12), LEATHER, rough=.3), s.mat((.22, .50, .16), CLOTH), s.mat((.62, .10, .09), LEATHER, rough=.35), s.mat((.97, .92, .74), LEATHER, rough=.35)
    s.lathe(V(0, 0, 0), [(0, .20), (.10, .255), (.22, .290), (.28, .295)], wk, "root", .01); s.ball(V(0, .31, 0), V(.262, .10, .262), wk2, "root", .01, cut=True)
    [s.ring(V(0, h, 0), r, .017, wk2 if i % 2 else wk, "root") for i, (h, r) in enumerate([(.015, .205), (.06, .238), (.105, .262), (.15, .278), (.195, .290), (.24, .297)])]; [s.limb(V(a * .212, .01, b * .212), V(a * .305, .27, b * .305), .011, .011, wk2, "root") for a, b in AROUND(18)]; s.ring(V(0, .285, 0), .298, .027, wk2, "root")
    top = V(0, .86, 0); [s.limb(V(a * .295, .29, b * .295), top, .011, .011, rp, "root", .004) for a, b in AROUND(4, .785)]; s.ball(top, V(.034, .040, .034), rp, "root", .006)
    s.lathe(V(.0, .20, .0), [(0, .24), (.07, .262), (.115, .300), (.075, .345)], cl, "root", thick=.012, folds=11, amp=.016); [s.slab(V(a * .335, .285, b * .335), V(.007, .036, .030), cl2, "root", R=out(a, b), bevel=.004) for a, b in AROUND(11, .15)]
    s.limb(V(-.17, .27, -.05), V(.15, .43, -.12), .062, .056, bd, "root", .01, flat=(1, .85, 1)); [s.slab(V(-.17, .27, -.05) + (V(.32, .16, -.07)) * q + V(0, .050, 0), V(.007, .012, .040), bd2, "root", R=rot(Y, 30) @ rot(Z, 24), bevel=.003) for q in (.2, .4, .6, .8)]
    s.ball(V(.09, .315, .11), V(.085, .062, .068), le, "root", .006); s.ball(V(.175, .315, .125), V(.022, .018, .018), le, "root", .012); s.ball(V(.02, .355, .155), V(.040, .008, .022), lf, "root", .003, R=rot(Z, 25)); s.ball(V(-.10, .325, .12), V(.078, .085, .078), ch, "root", .006); s.ball(V(-.10, .420, .12), V(.040, .036, .040), ch, "root", .014); s.ring(V(-.10, .395, .12), .034, .009, rp, "root")
    s.limb(V(.13, .30, -.02), V(-.02, .335, .02), .034, .030, sa, "root", .006)
    return s, dict(voxel=.0078, faces=6000)
def player(_=0):
    """Sits at every second cafe table with a hand of cards, losing since lunch. Needs a chair to sit on."""
    t = dict(skin=(.74, .50, .36), hair=(.62, .61, .62), cloth=(.62, .12, .10), metal=(.30, .22, .14)); s = Creature({}); c, m = cook(s, t, .24, .32, .140, hr=.130, coat=(.93, .92, .88)); tr, dk, ve, cp, cd, red = s.mat((.30, .27, .24), CLOTH), s.mat((.10, .08, .08), LEATHER), s.mat((.30, .20, .14), CLOTH), s.mat((.36, .33, .28), CLOTH), s.mat((.98, .97, .92), LEATHER, rough=.4), s.mat((.80, .10, .08), LEATHER, rough=.4); J = s.joints; J.update(hips=V(0, .26, 0), arm_r=V(0, .47, .125), arm_l=V(0, .47, -.125)); flat_cap(s, c, cp, .130 / .150)
    s.lathe(V(0, .25, 0), [(0, .143), (.12, .152), (.24, .128)], ve, "chest", thick=.012, R=rot(Y, 180), open_front=1.2); s.ball(V(-.01, .275, 0), V(.135, .06, .135), tr, "root", .02)
    for z in (1, -1): s.limb(V(.02, .285, .065 * z), V(.20, .285, .080 * z), .054, .046, tr, "root", .02); s.limb(V(.20, .285, .080 * z), V(.215, .07, .085 * z), .044, .036, tr, "root", .015); s.ball(V(.245, .038, .087 * z), V(.072, .038, .040), dk, "root", .01)
    for q, h in (("r", V(.235, .47, .105)), ("l", V(.225, .445, -.100))): a = J["arm_" + q]; e = (a + h) / 2 + V(-.02, -.055, .03 * np.sign(h[2])); s.limb(a, e, .044, .038, m["ja"], "arm_" + q, .02); s.limb(e, a * .2 + h * .8, .038, .034, m["ja"], "arm_" + q, .02); s.ball(h, .040, m["sk"], "arm_" + q, .012)
    [s.slab(V(.245, .490, -.100) + rot(X, q) @ V(0, .035, 0), V(.004, .052, .032), cd, "arm_l", R=rot(X, q) @ rot(Z, 14), bevel=.003) for q in (-34, -12, 10, 32)]; s.slab(V(.275, .505, .105), V(.050, .004, .034), cd, "arm_r", R=rot(Z, 20), bevel=.003); s.ball(V(.278, .512, .105), V(.014, .003, .014), red, "arm_r")
    return s, dict(voxel=.0066, faces=3600)
def musician(_=0):
    """Squeezebox on the corner. Knows eleven songs, all of them about leaving and none of them left."""
    t = dict(skin=(.70, .46, .33), hair=(.12, .08, .06), cloth=(.90, .70, .20), metal=(.86, .68, .30)); s = Creature({}); c, m = cook(s, t, .22, .36, .150, hr=.140, coat=(.16, .34, .36)); dk, cp, bx, bl, bl2, ky, br = s.mat((.10, .08, .08), LEATHER), s.mat((.22, .20, .22), CLOTH), s.mat((.74, .08, .09), LEATHER, rough=.18), s.mat((.95, .92, .84), CLOTH), s.mat((.16, .13, .14), CLOTH), s.mat((.98, .97, .93), LEATHER, rough=.3), s.mat((.92, .74, .32), METAL, rough=.25)
    flat_cap(s, c, cp, .140 / .150); limbs(s, m["ja"], m["sk"], dk, .22, .054, .070, (0, .50, .130), (.165, .40, .235), (.165, .40, -.235), ar=.040)
    [s.slab(V(.185, .40, (i - 3.5) * .034), V(.074 - .012 * (i % 2), .110 - .012 * (i % 2), .017), bl if i % 2 else bl2, "chest", bevel=.006) for i in range(8)]
    for q, z in (("r", 1), ("l", -1)): s.slab(V(.185, .40, .172 * z), V(.086, .128, .034), bx, "arm_" + q, bevel=.016); s.slab(V(.185, .40, .150 * z), V(.090, .132, .006), br, "arm_" + q, bevel=.004)
    [s.slab(V(.274, .31 + .026 * i, .185), V(.012, .010, .024), ky if i % 3 else dk, "arm_r", bevel=.003) for i in range(8)]; [s.ball(V(.272, .32 + .036 * i, -.165 - .02 * j), .009, br, "arm_l") for i in range(5) for j in range(2)]; [s.limb(V(.10, .50, .085 * z), V(-.02, .55, .095 * z), .016, .016, dk, "chest") for z in (1, -1)]
    return s, dict(voxel=.0066, faces=3800)
def zampognaro(_=0):
    """Down from the hills for the feast with a sheep's worth of bagpipe. Two tunes, and everybody cries at both."""
    t = dict(skin=(.78, .50, .37), hair=(.80, .78, .74), cloth=(.74, .10, .10), metal=(.86, .68, .30)); s = Creature({}); c, m = cook(s, t, .22, .36, .150, hr=.140, coat=(.24, .30, .20)); dk, felt, wool, skin, wd, red, gd, sock = s.mat((.24, .14, .08), LEATHER), s.mat((.30, .20, .13), CLOTH), s.mat((.93, .88, .76), CLOTH, rough=.95), s.mat((.86, .74, .54), CLOTH, rough=.8), s.mat((.40, .22, .10), WOOD, rough=.35), s.mat((.80, .12, .10), CLOTH), s.mat((.95, .74, .30), METAL, rough=.25), s.mat((.90, .87, .80), CLOTH); k = .140 / .150
    limbs(s, m["ja"], m["sk"], dk, .22, .054, .070, (0, .50, .130), (.215, .33, .070), (.205, .30, -.075), ar=.040)
    for q, z in (("r", 1), ("l", -1)): s.limb(V(0, .20, .071 * z), V(0, .075, .073 * z), .060, .052, sock, "leg_" + q, .004); [s.ring(V(0, y, .072 * z), .056, .009, dk, "leg_" + q, R=rot(X, 24 * w)) for y, w in ((.10, 1), (.14, -1), (.18, 1))]
    g = np.random.default_rng(4)                                                                   # the fleece: worn with the wool out
    s.lathe(V(0, .24, 0), [(0, .170), (.12, .172), (.25, .150), (.30, .110)], wool, "chest", thick=.012)
    for i in range(90): a = i * 2.39996; y = .25 + .28 * i / 90; r = float(np.interp(y, [.24, .36, .49, .54], [.176, .178, .156, .116])); s.ball(V(np.cos(a) * r, y, np.sin(a) * r), V(.030, .026, .030) * g.uniform(.8, 1.15), wool, "chest", .006)
    b = V(.175, .445, .0); s.ball(b, V(.092, .080, .135), skin, "chest", .02); s.ball(b + V(-.01, .02, -.10), V(.070, .070, .070), skin, "chest", .03); s.limb(b + V(.02, .03, .05), c + V(.150, -.066, .010) * k, .013, .010, wd, "chest")          # the bag, and the pipe he blows
    s.ring(b + V(.055, -.050, .0), .030, .012, red, "chest", R=rot(Z, -50)); [s.limb(b + V(.045, -.045, .020 * z), b + V(.150, -.235, .062 * z), .015, .020, wd, "chest", .003) or s.limb(b + V(.150, -.235, .062 * z), b + V(.172, -.275, .070 * z), .022, .042, wd, "chest", .004) or s.ring(b + V(.100, -.145, .042 * z), .019, .007, gd, "chest", R=rot(Z, 28)) for z in (1, -1)]
    s.limb(b + V(.04, .0, -.10), b + V(.10, -.13, -.170), .012, .017, wd, "chest", .003); s.limb(b + V(.10, -.13, -.170), b + V(.112, -.155, -.180), .018, .032, wd, "chest", .003)
    T = c + V(-.012, .070, 0) * k; R = rot(Z, 7); s.lathe(T, [(-.010, .215 * k), (.010, .200 * k)], felt, "head", R=R); s.lathe(T, [(0, .142 * k), (.070, .120 * k), (.200, .055 * k), (.255, .018 * k)], felt, "head", R=R, k=.02); s.lathe(T, [(.012, .147 * k), (.044, .138 * k)], red, "head", R=R)          # a pointed hat with ribbons
    [s.limb(T + V(-.10, .02, .06 * z), T + V(-.19, -.13, .085 * z), .020, .026, (red, gd)[z < 0], "head", .004, flat=(1, 1, .6)) for z in (1, -1)]
    s.ball(c + V(.060, -.098, 0) * k, V(.092, .068, .104) * k, m["ha"], "head", .02); [s.ball(c + V(.112, -.034, .074 * z) * k, V(.042, .040, .042) * k, s.mat((.86, .44, .34), SKIN), "head", .015) for z in (1, -1)]          # a short beard, and cheeks full of air
    return s, dict(voxel=.0066, faces=4200)
def supporter(_=0):
    """There for the match, whichever match it is. Goes hoarse for anybody."""
    t = dict(skin=(.78, .54, .40), hair=(.20, .11, .07), cloth=(.88, .16, .10), metal=(.95, .92, .84)); s = Creature({}); c, m = cook(s, t, .22, .33, .145, hr=.142, mous=None, coat=(.98, .80, .22)); dk, wd, red, wh = s.mat((.90, .88, .84), LEATHER), s.mat((.66, .46, .26), WOOD), s.mat((.88, .16, .10), CLOTH), s.mat(CREAM, CLOTH)
    s.paint(red, m["ja"], lambda p: np.maximum(np.abs((p[:, 2] + .030) % .060 - .030) - .0145, p[:, 1] - .56), off=.004); limbs(s, m["ja"], m["sk"], dk, .22, .054, .070, (0, .47, .130), (.17, .46, .215), (.20, .52, -.215), ar=.040); s.ring(V(.005, .545, 0), .090, .032, red, "chest", .01); s.limb(V(.085, .53, .04), V(.170, .32, .05), .030, .034, red, "cape1", .01, flat=(1, 1, 1.4)); [s.limb(V(.10 + .07 * q, .52 - .19 * q, .042 + .007 * q), V(.108 + .07 * q, .50 - .19 * q, .043 + .007 * q), .034, .035, wh, "cape1", .002, flat=(1, 1, 1.4)) for q in (.35, .75)]; s.joints["cape1"] = V(.06, .55, 0)
    # a knitted hat with a bobble, war paint, and a mouth that has not been shut since kick-off
    K = .142 / .150; hat = c + V(-.022, .050, 0); s.ball(hat + V(0, .012, 0), V(.142, .112, .146), m["ja"], "head", .006, rot(Z, 10)); s.paint(red, m["ja"], lambda p: np.abs((p[:, 1] - .12 * p[:, 0]) % .056 - .028) - .014, "head", .004); s.lathe(hat, [(-.022, .148), (.026, .146)], wh, "head", R=rot(Z, 10), thick=.012, folds=22, amp=.004); s.ball(hat + V(-.020, .138, 0), .046, wh, "head", .01); [s.ball(hat + V(-.020 + .032 * np.cos(q) * np.cos(e), .138 + .032 * np.sin(e), .032 * np.sin(q) * np.cos(e)), .019, wh, "head", .003) for q, e in ((0, 0), (1.3, .5), (2.6, 0), (3.9, .5), (5.1, 0), (0, 1.4))]
    s.fk = 1.0
    for z in (1, -1): [s.limb(o := s.touch(m["sk"], c + V(.155, -.022 - .030 * i, .135 * z), (-.74, 0, -.67 * z)), o + V(-.030, -.004, .034 * z), .0125, .0125, (red, wh)[i], "head", .002) for i in range(2)]
    lips(s, c, K, shout=1.3)
    h = V(.17, .46, .215); u = V(.10, 1, .06); u = u / np.linalg.norm(u); s.limb(h - u * .10, h + u * .66, .012, .012, wd, "arm_r"); s.ball(h + u * .67, .020, wh, "arm_r"); top = h + u * .62          # a flag worth carrying: it streams backwards, in three broad bands
    wave = lambda x: .030 * np.sin(x * 15) * np.clip(x / .12, 0, 1)
    for i, col in enumerate((red, wh, m["ja"])):
        def cloth(p, i=i): q = p - top; x = -q[:, 0] + q[:, 1] * .10; y = -q[:, 1] - .10 * x; d = np.abs(q[:, 2] - wave(x)) * .85 - .0065; return np.maximum(np.maximum(d, np.abs(x - .20) - .20), np.abs(y - .045 - .090 * i) - .0455)
        s.add(cloth, top + V(-.46, -.36, -.06), top + V(.06, .04, .06), col, "arm_r", .001)
    g = V(.20, .52, -.215); D = V(.80, .36, -.20); D = D / np.linalg.norm(D); q = s.mat((.20, .52, .86), METAL, rough=.35); s.limb(g - D * .09, g + D * .16, .012, .020, q, "arm_l"); s.lathe(g + D * .15, [(0, .020), (.045, .032), (.085, .070)], q, "arm_l", R=np.stack([np.cross(D, V(0, 0, 1)) / np.linalg.norm(np.cross(D, V(0, 0, 1))), D, np.cross(np.cross(D, V(0, 0, 1)) / np.linalg.norm(np.cross(D, V(0, 0, 1))), D)], 1), thick=.008); s.ball(g + D * .175, V(.024, .024, .024), s.mat((.05, .05, .08), LEATHER), "arm_l", .002); s.ball(g - D * .10, .018, wh, "arm_l")          # and a horn, for the parts of the evening when it is too quiet
    return s, dict(voxel=.0060, faces=5600)
def baker(team):
    """Bakes the soldiers. Up since three, floury to the elbows, and nobody else touches the peel."""
    t = dict(T[team], hair=(.62, .60, .58), skin=(.84, .56, .42)); s = Creature({}); c, m = cook(s, t, .25, .42, .215, hr=.158, seed=team, coat=(.95, .93, .88)); k = .158 / .150
    wh, dk, wd, pale, ch, dough = s.mat(CREAM, CLOTH), s.mat((.12, .10, .10), LEATHER), s.mat((.58, .38, .20), WOOD), s.mat((.78, .60, .38), WOOD), s.mat((.93, .46, .36), SKIN), s.mat((.95, .86, .68), CLOTH)
    toque(s, c, wh, m["cl"], k=1.06, tall=.19); limbs(s, m["ja"], m["sk"], dk, .25, .068, .095, (0, .55, .185), (.30, .44, .150), (.12, .38, -.200), ar=.056)
    [s.ball(c + V(.104, -.030, .088 * z) * k, V(.026, .026, .030) * k, ch, "head", .012) for z in (1, -1)]; [s.limb(c + V(.134, -.052, .010 * z) * k, c + V(.110, -.030, .125 * z) * k, .030 * k, .008 * k, m["ha"], "head", .008) for z in (1, -1)]
    s.joints["skirt_f"] = V(0, .42, 0); s.lathe(V(.012, .12, 0), [(0, .262), (.16, .250), (.32, .232), (.40, .205)], wh, "chest", thick=.013, folds=6, amp=.012, R=rot(Y, 180), open_front=1.9, bone2=["skirt_f"]); s.lathe(V(.006, .455, 0), [(-.020, .243), (.020, .240)], m["cl"], "chest", thick=.012)
    [s.ball(V(.262 * np.cos(a), y, .262 * np.sin(a)), V(.010, .030, .026), dough, "chest", .004, rot(Y, -np.degrees(a))) for a, y in ((.25, .30), (-.40, .24), (.05, .19))]
    for q, h in (("r", V(.30, .44, .150)), ("l", V(.12, .38, -.200))): a = s.joints["arm_" + q]; e = (a + h) / 2 + V(-.035, -.040, .030 * np.sign(h[2])); s.ring(e, .056, .016, wh, "arm_" + q, R=rot(Z, 40))          # sleeves rolled up
    A, B = V(-.25, .335, -.150), V(1.62, .52, .02); d = (B - A) / np.linalg.norm(B - A); s.limb(A, B, .020, .018, wd, "chest"); s.ball(A, .032, wd, "chest", .004); R = rot(Z, np.degrees(np.arcsin(d[1]))); o = B + d * .20
    s.slab(o, V(.235, .013, .200), pale, "chest", R=R, bevel=.060); s.ball(o + V(0, .012, 0), V(.12, .008, .10), wh, "chest", .003, R); return s, dict(voxel=.0062, faces=6400)
def strillone(_=0):
    """Sells The Evening Crust before the evening is over. The headline changes, the shouting does not."""
    t = dict(skin=(.74, .50, .36), hair=(.16, .09, .06), cloth=(.80, .14, .10), metal=(.30, .20, .12)); s = Creature({}); c, m = cook(s, t, .22, .33, .140, hr=.142, mous=None, coat=(.90, .86, .76), kind=1.0); k = .142 / .150; dk, ve, cp, pap, ink, bag = s.mat((.16, .09, .06), LEATHER), s.mat((.36, .26, .20), CLOTH), s.mat((.42, .32, .24), CLOTH), s.mat((.95, .92, .84), CLOTH), s.mat((.10, .09, .10), CLOTH), s.mat((.62, .42, .22), LEATHER)
    limbs(s, m["ja"], m["sk"], dk, .22, .054, .070, (0, .47, .126), (.13, .76, .200), (.10, .36, -.195), ar=.040); s.lathe(V(0, .235, 0), [(0, .143), (.14, .152), (.24, .126)], ve, "chest", thick=.012, R=rot(Y, 180), open_front=1.2); flat_cap(s, c, cp, k); lips(s, c, k, shout=1.2)
    s.limb(V(.02, .53, .10), V(.03, .27, -.155), .016, .016, bag, "chest", .004, flat=(1, 1, 1.6)); s.slab(V(.0, .25, -.185), V(.105, .085, .035), bag, "chest", bevel=.014); [s.slab(V(-.05 + .045 * i, .345 + .012 * (i % 2), -.185), V(.018, .055, .030), pap, "chest", bevel=.006, R=rot(Z, 5 - 4 * i)) for i in range(4)]
    # tonight's, held up for everybody to see: a masthead, a photograph, three columns
    h = V(.13, .76, .200); R = rot(Z, -12) @ rot(X, 6); o = h + R @ V(.015, .160, 0); s.slab(o, V(.010, .176, .142), pap, "arm_r", R=R, bevel=.004); P = lambda y, z: o + R @ V(.011, y * 1.35, z * 1.35); s.slab(P(.100, 0), V(.008, .016, .108), ink, "arm_r", R=R); s.slab(P(.040, .030), V(.008, .046, .070), s.mat((.46, .42, .38), CLOTH), "arm_r", R=R); [s.slab(P(y, -.062), V(.008, .008, .037), ink, "arm_r", R=R) for y in (.066, .048, .030, .012)]; [s.slab(P(-.025 - .022 * i, z), V(.008, .008, .037), ink, "arm_r", R=R) for i in range(4) for z in (-.064, 0, .064)]
    return s, dict(voxel=.0060, faces=4600)
def tourist(_=0):
    """Second day. Has already been to the wrong church twice and to the right ice cream four times."""
    t = dict(skin=(.93, .52, .42), hair=(.88, .72, .40), cloth=(.20, .58, .78), metal=(.95, .94, .90)); s = Creature({}); c, m = cook(s, t, .24, .34, .158, hr=.146, mous=None, coat=(.20, .58, .78), kind=1.0); k = .146 / .150; J = s.joints; fl, le, sh, sock, sand, straw, blk, lens, mp, red, pack, wh = s.mat((.98, .86, .40), CLOTH), s.mat((.14, .46, .24), CLOTH), s.mat((.86, .78, .60), CLOTH), s.mat((.97, .96, .94), CLOTH), s.mat((.48, .30, .18), LEATHER), s.mat((.92, .80, .52), WOOD, rough=.8), s.mat((.06, .06, .07), LEATHER, rough=.3), s.mat((.30, .42, .55), GLASS, rough=.05), s.mat((.94, .91, .80), CLOTH), s.mat((.84, .16, .12), CLOTH), s.mat((.88, .36, .14), CLOTH), s.mat((.98, .97, .95), LEATHER, rough=.4)
    J.update(hips=V(0, .24, 0), leg_r=V(0, .25, .070), leg_l=V(0, .25, -.070), arm_r=V(0, .50, .140), arm_l=V(0, .50, -.140)); s.ball(V(0, .275, 0), V(.155, .075, .155), sh, "root", .03)
    for q, z in (("r", 1), ("l", -1)): s.limb(V(0, .27, .070 * z), V(.004, .175, .076 * z), .072, .070, sh, "leg_" + q, .015); s.limb(V(0, .19, .076 * z), V(0, .09, .076 * z), .038, .034, m["sk"], "leg_" + q, .006); s.limb(V(0, .125, .076 * z), V(0, .050, .076 * z), .041, .040, sock, "leg_" + q, .004); s.ball(V(.032, .040, .078 * z), V(.082, .034, .046), sock, "leg_" + q, .008); s.slab(V(.030, .012, .078 * z), V(.092, .010, .052), sand, "leg_" + q, bevel=.008); [s.limb(V(x, .024, .078 * z + a), V(x, y, .078 * z + a * .45), .011, .011, sand, "leg_" + q, .003) or s.limb(V(x, y, .078 * z + .024), V(x, y, .078 * z - .024), .012, .012, sand, "leg_" + q, .003) for x, y in ((.006, .079), (.066, .071)) for a in (.050, -.050)]
    for q, h in (("r", V(.165, .52, .085)), ("l", V(.215, .43, -.150))): a = J["arm_" + q]; e = (a + h) / 2 + V(-.055, -.070, .060 * np.sign(h[2])); s.limb(a, a + (e - a) * .75, .052, .052, m["ja"], "arm_" + q, .015); s.limb(a + (e - a) * .6, e, .038, .036, m["sk"], "arm_" + q, .006); s.limb(e, h, .035, .031, m["sk"], "arm_" + q, .006); s.ball(h, .042, m["sk"], "arm_" + q, .01)
    # the camera, on its strap and always in the way; the map, upside down
    K = V(.205, .53, .045); s.slab(K, V(.040, .045, .068), blk, "arm_r", bevel=.010); s.lathe(K + V(.030, 0, 0), [(0, .036), (.050, .034)], blk, "arm_r", R=rot(Z, -90)); s.ball(K + V(.080, 0, 0), V(.008, .028, .028), lens, "arm_r", .001); s.slab(K + V(.002, .052, 0), V(.022, .014, .026), s.mat((.70, .72, .74), METAL, rough=.3), "arm_r", bevel=.004)
    [s.limb(V(.045, .595, .070 * z), K + V(-.030, .030, .058 * z), .009, .009, red, "chest", .002) for z in (1, -1)]; M = V(.245, .465, -.160); [s.slab(M + V(.018 * (i % 2), 0, -.060 + .042 * i), V(.004, .075, .023), mp, "arm_l", R=rot(Z, -28) @ rot(Y, 24 * (-1) ** i), bevel=.002) for i in range(4)]; [s.ball(M + V(.022, y, z), V(.006, .012, .012), q, "arm_l", .001) for y, z, q in ((.030, -.05, red), (-.02, .01, le), (.01, .045, red))]
    for i in range(22): a = i * 2.4; y = .29 + .010 * i; r = .158 * (1.06 if y < .42 else 1.06 - (y - .42) * 1.5) ; q = V(np.cos(a) * r, y, np.sin(a) * r); s.ball(q, V(.017, .017, .017), fl if i % 3 else le, "chest", .002)
    s.slab(V(-.175, .42, 0), V(.060, .110, .095), pack, "chest", bevel=.03); s.slab(V(-.235, .385, 0), V(.022, .055, .065), pack, "chest", bevel=.014); [s.limb(V(-.12, .53, .085 * z), V(.120, .50, .100 * z), .014, .014, pack, "chest", .004) for z in (1, -1)]
    s.lathe(c + V(-.012, .066, 0) * k, [(-.010, .235), (.006, .225)], straw, "head", R=rot(Z, 8)); s.lathe(c + V(-.012, .066, 0) * k, [(0, .142), (.070, .128), (.100, .070)], straw, "head", R=rot(Z, 8), k=.01); s.lathe(c + V(-.012, .066, 0) * k, [(.004, .148), (.034, .142)], red, "head", R=rot(Z, 8)); lips(s, c, k, wide=.060, col=(.80, .30, .28)); s.ball(c + V(.166, .000, 0) * k, V(.034, .018, .036) * k, wh, "head", .01)      # sun cream, on the nose only
    return s, dict(voxel=.0060, faces=5200)
def kid(who):
    """Plays in the street until somebody calls from a window, and then for another hour. The right foot does the kicking."""
    girl = who == "b"; t = dict(skin=(.80, .56, .42) if girl else (.72, .47, .34), hair=(.30, .14, .07) if girl else (.09, .06, .05), cloth=(.95, .93, .86), metal=(.95, .93, .86)); col = (.88, .16, .12) if girl else (.98, .80, .20)
    s = Creature({}); c, m = cook(s, t, .245, .245, .112, hr=.132, mous=None, coat=col, kind=1.0 if girl else .35); k = .132 / .150; sh, sk, wh, bt, rib = s.mat((.16, .28, .60) if girl else (.12, .44, .24), CLOTH), m["sk"], s.mat(CREAM, CLOTH), s.mat((.12, .10, .11) if girl else (.90, .30, .12), LEATHER), s.mat((.98, .80, .22), CLOTH)
    J = s.joints; J.update(hips=V(0, .26, 0), leg_r=V(0, .27, .054), leg_l=V(0, .27, -.054), arm_r=V(0, .43, .100), arm_l=V(0, .43, -.100)); s.ball(V(0, .275, 0), V(.112, .070, .114), sh, "root", .02)
    for q, z in (("r", 1), ("l", -1)):
        s.limb(V(0, .29, .054 * z), V(.004, .185, .060 * z), .058, .056, sh, "leg_" + q, .015); s.limb(V(.004, .20, .060 * z), V(0, .075, .060 * z), .034, .030, sk, "leg_" + q, .006); s.limb(V(0, .115, .060 * z), V(0, .060, .060 * z), .036, .034, wh, "leg_" + q, .004); s.ball(V(.030, .034, .062 * z), V(.076, .036, .042), bt, "leg_" + q, .006)
        a = J["arm_" + q]; e = a + V(-.015, -.085, .065 * z); h = e + V(.070, -.040, .045 * z); s.limb(a, a + (e - a) * .7, .042, .042, m["ja"], "arm_" + q, .015); s.limb(a + (e - a) * .6, e, .030, .028, sk, "arm_" + q, .006); s.limb(e, h, .028, .025, sk, "arm_" + q, .006); s.ball(h, .034, sk, "arm_" + q, .008)
    s.ring(V(.0, .318, 0), .113, .010, wh, "chest", .003); lips(s, c, k, shout=.8); C = c + V(-.028, .062, 0) * k
    s.ball(C, V(.134, .106, .142) * k, m["ha"], "head", .012)
    if girl:
        for z in (1, -1): b = c + V(-.040, .070, .150 * z) * k; s.ring(b, .022, .012, rib, "head", R=rot(X, 70 * z)); s.limb(b, b + V(-.035, -.020, .070 * z), .034, .042, m["ha"], "cape1", .015); s.limb(b + V(-.035, -.020, .070 * z), b + V(-.055, -.110, .085 * z), .042, .008, m["ha"], "cape1", .015)
        J["cape1"] = V(-.035, .62, 0); [s.limb(c + V(.108, .108, z) * k, c + V(.085, .125, z * 1.3) * k, .030 * k, .034 * k, m["ha"], "head", .01) for z in (-.06, -.02, .02, .06)]
    else:
        [s.limb(C + V(.06 * np.cos(a), .070, .085 * np.sin(a)) * k, C + V(.115 * np.cos(a) + .02, .125 + .02 * np.sin(3 * a), .135 * np.sin(a)) * k, .045 * k, .008, m["ha"], "head", .015) for a in np.arange(0, 6.2, .70)]
    return s, dict(voxel=.0062, faces=3600)
# ---------------------------------------------------------------- props for the big moments
def chandelier(_=0):
    """Two tiers, forty drops, and it was only rented."""
    s = Creature(dict(hips=(0, 9, 0), hair=(0, 9, 0)), floor=-9); g, cr, cd, fl = s.mat((.96, .72, .26), METAL, rough=.2, glow=.15), s.mat((.80, .93, 1.0), LEATHER, rough=.05, glow=.35), s.mat(CREAM, LEATHER, rough=.4), s.mat(HOT, GLOW, glow=4.0)
    s.lathe(V(0, 0, 0), [(-.10, .02), (-.04, .10), (.06, .15), (.16, .08), (.34, .06), (.44, .13), (.54, .06), (.90, .035), (1.0, .06)], g, "root", .01); [s.limb(V(0, 1.0 + .13 * i, 0), V(0, 1.09 + .13 * i, 0), .026, .026, g, "root", 0) for i in range(6)]
    for r, y, n, o in ((.92, .10, 8, 0), (.52, .52, 6, .4)):
        s.ring(V(0, y, 0), r * .70, .018, g, "root")
        for a, b in AROUND(n, o):
            P = [V(a * r * f, y + d, b * r * f) for f, d in ((.10, .04), (.35, -.10), (.70, -.13), (.95, -.02), (1.0, .08))]; [s.limb(P[i], P[i + 1], .028 - .002 * i, .026 - .002 * i, g, "root", .01) for i in range(4)]; c = P[-1]; s.lathe(c, [(-.02, .03), (.02, .085), (.04, .08)], g, "root", .004); s.limb(c + V(0, .04, 0), c + V(0, .17, 0), .028, .026, cd, "root", 0); s.ball(c + V(0, .225, 0), V(.032, .058, .032), fl, "root", .004)
            for f, d in ((.52, -.24), (.98, -.10)): s.ball(V(a * r * f, y + d, b * r * f), V(.030, .062, .030), cr, "root", 0)
            a2, b2 = np.cos(np.arctan2(b, a) + np.pi / n), np.sin(np.arctan2(b, a) + np.pi / n); [s.ball(V(a2 * r * .70, y - .06 - .07 * j, b2 * r * .70), V(.022, .030, .022), cr, "root", 0) for j in range(3)]
    s.ball(V(0, -.18, 0), V(.07, .10, .07), cr, "root", 0); return s, dict(voxel=.0095, faces=9000)
def drum(_=0):
    """The big one, that is only brought out for the end."""
    s = Creature(dict(hips=(0, 9, 0), hair=(0, 9, 0)), floor=-.02); r, sk, br, wh, wd = s.mat((.80, .09, .08), LEATHER, rough=.2), s.mat((.97, .92, .80), LEATHER, rough=.6), s.mat((.95, .72, .28), METAL, rough=.22), s.mat(CREAM, CLOTH), s.mat((.55, .34, .17), WOOD)
    s.lathe(V(0, .10, 0), [(0, .72), (.33, .75), (.64, .72)], r, "root"); s.lathe(V(0, .80, 0), [(-.02, .70), (.015, .69), (.02, .02)], sk, "root"); [s.ring(V(0, y, 0), .735, .040, br, "root") for y in (.12, .80)]
    A = AROUND(12); [s.limb(V(A[i][0] * .765, .78 if i % 2 else .14, A[i][1] * .765), V(A[(i + 1) % 12][0] * .765, .14 if i % 2 else .78, A[(i + 1) % 12][1] * .765), .016, .016, wh, "root", 0) for i in range(12)]; [s.slab(V(a * .755, .46, b * .755), V(.012, .09, .09), br, "root", R=out(a, b) @ rot(X, 45), bevel=.004) for a, b in AROUND(6, .26)]; [s.ball(V(a * .62, .05, b * .62), V(.10, .07, .10), wd, "root", 0) for a, b in AROUND(4, .785)]
    return s, dict(voxel=.0095, faces=6000)
def hoof(_=0):
    """One leg of a donkey who has been asked once too often. Sole at the origin."""
    s = Creature(dict(hips=(0, 9, 0), hair=(0, 9, 0)), floor=-.02); f, h, w, ir = s.mat((.52, .46, .42), FUR if "FUR" in globals() else HAIR), s.mat((.17, .13, .12), LEATHER, rough=.45), s.mat((.94, .90, .84), HAIR), s.mat((.72, .73, .77), METAL, rough=.25)
    s.lathe(V(0, .05, 0), [(0, .50), (.10, .49), (.30, .41), (.46, .35)], h, "root", .02); s.ring(V(0, .035, 0), .43, .055, ir, "root"); s.lathe(V(0, .46, 0), [(0, .37), (.10, .40), (.22, .34), (.40, .27)], w, "root", .05); [s.limb(V(a * .33, .66, b * .33), V(a * .42, .40, b * .42), .07, .02, w, "root", .03) for a, b in AROUND(14)]
    s.limb(V(0, .80, 0), V(.03, 1.60, 0), .27, .25, f, "root", .08); s.ball(V(.05, 1.75, 0), V(.33, .30, .31), f, "root", .12); s.limb(V(.05, 1.8, 0), V(-.05, 3.4, 0), .30, .44, f, "root", .12); return s, dict(voxel=.014, faces=5000)
def scooter(_=0, paint=(.05, .62, .58), lit=True):
    """Wheels turn with the walk phase. Pointing along +X, seat at about 0.75."""
    s = Creature(dict(hips=(0, 5, 0), cape1=(.62, .21, 0), cape2=(-.52, .21, 0), hair=(0, 9, 0)), dict(PEOPLE, cape1=WHEEL, cape2=WHEEL), floor=-.02); pa, tyre, ch, blk, lamp, tail, cr = s.mat(paint, LEATHER, rough=.16), s.mat((.05, .05, .055), LEATHER, rough=.8), s.mat((.82, .83, .86), METAL, rough=.14), s.mat((.13, .08, .06), LEATHER, rough=.5), *((s.mat((1.0, .92, .70), GLOW, glow=4.0), s.mat((1.0, .15, .06), GLOW, glow=3.0)) if lit else (s.mat((.90, .88, .78), LEATHER, rough=.08), s.mat((.62, .06, .04), LEATHER, rough=.12))), s.mat(CREAM, LEATHER, rough=.25); R9 = rot(X, 90)
    for b in ("cape1", "cape2"): c = s.joints[b]; s.ring(c, .158, .054, tyre, b, R=R9); s.lathe(c, [(-.040, .120), (.040, .120)], ch, b, R=R9); [s.ball(c + V(a * .075, e * .075, z * .045), V(.022, .022, .010), tyre, b) for a, e in AROUND(5) for z in (1, -1)]
    s.ball(V(.60, .40, 0), V(.225, .090, .105), pa, "root", .04, rot(Z, -14)); s.limb(V(.62, .24, 0), V(.42, .92, 0), .040, .036, pa, "root", .03); s.slab(V(.42, .60, 0), V(.030, .280, .195), pa, "root", .03, R=rot(Z, 16), bevel=.028, bend=-.05); s.slab(V(.455, .60, 0), V(.010, .24, .020), cr, "root", R=rot(Z, 16)); s.slab(V(.14, .225, 0), V(.30, .028, .165), pa, "root", .03, bevel=.022); [s.slab(V(.14, .256, z), V(.24, .006, .010), blk, "root") for z in (-.09, -.03, .03, .09)]
    s.ball(V(-.42, .44, 0), V(.36, .225, .165), pa, "root", .05); [s.ball(V(-.46, .38, .125 * z), V(.255, .165, .095), pa, "root", .02) or s.limb(V(-.62, .42, .205 * z), V(-.34, .42, .218 * z), .010, .010, ch, "root") for z in (1, -1)]; s.ball(V(-.52, .16, 0), V(.23, .15, .085), pa, "root", .01, cut=True); s.slab(V(-.33, .695, 0), V(.32, .052, .125), blk, "root", bevel=.045); s.limb(V(-.08, .30, 0), V(-.14, .62, 0), .10, .08, pa, "root", .05)
    s.limb(V(.40, .97, -.27), V(.40, .97, .27), .022, .022, ch, "root"); [s.limb(V(.385, .97, .20 * z), V(.375, .965, .31 * z), .031, .031, blk, "root") or s.limb(V(.40, .98, .15 * z), V(.36, 1.17, .24 * z), .008, .008, ch, "root") or s.ball(V(.355, 1.20, .25 * z), V(.012, .045, .055), ch, "root") for z in (1, -1)]; s.ball(V(.43, .96, 0), V(.090, .075, .085), pa, "root", .03); s.ball(V(.510, .965, 0), V(.022, .054, .054), lamp, "root"); s.ring(V(.505, .965, 0), .056, .010, ch, "root", R=rot(Z, 90)); s.slab(V(-.775, .47, 0), V(.016, .030, .045), tail, "root", bevel=.01); s.slab(V(-.78, .36, 0), V(.008, .045, .070), cr, "root"); s.limb(V(-.20, .16, .14), V(-.72, .15, .15), .028, .036, ch, "root")
    return s, dict(voxel=.0090, faces=9000)

# ---------------------------------------------------------------- who rides the scooters: made to the scooter's own measure, so spawn them where it stands
class Moved:
    """Hands every shape on to a sculpt, a little further along, and hung on one bone if asked. Lets cook() sit somebody down anywhere."""
    def __init__(self, s, by, bone=None): self.s, self.by, self.bone, self.joints = s, by, bone, {}; self.mat = s.mat
    def _b(self, a): return [self.bone if self.bone and isinstance(q, str) else q for q in a]
    def limb(self, a, b, *r, **k): self.s.limb(a + self.by, b + self.by, *self._b(r), **k)
    def ball(self, a, *r, **k): self.s.ball(a + self.by, *self._b(r), **k)
    def ring(self, a, *r, **k): self.s.ring(a + self.by, *self._b(r), **k)
    def lathe(self, a, *r, **k): self.s.lathe(a + self.by, *self._b(r), **k)
    def slab(self, a, *r, **k): self.s.slab(a + self.by, *self._b(r), **k)
def sit(s, t, x, h, r, hr, coat, hands, behind=False, trousers=(.20, .22, .30), shoe=(.10, .07, .06), skirt=None, y=.735, **kw):
    """Somebody on the seat, x along it, with hands at two places. Whoever sits behind has the legs outside. Returns the moved sculpt, the head's centre there, its size and the materials."""
    p = Moved(s, V(x, y, 0), "root" if behind else None); c, m = cook(p, t, 0, h, r, hr=hr, coat=coat, **kw); tr, sh = s.mat(trousers, CLOTH), s.mat(shoe, LEATHER)
    if not behind: s.joints["head"] = V(x, y + h, 0)
    s.ball(V(x - .01, y + .055, 0), V(r * 1.02, .075, r * 1.05), skirt or tr, "root", .03)
    for z, H in ((1, hands[0]), (-1, hands[1])):
        a, knee, foot = V(x + .03, y + .065, r * .50 * z), V(x + .27, y - .01, .125 * z), V(x + .30, .315, .115 * z)
        if behind: knee, foot = V(x + .19, y - .055, .235 * z), V(x + .15, .345, .250 * z)
        s.limb(a, knee, r * .40, r * .33, skirt or tr, "root", .03); s.limb(knee, foot, r * .32, r * .25, m["sk"] if skirt else tr, "root", .015); s.ball(foot + V(.035, -.022, 0), V(.085, .042, .048), sh, "root", .01)
        o, H = V(x + .01, y + h * .80, r * .86 * z), V(*H); e = (o + H) / 2 + V(-.03, -.060, .055 * z); s.limb(o, e, r * .34, r * .30, m["ja"], "chest", .025); s.limb(e, e * .12 + H * .88, r * .30, r * .25, m["ja"], "chest", .02); s.ball(H, r * .30, m["sk"], "chest", .012)
    return p, c, hr / .150, m
BARS = ((.375, .985, .300), (.375, .985, -.300))
def shades(p, c, k, m): [p.ball(c + V(.134, .034, .052 * z) * k, V(.016, .030, .040) * k, m, "head", .002) for z in (1, -1)]; p.limb(c + V(.146, .044, .03) * k, c + V(.146, .044, -.03) * k, .008 * k, .008 * k, m, "head", .002); [p.limb(c + V(.120, .044, .088 * z) * k, c + V(.0, .040, .140 * z) * k, .007 * k, .007 * k, m, "head", .002) for z in (1, -1)]
def helmet(p, c, k, m, band):
    p.ball(c + V(-.034, .096, 0) * k, V(.166, .118, .166) * k, m, "head", .004); p.limb(c + V(.128, .088, .07) * k, c + V(.128, .088, -.07) * k, .015 * k, .015 * k, m, "head", .02); p.ring(c + V(-.034, .076, 0) * k, .160 * k, .011 * k, band, "head", .002)
    [p.limb(c + V(-.02, .05, .150 * z) * k, c + V(.050, -.128, .070 * z) * k, .010 * k, .010 * k, band, "head", .003) for z in (1, -1)]
def riders_couple(_=0):
    """He was only going to show her the bay. That was at four o'clock."""
    s = Creature(dict(hips=(0, 5, 0), cape1=(-.62, 1.24, 0), hair=(0, 9, 0))); blk, gd, red, leaf, pap = s.mat((.03, .03, .04), LEATHER, rough=.08), s.mat((.96, .72, .26), METAL, rough=.2), s.mat((.86, .08, .12), CLOTH), s.mat(BASIL, CLOTH), s.mat((.97, .93, .84), CLOTH)
    t = dict(skin=(.76, .51, .36), hair=(.06, .045, .04), cloth=(.97, .95, .90), metal=(.95, .92, .86)); p, c, k, m = sit(s, t, -.12, .345, .150, .150, (.30, .60, .84), BARS, mous=None, trousers=(.90, .87, .78), shoe=(.40, .20, .10), kind=1.0)
    lips(p, c, k, wide=.054); shades(p, c, k, blk); [p.limb(c + V(.105 - .03 * i, .118 + .012 * i, z) * k, c + V(-.12, .125 - .02 * i, z * 1.1) * k, .050 * k, .034 * k, m["ha"], "head", .012) for i, z in ((0, -.055), (0, .055), (1, 0))]; p.ball(c + V(.092, .150, 0) * k, V(.060, .042, .072) * k, m["ha"], "head", .02); p.ring(V(.055, .300, 0), .085, .009, gd, "chest", R=rot(Z, -24))
    t = dict(skin=(.86, .63, .49), hair=(.34, .12, .05), cloth=(.98, .80, .20), metal=(.98, .90, .70)); p, c, k, w = sit(s, t, -.49, .335, .138, .146, (.92, .24, .34), ((-.10, .890, .145), (-.10, .870, -.145)), behind=True, mous=None, skirt=s.mat((.92, .24, .34), CLOTH), shoe=(.95, .90, .84), kind=1.0)
    lips(p, c, k, wide=.050, col=(.80, .10, .12)); C = c + p.by; [p.ring(c + V(.0, -.066, .150 * z) * k, .026 * k, .010 * k, gd, "head") for z in (1, -1)]; s.ball(C + V(-.030, .055, 0) * k, V(.140, .122, .148) * k, w["ha"], "root", .02)
    for i, (z, y) in enumerate(((-.09, .02), (-.045, .07), (0, .09), (.045, .07), (.09, .02), (0, .0))): a = C + V(-.10, y, z) * k; b = a + V(-.17, .012 + .012 * (i % 3), z * .5); s.limb(a, b, .050, .040, w["ha"], "cape1", .025); s.limb(b, b + V(-.16, -.035 + .022 * (i % 2), z * .5), .040, .008, w["ha"], "cape1", .02)
    q = C + V(.02, .115, .118) * k; [s.ball(q + V(np.cos(a) * .030, np.sin(a) * .030, .012), V(.022, .022, .010), pap, "root", .002) for a in np.arange(0, 6.2, 1.2566)]; s.ball(q + V(0, 0, .022), .014, gd, "root")
    return s, dict(voxel=.0074, faces=11000)
def riders_boxes(_=0):
    """Nine pizzas, one bump, no refunds."""
    s = Creature(dict(hips=(0, 5, 0), cape1=(-.24, 1.05, 0), hair=(0, 9, 0))); box, red, grn, strap = s.mat((.93, .88, .76), CLOTH), s.mat(TOMATO, CLOTH), s.mat(BASIL, CLOTH), s.mat((.55, .38, .22), LEATHER); paint, band = s.mat((.96, .44, .10), LEATHER, rough=.15), s.mat(CREAM, LEATHER, rough=.3)
    t = dict(skin=(.70, .46, .33), hair=(.09, .06, .05), cloth=TOMATO, metal=(.20, .16, .14)); p, c, k, m = sit(s, t, -.10, .345, .152, .150, (.96, .94, .88), BARS, mous=True, trousers=(.18, .20, .28)); helmet(p, c, k, paint, band)
    for y, z in ((.02, .02), (.0, -.03)): s.limb(V(-.20, 1.05, z), V(-.40, 1.08 + y, z * 3), .034, .040, m["cl"], "cape1", .02, flat=(1, 1, .5)); s.limb(V(-.40, 1.08 + y, z * 3), V(-.62, 1.05 + 2 * y, z * 5), .040, .006, m["cl"], "cape1", .02, flat=(1, 1, .5))
    y = .790
    for i in range(9):          # each one a little less sure of itself
        o = V(-.545 - .016 * i + .010 * np.sin(i * 2.1), y, .022 * np.sin(i * 1.7) + .003 * i); R = rot(Y, 7 * np.sin(i * 2.6)) @ rot(Z, 1.1 * i); s.slab(o, V(.185, .027, .185), box, "root", R=R, bevel=.008); s.slab(o + V(0, .0, 0), V(.188, .008, .188), red if i % 2 else grn, "root", R=R, bevel=.004); y += .060
    T = o + V(0, .030, 0); s.lathe(T, [(0, .100), (.006, .100)], red, "root", R=R); s.lathe(T, [(.004, .070), (.010, .066)], box, "root", R=R); [s.limb(V(-.545, .75, z), o + V(-.0, .034, z), .009, .009, strap, "root") for z in (.196, -.196)]; s.limb(o + V(0, .034, .20), o + V(0, .034, -.20), .009, .009, strap, "root")
    return s, dict(voxel=.0074, faces=10000)
def riders_family(_=0):
    """Mother drives, the small one steers, and the great-uncle holds the melon."""
    s = Creature(dict(hips=(0, 5, 0), cape1=(-.1, 1.3, 0), hair=(0, 9, 0))); gd, sun, rind, pale, blk = s.mat((.96, .72, .26), METAL, rough=.2), s.mat((.98, .78, .16), CLOTH), s.mat((.12, .36, .14), LEATHER, rough=.3), s.mat((.52, .70, .34), LEATHER, rough=.3), s.mat((.05, .04, .04), LEATHER, rough=.2)
    t = dict(skin=(.80, .56, .42), hair=(.13, .07, .05), cloth=(.98, .78, .16), metal=(.98, .92, .80)); p, c, k, m = sit(s, t, -.17, .355, .158, .150, (.12, .46, .50), BARS, mous=None, trousers=(.36, .42, .60), kind=1.5)
    lips(p, c, k, wide=.046, col=(.78, .14, .12)); p.ball(c + V(-.036, .068, 0) * k, V(.142, .112, .154) * k, m["ha"], "head", .012); p.ball(c + V(-.150, .120, 0) * k, V(.078, .074, .078) * k, m["ha"], "head", .012); p.ring(c + V(-.036, .062, 0) * k, .146 * k, .017 * k, sun, "head", .002, R=rot(Z, 16)); [p.ring(c + V(.0, -.066, .150 * z) * k, .024 * k, .010 * k, gd, "head") for z in (1, -1)]
    # the small one stands on the footboard, between the arms and in charge
    t = dict(skin=(.82, .58, .44), hair=(.36, .19, .08), cloth=(.95, .93, .86), metal=(.9, .9, .9)); q = Moved(s, V(.17, .52, 0), "root"); g, n = cook(q, t, 0, .250, .100, hr=.122, coat=(.90, .22, .14), mous=None, kind=1.0); kk = .122 / .150; lips(q, g, kk, shout=1.0); G = g + q.by; s.ball(G + V(-.028, .070, 0) * kk, V(.138, .100, .144) * kk, n["ha"], "root", .01); [s.limb(G + V(.05 - .05 * i, .150, .02 * i - .02) * kk, G + V(.02 - .07 * i, .215 - .01 * i, .04 * i - .03) * kk, .034 * kk, .006, n["ha"], "root", .02) for i in range(3)]
    bl = s.mat((.18, .30, .62), CLOTH); s.ball(V(.17, .54, 0), V(.100, .060, .098), bl, "root", .02)
    for z in (1, -1): s.limb(V(.17, .52, .050 * z), V(.18, .32, .054 * z), .046, .034, bl if z else bl, "root", .015); s.ball(V(.205, .288, .056 * z), V(.062, .030, .034), blk, "root", .008); o, H = V(.18, .715, .085 * z), V(.360, .935, .145 * z); e = (o + H) / 2 + V(.0, -.03, .04 * z); s.limb(o, e, .032, .028, n["ja"], "root", .02); s.limb(e, H, .028, .024, n["ja"], "root", .015); s.ball(H, .030, n["sk"], "root", .01)
    # the great-uncle, and the melon
    t = dict(skin=(.72, .49, .36), hair=(.80, .79, .77), cloth=(.62, .12, .10), metal=(.35, .28, .20)); p, c, k, w = sit(s, t, -.60, .330, .146, .142, (.50, .42, .32), ((-.36, .900, .150), (-.37, .860, -.150)), behind=True, trousers=(.26, .24, .24)); flat_cap(p, c, s.mat((.34, .32, .29), CLOTH), k)
    M = V(-.385, .905, 0); s.ball(M, V(.098, .098, .142), rind, "root", .002); [s.ring(M, .099, .007, pale, "root", R=rot(X, 90) @ rot(Z, 0)) if a == 0 else s.ring(M + V(0, 0, a), .099 * np.sqrt(max(0, 1 - (a / .142) ** 2)), .006, pale, "root", R=rot(X, 90)) for a in (-.10, -.055, 0, .055, .10)]
    return s, dict(voxel=.0074, faces=13000)
def riders_nonna(_=0):
    """Licence from another century. Has never used the brake and does not intend to start with you."""
    s = Creature(dict(hips=(0, 5, 0), cape1=(-.22, 1.04, 0), hair=(0, 9, 0))); red, band, glass, br, bask, bread, grn, leek, gd = s.mat((.80, .08, .08), LEATHER, rough=.12), s.mat(CREAM, LEATHER, rough=.3), s.mat((.55, .80, .90), GLASS, rough=.05), s.mat((.36, .21, .12), LEATHER), s.mat((.70, .50, .26), WOOD, rough=.8), s.mat((.84, .56, .26), CLOTH), s.mat((.24, .54, .16), CLOTH), s.mat((.90, .93, .80), CLOTH), s.mat((.96, .72, .26), METAL, rough=.2)
    t = dict(skin=(.80, .58, .45), hair=(.88, .87, .86), cloth=(.62, .36, .66), metal=(.90, .80, .60)); p, c, k, m = sit(s, t, -.12, .335, .168, .148, (.22, .20, .36), BARS, mous=None, skirt=s.mat((.22, .20, .36), CLOTH), shoe=(.12, .08, .08), kind=-.6); helmet(p, c, k, red, band); lips(p, c, k, wide=.040)
    [p.ring(c + V(.136, .034, .054 * z) * k, .043 * k, .014 * k, br, "head", .003, R=rot(Z, -86)) or p.ball(c + V(.128, .034, .054 * z) * k, V(.014, .040, .040) * k, glass, "head", .001) for z in (1, -1)]; [s.ball(c + p.by + V(-.05, -.05, .135 * z) * k, V(.050, .046, .034) * k, m["ha"], "head", .02) for z in (1, -1)]
    s.lathe(V(-.12, .905, 0), [(0, .205), (.08, .180), (.17, .095)], m["cl"], "chest", thick=.014, folds=9, amp=.011)
    for y, z in ((.03, .05), (.0, -.05), (.05, 0)): s.limb(V(-.24, 1.02, z), V(-.42, 1.05 + y, z * 1.6), .050, .046, m["cl"], "cape1", .03, flat=(1, 1, .45)); s.limb(V(-.42, 1.05 + y, z * 1.6), V(-.60, 1.02 + 1.6 * y, z * 2.2), .046, .008, m["cl"], "cape1", .03, flat=(1, 1, .45))
    B = V(-.555, .755, 0); s.lathe(B, [(0, .125), (.09, .165), (.17, .180)], bask, "root", thick=.016); s.lathe(B, [(-.004, .125), (.012, .128)], bask, "root"); [s.ring(B + V(0, y, 0), r, .013, br if i % 2 else bask, "root") for i, (y, r) in enumerate(((.035, .143), (.080, .163), (.125, .175), (.172, .182)))]
    [s.limb(B + V(.02 + .03 * i, .06, -.06 + .05 * i), B + V(-.07 - .02 * i, .43 - .03 * i, -.10 + .07 * i), .036, .030, bread, "root", .008) for i in range(2)]; [s.limb(B + V(-.02, .06, .07 + .03 * i), B + V(-.05, .27, .09 + .04 * i), .020, .018, leek, "root") or [s.limb(B + V(-.05, .27, .09 + .04 * i), B + V(-.10 + .05 * j, .42 - .02 * abs(j - 1), .10 + .05 * i), .016, .005, grn, "root", .006, flat=(1, 1, .6)) for j in range(3)] for i in range(2)]; [s.ball(B + V(x, .175, z), .050, s.mat(TOMATO, LEATHER, rough=.25), "root") for x, z in ((.09, .06), (.10, -.05), (.03, .0))]
    return s, dict(voxel=.0074, faces=11000)

# ---------------------------------------------------------------- things that fly (pointing along +X, about one unit long)
def p_cheese(_=0):
    s = Creature({}, floor=-9); a, w, r, cut = s.mat((.95, .70, .22), LEATHER, rough=.4, glow=.15), s.mat((.70, .10, .07), LEATHER, rough=.4), s.mat((.62, .48, .28), CLOTH), s.mat((1.0, .88, .52), LEATHER, rough=.5); R = rot(X, 90); s.lathe(V(0, 0, 0), [(-.26, .90), (-.20, .99), (.20, .99), (.26, .90)], a, "root", R=R); [s.lathe(V(0, 0, 0), [(q - .02, .42), (q + .02, .42)], w, "root", R=R) for q in (-.27, .27)]; [s.ring(V(0, 0, z), .985, .030, r, "root", R=R) for z in (-.10, .10)]; [s.limb(V(x * .52, y * .52, z), V(x * .84, y * .84, z), .034, .05, cut, "root", .01) for x, y in AROUND(8) for z in (-.262, .262)]; return s, dict(voxel=.022, faces=3000)
def p_ball(_=0):
    s = Creature({}, floor=-9); w, b = s.mat((.96, .95, .92), LEATHER, rough=.35, glow=.3), s.mat((.05, .05, .07), LEATHER, rough=.35); s.ball(V(0, 0, 0), .26, w, "root"); g = (1 + 5 ** .5) / 2
    for v in [(0, a, c * g) for a in (1, -1) for c in (1, -1)] + [(a, c * g, 0) for a in (1, -1) for c in (1, -1)] + [(c * g, 0, a) for a in (1, -1) for c in (1, -1)]: d = V(*v); d /= np.linalg.norm(d); u = np.cross(d, V(.3, .9, .2)); u /= np.linalg.norm(u); s.ball(d * .253, V(.090, .015, .090), b, "root", .002, R=np.stack([u, d, np.cross(u, d)], 1))
    return s, dict(voxel=.012, faces=1800)
def p_tomato(_=0):
    s = Creature({}, floor=-9); r, g = s.mat(TOMATO, LEATHER, rough=.2, glow=.5), s.mat(BASIL, CLOTH); s.ball(V(0, 0, 0), V(.20, .175, .20), r, "root"); [s.limb(V(0, .165, 0), V(a * .12, .172, b * .12), .022, .008, g, "root", .006) for a, b in AROUND(5)]; s.limb(V(0, .16, 0), V(-.02, .24, 0), .018, .014, g, "root"); return s, dict(voxel=.014, faces=700)
def p_calzone(_=0):
    s = Creature({}, floor=-9); d, t, f = s.mat((.90, .62, .28), CLOTH, rough=.6, glow=.35), s.mat((.62, .32, .12), CLOTH), s.mat(TOMATO, LEATHER, rough=.3, glow=.8); s.ball(V(0, 0, 0), V(.22, .13, .30), d, "root"); s.ball(V(-.22, 0, 0), V(.14, .3, .4), d, "root", cut=True); [s.ball(V(-.06 + .27 * np.cos(q), 0, .30 * np.sin(q)), V(.045, .030, .045), t, "root", .01) for q in np.linspace(-1.4, 1.4, 11)]; s.ball(V(.10, .10, .05), V(.05, .03, .05), f, "root", .004); return s, dict(voxel=.014, faces=900)
def p_cutter(_=0):
    s = Creature({}, floor=-9); st, h, b = s.mat((.80, .82, .86), METAL, rough=.12, glow=.2), s.mat((.98, .36, .10), LEATHER, rough=.3, glow=.3), s.mat((.15, .12, .12), LEATHER); s.lathe(V(.18, 0, 0), [(-.022, .27), (0, .30), (.022, .27)], st, "root"); s.lathe(V(.18, 0, 0), [(-.045, .07), (.045, .07)], h, "root"); s.limb(V(.14, 0, 0), V(-.18, 0, 0), .024, .024, st, "root"); s.limb(V(-.18, 0, 0), V(-.48, 0, 0), .050, .042, h, "root"); s.ring(V(-.20, 0, 0), .048, .014, b, "root", R=rot(Z, 90)); return s, dict(voxel=.012, faces=1500)
def p_rocket(_=0):
    s = Creature({}, floor=-9); a, w, c, f, k = s.mat((.86, .12, .10), LEATHER, rough=.35, glow=.3), s.mat(CREAM, LEATHER, rough=.4), s.mat((.98, .74, .16), LEATHER, rough=.35, glow=.4), s.mat((1.0, .70, .24), GLOW, glow=7.0), s.mat((.55, .38, .22), WOOD); s.limb(V(-.30, 0, 0), V(.28, 0, 0), .105, .105, a, "root", 0); [s.ring(V(x, 0, 0), .106, .024, w, "root", R=rot(Z, 90)) for x in (-.16, 0, .16)]; s.limb(V(.27, 0, 0), V(.56, 0, 0), .145, .006, c, "root", 0); [s.slab(V(-.28, y * .15, z * .15), V(.11, .075 if y else .010, .075 if z else .010), c, "root", bevel=.006) for y, z in ((1, 0), (-1, 0), (0, 1), (0, -1))]; s.limb(V(.05, -.12, 0), V(-.72, -.13, 0), .018, .014, k, "root"); s.ball(V(-.40, 0, 0), V(.13, .085, .085), f, "root"); s.limb(V(-.42, 0, 0), V(-.66, 0, 0), .070, .004, f, "root", .02); return s, dict(voxel=.013, faces=2400)
def p_shard(_=0):
    s = Creature({}, floor=-9); g, c, b = s.mat((1.0, .86, .62), GLASS, glow=1.6), s.mat((1.0, .60, .50), GLASS, glow=1.0), s.mat((.95, .70, .28), METAL); R = rot(Z, -90); s.lathe(V(0, 0, 0), [(-.40, .010), (-.22, .10), (.02, .145), (.14, .13), (.52, .006)], g, "root", R=R); [s.lathe(V(-.10, .16 * a, .16 * d), [(-.22, .006), (0, .055), (.24, .004)], c, "root", R=R) for a, d in AROUND(3)]; s.ring(V(-.24, 0, 0), .095, .018, b, "root", R=R); return s, dict(voxel=.013, faces=1600)
def p_writ(_=0):
    s = Creature({}, floor=-9); p, w, r, i = s.mat((.97, .93, .80), CLOTH, glow=.25), s.mat((.72, .08, .09), LEATHER, rough=.35, glow=.4), s.mat((.72, .08, .09), CLOTH), s.mat((.08, .08, .14), CLOTH); s.slab(V(0, 0, 0), V(.32, .014, .22), p, "root", bevel=.008); [s.limb(V(x, .01, -.22), V(x, .01, .22), .048, .048, p, "root", .004) for x in (-.32, .32)]; [s.slab(V(x, .018, -.02), V(.012, .004, .13), i, "root", bevel=.002) for x in (-.20, -.13, -.06, .01)]; s.ball(V(.17, .026, .08), V(.075, .022, .075), w, "root"); [s.limb(V(.17, .02, .08), V(.05, .02, .22 + z), .026, .020, r, "root", .004, flat=(1, 3, 1)) for z in (0, .06)]; return s, dict(voxel=.013, faces=1400)
def p_keys(_=0):
    s = Creature({}, floor=-9); i, g = s.mat((.62, .58, .54), METAL, rough=.25, glow=.25), s.mat((.98, .76, .30), METAL, rough=.2, glow=.3); s.ring(V(-.12, 0, 0), .17, .028, i, "root")
    for k, m in ((-1, g), (0, i), (1, g)): R = rot(Y, 24 * k); d = R @ V(1, 0, 0); w = R @ V(0, 0, 1); a = V(-.12, .02 * k, 0) + d * .17; s.ring(a + d * .07, .065, .022, m, "root"); s.limb(a + d * .12, a + d * .44, .024, .022, m, "root", 0); [s.slab(a + d * (.36 + .07 * j) + w * .06, V(.022, .018, .055), m, "root", R=R, bevel=.004) for j in (0, 1)]
    return s, dict(voxel=.010, faces=1600)
def p_wave(_=0):
    """High water: a wall of river that leans over its own feet. Soles at 0, as wide as the ability strikes."""
    s = Creature({}, floor=-9); deep, mid, foam = s.mat((.10, .42, .50), LEATHER, rough=.10, glow=.10), s.mat((.24, .66, .70), LEATHER, rough=.08, glow=.22), s.mat((.95, .99, 1.0), CLOTH, rough=.7, glow=.35); Q = np.linspace(-2.45, 2.45, 13); up = lambda z: (1 - abs(z / 2.75) ** 3.2) * (1 + .07 * np.sin(z * 4.1))
    for m, (x, y, r) in ((deep, (-.62, .16, .30)), (deep, (-.28, .32, .40)), (deep, (-.12, .74, .34)), (mid, (.02, 1.10, .26)), (mid, (.26, 1.38, .17)), (mid, (.52, 1.42, .11))):
        for a, b in zip(Q[:-1], Q[1:]): s.limb(V(x - .10 * abs(a), y * up(a), a), V(x - .10 * abs(b), y * up(b), b), r * (.45 + .55 * up(a)), r * (.45 + .55 * up(b)), m, "root", .16)
    for i, z in enumerate(np.linspace(-2.4, 2.4, 25)): h = up(z); w = .5 + .5 * np.sin(i * 2.4); s.ball(V(.60 - .10 * abs(z) + .07 * w, (1.38 - .10 * w) * h, z), V(.13, .11, .13) * (.65 + .55 * w), foam, "root", .04)
    for i, z in enumerate(np.linspace(-2.3, 2.3, 19)): w = .5 + .5 * np.sin(i * 1.9 + 1); s.ball(V(.34 + .16 * w - .12 * abs(z), .10, z), V(.20, .13, .17) * (.6 + .5 * w), foam, "root", .05)
    return s, dict(voxel=.034, faces=3600)
def p_card(_=0):
    s = Creature({}, floor=-9); p, r, g = s.mat((.98, .95, .84), CLOTH, glow=.45), s.mat((.88, .10, .10), LEATHER, glow=.7), s.mat((.95, .70, .22), METAL, glow=.5); s.slab(V(0, 0, 0), V(.30, .016, .20), p, "root", bevel=.010); [s.ball(V(0, .016 * k, 0), V(.105, .012, .105), g, "root", .001) or s.ball(V(0, .024 * k, 0), V(.055, .012, .055), r, "root", .001) or [s.ball(V(x, .016 * k, z), V(.035, .010, .026), r, "root", .001) for x in (-.21, .21) for z in (-.12, .12)] for k in (1, -1)]; return s, dict(voxel=.010, faces=1000)
def p_note(_=0):
    s = Creature({}, floor=-9); b, g = s.mat((.12, .10, .20), LEATHER, rough=.15, glow=.3), s.mat((1.0, .78, .34), GLOW, glow=2.2); [s.ball(V(x, -.18, 0), V(.125, .088, .070), b, "root", 0, rot(Z, 24)) or s.limb(V(x + .100, -.15, 0), V(x + .100, .26, 0), .024, .024, b, "root", 0) for x in (-.20, .16)]; s.limb(V(-.10, .24, 0), V(.26, .30, 0), .046, .046, b, "root", 0, flat=(1, 1, 1.5)); s.limb(V(-.10, .14, 0), V(.26, .20, 0), .026, .026, g, "root", 0); return s, dict(voxel=.010, faces=1300)
def p_box(_=0):
    """A pizza box, tied with string, one corner already see-through."""
    s = Creature({}, size=1.0, floor=-.3); bx, rd, st, gr = s.mat((.93, .87, .74), LEATHER, rough=.8), s.mat((.80, .14, .08), LEATHER, rough=.7), s.mat((.62, .48, .28), CLOTH), s.mat((.16, .44, .18), LEATHER, rough=.7)
    s.slab(V(0, 0, 0), V(.40, .055, .40), bx, "root", bevel=.010); s.slab(V(0, .064, 0), V(.41, .012, .41), bx, "root", bevel=.006); [s.lathe(V(0, .066, 0), [(0, r), (h, r)], m, "root") for r, h, m in ((.28, .020, rd), (.215, .034, bx), (.150, .048, gr))]
    [s.slab(V(0, .012, 0), V(*q), st, "root", bevel=.004) for q in ((.013, .110, .425), (.425, .110, .013))]; s.ball(V(0, .125, 0), V(.030, .022, .030), st, "root"); [s.limb(V(0, .125, 0), V(.10 * a, .135, .07 * b), .012, .010, st, "root") for a, b in ((1, 1), (-1, 1), (.6, -1))]
    return s, dict(voxel=.0085, faces=2200)
def customer(_=0):
    """He rowed out, he sat down, he tucked in his napkin. All that is missing is the pizza."""
    t = dict(skin=(.82, .55, .40), hair=(.30, .22, .18), cloth=(.95, .93, .86), metal=(.80, .62, .30)); s = Creature({}); hl, tr, wd, ck, rd, pl, gl, fl, st, dk, straw, wx = s.mat((.10, .42, .62), WOOD), s.mat((.95, .92, .84), WOOD), s.mat((.46, .29, .16), WOOD), s.mat((.95, .92, .86), CLOTH), s.mat((.80, .12, .10), CLOTH), s.mat((.97, .96, .93), LEATHER, rough=.12), s.mat((.10, .28, .12), LEATHER, rough=.08), s.mat(HOT, GLOW, glow=5.0), s.mat((.82, .83, .86), METAL, rough=.18), s.mat((.12, .10, .10), LEATHER), s.mat((.92, .76, .42), WOOD, rough=.8), s.mat((.96, .92, .80), LEATHER, rough=.5)
    L, W = 1.15, .56; keel = lambda z: -.20 + .26 * np.abs(z / L) ** 2.4; rim = lambda z: .22 + .17 * (z / L) ** 2; half = lambda z: W * np.sqrt(np.clip(1 - (z / L) ** 2, 0, 1))
    def hull(p, k=0.0): z = p[:, 2]; h = p[:, 1]; t_ = np.clip((h - keel(z)) / (rim(z) - keel(z) + .02), 0, 1); return np.maximum(np.maximum(np.abs(p[:, 0]) - (half(z) - k) * (.40 + .60 * t_ ** .6), np.maximum(keel(z) + k * 1.4 - h, h - rim(z) - k)), np.abs(z) - L * .975 + k) * .7
    s.add(hull, V(-.7, -.25, -1.2), V(.7, .5, 1.2), hl, "root", .006); s.add(lambda p: hull(p, .055), V(-.7, -.25, -1.2), V(.7, .5, 1.2), hl, "root", .006, cut=True)
    Z = np.linspace(-L * .97, L * .97, 17); [s.limb(V(g * half(Z[i]), rim(Z[i]), Z[i]), V(g * half(Z[i + 1]), rim(Z[i + 1]), Z[i + 1]), .030, .030, tr, "root") for i in range(16) for g in (1, -1)]; s.slab(V(-.12, .13, 0), V(.36, .020, .13), wd, "root"); [s.limb(V(-.30 * g, .27, .78 * g), V(.50 * g, .16, 1.42 * g), .018, .018, wd, "root") or s.slab(V(.56 * g, .15, 1.50 * g), V(.13, .012, .055), wd, "root", R=rot(Y, -48), bevel=.006) for g in (1, -1)]
    # his table: a plank over the side, a cloth, a plate, and a candle in last week's bottle
    P = V(.40, .37, 0); s.slab(P, V(.20, .016, .42), wd, "root"); s.slab(P + V(0, .020, 0), V(.215, .010, .36), ck, "root", bevel=.004); s.slab(P + V(.215, -.070, 0), V(.010, .095, .36), ck, "root", bevel=.004); [s.slab(P + V(-.14 + .14 * i, .029, -.30 + .12 * j), V(.036, .005, .034), rd, "root", bevel=.002) for i in range(3) for j in range(6) if (i + j) % 2 == 0]; [s.slab(P + V(.226, -.045 - .085 * (j % 2), -.30 + .12 * j), V(.005, .030, .040), rd, "root", bevel=.002) for j in range(6)]
    s.lathe(P + V(0, .034, -.02), [(0, .085), (.020, .135)], pl, "root"); B = P + V(-.02, .030, .27); s.lathe(B, [(0, .050), (.13, .052), (.18, .022), (.25, .020)], gl, "root", .008); s.limb(B + V(0, .24, 0), B + V(0, .31, 0), .018, .016, wx, "root"); s.joints["hair"] = B + V(0, .31, 0); flame(s, B + V(0, .305, 0), .085, fl)
    base = len(s.parts); c, m = cook(s, t, .16, .36, .175, hr=.150, coat=(.26, .44, .66)); s.joints.update(hips=V(-.12, .15, 0), arm_r=V(-.12, .42, .165), arm_l=V(-.12, .42, -.165)); off = V(-.12, 0, 0)
    s.lathe(V(.03, .36, 0), [(-.16, .160), (-.05, .172), (.05, .150), (.10, .10)], m["cl"], "chest", thick=.012, folds=5, amp=.010, open_front=2.0, R=rot(Y, 180)); s.lathe(c + V(-.01, .082, 0), [(-.008, .235), (.010, .225)], straw, "head"); s.lathe(c + V(-.01, .085, 0), [(0, .140), (.075, .128), (.090, .06)], straw, "head", k=.015); s.lathe(c + V(-.01, .092, 0), [(0, .146), (.030, .143)], rd, "head")
    for q, z in (("r", 1), ("l", -1)): a = V(.0, .42, .165 * z); h = V(.24, .47, .235 * z); e = V(.09, .33, .255 * z); s.limb(a, e, .054, .050, m["ja"], "arm_" + q, .02); s.limb(e, h, .048, .040, m["sk"], "arm_" + q, .02); s.ball(h, .050, m["sk"], "arm_" + q, .012); s.limb(h - V(0, .06, 0), h + V(.02, .17, 0), .011, .011, st, "arm_" + q, .003); (([s.limb(h + V(.02, .17, .024 * j), h + V(.03, .27, .024 * j), .007, .005, st, "arm_r", .002) for j in (-1, 0, 1)], s.limb(h + V(.02, .17, -.026), h + V(.02, .17, .026), .009, .009, st, "arm_r", .003)) if z > 0 else s.slab(h + V(.025, .22, 0), V(.007, .070, .022), st, "arm_l", bevel=.005))
    for p in s.parts[base:]:
        f0 = p["fn"]; p["fn"] = (lambda q, f0=f0: f0(q - off)); p["lo"] = p["lo"] + off; p["hi"] = p["hi"] + off
        if p["along"]: p["along"] = tuple(x + off for x in p["along"])
    s.joints["head"] = V(-.12, .52, 0); s.lit = [(B + V(0, .34, 0), .16, .4)]
    return s, dict(voxel=.0088, faces=9000)
def taxi(_=0):
    """The water taxi: a yellow gozzo with a chequered stripe, a striped awning over the bow, and a boatman standing at the stern with his oar. Its bow is +Z."""
    t = dict(skin=(.80, .54, .39), hair=(.12, .09, .07), cloth=(.95, .93, .86), metal=(.80, .62, .30)); s = Creature({}); hl, tr, wd, rd, wh, bk, lm, ir = s.mat((1.0, .80, .05), WOOD, glow=.12), s.mat((.95, .92, .84), WOOD), s.mat((.50, .31, .17), WOOD), s.mat((.84, .13, .10), CLOTH), s.mat((.97, .95, .90), CLOTH), s.mat((.07, .07, .09), WOOD), s.mat(CREAM, GLOW, glow=1.5), s.mat((.25, .23, .23), METAL)
    L, W = 1.45, .62; keel = lambda z: -.20 + .30 * np.abs(z / L) ** 2.4; rim = lambda z: .24 + .22 * (z / L) ** 2; half = lambda z: W * np.sqrt(np.clip(1 - (z / L) ** 2, 0, 1))
    def hull(p, k=0.0): z = p[:, 2]; h = p[:, 1]; t_ = np.clip((h - keel(z)) / (rim(z) - keel(z) + .02), 0, 1); return np.maximum(np.maximum(np.abs(p[:, 0]) - (half(z) - k) * (.40 + .60 * t_ ** .6), np.maximum(keel(z) + k * 1.4 - h, h - rim(z) - k)), np.abs(z) - L * .975 + k) * .7
    s.add(hull, V(-.8, -.25, -1.5), V(.8, .6, 1.5), hl, "root", .006); s.add(lambda p: hull(p, .055), V(-.8, -.25, -1.5), V(.8, .6, 1.5), hl, "root", .006, cut=True)
    Z = np.linspace(-L * .97, L * .97, 21); [s.limb(V(g * half(Z[i]), rim(Z[i]), Z[i]), V(g * half(Z[i + 1]), rim(Z[i + 1]), Z[i + 1]), .034, .034, tr, "root") for i in range(20) for g in (1, -1)]
    for g in (1, -1):                                                                     # the chequers along both sides
        for i in range(16):
            for j in range(2):
                z = -1.02 + i * .136; a = V(g * (half(z) + .004), rim(z) - .075 - .062 * j, z); d = np.degrees(np.arctan2(half(z + .05) - half(z - .05), .1)) * g; s.slab(a, V(.012, .030, .070), bk if (i + j) % 2 else wh, "root", R=rot(Y, d), bevel=.003)
    s.slab(V(0, -.02, 0), V(.40, .018, .95), wd, "root"); s.slab(V(0, .15, .30), V(.50, .020, .11), wd, "root"); s.slab(V(0, .17, .30), V(.40, .022, .10), rd, "root", bevel=.012)
    P = [V(g * .30, .40, z) for g in (1, -1) for z in (.62, 1.06)]; [s.limb(p - V(0, .14, 0), p + V(0, .62, 0), .016, .016, wd, "root") for p in P]      # the awning over the bow
    for i in range(6): z = .54 + i * .12; s.slab(V(0, 1.03, z), V(.40, .014, .060), rd if i % 2 else wh, "root", bevel=.006, bend=.12); [s.slab(V(g * .40, .985, z), V(.010, .050, .056), rd if i % 2 else wh, "root", bevel=.004) for g in (1, -1)]
    s.limb(V(0, .44, 1.40), V(0, .72, 1.42), .020, .016, ir, "root"); s.ball(V(0, .78, 1.42), V(.070, .085, .070), lm, "root"); s.joints["hair"] = V(0, .70, 1.42); s.lit = [(V(0, .78, 1.42), .30, .5)]
    base = len(s.parts); c, m = cook(s, t, .30, .50, .165, hr=.150, coat=(.95, .93, .88)); off = V(0, -.02, -.86); s.joints.update(hips=off + V(0, .30, 0), arm_r=off + V(0, .58, .16), arm_l=off + V(0, .58, -.16))
    nv = s.mat((.12, .18, .42), CLOTH); straw = s.mat((.92, .78, .44), CLOTH); [s.ring(V(0, .40 + .060 * i, 0), .170 - .006 * i, .013, nv, "chest", R=rot(X, 90) if False else None) for i in range(4)]
    s.lathe(c + V(-.01, .082, 0), [(-.008, .225), (.010, .215)], straw, "head"); s.lathe(c + V(-.01, .085, 0), [(0, .140), (.085, .132), (.095, .06)], straw, "head", k=.015); s.lathe(c + V(-.01, .092, 0), [(0, .146), (.032, .143)], nv, "head"); s.lathe(c + V(0, -.165, 0), [(0, .10), (.035, .085)], rd, "chest")
    for q, z in (("r", 1), ("l", -1)): a = V(.0, .58, .165 * z); h = V(.27, .52 + .10 * z, .05 + .08 * z); e = V(.13, .46, .20 * z); s.limb(a, e, .054, .050, m["ja"], "arm_" + q, .02); s.limb(e, h, .048, .040, m["sk"], "arm_" + q, .02); s.ball(h, .050, m["sk"], "arm_" + q, .012)
    s.limb(V(.30, 1.05, .10), V(.52, -.55, -.10), .020, .020, wd, "arm_r", .003); s.slab(V(.55, -.68, -.12), V(.012, .20, .070), wd, "arm_r", bevel=.008); [s.limb(V(0, .02, .075 * g), V(0, .30, .070 * g), .070, .075, nv, "root", .02) for g in (1, -1)]
    R = rot(Y, -90)                                                                       # he looks toward the bow, not over the side
    for p in s.parts[base:]:
        f0 = p["fn"]; p["fn"] = (lambda q, f0=f0: f0((q - off) @ R)); lo, hi = p["lo"], p["hi"]; C = np.array([[x, y, z] for x in (lo[0], hi[0]) for y in (lo[1], hi[1]) for z in (lo[2], hi[2])]) @ R.T + off; p["lo"], p["hi"] = C.min(0), C.max(0)
        if p["along"]: p["along"] = tuple(R @ x + off for x in p["along"])
    s.joints["head"] = off + V(0, .66, 0); s.joints["arm_r"], s.joints["arm_l"] = off + R @ V(0, .58, .16), off + R @ V(0, .58, -.16)
    return s, dict(voxel=.0098, faces=14000)
def p_lemon(_=0):
    s = Creature({}, floor=-9); y, w, l = s.mat((.98, .80, .12), LEATHER, rough=.3, glow=.45), s.mat((1.0, .96, .72), LEATHER, rough=.2, glow=.6), s.mat((.20, .54, .16), CLOTH); s.ball(V(0, 0, 0), V(.24, .20, .20), y, "root"); s.limb(V(.17, 0, 0), V(.32, 0, 0), .085, .030, y, "root", .06); s.limb(V(-.17, 0, 0), V(-.28, 0, 0), .070, .026, y, "root", .06); s.ball(V(-.30, .07, 0), V(.11, .012, .050), l, "root", .002, rot(Z, -30)); return s, dict(voxel=.012, faces=1200)
def p_mozzarella(_=0):
    """A knot of it tied with string, a small one beside it, and two leaves of basil."""
    s = Creature({}, floor=-9); w, g, r = s.mat((.90, .87, .78), LEATHER, rough=.16), s.mat((.10, .42, .10), CLOTH), s.mat((.60, .34, .12), CLOTH)
    s.ball(V(-.05, -.02, 0), V(.33, .26, .32), w, "root"); s.ball(V(-.05, .29, 0), V(.15, .11, .15), w, "root", .03); s.ring(V(-.05, .225, 0), .125, .030, r, "root"); s.ball(V(.33, -.10, .22), V(.18, .15, .17), w, "root", .01)
    for a, n in ((20, .15), (75, .12)):
        d = V(np.cos(np.radians(a)), 0, np.sin(np.radians(a))); s.ball(V(-.05, .17, 0) + d * .25, V(n, .022, n * .58), g, "root", .004, rot(Y, -a) @ rot(Z, -38))
    return s, dict(voxel=.0105, faces=3000)
def p_anchovies(_=0):
    """Three, side by side, looking surprised."""
    s = Creature({}, floor=-9); b, u, k = s.mat((.20, .40, .66), METAL, rough=.22, glow=.12), s.mat((.86, .90, .94), METAL, rough=.18, glow=.15), s.mat((.03, .03, .05), LEATHER, rough=.1)
    for i, (z, q) in enumerate(((-.21, 9), (0, -4), (.21, 6))):
        R = rot(Y, q); P = lambda x, y, zz: R @ V(x, y, zz) + V(0, .05 * (i % 2), z); s.ball(P(0, 0, 0), V(.40, .105, .088), u, "root", .01, R); s.ball(P(-.01, .040, 0), V(.385, .085, .080), b, "root", .01, R); [s.limb(P(-.36, 0, 0), P(-.54, .02, .11 * a), .036, .016, b, "root", .02, flat=(1, .5, 1)) for a in (1, -1)]; [s.ball(P(.29, .055, .058 * a), .026, k, "root", .002) for a in (1, -1)]; s.limb(P(.02, .11, 0), P(-.09, .17, 0), .030, .012, b, "root", .01)
    return s, dict(voxel=.0105, faces=3000)
def p_clams(_=0):
    """One wide open, hinge in the middle, and a small one shut."""
    s = Creature({}, floor=-9); a, b, m, o = s.mat((.42, .33, .30), LEATHER, rough=.32), s.mat((.17, .12, .13), LEATHER, rough=.35), s.mat((.80, .76, .80), LEATHER, rough=.14), s.mat((.96, .62, .40), LEATHER, rough=.22)
    for e in (1, -1):
        R = rot(Z, e * 20); c = V(-.08 + e * .29, .02, -.06); s.ball(c, V(.29, .115, .31), a, "root", 0, R); [s.ring(c + R @ V(0, y, 0), q, .014, b, "root", R=R) for y, q in ((-.05, .262), (.0, .298))]
        s.ball(c + R @ V(0, .060, 0), V(.235, .070, .255), m, "root", 0, R); s.ball(c + R @ V(0, .115, .01), V(.095, .060, .185), o, "root", .01, R @ rot(Y, 18)); s.ball(c + R @ V(.07, .12, -.09), V(.07, .05, .07), o, "root", .03, R)
    s.limb(V(-.08, -.05, -.22), V(-.08, -.05, .10), .045, .045, b, "root", .01)
    R = rot(Y, 25); s.ball(V(.24, -.05, .44), V(.21, .115, .17), a, "root", 0, R); [s.ball(V(.24, -.05, .44) + R @ V(-.05 * i, .012 * i, 0), V(.212 - .045 * i, .117 - .006 * i, .172 - .032 * i), (b, a)[i % 2], "root", 0, R) for i in (1, 2, 3)]
    return s, dict(voxel=.0095, faces=4200)
def coatman(_=0):
    """A hat, a coat and what hangs in it. Nobody has seen more of him than that."""
    s = Creature(dict(hips=(0, 9, 0), hair=(0, 9, 0)), floor=-.02); ct, ct2, li, hat, bd, sh, tr, gv, gd, red, st, sc = s.mat((.60, .44, .25), CLOTH), s.mat((.45, .31, .16), CLOTH), s.mat((.50, .05, .10), CLOTH), s.mat((.24, .17, .13), CLOTH), s.mat((.70, .12, .10), CLOTH), s.mat((.035, .03, .045), CLOTH), s.mat((.15, .14, .19), CLOTH), s.mat((.16, .10, .07), LEATHER, rough=.4), s.mat((.98, .74, .26), METAL, rough=.2, glow=.35), s.mat((.86, .05, .05), LEATHER, rough=.15, glow=.1), s.mat((.80, .84, .90), METAL, rough=.2, glow=.15), s.mat((.12, .42, .44), CLOTH)
    [s.limb(V(.0, .30, .060 * z), V(.01, .06, .070 * z), .058, .046, tr, "root", .01) or s.ball(V(.045, .035, .075 * z), V(.085, .038, .045), gv, "root", .01) for z in (1, -1)]; s.ball(V(-.015, .42, 0), V(.112, .190, .140), tr, "root", .02); s.limb(V(.085, .56, 0), V(.100, .36, 0), .030, .016, sc, "root", .004, flat=(1, 1, .7)); [s.ball(V(.098, y, .045), V(.010, .011, .011), gd, "root", .001) for y in (.33, .40, .47)]
    s.lathe(V(-.015, .085, 0), [(0, .235), (.16, .205), (.34, .180), (.46, .150), (.52, .095)], ct, "root", thick=.020, folds=7, amp=.010, open_front=1.75)
    for z in (1, -1):
        a, b = V(.10, .33, .155 * z), V(.20, .33, .47 * z); d = (b - a) / np.linalg.norm(b - a); R = rot(Y, -np.degrees(np.arctan2(d[2], d[0]))); n = R @ V(0, 0, 1); n = n if n[0] > 0 else -n; c = (a + b) / 2
        s.slab(c, V(.180, .240, .014), ct, "root", R=R, bevel=.010); s.slab(c + n * .012, V(.166, .226, .008), li, "root", R=R, bevel=.004)
        e = V(.03, .50, .245 * z); h = b + V(0, .215, 0) - d * .02; s.limb(V(-.01, .575, .120 * z), e, .062, .056, ct, "root", .03); s.limb(e, h, .054, .046, ct, "root", .02); s.ring(h - (h - e) * .16, .046, .014, ct2, "root", R=rot(Z, 60)); s.ball(h, V(.060, .062, .060), gv, "root", .01)
        P = lambda u, v: c + d * u + V(0, v, 0) + n * .026
        if z > 0:          # watches in a row, a horn against bad luck, a ladle
            [s.ring(P(u, .12), .036, .011, gd, "root", R=R @ rot(X, 90)) or s.ball(P(u, .12), V(.024, .024, .024), st, "root", .001) for u in (-.10, .0, .10)]; s.limb(P(-.09, .02), P(-.05, -.13), .030, .006, red, "root", 0); s.ball(P(-.09, .035), .030, gd, "root", 0); s.limb(P(.06, .03), P(.06, -.10), .010, .010, st, "root", 0); s.ball(P(.06, -.125), V(.042, .042, .030), st, "root", .004)
        else:              # a pan, two pairs of glasses, a fork
            s.lathe(P(-.05, -.07) - n * .010, [(0, .060), (.026, .070)], st, "root", R=np.stack([d, n, np.cross(d, n)], 1), thick=.010); s.limb(P(-.05, .0), P(-.05, .12), .012, .012, gv, "root", 0); [s.ring(P(.07 + .032 * j, y), .023, .0085, gd, "root", R=R @ rot(X, 90)) for j in (-1, 1) for y in (.13, .06)]; s.limb(P(.08, .0), P(.08, -.15), .009, .009, gd, "root", 0); [s.limb(P(.08 + .018 * j, -.10), P(.08 + .018 * j, -.16), .006, .005, gd, "root", 0) for j in (-1, 0, 1)]
    s.ball(V(.01, .685, 0), V(.088, .098, .088), sh, "root", .01); s.lathe(V(-.012, .575, 0), [(0, .120), (.07, .122), (.135, .150)], ct2, "root", thick=.018, open_front=1.5); s.ring(V(.0, .592, 0), .098, .034, sc, "root", .01)
    H = V(.012, .765, 0); T = rot(Z, -9); s.lathe(H, [(-.012, .205), (.004, .212), (.018, .120)], hat, "root", R=T, squash=(1, .94)); s.lathe(H, [(.0, .122), (.075, .116), (.128, .092), (.140, .050)], hat, "root", .012, R=T); s.ball(H + T @ V(.0, .150, 0), V(.085, .022, .026), hat, "root", .01, T, cut=True); s.lathe(H, [(.018, .128), (.050, .126)], bd, "root", R=T)
    [s.ball(V(.088, .690, .032 * z), V(.010, .011, .015), gd, "root", .001) for z in (1, -1)]
    return s, dict(voxel=.0066, faces=9000)
def brick(_=0):
    s = Creature({}, floor=-9); b, m, p, t = s.mat((.70, .24, .14), STONE, rough=.8), s.mat((.80, .76, .68), STONE), s.mat((.78, .62, .40), LEATHER, rough=.8), s.mat((.90, .84, .70), CLOTH); s.slab(V(0, 0, 0), V(.34, .13, .19), b, "root", bevel=.022); [s.slab(V(x, .125, 0), V(.055, .03, .095), m, "root", bevel=.02) for x in (-.17, .0, .17)]; s.slab(V(-.20, 0, 0), V(.155, .142, .202), p, "root", bevel=.012); s.ring(V(-.12, 0, 0), .185, .016, t, "root", R=rot(Z, 90), squash=(.80, 1.18)); return s, dict(voxel=.011, faces=1800)
def piano(_=0):
    """Still not delivered. Origin under its feet."""
    s = Creature(dict(hips=(0, 9, 0), hair=(0, 9, 0)), floor=-.02); w, d, iv, bk, gd, rp = s.mat((.44, .17, .08), WOOD, rough=.2), s.mat((.26, .10, .05), WOOD, rough=.2), s.mat((.98, .96, .90), LEATHER, rough=.15, glow=.1), s.mat((.07, .06, .08), LEATHER, rough=.15), s.mat((.95, .72, .28), METAL, rough=.2), s.mat((.80, .66, .42), CLOTH)
    s.slab(V(0, .66, 0), V(.26, .58, .80), w, "root", bevel=.03); s.slab(V(0, 1.27, 0), V(.31, .035, .85), d, "root", bevel=.02); s.slab(V(0, .06, 0), V(.29, .06, .83), d, "root", bevel=.02); s.slab(V(.38, .60, 0), V(.17, .05, .78), d, "root", bevel=.02); s.slab(V(.40, .665, 0), V(.135, .022, .72), iv, "root", bevel=.006); [s.slab(V(.46, .692, -.70 + i * .0483), V(.002, .010, .004), bk, "root", bevel=.001) for i in range(30)]
    [s.slab(V(.355, .705, -.655 + i * .0965), V(.082, .022, .024), bk, "root", bevel=.005) for i in range(15) if i % 7 not in (2, 6)]; [s.slab(V(.265, .96, .40 * z), V(.012, .19, .31), d, "root", bevel=.012) or s.ring(V(.282, .96, .40 * z), .12, .011, gd, "root", R=rot(Z, 90)) or s.limb(V(.50, .55, .70 * z), V(.46, .06, .70 * z), .050, .036, d, "root", 0) or s.limb(V(.28, 1.06, .74 * z), V(.42, 1.08, .74 * z), .013, .013, gd, "root", 0) or s.limb(V(.42, 1.07, .74 * z), V(.42, 1.24, .74 * z), .034, .030, iv, "root", 0) for z in (1, -1)]; [s.ball(V(.30, .13, .08 * i), V(.07, .016, .026), gd, "root", .002) for i in (-1, 0, 1)]
    [s.slab(V(0, .66, .46 * z), V(.285, .665, .022), rp, "root", bevel=.012) for z in (1, -1)]; s.ring(V(0, 1.40, 0), .10, .024, rp, "root", R=rot(X, 90)); [s.limb(V(0, 1.32, .46 * z), V(0, 1.40, .09 * z), .022, .022, rp, "root", 0) for z in (1, -1)]; return s, dict(voxel=.0125, faces=8000)
def horn(_=0):
    """Red coral, point down at the origin, in a gold cap. It works better the bigger it is."""
    s = Creature(dict(hips=(0, 9, 0), hair=(0, 9, 0)), floor=-.02); r, g = s.mat((.72, .015, .02), LEATHER, rough=.10, glow=.04), s.mat((.98, .74, .26), METAL, rough=.18, glow=.15); P = [V(0, 0, 0), V(.12, .42, .05), V(.02, .95, .10), V(-.22, 1.50, .02), V(-.16, 2.05, -.05), V(0, 2.42, 0)]; R = (.02, .13, .235, .32, .37, .36)
    [s.limb(P[i], P[i + 1], R[i], R[i + 1], r, "root", .08) for i in range(5)]; s.lathe(V(0, 2.40, 0), [(-.06, .39), (.06, .43), (.16, .41), (.24, .28), (.30, .10)], g, "root", .02); [s.ball(V(.42 * a, 2.46, .42 * b), V(.05, .06, .05), g, "root", .01) for a, b in AROUND(10)]; s.ring(V(0, 2.80, 0), .13, .034, g, "root", R=rot(X, 90)); return s, dict(voxel=.014, faces=4000)
def haunt(_=0):
    """Half a kitchen, on its way round. Turn it about the origin."""
    s = Creature(dict(hips=(0, 9, 0), hair=(0, 9, 0)), floor=-9); w, st, ir, cr, bl, gd, rd = s.mat((.66, .42, .21), WOOD), s.mat((.90, .74, .42), CLOTH), s.mat((.32, .32, .36), METAL, rough=.3), s.mat(CREAM, LEATHER, rough=.12), s.mat((.14, .36, .72), LEATHER, rough=.15), s.mat((.95, .62, .32), METAL, rough=.2), s.mat((.78, .16, .12), CLOTH)
    def at(i, y, tz, tx): t = i * 2 * np.pi / 7; return V(3.0 * np.cos(t), y, 3.0 * np.sin(t)), rot(Y, -np.degrees(t)) @ rot(Z, tz) @ rot(X, tx)
    for i, y, tz, tx in ((0, 1.3, 30, 20), (4, 1.7, -40, 60)):       # straw chairs
        o, R = at(i, y, tz, tx); s.slab(o, V(.24, .030, .24), st, "root", R=R, bevel=.012); [s.limb(o + R @ V(a * .21, 0, b * .21), o + R @ V(a * .24, -.46, b * .24), .030, .024, w, "root", 0) for a in (1, -1) for b in (1, -1)]; [s.limb(o + R @ V(-.21, 0, b * .21), o + R @ V(-.28, .56, b * .21), .030, .024, w, "root", 0) for b in (1, -1)]; [s.limb(o + R @ V(-.23 - .02 * k, .20 + .15 * k, -.21), o + R @ V(-.23 - .02 * k, .20 + .15 * k, .21), .026, .026, w, "root", 0) for k in (0, 1, 2)]
    for i, y, tz, tx in ((1, .9, 60, 10), (5, 1.1, 75, -30)): o, R = at(i, y, tz, tx); s.lathe(o, [(0, .16), (.025, .26), (.05, .32)], cr, "root", R=R, thick=.014); s.ring(o + R @ V(0, .045, 0), .285, .016, bl, "root", R=R); s.ball(o + R @ V(0, .018, 0), V(.09, .010, .09), bl, "root", .001, R)
    o, R = at(2, 1.5, -20, 50); s.lathe(o, [(0, .27), (.03, .28), (.10, .30)], ir, "root", R=R, thick=.018); s.lathe(o, [(-.005, .27), (.02, .27)], ir, "root", R=R); s.limb(o + R @ V(.28, .07, 0), o + R @ V(.80, .12, 0), .034, .040, ir, "root", 0)
    o, R = at(3, 1.0, 25, 15); s.lathe(o, [(-.20, .20), (-.02, .17), (.0, .15), (.16, .20)], gd, "root", R=R); s.ball(o + R @ V(0, .20, 0), V(.20, .05, .20), gd, "root", .01, R); s.ball(o + R @ V(0, .27, 0), .040, ir, "root", 0); s.limb(o + R @ V(-.18, .12, 0), o + R @ V(-.34, .10, 0), .030, .028, ir, "root", .01); s.limb(o + R @ V(-.34, .10, 0), o + R @ V(-.32, -.12, 0), .028, .022, ir, "root", .01)
    o, R = at(6, 1.55, 10, 70); s.limb(o + R @ V(0, -.62, 0), o + R @ V(0, .48, 0), .028, .028, w, "root", 0); s.lathe(o + R @ V(0, -.98, 0), [(0, .24), (.18, .17), (.36, .07)], st, "root", R=R, folds=12, amp=.02); s.ring(o + R @ V(0, -.74, 0), .140, .018, rd, "root", R=R); return s, dict(voxel=.0155, faces=8000)
def pot(_=0):
    """Basil, from the third floor."""
    s = Creature(dict(hips=(0, 9, 0), hair=(0, 9, 0)), floor=-.02); t, e, l, l2 = s.mat((.80, .38, .20), CLOTH, rough=.8), s.mat((.20, .13, .09), CLOTH), s.mat((.20, .55, .16), CLOTH), s.mat((.34, .68, .22), CLOTH); s.lathe(V(0, 0, 0), [(0, .24), (.38, .33)], t, "root"); s.lathe(V(0, .36, 0), [(0, .37), (.10, .38)], t, "root", thick=.025); s.lathe(V(0, .34, 0), [(0, .33), (.08, .33)], e, "root")
    r = np.random.default_rng(3); [s.ball(V(.26 * np.cos(a) * q, .55 + .22 * (1 - q) + .06 * np.sin(5 * a), .26 * np.sin(a) * q), V(.13, .05, .10), (l, l2)[i % 2], "root", .01, rot(Y, np.degrees(-a)) @ rot(Z, 24 * r.uniform(-1, 1.4))) for i, (a, q) in enumerate((x, q) for q, n in ((1.05, 9), (.55, 6), (.1, 2)) for x in np.linspace(0, 6.28, n + 1)[:-1])]; return s, dict(voxel=.013, faces=2200)

# ---------------------------------------------------------------- what Signal brings along: pointing along +X, the lamps are lit by view/showpiece.gd
LAMPS = [((1.0, .07, .03), 1.62), ((1.0, .62, .04), 1.30), ((.10, .95, .32), .98)]
def lights(_=0):
    """A traffic light on a painted drum, the kind that is put up in five minutes and stays for ten years."""
    s = Creature(dict(hips=(0, 9, 0), hair=(0, 9, 0)), floor=-.02); b, st, rd, wh = s.mat((.13, .15, .22), LEATHER, rough=.45), s.mat((.62, .67, .75), METAL, rough=.35), s.mat((.86, .08, .05), LEATHER, rough=.45), s.mat(CREAM, LEATHER, rough=.45)
    s.lathe(V(0, 0, 0), [(0, .30), (.10, .29), (.30, .24)], rd, "root", .01); s.lathe(V(0, .10, 0), [(0, .292), (.09, .272)], wh, "root", .004); s.limb(V(0, .30, 0), V(0, .85, 0), .055, .050, st, "root")
    s.slab(V(0, 1.30, 0), V(.13, .52, .20), b, "root", .01, bevel=.05)
    for c, y in LAMPS: s.ball(V(.120, y, 0), V(.05, .115, .115), s.mat(tuple(.32 * k for k in c), LEATHER, rough=.2), "root", .004); s.lathe(V(.10, y, 0), [(0, .135), (.15, .145)], b, "root", R=rot(Z, -90), thick=.014, open_front=2.2)
    return s, dict(voxel=.0095, faces=3600)
def lamp(i): c, y = LAMPS[i]; s = Creature(dict(hips=(0, 9, 0), hair=(0, 9, 0)), floor=-9); s.ball(V(.128, y, 0), V(.056, .122, .122), s.mat(c, GLOW, glow=1.7), "root"); return s, dict(voxel=.010, faces=500)
def zebra(_=0):
    """A crossing, painted in a hurry inside a circle of 2.4."""
    s = Creature(dict(hips=(0, 9, 0), hair=(0, 9, 0)), floor=-.02); w = s.mat((.97, .95, .88), CLOTH, rough=.8, glow=.10); [s.slab(V(0, .02, z), V(np.sqrt(2.2 ** 2 - (abs(z) + .21) ** 2), .020, .21), w, "root", bevel=.012) for z in (-1.70, -.85, 0, .85, 1.70)]; return s, dict(voxel=.017, faces=700)
def glove(_=0):
    """A white glove as big as a car door. The finger ends at the origin."""
    s = Creature(dict(hips=(0, 9, 0), hair=(0, 9, 0), hand_r=(0, .205, 0), fore_r=(0, .50, 0)), size=6.5, floor=-.02); w, o, d = s.mat((.97, .96, .93), LEATHER, rough=.5, glow=.08), s.mat((1.0, .60, .05), LEATHER, rough=.42), s.mat((.60, .66, .74), METAL, rough=.4)
    s.hand("r", w, "point", big=1.15, slim=1.25); s.lathe(V(0, .225, 0), [(0, .036), (.045, .056), (.060, .058)], w, "hand_r", .006); s.lathe(V(0, .285, 0), [(0, .046), (.075, .046)], o, "hand_r"); s.lathe(V(0, .355, 0), [(0, .042), (.06, .042)], d, "hand_r"); return s, dict(voxel=.0026, faces=5000)
def p_whistle(_=0):
    """What a whistle looks like when it is official: three bows of sound, one behind the other."""
    s = Creature({}, floor=-9); m = [s.mat(c, GLOW, glow=g) for c, g in (((1.0, .96, .80), 1.6), ((1.0, .80, .36), 1.3), ((1.0, .62, .16), 1.0))]
    for i, (x, r, w) in enumerate(((.02, .46, .052), (-.20, .37, .044), (-.40, .28, .036))): A = np.radians(np.linspace(-62, 62, 11)); P = [V(x + r * (np.cos(a) - .75), 0, r * np.sin(a)) for a in A]; [s.limb(P[j], P[j + 1], w * (.35 + .65 * np.cos(A[j])), w * (.35 + .65 * np.cos(A[j + 1])), m[i], "root", .004) for j in range(10)]
    return s, dict(voxel=.012, faces=1800)
def p_parcel(_=0):
    """One of Pelejo's parcels, on its own for once. Stands on 0."""
    s = Creature({}, floor=-9); cd, tp, rd, wh, st = s.mat((.80, .58, .32), CLOTH, rough=.85), s.mat((.95, .90, .74), CLOTH, rough=.5), s.mat((.88, .20, .14), CLOTH, rough=.5), s.mat((.97, .96, .92), CLOTH, rough=.7), s.mat((.62, .48, .28), CLOTH)
    s.slab(V(0, .15, 0), V(.21, .145, .17), cd, "root", bevel=.018); s.slab(V(0, .15, 0), V(.213, .149, .034), tp, "root", bevel=.006); s.slab(V(0, .15, 0), V(.034, .150, .173), rd, "root", bevel=.006); s.slab(V(.13, .20, .171), V(.055, .038, .004), wh, "root", bevel=.003)
    A = np.linspace(0, np.pi, 9); [s.limb(V(.045 * np.cos(a), .295 + .075 * np.sin(a), 0), V(.045 * np.cos(b), .295 + .075 * np.sin(b), 0), .009, .009, st, "root") for a, b in zip(A[:-1], A[1:])]; return s, dict(voxel=.0085, faces=2200)
def p_rose(_=0):
    """Thrown stem last: the flower leads."""
    s = Creature({}, floor=-9); g, d = s.mat((.16, .48, .20), LEATHER, rough=.5), s.mat((.10, .34, .14), LEATHER, rough=.5); R_ = [s.mat(c, CLOTH, rough=.5, glow=.22) for c in ((.72, .03, .10), (.84, .06, .15), (.94, .12, .22))]; s.limb(V(-.52, 0, 0), V(.12, 0, 0), .020, .026, g, "root", 0); [s.ball(V(x, 0, .10 * z), V(.12, .014, .055), d, "root", .001, rot(Y, 40 * z)) for x, z in ((-.18, 1), (-.32, -1))]
    s.lathe(V(.08, 0, 0), [(0, .03), (.05, .10), (.10, .13)], g, "root", R=rot(Z, -90)); s.ball(V(.24, 0, 0), V(.12, .10, .10), R_[0], "root", 0)
    for j, (r, n, x, tilt) in enumerate(((.10, 3, .30, 14), (.16, 4, .26, 34), (.22, 5, .20, 56))):
        for i in range(n): a = i * 2 * np.pi / n + j * .7; o = V(x, r * np.cos(a), r * np.sin(a)); s.ball(o, V(.13, .024, .12 + .02 * j), R_[j], "root", .004, rot(X, np.degrees(a)) @ rot(Z, tilt))
    return s, dict(voxel=.010, faces=3000)
def p_heart(_=0):
    """An invitation, tied with a ribbon. It flies point last."""
    s = Creature({}, floor=-9); p, l, r = s.mat((.96, .26, .44), LEATHER, rough=.16, glow=.35), s.mat((1.0, .62, .72), LEATHER, rough=.2, glow=.4), s.mat((.99, .95, .88), CLOTH, rough=.6, glow=.15)
    for z in (1, -1): s.ball(V(.13, 0, .135 * z), V(.17, .115, .165), p, "root", .05); s.limb(V(.10, 0, .16 * z), V(-.30, 0, .01 * z), .125, .035, p, "root", .06, flat=(1, .85, 1)); s.ball(V(.19, .085, .15 * z), V(.05, .022, .045), l, "root", .01)
    s.ring(V(-.06, 0, 0), .185, .022, r, "root", R=rot(Z, 90), squash=(.72, 1.0)); return s, dict(voxel=.011, faces=2200)
def p_spout(_=0):
    """What was under the hat: a jet that opens at the top. Stands on 0, 2.6 high."""
    s = Creature({}, floor=-9); deep, mid, foam = s.mat((.12, .46, .60), LEATHER, rough=.08, glow=.12), s.mat((.34, .74, .82), LEATHER, rough=.08, glow=.25), s.mat((.95, .99, 1.0), CLOTH, rough=.7, glow=.35)
    s.limb(V(0, 0, 0), V(0, .55, 0), .40, .20, deep, "root", .08); s.limb(V(0, .5, 0), V(.03, 1.5, .02), .20, .17, mid, "root", .06); s.limb(V(.03, 1.5, .02), V(0, 2.35, 0), .17, .22, mid, "root", .08); r = np.random.default_rng(5)
    for i in range(6): a = i * 1.047 + .3 * r.uniform(-1, 1); s.ball(V(.15 * np.cos(a), 2.45 + .10 * r.uniform(-1, 1), .15 * np.sin(a)), V(.13, .15, .13) * r.uniform(.8, 1.2), foam, "root", .06)
    for i in range(16):      # what falls back is drops, not arms
        a = i * 2.4; q = .30 + .62 * (i / 15); h = 2.55 - 1.55 * (i / 15) ** 1.6 + .12 * r.uniform(-1, 1); k = r.uniform(.055, .10); s.ball(V(q * np.cos(a), h, q * np.sin(a)), V(k * .85, k * (1.2 + i / 15), k * .85), (mid, foam)[i % 3 == 0], "root", 0)
    for i in range(12): a = i * .5236; k = r.uniform(.7, 1.25); q = r.uniform(.42, .60); s.ball(V(q * np.cos(a), .05, q * np.sin(a)), V(.13, .07, .13) * k, (foam, mid)[i % 2], "root", .04)
    return s, dict(voxel=.022, faces=3400)
def p_paw(_=0):
    """A sloth's hand that has come a long way: the wrist at the origin, three claws forward."""
    s = Creature({}, floor=-9); fur, dk, cl = s.mat((.56, .42, .29), CLOTH, rough=.9), s.mat((.40, .29, .20), CLOTH, rough=.9), s.mat((.96, .90, .76), LEATHER, rough=.3); s.ball(V(.02, 0, 0), V(.17, .125, .15), fur, "root", .05); s.limb(V(-.14, 0, 0), V(.02, 0, 0), .115, .125, fur, "root", .05)
    for i, z in enumerate((-.085, 0, .085)):
        P = [V(.10, .01, z), V(.24, .045, z * 1.25), V(.37, .015, z * 1.35), V(.45, -.07, z * 1.3)]; [s.limb(P[j], P[j + 1], (.045, .042, .032)[j], (.042, .032, .012)[j], cl, "root", .004) for j in range(3)]; s.ball(V(.12, .03, z), V(.06, .055, .05), dk, "root", .03)
    return s, dict(voxel=.012, faces=2400)
def p_reach(_=0):
    """One metre of arm, to be drawn out as long as it takes."""
    s = Creature({}, floor=-9); fur, dk = s.mat((.56, .42, .29), CLOTH, rough=.9), s.mat((.46, .34, .23), CLOTH, rough=.9); X = np.linspace(-.02, 1.0, 12); [s.limb(V(a, 0, 0), V(b, 0, 0), .098 + .010 * np.sin(a * 21), .098 + .010 * np.sin(b * 21), fur, "root", .03) for a, b in zip(X[:-1], X[1:])]
    g = np.random.default_rng(3); [s.ball(V(x, .075 * np.cos(t), .075 * np.sin(t)), V(.045, .034, .034), dk if i % 3 == 0 else fur, "root", .02) for i, (x, t) in enumerate(zip(g.uniform(.05, .95, 34), g.uniform(0, 6.28, 34)))]; return s, dict(voxel=.013, faces=1800)

def p_lick(_=0):
    """The end of an okapi's tongue: blue, broad, turned up at the tip. The root at the origin."""
    s = Creature({}, floor=-9); b, d = s.mat((.30, .34, .80), SKIN, rough=.16, glow=.10), s.mat((.17, .18, .52), SKIN, rough=.2, glow=.05); P = [V(-.10, 0, 0), V(.08, -.01, 0), V(.24, .01, 0), V(.36, .07, 0), V(.42, .15, 0)]
    [s.limb(P[i], P[i + 1], (.075, .10, .115, .10)[i], (.10, .115, .10, .055)[i], b, "root", .05, flat=(1, .45, 1)) for i in range(4)]; [s.limb(V(x, .045 + dy, 0), V(x + .13, .045 + dz, 0), .012, .010, d, "root", .006) for x, dy, dz in ((-.06, .002, -.006), (.08, -.006, .012))]; return s, dict(voxel=.011, faces=1500)
def p_tongue(_=0):
    """One metre of it, to be drawn out as long as it takes."""
    s = Creature({}, floor=-9); b, d = s.mat((.30, .34, .80), SKIN, rough=.16, glow=.10), s.mat((.17, .18, .52), SKIN, rough=.2, glow=.05); X = np.linspace(-.02, 1.0, 12); [s.limb(V(a, 0, 0), V(c, 0, 0), .078 + .006 * np.sin(a * 19), .078 + .006 * np.sin(c * 19), b, "root", .03, flat=(1, .55, 1)) for a, c in zip(X[:-1], X[1:])]
    s.limb(V(0, .042, 0), V(.99, .042, 0), .012, .012, d, "root", .006); return s, dict(voxel=.012, faces=1200)
def p_news(_=0):
    """Today's paper, unfolded, with two holes in it for the news from the other side. It looks along +X; its middle at the origin."""
    s = Creature({}, floor=-9); p, i, g = s.mat((.93, .90, .80), CLOTH, rough=.8, glow=.12), s.mat((.10, .09, .14), CLOTH, rough=.8), s.mat((.50, .48, .52), CLOTH, rough=.8)
    for z in (1, -1):
        R = rot(Y, 13 * z); at = lambda x, y, w: R @ V(x, y, w * z); slab = lambda x, y0, y1, a, b, m, t=.010: s.slab(at(x, (y0 + y1) / 2, (a + b) / 2), V(t, (y1 - y0) / 2, (b - a) / 2), m, "root", R=R, bevel=.004)
        [slab(0, *q, p) for q in ((.155, .36, .0, .54), (-.36, .015, .0, .54), (.01, .16, .0, .185), (.01, .16, .325, .54))]; s.ring(at(.004, .085, .255), .082, .016, i, "root", R=R @ rot(Z, 90)); slab(.014, .235, .315, .04, .50, i, .006); [slab(.014, y, y + .022, .04, .50 - .10 * (k == 2), g, .005) for k, y in enumerate((-.07, -.13, -.19, -.25, -.31))]
    return s, dict(voxel=.0095, faces=4200)
def p_coat(_=0):
    """A trench coat with nobody in it, sleeves out. Its middle at the origin."""
    s = Creature({}, floor=-9); c, l, b, g = s.mat((.62, .43, .22), CLOTH, rough=.85), s.mat((.72, .52, .28), CLOTH, rough=.85), s.mat((.32, .17, .08), LEATHER, rough=.5), s.mat((.95, .68, .22), METAL, rough=.25)
    s.limb(V(0, .34, 0), V(0, -.10, 0), .25, .29, c, "root", .06, flat=(.42, 1, 1)); s.limb(V(0, -.10, 0), V(.03, -.50, 0), .29, .39, c, "root", .08, flat=(.36, 1, 1))
    for z in (1, -1): s.limb(V(0, .34, .20 * z), V(.03, .24, .52 * z), .12, .115, c, "root", .05); s.limb(V(.03, .24, .52 * z), V(.12, .02, .74 * z), .115, .12, c, "root", .04); s.limb(V(.115, .03, .735 * z), V(.135, -.03, .755 * z), .135, .135, l, "root", .01); s.limb(V(.07, .56, .17 * z), V(.13, .22, .03 * z), .07, .05, l, "root", .02, flat=(.5, 1, 1.4)); [s.ball(V(.135, y, .09 * z), V(.018, .028, .028), b, "root", 0) for y in (.08, -.28)]
    s.ring(V(0, -.09, 0), .30, .040, b, "root", squash=(.44, 1.0)); s.slab(V(.15, -.09, 0), V(.02, .055, .06), g, "root", bevel=.01); return s, dict(voxel=.017, faces=3000)

ALL = {f"{f.__name__}{t}": (f, t) for f in (melee, ranged, siege, tower, core, baker) for t in (0, 1)}
ALL.update({f.__name__: (f, None) for f in (gatto, gabbiano, granchio, siren, mountain, post, lotto, sweeper, signora, panaro, player, musician, zampognaro, supporter, strillone, taxi, tourist, chandelier, drum, hoof, scooter, riders_couple, riders_boxes, riders_family, riders_nonna, p_cheese, p_ball, p_tomato, p_calzone, p_cutter, p_rocket, p_shard, p_writ, p_keys, p_card, p_note, p_lemon, p_mozzarella, p_anchovies, p_clams, coatman, brick, p_box, customer, piano, horn, haunt, pot)})
ALL.update({f"{f.__name__}{t}{x}": (lambda t, f=f, who=who: f(t, who), t) for f, x, who in ((melee, "b", "zia"), (melee, "c", "nonno"), (ranged, "b", "ninnella"), (ranged, "c", "spilungone")) for t in (0, 1)})
PAINTS = {"": (.05, .62, .58), "_r": (.80, .06, .05), "_y": (.97, .70, .16)}
def parked(paint): s, o = scooter(paint=paint, lit=False); return s, dict(voxel=.0135, faces=1500)       # the same one, seen from further away and never close
ALL.update({f.__name__: (f, None) for f in (lights, zebra, glove, p_whistle, p_wave, p_parcel, p_paw, p_reach, p_rose, p_heart, p_spout, p_lick, p_tongue, p_news, p_coat)}); ALL.update({"lamp_" + c: (lambda i=i: lamp(i), None) for i, c in enumerate("rag")})
ALL.update({"kid_" + w: (lambda w=w: kid(w), None) for w in "ab"})
ALL.update({"parked" + k: (lambda p=p: parked(p), None) for k, p in PAINTS.items()})
ALL.update(scooter_r=(lambda: scooter(paint=PAINTS["_r"]), None), scooter_y=(lambda: scooter(paint=PAINTS["_y"]), None))
import creatures_iquitos, creatures_kinshasa
ALL.update(creatures_iquitos.use(sys.modules[__name__]))
ALL.update(creatures_kinshasa.use(sys.modules[__name__]))
def native(who, town):
    global HERE
    HERE = LOCAL[town][who]
    try: return ALL[who][0]()
    finally: HERE = None
ALL.update({f"{w}-{t}": (lambda w=w, t=t: native(w, t), None) for t in LOCAL for w in LOCAL[t]})
def job(k):
    f, t = ALL[k]; s, o = f() if t is None else f(t); o["voxel"] *= float(os.environ.get("COARSE", "1")); return k, s.build(f"{OUT}/{k}.bin", hi=False, **o)
if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    with ProcessPoolExecutor(int(os.environ.get("JOBS", "5"))) as ex:
        for k, r in ex.map(job, sys.argv[1:] or list(ALL)): print("sculpted", k, r, flush=True)
