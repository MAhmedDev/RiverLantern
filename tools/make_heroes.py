"""Sculpts the ten heroes. Usage:
uv run --with numpy --with scipy --with scikit-image --with fast-simplification python tools/make_heroes.py [key ...]
Each function builds one hero from soft volumes (see sculpt_lib.py). Shapes are exaggerated on purpose: in a match a hero is about
as tall as a thumb, so each needs one big thing nobody else has."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from concurrent.futures import ProcessPoolExecutor
from sculpt_lib import *
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "art", "heroes")
IRON, BRASS, STEEL, GOLD = (.23, .22, .24), (.72, .50, .22), (.66, .67, .70), (.90, .68, .28)
TOMATO, BASIL, CREAM, LEMON, INK = (.80, .13, .07), (.13, .42, .12), (.94, .90, .80), (.98, .80, .12), (.07, .06, .08)
X, Y, Z = (1, 0, 0), (0, 1, 0), (0, 0, 1)
SIDES = (("r", 1), ("l", -1))

def basics(s, skin, top, pants, boot, lips=None, bootkw={}, **f):
    m = dict(skin=s.mat(skin, SKIN), top=s.mat(top, CLOTH), pants=s.mat(pants, CLOTH), boot=s.mat(boot, LEATHER), sole=s.mat((.10, .08, .07), LEATHER))
    s.legs(m["pants"]); s.boots(m["boot"], m["sole"], **bootkw); s.face(m["skin"], lips=lips, **f); s.hand("r", m["skin"]); s.hand("l", m["skin"]); return m
def belt(s, m, buckle, y=.06, r=.150, sq=(.86, 1.0)):
    c = s.joints["hips"] + V(0, y, 0); s.lathe(c, [(-.026, r), (.026, r - .004)], m, "hips", squash=sq, thick=.011)
    if buckle is not None: s.slab(c + V(r * sq[0] + .006, 0, 0), V(.010, .030, .034), buckle, "hips", bevel=.008)
def grip(s, q="r"): d = s.joints["hand_" + q] - s.joints["fore_" + q]; return s.joints["hand_" + q] + d / np.linalg.norm(d) * .085 * s.k
def sleeve(s, q, m, to=.8, r0=.09, r1=.075, cuff=None):
    """A sleeve down to `to` of the upper arm (0-1) or into the forearm (1-2)."""
    a, e, w = (s.joints[n + "_" + q] for n in ("arm", "fore", "hand")); z = 1 if q == "r" else -1
    s.limb(a, a + (e - a) * min(1, to), r0, r1, m, "arm_" + q, .04); end, B = a + (e - a) * to, "arm_" + q
    if to > 1: end, B = e + (w - e) * (to - 1), "fore_" + q; s.limb(e, end, r1, r1 * .92, m, B, .04)
    if cuff is not None: s.ring(end, r1 * .96, .016, cuff, B, .02, R=rot(X, -40 * z))
def skirt(s, base, prof, m, front=True, back=True, **k):
    """A hanging cloth in two halves, so the thighs push the front and the wind lifts the back."""
    s.lathe(base, prof, m, "hips", bone2=["skirt_f" if front and not back else ("skirt_b" if back and not front else "skirt_f")], **k)
def apron(s, base, prof, m, wide=1.25, thick=.012, **k): s.lathe(base, prof, m, "hips", thick=thick, R=rot(Y, 180), open_front=np.pi - wide, bone2=["skirt_f"], **k)
def moustache(s, c, m, size=1.0, curl=1.0):
    for z in (1, -1):
        P = [c + V(.122, -.046, .006 * z), c + V(.112, -.056, .045 * z * size), c + V(.088, -.044, .088 * z * size), c + V(.086, -.018 + .012 * curl, .112 * z * size)]
        for i, (a, b) in enumerate(((.017, .021), (.021, .013), (.013, .004))): s.limb(P[i], P[i + 1], a * size, b * size, m, "head", .012)
def pizza(s, c, r, bone, R=None):
    """A margherita, lying flat at c."""
    M = np.eye(3) if R is None else R; dough, sauce, cheese, leaf = s.mat((.86, .60, .30), CLOTH, rough=.8), s.mat(TOMATO, LEATHER, rough=.35, glow=.25), s.mat((.98, .94, .82), LEATHER, rough=.35), s.mat(BASIL, CLOTH)
    s.lathe(c, [(-.012, r), (.010, r)], dough, bone, R=M); s.ring(c + M @ V(0, .010, 0), r * .93, .020, dough, bone, R=M, k=.02); s.lathe(c, [(.004, r * .84), (.018, r * .82)], sauce, bone, R=M)
    for i in range(6): t = i * 1.047 + .4; q = r * (.30 if i % 3 == 0 else .58); s.ball(c + M @ V(np.cos(t) * q, .018, np.sin(t) * q), V(r * .19, .010, r * .16), cheese, bone, .004, R=M)
    for i in range(3): t = i * 2.09 + .9; s.ball(c + M @ V(np.cos(t) * r * .36, .028, np.sin(t) * r * .36), V(r * .17, .008, r * .09), leaf, bone, .003, R=M @ rot(Y, 40 * i))

def gennaro():
    s = Sculpt(height=1.96, shoulder=.300, hip=.140, arm=1.50, leg=1.40, spread=38, head=1.08); J = s.joints; H = J["hips"]
    m = basics(s, (.82, .57, .42), CREAM, (.30, .31, .35), (.50, .16, .10), lips=(.62, .32, .27), iris=(.30, .19, .09), nose=1.55, jaw=1.22, brow=1.5, old=1, smile=.8)
    red, grn, hr, br, brk, em, iron, wd, fl = s.mat(TOMATO, CLOTH), s.mat(BASIL, CLOTH), s.mat((.06, .045, .04), HAIR), s.mat((.62, .30, .18), STONE), s.mat((.78, .50, .34), STONE), s.mat((1.0, .42, .08), GLOW, glow=5.0), s.mat(IRON, METAL), s.mat((.52, .34, .18), WOOD), s.mat((.97, .96, .93), CLOTH)
    s.torso(m["top"], chest=(.180, .200, .250), waist=(.180, .160, .220), hips=(.175, .130, .215), belly=1.45); s.arms(m["skin"]); c = J["head"] + V(.012, .115, 0) * 1.04
    for q, z in SIDES: sleeve(s, q, m["top"], .95, .118, .100, m["top"]); e, w = J["fore_" + q], J["hand_" + q]; s.limb(e + (w - e) * .6, w, .062, .056, fl, "fore_" + q, .02)
    # the apron over the belly, tied behind
    s.ball(J["spine"] + V(.105, -.010, 0), V(.196, .230, .222), red, "spine", .05); s.ball(J["chest"] + V(.100, -.01, 0), V(.128, .130, .125), red, "chest", .05); apron(s, H + V(0, -.42, 0), [(0, .305), (.20, .282), (.42, .252)], red, wide=1.35, folds=7, amp=.020, squash=(1.0, 1.04)); belt(s, red, None, y=.02, r=.243, sq=(.95, 1.0))
    s.slab(H + V(.275, -.14, .02), V(.012, .070, .090), fl, "skirt_f", bevel=.010)
    for z in (1, -1): s.limb(J["arm_r"] * V(1, 1, z) + V(.03, .09, -.10 * z), J["chest"] + V(.150, .08, .100 * z), .018, .018, red, "chest")
    for i in range(4): s.ball(J["chest"] + V(.182 - .010 * abs(i - 1), .145 - i * .04, .125), .011, br, "chest", .002)
    s.lathe(J["neck"] + V(.01, -.07, 0), [(0, .150), (.05, .125), (.09, .112)], grn, "chest", thick=.018, folds=5, amp=.012); s.ball(J["neck"] + V(.150, -.075, 0), V(.030, .028, .034), grn, "chest", .01); [s.limb(J["neck"] + V(.155, -.08, .01 * z), J["neck"] + V(.175, -.19, .045 * z), .022, .010, grn, "chest", .01) for z in (1, -1)]
    # head: toque, brows, a moustache with its own opinions
    s.ball(c + V(-.040, .020, 0), V(.108, .090, .108), hr, "head", .03); [s.limb(c + V(.02, .03, .100 * z), c + V(.040, -.055, .098 * z), .024, .012, hr, "head", .02) for z in (1, -1)]; [s.limb(c + V(.116, .040, .012 * z), c + V(.086, .046, .072 * z), .017, .009, hr, "head", .006) for z in (1, -1)]
    moustache(s, c, hr, 1.42, 1.6); T = c + V(-.018, .075, 0); R = rot(Z, 6); s.lathe(T, [(-.01, .124), (.10, .128)], fl, "head", R=R); s.ball(T + R @ V(0, .175, 0), V(.185, .110, .180), fl, "head", .03); [s.ball(T + R @ V(.12 * np.cos(a), .185, .12 * np.sin(a)), V(.075, .085, .075), fl, "head", .035) for a in np.linspace(0, 6.28, 8)[:-1]]
    # the oven on his back: brick dome, iron chimney, fire looking out behind and through both sides
    b = J["chest"] + V(-.40, -.05, 0); s.slab(b + V(.0, -.20, 0), V(.24, .045, .32), iron, "chest", bevel=.02); s.lathe(b + V(0, -.16, 0), [(0, .300), (.12, .300), (.24, .262), (.34, .190), (.40, .100), (.42, .02)], brk, "chest", squash=(.86, 1.06))
    [s.ring(b + V(0, y, 0), r, .013, br, "chest", squash=(.86, 1.06)) for y, r in ((-.09, .300), (-.02, .300), (.05, .279), (.12, .232), (.185, .172))]
    for d, R, off in ((V(-1, 0, 0), np.eye(3), .250), (V(0, 0, 1), rot(Y, 90), .300), (V(0, 0, -1), rot(Y, 90), .300)): p = b + d * off + V(0, -.055, 0); s.slab(p, V(.040, .105, .125), br, "chest", R=R, bevel=.045); s.slab(p + d * .014, V(.038, .080, .096), em, "chest", R=R, bevel=.040); [s.limb(p + d * .050 + R @ V(0, -.070, z0), p + d * .050 + R @ V(0, -.048, z0 + .05), .015, .015, wd, "chest") for z0 in (-.07, .02)]
    s.limb(b + V(-.04, .24, .08), b + V(-.06, .52, .08), .056, .050, iron, "chest"); s.lathe(b + V(-.06, .50, .08), [(0, .085), (.05, .050), (.10, .012)], iron, "chest", thick=.012); s.ball(b + V(-.06, .515, .08), V(.044, .016, .044), em, "chest", .002)
    for q, z in SIDES: s.limb(J["arm_" + q] + V(.07, .09, -.05 * z), b + V(.10, .10, .17 * z), .026, .026, m["boot"], "chest"); s.limb(J["arm_" + q] + V(.07, .09, -.05 * z), J["spine"] + V(.02, .02, .215 * z), .022, .022, m["boot"], "chest")
    # the long peel, with somebody's dinner on it
    g = grip(s); u = V(.95, .30, 0); u /= np.linalg.norm(u); R = rot(Z, 17.5); s.limb(g - u * .55, g + u * .62, .024, .026, wd, "prop"); s.slab(g + u * .86, V(.27, .014, .235), wd, "prop", R=R, bevel=.012); s.slab(g + u * 1.10, V(.05, .012, .20), iron, "prop", R=R, bevel=.010); pizza(s, g + u * .87 + R @ V(0, .026, 0), .215, "prop", R); s.ring(g - u * .56, .034, .010, br, "prop", R=rot(X, 90)); return s

def concetta():
    s = Sculpt(height=1.60, shoulder=.225, hip=.115, arm=1.20, leg=1.12, spread=44, head=1.24); J = s.joints; H = J["hips"]
    m = basics(s, (.84, .63, .51), (.23, .13, .22), (.55, .43, .38), (.42, .15, .20), bootkw=dict(top=.10, big=1.05), lips=(.66, .30, .30), iris=(.28, .20, .12), jaw=1.08, nose=1.35, brow=.9, old=1, brows=(.80, .78, .76), smile=-.3, arch=.2)
    ap, sh, hr, gd, wd, rind, wax, rope, prl = s.mat(CREAM, CLOTH), s.mat((.62, .12, .20), CLOTH), s.mat((.80, .79, .78), HAIR), s.mat(GOLD, METAL), s.mat((.74, .54, .32), WOOD), s.mat((.95, .72, .24), LEATHER, rough=.42), s.mat((.70, .10, .08), LEATHER, rough=.4), s.mat((.62, .48, .28), CLOTH), s.mat((.95, .92, .86), GLASS, glow=.15)
    s.torso(m["top"], chest=(.155, .175, .205), waist=(.150, .130, .185), hips=(.155, .120, .195), belly=1.12); s.arms(m["skin"]); c = J["head"] + V(.012, .115, 0) * 1.05; k = 1.05
    for q, z in SIDES: sleeve(s, q, m["top"], 1.15, .092, .074, m["top"])
    s.lathe(V(0, .24, 0), [(0, .300), (.20, .275), (.42, .235), (.60, .190), (.66, .165)], m["top"], "hips", folds=10, amp=.030, squash=(.98, 1.05), bone2=["skirt_f"])
    apron(s, V(.012, .28, 0), [(0, .306), (.20, .284), (.40, .242), (.56, .205)], ap, wide=1.10, folds=6, amp=.020, squash=(.98, 1.05)); s.ball(J["spine"] + V(.055, .02, 0), V(.142, .165, .158), ap, "spine", .05); s.ball(J["chest"] + V(.052, .00, 0), V(.128, .120, .128), ap, "chest", .05); belt(s, ap, None, y=.05, r=.205, sq=(.93, 1.0)); s.flower = (ap, wax)
    # shawl with a fringe
    n = J["neck"]; prof = [(0, .300), (.08, .280), (.18, .205), (.25, .115)]; s.lathe(n + V(-.02, -.24, 0), prof, sh, "chest", thick=.014, folds=8, amp=.022, squash=(.92, 1.10), open_front=.32)
    for i in range(30): t = .36 + (2 * np.pi - .72) * i / 29; p = n + V(-.02 + np.cos(t) * .300 * .92, -.235, np.sin(t) * .300 * 1.10); s.limb(p, p + V(np.cos(t) * .012, -.055, np.sin(t) * .012), .010, .006, sh, "chest", .004)
    s.ball(n + V(.128, -.115, 0), V(.016, .030, .026), gd, "chest"); s.ball(n + V(.140, -.115, 0), V(.010, .017, .014), wax, "chest")
    # hair in a bun, round glasses, earrings
    s.ball(c + V(-.034, .046, 0), V(.128, .122, .120), hr, "head", .03); s.ball(c + V(.045, .115, 0), V(.082, .038, .092), hr, "head", .03); s.ball(c + V(-.095, .175, 0), V(.092, .082, .092), hr, "hair", .012); s.ring(c + V(-.080, .128, 0), .066, .014, sh, "hair", R=rot(Z, 28)); [s.limb(c + V(-.17, .16, z * .03), c + V(-.02, .20, -z * .08), .006, .006, gd, "hair") for z in (1, -1)]
    for z in (1, -1): s.limb(c + V(.058, .085, .085 * z), c + V(.030, -.020, .112 * z), .022, .010, hr, "head", .02); s.ring(c + V(.128, .002, .042 * z), .034, .0052, gd, "head", R=rot(Z, 90)); s.limb(c + V(.124, .006, .074 * z), c + V(.0, .010, .118 * z), .0038, .0038, gd, "head"); s.ball(c + V(-.006, -.070, .116 * z), .014, gd, "head")
    s.limb(c + V(.132, .006, .010), c + V(.132, .006, -.010), .0042, .0042, gd, "head"); [s.ball(n + V(.02 + .092 * np.cos(t), -.030 - .020 * np.cos(t), .092 * np.sin(t)), .0125, prl, "chest", .002) for t in np.linspace(-2.2, 2.2, 15)]
    # the good cheese, roped to her back
    b = J["chest"] + V(-.32, -.06, 0); R = rot(Z, 84); s.lathe(b, [(-.095, .325), (-.075, .350), (.075, .350), (.095, .325)], rind, "chest", R=R); s.lathe(b, [(-.103, .120), (-.090, .125)], wax, "chest", R=R); s.lathe(b, [(.090, .125), (.103, .120)], wax, "chest", R=R); [s.ring(b + R @ V(y, 0, 0) * 0 + R @ V(0, y, 0), .353, .010, rope, "chest", R=R) for y in (-.035, .035)]
    for t in np.linspace(0, 2 * np.pi, 8, endpoint=False): u = R @ V(np.cos(t), 0, np.sin(t)); s.limb(b + u * .15 + R @ V(0, .098, 0), b + u * .32 + R @ V(0, .098, 0), .006, .010, rind, "chest", .004, cut=True)
    for q, z in SIDES: s.limb(J["arm_" + q] + V(.10, .05, -.05 * z), b + V(.08, .16, .16 * z), .014, .014, rope, "chest"); s.limb(J["arm_" + q] + V(.10, .05, -.05 * z), J["spine"] + V(.0, -.02, .185 * z), .014, .014, rope, "chest")
    g = grip(s); u = V(.96, .27, 0); u /= np.linalg.norm(u); s.limb(g - u * .16, g + u * .14, .026, .030, wax, "prop"); s.limb(g + u * .15, g + u * .80, .088, .088, wd, "prop", 0); [s.ring(g + u * x, .089, .008, gd, "prop", R=rot(Z, 105.7)) for x in (.20, .75)]; s.limb(g + u * .80, g + u * 1.00, .030, .026, wax, "prop"); s.ball(g + u * 1.02, .036, wax, "prop"); return s

def nunzia():
    s = Sculpt(height=1.76, shoulder=.188, hip=.098, arm=.90, leg=.95, spread=42, head=1.06); J = s.joints; H = J["hips"]
    m = basics(s, (.74, .50, .37), (.06, .52, .50), (.13, .14, .20), (.93, .90, .84), lips=(.62, .24, .24), iris=(.36, .24, .10), jaw=.94, nose=1.02, brows=(.10, .055, .04), smile=1.0, arch=.7, bootkw=dict(top=.13, big=1.12))
    og, wh, box, lid, hr, st, blk, lens, tail = s.mat((.98, .38, .10), CLOTH), s.mat(CREAM, CLOTH), s.mat(TOMATO, LEATHER, rough=.5), s.mat((.96, .92, .82), LEATHER, rough=.5), s.mat((.10, .05, .035), HAIR), s.mat(STEEL, METAL, rough=.22), s.mat((.09, .09, .10), LEATHER), s.mat((.98, .62, .16), GLASS, glow=.7), s.mat((1.0, .22, .10), GLOW, glow=2.6); shell = s.mat((.08, .66, .62), LEATHER, rough=.22)
    s.torso(m["top"], chest=(.122, .160, .165), waist=(.108, .115, .130), hips=(.108, .100, .138)); s.arms(m["top"], r=(.074, .062, .060, .050)); c = J["head"] + V(.012, .112, 0) * 1.03
    s.lathe(H + V(0, .02, 0), [(0, .150), (.05, .156), (.10, .148)], m["top"], "spine", thick=.016, folds=9, amp=.006, squash=(.90, 1.05)); s.slab(J["chest"] + V(.112, -.03, 0), V(.022, .17, .007), wh, "chest", bevel=.005); s.lathe(J["neck"] + V(0, -.055, 0), [(0, .108), (.075, .112)], m["top"], "chest", thick=.018, open_front=.45)
    s.ring(J["chest"] + V(.0, -.015, 0), .150, .020, og, "chest", squash=(.86, 1.12)); s.ring(J["chest"] + V(.0, -.052, 0), .146, .009, wh, "chest", squash=(.86, 1.12))
    for q, z in SIDES:
        a, e, w = J["arm_" + q], J["fore_" + q], J["hand_" + q]; R = rot(X, -42 * z); s.ring(a + (e - a) * .55, .070, .012, og, "arm_" + q, R=R); s.ring(a + (e - a) * .68, .068, .007, wh, "arm_" + q, R=R); s.ring(e + (w - e) * .93, .050, .015, m["top"], "fore_" + q, .01, R=R); s.ball(w + (w - e) * .20, V(.036, .040, .034), blk, "hand_" + q, .02)
        n, f = J["shin_" + q], J["foot_" + q]; s.ball(n + V(.052, .0, 0), V(.034, .070, .058), blk, "shin_" + q, .02); s.limb(J["leg_" + q] + V(-.01, -.04, .085 * z), n + V(-.005, .06, .055 * z), .010, .010, og, "leg_" + q); s.slab(f + V(.10, -.045, .040 * z), V(.05, .012, .014), og, "foot_" + q, bevel=.006)
    # helmet with goggles pushed up, curls escaping at the back
    s.ball(c + V(-.022, .042, 0), V(.158, .150, .146), shell, "head", .02); s.ball(c + V(.110, -.030, 0), V(.120, .110, .108), shell, "head", .02, cut=True); s.ball(c + V(.03, -.15, 0), V(.20, .10, .20), shell, "head", .02, cut=True); [s.limb(c + V(-.022 + .160 * np.cos(q), .042 + .152 * np.sin(q), 0), c + V(-.022 + .160 * np.cos(q + .21), .042 + .152 * np.sin(q + .21), 0), .013, .013, wh, "head", .004) for q in np.arange(.42, 3.5, .20)]; s.slab(c + V(.118, .112, 0), V(.055, .010, .100), blk, "head", R=rot(Z, -22), bevel=.009)
    s.ring(c + V(-.018, .100, 0), .140, .016, blk, "head", R=rot(Z, 12), squash=(1.05, 1.0)); [s.ball(c + V(.128, .142, .048 * z), V(.026, .036, .044), blk, "head", .01) or s.ball(c + V(.144, .146, .048 * z), V(.018, .027, .034), lens, "head", .002) for z in (1, -1)]
    r = np.random.default_rng(4)
    for i in range(20): t = np.pi + (r.random() - .5) * 2.5; y = -.05 - r.random() * .20; q = c + V(-.01 + np.cos(t) * .125, y, np.sin(t) * .125); s.ball(q, V(.042, .040, .042) * (1 - .2 * r.random()), hr, "hair" if y < -.10 else "head", .012)
    [s.ball(c + V(.050, -.045 - .030 * i, z * (.094 + .006 * i)), .023, hr, "head", .010) for i in range(3) for z in (1, -1)]
    # the box: dinner for somebody, still hot
    b = J["chest"] + V(-.33, .03, 0); s.slab(b, V(.180, .205, .215), box, "chest", bevel=.030); s.slab(b + V(0, .205, 0), V(.192, .030, .227), lid, "chest", bevel=.020); s.slab(b + V(-.180, .02, 0), V(.008, .110, .130), lid, "chest", bevel=.006); [s.slab(b + V(-.186, -.135, z * .13), V(.010, .020, .045), tail, "chest", bevel=.006) for z in (1, -1)]
    s.ball(b + V(-.188, .035, 0), V(.008, .070, .080), og, "chest", .002); [s.ball(b + V(-.194, .035 + y, z), V(.008, .016, .017), box, "chest", .002) for y, z in ((.02, .03), (-.02, -.02), (.03, -.035), (-.035, .03))]; [s.slab(b + V(0, .0, z * .218), V(.13, .018, .006), wh, "chest", bevel=.004) for z in (1, -1)]
    for q, z in SIDES: s.limb(J["arm_" + q] + V(.055, .045, -.055 * z), b + V(.16, .10, .10 * z), .018, .018, blk, "chest"); s.limb(J["arm_" + q] + V(.055, .045, -.055 * z), J["spine"] + V(.03, .0, .125 * z), .016, .016, blk, "chest")
    for q, z in SIDES:
        g = grip(s, q); B = "prop" if q == "r" else "hand_l"; s.limb(g + V(-.10, 0, 0), g + V(.10, .01, 0), .020, .017, og, B); s.limb(g + V(.10, .01, 0), g + V(.26, .03, 0), .012, .012, st, B); C = g + V(.31, .035, 0); s.lathe(C, [(-.010, .155), (0, .168), (.010, .155)], st, B, R=rot(X, 90)); s.lathe(C, [(-.022, .034), (.022, .034)], og, B, R=rot(X, 90))
    return s

def ciuccio():
    s = Sculpt(); J = s.joints; J.update(hips=V(-.50, 1.02, 0), spine=V(-.18, 1.05, 0), chest=V(.20, 1.08, 0), neck=V(.44, 1.22, 0), head=V(.76, 1.62, 0), hair=V(.74, 1.80, 0), prop=V(.98, 1.50, 0), float=V(0, 1.1, 0))
    for q, z in SIDES: J.update({"arm_" + q: V(.28, .98, .16 * z), "fore_" + q: V(.32, .57, .17 * z), "hand_" + q: V(.27, .16, .17 * z), "leg_" + q: V(-.56, .97, .16 * z), "shin_" + q: V(-.48, .61, .19 * z), "foot_" + q: V(-.65, .29, .18 * z)})
    J.update(cape1=V(-.10, 1.34, 0), cape2=V(-.40, 1.30, 0), cape3=V(-.78, 1.12, 0), skirt_f=V(.2, .9, 0), skirt_b=V(-.68, 1.06, 0))
    fur, pale, dark, hoof, eye, pink, straw, red, wicker, lem, tom, leaf, wh, gd, tooth = s.mat((.43, .37, .33), HAIR), s.mat((.86, .80, .71), HAIR), s.mat((.13, .10, .09), HAIR), s.mat((.12, .10, .09), LEATHER), s.mat((.03, .02, .02), LEATHER, rough=.10), s.mat((.72, .46, .42), SKIN), s.mat((.93, .74, .34), CLOTH, rough=.8), s.mat(TOMATO, CLOTH), s.mat((.60, .40, .20), WOOD), s.mat(LEMON, LEATHER, rough=.45), s.mat((.86, .12, .06), LEATHER, rough=.25), s.mat(BASIL, CLOTH), s.mat(CREAM, CLOTH), s.mat(GOLD, METAL), s.mat((.93, .88, .74), STONE, rough=.4)
    s.limb(J["hips"], J["spine"], .245, .255, fur, "hips", .10); s.limb(J["spine"], J["chest"] + V(.10, .02, 0), .255, .235, fur, "chest", .10); s.ball(J["spine"] + V(0, -.12, 0), V(.33, .19, .20), pale, "spine", .06)
    s.limb(J["neck"] - V(.14, .10, 0), J["head"] - V(.10, .06, 0), .185, .118, fur, "neck", .08, bone2="head")
    for i in range(11): f = i / 10; p = J["neck"] * (1 - f) + (J["head"] - V(.09, .02, 0)) * f; s.ball(p + V(-.135 + .03 * f, .115, .012 * np.sin(i * 2.5)), V(.040, .070, .026), dark, "neck" if i < 8 else "head", .02, R=rot(Z, 35))
    for q, z in SIDES:
        a, e, w = J["arm_" + q], J["fore_" + q], J["hand_" + q]; s.limb(a + V(0, .05, -.01 * z), e, .118, .060, fur, "arm_" + q, .07); s.limb(e, w, .056, .042, fur, "fore_" + q, .04); s.ball(e, V(.060, .064, .056), fur, "fore_" + q, .03); s.limb(w, w + V(.05, -.08, 0), .050, .058, pale, "hand_" + q, .03); s.lathe(w + V(.065, -.155, 0), [(0, .074), (.085, .052)], hoof, "hand_" + q, squash=(1.15, .88))
        a, n, f = J["leg_" + q], J["shin_" + q], J["foot_" + q]; s.limb(a + V(.02, .05, -.01 * z), n, .165, .084, fur, "leg_" + q, .08); s.limb(n, f, .076, .050, fur, "shin_" + q, .05); s.limb(f, f + V(.06, -.19, 0), .048, .052, pale, "foot_" + q, .03); s.lathe(f + V(.085, -.29, 0), [(0, .074), (.10, .052)], hoof, "foot_" + q, squash=(1.15, .88))
    # head: long face, pale nose, lids at half mast
    h = J["head"]; s.ball(h + V(-.01, .01, 0), V(.155, .130, .115), fur, "head", .05); s.limb(h + V(.06, -.02, 0), h + V(.24, -.115, 0), .096, .080, fur, "head", .05); s.ball(h + V(.285, -.135, 0), V(.098, .080, .086), pale, "head", .035); s.limb(h + V(.06, -.12, 0), h + V(.27, -.205, 0), .060, .044, pale, "prop", .03); s.limb(h + V(.285, -.192, .045), h + V(.285, -.192, -.045), .013, .013, tooth, "head", .004)
    [s.ball(h + V(.365, -.115, .038 * z), V(.018, .015, .013), hoof, "head", .006) for z in (1, -1)]
    for z in (1, -1):
        s.ball(h + V(.090, .036, .080 * z), V(.052, .050, .036), pale, "head", .02); s.ball(h + V(.104, .032, .096 * z), .029, eye, "head", .002); s.ball(h + V(.098, .056, .094 * z), V(.040, .021, .036), fur, "head", .004, rot(X, 10 * z)); s.ball(h + V(.120, .036, .118 * z), .006, tooth, "head", .001)
        o = h + V(-.045, .085, .070 * z); t = h + V(-.13, .44, .200 * z); s.limb(o, (o + t) / 2 + V(.02, 0, .03 * z), .038, .060, fur, "hair", .03, flat=(1, 1, 1)); s.limb((o + t) / 2 + V(.02, 0, .03 * z), t, .058, .012, fur, "hair", .03); s.limb(o + (t - o) * .22 + V(.040, 0, .026 * z), o + (t - o) * .80 + V(.034, 0, .022 * z), .034, .012, pink, "hair", .01); s.ball(t, V(.018, .035, .018), dark, "hair", .01)
    # straw hat between the ears, with a red band and a lemon
    R = rot(Z, -10); hc = h + V(-.015, .125, 0); s.lathe(hc, [(-.014, .246), (-.002, .254), (.010, .246), (.020, .120)], straw, "head", R=R, squash=(1.12, .62)); s.lathe(hc, [(0, .100), (.09, .092), (.125, .062), (.135, .02)], straw, "head", R=R, squash=(1.05, .80)); s.lathe(hc, [(.010, .106), (.042, .102)], red, "head", R=R, thick=.007, squash=(1.05, .80)); s.ball(hc + V(.105, .050, .040), V(.040, .032, .032), lem, "head"); s.ball(hc + V(.085, .070, .075), V(.040, .010, .020), leaf, "head")
    # blanket, collar with pompoms and a bell, two baskets of the best
    for i in range(7): x = -.36 + i * .065; s.ring(V(x, 1.055, 0), .262, .036, (red, wh, leaf, wh, red, wh, leaf)[i], "spine", R=rot(Z, 90), k=.012, squash=(1.0, 1.0))
    s.ring(J["neck"] + V(.02, .02, 0), .190, .032, red, "neck", R=rot(Z, 48)); [s.ball(J["neck"] + rot(Z, 48) @ V(np.cos(a) * .215, -.02, np.sin(a) * .215) + V(.02, .02, 0), .040, (lem, leaf, wh)[i % 3], "neck", .004) for i, a in enumerate(np.linspace(0, 6.28, 10)[:-1])]; s.lathe(J["neck"] + V(.24, -.20, 0), [(-.045, .060), (0, .048), (.045, .028), (.055, .010)], gd, "neck")
    r = np.random.default_rng(6)
    for z, fruit in ((1, lem), (-1, tom)):
        B = V(-.16, .985, .385 * z); s.lathe(B, [(-.17, .125), (0, .165), (.13, .175)], wicker, "spine", squash=(1.25, .80)); [s.ring(B + V(0, y, 0), q, .012, wicker, "spine", squash=(1.25, .80)) for y, q in ((-.15, .132), (-.08, .150), (0, .167), (.07, .173), (.13, .178))]; s.limb(B + V(0, .13, -.10 * z), V(-.16, 1.335, 0), .022, .022, hoof, "spine")
        [s.ball(B + V(x, .155 + .035 * r.random(), zz), V(.060, .048, .048) if fruit == lem else V(.054, .047, .054), fruit, "spine", .002, R=rot(Y, 60 * r.random())) for x in (-.13, -.04, .05, .14) for zz in (-.055, .055)]; [s.ball(B + V(x, .205, zz), V(.050, .008, .022), leaf, "spine", .002, R=rot(Y, a) @ rot(Z, 15)) for x, zz, a in ((-.08, .02, 30), (.09, -.02, 110), (.01, .05, 70))]
    s.limb(J["skirt_b"] + V(-.04, .04, 0), J["skirt_b"] + V(-.16, -.30, 0), .034, .020, fur, "skirt_b", .03); [s.ball(J["skirt_b"] + V(-.165 - .01 * i, -.33 - i * .05, .01 * (-1) ** i), V(.034, .055, .032), dark, "skirt_b", .02) for i in range(3)]; return s

def fiammetta():
    s = Sculpt(height=1.90, shoulder=.186, hip=.105, arm=.94, spread=44, head=1.06); J = s.joints; n = J["neck"]
    sk, gn, gn2, hr, gd, gl, wh, ros, blk = s.mat((.88, .69, .59), SKIN), s.mat((.50, .045, .11), CLOTH, rough=.55), s.mat((.80, .10, .17), CLOTH, rough=.45), s.mat((.075, .04, .035), HAIR), s.mat(GOLD, METAL), s.mat((1.0, .88, .66), GLASS, glow=1.1), s.mat((.95, .91, .85), CLOTH, rough=.5), s.mat((.95, .22, .26), CLOTH), s.mat((.05, .03, .04), CLOTH)
    s.face(sk, lips=(.76, .06, .10), iris=(.20, .34, .16), jaw=1.0, nose=1.08, brow=1.05, eye=1.10, brows=(.075, .04, .035), lash=True, smile=.3, arch=1.6); s.hand("r", wh, False); s.hand("l", wh, False); s.torso(gn, chest=(.140, .165, .180), waist=(.100, .115, .120), hips=(.125, .110, .150)); s.arms(sk); c = J["head"] + V(.012, .112, 0) * 1.03
    s.ball(J["chest"] + V(.048, .11, 0), V(.110, .085, .142), sk, "chest", .04); [s.ball(J["chest"] + V(.082, .015, .062 * z), V(.078, .080, .078), gn, "chest", .03) for z in (1, -1)]
    # a gown that needs its own dressing room
    s.lathe(V(0, .015, 0), [(0, .540), (.08, .500), (.30, .395), (.60, .270), (.86, .170), (1.00, .125)], gn, "hips", folds=13, amp=.055, squash=(1.0, 1.0), bone2=["skirt_f"]); s.lathe(V(-.02, .10, 0), [(0, .555), (.10, .500), (.36, .385), (.66, .255), (.90, .160)], gn2, "hips", thick=.010, folds=9, amp=.060, open_front=.60, seed=2, bone2=["skirt_b"])
    [s.lathe(V(0, y, 0), [(0, r), (.034, r - .014)], gd, "skirt_f", thick=.010, folds=13, amp=0) for y, r in ((.02, .560),)]; s.lathe(V(-.02, .10, 0), [(0, .568), (.030, .553)], gd, "skirt_b", thick=.009, folds=9, amp=.060, open_front=.60, seed=2); [s.ball(V(.42 - .28 * (y - .2), y, 0) + V(.02, 0, 0), V(.030, .038, .044), ros, "skirt_f", .004) for y in (.30, .46, .62)]
    s.lathe(J["hips"] + V(0, .06, 0), [(-.030, .142), (.030, .130)], gd, "hips", thick=.012, squash=(.88, 1.0)); s.ball(J["hips"] + V(.128, .06, 0), V(.018, .034, .030), gl, "hips")
    # feather boa and pearls
    for i in range(26): t = .55 + (2 * np.pi - 1.10) * i / 25; s.ball(n + V(-.02 + np.cos(t) * .175, -.075 - .055 * np.cos(t) + .012 * np.sin(i * 2.3), np.sin(t) * .225), V(.060, .055, .060), gn2 if i % 2 else ros, "chest", .012)
    for z in (1, -1): [s.ball(n + V(.128 + .008 * i, -.13 - i * .060, z * (.118 - .006 * i)), V(.046, .046, .046), ros if i % 2 else gn2, "chest", .012) for i in range(6)]
    [s.ball(n + V(.006 + .076 * np.cos(t), -.016 - .024 * np.cos(t), .076 * np.sin(t)), .0125, gl, "chest", .002) for t in np.linspace(-2.3, 2.3, 15)]; s.ball(n + V(.108, -.085, 0), V(.012, .026, .018), gl, "chest")
    for q, z in SIDES: a, e, w = J["arm_" + q], J["fore_" + q], J["hand_" + q]; s.limb(a + (e - a) * .55, e, .058, .052, wh, "arm_" + q, .02); s.limb(e, w, .052, .040, wh, "fore_" + q, .02); s.ring(a + (e - a) * .55, .058, .008, gd, "arm_" + q, R=rot(X, -44 * z)); s.ring(e + (w - e) * .88, .044, .010, gd, "fore_" + q, R=rot(X, -44 * z)); s.ball(a + V(0, .010, .02 * z), V(.095, .085, .090), gn2, "arm_" + q, .03)
    # hair piled up like a wedding cake, tiara, roses
    s.ball(c + V(-.030, .045, 0), V(.122, .118, .112), hr, "head", .03); s.ball(c + V(-.050, .175, 0), V(.130, .105, .128), hr, "hair", .035); s.ball(c + V(-.070, .285, 0), V(.092, .080, .092), hr, "hair", .03); [s.ball(c + V(-.04 + .115 * np.cos(a), .135, .115 * np.sin(a)), V(.042, .036, .042), hr, "head", .012) for a in np.linspace(0, 6.28, 10)[:-1]]
    for z in (1, -1): [s.ball(c + V(.022 - .012 * i, -.02 - i * .046, z * (.104 + .004 * i)), .023 - .002 * i, hr, "head", .010) for i in range(5)]; s.limb(c + V(-.006, -.052, .106 * z), c + V(-.006, -.115, .108 * z), .007, .013, gl, "head")
    s.ring(c + V(-.02, .110, 0), .124, .010, gd, "head", R=rot(Z, -12)); [s.limb(c + V(.098 - .10 * abs(t) ** 2, .128 - .02 * abs(t), .112 * np.sin(t)), c + V(.104 - .10 * abs(t) ** 2, .225 - .06 * abs(t), .118 * np.sin(t)), .012, .003, gd, "head", .004) or s.ball(c + V(.108 - .10 * abs(t) ** 2, .165 - .03 * abs(t), .114 * np.sin(t)), .013, gl, "head", .002) for t in np.linspace(-1.1, 1.1, 7)]; [s.ball(c + V(-.02 + .13 * np.cos(a), .235 + .02 * np.sin(3 * a), .13 * np.sin(a)), V(.038, .034, .038), ros, "hair", .006) for a in (.9, 2.6, 4.0)]
    s.ball(c + V(.088, -.044, .048), .0055, blk, "head", .001)
    # drops from the chandelier she has not finished with
    for i in range(9):
        t = i * 2 * np.pi / 9 + .2; p = V(np.cos(t) * .74, 1.30 + .24 * np.sin(i * 2.3), np.sin(t) * .74); q = .10 + .03 * np.cos(i * 2); s.lathe(p, [(-q * 1.4, .004), (-q * .4, .046), (0, .038), (q * .7, .008)], gl, "float"); s.ring(p + V(0, q * .82, 0), .014, .005, gd, "float", R=rot(X, 90)); s.limb(p + V(0, q * .7, 0), p + V(0, q * .75, 0), .010, .010, gd, "float")
    g = grip(s)
    for i in range(11): a = np.radians(-62 + i * 14.4 + 45); d = V(np.cos(a), np.sin(a), 0); s.limb(g - V(.02, .03, 0), g + d * .15, .006, .008, gd, "prop", .002); s.limb(g + d * .13, g + d * .42, .012, .050, gn2 if i % 2 else gn, "prop", .006, flat=(1, 1, 5)); s.ball(g + d * .455, V(.030, .030, .013), gd if i % 2 else ros, "prop", .004)
    return s

def pasquale():
    s = Sculpt(height=1.98, shoulder=.192, hip=.095, arm=.94, leg=.90, spread=40, head=1.02); J = s.joints; H = J["hips"]; n = J["neck"]
    m = basics(s, (.80, .58, .45), (.075, .07, .11), (.12, .12, .16), (.08, .06, .06), lips=(.56, .29, .25), iris=(.22, .15, .08), nose=1.60, jaw=.94, brow=1.35, old=1, smile=-.5)
    wh, gd, pa, hr, red, sil, nib, blk, inkm = s.mat((.96, .95, .92), CLOTH), s.mat(GOLD, METAL), s.mat((.97, .94, .84), CLOTH, rough=.8), s.mat((.045, .04, .05), HAIR, rough=.35), s.mat((.72, .08, .09), CLOTH), s.mat((.66, .52, .22), CLOTH, rough=.45), s.mat((1.0, .80, .36), METAL, rough=.18, glow=.8), s.mat((.035, .035, .05), LEATHER, rough=.12), s.mat((.36, .44, 1.0), GLOW, glow=3.4)
    s.torso(m["top"], chest=(.120, .165, .165), waist=(.098, .12, .128), hips=(.108, .10, .135)); s.arms(m["top"], r=(.076, .066, .066, .062)); c = J["head"] + V(.012, .115, 0) * 1.02
    # the gown: wide, black, swishes on purpose
    s.lathe(V(-.02, .20, 0), [(0, .390), (.25, .315), (.55, .225), (.85, .165), (1.12, .150)], m["top"], "hips", thick=.012, folds=11, amp=.050, open_front=.42, squash=(1.0, 1.08), bone2=["skirt_b"]); s.lathe(n + V(-.01, -.30, 0), [(0, .250), (.12, .225), (.24, .150), (.31, .105)], m["top"], "chest", thick=.014, folds=9, amp=.020, squash=(.92, 1.12), open_front=.45)
    for z in (1, -1): s.limb(n + V(.085, -.03, .055 * z), J["spine"] + V(.128, .06, .082 * z), .022, .026, sil, "chest", .01, flat=(1.6, 1, 1)); s.limb(J["spine"] + V(.128, .06, .082 * z), H + V(.165, -.10, .110 * z), .026, .026, sil, "spine", .01, flat=(1.6, 1, 1))
    # white bands at the throat, gold cords on the shoulder
    s.ball(n + V(.088, -.045, 0), V(.034, .040, .052), wh, "chest", .02); [s.slab(n + V(.128 + .012 * i, -.13 - .048 * i, 0), V(.012, .050, .052 - .004 * i), wh, "chest", R=rot(Z, 8), bevel=.010) for i in range(3)]; s.ball(J["chest"] + V(.05, .06, 0), V(.082, .140, .086), wh, "chest", .03)
    for z in (1, -1): o = J["arm_r"] * V(1, 1, z) + V(.02, .070, -.02 * z); s.ball(o, V(.062, .022, .055), gd, "chest", .01); [s.limb(o + V(.03 + .012 * i, -.01, .010 * i * z), o + V(.095 + .010 * i, -.20 - .022 * i, .010 * i * z), .007, .010, gd, "chest", .004) for i in range(4)]
    for q, z in SIDES: e, w = J["fore_" + q], J["hand_" + q]; d = (w - e) / np.linalg.norm(w - e); u = np.cross(d, V(1, 0, 0)); u /= np.linalg.norm(u); R = np.stack([np.cross(-d, u), -d, u], 1); s.lathe(w + d * .00, [(0, .135), (.12, .090), (.26, .060)], m["top"], "fore_" + q, R=R, thick=.010, folds=6, amp=.018); s.ring(w - d * .02, .044, .014, wh, "fore_" + q, .01, R=R)
    # slicked hair, a pencil moustache, half-moon glasses down the nose
    s.ball(c + V(-.036, .040, 0), V(.112, .106, .100), hr, "head", .02); s.ball(c + V(.022, .108, 0), V(.082, .030, .078), hr, "head", .03); s.limb(c + V(.082, .092, 0), c + V(.02, .125, 0), .012, .020, hr, "head", .02); s.ball(c + V(-.128, -.052, 0), V(.036, .040, .052), hr, "hair", .03); moustache(s, c, hr, .72, .5)
    for z in (1, -1): s.limb(c + V(.040, .02, .092 * z), c + V(.040, -.058, .090 * z), .017, .008, hr, "head", .015); s.ring(c + V(.128, -.016, .034 * z), .025, .0050, gd, "head", R=rot(Z, 90)); s.limb(c + V(.122, -.012, .058 * z), c + V(-.005, .006, .098 * z), .0036, .0036, gd, "head"); s.limb(c + V(.112, .046, .014 * z), c + V(.082, .060, .064 * z), .010, .006, hr, "head", .004)
    s.limb(c + V(.133, -.012, .010), c + V(.133, -.012, -.010), .004, .004, gd, "head")
    for i in range(9): t = i * 2 * np.pi / 9; q = .62 + .09 * (i % 3); p = V(np.cos(t) * q, .98 + .17 * (i % 4), np.sin(t) * q); R = rot(Y, -np.degrees(t) + 25) @ rot(Z, 20 * np.sin(i * 2)) @ rot(X, 14 * np.cos(i * 3)); s.slab(p, V(.011, .125, .092), pa, "float", R=R, bevel=.003, bend=.030); [s.slab(p + R @ V(.012, y, -.008), V(.004, .006, .060 - .02 * (y < -.02)), m["top"], "float", R=R, bevel=.002) for y in (.075, .045, .015, -.015)]; s.ball(p + R @ V(.014, -.075, .045), V(.012, .022, .022), red, "float", .002, R=R)
    s.slab(H + V(-.02, -.10, .205), V(.125, .090, .032), s.mat((.40, .20, .10), LEATHER), "hips", bevel=.014); s.slab(H + V(-.02, -.10, .238), V(.022, .016, .006), gd, "hips", bevel=.004); s.ring(H + V(-.02, .002, .205), .034, .009, blk, "hips", R=rot(X, 90))
    # a fountain pen as tall as he is
    g = grip(s); s.limb(g + V(0, -.86, 0), g + V(0, .56, 0), .026, .032, blk, "prop"); s.ball(g + V(0, -.87, 0), V(.028, .040, .028), gd, "prop"); [s.ring(g + V(0, y, 0), .030, .009, gd, "prop") for y in (-.55, -.50, .14, .54)]; s.limb(g + V(.036, -.52, 0), g + V(.044, -.20, 0), .009, .012, gd, "prop"); s.lathe(g + V(0, .56, 0), [(0, .034), (.08, .040), (.12, .030)], blk, "prop")
    s.limb(g + V(0, .66, 0), g + V(0, .80, 0), .030, .056, nib, "prop", .01, flat=(1.8, 1, 1)); s.limb(g + V(0, .80, 0), g + V(0, 1.06, 0), .056, .005, nib, "prop", .01, flat=(1.8, 1, 1)); [s.ball(g + V(x, .80, 0), V(.012, .017, .013), inkm, "prop", .001) or s.limb(g + V(x, .82, 0), g + V(x * .3, 1.04, 0), .0045, .003, inkm, "prop", .001) for x in (.030, -.030)]; s.ball(g + V(0, 1.10, 0), V(.022, .032, .022), inkm, "prop", .004); return s

def carmela():
    s = Sculpt(height=1.80, shoulder=.186, hip=.102, arm=.92, leg=1.06, spread=40, head=1.04); J = s.joints; H = J["hips"]; J["float"] = V(.40, .15, .03)
    m = basics(s, (.76, .53, .39), (.97, .78, .10), (.08, .34, .22), (.10, .10, .12), lips=(.62, .28, .26), iris=(.30, .20, .10), nose=1.02, jaw=.98, brows=(.09, .05, .04), smile=.7, arch=.4, bootkw=dict(top=.05, big=1.10))
    wh, grn, hr, tape, leather, patch, gd, stud = s.mat((.95, .94, .90), CLOTH), m["pants"], s.mat((.085, .045, .03), HAIR), s.mat(TOMATO, CLOTH), s.mat((.94, .93, .90), LEATHER, rough=.38), s.mat((.05, .05, .07), LEATHER, rough=.38), s.mat(GOLD, METAL), s.mat((.98, .36, .12), LEATHER)
    s.torso(m["top"], chest=(.116, .160, .168), waist=(.098, .118, .126), hips=(.108, .10, .140)); s.arms(m["skin"]); c = J["head"] + V(.012, .112, 0) * 1.02
    for q, z in SIDES:
        sleeve(s, q, m["top"], .62, .088, .092, wh); a, k, f = J["leg_" + q], J["shin_" + q], J["foot_" + q]; s.limb(a + V(0, .02, 0), a + (k - a) * .52, .122, .126, grn, "leg_" + q, .05); s.ring(a + (k - a) * .52, .122, .010, wh, "leg_" + q, R=rot(X, 0)); s.limb(a + (k - a) * .58, k + V(.004, .0, 0), .088, .068, m["skin"], "leg_" + q, .03); s.ball(k + V(.030, .005, 0), V(.050, .058, .054), m["skin"], "shin_" + q, .03)
        s.limb(k + (f - k) * .20, f + V(0, .02, 0), .070, .052, wh, "shin_" + q, .03); [s.ring(k + (f - k) * t, .071 - .006 * i, .012, grn, "shin_" + q) for i, t in enumerate((.20, .27))]; s.ball(k + (f - k) * .55 + V(.045, 0, 0), V(.024, .095, .040), wh, "shin_" + q, .02); [s.limb(f + V(.075 + i * .026, .012 - i * .012, -.022), f + V(.075 + i * .026, .012 - i * .012, .022), .006, .006, stud, "foot_" + q) for i in range(3)]
        e, w = J["fore_" + q], J["hand_" + q]; s.ring(e + (w - e) * .90, .044, .017, tape if q == "l" else wh, "fore_" + q, .01, R=rot(X, -40 * z))
    s.ball(H + V(0, .0, 0), V(.128, .118, .162), grn, "hips", .05); s.ring(H + V(0, .085, 0), .130, .014, wh, "hips", squash=(.90, 1.06)); s.ring(J["neck"] + V(.006, -.030, 0), .070, .015, wh, "chest", R=rot(Z, -14)); a, e = J["arm_l"], J["fore_l"]; s.ring(a + (e - a) * .42, .094, .020, tape, "arm_l", R=rot(X, 40))
    [s.ring(J["chest"] + V(-.118, y, 0), .036, .013, wh, "chest", R=rot(Z, 90)) for y in (.050, -.028)]; s.ball(J["chest"] + V(.108, .07, -.062), V(.014, .030, .026), tape, "chest")
    # headband and a long braid
    s.ball(c + V(-.036, .036, 0), V(.112, .110, .104), hr, "head", .03); s.ball(c + V(.030, .108, 0), V(.072, .028, .076), hr, "head", .03); s.lathe(c + V(-.012, .086, 0), [(-.015, .114), (.015, .110)], tape, "head", thick=.010, R=rot(Z, -10), squash=(1.0, .95)); P = [c + V(-.13, .06, 0), c + V(-.24, .01, .01), c + V(-.30, -.12, .02), c + V(-.31, -.27, .03), c + V(-.28, -.41, .03)]
    for i in range(4): [s.ball(P[i] + (P[i + 1] - P[i]) * f + V(0, 0, .014 * (-1) ** j), V(.058, .050, .056) * (1 - .13 * i), hr, "hair", .016) for j, f in enumerate((0, .5))]
    s.ring(P[0] + V(-.03, -.01, 0), .040, .014, tape, "hair", R=rot(Z, 70)); s.ring(P[4] + V(0, .02, 0), .026, .011, tape, "hair"); s.limb(P[4], P[4] + V(.02, -.09, 0), .034, .008, hr, "hair", .01); [s.limb(c + V(.064, .062, .072 * z), c + V(.052, -.045, .094 * z), .015, .005, hr, "head", .015) for z in (1, -1)]
    # the ball, never far from her foot
    o = J["float"]; R0 = .150; s.ball(o, R0, leather, "float"); g = (1 + 5 ** .5) / 2
    for v in [(0, a, b * g) for a in (1, -1) for b in (1, -1)] + [(a, b * g, 0) for a in (1, -1) for b in (1, -1)] + [(b * g, 0, a) for a in (1, -1) for b in (1, -1)]: d = rot((1, 1, 0), 20) @ V(*v); d /= np.linalg.norm(d); u = np.cross(d, V(.3, .9, .2)); u /= np.linalg.norm(u); s.ball(o + d * (R0 - .004), V(.052, .009, .052), patch, "float", .002, R=np.stack([u, d, np.cross(u, d)], 1))
    return s

def gaetano():
    s = Sculpt(height=1.72, shoulder=.240, hip=.125, arm=1.25, leg=1.22, spread=42, head=1.14); J = s.joints; H = J["hips"]; n = J["neck"]
    m = basics(s, (.72, .47, .35), (.98, .72, .08), (.14, .20, .34), (.12, .26, .22), lips=(.58, .30, .26), iris=(.22, .42, .55), nose=1.65, jaw=1.12, brow=1.35, old=1, bootkw=dict(top=.36, big=1.12))
    sw, bd, cap, wd, iron, em, tube, blue, grn, rope, fish, gd, blk = s.mat((.92, .91, .87), CLOTH), s.mat((.91, .90, .87), HAIR), s.mat((.62, .10, .10), CLOTH), s.mat((.50, .32, .17), WOOD), s.mat(IRON, METAL), s.mat((1.0, .62, .18), GLOW, glow=6.0), s.mat((.84, .12, .10), LEATHER, rough=.5), s.mat((.10, .26, .66), LEATHER, rough=.5), s.mat((.10, .50, .24), LEATHER, rough=.5), s.mat((.70, .58, .38), CLOTH), s.mat((.62, .70, .78), METAL, rough=.28), s.mat(GOLD, METAL), s.mat(INK, LEATHER)
    s.torso(m["top"], chest=(.155, .180, .205), waist=(.150, .140, .180), hips=(.155, .120, .185), belly=1.22); s.arms(sw, r=(.070, .060, .058, .050)); c = J["head"] + V(.013, .115, 0) * 1.09; s.stripe = (sw, (.12, .22, .46))
    s.lathe(H + V(0, -.34, 0), [(0, .275), (.2, .245), (.42, .205)], m["top"], "hips", thick=.014, folds=6, amp=.024, open_front=.32, bone2=["skirt_b"]); s.ball(J["chest"] + V(.062, .075, 0), V(.110, .110, .088), sw, "chest", .03); belt(s, m["boot"], gd, y=.02, r=.226, sq=(.92, 1.0)); [s.ball(J["spine"] + V(.205 - .01 * i, .12 - i * .10, .04), .015, gd, "spine", .002) for i in range(2)]
    for q, z in SIDES: sleeve(s, q, m["top"], .60, .100, .090, m["top"]); e, w = J["fore_" + q], J["hand_" + q]; s.ring(e + (w - e) * .93, .054, .015, sw, "fore_" + q, .01, R=rot(X, -40 * z))
    s.lathe(n + V(0, -.05, 0), [(0, .145), (.06, .130), (.12, .122)], m["top"], "chest", thick=.018, open_front=.55)
    # white beard, wool cap that has been to sea
    for i in range(21): t = (i / 20 - .5) * 2.6; o = c + V(.060 + .044 * np.cos(t), -.080, .100 * np.sin(t)); L = .25 - .07 * abs(t) + .03 * np.sin(i * 2.2); s.limb(o, o + V(.040 * np.cos(t), -L * .55, .012 * np.sin(t * 2)), .034, .028, bd, "head", .018); s.limb(o + V(.040 * np.cos(t), -L * .55, .012 * np.sin(t * 2)), o + V(.020 * np.cos(t), -L, .01 * np.sin(i)), .026, .004, bd, "head", .014)
    moustache(s, c * 1.0 + V(.004, 0, 0), bd, 1.15, .1); [s.limb(c + V(.122, .042, .014 * z), c + V(.090, .046, .074 * z), .017, .009, bd, "head", .006) or s.limb(c + V(.03, .02, .108 * z), c + V(.045, -.09, .100 * z), .028, .024, bd, "head", .02) for z in (1, -1)]
    R = rot(Z, 12); hc = c + V(-.014, .064, 0); s.lathe(hc, [(-.012, .136), (.040, .138)], cap, "head", R=R, thick=.018); s.lathe(hc, [(.0, .130), (.10, .120), (.17, .082), (.20, .03)], cap, "head", R=R); s.ball(hc + R @ V(-.01, .215, 0), .046, sw, "hair", .01)
    # crate of rockets on his back, one of them lit
    b = J["chest"] + V(-.34, -.10, 0); [s.slab(b + V(0, y, 0), V(.155, .040, .240), wd, "chest", bevel=.008) for y in (-.15, -.06, .03)]; [s.slab(b + V(x, -.06, z), V(.018, .145, .020), wd, "chest", bevel=.006) for x in (-.155, .155) for z in (-.22, .22)]; s.slab(b + V(-.165, -.06, 0), V(.006, .070, .100), tube, "chest", bevel=.004)
    for i, (x, z, h, M) in enumerate(((-.07, -.15, .30, tube), (.05, -.08, .40, blue), (-.08, .0, .47, m["top"]), (.06, .07, .35, grn), (-.05, .15, .42, tube))): p = b + V(x, .05, z); q = p + V(-.05, h, z * .20); s.limb(p, q, .046, .046, M, "chest", 0); u = (q - p) / np.linalg.norm(q - p); [s.ring(p + u * h * f, .046, .010, sw, "chest", R=rot(Z, 7)) for f in (.55, .75)]; s.limb(q, q + u * .12, .060, .003, cap if M != tube else blue, "chest", 0)
    s.limb(b + V(-.06, .20, .22), b + V(-.10, .33, .27), .007, .006, rope, "chest"); s.ball(b + V(-.105, .345, .272), .026, em, "chest")
    for q, z in SIDES: s.limb(J["arm_" + q] + V(.10, .06, -.05 * z), b + V(.14, .06, .16 * z), .020, .020, m["boot"], "chest"); s.limb(J["arm_" + q] + V(.10, .06, -.05 * z), J["spine"] + V(.03, .0, .195 * z), .018, .018, m["boot"], "chest")
    # supper on the belt
    f = H + V(.03, -.13, .255); s.limb(f + V(0, .10, 0), f + V(0, -.10, 0), .024, .046, fish, "hips", .02, flat=(1, 1, 2.0)); s.limb(f + V(0, -.10, 0), f + V(.01, -.20, 0), .046, .020, fish, "hips", .02, flat=(1, 1, 2.0)); s.limb(f + V(0, .09, 0), f + V(0, .16, 0), .012, .040, fish, "hips", .01, flat=(1, 1, 4)); s.ball(f + V(.018, -.155, .016), .007, blk, "hips"); s.limb(f + V(0, .15, 0), H + V(.03, .03, .235), .006, .006, rope, "hips")
    # three launch tubes roped together, fuse at the back
    g = grip(s)
    for i, (y, z, M) in enumerate(((.105, 0, tube), (.015, .052, m["top"]), (.015, -.052, blue))): o = g + V(0, y, z); s.limb(o + V(-.20, 0, 0), o + V(.62, .02, 0), .052, .054, M, "prop", 0); s.limb(o + V(.56, .019, 0), o + V(.64, .02, 0), .062, .062, iron, "prop", 0); s.limb(o + V(.62, .02, 0), o + V(.74, .023, 0), .044, .004, (gd, cap, grn)[i], "prop", 0); [s.ring(o + V(x, .008, 0), .054, .008, sw, "prop", R=rot(Z, 90)) for x in (.18, .40)]
    [s.ring(g + V(x, .05, 0), .108, .013, rope, "prop", R=rot(Z, 90)) for x in (-.10, .02, .50)]; s.limb(g + V(-.01, .0, 0), g + V(-.03, -.08, 0), .026, .028, wd, "prop", .02); s.limb(g + V(-.20, .10, 0), g + V(-.30, .15, .02), .007, .006, rope, "prop"); s.ball(g + V(-.31, .158, .022), .024, em, "prop"); return s

def rosaria():
    s = Sculpt(height=1.78, shoulder=.180, hip=.100, arm=.92, leg=.94, spread=42, head=1.05); J = s.joints; H = J["hips"]; n = J["neck"]
    m = basics(s, (.70, .47, .35), (.95, .92, .86), (.16, .12, .12), (.20, .10, .07), lips=(.64, .22, .22), iris=(.32, .19, .08), nose=1.04, jaw=.98, eye=1.06, brows=(.12, .06, .045), lash=True, smile=.8, arch=.9)
    br, ap, hr, gd, st, em, wd, blk, coffee, cup, red = s.mat((.36, .17, .09), CLOTH), s.mat((.55, .30, .15), CLOTH), s.mat((.12, .055, .035), HAIR), s.mat(BRASS, METAL), s.mat((.78, .78, .80), METAL, rough=.20), s.mat((1.0, .52, .14), GLOW, glow=4.5), s.mat((.42, .26, .14), WOOD), s.mat(INK, LEATHER, rough=.3), s.mat((.20, .09, .04), LEATHER, rough=.15), s.mat((.96, .95, .92), LEATHER, rough=.18), s.mat(TOMATO, CLOTH)
    s.torso(m["top"], chest=(.115, .158, .160), waist=(.096, .116, .122), hips=(.112, .10, .140)); s.arms(m["top"], r=(.074, .062, .058, .046)); c = J["head"] + V(.012, .112, 0) * 1.03
    s.ball(J["spine"] + V(.002, .04, 0), V(.110, .150, .134), br, "spine", .04); s.ball(J["chest"] + V(.004, -.04, 0), V(.122, .120, .160), br, "chest", .04); s.ball(J["chest"] + V(.105, .070, 0), V(.060, .110, .048), m["top"], "chest", .02); [s.ball(J["spine"] + V(.112 - .003 * i, .19 - i * .058, 0), .010, gd, "spine", .002) for i in range(3)]
    s.lathe(H + V(0, -.40, 0), [(0, .215), (.20, .188), (.40, .150), (.47, .138)], m["pants"], "hips", thick=.012, folds=8, amp=.012, open_front=.0, bone2=["skirt_f"]); apron(s, H + V(0, -.50, 0), [(0, .285), (.25, .248), (.50, .180), (.56, .156)], ap, wide=1.30, folds=6, amp=.018); belt(s, ap, None, y=.06, r=.150, sq=(.90, 1.0)); s.slab(H + V(.215, -.16, .02), V(.010, .050, .075), br, "skirt_f", R=rot(Z, 9), bevel=.008); [s.limb(H + V(.225, -.13, .02 + z), H + V(.222, -.06, .02 + z * 1.3), .009, .013, st, "skirt_f") for z in (-.03, .02)]
    s.ball(H + V(-.150, .06, 0), V(.030, .040, .034), ap, "hips", .01); [s.ball(H + V(-.165, .075, .060 * z), V(.022, .038, .056), ap, "hips", .01, rot(X, 20 * z)) or s.limb(H + V(-.16, .05, .02 * z), H + V(-.20, -.20, .07 * z), .020, .030, ap, "skirt_b", .01, flat=(1.8, 1, 1)) for z in (1, -1)]
    for q, z in SIDES: e, w = J["fore_" + q], J["hand_" + q]; s.ring(e + (w - e) * .30, .062, .018, m["top"], "fore_" + q, .015, R=rot(X, -42 * z)); s.limb(e + (w - e) * .40, w, .042, .034, m["skin"], "fore_" + q, .02); s.ring(J["arm_" + q] + (e - J["arm_" + q]) * .50, .070, .009, br, "arm_" + q, R=rot(X, -42 * z))
    s.ball(n + V(.080, -.030, 0), V(.022, .020, .020), red, "chest", .005); [s.ball(n + V(.080, -.030, .044 * z), V(.018, .030, .036), red, "chest", .008, rot(X, 12 * z)) for z in (1, -1)]
    # hair up, held by a coffee spoon
    s.ball(c + V(-.034, .042, 0), V(.118, .112, .106), hr, "head", .03); s.limb(c + V(.075, .092, .045), c + V(-.02, .125, -.05), .036, .040, hr, "head", .03); s.ball(c + V(-.110, .150, 0), V(.082, .076, .082), hr, "hair", .016); [s.ball(c + V(-.110 + .055 * np.cos(a), .150 + .055 * np.sin(a), .045 * np.cos(2 * a)), V(.040, .040, .040), hr, "hair", .012) for a in np.linspace(0, 6.28, 7)[:-1]]; s.limb(c + V(-.20, .23, .09), c + V(-.02, .08, -.09), .0075, .0075, gd, "hair"); s.ball(c + V(-.215, .243, .100), V(.026, .032, .018), gd, "hair")
    for z in (1, -1): s.limb(c + V(.060, .070, .078 * z), c + V(.058, -.085, .092 * z), .019, .006, hr, "head", .02); s.ring(c + V(-.004, -.062, .100 * z), .015, .0042, gd, "head", R=rot(X, 90))
    # cups on the hip, tray under them
    for i in range(3): p = H + V(.02, -.10 + i * .052, -.200); s.lathe(p, [(-.026, .028), (.026, .046)], cup, "hips"); s.lathe(p, [(.018, .036), (.0275, .038)], coffee, "hips")
    s.lathe(H + V(.02, -.135, -.200), [(-.006, .078), (.006, .084)], st, "hips")
    # the pot: eight-sided, on its burner, on a pole
    g = grip(s); s.limb(g + V(0, -.84, 0), g + V(0, .64, 0), .019, .021, wd, "prop"); s.ball(g + V(0, -.85, 0), V(.026, .036, .026), gd, "prop"); [s.ring(g + V(0, y, 0), .024, .008, gd, "prop") for y in (-.18, .13, .60)]; P = g + V(0, .66, 0); s.lathe(P, [(0, .030), (.03, .095), (.05, .100)], blk, "prop"); s.lathe(P, [(.048, .085), (.075, .070)], em, "prop")
    def facet(base, prof, m2):
        ys, rs = np.array(prof).T; b0 = base
        def fn(p):
            q = p - b0; t = np.arctan2(q[:, 2], q[:, 0]); l = np.hypot(q[:, 0], q[:, 2]) * np.cos((t + np.pi / 8) % (np.pi / 4) - np.pi / 8); return np.maximum((l - np.interp(q[:, 1], ys, rs)) * .85, np.maximum(ys[0] - q[:, 1], q[:, 1] - ys[-1]))
        R = rs.max() * 1.1; s.add(fn, b0 + V(-R, ys[0], -R), b0 + V(R, ys[-1], R), m2, "prop", .004)
    facet(P, [(.075, .118), (.11, .122), (.235, .078)], st); s.ring(P + V(0, .240, 0), .078, .013, gd, "prop"); facet(P, [(.245, .078), (.40, .118)], st); s.lathe(P, [(.400, .122), (.420, .108), (.445, .030)], st, "prop"); s.ball(P + V(0, .470, 0), V(.022, .028, .022), blk, "prop")
    s.limb(P + V(.10, .33, 0), P + V(.185, .415, 0), .034, .014, st, "prop", .02); [s.limb(a0, a1, .017, .017, blk, "prop", .01) for a0, a1 in ((P + V(-.10, .385, 0), P + V(-.205, .375, 0)), (P + V(-.205, .375, 0), P + V(-.190, .215, 0)))]; s.ball(P + V(.112, .17, 0) * V(.82, 1, 1), V(.012, .015, .015), gd, "prop"); return s

def pulcinella():
    s = Sculpt(height=1.98, shoulder=.285, hip=.140, arm=1.42, leg=1.40, spread=40, head=1.06); J = s.joints; H = J["hips"]; n = J["neck"]
    m = basics(s, (.80, .57, .45), (.96, .95, .92), (.95, .94, .91), (.07, .06, .07), lips=(.70, .20, .18), iris=(.20, .13, .07), nose=.7, jaw=1.15, brow=1.0, ears=False, eye=1.10, smile=1.0, bootkw=dict(top=.05, big=1.18))
    msk, red, rope, wd, st, skin2, gd, hat = s.mat((.055, .045, .05), LEATHER, rough=.30), s.mat((.78, .08, .09), CLOTH), s.mat((.13, .11, .12), CLOTH), s.mat((.56, .37, .20), WOOD), s.mat(STEEL, METAL), s.mat((.93, .84, .68), LEATHER, rough=.6), s.mat(GOLD, METAL), s.mat((.95, .94, .90), CLOTH)
    s.torso(m["top"], chest=(.185, .195, .245), waist=(.185, .160, .225), hips=(.180, .130, .220), belly=1.38); s.arms(m["top"], r=(.080, .070, .064, .052)); c = J["head"] + V(.012, .115, 0) * 1.03
    # smock down to the knee, sleeves a size too big, trousers two
    s.lathe(H + V(0, -.36, 0), [(0, .345), (.16, .310), (.36, .262), (.50, .235)], m["top"], "hips", thick=.016, folds=11, amp=.036, squash=(.98, 1.04), bone2=["skirt_f"]); belt(s, rope, None, y=-.015, r=.296, sq=(.97, 1.02)); s.limb(H + V(.295, -.02, .05), H + V(.335, -.24, .08), .018, .014, rope, "skirt_f"); s.ball(H + V(.337, -.26, .08), V(.024, .034, .024), rope, "skirt_f")
    for q, z in SIDES:
        e, w = J["fore_" + q], J["hand_" + q]; d = (w - e) / np.linalg.norm(w - e); u = np.cross(d, V(1, 0, 0)); u /= np.linalg.norm(u); R = np.stack([np.cross(-d, u), -d, u], 1); s.lathe(w + d * .0, [(0, .128), (.10, .112), (.24, .092)], m["top"], "fore_" + q, R=R, thick=.014, folds=6, amp=.018); s.ball(J["arm_" + q] + V(0, .01, .03 * z), V(.135, .110, .130), m["top"], "arm_" + q, .05)
        k, f = J["shin_" + q], J["foot_" + q]; s.lathe(f + V(0, .05, 0), [(0, .125), (.12, .118), (.34, .112)], m["pants"], "shin_" + q, folds=7, amp=.016)
    [s.ball(J["spine"] + V(.225 - .012 * abs(i - 1) ** 2, .20 - i * .105, 0), V(.018, .026, .026), red, "spine", .003) for i in range(4)]
    s.lathe(n + V(-.005, -.075, 0), [(0, .200), (.03, .205), (.06, .115)], hat, "chest", thick=.014, folds=12, amp=.026); s.lathe(n + V(0, -.03, 0), [(0, .112), (.05, .100)], red, "neck", thick=.016)
    # half mask with a beak, black cap, a white hat like a sugar loaf
    s.ball(c + V(.016, .036, 0), V(.120, .092, .110), msk, "head", .012); s.slab(c + V(.06, -.094, 0), V(.16, .050, .16), msk, "head", .012, R=rot(Z, 4), cut=True)
    for z in (1, -1): s.ball(c + V(.122, .004, .0370 * z), V(.050, .0215, .0265), msk, "head", .006, cut=True); s.limb(c + V(.134, .038, .010 * z), c + V(.098, .066, .078 * z), .016, .010, msk, "head", .012)
    for z in (1, -1): [s.limb(c + V(*p), c + V(*q), .015, .015, msk, "head", .012) for p, q in (((.108, -.030, .016 * z), (.098, -.036, .046 * z)), ((.098, -.036, .046 * z), (.070, -.024, .078 * z)), ((.070, -.024, .078 * z), (.050, .010, .094 * z)))]
    P = [c + V(.118, .020, 0), c + V(.176, .014, 0), c + V(.214, -.020, 0), c + V(.212, -.064, 0)]; [s.limb(P[i], P[i + 1], (.020, .025, .021)[i], (.025, .021, .008)[i], msk, "head", .014) for i in range(3)]; s.ball(c + V(.112, .072, .030), .012, msk, "head", .004)
    s.ball(c + V(-.044, .030, 0), V(.110, .108, .112), msk, "head", .02); hc = c + V(-.030, .085, 0); R = rot(Z, 13); s.lathe(hc, [(-.02, .148), (.05, .150), (.20, .128), (.34, .088), (.42, .045), (.44, .012)], hat, "head", R=R); s.ring(hc + R @ V(0, -.008, 0), .142, .020, hat, "head", R=R)
    # drum on the hip, ladle over the shoulder
    D = H + V(-.02, -.04, -.345); R = rot(X, 78); s.lathe(D, [(-.050, .200), (.050, .200)], wd, "hips", R=R, thick=.014); s.lathe(D, [(-.046, .188), (-.036, .188)], skin2, "hips", R=R); [s.lathe(D + R @ V(np.cos(a) * .206, 0, np.sin(a) * .206), [(-.018, .024), (-.010, .026), (.010, .026), (.018, .024)], gd, "hips", R=R) for a in np.linspace(0, 6.28, 9)[:-1]]; [s.ring(D + R @ V(0, y, 0), .204, .008, red, "hips", R=R) for y in (-.045, .045)]; s.limb(D + V(0, .19, .02), J["arm_r"] + V(-.02, .10, -.08), .014, .014, red, "chest")
    g = grip(s); u = V(.95, .30, 0); u /= np.linalg.norm(u); s.limb(g - u * .42, g + u * .62, .024, .028, wd, "prop"); C = g + u * .80; s.ball(C, V(.205, .150, .205), st, "prop"); s.ball(C + V(-.03, .095, 0), V(.182, .140, .182), st, "prop", .01, cut=True); s.ring(C + V(-.012, .040, 0), .196, .013, gd, "prop", R=rot(Z, 14)); s.ball(g - u * .44, .036, red, "prop"); s.limb(g + u * .56, g + u * .66, .034, .040, gd, "prop"); return s

HEROES = {f.__name__: f for f in (gennaro, concetta, nunzia, ciuccio, fiammetta, pasquale, carmela, gaetano, rosaria, pulcinella)}
def paint(s):
    """Prints on cloth that would be too fine to sculpt: flowers on an apron, sailor's stripes."""
    def fn(P, N, col, rough, glow, mi):
        if hasattr(s, "flower"):
            m, red = s.flower; on = mi == m; q = P[on] / .062; cell = np.floor(q[:, 1:]); f = q[:, 1:] - cell - .5; h = np.abs(np.sin(cell @ V(12.9, 78.2)) * 43758.5) % 1; d = np.linalg.norm(f - np.stack([np.cos(h * 6.28), np.sin(h * 6.28)], 1) * .16, axis=1)
            c = col[on]; c[(d < .27) & (h < .72)] = np.array((.80, .16, .20)); c[(d < .10) & (h < .72)] = np.array((.98, .80, .20)); col[on] = c
        if hasattr(s, "stripe"):
            m, ink = s.stripe; on = mi == m; a = s.joints; q = P[on]; r = np.abs(q[:, 2]) > a["arm_r"][2] * .75; v = np.where(r, np.hypot(q[:, 1] - a["arm_r"][1], np.abs(q[:, 2]) - a["arm_r"][2]), q[:, 1]); c = col[on]; c[(v / .052) % 1 < .45] = np.array(ink); col[on] = c
        return col, rough, glow
    return fn
def job(k):
    fine = float(os.environ.get("VOXEL", ".0078")); s = HEROES[k](); return k, s.build(f"{OUT}/{k}.bin", voxel=fine * (1.15 if k in ("gennaro", "pulcinella", "ciuccio", "fiammetta") else 1.0), faces=26000, extra=paint(s))
if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    with ProcessPoolExecutor(int(os.environ.get("JOBS", "2"))) as ex:
        for k, r in ex.map(job, sys.argv[1:] or list(HEROES)): print("sculpted", k, r, flush=True)
