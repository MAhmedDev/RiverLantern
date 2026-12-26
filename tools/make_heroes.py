"""Sculpts the fifteen heroes. Usage:
tools/build_models.sh heroes [key ...]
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

def basics(s, skin, top, pants, boot, lips=None, bootkw={}, left="grip", hand={}, **f):
    m = dict(skin=s.mat(skin, SKIN), top=s.mat(top, CLOTH), pants=s.mat(pants, CLOTH), boot=s.mat(boot, LEATHER), sole=s.mat((.10, .08, .07), LEATHER))
    s.legs(m["pants"]); s.boots(m["boot"], m["sole"], **bootkw); s.face(m["skin"], lips=lips, **f); s.hand("r", m["skin"], **hand); s.hand("l", m["skin"], left, **hand); return m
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

def badge(s, at, h, bone, flat=(1.5, 1, 1)):
    """A slice of pizza sewn or painted on something, point down. at(u, v) gives the place on the surface, h is its height, flat what presses it onto the cloth."""
    crust, cheese, sauce, leaf = s.mat((.80, .50, .20), CLOTH, rough=.8), s.mat((1.0, .80, .34), CLOTH, rough=.6), s.mat((.80, .10, .06), CLOTH, rough=.6), s.mat(BASIL, CLOTH)
    for i in range(11): v = .03 + i * .080; w = .42 * v + .005; s.limb(at(-w * h, v * h), at(0, v * h), .074 * h, .074 * h, cheese, bone, .003, flat=flat); s.limb(at(0, v * h), at(w * h, v * h), .074 * h, .074 * h, cheese, bone, .003, flat=flat)
    P = [at(u * h, v * h) for u, v in ((-.46, .93), (-.24, .985), (0, 1.0), (.24, .985), (.46, .93))]; [s.limb(a, b, .105 * h, .105 * h, crust, bone, .004) for a, b in zip(P, P[1:])]
    [s.ball(at(u * h, v * h), V(.085, .085, .085) * h, sauce, bone, .002) for u, v in ((-.14, .74), (.17, .66), (.0, .40))]; s.limb(at(-.05 * h, .58 * h), at(.06 * h, .84 * h), .050 * h, .060 * h, leaf, bone, .002)

def gennaro():
    s = Sculpt(height=1.96, shoulder=.300, hip=.140, arm=1.50, leg=1.40, spread=38, head=1.08); J = s.joints; H = J["hips"]
    m = basics(s, (.82, .57, .42), CREAM, (.30, .31, .35), (.50, .16, .10), lips=(.62, .32, .27), iris=(.30, .19, .09), brow=1.5, old=1, nose=1.75, jaw=1.34, smile=.5, kind="bulb", wide=1.13, chin=1.35, cheek=1.22, knit=.9, lid=(.74, 2, .16), bags=1.0, stick=1.3, left="fist", hand=dict(big=1.12))
    red, grn, hr, br, brk, em, iron, wd, fl = s.mat(TOMATO, CLOTH), s.mat(BASIL, CLOTH), s.mat((.06, .045, .04), HAIR), s.mat((.62, .30, .18), STONE), s.mat((.78, .50, .34), STONE), s.mat((1.0, .42, .08), GLOW, glow=5.0), s.mat(IRON, METAL), s.mat((.52, .34, .18), WOOD), s.mat((.97, .96, .93), CLOTH)
    s.torso(m["top"], chest=(.180, .200, .250), waist=(.180, .160, .220), hips=(.175, .130, .215), belly=1.45); s.arms(m["skin"], upper=False); c = J["head"] + V(.012, .115, 0) * 1.04
    for q, z in SIDES: a, e, w = (J[n + "_" + q] for n in ("arm", "fore", "hand")); s.limb(a, e, .102, .094, m["top"], "arm_" + q, .04); s.limb(e, e + (w - e) * .42, .092, .080, m["top"], "fore_" + q, .04); [s.ring(e + (w - e) * t, r, .020, fl, "fore_" + q, .012, R=rot(X, -40 * z)) for t, r in ((.40, .078), (.52, .070))]
    # the apron over the belly, tied behind
    s.sheet(V(0, H[1], 0), [(-.02, .235), (.10, .225), (J["chest"][1] - H[1] - .04, .165), (J["chest"][1] - H[1] + .085, .140), (J["chest"][1] - H[1] + .105, .120)], red, "chest", m["top"]); apron(s, H + V(0, -.42, 0), [(0, .305), (.20, .282), (.42, .252)], red, wide=1.35, folds=7, amp=.020, squash=(1.0, 1.04)); belt(s, red, None, y=.02, r=.243, sq=(.95, 1.0))
    bib = lambda y, z: s.touch(red, V(.60, y, z), (-1, 0, 0), "chest", .60) + V(.002, 0, 0); sk = lambda y, z: s.touch(red, V(.70, H[1] + y, z), (-1, 0, 0), "hips", .69) + V(.002, 0, 0)
    y1 = J["chest"][1] - .205; badge(s, lambda u, v: bib(y1 + v, -u), .225, "chest")                                                       # the sign of the house on the bib
    Q = [sk(-.396, z) for z in np.linspace(-.265, .265, 15)]; [s.limb(a, b, .011, .011, fl, "skirt_f", .003) for a, b in zip(Q, Q[1:])]     # white piping round the hem and up the bib
    for z in (1, -1): Q = [bib(y, z * w) for y, w in ((H[1] + .12, .205), (J["chest"][1] - .11, .176), (J["chest"][1] - .05, .152), (J["chest"][1] + .01, .136), (J["chest"][1] + .07, .124))]; [s.limb(a, b, .011, .011, fl, "chest", .003) for a, b in zip(Q, Q[1:])]
    for y, z, a, k in ((-.215, -.115, .35, 1.0), (-.275, .155, -.5, .85)):                                                                 # flour: this is where he wipes his hands
        at = lambda u, v: sk(y + (v * np.cos(a) - u * np.sin(a)) * k, z - (u * np.cos(a) + v * np.sin(a)) * k); p = at(0, 0); s.ball(p, V(.007, .036, .034) * k, fl, "skirt_f", .004)
        for u, l in ((-.030, .058), (-.010, .072), (.012, .070), (.032, .054)): s.limb(at(u * .9, .030), at(u * 1.35, .030 + l * .75), .0095 * k, .0085 * k, fl, "skirt_f", .003)
        s.limb(at(.026, -.012), at(.066, .020), .0105 * k, .009 * k, fl, "skirt_f", .003)
    for z in (1, -1): s.sheet(J["chest"] * V(0, 1, 0) + V(0, 0, .112 * z), [(.07, .024), (.30, .024)], red, "chest", m["top"], off=.016)          # straps over the shoulders
    for i in range(4): s.ball(J["chest"] + V(.182 - .010 * abs(i - 1), .145 - i * .04, .125), .011, br, "chest", .002)
    s.lathe(J["neck"] + V(.01, -.07, 0), [(0, .150), (.05, .125), (.09, .112)], grn, "chest", thick=.018, folds=5, amp=.012); s.ball(J["neck"] + V(.150, -.075, 0), V(.030, .028, .034), grn, "chest", .01); [s.limb(J["neck"] + V(.155, -.08, .01 * z), J["neck"] + V(.175, -.19, .045 * z), .022, .010, grn, "chest", .01) for z in (1, -1)]
    # head: toque, brows, a moustache with its own opinions
    s.ball(c + V(-.040, .020, 0), V(.108, .090, .108), hr, "head", .03); [s.limb(c + V(.02, .03, .100 * z), c + V(.040, -.055, .098 * z), .034, .017, hr, "head", .02, flat=(1, 1, 2.3)) for z in (1, -1)]; [s.limb(c + V(.116, .040, .012 * z), c + V(.086, .046, .072 * z), .017, .009, hr, "head", .006) for z in (1, -1)]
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
    m = basics(s, (.84, .63, .51), (.23, .13, .22), (.55, .43, .38), (.42, .15, .20), bootkw=dict(top=.10, big=1.05), lips=(.66, .30, .30), iris=(.28, .20, .12), brow=.9, old=1, brows=(.80, .78, .76), nose=1.25, jaw=.90, smile=-.75, arch=.3, kind="hook", wide=.93, long=.93, chin=.92, cheek=1.12, hollow=.55, knit=.6, quirk=-.9, lid=(.82, -6, .05), mouth=.74, left="point")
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
    s.ball(c + V(-.034, .046, 0), V(.128, .122, .120), hr, "head", .03); s.ball(c + V(.045, .115, 0), V(.082, .038, .092), hr, "head", .03); s.ball(c + V(-.095, .170, 0), V(.080, .070, .080), hr, "hair", .012); s.lock([c + V(-.095 + np.cos(a) * w, .150 + .017 * a, np.sin(a) * w) for a in np.linspace(0, 7.0, 16) for w in (.084 - .0095 * a,)], .026, hr, "hair", strands=2, turns=2.5, tip=.7); s.ring(c + V(-.080, .128, 0), .066, .014, sh, "hair", R=rot(Z, 28)); [s.limb(c + V(-.17, .16, z * .03), c + V(-.02, .20, -z * .08), .006, .006, gd, "hair") for z in (1, -1)]
    for z in (1, -1): s.lock([c + V(.080, .096, .062 * z), c + V(.070, .050, .102 * z), c + V(.030, .010, .116 * z), c + V(-.030, .010, .118 * z)], .026, hr, "head"); s.ring(c + V(.128, .002, .042 * z), .034, .0052, gd, "head", R=rot(Z, 90)); s.limb(c + V(.124, .006, .074 * z), c + V(.0, .010, .118 * z), .0038, .0038, gd, "head"); s.ball(c + V(-.006, -.070, .116 * z), .014, gd, "head")
    s.limb(c + V(.132, .006, .010), c + V(.132, .006, -.010), .0042, .0042, gd, "head"); [s.ball(n + V(.02 + .092 * np.cos(t), -.030 - .020 * np.cos(t), .092 * np.sin(t)), .0125, prl, "chest", .002) for t in np.linspace(-2.2, 2.2, 15)]
    # the good cheese, roped to her back
    b = J["chest"] + V(-.32, -.06, 0); R = rot(Z, 84); s.lathe(b, [(-.095, .325), (-.075, .350), (.075, .350), (.095, .325)], rind, "chest", R=R); s.lathe(b, [(-.103, .120), (-.090, .125)], wax, "chest", R=R); s.lathe(b, [(.090, .125), (.103, .120)], wax, "chest", R=R); [s.ring(b + R @ V(y, 0, 0) * 0 + R @ V(0, y, 0), .353, .010, rope, "chest", R=R) for y in (-.035, .035)]
    for t in np.linspace(0, 2 * np.pi, 8, endpoint=False): u = R @ V(np.cos(t), 0, np.sin(t)); s.limb(b + u * .15 + R @ V(0, .098, 0), b + u * .32 + R @ V(0, .098, 0), .006, .010, rind, "chest", .004, cut=True)
    for q, z in SIDES: s.limb(J["arm_" + q] + V(.10, .05, -.05 * z), b + V(.08, .16, .16 * z), .014, .014, rope, "chest"); s.limb(J["arm_" + q] + V(.10, .05, -.05 * z), J["spine"] + V(.0, -.02, .185 * z), .014, .014, rope, "chest")
    g = grip(s); u = V(.96, .27, 0); u /= np.linalg.norm(u); s.limb(g - u * .16, g + u * .14, .026, .030, wax, "prop"); s.limb(g + u * .15, g + u * .80, .088, .088, wd, "prop", 0); [s.ring(g + u * x, .089, .008, gd, "prop", R=rot(Z, 105.7)) for x in (.20, .75)]; s.limb(g + u * .80, g + u * 1.00, .030, .026, wax, "prop"); s.ball(g + u * 1.02, .036, wax, "prop"); return s

def nunzia():
    s = Sculpt(height=1.76, shoulder=.188, hip=.098, arm=.90, leg=.95, spread=42, head=1.06); J = s.joints; H = J["hips"]
    m = basics(s, (.74, .50, .37), (.06, .52, .50), (.13, .14, .20), (.93, .90, .84), lips=(.62, .24, .24), iris=(.36, .24, .10), brows=(.10, .055, .04), bootkw=dict(top=.13, big=1.12), nose=.92, jaw=.80, grin=.45, arch=.4, kind="button", wide=.92, long=.95, chin=.90, gap=1.03, knit=.7, lid=(.80, 12, .02), skew=1.0, quirk=.7, hand=dict(slim=.92))
    fr = s.mat((.52, .30, .20), SKIN, rough=.7)
    for z in (1, -1):                                   # freckles, from nine hours a day in the wind
        for y, w in ((-.022, .036), (-.027, .052), (-.034, .043), (-.036, .060), (-.018, .062), (-.043, .054)): s.ball(s.touch(m["skin"], s.fc + V(.16, y, w * 1.15 * z) * s.fk, (-1, 0, -.12 * z)), .0027 * s.fk, fr, "head", .001)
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
    for i, t in enumerate(np.linspace(np.pi - 1.25, np.pi + 1.25, 8)):                    # what the helmet cannot hold down
        d = V(np.cos(t), 0, np.sin(t)); q = c + V(-.01, -.03, 0) + d * .105; l = .17 + .05 * ((i * 5) % 3); s.lock([q, q + d * .035 + V(0, -.06, 0), q + d * .020 + V(0, -l * .7, 0), q + d * .055 + V(0, -l, 0)], .034, hr, "hair", turns=.9, root="head")
    [s.lock([c + V(.052, .010, z * .092), c + V(.058, -.045, z * .104), c + V(.044, -.085, z * .110), c + V(.062, -.118, z * .114)], .020, hr, "head", turns=1.1) for z in (-1,)]; s.limb(c + V(.046, .020, .092), c + V(.050, -.046, .098), .018, .005, hr, "head", .01, flat=(1, 1, 1.8))
    # the box: dinner for somebody, still hot
    b = J["chest"] + V(-.33, .03, 0); s.slab(b, V(.180, .205, .215), box, "chest", bevel=.030); s.slab(b + V(0, .205, 0), V(.192, .030, .227), lid, "chest", bevel=.020); s.slab(b + V(-.180, .02, 0), V(.008, .110, .130), lid, "chest", bevel=.006); [s.slab(b + V(-.186, -.135, z * .13), V(.010, .020, .045), tail, "chest", bevel=.006) for z in (1, -1)]
    s.ball(b + V(-.188, .035, 0), V(.008, .070, .080), og, "chest", .002); [s.ball(b + V(-.194, .035 + y, z), V(.008, .016, .017), box, "chest", .002) for y, z in ((.02, .03), (-.02, -.02), (.03, -.035), (-.035, .03))]; [badge(s, lambda u, v: b + V(u, v - .150, z * .213), .270, "chest", (1, 1, 1.5)) for z in (1, -1)]
    for q, z in SIDES: s.limb(J["arm_" + q] + V(.055, .045, -.055 * z), b + V(.16, .10, .10 * z), .018, .018, blk, "chest"); s.limb(J["arm_" + q] + V(.055, .045, -.055 * z), J["spine"] + V(.03, .0, .125 * z), .016, .016, blk, "chest")
    for q, z in SIDES:
        g = grip(s, q); B = "prop" if q == "r" else "hand_l"; s.limb(g + V(-.10, 0, 0), g + V(.10, .01, 0), .020, .017, og, B); s.limb(g + V(.10, .01, 0), g + V(.26, .03, 0), .012, .012, st, B); C = g + V(.31, .035, 0); s.lathe(C, [(-.010, .155), (0, .168), (.010, .155)], st, B, R=rot(X, 90)); s.lathe(C, [(-.022, .034), (.022, .034)], og, B, R=rot(X, 90))
    return s

def ciuccio():
    s = Sculpt(); J = s.joints; J.update(hips=V(-.50, 1.02, 0), spine=V(-.18, 1.05, 0), chest=V(.20, 1.08, 0), neck=V(.44, 1.22, 0), head=V(.76, 1.62, 0), hair=V(.74, 1.80, 0), prop=V(.98, 1.50, 0), float=V(0, 1.1, 0))
    for q, z in SIDES: J.update({"arm_" + q: V(.28, .98, .16 * z), "fore_" + q: V(.32, .57, .17 * z), "hand_" + q: V(.27, .16, .17 * z), "leg_" + q: V(-.56, .97, .16 * z), "shin_" + q: V(-.48, .61, .19 * z), "foot_" + q: V(-.65, .29, .18 * z)})
    J.update(cape1=V(-.10, 1.34, 0), cape2=V(-.40, 1.30, 0), cape3=V(-.78, 1.12, 0), skirt_f=V(.2, .9, 0), skirt_b=V(-.68, 1.06, 0))
    fur, pale, dark, hoof, eye, pink, straw, red, wicker, lem, tom, leaf, wh, gd, tooth = s.mat((.43, .37, .33), HAIR, rough=.88), s.mat((.86, .80, .71), HAIR, rough=.88), s.mat((.13, .10, .09), HAIR, rough=.88), s.mat((.12, .10, .09), LEATHER), s.mat((.03, .02, .02), LEATHER, rough=.10), s.mat((.72, .46, .42), SKIN), s.mat((.93, .74, .34), CLOTH, rough=.8), s.mat(TOMATO, CLOTH), s.mat((.60, .40, .20), WOOD), s.mat(LEMON, LEATHER, rough=.45), s.mat((.86, .12, .06), LEATHER, rough=.25), s.mat(BASIL, CLOTH), s.mat(CREAM, CLOTH), s.mat(GOLD, METAL), s.mat((.93, .88, .74), STONE, rough=.4)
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
    s.ring(J["neck"] + V(.02, .02, 0), .190, .032, red, "neck", R=rot(Z, -42)); [s.ball(J["neck"] + rot(Z, -42) @ V(np.cos(a) * .215, -.02, np.sin(a) * .215) + V(.02, .02, 0), .040, (lem, leaf, wh)[i % 3], "neck", .004) for i, a in enumerate(np.linspace(0, 6.28, 10)[:-1])]; s.lathe(J["neck"] + V(.195, -.185, 0), [(-.045, .060), (0, .048), (.045, .028), (.055, .010)], gd, "neck")
    r = np.random.default_rng(6)
    for z, fruit in ((1, lem), (-1, tom)):
        B = V(-.16, .985, .385 * z); s.lathe(B, [(-.17, .125), (0, .165), (.13, .175)], wicker, "spine", squash=(1.25, .80)); [s.ring(B + V(0, y, 0), q, .012, wicker, "spine", squash=(1.25, .80)) for y, q in ((-.15, .132), (-.08, .150), (0, .167), (.07, .173), (.13, .178))]; s.limb(B + V(0, .13, -.10 * z), V(-.16, 1.335, 0), .022, .022, hoof, "spine")
        [s.ball(B + V(x, .155 + .035 * r.random(), zz), V(.060, .048, .048) if fruit == lem else V(.054, .047, .054), fruit, "spine", .002, R=rot(Y, 60 * r.random())) for x in (-.13, -.04, .05, .14) for zz in (-.055, .055)]; [s.ball(B + V(x, .205, zz), V(.050, .008, .022), leaf, "spine", .002, R=rot(Y, a) @ rot(Z, 15)) for x, zz, a in ((-.08, .02, 30), (.09, -.02, 110), (.01, .05, 70))]
    s.limb(J["skirt_b"] + V(-.04, .04, 0), J["skirt_b"] + V(-.16, -.30, 0), .034, .020, fur, "skirt_b", .03); [s.ball(J["skirt_b"] + V(-.165 - .01 * i, -.33 - i * .05, .01 * (-1) ** i), V(.034, .055, .032), dark, "skirt_b", .02) for i in range(3)]; return s

def fiammetta():
    s = Sculpt(height=1.90, shoulder=.186, hip=.105, arm=.94, spread=44, head=1.06); J = s.joints; n = J["neck"]
    sk, gn, gn2, hr, gd, gl, wh, ros, blk = s.mat((.88, .69, .59), SKIN), s.mat((.50, .045, .11), CLOTH, rough=.55), s.mat((.80, .10, .17), CLOTH, rough=.45), s.mat((.075, .04, .035), HAIR), s.mat(GOLD, METAL), s.mat((1.0, .88, .66), GLASS, glow=1.1), s.mat((.95, .91, .85), CLOTH, rough=.5), s.mat((.95, .22, .26), CLOTH), s.mat((.05, .03, .04), CLOTH)
    s.face(sk, lips=(.76, .06, .10), iris=(.20, .34, .16), jaw=.88, nose=1.10, brow=1.05, eye=1.10, brows=(.075, .04, .035), lash=True, smile=-.15, arch=1.7, wide=.92, long=1.10, chin=.90, cheek=.85, hollow=.35, kind="straight", lid=(.62, 10, .18), mouth=.78, quirk=.5, skew=.3); s.hand("r", wh, slim=.80); s.hand("l", wh, "dainty", slim=.80); s.torso(gn, chest=(.140, .165, .180), waist=(.100, .115, .120), hips=(.125, .110, .150)); s.arms(sk); c = J["head"] + V(.012, .112, 0) * 1.03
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
    for z in (1, -1): s.lock([c + V(.034, .020, .098 * z), c + V(.020, -.06, .110 * z), c + V(.002, -.14, .116 * z), c + V(-.022, -.225, .120 * z)], .025, hr, "head", strands=2, turns=3.2, tip=.45, k=.003); s.limb(c + V(-.006, -.052, .106 * z), c + V(-.006, -.115, .108 * z), .007, .013, gl, "head")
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
    m = basics(s, (.80, .58, .45), (.075, .07, .11), (.12, .12, .16), (.08, .06, .06), lips=(.56, .29, .25), iris=(.22, .15, .08), old=1, nose=1.55, jaw=.80, brow=1.15, smile=-.9, kind="long", wide=.86, long=1.15, chin=.85, cheek=.72, hollow=1.0, gap=.93, lid=(.62, -13, .20), bags=1.25, skew=.35, mouth=.85, left="dainty", hand=dict(slim=.84))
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
    s.ball(c + V(-.036, .040, 0), V(.112, .106, .100), hr, "head", .02); s.ball(c + V(.022, .108, 0), V(.082, .030, .078), hr, "head", .03); s.limb(c + V(.082, .092, 0), c + V(.02, .125, 0), .012, .020, hr, "head", .02); s.ball(c + V(-.128, -.052, 0), V(.036, .040, .052), hr, "hair", .03); [s.limb(c + V(.118, -.052, .005 * z), c + V(.098, -.060, .040 * z), .0065, .0030, hr, "head", .004) for z in (1, -1)]; s.limb(c + V(.094, -.118, 0), c + V(.112, -.176, 0), .019, .005, hr, "head", .008)
    for z in (1, -1): s.limb(c + V(.040, .02, .092 * z), c + V(.040, -.058, .090 * z), .024, .011, hr, "head", .015, flat=(1, 1, 2.3)); s.ring(c + V(.128, -.016, .034 * z), .025, .0050, gd, "head", R=rot(Z, 90)); s.limb(c + V(.122, -.012, .058 * z), c + V(-.005, .006, .098 * z), .0036, .0036, gd, "head"); s.limb(c + V(.112, .046, .014 * z), c + V(.082, .060, .064 * z), .010, .006, hr, "head", .004)
    s.limb(c + V(.133, -.012, .010), c + V(.133, -.012, -.010), .004, .004, gd, "head")
    for i in range(9): t = i * 2 * np.pi / 9; q = .62 + .09 * (i % 3); p = V(np.cos(t) * q, .98 + .17 * (i % 4), np.sin(t) * q); R = rot(Y, -np.degrees(t) + 25) @ rot(Z, 20 * np.sin(i * 2)) @ rot(X, 14 * np.cos(i * 3)); s.slab(p, V(.011, .125, .092), pa, "float", R=R, bevel=.003, bend=.030); [s.slab(p + R @ V(.012, y, -.008), V(.004, .006, .060 - .02 * (y < -.02)), m["top"], "float", R=R, bevel=.002) for y in (.075, .045, .015, -.015)]; s.ball(p + R @ V(.014, -.075, .045), V(.012, .022, .022), red, "float", .002, R=R)
    s.slab(H + V(-.02, -.10, .205), V(.125, .090, .032), s.mat((.40, .20, .10), LEATHER), "hips", bevel=.014); s.slab(H + V(-.02, -.10, .238), V(.022, .016, .006), gd, "hips", bevel=.004); s.ring(H + V(-.02, .002, .205), .034, .009, blk, "hips", R=rot(X, 90))
    # a fountain pen as tall as he is
    g = grip(s); s.limb(g + V(0, -.86, 0), g + V(0, .56, 0), .026, .032, blk, "prop"); s.ball(g + V(0, -.87, 0), V(.028, .040, .028), gd, "prop"); [s.ring(g + V(0, y, 0), .030, .009, gd, "prop") for y in (-.55, -.50, .14, .54)]; s.limb(g + V(.036, -.52, 0), g + V(.044, -.20, 0), .009, .012, gd, "prop"); s.lathe(g + V(0, .56, 0), [(0, .034), (.08, .040), (.12, .030)], blk, "prop")
    s.limb(g + V(0, .66, 0), g + V(0, .80, 0), .030, .056, nib, "prop", .01, flat=(1.8, 1, 1)); s.limb(g + V(0, .80, 0), g + V(0, 1.06, 0), .056, .005, nib, "prop", .01, flat=(1.8, 1, 1)); [s.ball(g + V(x, .80, 0), V(.012, .017, .013), inkm, "prop", .001) or s.limb(g + V(x, .82, 0), g + V(x * .3, 1.04, 0), .0045, .003, inkm, "prop", .001) for x in (.030, -.030)]; s.ball(g + V(0, 1.10, 0), V(.022, .032, .022), inkm, "prop", .004); return s

def carmela():
    s = Sculpt(height=1.80, shoulder=.186, hip=.102, arm=.92, leg=1.06, spread=40, head=1.04); J = s.joints; H = J["hips"]; J["float"] = V(.40, .15, .03)
    m = basics(s, (.76, .53, .39), (.97, .78, .10), (.08, .34, .22), (.10, .10, .12), lips=(.62, .28, .26), iris=(.30, .20, .10), brows=(.09, .05, .04), bootkw=dict(top=.05, big=1.10), nose=1.0, jaw=1.12, grin=.95, arch=.15, kind="broad", wide=1.02, chin=1.12, knit=1.0, lid=(.92, 5, 0), skew=-.5, left="fist")
    gr, wh = s.mat((.05, .42, .24), LEATHER, rough=.6), s.mat((.97, .96, .92), LEATHER, rough=.6)
    for z in (1, -1):                                   # the colours on her cheeks, as for every match
        for w, m1 in ((.042, gr), (.0505, wh), (.059, gr)): a, b = [s.touch(m["skin"], s.fc + V(.16, y, w * 1.15 * z) * s.fk, (-1, 0, -.12 * z)) for y in (-.020, -.040)]; s.limb(a, b, .0040 * s.fk, .0040 * s.fk, m1, "head", .001)
    wh, grn, hr, tape, leather, patch, gd, stud = s.mat((.95, .94, .90), CLOTH), m["pants"], s.mat((.085, .045, .03), HAIR), s.mat(TOMATO, CLOTH), s.mat((.94, .93, .90), LEATHER, rough=.38), s.mat((.05, .05, .07), LEATHER, rough=.38), s.mat(GOLD, METAL), s.mat((.98, .36, .12), LEATHER)
    s.torso(m["top"], chest=(.116, .160, .168), waist=(.098, .118, .126), hips=(.108, .10, .140)); s.arms(m["skin"]); c = J["head"] + V(.012, .112, 0) * 1.02
    for q, z in SIDES:
        sleeve(s, q, m["top"], .60, .076, .078, wh); a, k, f = J["leg_" + q], J["shin_" + q], J["foot_" + q]; s.limb(a + V(0, .02, 0), a + (k - a) * .50, .104, .106, grn, "leg_" + q, .04); s.ring(a + (k - a) * .50, .104, .009, wh, "leg_" + q, R=rot(X, 0)); s.limb(a + (k - a) * .58, k + V(.004, .0, 0), .088, .068, m["skin"], "leg_" + q, .03); s.ball(k + V(.030, .005, 0), V(.050, .058, .054), m["skin"], "shin_" + q, .03)
        s.limb(k + (f - k) * .20, f + V(0, .02, 0), .070, .052, wh, "shin_" + q, .03); [s.ring(k + (f - k) * t, .071 - .006 * i, .012, grn, "shin_" + q) for i, t in enumerate((.20, .27))]; s.ball(k + (f - k) * .55 + V(.045, 0, 0), V(.024, .095, .040), wh, "shin_" + q, .02); [s.limb(f + V(.075 + i * .026, .012 - i * .012, -.022), f + V(.075 + i * .026, .012 - i * .012, .022), .006, .006, stud, "foot_" + q) for i in range(3)]
        e, w = J["fore_" + q], J["hand_" + q]; s.ring(e + (w - e) * .90, .044, .017, tape if q == "l" else wh, "fore_" + q, .01, R=rot(X, -40 * z))
    s.ball(H + V(0, .0, 0), V(.116, .112, .144), grn, "hips", .04); s.ring(H + V(0, .085, 0), .118, .013, wh, "hips", squash=(.90, 1.08)); s.ring(J["neck"] + V(.006, -.030, 0), .070, .015, wh, "chest", R=rot(Z, -14)); a, e = J["arm_l"], J["fore_l"]; s.ring(a + (e - a) * .42, .094, .020, tape, "arm_l", R=rot(X, 40))
    # seventeen, the number that brings bad luck; nobody else wanted it
    for d, h, w, r, y0, gap in ((1, .100, .042, .0085, -.075, .034), (-1, .165, .066, .0125, -.105, .050)):
        def at(u, y): return s.touch(m["top"], V(.40 * d, J["chest"][1] + y, -u * d), (-d, 0, 0), ("chest", "spine"), .40)
        for mid, stroke in ((-gap * .92, ((-.45, .72), (.10, 1), (.10, .5), (.10, 0))), (gap * .72, ((-.5, 1), (0, 1), (.5, 1), (.18, .5), (-.10, 0)))):
            Q = [at(mid + u * w, y0 + v * h) for u, v in stroke]; [s.limb(a, b, r, r, grn, "chest", .002, flat=(1.3, 1, 1)) for a, b in zip(Q, Q[1:])]
    for q, z in SIDES:
        for x in (-.024, .024): Q = [s.touch(m["top"], V(x, J["chest"][1] + .45, w * z), (0, -1, 0), ("chest", "arm_" + q), .60) for w in (.085, .125, .165, .200, .235)]; [s.limb(a, b, .0085, .0085, grn, "chest" if i < 2 else "arm_" + q, .003) for i, (a, b) in enumerate(zip(Q, Q[1:]))]
        a, k = J["leg_" + q], J["shin_" + q]; Q = [s.touch(grn, V(a[0], y, .45 * z), (0, 0, -z), ("hips", "leg_" + q), .44) for y in np.linspace(H[1] + .045, a[1] + (k[1] - a[1]) * .47, 5)]; [s.limb(b, c1, .014, .014, wh, "hips" if i < 1 else "leg_" + q, .004, flat=(1, 1, 1.4)) for i, (b, c1) in enumerate(zip(Q, Q[1:]))]
    s.ball(J["chest"] + V(.108, .07, -.062), V(.014, .030, .026), tape, "chest")
    # headband and a long braid
    s.ball(c + V(-.036, .036, 0), V(.112, .110, .104), hr, "head", .03); s.ball(c + V(.030, .108, 0), V(.072, .028, .076), hr, "head", .03); s.lathe(c + V(-.012, .086, 0), [(-.015, .114), (.015, .110)], tape, "head", thick=.010, R=rot(Z, -10), squash=(1.0, .95)); P = [c + V(-.13, .06, 0), c + V(-.24, .01, .01), c + V(-.30, -.12, .02), c + V(-.31, -.27, .03), c + V(-.28, -.41, .03)]
    s.plait(P, .070, hr, knots=8)
    s.ring(P[0] + V(-.03, -.01, 0), .040, .014, tape, "hair", R=rot(Z, 70)); s.ring(P[4] + V(0, .02, 0), .026, .011, tape, "hair"); s.lock([P[4], P[4] + V(.02, -.05, .004), P[4] + V(.05, -.10, 0)], .036, hr); [s.limb(c + V(.012, .040, .098 * z), c + V(.030, -.028, .094 * z), .024, .006, hr, "head", .012, flat=(1, 1, 2.0)) for z in (1, -1)]
    # the ball, never far from her foot
    o = J["float"]; R0 = .150; s.ball(o, R0, leather, "float"); g = (1 + 5 ** .5) / 2
    for v in [(0, a, b * g) for a in (1, -1) for b in (1, -1)] + [(a, b * g, 0) for a in (1, -1) for b in (1, -1)] + [(b * g, 0, a) for a in (1, -1) for b in (1, -1)]: d = rot((1, 1, 0), 20) @ V(*v); d /= np.linalg.norm(d); u = np.cross(d, V(.3, .9, .2)); u /= np.linalg.norm(u); s.ball(o + d * (R0 - .004), V(.052, .009, .052), patch, "float", .002, R=np.stack([u, d, np.cross(u, d)], 1))
    return s

def gaetano():
    s = Sculpt(height=1.72, shoulder=.240, hip=.125, arm=1.25, leg=1.22, spread=42, head=1.14); J = s.joints; H = J["hips"]; n = J["neck"]
    m = basics(s, (.72, .47, .35), (.98, .72, .08), (.14, .20, .34), (.12, .26, .22), lips=(.58, .30, .26), iris=(.22, .42, .55), brow=1.35, old=1, bootkw=dict(top=.36, big=1.12), nose=1.75, jaw=1.12, kind="bulb", wide=1.10, cheek=1.35, gap=.94, lid=(.50, -9, .06), bags=1.1, quirk=.8, smile=.8, stick=1.5)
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
    m = basics(s, (.70, .47, .35), (.95, .92, .86), (.16, .12, .12), (.20, .10, .07), lips=(.64, .22, .22), iris=(.32, .19, .08), brows=(.12, .06, .045), lash=True, arch=.9, nose=.95, jaw=.96, eye=1.14, smile=1.5, kind="button", wide=1.05, long=.94, chin=.88, cheek=1.25, gap=1.04, lid=(1.02, 3, 0), skew=.35, mouth=1.42, left="easy", hand=dict(slim=.90))
    s.ball(s.touch(m["skin"], s.fc + V(.16, -.047, .044) * s.fk, (-1, 0, 0)), .0036 * s.fk, s.mat((.16, .07, .05), SKIN, rough=.6), "head", .001)      # a beauty mark, or coffee
    br, ap, hr, gd, st, em, wd, blk, coffee, cup, red = s.mat((.36, .17, .09), CLOTH), s.mat((.55, .30, .15), CLOTH), s.mat((.12, .055, .035), HAIR), s.mat(BRASS, METAL), s.mat((.78, .78, .80), METAL, rough=.20), s.mat((1.0, .52, .14), GLOW, glow=4.5), s.mat((.42, .26, .14), WOOD), s.mat(INK, LEATHER, rough=.3), s.mat((.20, .09, .04), LEATHER, rough=.15), s.mat((.96, .95, .92), LEATHER, rough=.18), s.mat(TOMATO, CLOTH)
    s.torso(m["top"], chest=(.115, .158, .160), waist=(.096, .116, .122), hips=(.112, .10, .140)); s.arms(m["top"], r=(.074, .062, .058, .046)); c = J["head"] + V(.012, .112, 0) * 1.03
    s.ball(J["spine"] + V(.002, .04, 0), V(.110, .150, .134), br, "spine", .04); s.ball(J["chest"] + V(.004, -.04, 0), V(.122, .120, .160), br, "chest", .04); s.sheet(J["chest"] * V(0, 1, 0), [(-.10, .010), (.02, .030), (.075, .050)], m["top"], "chest", br, off=.006); [s.ball(J["spine"] + V(.112 - .003 * i, .19 - i * .058, 0), .010, gd, "spine", .002) for i in range(3)]
    s.lathe(H + V(0, -.40, 0), [(0, .215), (.20, .188), (.40, .150), (.47, .138)], m["pants"], "hips", thick=.012, folds=8, amp=.012, open_front=.0, bone2=["skirt_f"]); apron(s, H + V(0, -.50, 0), [(0, .285), (.25, .248), (.50, .180), (.56, .156)], ap, wide=1.30, folds=6, amp=.018, squash=(.93, 1.0)); belt(s, ap, None, y=.06, r=.156, sq=(.93, 1.0)); s.slab(H + V(.215, -.16, .02), V(.010, .050, .075), br, "skirt_f", R=rot(Z, 9), bevel=.008); [s.limb(H + V(.225, -.13, .02 + z), H + V(.222, -.06, .02 + z * 1.3), .009, .013, st, "skirt_f") for z in (-.03, .02)]
    s.ball(H + V(-.150, .06, 0), V(.030, .040, .034), ap, "hips", .01); [s.ball(H + V(-.165, .075, .060 * z), V(.022, .038, .056), ap, "hips", .01, rot(X, 20 * z)) or s.limb(H + V(-.16, .05, .02 * z), H + V(-.20, -.20, .07 * z), .020, .030, ap, "skirt_b", .01, flat=(1.8, 1, 1)) for z in (1, -1)]
    for q, z in SIDES: e, w = J["fore_" + q], J["hand_" + q]; s.ring(e + (w - e) * .30, .062, .018, m["top"], "fore_" + q, .015, R=rot(X, -42 * z)); s.limb(e + (w - e) * .40, w, .042, .034, m["skin"], "fore_" + q, .02); s.ring(J["arm_" + q] + (e - J["arm_" + q]) * .50, .070, .009, br, "arm_" + q, R=rot(X, -42 * z))
    s.ball(n + V(.080, -.030, 0), V(.022, .020, .020), red, "chest", .005); [s.ball(n + V(.080, -.030, .044 * z), V(.018, .030, .036), red, "chest", .008, rot(X, 12 * z)) for z in (1, -1)]
    # satin edges on the waistcoat, the bar towel over one shoulder, a cup sewn on the apron
    dk, tw = s.mat((.17, .07, .04), CLOTH, rough=.35), s.mat((.97, .95, .90), CLOTH); C = J["chest"]
    [s.sheet(C * V(0, 1, 0) + V(0, 0, .098 * z), [(-.10, .070), (.03, .052), (.10, .036), (.165, .030)], br, "chest", m["top"], off=.012, back=bk) for z in (1, -1) for bk in (False, True)]          # the waistcoat goes up over the shoulders
    def front(y, z):                                    # whichever is on top there, waistcoat or blouse
        P = []
        for q in (br, m["top"]):
            try: P.append(s.touch(q, V(.40, C[1] + y, z), (-1, 0, 0), ("chest", "spine"), .42))
            except AssertionError: pass
        return max(P, key=lambda p: p[0])
    for z in (1, -1): Q = [front(y, w * z) for y, w in ((.125, .076), (.070, .066), (.0, .044), (-.09, .012))]; [s.limb(a, b, r0, r1, dk, "chest", .004, flat=(1.8, 1, 1)) for a, b, r0, r1 in zip(Q, Q[1:], (.013, .021, .020), (.021, .020, .008))]
    tz = -.108; top = lambda x, z=tz: s.touch(m["top"], V(x, C[1] + .45, z), (0, -1, 0), ("chest", "arm_l", "arm_r"), .60) + V(0, .008, 0); back = lambda y, z=tz: s.touch(m["top"], V(-.40, C[1] + y, z), (1, 0, 0), ("chest", "spine"), .42) + V(-.008, 0, 0)
    for z in (.092, -.092): Q, _, _ = s.curve([front(.050, z), front(.100, z), top(.030, z), top(-.030, z), back(.100, z), back(.040, z)], 14); [s.limb(a, b, .013, .013, br, "chest", .006, flat=(1, 1, .40)) for a, b in zip(Q, Q[1:])]
    Q, _, _ = s.curve([front(-.100, tz) + V(.014, 0, 0), front(-.030, tz) + V(.012, 0, 0), front(.040, tz) + V(.012, 0, 0), top(.020), top(-.030), back(.030), back(-.050), back(-.125)], 22)
    [s.limb(a, b, .018, .018, tw, "chest", .006, flat=(1, 1, .46)) for a, b in zip(Q, Q[1:])]
    far = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(Q, axis=0), axis=1))])
    for a in np.arange(.016, far[-1], .042):            # red stripes, evenly along the cloth
        P0, P1 = (V(*[np.interp(a + e, far, Q[:, i]) for i in range(3)]) for e in (-.006, .006)); o = np.cross(P1 - P0, V(0, 0, 1)); o /= np.linalg.norm(o); q = (P0 + P1) / 2; o = o * np.sign((q - C) @ o); s.limb(q + o * .0165 + V(0, 0, -.031), q + o * .0165 + V(0, 0, .031), .0085, .0085, red, "chest", .002)
    def sew(u, y): return s.touch(ap, V(.60, H[1] + y, -u), (-1, 0, 0), "hips", .56)
    E = [sew(u, -.335) for u in (-.042, -.014, .014, .042)]; L = [sew(u, -.372) for u in (-.030, 0, .030)]
    [s.limb(a, b, .0125, .0125, tw, "skirt_f", .004, flat=(1.4, 1, 1)) for P0 in (E, L) for a, b in zip(P0, P0[1:])]; s.limb(sew(-.014, -.352), sew(.014, -.352), .018, .018, tw, "skirt_f", .004, flat=(2, 1, 1))
    for W, r in (([(.044, -.338), (.066, -.342), (.064, -.362), (.036, -.368)], .0058), ([(-.054, -.398), (-.027, -.401), (0, -.402), (.027, -.401), (.054, -.398)], .0085), ([(-.016, -.312), (-.026, -.294), (-.010, -.276), (-.020, -.256)], .0055), ([(.016, -.312), (.006, -.294), (.022, -.276), (.012, -.256)], .0055)): P0 = [sew(*w) for w in W]; [s.limb(a, b, r, r, tw, "skirt_f", .002) for a, b in zip(P0, P0[1:])]
    # hair up, held by a coffee spoon
    s.ball(c + V(-.034, .042, 0), V(.118, .112, .106), hr, "head", .03); s.limb(c + V(.075, .092, .045), c + V(-.02, .125, -.05), .036, .040, hr, "head", .03); s.ball(c + V(-.110, .150, 0), V(.082, .076, .082), hr, "hair", .016); [s.ball(c + V(-.110 + .055 * np.cos(a), .150 + .055 * np.sin(a), .045 * np.cos(2 * a)), V(.040, .040, .040), hr, "hair", .012) for a in np.linspace(0, 6.28, 7)[:-1]]; s.limb(c + V(-.20, .23, .09), c + V(-.02, .08, -.09), .0075, .0075, gd, "hair"); s.ball(c + V(-.215, .243, .100), V(.026, .032, .018), gd, "hair")
    s.lock([c + V(.090, .086, .020), c + V(.112, .060, .054), c + V(.088, .020, .092), c + V(.066, -.022, .108), c + V(.078, -.046, .112)], .017, hr, "head", turns=1.6)          # the one curl that never stays up
    for z in (1, -1): s.ring(c + V(-.004, -.062, .100 * z), .015, .0042, gd, "head", R=rot(X, 90))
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
    m = basics(s, (.80, .57, .45), (.96, .95, .92), (.95, .94, .91), (.07, .06, .07), lips=(.70, .20, .18), iris=(.20, .13, .07), nose=.7, brow=1.0, ears=False, eye=1.10, grin=1.0, bootkw=dict(top=.05, big=1.18), jaw=1.02, wide=1.08, long=1.05, chin=1.30, cheek=1.1, mouth=1.15, left="pinch")
    msk, red, rope, wd, st, skin2, gd, hat = s.mat((.105, .075, .070), LEATHER, rough=.36), s.mat((.78, .08, .09), CLOTH), s.mat((.13, .11, .12), CLOTH), s.mat((.56, .37, .20), WOOD), s.mat(STEEL, METAL), s.mat((.93, .84, .68), LEATHER, rough=.6), s.mat(GOLD, METAL), s.mat((.95, .94, .90), CLOTH)
    s.torso(m["top"], chest=(.185, .195, .245), waist=(.185, .160, .225), hips=(.180, .130, .220), belly=1.38); s.arms(m["top"], r=(.080, .070, .064, .052)); c = J["head"] + V(.012, .115, 0) * 1.03
    # smock down to the knee, sleeves a size too big, trousers two
    s.lathe(H + V(0, -.36, 0), [(0, .345), (.16, .310), (.36, .262), (.50, .235)], m["top"], "hips", thick=.016, folds=11, amp=.036, squash=(.98, 1.04), bone2=["skirt_f"]); belt(s, rope, None, y=-.015, r=.314, sq=(.98, 1.03)); s.limb(H + V(.318, -.02, .05), H + V(.345, -.24, .08), .018, .014, rope, "skirt_f"); s.ball(H + V(.347, -.26, .08), V(.024, .034, .024), rope, "skirt_f")
    for q, z in SIDES:
        e, w = J["fore_" + q], J["hand_" + q]; d = (w - e) / np.linalg.norm(w - e); u = np.cross(d, V(1, 0, 0)); u /= np.linalg.norm(u); R = np.stack([np.cross(-d, u), -d, u], 1); s.lathe(w + d * .0, [(0, .128), (.10, .112), (.24, .092)], m["top"], "fore_" + q, R=R, thick=.014, folds=6, amp=.018); s.ball(J["arm_" + q] + V(0, .01, .03 * z), V(.135, .110, .130), m["top"], "arm_" + q, .05)
        k, f = J["shin_" + q], J["foot_" + q]; s.lathe(f + V(0, .05, 0), [(0, .125), (.12, .118), (.34, .112)], m["pants"], "shin_" + q, folds=7, amp=.016)
    [s.ball(J["spine"] + V(.225 - .012 * abs(i - 1) ** 2, .20 - i * .105, 0), V(.018, .026, .026), red, "spine", .003) for i in range(4)]
    s.lathe(n + V(-.005, -.075, 0), [(0, .200), (.03, .205), (.06, .115)], hat, "chest", thick=.014, folds=12, amp=.026); s.lathe(n + V(0, -.03, 0), [(0, .112), (.05, .100)], red, "neck", thick=.016)
    # half mask with a beak, black cap, a white hat like a sugar loaf
    def half(p):                                        # forehead, nose and cheeks; the eyes look out, and the mouth has work to do
        x, y, z = p[:, 0], p[:, 1], np.abs(p[:, 2]); eye = 1 - np.hypot((y - .005) / .0185, (z - .0355) / .0255); mouth = 1 - np.hypot((y + .092) / .050, z / .050)
        return np.maximum.reduce([y - .100, -.056 - y, z - .100, .012 - x, eye * .018, mouth * .040])
    s.mask(msk, m["skin"], half, (0, -.07, -.12), (.17, .11, .12), off=.005, thick=.0055)
    for z in (1, -1): Q = [c + V(.119, .030, .010 * z), c + V(.121, .041, .034 * z), c + V(.103, .034, .064 * z), c + V(.088, .010, .074 * z)]; [s.limb(Q[i], Q[i + 1], (.011, .013, .011)[i], (.013, .011, .005)[i], msk, "head", .010) for i in range(3)]
    for i in range(3): [s.limb(c + V(.121 - .006 * i, .058 + .014 * i, 0), c + V(.104 - .006 * i, .060 + .016 * i, .046 * z), .0050, .0030, msk, "head", .005) for z in (1, -1)]
    P = [c + V(.112, .024, 0), c + V(.150, .022, 0), c + V(.180, -.004, 0), c + V(.178, -.038, 0)]; [s.limb(P[i], P[i + 1], (.017, .023, .020)[i], (.023, .020, .008)[i], msk, "head", .012) for i in range(3)]; s.ball(c + V(.118, .066, .026), .0095, msk, "head", .003)
    s.ball(c + V(-.044, .030, 0), V(.110, .108, .112), msk, "head", .02); hc = c + V(-.030, .085, 0); R = rot(Z, 13); s.lathe(hc, [(-.02, .148), (.05, .150), (.20, .128), (.34, .088), (.42, .045), (.44, .012)], hat, "head", R=R); s.ring(hc + R @ V(0, -.008, 0), .142, .020, hat, "head", R=R)
    # drum on the hip, ladle over the shoulder
    D = H + V(-.02, -.04, -.345); R = rot(X, 78); s.lathe(D, [(-.050, .200), (.050, .200)], wd, "hips", R=R, thick=.014); s.lathe(D, [(-.046, .188), (-.036, .188)], skin2, "hips", R=R); [s.lathe(D + R @ V(np.cos(a) * .206, 0, np.sin(a) * .206), [(-.018, .024), (-.010, .026), (.010, .026), (.018, .024)], gd, "hips", R=R) for a in np.linspace(0, 6.28, 9)[:-1]]; [s.ring(D + R @ V(0, y, 0), .204, .008, red, "hips", R=R) for y in (-.045, .045)]; s.limb(D + V(0, .19, .02), J["arm_r"] + V(-.02, .10, -.08), .014, .014, red, "chest")
    g = grip(s); u = V(.95, .30, 0); u /= np.linalg.norm(u); s.limb(g - u * .42, g + u * .62, .024, .028, wd, "prop"); C = g + u * .80; s.ball(C, V(.205, .150, .205), st, "prop"); s.ball(C + V(-.03, .095, 0), V(.182, .140, .182), st, "prop", .01, cut=True); s.ring(C + V(-.012, .040, 0), .196, .013, gd, "prop", R=rot(Z, 14)); s.ball(g - u * .44, .036, red, "prop"); s.limb(g + u * .56, g + u * .66, .034, .040, gd, "prop"); return s

def band(s, c, m, bone="head", r=.116, y=.06, tilt=-8): s.lathe(c + V(-.012, y, 0), [(-.018, r), (.018, r - .003)], m, bone, thick=.011, R=rot(Z, tilt), squash=(1.0, .95))
def lemon(s, c, r, bone, m, leaf=None, tip=V(0, 1, 0)):
    s.ball(c, V(r, r, r), m, bone, .02); s.limb(c + tip * r * .8, c + tip * r * 1.38, r * .42, r * .14, m, bone, r * .35); s.limb(c - tip * r * .8, c - tip * r * 1.16, r * .30, r * .12, m, bone, r * .3)
    if leaf is not None: s.ball(c - tip * r * 1.1 + V(r * .5, 0, 0), V(r * .55, r * .07, r * .26), leaf, bone, .003, rot(Z, 24))

def totonno():
    s = Sculpt(height=1.92, shoulder=.290, hip=.135, arm=1.55, leg=1.35, spread=38, head=1.02); J = s.joints; H = J["hips"]; n = J["neck"]
    m = basics(s, (.78, .53, .39), (.93, .91, .85), (.20, .34, .58), (.36, .22, .13), lips=(.60, .31, .26), iris=(.26, .17, .09), brow=1.45, nose=1.45, jaw=1.45, grin=1.0, kind="broad", wide=1.08, long=1.12, chin=1.6, gap=1.05, lid=(.86, -5, .06), skew=-.8, mouth=1.12, stick=1.7, left="thumb", hand=dict(big=1.10))
    dn, st, cap, hr, wd, wd2, iv, bk, gd, rug, rd, cr = m["pants"], s.mat((.80, .16, .12), CLOTH), s.mat((.42, .36, .30), CLOTH), s.mat((.09, .06, .05), HAIR), s.mat((.42, .17, .08), WOOD, rough=.25), s.mat((.27, .10, .05), WOOD, rough=.25), s.mat((.97, .95, .88), LEATHER, rough=.2), s.mat(INK, LEATHER, rough=.2), s.mat(GOLD, METAL), s.mat((.46, .06, .08), CLOTH, rough=.95), s.mat((.93, .74, .36), CLOTH), s.mat((.16, .28, .48), CLOTH)
    s.torso(m["top"], chest=(.175, .200, .245), waist=(.155, .15, .195), hips=(.155, .125, .195), belly=1.05); s.arms(m["skin"]); c = J["head"] + V(.012, .112, 0) * 1.02; s.stripe = (m["top"], (.62, .13, .12))
    for q, z in SIDES: sleeve(s, q, m["top"], .42, .118, .112, m["top"])
    # dungarees with a bib and brass buttons, one knee patched
    s.ball(H + V(0, -.02, 0), V(.182, .160, .218), dn, "hips", .05); s.ball(J["spine"] + V(.020, -.01, 0), V(.188, .135, .222), dn, "spine", .05); s.sheet(J["chest"] * V(0, 1, 0), [(-.20, .185), (-.10, .150), (.06, .125), (.080, .112)], dn, "chest", m["top"], off=.017); s.slab(J["chest"] + V(.206, -.025, 0), V(.010, .045, .062), cr, "chest", bevel=.008)
    for z in (1, -1): s.sheet(J["chest"] * V(0, 1, 0) + V(0, 0, .098 * z), [(.03, .024), (.30, .024)], dn, "chest", m["top"], off=.019); s.ball(J["chest"] + V(.200, .050, .098 * z), V(.016, .020, .020), gd, "chest", .002)
    s.slab(J["shin_l"] + V(.092, .150, 0), V(.014, .055, .050), st, "leg_l", R=rot(X, 12), bevel=.012); belt(s, m["boot"], gd, y=.035, r=.200, sq=(.90, 1.06))
    # neckerchief, flat cap, jaw that has not seen a razor since Tuesday
    s.lathe(n + V(.01, -.06, 0), [(0, .140), (.05, .118), (.08, .108)], st, "chest", thick=.017, folds=5, amp=.01); s.ball(n + V(.142, -.070, 0), V(.028, .026, .032), st, "chest", .01); s.ball(c + V(-.040, .010, 0), V(.106, .090, .104), hr, "head", .03); [s.limb(c + V(.01, .03, .098 * z), c + V(.040, -.060, .096 * z), .031, .014, hr, "head", .02, flat=(1, 1, 2.3)) or s.limb(c + V(.116, .040, .014 * z), c + V(.086, .044, .074 * z), .017, .010, hr, "head", .006) for z in (1, -1)]
    gz = s.mat((.34, .30, .27), HAIR)          # whiskers from ear to ear round the jaw, going grey, and a bare lip
    W = lambda z: [c + V(.020, -.030, .098 * z), c + V(.026, -.078, .092 * z), c + V(.050, -.122, .064 * z), c + V(.082, -.148, .024 * z), c + V(.086, -.152, 0)]; [s.limb(a, b, r0, r1, gz, "head", .012) for z in (1, -1) for a, b, r0, r1 in zip(W(z), W(z)[1:], (.018, .026, .029, .031), (.026, .029, .031, .032))]
    s.ball(c + V(-.012, .100, 0), V(.142, .050, .132), cap, "head", .03, rot(Z, -8)); s.ball(c + V(.120, .066, 0), V(.075, .016, .088), cap, "head", .02, rot(Z, -14)); s.ball(c + V(-.01, .150, 0), V(.018, .012, .018), cap, "head", .004)
    # the piano. It is always the fourth floor
    b = J["chest"] + V(-.37, .04, 0); s.slab(b, V(.155, .400, .430), wd, "chest", bevel=.022); s.slab(b + V(-.015, .418, 0), V(.185, .022, .460), wd2, "chest", bevel=.014); s.slab(b + V(0, -.400, 0), V(.175, .030, .445), wd2, "chest", bevel=.014); s.slab(b + V(-.215, -.045, 0), V(.085, .028, .415), wd2, "chest", bevel=.012); s.slab(b + V(-.222, -.008, 0), V(.066, .012, .385), iv, "chest", bevel=.004)
    [s.slab(b + V(-.200, .010, -.340 + i * .0523), V(.040, .010, .013), bk, "chest", bevel=.003) for i in range(14) if i % 7 not in (2, 6)]; [s.slab(b + V(-.158, .215, .205 * z), V(.010, .130, .165), wd2, "chest", bevel=.010) or s.ring(b + V(-.172, .215, .205 * z), .070, .007, gd, "chest", R=rot(Z, 90)) or s.limb(b + V(-.200, -.075, .375 * z), b + V(-.190, -.380, .375 * z), .030, .022, wd2, "chest") or s.limb(b + V(-.17, .25, .395 * z), b + V(-.24, .27, .395 * z), .009, .009, gd, "chest") or s.limb(b + V(-.245, .26, .395 * z), b + V(-.245, .37, .395 * z), .022, .020, iv, "chest") for z in (1, -1)]; [s.ball(b + V(-.17, -.330, .045 * i), V(.040, .010, .016), gd, "chest", .002) for i in (-1, 0, 1)]
    for q, z in SIDES: s.limb(J["arm_" + q] + V(.07, .095, -.07 * z), b + V(.12, .24, .20 * z), .028, .028, m["boot"], "chest"); s.limb(J["arm_" + q] + V(.07, .095, -.07 * z), J["spine"] + V(.03, .03, .205 * z), .022, .022, m["boot"], "chest"); s.limb(J["spine"] + V(.03, .03, .205 * z), b + V(.10, -.30, .26 * z), .022, .022, m["boot"], "chest")
    # a rolled carpet, tasselled at both ends
    g = grip(s); u = V(.95, .30, 0); u /= np.linalg.norm(u); R = rot(Z, 17.5 - 90); s.limb(g - u * .42, g + u * 1.02, .070, .088, rug, "prop", 0); [s.ring(g + u * f, r, .012, rd, "prop", R=R) for f, r in ((-.36, .070), (-.20, .073), (.30, .080), (.62, .084), (.94, .088))]; w = np.cross(u, V(0, 0, 1)); [s.ring(g + u * 1.035, r, .010, rd if i % 2 else rug, "prop", R=R) for i, r in enumerate((.070, .045, .020))]
    [s.limb(g + u * e + (w * np.cos(a) + V(0, 0, np.sin(a))) * .078, g + u * (e + .10 * d) + (w * np.cos(a) + V(0, 0, np.sin(a))) * .096, .011, .006, rd, "prop", .002) for a in np.linspace(0, 6.28, 13)[:-1] for e, d in ((1.0, 1), (-.42, -1))]; [s.slab(g + u * f + w * .080 * k, V(.052, .008, .030), rd, "prop", R=rot(Z, 17.5), bevel=.004) for f in (.46, .78) for k in (1, -1)]; return s

def munaciello():
    s = Sculpt(height=1.50, shoulder=.185, hip=.095, arm=1.05, leg=1.02, legs=.80, spread=44, head=1.40); J = s.joints; H = J["hips"]; n = J["neck"]
    m = basics(s, (.62, .47, .42), (.42, .25, .15), (.24, .15, .10), (.12, .09, .09), lips=(.42, .22, .22), iris=(1.0, .80, .25), nose=1.5, jaw=.92, brow=1.4, eye=1.35, grin=0.9)
    hb, dk, rope, si, ir, ey, wh, gd = m["top"], s.mat((.26, .15, .09), CLOTH), s.mat((.90, .82, .62), CLOTH), s.mat((.82, .84, .90), METAL, rough=.18), s.mat((.40, .36, .34), METAL, rough=.35), s.mat((1.0, .82, .28), GLOW, glow=5.0), s.mat((.93, .92, .90), HAIR), s.mat(GOLD, METAL)
    s.torso(hb, chest=(.140, .155, .175), waist=(.150, .125, .168), hips=(.155, .11, .172), belly=1.0); s.arms(hb, r=(.082, .070, .066, .058)); c = J["head"] + V(.012, .112, 0) * 1.42 * .80
    # a habit two sizes too big, patched, tied with rope
    s.lathe(H + V(0, -.46, 0), [(0, .315), (.16, .268), (.34, .205), (.46, .165), (.52, .140)], hb, "hips", thick=.014, folds=9, amp=.034, bone2=["skirt_f"]); s.slab(H + V(.235, -.24, .09), V(.012, .048, .044), dk, "skirt_f", R=rot(X, 14), bevel=.010); s.ring(H + V(0, .050, 0), .158, .020, rope, "hips", squash=(.96, 1.05)); s.ring(H + V(0, .018, 0), .162, .018, rope, "hips", squash=(.96, 1.05)); s.limb(H + V(.150, .03, -.05), H + V(.215, -.26, -.08), .016, .016, rope, "skirt_f"); [s.ball(H + V(.150 + .022 * i, .03 - .095 * i, -.05 - .01 * i), .027, rope, "skirt_f", .004) for i in range(4)]
    # the hood: huge, pointed, with two lit eyes in it
    s.lathe(n + V(-.01, -.10, 0), [(0, .225), (.07, .200), (.14, .135), (.17, .110)], dk, "chest", thick=.020, folds=6, amp=.014, squash=(1.0, 1.08)); s.lathe(c + V(-.052, -.115, 0), [(0, .125), (.06, .158), (.15, .176), (.24, .160), (.30, .112), (.335, .05)], hb, "head", thick=.018, R=rot(Z, -10), squash=(1.05, 1.0), open_front=.92); P = [c + V(-.05, .185, 0), c + V(-.19, .230, 0), c + V(-.30, .185, .01), c + V(-.36, .085, .02)]
    [s.limb(P[i], P[i + 1], r0, r1, hb, "head" if i == 0 else "hair", .04) for i, (r0, r1) in enumerate(((.105, .072), (.072, .042), (.042, .016)))]; s.ball(P[3], .024, si, "hair", .004); s.ball(c + V(-.075, .03, 0), V(.128, .150, .130), dk, "head", .03); [s.ball(c + V(.112, .004, .044 * z), V(.020, .024, .021), ey, "head", .002) for z in (1, -1)]
    [s.limb(c + V(.118, .046, .014 * z), c + V(.094, .064, .082 * z), .018, .009, wh, "head", .006) for z in (1, -1)]; [s.limb(c + V(.075, -.095, .03 * k), c + V(.105 - .01 * abs(k), -.235 + .025 * abs(k), .022 * k), .032, .006, wh, "head", .02) for k in (-2, -1, 0, 1, 2)]; s.ball(c + V(.082, -.112, 0), V(.036, .034, .058), wh, "head", .02)
    # silver buckles, as everybody who has seen him agrees
    for q, z in SIDES: f = J["foot_" + q]; s.slab(f + V(.105, .010, 0), V(.014, .030, .046), si, "foot_" + q, R=rot(Z, -30), bevel=.006); s.limb(f + V(.17, -.05, 0), f + V(.245, .015, 0), .034, .012, m["boot"], "foot_" + q, .03); e, w = J["fore_" + q], J["hand_" + q]; d = (w - e) / np.linalg.norm(w - e); u = np.cross(d, V(1, 0, 0)); u /= np.linalg.norm(u); s.lathe(w - d * .03, [(0, .100), (.10, .076), (.18, .060)], hb, "fore_" + q, R=np.stack([np.cross(-d, u), -d, u], 1), thick=.012, folds=5, amp=.012)
    # purse of other people's small change
    p = H + V(-.03, -.09, .205); s.ball(p, V(.062, .070, .055), dk, "hips", .02); s.ring(p + V(0, .058, 0), .030, .010, rope, "hips"); [s.ball(p + V(.03 * np.cos(a), .074, .03 * np.sin(a)), V(.024, .008, .024), gd, "hips", .001, rot(X, 30 * np.cos(a))) for a in (0, 2.1, 4.2)]
    # a house key in each hand, both of them yours
    for q, bone in (("r", "prop"), ("l", "hand_l")):
        g = grip(s, q); u = V(.97, .24, 0); u /= np.linalg.norm(u); w = V(-u[1], u[0], 0); R = rot(Z, np.degrees(np.arctan2(u[1], u[0])) - 90); s.limb(g - u * .06, g + u * .50, .021, .019, ir, bone, 0); [s.ring(g + u * f, .024, .009, ir, bone, R=R) for f in (.06, .11, .34)]; s.ring(g - u * .145, .070, .018, ir, bone, R=rot(X, 90)); [s.ring(g - u * .145 + V(0, 0, 0) + (u * np.cos(a) + w * np.sin(a)) * .040, .026, .009, ir, bone, R=rot(X, 90)) for a in (0, 2.1, 4.2)]
        s.slab(g + u * .44 - w * .070, V(.048, .070, .013), ir, bone, R=np.stack([u, w, V(0, 0, 1)], 1), bevel=.004); [s.slab(g + u * (.44 + o) - w * .155, V(.013, .030, .013), ir, bone, R=np.stack([u, w, V(0, 0, 1)], 1), bevel=.003) for o in (-.034, 0, .034)]
    return s

def assunta():
    s = Sculpt(height=1.70, shoulder=.190, hip=.105, arm=1.02, leg=.78, spread=42, head=1.12); J = s.joints; H = J["hips"]; n = J["neck"]
    m = basics(s, (.70, .48, .36), (.44, .12, .38), (.14, .10, .14), (.16, .07, .10), lips=(.74, .12, .16), iris=(.20, .46, .34), brow=1.1, eye=1.15, old=1, brows=(.10, .08, .09), lash=True, arch=1.0, nose=1.35, jaw=1.16, smile=.55, kind="hook", wide=1.12, long=.96, chin=1.1, cheek=1.35, gap=1.06, lid=(.78, 6, .16), quirk=1.0, skew=-.7, fold=1.2, bags=.8, mouth=.95, left="horns")
    sh, gd, hr, rd, grn, wd, wh, blu, blk, sk, fr = s.mat((.10, .36, .36), CLOTH), s.mat(GOLD, METAL), s.mat((.16, .14, .17), HAIR), s.mat((.74, .02, .03), LEATHER, rough=.10, glow=.05), s.mat((.14, .46, .22), CLOTH), s.mat((.30, .17, .10), WOOD), s.mat((.97, .96, .93), LEATHER, rough=.15, glow=.3), s.mat((.10, .36, .86), LEATHER, rough=.1, glow=.6), s.mat(INK, LEATHER, rough=.1), s.mat((.58, .16, .46), CLOTH), s.mat((.95, .68, .20), CLOTH)
    s.torso(m["top"], chest=(.135, .165, .175), waist=(.125, .125, .150), hips=(.140, .105, .165), belly=.7); s.arms(m["top"], r=(.078, .066, .062, .050)); c = J["head"] + V(.012, .112, 0) * 1.09
    s.stars = sh      # printed on the shawl and the overskirt
    # three skirts, one over the other, and a fringed shawl
    s.lathe(H + V(0, -.72, 0), [(0, .390), (.25, .330), (.55, .235), (.76, .170)], sk, "hips", thick=.012, folds=10, amp=.044, bone2=["skirt_f"]); s.lathe(H + V(0, -.50, 0), [(0, .345), (.25, .272), (.54, .182)], sh, "hips", thick=.012, folds=8, amp=.040, bone2=["skirt_f"], seed=1.4); s.ring(H + V(0, -.70, 0), .392, .010, gd, "skirt_f"); s.ring(H + V(0, .055, 0), .166, .030, fr, "hips", squash=(.95, 1.05)); s.ball(H + V(.06, .03, .170), V(.045, .045, .030), fr, "hips", .01); [s.limb(H + V(.06, .02, .185), H + V(.06 + .06 * k, -.24, .235), .026, .034, fr, "skirt_f", .01, flat=(1, 1, 2)) for k in (0, 1)]
    s.lathe(n + V(-.01, -.27, 0), [(0, .285), (.12, .250), (.23, .160), (.30, .108)], sh, "chest", thick=.014, folds=7, amp=.018, squash=(.90, 1.14)); [s.limb(n + V(-.01 + .275 * .92 * np.cos(a), -.27, .275 * 1.16 * np.sin(a)), n + V(-.01 + .285 * .92 * np.cos(a), -.375, .285 * 1.16 * np.sin(a)), .012, .007, fr, "chest", .002) for a in np.linspace(0, 6.28, 25)[:-1]]
    # headscarf with coins, big hoops, white streak
    s.ball(c + V(-.036, .032, 0), V(.120, .112, .110), hr, "head", .03); s.ball(c + V(-.032, .066, 0), V(.128, .096, .120), fr, "head", .02, rot(Z, 14)); s.limb(c + V(-.13, .02, 0), c + V(-.24, -.10, .03), .050, .040, fr, "hair", .03, flat=(1, 1, 1.4)); s.limb(c + V(-.24, -.10, .03), c + V(-.27, -.25, .05), .040, .014, fr, "hair", .03); [s.ball(c + V(.103 * np.cos(a) - .006, .070 - .012 * np.cos(a), .112 * np.sin(a)), V(.010, .017, .015), gd, "head", .001) for a in np.linspace(-1.35, 1.35, 9)]
    [s.lock([c + V(.058, .046, .090 * z), c + V(.052, -.020, .112 * z), c + V(.020, -.090, .118 * z), c + V(.030, -.150, .122 * z), c + V(.052, -.205, .116 * z)], .034, hr, "head", turns=.8, strands=4) or s.ring(c + V(.023, -.112, .120 * z), .037, .0095, gd, "head") for z in (1, -1)]; s.lock([c + V(.084, .054, .060), c + V(.080, -.020, .118), c + V(.050, -.090, .136), c + V(.060, -.150, .138)], .012, wh, "head", strands=2)
    # beads, and every charm ever made
    [s.ball(n + V(.02 + .165 * np.cos(a), -.115 - .055 * np.cos(a), .150 * np.sin(a)), .017, blu if i % 3 == 0 else gd, "chest", .001) for i, a in enumerate(np.linspace(-1.5, 1.5, 15))]; o = n + V(.200, -.235, 0); s.limb(o + V(0, .045, 0), o + V(.012, -.03, .012), .022, .017, rd, "chest", .01); s.limb(o + V(.012, -.03, .012), o + V(.004, -.095, -.012), .017, .003, rd, "chest", .01); s.lathe(o + V(0, .04, 0), [(0, .026), (.026, .022)], gd, "chest")
    for q, z in SIDES: e, w = J["fore_" + q], J["hand_" + q]; [s.ring(e + (w - e) * f, .052 - .004 * i, .008, gd, "fore_" + q, R=rot(X, -40 * z)) for i, f in enumerate((.72, .82, .92))]
    # the eye that floats about on its own and has opinions
    for i in range(5): t = i * 2 * np.pi / 5; p = V(np.cos(t) * .60, 1.02 + .13 * np.sin(i * 2.4), np.sin(t) * .60); R = rot(Y, -np.degrees(t)); f = (i % 2 == 0); s.ball(p, .064, wh, "float", 0) if f else (s.limb(p + V(0, .08, 0), p + V(.02, 0, .01), .034, .026, rd, "float", .02), s.limb(p + V(.02, 0, .01), p + V(0, -.12, -.02), .026, .003, rd, "float", .02), s.lathe(p + V(0, .075, 0), [(0, .040), (.035, .034)], gd, "float")); f and [s.ball(p + R @ V(q, 0, 0), V(.020, r, r), M, "float", 0, R) for q, r, M in ((.048, .036, blu), (.056, .017, blk))]
    # a horn of red coral as long as an arm, on a stick
    g = grip(s); s.limb(g + V(0, -.80, 0), g + V(0, .54, 0), .022, .025, wd, "prop"); s.ball(g + V(0, -.81, 0), V(.030, .036, .030), gd, "prop"); [s.ring(g + V(0, y, 0), .028, .009, gd, "prop") for y in (-.16, .12, .40)]; T = g + V(0, .56, 0); s.lathe(T, [(-.03, .050), (.02, .088), (.08, .092), (.10, .080)], gd, "prop"); s.ball(T + V(0, .095, 0), V(.080, .026, .080), gd, "prop"); P = [T + V(0, .09, 0), T + V(.035, .22, 0), T + V(.030, .36, 0), T + V(-.035, .48, 0), T + V(-.12, .555, 0)]
    [s.limb(P[i], P[i + 1], r0, r1, rd, "prop", .03) for i, (r0, r1) in enumerate(((.074, .066), (.066, .050), (.050, .030), (.030, .006)))]; [s.limb(T + V(.075 * np.cos(a), .0, .075 * np.sin(a)), T + V(.095 * np.cos(a), -.15, .095 * np.sin(a)), .009, .009, (rd, fr, sh)[i % 3], "prop", .002) or s.ball(T + V(.095 * np.cos(a), -.16, .095 * np.sin(a)), V(.016, .024, .016), gd, "prop", .001) for i, a in enumerate(np.linspace(0, 6.28, 7)[:-1])]; return s

def mimi():
    s = Sculpt(height=1.88, shoulder=.198, hip=.098, arm=.94, leg=.94, spread=42, head=1.04); J = s.joints; H = J["hips"]; n = J["neck"]
    m = basics(s, (.80, .57, .43), (.97, .96, .92), (.12, .13, .20), (.06, .05, .06), bootkw=dict(top=.05), lips=(.62, .28, .26), iris=(.26, .16, .08), brows=(.05, .035, .03), nose=1.0, jaw=1.10, grin=.55, arch=.5, wide=.96, long=1.05, chin=1.2, cheek=1.0, gap=.98, lid=(.72, 2, .20), skew=.9, quirk=-1.0, lash=True, hand=dict(slim=.88))
    jk, sa, hr, gd, blk, wd, wd2, st, ros, grn, cr = s.mat((.52, .72, .86), CLOTH), s.mat((.80, .10, .14), CLOTH), s.mat((.05, .035, .03), HAIR, rough=.22), s.mat(GOLD, METAL), s.mat(INK, LEATHER, rough=.12), s.mat((.93, .62, .28), WOOD, rough=.16), s.mat((.36, .14, .07), WOOD, rough=.18), s.mat((.90, .90, .92), METAL, rough=.15), s.mat((.86, .08, .12), CLOTH), s.mat((.13, .42, .14), CLOTH), s.mat((.98, .95, .86), CLOTH)
    s.torso(m["top"], chest=(.124, .165, .172), waist=(.098, .118, .126), hips=(.110, .10, .138)); s.arms(jk, r=(.076, .064, .060, .050)); c = J["head"] + V(.012, .112, 0) * 1.02
    # pale jacket, wide lapels, sash, rose
    s.lathe(H + V(-.012, -.17, 0), [(0, .215), (.18, .180), (.34, .160), (.50, .182), (.60, .188), (.70, .150)], jk, "spine", thick=.014, folds=4, amp=.012, squash=(.90, 1.08), open_front=.40); s.ball(J["arm_r"] + V(0, .012, -.02), V(.092, .075, .088), jk, "chest", .03); s.ball(J["arm_l"] + V(0, .012, .02), V(.092, .075, .088), jk, "chest", .03)
    nv = s.mat((.10, .13, .30), CLOTH, rough=.30); on = lambda y, z: s.touch(jk, V(.31, y, z), (-1, 0, 0), "spine", .32); y0 = H[1]                # satin, and somebody's mother's embroidery
    for z in (1, -1): s.limb(n + V(-.030, -.045, .070 * z), J["arm_" + ("r" if z > 0 else "l")] + V(0, .030, -.03 * z), .052, .066, jk, "chest", .03)          # the coat closes over the shoulders
    for z in (1, -1):
        L = [n + V(-.055, .020, .066 * z), n + V(.025, -.020, .088 * z), on(y0 + .515, .092 * z) + V(.010, .012, 0), on(y0 + .46, .098 * z), on(y0 + .36, .104 * z), on(y0 + .24, .084 * z), on(y0 + .13, .080 * z)]; r = (.022, .027, .031, .034, .038, .026, .010)
        [s.limb(L[i], L[i + 1], r[i], r[i + 1], nv, "chest" if i < 3 else "spine", .012, flat=(1.9, 1, 1)) for i in range(6)]; s.limb(L[4] + V(.006, .020, .020 * z), L[4] + V(.002, .034, .052 * z), .012, .003, nv, "spine", .006)
        [s.ball(on(y0 + y, .088 * z) + V(.004, 0, 0), V(.010, .013, .013), gd, "spine", .002) for y in (.07, -.01)]
        for y, w, k in ((.02, .150, 1.0), (-.08, .115, 1.1), (-.10, .175, .85)):                    # notes in gold thread, two of them in tune
            q = on(y0 + y, w * z) + V(.002, 0, 0); s.ball(q, V(.008, .012, .016) * k, gd, "spine", .002, rot(X, 25)); s.limb(q + V(0, .002, -.013) * k, q + V(0, .060, -.013) * k, .0042, .0042, gd, "spine", .002); s.limb(q + V(0, .060, -.013) * k, q + V(0, .040, -.034) * k, .0055, .003, gd, "spine", .002)
        t, k = J["leg_" + ("r" if z > 0 else "l")], J["shin_" + ("r" if z > 0 else "l")]; f = J["foot_" + ("r" if z > 0 else "l")]; q = "r" if z > 0 else "l"
        s.limb(t + V(0, -.12, .078 * z), k + V(0, 0, .058 * z), .011, .010, jk, "leg_" + q, .003, flat=(.8, 1, 1.6)); s.limb(k + V(0, 0, .058 * z), f + V(0, .12, .044 * z), .010, .009, jk, "shin_" + q, .003, flat=(.8, 1, 1.6))
        e, w = J["fore_" + q], J["hand_" + q]; d = (w - e) / np.linalg.norm(w - e); u = np.cross(d, V(1, 0, 0)); u /= np.linalg.norm(u); R = np.stack([np.cross(-d, u), -d, u], 1)
        s.ring(w + d * .022, .042, .013, cr, "fore_" + q, .004, R); s.lathe(w - d * .075, [(-.024, .062), (.024, .060)], nv, "fore_" + q, R=R, thick=.008); s.ball(w - d * .012 + R @ V(.052, 0, .02), .010, gd, "fore_" + q, .002)
    for i in range(7):                                                                          # the shirt front: ruffles, starched
        y = y0 + .485 - .046 * i; Q = [s.touch(m["top"], V(.36, y - .010 * abs(k), .021 * k), (-1, 0, 0), "chest" if y > J["chest"][1] - .06 else "spine", .40) + V(.006 + .007 * (k % 2), 0, 0) for k in (-2, -1, 0, 1, 2)]
        [s.limb(Q[k], Q[k + 1], .012, .012, cr, "chest" if i < 3 else "spine", .003, flat=(1, .62, 1)) for k in range(4)]
    s.lathe(H + V(0, .0, 0), [(0, .140), (.10, .130)], sa, "hips", thick=.016, squash=(.90, 1.06)); [s.limb(H + V(.02, .05, -.145), H + V(.02 + .07 * k, -.30, -.185), .024, .034, sa, "skirt_b", .01, flat=(1, 1, 2)) for k in (0, 1)]; p = J["chest"] + V(.160, .105, -.085); s.ball(p, .032, ros, "chest", .003); [s.ball(p + V(.012, .026 * np.sin(a), .026 * np.cos(a)), V(.014, .020, .020), ros, "chest", .006) for a in np.arange(0, 6.2, 1.25)]; s.ball(p + V(0, -.040, .01), V(.008, .026, .014), grn, "chest", .003)
    s.ball(n + V(.082, -.026, 0), V(.022, .020, .020), sa, "chest", .005); [s.ball(n + V(.086, -.026, .046 * z), V(.018, .032, .038), sa, "chest", .008, rot(X, 12 * z)) for z in (1, -1)]
    # a quiff that arrives before he does
    s.ball(c + V(-.036, .040, 0), V(.112, .110, .102), hr, "head", .03); P = [c + V(-.02, .110, 0), c + V(.070, .150, .010), c + V(.135, .165, .012), c + V(.150, .118, .012)]; [s.limb(P[i], P[i + 1], r0, r1, hr, "head" if i < 1 else "hair", .04, flat=(1, 1, .72)) for i, (r0, r1) in enumerate(((.060, .062), (.062, .048), (.048, .016)))]
    [s.limb(c + V(.040, .040, .090 * z), c + V(.040, -.030, .092 * z), .020, .012, hr, "head", .015, flat=(1, 1, 2.3)) for z in (1, -1)]; [s.lock([c + V(-.10, .125, .020 * w), c + V(-.01, .168, .034 * w), c + V(.080, .200 - .004 * w * w, .030 * w), c + V(.158, .196 - .005 * w * w, .024 * w + .010), c + V(.190, .150, .018 * w + .012), c + V(.168, .112, .012 * w + .012)], .024, hr, "hair", strands=2, turns=.3, tip=.5, root="head") for w in (-2, -1, 0, 1, 2)]; s.limb(c + V(.120, -.045, .010), c + V(.106, -.050, .042), .009, .004, hr, "head", .004); s.limb(c + V(.120, -.045, -.010), c + V(.106, -.050, -.042), .009, .004, hr, "head", .004); [s.ball(J["foot_" + q] + V(.045, -.012, 0), V(.050, .034, .044), cr, "foot_" + q, .01) for q in "rl"]
    # the mandolin, held like something that goes off
    # the mandolin is sculpted beside the hand, which would vanish inside it; view/rig.gd (_play) hangs it on the chest
    g = grip(s) + V(0, 0, .30); B = g + V(.02, .055, 0); bw = s.mat((.44, .17, .08), WOOD, rough=.14); s.ball(B + V(0, .05, 0), V(.236, .190, .155), bw, "prop", .02); s.ball(B + V(.12, .04, 0), V(.170, .130, .105), bw, "prop", .05); s.slab(B + V(0, .28, 0), V(.40, .200, .30), bw, "prop", cut=True); s.add(lambda q: np.maximum(np.hypot((q[:, 0] - B[0]) / 1.55, q[:, 2] - B[2]) - .152, np.abs(q[:, 1] - B[1] - .085) - .012), B + V(-.26, .06, -.17), B + V(.26, .11, .17), wd, "prop", .004); s.ball(B + V(.035, .098, 0), V(.058, .010, .058), blk, "prop", 0); s.ring(B + V(.035, .099, 0), .062, .008, gd, "prop"); s.ring(B + V(0, .088, 0), .152, .008, cr, "prop", squash=(1.55, 1))
    [s.limb(B + V(.10 + .05 * i, 0, 0) * V(1, 1, 1) + V(-.22, -.03, .0), B + V(-.12 + .05 * i, -.148, 0), .004, .004, cr, "prop", 0) for i in range(0)]; s.slab(B + V(.400, .098, 0), V(.215, .018, .030), wd2, "prop", bevel=.008); [s.slab(B + V(.24 + .055 * i, .118, 0), V(.003, .003, .028), gd, "prop", bevel=.001) for i in range(7)]; s.slab(B + V(.665, .085, 0), V(.068, .016, .050), wd2, "prop", R=rot(Z, -14), bevel=.008); [s.ball(B + V(.63 + .040 * i, .088 - .010 * i, .066 * z), V(.012, .012, .020), cr, "prop", .002) for i in range(3) for z in (1, -1)]
    s.slab(B + V(-.13, .106, 0), V(.010, .012, .050), blk, "prop", bevel=.003); [s.limb(B + V(-.19, .106, z), B + V(.60, .124, z), .0032, .0032, st, "prop", 0) for z in (-.018, -.006, .006, .018)]; s.limb(g + V(.0, .0, 0), g + V(-.02, -.07, 0), .024, .024, wd2, "prop", .02); return s

def sasa():
    s = Sculpt(height=1.72, shoulder=.215, hip=.115, arm=1.12, leg=1.12, spread=42, head=1.12); J = s.joints; H = J["hips"]; n = J["neck"]
    m = basics(s, (.74, .50, .37), (.98, .96, .88), (.95, .94, .90), (.20, .46, .56), lips=(.60, .30, .26), iris=(.24, .40, .28), brows=(.30, .20, .13), nose=1.05, jaw=.86, grin=.85, arch=1.0, kind="button", wide=1.06, long=.90, chin=.80, cheek=1.3, gap=1.08, eye=1.12, lid=(1.12, -4, -.04), mouth=1.2, stick=2.3, left="spread")
    ye, lf, wd, ir, ice, hr, st, aq, wh, gd = s.mat(LEMON, LEATHER, rough=.38), s.mat((.18, .48, .15), CLOTH), s.mat((.60, .40, .21), WOOD), s.mat(IRON, METAL), s.mat((.72, .92, 1.0), LEATHER, rough=.04, glow=.35), s.mat((.36, .22, .13), HAIR), s.mat((.84, .86, .88), METAL, rough=.16), s.mat((.16, .62, .70), CLOTH), s.mat((.97, .96, .93), CLOTH), s.mat(GOLD, METAL)
    s.torso(m["top"], chest=(.142, .172, .192), waist=(.138, .130, .165), hips=(.142, .112, .172), belly=.95); s.arms(m["skin"]); c = J["head"] + V(.012, .112, 0) * 1.09; s.stripe = (m["top"], (.98, .82, .24))
    for q, z in SIDES: sleeve(s, q, m["top"], .72, .090, .086, wh); f, k = J["foot_" + q], J["shin_" + q]; s.ring(k + (f - k) * .10, .078, .018, wh, "shin_" + q, .01)
    # turquoise apron printed with lemons, bow behind
    s.sheet(V(0, H[1], 0), [(.0, .170), (J["chest"][1] - H[1] - .06, .128), (J["chest"][1] - H[1] + .05, .108), (J["chest"][1] - H[1] + .068, .094)], aq, "chest", m["top"]); apron(s, H + V(0, -.40, 0), [(0, .275), (.20, .240), (.42, .182)], aq, wide=1.40, folds=6, amp=.020); belt(s, aq, None, y=.04, r=.180, sq=(.92, 1.0)); s.lemons = aq; [s.ball(H + V(-.185, .055, .062 * z), V(.024, .040, .060), aq, "hips", .01, rot(X, 20 * z)) for z in (1, -1)]
    for z in (1, -1): s.sheet(J["chest"] * V(0, 1, 0) + V(0, 0, .086 * z), [(.03, .019), (.26, .019)], aq, "chest", m["top"], off=.016)
    # straw hat with a lemon and leaves in the band
    hs = s.mat((.92, .78, .46), WOOD, rough=.8); s.ball(c + V(-.036, .016, 0), V(.112, .096, .110), hr, "head", .03); [s.limb(c + V(.02, .03, .100 * z), c + V(.042, -.070, .098 * z), .034, .020, hr, "head", .02, flat=(1, 1, 2.3)) for z in (1, -1)]; [s.ball(c + V(.088 - .10 * abs(t) ** 1.7, .066 + .010 * np.cos(9 * t), .092 * t), V(.026, .024, .024), hr, "head", .008) for t in np.linspace(-.95, .95, 8)]; fr = s.mat((.52, .27, .16), SKIN); [s.ball(s.touch(m["skin"], s.fc + V(.16, y, w * z) * s.fk, (-1, 0, -.12 * z)), .0030 * s.fk, fr, "head", .001) for z in (1, -1) for y, w in ((-.018, .040), (-.026, .054), (-.033, .043), (-.014, .058))]; R = rot(Z, 9); T = c + V(-.014, .074, 0); s.lathe(T, [(-.010, .215), (.008, .205)], hs, "head", R=R); s.lathe(T, [(0, .128), (.075, .118), (.105, .095), (.115, .05)], hs, "head", R=R, k=.02); s.lathe(T, [(.006, .134), (.042, .130)], aq, "head", R=R); lemon(s, T + R @ V(.085, .050, .108), .046, "head", ye, lf, V(.3, .9, .2)); [s.ball(T + R @ V(.085 + .05 * k, .035, .115 - .02 * abs(k)), V(.052, .008, .024), lf, "head", .002, rot(Z, 40 * k)) for k in (-1, 1)]
    # the barrel: ice, water, and more lemons than is reasonable
    b = J["chest"] + V(-.33, -.10, 0); s.lathe(b + V(0, -.24, 0), [(0, .188), (.12, .216), (.25, .224), (.38, .212), (.48, .190)], wd, "chest"); [s.ring(b + V(0, y, 0), r, .013, gd, "chest") for y, r in ((-.20, .196), (-.09, .219), (.10, .218), (.21, .197))]; [s.limb(b + V(.218 * np.cos(a), -.09, .218 * np.sin(a)), b + V(.219 * np.cos(a), .10, .219 * np.sin(a)), .006, .006, ir, "chest", 0) for a in np.arange(0, 6.2, .52)]
    [s.slab(b + V(x, .25 + y, z), V(.045, .045, .045), ice, "chest", R=rot((1, 1, 0), a), bevel=.010) for x, y, z, a in ((.09, .01, -.06, 20), (-.09, .02, .02, 50), (.02, .03, -.11, 35), (.03, .0, .10, 70))]; [lemon(s, b + V(x, .275 + y, z), r, "chest", ye, lf if i % 2 else None, t / np.linalg.norm(t)) for i, (x, y, z, r, t) in enumerate(((-.02, .02, 0, .082, V(.3, .8, .4)), (-.10, .0, -.10, .066, V(-.5, .5, -.5)), (.09, .0, .07, .068, V(.6, .4, .5)), (-.08, .0, .12, .062, V(-.4, .6, .6))))]; s.limb(b + V(-.20, -.12, 0), b + V(-.275, -.12, 0), .016, .014, gd, "chest"); s.limb(b + V(-.262, -.12, 0), b + V(-.262, -.17, 0), .013, .015, gd, "chest"); s.limb(b + V(-.24, -.10, -.03), b + V(-.24, -.10, .03), .010, .010, gd, "chest")
    for q, z in SIDES: s.limb(J["arm_" + q] + V(.07, .07, -.06 * z), b + V(.14, .12, .12 * z), .020, .020, m["boot"], "chest"); s.limb(J["arm_" + q] + V(.07, .07, -.06 * z), J["spine"] + V(.02, .0, .175 * z), .017, .017, m["boot"], "chest")
    # half a lemon as big as his head, on a pole, with a squeezer behind it
    g = grip(s); s.limb(g + V(0, -.80, 0), g + V(0, .50, 0), .021, .023, wd, "prop"); s.ball(g + V(0, -.81, 0), V(.028, .034, .028), st, "prop"); [s.ring(g + V(0, y, 0), .026, .009, st, "prop") for y in (-.16, .12, .44)]; T = g + V(0, .54, 0); s.lathe(T, [(0, .05), (.03, .125), (.06, .185), (.075, .190)], st, "prop", thick=.010); L = T + V(0, .20, 0); s.ball(L, .165, ye, "prop", .01); s.limb(L + V(0, .13, 0), L + V(0, .235, 0), .070, .020, ye, "prop", .06); s.limb(L + V(0, .22, 0), L + V(.01, .28, 0), .010, .008, wd, "prop"); [s.ball(L + V(.055 * k, .262, .02), V(.075, .010, .036), lf, "prop", .003, rot(Z, 24 * k)) for k in (-1, 1)]
    [s.limb(T + V(.150 * np.cos(a), .045, .150 * np.sin(a)), T + V(.172 * np.cos(a), .02, .172 * np.sin(a)), .010, .004, ice, "prop", .004) for a in (0.4, 2.2, 4.1)]; return s

HEROES = {f.__name__: f for f in (gennaro, concetta, nunzia, ciuccio, fiammetta, pasquale, carmela, gaetano, rosaria, pulcinella, totonno, munaciello, assunta, mimi, sasa)}
def paint(s):
    """Prints on cloth that would be too fine to sculpt. The mesh only says where a print is; view/hero.gdshader draws it, so its lines stay sharp:
    100 + n counts sailor's stripes across the body and along the sleeves, -1 is a flowered apron, -2 one with lemons, -3 moons and stars. The ink goes into the file's head."""
    def fn(P, N, col, rough, glow, mi):
        s.print = np.zeros(len(P))
        if hasattr(s, "flower"): s.print[mi == s.flower[0]] = -1; s.ink = (.80, .16, .20)
        if hasattr(s, "lemons"): s.print[mi == s.lemons] = -2
        if hasattr(s, "stars"): s.print[mi == s.stars] = -3
        if hasattr(s, "stripe"):
            m, s.ink = s.stripe; on = mi == m; a = s.joints["arm_r"]; d = s.joints["fore_r"] - a; d /= np.linalg.norm(d); q = P[on] * V(1, 1, 1); q[:, 2] = np.abs(q[:, 2])
            w = np.clip((q[:, 2] - a[2] * .72) / (a[2] * .30), 0, 1); w = w * w * (3 - 2 * w); s.print[on] = 100 + (q[:, 1] * (1 - w) + (a[1] - (q - a) @ d) * w) / .052          # level round the body, square to the arm on a sleeve, bending over at the shoulder
        return col, rough, glow
    return fn
def job(k):
    fine = float(os.environ.get("VOXEL", ".0078")); s = HEROES[k](); return k, s.build(f"{OUT}/{k}.bin", voxel=fine * (1.15 if k in ("gennaro", "pulcinella", "ciuccio", "fiammetta") else 1.0), faces=26000, extra=paint(s))
if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    with ProcessPoolExecutor(int(os.environ.get("JOBS", "2"))) as ex:
        for k, r in ex.map(job, sys.argv[1:] or list(HEROES)): print("sculpted", k, r, flush=True)
