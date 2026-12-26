"""The corners of Iquitos, sculpted like those of Naples (make_landmarks.py imports this). They face +X; long things run along Z.
The town is ours: an iron house, a river boat and a big fish of this kind exist there, but none of them is copied."""
from sculpt_lib import *
from props import *

WOODY, STRAW, TH = (.44, .30, .19), (.78, .62, .34), 10          # TH: a surface of its own in view/landmark.gdshader, straws running down

def thatch(s, base, prof, m, folds=26, amp=.018):
    """A roof of palm leaf: a turned cone with straws down its sides."""
    s.lathe(base, prof, m, "root", folds=folds, amp=amp)

def ironhouse():
    """Ordered from a catalogue, shipped in pieces, and screwed together by people who had never seen the drawing."""
    s = Prop(3.5); st, pl, tr, dk, rf, fl, ye = s.mat((.70, .60, .46), STONE), s.mat((.62, .66, .66), METAL, rough=.42, metal=.35), s.mat((.84, .82, .74), METAL, rough=.4, metal=.2), s.mat((.05, .07, .07), STONE), s.mat((.56, .20, .13), METAL, rough=.5, metal=.25), s.mat(CREAM, GLOW, glow=3.2), glaze(s, (.92, .66, .18))
    s.bricks = {pl: (.115, .15)}
    s.slab(V(0, .02, 0), V(.74, .06, .92), st, "root", bevel=.01)
    s.slab(V(-.08, .36, 0), V(.52, .30, .72), pl, "root", bevel=.012); s.slab(V(-.08, .92, 0), V(.52, .25, .72), pl, "root", bevel=.012)
    s.slab(V(0, .665, 0), V(.70, .028, .88), tr, "root", bevel=.008); s.slab(V(0, 1.20, 0), V(.70, .025, .88), tr, "root", bevel=.008)
    for i in range(7):                                          # iron posts all round, with a bracket on each side
        z = -.81 + .27 * i
        for y0, y1 in ((.08, .64), (.70, 1.18)):
            s.limb(V(.62, y0, z), V(.62, y1, z), .024, .019, tr, "root"); s.ring(V(.62, y1 - .07, z), .036, .010, tr, "root", R=rot(X, 90) @ rot(Z, 0))
            for sg in (1, -1): s.limb(V(.62, y1 - .13, z), V(.62, y1, z + sg * .10), .011, .009, tr, "root")
        if i < 6:
            s.slab(V(.62, .86, z + .135), V(.008, .008, .13), tr, "root"); s.slab(V(.62, .74, z + .135), V(.008, .008, .13), tr, "root")
            for k in range(4): s.limb(V(.62, .74, z + .054 * (k + .7)), V(.62, .86, z + .054 * (k + .7)), .007, .007, tr, "root")
    for z in (-.48, 0, .48):                                    # doors below, windows above, light behind both
        s.slab(V(.45, .30, z), V(.02, .22, .115), dk, "root"); s.slab(V(.445, .46, z), V(.02, .05, .10), fl, "root", bevel=.004)
        s.slab(V(.45, .92, z), V(.02, .15, .10), dk, "root"); s.slab(V(.447, .92, z), V(.021, .11, .035), fl, "root", bevel=.004)
        for sg in (1, -1): s.slab(V(.47, .92, z + sg * .145), V(.010, .15, .045), s.mat((.14, .36, .34), WOOD) if z else ye, "root", bevel=.004)
    def hip(p): h = p[:, 1] - 1.22; return np.maximum(np.maximum(np.abs(p[:, 0]) - .80 + h * 1.35, np.abs(p[:, 2]) - .98 + h * 1.35) * .6, -h)
    s.add(hip, V(-.82, 1.2, -1.0), V(.82, 1.85, 1.0), rf, "root", .004)
    s.octagon(1.50, 1.74, .19, tr); [s.slab(V(a * .19, 1.62, b * .19), V(.012, .07, .045), fl, "root", R=turn(a, b), bevel=.003) for a, b in around(8, .39)]
    s.lathe(V(0, 1.74, 0), [(0, .26), (.05, .22), (.20, .05), (.24, .02)], rf, "root"); s.limb(V(0, 1.95, 0), V(0, 2.18, 0), .012, .008, tr, "root"); s.ball(V(0, 2.18, 0), .030, ye, "root")
    s.lit = [(V(.55, .45, 0), .8, .35), (V(.55, .92, 0), .7, .30), (V(0, 1.62, 0), .3, .5)]
    def rust(P, N, col, rough, glow, mi):
        q = (mi == pl) | (mi == rf); n = wob(P, 5.0, 3.0); k = np.clip((n - .1) * 2.2, 0, .7) * q; ribs = .86 + .14 * np.sin(P[:, 2] * 90) * (mi == rf); col[:, :3] = col[:, :3] * ribs[:, None] * (1 - k[:, None]) + k[:, None] * np.array([.34, .15, .07]); return col, rough, glow
    return s, dict(voxel=.0105, faces=20000, extra=rust)

def lupuna():
    """The kapok tree nobody dared to cut, so the town was built round it. Its roots are walls, and children live in the corners."""
    s = Prop(4.6); bk, li, wd, red = s.mat((.60, .54, .46), WOOD), s.mat((.30, .36, .16), CLOTH), s.mat(WOODY, WOOD), glaze(s, (.84, .22, .14)); g = np.random.default_rng(3)
    s.limb(V(0, -.05, 0), V(.02, 1.02, .01), .150, .100, bk, "root", .05); s.limb(V(.02, 1.0, .01), V(-.02, 1.30, .02), .102, .080, bk, "root", .05)
    for i, (a, b) in enumerate(around(7, .2)):                  # buttress roots, tall at the trunk and running out over the ground
        r = .46 + .10 * (i % 3); h = .52 + .10 * (i % 2)
        def fin(p, a=a, b=b, r=r, h=h): u = p[:, 0] * a + p[:, 2] * b; w = np.abs(-p[:, 0] * b + p[:, 2] * a + .05 * np.sin(u * 9 + a * 5)); top = h * np.clip(1 - u / r, 0, 1) ** 2.1 + .015; return np.maximum(np.maximum(w - .022 - .02 * np.clip(.12 - p[:, 1], 0, 1), p[:, 1] - top), np.maximum(-u, u - r)) * .6
        s.add(fin, V(-r, -.08, -r), V(r, h + .05, r), bk, "root", .035)
    for a, b, l in ((.9, .3, .30), (-.7, .7, .28), (.1, -1.0, .30), (-.9, -.4, .26)): q = V(a * l, 1.16, b * l); s.limb(V(0, 1.0, 0), q, .052, .034, bk, "root", .04); [s.limb(q, q - V(0, g.uniform(.3, .7), 0), .008, .006, li, "root") for _ in (0,)]
    s.limb(V(.36, .86, .20), V(.36, .18, .20), .007, .007, li, "root"); s.limb(V(.36, .86, .06), V(.36, .18, .06), .007, .007, li, "root"); s.slab(V(.36, .17, .13), V(.04, .010, .09), wd, "root")      # a swing
    s.limb(V(.10, .30, -.12), V(.17, .30, -.12), .035, .035, red, "root", .004)            # and a letter box
    return s, dict(voxel=.0095, faces=22000)

def lancha():
    """The night boat: two decks of hammocks, a cargo of bananas, and a departure time that is more of a hope."""
    s = Prop(5.0, floor=-.30); hl, wh, bl, rf, wd, dk, fl, ir = s.mat((.86, .84, .76), WOOD), glaze(s, (.92, .90, .82)), glaze(s, (.16, .40, .56)), s.mat((.62, .64, .62), METAL, rough=.45, metal=.3), s.mat(WOODY, WOOD), s.mat((.05, .06, .07), STONE), s.mat(CREAM, GLOW, glow=3.0), s.mat((.24, .22, .22), METAL)
    ham = [glaze(s, c) for c in ((.86, .24, .18), (.94, .68, .18), (.20, .52, .60), (.42, .60, .26), (.70, .28, .48))]; ban = s.mat((.54, .60, .16), LEATHER, rough=.5)
    def hull(p): z = p[:, 2] / 1.20; w = .275 * np.sqrt(np.clip(1 - np.clip(z, -.8, 1) ** 4, 0, 1)); y = p[:, 1]; return np.maximum(np.abs(p[:, 0]) - w * (.72 + .28 * np.clip((y + .25) / .3, 0, 1)), np.maximum(-.25 - y, y - .06 - .10 * np.clip(z, 0, 1) ** 3)) * .7
    s.add(hull, V(-.3, -.28, -1.22), V(.3, .2, 1.22), hl, "root", .004); s.add(lambda p: np.maximum(np.abs(p[:, 1] + .02) - .022, hull(p) - .006), V(-.31, -.08, -1.23), V(.31, .06, 1.23), bl, "root", .002)
    for y, z0, z1 in ((.07, -1.0, .88), (.40, -1.0, .62)):
        s.slab(V(0, y, (z0 + z1) / 2), V(.265, .014, (z1 - z0) / 2), wd, "root", bevel=.004)
    for d, (y0, y1, z0, z1) in enumerate(((.08, .39, -.96, .60), (.41, .70, -.96, .40))):
        n = 8 - d
        for i in range(n + 1):
            z = z0 + (z1 - z0) * i / n; [s.limb(V(sg * .245, y0, z), V(sg * .245, y1, z), .011, .011, wh, "root") for sg in (1, -1)]
            if i < n:
                zc = z + (z1 - z0) / n / 2; [s.limb(V(sg * .245, y0 + .10, z), V(sg * .245, y0 + .10, z + (z1 - z0) / n), .008, .008, bl, "root") for sg in (1, -1)]
                s.ball(V(.13, y0 + .105, zc), V(.10, .034, .042), ham[(i + d * 2) % 5], "root", .002); s.ball(V(-.13, y0 + .11, zc), V(.10, .034, .042), ham[(i * 2 + d + 1) % 5], "root", .002)
                if d == 0 and i % 2 == 0: s.ball(V(.22, .425, zc), V(.018, .018, .018), fl, "root")
    s.slab(V(0, .715, -.28), V(.295, .018, .74), rf, "root", bevel=.008); s.slab(V(0, .405, .02), V(.285, .016, 1.02), rf, "root", bevel=.008)
    s.slab(V(0, .82, .22), V(.15, .09, .15), wh, "root", bevel=.012); [s.slab(V(sg * .148, .84, .22), V(.008, .045, .11), dk, "root") for sg in (1, -1)]; s.slab(V(0, .84, .366), V(.11, .045, .008), dk, "root"); s.slab(V(0, .925, .22), V(.18, .012, .18), bl, "root", bevel=.005)
    s.limb(V(0, .72, -.55), V(0, 1.02, -.57), .058, .052, bl, "root"); s.ring(V(0, .95, -.567), .055, .012, wh, "root"); s.limb(V(0, .92, .22), V(0, 1.24, .20), .010, .006, wh, "root"); s.ball(V(0, 1.24, .20), .022, fl, "root")
    g = np.random.default_rng(5)
    for i in range(16): s.ball(V(g.uniform(-.16, .16), .12 + .05 * (i % 3), g.uniform(.68, .90)), V(.055, .04, .045), ban, "root", .004)
    for z in (-.7, -.2, .3): s.ring(V(.285, -.06, z), .050, .020, ir, "root", R=rot(Z, 90))
    s.lit = [(V(.2, .3, z), .35, .35) for z in (-.7, -.2, .3)]; return s, dict(voxel=.0100, faces=26000)

def maloca():
    """One roof for everybody: palm leaf down to the ground, and a door on each side so nobody can say they were not let in."""
    s = Prop(3.7); th, t2, wd, dk, fl, cl = s.mat(STRAW, TH, rough=1.0), s.mat((.62, .48, .26), TH, rough=1.0), s.mat(WOODY, WOOD), s.mat((.05, .04, .03), STONE), s.mat(FIRE, GLOW, glow=2.4), s.mat((.74, .28, .18), CLOTH)
    s.lathe(V(0, -.05, 0), [(0, .74), (.08, .74)], wd, "root"); s.lathe(V(0, 0, 0), [(.02, .62), (.34, .60)], dk, "root")
    for a, b in around(16): s.limb(V(a * .70, 0, b * .70), V(a * .66, .40, b * .66), .026, .022, wd, "root")
    thatch(s, V(0, .28, 0), [(0, .92), (.10, .84), (.30, .66)], th, 34, .016); thatch(s, V(0, .52, 0), [(0, .73), (.10, .64), (.30, .45)], t2, 28, .015); thatch(s, V(0, .76, 0), [(0, .52), (.12, .41), (.34, .20), (.40, .15)], th, 22, .014)
    thatch(s, V(0, 1.16, 0), [(0, .26), (.08, .20), (.24, .05)], t2, 16, .012)
    if True:                                                    # the porch over the door that faces the street
        s.add(lambda p: np.maximum(np.maximum(np.abs(p[:, 2]) - .24 + np.clip(p[:, 1] - .36, 0, 1) * .75, np.abs(p[:, 1] - .30) - .30), np.abs(p[:, 0] - .72) - .30), V(.4, -.05, -.3), V(1.05, .7, .3), t2, "root", .01)
        s.add(lambda p: np.maximum(np.maximum(np.abs(p[:, 2]) - .15, p[:, 1] - .36), np.abs(p[:, 0] - .85) - .32), V(.5, -.1, -.2), V(1.2, .4, .2), t2, "root", .01, cut=True); s.slab(V(.60, .18, 0), V(.012, .18, .14), dk, "root")
        for z in (.19, -.19): s.limb(V(1.00, 0, z), V(1.00, .42, z), .026, .024, wd, "root"); s.ball(V(1.00, .47, z), V(.042, .055, .042), cl, "root")
        s.ball(V(.70, .05, 0), V(.06, .05, .06), fl, "root")
    for i, (a, b) in enumerate(around(5, .9)): s.lathe(V(a * .84, -.02, b * .84), [(0, .05), (.08, .085), (.14, .055), (.16, .06)], s.mat((.66, .36, .22), STONE), "root")
    s.lit = [(V(.75, .1, 0), .5, .6)]; return s, dict(voxel=.0095, faces=17000)

def juane():
    """Rice, chicken and an egg, tied up in a leaf. This one is the size of a hut because it is one: you eat inside."""
    s = Prop(3.0); lf, l2, st, pl, wd, dk, fl, red, wh, rp = s.mat((.24, .40, .14), LEATHER, rough=.55), s.mat((.32, .48, .18), LEATHER, rough=.5), s.mat((.62, .52, .40), STONE), glaze(s, (.88, .84, .74)), s.mat(WOODY, WOOD), s.mat((.06, .04, .03), STONE), s.mat(CREAM, GLOW, glow=3.0), glaze(s, (.82, .18, .12)), glaze(s, (.95, .92, .84)), s.mat((.72, .58, .34), CLOTH)
    s.lathe(V(0, -.05, 0), [(0, .84), (.09, .90), (.12, .90)], pl, "root"); s.ring(V(0, .07, 0), .86, .018, s.mat((.20, .42, .62), LEATHER, rough=.2), "root")
    s.lathe(V(0, .05, 0), [(0, .52), (.10, .63), (.34, .66), (.56, .54), (.72, .30), (.80, .11), (.86, .085)], lf, "root", folds=12, amp=.016)
    for i, (a, b) in enumerate(around(9, .2)):                  # the leaf stands up above the knot
        q = V(a * .06, .88, b * .06); e = V(a * .30, 1.24 + .06 * (i % 3), b * .30); m = (q + e) / 2 + V(a * .02, .06, b * .02); s.limb(q, m, .040, .075, l2 if i % 2 else lf, "root", .01, flat=(1, 1, 1)); s.limb(m, e, .075, .018, l2 if i % 2 else lf, "root", .01)
    [s.ring(V(0, .86 + .032 * k, 0), .098, .020, rp, "root") for k in range(3)]; s.limb(V(.10, .88, .02), V(.34, .60, .20), .013, .013, rp, "root"); s.limb(V(.10, .90, -.02), V(.30, .66, -.24), .013, .013, rp, "root")
    s.slab(V(.60, .28, 0), V(.12, .22, .17), l2, "root", .02, bevel=.03); s.slab(V(.70, .25, 0), V(.06, .18, .115), dk, "root", .002, bevel=.02); s.ball(V(.66, .22, 0), V(.05, .10, .07), fl, "root")
    for sg in (1, -1): s.ball(V(.50, .42, sg * .36), V(.05, .06, .06), fl, "root"); s.ring(V(.535, .42, sg * .375), .062, .013, wd, "root", R=turn(.8, sg * .6) @ rot(Z, 90))
    awning(s, V(.60, .56, 0), .62, .30, .10, red, wh)
    for z in (.27, -.27): s.limb(V(.88, .05, z), V(.88, .46, z), .014, .014, wd, "root")
    for x, z in ((.55, .62), (.62, -.60)): s.lathe(V(x, .06, z), [(0, .045), (.10, .035), (.12, .085), (.14, .085)], wd, "root")
    s.ball(V(.05, .13, .74), V(.085, .06, .085), glaze(s, (.96, .94, .86)), "root"); s.ball(V(.09, .16, .76), V(.045, .045, .045), glaze(s, (.98, .74, .16)), "root")      # half an egg, left on the rim
    s.lit = [(V(.7, .3, 0), .5, .5), (V(.5, .4, .36), .25, .4), (V(.5, .4, -.36), .25, .4)]; return s, dict(voxel=.0088, faces=16000)

def paiche():
    """The one that got away, as the angler remembers it."""
    s = Prop(2.9); st, bd, tl, bl, ey, wt, wd = s.mat((.72, .64, .50), STONE), glaze(s, (.30, .42, .40)), glaze(s, (.78, .24, .16)), glaze(s, (.82, .78, .66)), glaze(s, (.96, .86, .40)), glaze(s, (.24, .52, .56)), s.mat(WOODY, WOOD)
    s.blocks = {st: (.10, 16, .55)}; s.octagon(-.12, .16, .62, st); s.octagon(.16, .21, .56, st); s.lathe(V(0, .20, 0), [(0, .48), (.03, .46)], wt, "root")
    for i, (a, b) in enumerate(around(9)): s.ball(V(a * .36, .24, b * .36), V(.09, .10 + .04 * (i % 2), .09), wt, "root", .03); s.ball(V(a * .30, .36 + .05 * (i % 3), b * .30), .028, bl, "root", .004)
    P = [V(-.02, .22, -.34), V(.02, .46, -.30), V(.04, .74, -.12), V(.03, .98, .14), V(.0, 1.10, .44), V(-.02, 1.08, .70)]; R = (.05, .11, .165, .180, .150, .085)      # leaping along +Z, its side to the street
    for i in range(5): s.limb(P[i], P[i + 1], R[i], R[i + 1], bd if i > 1 else tl, "root", .06, flat=(1, 1, 1))
    for i in range(1, 5): s.limb(P[i] + V(.045, -.055, .05), P[i + 1] + V(.045, -.055, .03), R[i] * .80, R[i + 1] * .80, bl, "root", .03)
    s.limb(P[0], P[0] + V(0, -.05, -.18), .05, .13, tl, "root", .03, flat=(1, 1, 1)); s.limb(V(0, .86, -.22), V(0, .62, -.42), .03, .06, tl, "root", .02); s.limb(V(.05, .80, .20), V(.22, .62, .10), .035, .055, tl, "root", .02); s.limb(V(-.05, .80, .20), V(-.22, .62, .10), .035, .055, tl, "root", .02)
    s.limb(P[4] + V(0, -.04, .16), P[5] + V(0, -.05, .06), .060, .040, bl, "root", .02); s.slab(P[5] + V(0, -.028, .03), V(.09, .010, .09), wd, "root", cut=True, R=rot(X, -8))
    for sg in (1, -1): s.ball(P[5] + V(sg * .085, .035, -.10), .034, ey, "root", .002); s.ball(P[5] + V(sg * .108, .037, -.095), .016, wd, "root", .001)
    s.limb(P[5] + V(.02, .0, .06), V(.10, 1.42, .92), .006, .006, wd, "root"); s.limb(P[5] + V(.07, .05, -.02), P[5] + V(.12, .13, -.14), .012, .008, bl, "root")
    def scales(P_, N, col, rough, glow, mi):
        q = (mi == bd) | (mi == tl); u = P_[:, 2] * .8 + P_[:, 1] * .6; v = P_[:, 1] * .8 - P_[:, 2] * .6; r = np.floor(u / .052); k = np.hypot((u / .052 - r - .2), ((v / .060 + .5 * (r % 2)) % 1 - .5) * 1.3); col[q] *= (.62 + .5 * np.clip(1 - k, 0, 1))[q][:, None]; red = np.clip((.62 - P_[:, 1]) / .3, 0, 1) * (mi == bd); col[:, :3] = col[:, :3] * (1 - red[:, None]) + red[:, None] * np.array([.70, .22, .15]) * (.7 + .3 * (r[:, None] % 2)); return col, rough, glow
    return s, dict(voxel=.0085, faces=14000, extra=scales)

def boa(kind):
    """What stands round the lagoon: poles carved for the mother of the river, so that she knows she is thought of."""
    s = Prop(2.3); wd, sn, sp, ye, red, wh, fl, st = s.mat((.46, .30, .18), WOOD), glaze(s, (.20, .40, .22)), glaze(s, (.88, .66, .22)), glaze(s, (.95, .74, .20)), glaze(s, (.80, .22, .14)), glaze(s, (.94, .90, .80)), s.mat(CREAM, GLOW, glow=3.0), s.mat((.48, .42, .36), STONE); g = np.random.default_rng(kind)
    for a, b in around(7, kind): s.ball(V(a * .30, .0, b * .30), V(.12, .09, .11) * g.uniform(.7, 1.1), st, "root", .01)
    h = (1.25, .95)[kind]; s.limb(V(0, -.1, 0), V(0, h, 0), .095, .080, wd, "root", .004); turns = (2.6, 1.8)[kind]; n = 34
    path = [V(np.cos(6.283 * turns * t) * (.150 - .02 * t), .08 + (h - .02) * t, np.sin(6.283 * turns * t) * (.150 - .02 * t)) for t in np.linspace(0, 1, n)]
    for i in range(n - 1): s.limb(path[i], path[i + 1], .036 + .034 * min(1, i / 9), .036 + .034 * min(1, (i + 1) / 9), sn, "root", .010); (i % 4 == 1) and s.ball(path[i] * V(1.42, 1, 1.42) + V(0, .02, 0), V(.030, .034, .030), sp, "root", .004)
    e = path[-1]; q = V(.16, h + .16, 0); s.limb(e, (e + q) / 2 + V(-.04, .06, 0), .070, .066, sn, "root", .02); s.limb((e + q) / 2 + V(-.04, .06, 0), q, .066, .070, sn, "root", .02); s.ball(q + V(.09, 0, 0), V(.135, .072, .100), sn, "root", .02); s.slab(q + V(.16, -.022, 0), V(.09, .008, .085), red, "root", cut=True)
    for sg in (1, -1): s.ball(q + V(.10, .055, sg * .070), .030, ye, "root", .002); s.ball(q + V(.125, .060, sg * .080), .013, st, "root", .001); s.limb(q + V(.22, -.02, 0), q + V(.33, -.04, sg * .035), .008, .004, red, "root")
    s.ring(q + V(-.02, .058, 0), .085, .020, wh, "root"); [s.ball(q + V(-.02 + a * .085, .075, b * .085), .030, (red, ye, wh)[i % 3], "root", .003) for i, (a, b) in enumerate(around(8))]      # somebody has put a wreath on her
    if kind == 0: s.limb(V(0, .62, 0), V(.0, .62, .34), .020, .016, wd, "root"); s.lamp((0, .60, .32), .070, wd, fl); s.lit = [(V(0, .47, .32), .4, .6)]
    else: [s.lathe(V(.24, -.02, z), [(0, .05), (.07, .085), (.10, .06)], s.mat((.68, .38, .24), STONE), "root") for z in (.10, -.12)]; s.ball(V(.24, .09, .10), V(.045, .035, .045), ye, "root"); s.ball(V(.24, .09, -.12), V(.045, .035, .045), red, "root")
    return s, dict(voxel=.0085, faces=9000)

def lilies(kind):
    """Leaves a child can sit on, with the rim turned up so that the lunch does not float away."""
    s = Prop(2.6, floor=-.03); up, rim, pk, wh, ye = s.mat((.22, .42, .16), LEATHER, rough=.55), s.mat((.46, .30, .20), LEATHER, rough=.6), glaze(s, (.92, .56, .64)), glaze(s, (.96, .92, .88)), glaze(s, (.96, .76, .24)); g = np.random.default_rng(kind + 2)
    for i, (x, z, r) in enumerate((((0, 0, .36), (.52, .34, .26), (-.46, .40, .30), (.26, -.52, .22), (-.42, -.42, .20)), ((0, .1, .30), (-.48, -.28, .24), (.44, -.30, .32)))[kind]):
        c = V(x, .0, z); s.lathe(c, [(-.03, r * .9), (.0, r), (.012, r)], up, "root"); s.ring(c + V(0, .022, 0), r, .014, rim, "root", squash=(1, 1))
    for x, z, k in ((((.20, .30, 1.0), (-.12, -.30, .7)), ((.10, -.14, .9),))[kind]):
        for j in range(3):
            for a, b in around(9 - 2 * j, j * .4): s.limb(V(x, .02, z), V(x + a * (.13 - .035 * j) * k, .07 + .045 * j * k, z + b * (.13 - .035 * j) * k), .012, .026 * k, pk if j < 2 and kind == 0 else wh, "root", .003)
        s.ball(V(x, .09 * k, z), .028 * k, ye, "root")
    return s, dict(voxel=.0085, faces=7000)

def lookout():
    """Built for counting birds. The birds use it to count tourists."""
    s = Prop(4.0); wd, w2, th, rp, red, fl = s.mat(WOODY, WOOD), s.mat((.56, .40, .25), WOOD), s.mat(STRAW, TH, rough=1.0), s.mat((.74, .62, .40), CLOTH), glaze(s, (.86, .24, .16)), s.mat(CREAM, GLOW, glow=3.0)
    for sx in (1, -1):
        for sz in (1, -1): s.limb(V(sx * .30, -.1, sz * .30), V(sx * .20, 1.62, sz * .20), .032, .024, wd, "root")
    for y0, y1 in ((.05, .62), (.62, 1.18)):
        a0, a1 = .30 - .062 * y0, .30 - .062 * y1
        for sg in (1, -1): s.limb(V(sg * a0, y0, -a0), V(sg * a1, y1, a1), .014, .014, wd, "root"); s.limb(V(-a0, y0, sg * a0), V(a1, y1, sg * a1), .014, .014, wd, "root")
    for y, r in ((.62, .29), (1.18, .36)): s.slab(V(0, y, 0), V(r, .020, r), w2, "root", bevel=.004)
    for a in (-.34, .34):
        for y in (1.30, 1.38): s.limb(V(a, y, -.34), V(a, y, .34), .009, .009, rp, "root"); s.limb(V(-.34, y, a), V(.34, y, a), .009, .009, rp, "root")
        [s.limb(V(a, 1.18, z), V(a, 1.40, z), .013, .013, wd, "root") for z in (-.34, 0, .34)]
    s.lathe(V(0, 1.58, 0), [(0, .50), (.06, .44), (.34, .10), (.40, .03)], th, "root", folds=20, amp=.014)
    for i in range(13): s.limb(V(.36 - .008 * i, .05 + .092 * i, -.07), V(.36 - .008 * i, .05 + .092 * i, .07), .010, .010, w2, "root")
    [s.limb(V(.37, 0, z), V(.26, 1.20, z), .014, .014, wd, "root") for z in (-.08, .08)]
    s.limb(V(.32, 1.40, .20), V(.46, 1.46, .26), .030, .040, red, "root"); s.ball(V(-.12, 1.30, .18), V(.05, .07, .05), fl, "root"); s.slab(V(-.10, 1.215, -.14), V(.10, .012, .14), red, "root")
    s.lit = [(V(0, 1.35, 0), .5, .5)]; return s, dict(voxel=.0092, faces=12000)

ALL = {f.__name__: (f, None) for f in (ironhouse, lupuna, lancha, maloca, juane, paiche, lookout)}
ALL.update({f"{n}{k}": (f, k) for n, f, c in (("boa", boa, 2), ("lilies", lilies, 2)) for k in range(c)})
