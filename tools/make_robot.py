"""Builds Signal, the traffic robot of Kinshasa: two water tanks, a door and a solar panel.   tools/build_models.sh robot
A robot can be measured with a ruler, so it is built here. People and animals are not (CLAUDE.md, "Which way to make a model")."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sculpt_lib import *
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "art", "heroes")
X, Y, Z = (1, 0, 0), (0, 1, 0), (0, 0, 1)
SIDES = (("r", 1), ("l", -1))
AHEAD = rot(Z, -90)                                   # turns the axis of a lathe forward; what it leaves open at the front is then below

class Bigger(Sculpt):
    """Drawn at the size of a person, then all of it scaled up: next to a donkey and a piano he looked thin."""
    size = 1.10
    def write(s, path, P, *rest):
        J = dict(s.joints); s.joints = {k: v * s.size for k, v in J.items()}; r = super().write(path, P * s.size, *rest); s.joints = J; return r
def tank(s, lo, hi, a, b, m, bone, r=.05, x=0.0, cut=False):
    """A box with rounded edges between two heights; a and b are its half depth and half width at the bottom and at the top."""
    c, h = (lo + hi) / 2, (hi - lo) / 2
    def fn(p):
        t = np.clip((p[:, 1] - lo) / (hi - lo), 0, 1); d = np.stack([np.abs(p[:, 0] - x) - (a[0] + (b[0] - a[0]) * t), np.abs(p[:, 1] - c) - h, np.abs(p[:, 2]) - (a[1] + (b[1] - a[1]) * t)], 1) + r
        return (np.linalg.norm(np.maximum(d, 0), axis=1) + np.minimum(d.max(1), 0) - r) * .97
    w = np.maximum(a, b); s.add(fn, V(x - w[0], lo, -w[1]), V(x + w[0], hi, w[1]), m, bone, .006, cut)
def stripes(s, m, lo, hi, parts=9):
    """Red and white round the bottom of the tank, like the kerb he was given to stand on."""
    for k, c in enumerate(((.86, .07, .05), (.95, .94, .90))):
        def on(p, k=k): t = np.arctan2(p[:, 2] * .62, p[:, 0]) / (2 * np.pi) * parts * 2 + .5; return np.where(np.floor(t).astype(int) % 2 == k, np.maximum(lo - p[:, 1], p[:, 1] - hi), .02)
        s.paint(s.mat(c, LEATHER, rough=.45), m, on, off=.004)
def palm(s, q):
    """Middle of the palm, the way the fingers point, and the way the palm looks."""
    w, e = s.joints["hand_" + q], s.joints["fore_" + q]; d = (w - e) / np.linalg.norm(w - e); u = V(1, 0, 0) - d * d[0]; u /= np.linalg.norm(u); return w, d, -np.cross(d, u) * (1 if q == "r" else -1), u

def signal():
    s = Bigger(height=1.9, shoulder=.400, hip=.130, arm=1.25, leg=1.0, legs=.78, spread=24); J = s.joints
    tin, dark, org, wht, glove, rub, sole = s.mat((.60, .66, .74), METAL, rough=.42, metal=.25), s.mat((.13, .15, .22), LEATHER, rough=.45), s.mat((1.0, .60, .05), LEATHER, rough=.42), s.mat((.95, .94, .90), LEATHER, rough=.40), s.mat((.96, .95, .92), CLOTH, rough=.75), s.mat((.10, .11, .15), LEATHER, rough=.60), s.mat((.62, .62, .64), LEATHER, rough=.7)
    scr, eye, pup, spark = s.mat((.03, .05, .12), LEATHER, rough=.10), s.mat((.25, .90, 1.0), GLOW, glow=1.5), s.mat((.02, .04, .16), LEATHER, rough=.2), s.mat((1.0, 1.0, 1.0), GLOW, glow=1.6)
    red, amb, grn = s.mat((1.0, .06, .03), GLOW, glow=2.4), s.mat((.86, .62, .05), LEATHER, rough=.18, glow=.0), s.mat((.03, .34, .13), LEATHER, rough=.18)
    cell, rail, door, brass = s.mat((.03, .10, .50), LEATHER, rough=.14), s.mat((.86, .90, .96), METAL, rough=.3, metal=.3), s.mat((.24, .46, .34), WOOD, rough=.6), s.mat((.80, .56, .20), METAL)
    # ---- body: the larger tank, narrower at the hips, on a dark turntable
    lo, hi = .735, 1.335; tank(s, lo, hi, (.165, .250), (.200, .345), tin, "chest", .065); stripes(s, tin, lo + .018, lo + .078); s.lathe(V(0, .655, 0), [(0, .115), (.09, .150)], dark, "hips")
    front = lambda y: .165 + .035 * (y - lo) / (hi - lo); lean = rot(Z, 0) @ rot(Z, -np.degrees(np.arctan(.035 / .6)))
    s.slab(V(front(1.045) + .004, 1.045, 0), V(.024, .252, .092), dark, "chest", bevel=.022, R=lean)
    for y, m in ((1.222, red), (1.050, amb), (.878, grn)):
        f = front(y) + .022; s.ball(V(f, y, 0), V(.034, .056, .056), m, "chest", .002); s.lathe(V(f - .010, y + .004, 0), [(0, .068), (.062, .072)], dark, "chest", R=AHEAD, thick=.007, open_front=np.radians(78))
    for y in (1.275, 1.060, .860):
        w = .250 + .095 * (y - lo) / (hi - lo); [s.ball(V(front(y) - .004, y, (w - .052) * z), V(.012, .017, .017), wht, "chest", .002) for z in (1, -1)]
    # ---- on the back a front door, handle and all: whoever built him had one left over
    B = -front(1.04); back = rot(Z, np.degrees(np.arctan(.035 / .6))); s.slab(V(B - .008, 1.065, 0), V(.022, .225, .175), door, "chest", bevel=.008, R=back)
    for y, h in ((1.170, .080), (.960, .070)): [(s.slab(V(B - .034, y, .074 * z), V(.012, h, .052), door, "chest", bevel=.006, R=back, cut=True), s.slab(V(B - .026, y, .074 * z), V(.008, h - .022, .030), door, "chest", bevel=.006, R=back)) for z in (1, -1)]
    s.ball(V(B - .052, 1.045, .128), V(.022, .022, .022), brass, "chest"); s.slab(V(B - .030, 1.045, .128), V(.006, .040, .016), brass, "chest", bevel=.005); [s.limb(V(B - .012, y, -.170), V(B - .012, y + .055, -.170), .012, .012, brass, "chest") for y in (.88, 1.17)]
    # ---- neck, and the smaller tank with a screen in it
    c = V(0, 1.605, 0); s.fc, s.fk = c + V(0, 0, 0), 1.46; s.limb(V(0, 1.30, 0), V(0, 1.45, 0), .066, .066, dark, "neck"); [s.ring(V(0, y, 0), .066, .010, rub, "neck") for y in (1.355, 1.39, 1.425)]
    tank(s, 1.425, 1.785, (.170, .225), (.188, .248), tin, "head", .075); s.slab(c + V(.176, .010, 0), V(.022, .112, .190), dark, "head", bevel=.022); s.slab(c + V(.190, .010, 0), V(.014, .096, .172), scr, "head", bevel=.014)
    for z in (1, -1):
        e = c + V(.203, .020, .078 * z); s.ball(e, V(.010, .056, .052), eye, "head", .001); s.ball(e + V(.007, -.004, -.010 * z), V(.009, .031, .027), pup, "head", .001); s.ball(e + V(.013, .012, -.002 * z + .008), V(.007, .010, .010), spark, "head", .001)
        s.slab(c + V(-.010, .000, .262 * z), V(.056, .072, .028), org, "head", bevel=.018); s.ball(c + V(-.010, .000, .290 * z), V(.026, .034, .010), dark, "head", .003)
    P = [c + V(.205, -.046, -.044), c + V(.206, -.062, -.020), c + V(.206, -.062, .020), c + V(.205, -.046, .044)]; [s.limb(P[i], P[i + 1], .0075, .0075, eye, "head", .002) for i in range(3)]
    # ---- the cap of the traffic police, and on it the panel he lives on
    t = c[1] + .150; o = V(0, t, 0); s.add(lambda p: np.maximum((np.linalg.norm((p - o) / V(.205, .122, .262), axis=1) - 1) * .118, o[1] - p[:, 1]), o - V(.21, 0, .27), o + V(.21, .13, .27), wht, "head", .004)
    s.lathe(V(0, t - .012, 0), [(0, .207), (.034, .208)], dark, "head", squash=(1.0, 1.27)); s.ball(V(.165, t - .006, 0), V(.130, .014, .208), rub, "head", .004, rot(Z, -12)); s.ball(V(.198, t + .042, 0), V(.012, .026, .026), org, "head", .002, rot(Z, 20))
    M = rot(X, 9) @ rot(Z, -13); T = V(-.010, t + .165, 0); s.limb(V(-.01, t + .08, 0), T, .030, .024, dark, "head"); s.slab(T, V(.190, .017, .268), rail, "head", bevel=.006, R=M); s.slab(T + M @ V(0, .010, 0), V(.175, .012, .253), cell, "head", bevel=.003, R=M)
    [s.slab(T + M @ V(0, .0165, z), V(.175, .0075, .0060), rail, "head", bevel=.002, R=M, k=.002) for z in (-.152, -.051, .051, .152)]; s.slab(T + M @ V(0, .0165, 0), V(.0060, .0075, .253), rail, "head", bevel=.002, R=M, k=.002)
    P = [T + V(-.10, -.02, .10), c + V(-.218, .06, .13), c + V(-.232, -.10, .11), V(-.19, 1.36, .10), V(-.18, 1.28, .10)]; [s.limb(P[i], P[i + 1], .011, .011, rub, "head" if i < 3 else "chest", .004) for i in range(4)]
    # ---- arms: tube, joint, tube, with the orange bands of somebody who wants to be seen
    for q, z in SIDES:
        a, e, w = (J[n + "_" + q] for n in ("arm", "fore", "hand")); s.limb(V(0, a[1], .28 * z), a, .058, .058, dark, "chest"); s.ball(a, .092, org, "arm_" + q, .004); s.limb(a, a + (e - a) * .88, .062, .062, tin, "arm_" + q, .004)
        s.ball(e, .066, dark, "fore_" + q, .004); d = (w - e) / np.linalg.norm(w - e); s.limb(e + d * .05, w - d * .035, .064, .070, tin, "fore_" + q, .004); M = np.stack([np.cross(d, V(0, 0, 1)) / np.linalg.norm(np.cross(d, V(0, 0, 1))), d, np.zeros(3)], 1); M[:, 2] = np.cross(M[:, 0], M[:, 1])
        s.lathe(e + d * .105, [(0, .074), (.072, .077)], org, "fore_" + q, R=M); s.lathe(e + d * .131, [(0, .0785), (.018, .0795)], wht, "fore_" + q, R=M); s.lathe(w - d * .055, [(0, .070), (.050, .084)], glove, "fore_" + q, R=M)
        s.hand(q, glove, "flat" if q == "l" else "point", big=1.75, slim=1.18)
    w, d, look, u = palm(s, "l"); s.ball(w + d * .100 + look * .041, V(.046, .046, .018), red, "hand_l", .002, np.stack([u, d, look], 1))
    # ---- legs: two pipes in heavy boots
    for q, z in SIDES:
        a, n, f = (J[x + "_" + q] for x in ("leg", "shin", "foot")); s.ball(a + V(0, -.01, 0), .074, dark, "leg_" + q, .004); s.limb(a, n, .068, .068, tin, "leg_" + q, .004); s.limb(n, f, .068, .068, tin, "shin_" + q, .004); s.ball(n, .078, dark, "shin_" + q, .004); s.ring(n + (a - n) * .42, .068, .012, dark, "leg_" + q, .002)
        s.lathe(n + V(0, -.155, 0), [(0, .083), (.070, .083)], org, "shin_" + q); s.lathe(n + V(0, -.129, 0), [(0, .0865), (.018, .0865)], wht, "shin_" + q)
        s.slab(f + V(.040, -.030, 0), V(.150, .052, .092), rub, "foot_" + q, bevel=.050); s.ball(f + V(.095, -.004, 0), V(.092, .066, .086), rub, "foot_" + q, .03); s.lathe(f + V(0, -.02, 0), [(0, .076), (.095, .078)], rub, "foot_" + q); s.slab(f + V(.040, -.074, 0), V(.138, .016, .080), sole, "foot_" + q, bevel=.012); s.slab(f + V(.170, -.022, 0), V(.020, .020, .044), sole, "foot_" + q, bevel=.012)
    return s

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True); s = signal(); print("built signal", s.build(f"{OUT}/signal.bin", voxel=float(os.environ.get("VOXEL", ".0068")), faces=26000), flush=True)
