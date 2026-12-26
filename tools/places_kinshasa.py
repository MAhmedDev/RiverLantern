"""What stands in Kinshasa. None of it is a copy of a real monument: they are cousins. make_landmarks.py sculpts them. +X looks at the street."""
from props import *
CONC, WOODY, DARK = (.74, .69, .60), (.42, .28, .17), (.05, .055, .06)

def tower():
    """Four concrete petals and a restaurant that was going to turn. It has been about to open since 1974, and the view is excellent."""
    s = Prop(3.6); cc, rim, tl, dk, fl, ye, rd = s.mat(CONC, STONE, rough=.85), s.mat((.86, .82, .72), STONE), glaze(s, (.12, .40, .48)), s.mat(DARK, STONE), s.mat(CREAM, GLOW, glow=3.0), glaze(s, (.94, .68, .16)), glaze(s, (.74, .24, .16))
    for y0, y1, r in ((-.10, .06, .74), (.06, .13, .64), (.13, .19, .54)): s.octagon(y0, y1, r, cc, 16)
    s.octagon(.128, .140, .625, tl, 16)
    lean = lambda h: .36 - .20 * np.sin(np.clip(h / 1.10, 0, 1) * np.pi / 2) + .30 * np.clip((h - .95) / .75, 0, 1.4) ** 1.8
    for i, (a, b) in enumerate(around(4, np.pi / 4)):
        def petal(p, a=a, b=b):
            u = p[:, 0] * a + p[:, 2] * b; w = -p[:, 0] * b + p[:, 2] * a; h = p[:, 1]; half = .215 - .085 * np.sin(np.clip(h / 1.05, 0, 1) * np.pi) + .10 * np.clip((h - 1.05) / .5, 0, 1); half = half * np.sqrt(np.clip((1.86 - h) / .42, 0, 1)); return np.maximum(np.maximum(np.abs(u - lean(h) + .55 * w * w) - .046, np.abs(w) - half), .1 - h) * .6
        s.add(petal, V(-.85, .1, -.85), V(.85, 1.9, .85), cc, "root", .02)
        for k in range(7): y = .34 + .17 * k; m = float(lean(y)); s.slab(V(a * (m + .045), y, b * (m + .045)), V(.012, .030, .045), rd if k % 2 else ye, "root", R=turn(a, b), bevel=.004)
    s.limb(V(0, .15, 0), V(0, 1.5, 0), .085, .075, cc, "root"); s.lathe(V(0, 1.02, 0), [(0, .10), (.06, .30), (.10, .34), (.12, .34)], cc, "root"); s.lathe(V(0, 1.14, 0), [(0, .31), (.10, .32)], fl, "root"); s.lathe(V(0, 1.24, 0), [(0, .36), (.035, .36), (.06, .20), (.10, .10)], rim, "root")
    for a, b in around(14): s.limb(V(a * .325, 1.13, b * .325), V(a * .335, 1.25, b * .335), .011, .011, dk, "root")
    s.limb(V(0, 1.5, 0), V(0, 2.02, 0), .020, .008, dk, "root"); s.ball(V(0, 2.03, 0), .032, rd, "root"); s.ball(V(0, 1.42, 0), V(.10, .12, .10), ye, "root", .02)
    for i in range(3): s.slab(V(.70 + .07 * i, .04 - .045 * i, 0), V(.06, .028, .20), rim, "root", bevel=.004)
    s.slab(V(.50, .30, 0), V(.02, .12, .10), dk, "root"); s.lit = [(V(0, 1.18, 0), .55, .45)]
    def stain(P, N, col, rough, glow, mi): n = wob(P * V(3.5, .7, 3.5), 2.2, 1.0); k = np.clip((n - .05) * 1.5, 0, .5) * (mi == cc) * np.clip(P[:, 1], .2, 1); col[:, :3] = col[:, :3] * (1 - k[:, None]) + k[:, None] * np.array([.24, .17, .12]); return col, rough, glow
    return s, dict(voxel=.0108, faces=20000, extra=stain)

def robot():
    """It directs the traffic, has never taken a break and wears sunglasses. Drivers argue with it. It has not lost yet."""
    s = Prop(2.3); al, bl, wh, dk, rd, gr, ye, st, pn = s.mat((.74, .75, .74), METAL, rough=.3, metal=.55), glaze(s, (.10, .26, .50)), glaze(s, (.95, .93, .86)), s.mat(DARK, LEATHER, rough=.1), s.mat((1.0, .16, .08), GLOW, glow=3.4), s.mat((.20, 1.0, .36), GLOW, glow=2.6), glaze(s, (.97, .74, .14)), s.mat(CONC, STONE), s.mat((.06, .10, .24), LEATHER, rough=.12)
    s.octagon(-.10, .10, .36, st); s.octagon(.10, .16, .30, ye); s.lathe(V(0, .16, 0), [(0, .24), (.03, .24), (.05, .14)], al, "root")
    for z in (1, -1): s.limb(V(0, .20, .085 * z), V(0, .50, .09 * z), .060, .070, bl, "root", .01); s.ball(V(.03, .21, .09 * z), V(.095, .05, .065), dk, "root", .01)
    s.slab(V(0, .72, 0), V(.115, .20, .175), al, "root", bevel=.05); s.slab(V(0, .535, 0), V(.12, .030, .18), dk, "root", bevel=.01); s.slab(V(.118, .54, 0), V(.012, .024, .035), ye, "root")
    s.slab(V(.110, .74, 0), V(.022, .125, .070), dk, "root", bevel=.02); [s.ball(V(.128, .74 + .078 * k, 0), V(.022, .034, .034), (gr, ye, rd)[k + 1], "root", .002) for k in (-1, 0, 1)]
    for z in (1, -1): s.ball(V(0, .855, .20 * z), .072, bl, "root", .01); s.slab(V(.098, .86, .125 * z), V(.012, .010, .035), ye, "root")
    s.limb(V(0, .855, .22), V(.02, .87, .46), .046, .042, al, "root", .01); s.limb(V(.02, .87, .46), V(.05, .88, .62), .044, .050, al, "root", .01)
    s.limb(V(0, .855, -.22), V(.05, .98, -.38), .046, .042, al, "root", .01); s.limb(V(.05, .98, -.38), V(.08, 1.22, -.36), .044, .050, al, "root", .01)
    for c, up in ((V(.055, .88, .67), 0), (V(.085, 1.28, -.36), 1)):          # white gloves
        s.ball(c, V(.042, .055, .055), wh, "root", .01); [s.limb(c, c + (V(.0, .10, .030 * (k - 1.5)) if up else V(.0, .026 * (k - 1.5), .10)), .019, .016, wh, "root", .006) for k in range(4)]; s.limb(c, c + (V(.01, .035, .075) if up else V(.01, .078, .02)), .019, .016, wh, "root", .006)
    s.limb(V(0, .90, 0), V(0, 1.02, 0), .050, .050, dk, "root"); s.slab(V(0, 1.12, 0), V(.105, .105, .120), al, "root", bevel=.045); s.slab(V(.103, 1.145, 0), V(.016, .036, .108), dk, "root", bevel=.014); s.slab(V(.115, 1.145, 0), V(.008, .012, .012), al, "root"); s.slab(V(.104, 1.058, 0), V(.010, .012, .052), rd, "root", bevel=.004); [s.ball(V(0, 1.12, .130 * z), V(.040, .046, .026), ye, "root", .004) for z in (1, -1)]
    s.limb(V(-.10, .88, 0), V(-.25, 1.18, 0), .022, .022, dk, "root"); s.slab(V(-.27, 1.20, 0), V(.20, .014, .27), pn, "root", R=rot(Z, 38), bevel=.005); s.slab(V(-.262, 1.190, 0), V(.212, .010, .282), al, "root", R=rot(Z, 38), bevel=.004)
    s.lathe(V(0, 1.215, 0), [(0, .13), (.02, .13), (.03, .11), (.075, .12), (.09, .05)], bl, "root"); s.slab(V(.115, 1.222, 0), V(.05, .008, .09), dk, "root", bevel=.004); s.ball(V(.112, 1.262, 0), V(.012, .022, .022), ye, "root")      # a cap, with a badge
    s.lit = [(V(.13, .74, 0), .16, .35)]
    def cells(P, N, col, rough, glow, mi): q = mi == pn; g = np.maximum(np.abs((P[:, 0] / .08) % 1 - .5), np.abs((P[:, 2] / .10) % 1 - .5)) > .45; col[q & g, :3] = (.42, .46, .52); return col, rough, glow
    return s, dict(voxel=.0088, faces=12000, extra=cells)

def shoe():
    """Every city has a statue of a general on a horse. This one looked at what its people care about."""
    s = Prop(2.9); ox, cr, so, la, st, gd, tl, ins = s.mat((.42, .085, .065), LEATHER, rough=.10), s.mat((.94, .89, .76), LEATHER, rough=.12), s.mat((.20, .11, .06), WOOD), glaze(s, (.98, .95, .86)), s.mat(CONC, STONE), s.mat((.85, .62, .24), METAL, rough=.2, metal=.7), glaze(s, (.13, .36, .56)), s.mat((.80, .56, .34), LEATHER, rough=.5)
    s.slab(V(0, .06, 0), V(.44, .14, .86), st, "root", bevel=.02); s.slab(V(0, .215, 0), V(.40, .030, .82), tl, "root", bevel=.006); s.slab(V(0, .26, 0), V(.36, .020, .78), st, "root", bevel=.006); s.slab(V(.445, .08, 0), V(.010, .060, .24), gd, "root", bevel=.006)
    o = .30; wid = lambda z: np.interp(z, [-.70, -.52, -.25, .05, .35, .58, .72], [.05, .165, .150, .165, .215, .180, .05])
    def sole(p): z = p[:, 2]; lift = .035 * np.clip((z - .30) / .4, 0, 1) ** 2; heel = z < -.26; y = p[:, 1] - o - lift; return np.maximum(np.maximum(np.abs(p[:, 0] - .03 * np.sin(z * 2.4)) - wid(z) - .022, np.where(heel, np.maximum(-y, y - .13), np.maximum(.060 - y, y - .115))), np.abs(z) - .73) * .6
    s.add(sole, V(-.3, .28, -.74), V(.3, .50, .74), so, "root", .008)
    top = lambda z: np.interp(z, [-.72, -.60, -.42, -.20, .02, .22, .45, .62, .72], [.40, .60, .64, .60, .56, .43, .30, .235, .14])
    def upper(p):
        z = p[:, 2]; y = p[:, 1] - o - .10; h = top(z); w = wid(z); t = np.clip(y / np.maximum(h, .02), 0, 1); half = w * np.sqrt(np.clip(1 - t ** 2.6, 0, 1)) * (1 - .10 * t) + .02 * (z < .0) * t; half = np.maximum(half, np.where(z < .06, .085 * (t < .98), 0)); return np.maximum(np.maximum(np.abs(p[:, 0] - .03 * np.sin(z * 2.4)) - half, y - h), np.maximum(-y, np.abs(z) - .715)) * .5
    s.add(upper, V(-.3, .38, -.73), V(.3, 1.10, .73), ox, "root", .012); s.ball(V(0, 1.08, -.34), V(.105, .26, .27), ox, "root", .01, cut=True); s.ball(V(0, .84, -.34), V(.10, .05, .22), ins, "root", .01)
    s.paint(cr, ox, lambda p: np.where(p[:, 2] > 0, .47 + .08 * np.cos(p[:, 0] * 16) - p[:, 2], 9), "root", .006); s.paint(cr, ox, lambda p: p[:, 2] + .50 + .10 * np.sin((p[:, 1] - .4) * 5), "root", .006)
    s.paint(cr, ox, lambda p: np.hypot((p[:, 2] + .06) * .8, p[:, 1] - .56) - .115 * (1 + .12 * np.cos(9 * np.arctan2(p[:, 1] - .56, p[:, 2] + .06))), "root", .006)
    s.slab(V(0, 1.00, -.05), V(.085, .016, .13), ox, "root", R=rot(X, 38), bevel=.012)
    for i in range(5): z = .22 - .080 * i; y = o + .10 + float(top(z)) + .012; s.limb(V(-.085, y - .03, z), V(.085, y - .012, z + .02), .015, .015, la, "root", .003); s.limb(V(.085, y - .03, z), V(-.085, y - .012, z + .02), .015, .015, la, "root", .003)
    for sg in (1, -1): s.ring(V(.055 * sg, 1.04, -.10), .052, .015, la, "root", R=rot(X, 68) @ rot(Z, 30 * sg)); s.limb(V(.02 * sg, 1.02, -.10), V(.13 * sg, .92, -.02), .014, .012, la, "root")
    s.lathe(V(.29, .28, .60), [(0, .060), (.06, .060), (.065, .064), (.085, .064)], gd, "root"); s.slab(V(.30, .30, .38), V(.030, .026, .085), so, "root", bevel=.01); s.slab(V(.30, .335, .38), V(.026, .016, .08), ins, "root", bevel=.004)      # polish and a brush, just in case
    def broguing(P, N, col, rough, glow, mi):
        e = np.abs(.47 + .08 * np.cos(P[:, 0] * 16) - P[:, 2] + .03); d = np.hypot(e, ((P[:, 0] + P[:, 1]) / .032 % 1 - .5) * .032) < .009; k = d & (mi == cr); col[k, :3] *= .35; return col, rough, glow
    return s, dict(voxel=.0085, faces=17000, extra=broguing)

def station():
    """The last station of the old line. The clock is right twice a day, which is more often than the trains were."""
    s = Prop(3.3); wl, wn, tn, wd, dk, fl, wh, rd, st = s.mat((.92, .74, .42), STONE, rough=.8), glaze(s, (.50, .16, .12)), s.mat((.58, .30, .19), METAL, rough=.6, metal=.2), s.mat(WOODY, WOOD), s.mat(DARK, STONE), s.mat(CREAM, GLOW, glow=3.0), glaze(s, (.95, .92, .84)), glaze(s, (.78, .20, .14)), s.mat(CONC, STONE); gn = glaze(s, (.12, .38, .34))
    s.slab(V(.04, .03, 0), V(.62, .13, 1.02), st, "root", bevel=.012); s.slab(V(.655, .145, 0), V(.030, .020, 1.02), wh, "root", bevel=.004)
    s.slab(V(-.18, .50, 0), V(.34, .36, .72), wl, "root", bevel=.012); s.slab(V(-.18, .20, 0), V(.352, .070, .732), wn, "root", bevel=.006); s.slab(V(-.02, .70, 0), V(.22, .52, .24), wl, "root", bevel=.012)
    def hip(p, c, h, y): q = np.abs(p - V(*c)); u = p[:, 1] - y; return np.maximum(np.maximum(q[:, 0] - h[0] + u * 1.5, q[:, 2] - h[1] + u * 1.5) * .55, np.maximum(-u, u - h[2]))
    s.add(lambda p: hip(p, (-.18, 0, 0), (.46, .84, .30), .86), V(-.66, .84, -.86), V(.30, 1.20, .86), tn, "root", .004); s.add(lambda p: hip(p, (-.02, 0, 0), (.32, .34, .22), 1.22), V(-.36, 1.2, -.36), V(.32, 1.46, .36), tn, "root", .004); s.limb(V(-.02, 1.38, 0), V(-.02, 1.58, 0), .012, .008, dk, "root"); s.slab(V(-.02, 1.56, .045), V(.005, .030, .045), rd, "root")
    c = V(.205, 1.02, 0); s.lathe(c, [(-.01, .150), (.024, .150)], wd, "root", R=rot(Z, -90)); s.lathe(c, [(.018, .128), (.034, .128)], fl, "root", R=rot(Z, -90)); [s.slab(c + V(.036, np.cos(a) * .105, np.sin(a) * .105), V(.005, .013, .005), dk, "root", R=rot(X, np.degrees(a))) for a in np.linspace(0, 6.283, 13)[:-1]]; s.limb(c + V(.040, 0, 0), c + V(.040, .06, .045), .009, .006, dk, "root"); s.limb(c + V(.040, 0, 0), c + V(.040, -.02, -.090), .008, .005, dk, "root")
    for z in (-.13, .13): s.slab(V(.205, .40, z), V(.014, .24, .085), gn, "root", bevel=.02); s.slab(V(.212, .52, z), V(.014, .08, .055), fl, "root", bevel=.006)
    s.slab(V(.205, .74, 0), V(.018, .055, .225), wh, "root", bevel=.006); s.slab(V(.220, .74, 0), V(.008, .030, .19), gn, "root", bevel=.004)
    for z in (-.50, .50):
        s.slab(V(.158, .50, z), V(.016, .15, .12), wh, "root", bevel=.006); s.slab(V(.168, .50, z), V(.012, .13, .10), dk, "root"); [s.slab(V(.176, .40 + .05 * k, z), V(.008, .016, .10), gn, "root", R=rot(Z, 25), bevel=.003) for k in range(5)]
    s.slab(V(.38, .84, 0), V(.27, .016, .92), tn, "root", R=rot(Z, -9), bevel=.004)                     # the platform roof and its posts
    for z in (-.82, -.30, .30, .82): s.limb(V(.56, .14, z), V(.56, .80, z), .024, .020, gn, "root"); [s.limb(V(.56, .68, z), V(.56, .80, z + .11 * k), .012, .012, gn, "root") for k in (1, -1)]
    s.slab(V(.36, .30, .60), V(.075, .014, .20), wd, "root", bevel=.004); s.slab(V(.285, .41, .60), V(.012, .060, .20), wd, "root", bevel=.004); [s.slab(V(.36, .22, .60 + .15 * k), V(.06, .07, .012), dk, "root") for k in (1, -1)]
    for c, h, m in ((V(.40, .22, -.55), V(.05, .07, .10), wn), (V(.40, .33, -.54), V(.045, .035, .08), gn), (V(.45, .215, -.72), V(.045, .065, .07), wd)): s.slab(c, h, m, "root", bevel=.012); s.ring(c + V(0, h[1] + .010, 0), .022, .006, dk, "root", R=rot(X, 90))
    s.lamp(V(.56, .80, 0), .050, dk, fl); s.lit += [(c, .22, .35), (V(.2, .5, 0), .35, .25)]
    def ribs(P, N, col, rough, glow, mi): q = mi == tn; col[q, :3] *= (.82 + .18 * np.sin(P[q, 2] * 80))[:, None]; k = np.clip((wob(P, 4.0, 2.0) - .1) * 2, 0, .6) * q; col[:, :3] = col[:, :3] * (1 - k[:, None]) + k[:, None] * np.array([.30, .30, .30]); return col, rough, glow
    return s, dict(voxel=.0110, faces=21000, extra=ribs)

def bandstand():
    """Rehearsal at four, concert at ten, still going at five. The guitar at the back is to scale if you ask the guitarist."""
    s = Prop(3.0); st, bd, rd, ye, bl, wh, dk, fl, gd = s.mat(CONC, STONE), s.mat((.50, .32, .19), WOOD), glaze(s, (.82, .22, .14)), glaze(s, (.97, .70, .16)), glaze(s, (.12, .36, .58)), glaze(s, (.95, .92, .84)), s.mat(DARK, LEATHER, rough=.4), s.mat(CREAM, GLOW, glow=3.2), s.mat((.88, .66, .26), METAL, rough=.2, metal=.7); gr = glaze(s, (.14, .46, .32))
    s.lathe(V(0, -.10, 0), [(0, .84), (.24, .84)], st, "root"); s.lathe(V(0, .14, 0), [(0, .80), (.04, .80)], bd, "root"); [s.slab(V(a * .845, .04, b * .845), V(.010, .070, .075), (rd, ye, bl, gr)[i % 4], "root", R=turn(a, b), bevel=.004) for i, (a, b) in enumerate(around(26))]
    def shell(p): q = p - V(.05, .18, 0); r = np.linalg.norm(q * V(1, .92, .92), axis=1); return np.maximum(np.maximum(np.abs(r - .80) - .020, (q[:, 0] + .06 + .46 * np.clip(q[:, 1], 0, 1)) * .85), -q[:, 1]) * .8
    s.add(shell, V(-.82, .16, -.9), V(.32, 1.10, .9), wh, "root", .004)
    G = V(-.30, .60, 0)                                                                                 # the guitar
    for y, r in ((-.20, .245), (.10, .185)): s.ball(G + V(0, y, 0), V(.060, r, r * 1.12), rd, "root", .05)
    s.ball(G + V(.058, -.02, 0), V(.016, .075, .075), dk, "root", .002); s.slab(G + V(.050, .46, 0), V(.020, .30, .034), bd, "root", bevel=.006); s.slab(G + V(.050, .80, 0), V(.024, .080, .060), dk, "root", bevel=.012); s.slab(G + V(.062, -.26, 0), V(.016, .020, .10), dk, "root", bevel=.004); [s.limb(G + V(.078, -.26, .020 * k), G + V(.078, .74, .016 * k), .004, .004, gd, "root") for k in (-1, 0, 1)]; [s.ball(G + V(.05, .75 + .045 * k, .072 * z), .018, gd, "root") for k in range(3) for z in (1, -1)]
    for z in (1, -1):                                                                                  # loudspeakers
        for k in range(3): c = V(.24, .28 + .205 * k, .60 * z); s.slab(c, V(.095, .098, .125), dk, "root", R=rot(Y, -14 * z), bevel=.012); s.lathe(c, [(.090, .088), (.104, .088), (.105, .060), (.112, .02)], (ye, bl, rd)[k], "root", R=rot(Y, -14 * z) @ rot(Z, -90))
    s.lathe(V(-.02, .18, -.30), [(0, .10), (.17, .125), (.18, .115)], ye, "root"); s.lathe(V(.04, .18, -.10), [(0, .075), (.20, .095), (.21, .085)], gr, "root"); s.lathe(V(-.04, .18, .16), [(0, .06), (.25, .09), (.26, .08)], bl, "root"); [s.limb(V(-.08, .18, .34 + .05 * k), V(-.08, .46, .36), .008, .008, gd, "root") for k in (-1, 1)]; s.lathe(V(-.08, .46, .36), [(0, .11), (.012, .10), (.018, .02)], gd, "root")
    for z in (.10, -.26, .40): s.limb(V(.40, .18, z), V(.40, .52, z), .009, .009, dk, "root"); s.limb(V(.40, .52, z), V(.33, .56, z), .010, .010, dk, "root"); s.ball(V(.32, .565, z), .024, gd, "root"); s.lathe(V(.40, .18, z), [(0, .055), (.012, .05)], dk, "root")
    for a in np.linspace(-1.35, 1.35, 11): c = V(.05 - .05 - .46 * .80 * np.cos(a), .18 + .80 * np.cos(a) * .93, .82 * np.sin(a)); s.ball(c + V(.015, .02, 0), .030, fl, "root", .002)
    s.lit = [(V(-.1, .55, 0), .7, .35)]
    def sun(P, N, col, rough, glow, mi):
        a = np.arctan2(P[:, 2], P[:, 1] - .20); r = np.hypot(P[:, 2], P[:, 1] - .20); q = (mi == wh); k = (np.floor(a / (np.pi / 13) + .5) % 2 == 0); col[q & k, :3] = (.88, .38, .10); col[q & ~k, :3] = (.90, .66, .16); col[q & (N[:, 0] < -.2), :3] = (.10, .28, .46); return col, rough, glow
    return s, dict(voxel=.0098, faces=20000, extra=sun)

def hippo():
    """He came up from the river for a wedding, was told there was a dress code, and stayed."""
    s = Prop(2.7); sk, pk, su, li, sh, tie, ht, ey, wh, st, gd, dk = s.mat((.48, .42, .44), LEATHER, rough=.4), s.mat((.80, .50, .46), LEATHER, rough=.4), s.mat((.94, .70, .16), CLOTH, rough=.6), glaze(s, (.74, .16, .16)), glaze(s, (.96, .94, .88)), glaze(s, (.14, .36, .62)), s.mat((.90, .84, .70), CLOTH), s.mat((.03, .025, .025), LEATHER, rough=.05), glaze(s, (.97, .94, .84)), s.mat(CONC, STONE), s.mat((.86, .62, .24), METAL, rough=.2, metal=.7), s.mat((.24, .12, .07), LEATHER, rough=.12)
    s.octagon(-.10, .12, .62, st); s.octagon(.12, .18, .55, s.mat((.17, .42, .44), LEATHER, rough=.16))
    s.ball(V(-.04, .56, 0), V(.32, .38, .36), su, "root", .05); s.ball(V(.20, .56, 0), V(.13, .30, .17), sh, "root", .01); [s.ball(V(.290, .42 + .10 * i, .0), V(.016, .018, .018), gd, "root", .002) for i in range(3)]
    for z in (1, -1):
        s.limb(V(.24, .84, .13 * z), V(.30, .50, .15 * z), .050, .030, li, "root", .008, flat=(.7, 1, 1)); s.limb(V(.0, .30, .20 * z), V(.36, .28, .24 * z), .150, .120, su, "root", .05); s.limb(V(.38, .28, .24 * z), V(.42, .24, .25 * z), .105, .110, sk, "root", .02); s.ball(V(.48, .22, .26 * z), V(.075, .11, .085), dk, "root", .02); s.ball(V(.535, .26, .26 * z), V(.040, .06, .07), wh, "root", .008)
        s.limb(V(.0, .78, .28 * z), V(.10, .52, .44 * z), .100, .085, su, "root", .04); s.limb(V(.10, .52, .44 * z), V(.27, .40, .30 * z), .082, .078, su, "root", .03); s.ball(V(.30, .40, .27 * z), V(.075, .070, .075), sk, "root", .01); s.ring(V(.245, .415, .315 * z), .074, .014, sh, "root", R=rot(Y, 40 * z) @ rot(Z, 90))
    H = V(.10, 1.08, 0); s.ball(H, V(.24, .20, .235), sk, "root", .06); s.ball(H + V(.24, -.07, 0), V(.20, .145, .235), sk, "root", .06); s.ball(H + V(.32, -.04, .11), V(.11, .10, .11), sk, "root", .04); s.ball(H + V(.32, -.04, -.11), V(.11, .10, .11), sk, "root", .04); s.ball(H + V(.24, -.185, 0), V(.17, .045, .19), pk, "root", .02)
    for z in (1, -1): s.ball(H + V(.375, .040, .085 * z), V(.030, .018, .026), ey, "root", .004); s.ball(H + V(.10, .155, .115 * z), V(.070, .065, .060), sk, "root", .02); s.ball(H + V(.155, .165, .125 * z), V(.026, .034, .034), wh, "root", .002); s.ball(H + V(.176, .165, .128 * z), V(.012, .020, .020), ey, "root", .001); s.ball(H + V(-.08, .17, .21 * z), V(.035, .065, .050), sk, "root", .02); s.slab(H + V(.40, -.135, .070 * z), V(.018, .034, .024), wh, "root", bevel=.008)
    for z in (1, -1): s.ball(V(.31, .80, .075 * z), V(.040, .060, .080), tie, "root", .008)
    s.ball(V(.33, .80, 0), V(.036, .036, .032), tie, "root", .004); s.lathe(H + V(-.02, .20, 0), [(0, .25), (.018, .25), (.022, .16), (.12, .145), (.15, .10)], ht, "root", R=rot(X, -10)); s.lathe(H + V(-.02, .222, 0), [(0, .166), (.035, .160)], li, "root", R=rot(X, -10))
    s.limb(V(.34, .18, .42), V(.32, .78, .30), .014, .014, dk, "root"); s.ball(V(.32, .79, .30), .032, gd, "root")       # the cane
    def checks(P, N, col, rough, glow, mi): q = mi == su; k = np.minimum(np.abs((P[:, 1] / .085) % 1 - .5), np.abs(((P[:, 2] + P[:, 0] * .4) / .085) % 1 - .5)) < .045; col[q & k, :3] = (.60, .22, .06); return col, rough, glow
    return s, dict(voxel=.0088, faces=16000, extra=checks)

def watertower():
    """For engines that were thirsty. It still drips, and the whole street still brings its cans."""
    s = Prop(3.0); rs, bn, ir, wd, wt, st, ye, dk = s.mat((.46, .24, .16), METAL, rough=.6, metal=.3), s.mat((.62, .60, .55), METAL, rough=.45, metal=.35), s.mat((.22, .20, .19), METAL, rough=.5, metal=.3), s.mat(WOODY, WOOD), s.mat((.20, .34, .36), GLASS, rough=.05), s.mat(CONC, STONE), glaze(s, (.95, .73, .13)), s.mat(DARK, LEATHER)
    for a, b in around(4, np.pi / 4):
        s.slab(V(a * .42, .0, b * .42), V(.075, .06, .075), st, "root", bevel=.01); s.limb(V(a * .42, .04, b * .42), V(a * .30, .98, b * .30), .032, .028, ir, "root")
    P = [V(a * (.42 - .12 * t), .04 + .94 * t, b * (.42 - .12 * t)) for t in (.08, .55, .98) for a, b in around(4, np.pi / 4)]
    for l in range(2):
        for i in range(4): s.limb(P[l * 4 + i], P[l * 4 + 4 + (i + 1) % 4], .010, .010, ir, "root"); s.limb(P[l * 4 + (i + 1) % 4], P[l * 4 + 4 + i], .010, .010, ir, "root"); s.limb(P[l * 4 + 4 + i], P[l * 4 + 4 + (i + 1) % 4], .014, .014, ir, "root")
    s.lathe(V(0, .98, 0), [(-.10, .05), (0, .36), (.04, .40), (.46, .40), (.48, .42), (.50, .42), (.52, .36), (.62, .10), (.66, .03)], rs, "root"); [s.lathe(V(0, y, 0), [(0, .412), (.022, .412)], bn, "root") for y in (1.02, 1.20, 1.38)]; [s.ball(V(a * .418, y, b * .418), .010, bn, "root", .002) for y in (1.031, 1.211, 1.391) for a, b in around(24)]
    s.limb(V(0, .92, 0), V(0, .02, 0), .040, .040, bn, "root"); s.limb(V(.30, .98, 0), V(.62, .90, 0), .042, .042, bn, "root", .01); s.limb(V(.62, .90, 0), V(.66, .66, 0), .042, .036, bn, "root", .01); s.limb(V(.66, .68, 0), V(.66, .50, 0), .034, .044, s.mat((.62, .30, .16), CLOTH), "root", .01); s.limb(V(.42, 1.30, 0), V(.62, .92, 0), .007, .007, ir, "root")
    for i in range(12): s.limb(V(-.40 - .0 * i, .06 + .125 * i, -.06), V(-.40, .06 + .125 * i, .06), .009, .009, ir, "root")
    [s.limb(V(-.40, 0, z), V(-.42, 1.50, z), .012, .012, ir, "root") for z in (.07, -.07)]
    s.ball(V(.62, .0, .02), V(.24, .022, .20), wt, "root", .01); [s.limb(V(.66, .47 - .16 * k, 0), V(.66, .42 - .16 * k, 0), .008, .012, wt, "root") for k in range(3)]
    for x, z in ((.66, .02), (.52, .24), (.68, .26), (.80, .16)): s.slab(V(x, .075, z), V(.040, .068, .055), ye, "root", R=rot(Y, x * 200), bevel=.012); s.ring(V(x, .155, z), .022, .008, ye, "root", R=rot(X, 90))
    def rust(P, N, col, rough, glow, mi): n = wob(P * V(4, .8, 4), 2.0, 2.0); k = np.clip((n - .05) * 1.8, 0, .75) * (mi == rs); col[:, :3] = col[:, :3] * (1 - k[:, None]) + k[:, None] * np.array([.62, .34, .18]); return col, rough, glow
    return s, dict(voxel=.0100, faces=17000, extra=rust)

def barge():
    """Three weeks downriver: a village with an engine behind it. There is a barber, a bar, and since Tuesday a baby."""
    s = Prop(5.2, floor=-.30); s.lift = .285; hl, dk, wh, bl, rf, wd, blk, fl = s.mat((.44, .22, .15), METAL, rough=.7), s.mat((.40, .32, .25), WOOD), glaze(s, (.92, .89, .80)), glaze(s, (.14, .38, .56)), s.mat((.60, .57, .52), METAL, rough=.5, metal=.3), s.mat(WOODY, WOOD), s.mat(DARK, LEATHER), s.mat(CREAM, GLOW, glow=3.0); g = np.random.default_rng(8)
    cl = [glaze(s, c) for c in ((.86, .26, .16), (.96, .68, .16), (.14, .44, .60), (.24, .54, .30), (.90, .86, .74), (.52, .26, .56))]; sack = s.mat((.80, .68, .46), CLOTH); coal = s.mat((.09, .08, .075), STONE); gr, skin = s.mat((.34, .48, .14), LEATHER, rough=.5), s.mat((.30, .18, .11), LEATHER, rough=.5)
    s.slab(V(0, -.10, .30), V(.36, .14, .92), hl, "root", bevel=.03); s.slab(V(0, .045, .30), V(.34, .012, .90), dk, "root", bevel=.004); [s.slab(V(sg * .345, .07, .30), V(.014, .035, .91), hl, "root", bevel=.004) for sg in (1, -1)]
    s.slab(V(0, -.09, -.94), V(.26, .15, .30), wh, "root", bevel=.04); s.slab(V(0, .02, -.94), V(.265, .025, .305), bl, "root", bevel=.01)      # the pusher
    s.slab(V(0, .20, -1.00), V(.20, .15, .20), wh, "root", bevel=.012); s.slab(V(0, .45, -.94), V(.15, .10, .14), wh, "root", bevel=.012); s.slab(V(0, .47, -.80), V(.125, .050, .008), blk, "root"); [s.slab(V(sg * .150, .47, -.94), V(.008, .050, .10), blk, "root") for sg in (1, -1)]; s.slab(V(0, .565, -.94), V(.19, .014, .18), bl, "root", bevel=.005); s.slab(V(0, .355, -1.0), V(.24, .012, .24), rf, "root", bevel=.004); s.limb(V(.08, .35, -1.14), V(.08, .72, -1.14), .035, .035, cl[0], "root"); [s.slab(V(sg * .203, .22, -1.0 + k * .11), V(.006, .05, .035), fl, "root") for sg in (1, -1) for k in (-1, 0, 1)]
    for i in range(16): c = V(g.uniform(-.24, .24), .10 + .07 * (i % 3), .95 + g.uniform(-.18, .18)); s.ball(c, V(.085, .055, .060), sack, "root", .006, rot(Y, g.uniform(0, 180)))
    for i in range(12): c = V(g.uniform(-.25, .25), .10 + .07 * (i % 3), -.42 + g.uniform(-.12, .12)); s.ball(c, V(.070, .075, .060), coal if i % 2 else gr, "root", .01)
    for k, (z, w) in enumerate(((.62, .15), (.28, .17), (-.08, .15))):             # roofs of cloth on sticks, everything that was packed under them
        for a in (-.28, .28): [s.limb(V(a, .05, z + b * w), V(a * .96, .33 + .03 * (a > 0), z + b * w), .010, .010, wd, "root") for b in (1, -1)]
        s.slab(V(0, .355, z), V(.31, .010, w + .02), cl[(k * 2) % 6], "root", R=rot(Z, 4), bend=.0, bevel=.004); [s.slab(V(.0, .367, z + b * .06), V(.31, .004, .018), cl[4], "root", R=rot(Z, 4)) for b in (1, -1)]
        for i in range(6): s.slab(V(g.uniform(-.24, .24), .10, z + g.uniform(-.10, .10)), V(.05, .045, .04), cl[int(g.integers(6))], "root", R=rot(Y, g.uniform(0, 90)), bevel=.01)
    for i in range(9):                                                         # passengers along the rail
        z = -.40 + .165 * i; x = (.30, -.30)[i % 2]; c = cl[(i * 5 + 1) % 6]; s.limb(V(x, .06, z), V(x, .19, z), .042, .034, c, "root", .01); s.ball(V(x, .245, z), .034, skin, "root", .004); s.ball(V(x, .268, z), V(.038, .022, .038), cl[(i * 3) % 6], "root", .003)
    s.ring(V(.0, .22, 1.16), .070, .010, blk, "root", R=rot(X, 90) @ rot(Z, 90)); s.ring(V(.0, .22, 1.02), .070, .010, blk, "root", R=rot(X, 90) @ rot(Z, 90)); s.limb(V(0, .22, 1.02), V(0, .30, 1.10), .010, .010, cl[0], "root"); s.limb(V(0, .30, 1.10), V(0, .22, 1.16), .010, .010, cl[0], "root")
    s.lit = [(V(0, .22, -1.0), .3, .4)]; return s, dict(voxel=.0098, faces=17000)

def hyac(kind):
    """Water hyacinth. Nobody invited it, it brought its whole family, and it does flower beautifully."""
    s = Prop(1.7, floor=-.10); s.lift = .72; lf, l2, st, li, pu, ye = s.mat((.20, .42, .10), LEATHER, rough=.35), s.mat((.30, .52, .14), LEATHER, rough=.35), s.mat((.42, .56, .22), LEATHER, rough=.4), s.mat((.72, .56, .90), CLOTH), s.mat((.42, .26, .70), CLOTH), s.mat((.98, .82, .26), CLOTH); g = np.random.default_rng(kind + 4)
    spots = [(0, 0)] + [(a * r, b * r) for n, r in ((6, .34), (10, .66)) for a, b in around(n, kind + r)]
    for x, z in spots:
        if g.random() < .14: continue
        x += g.uniform(-.07, .07); z += g.uniform(-.07, .07)
        for a, b in around(6, g.uniform(0, 6)): t = V(x + a * .13, .10 + g.uniform(-.02, .04), z + b * .13); s.limb(V(x + a * .03, .0, z + b * .03), t, .024, .012, st, "root", .006); s.ball(t + V(a * .055, .022, b * .055), V(.082, .017, .068), lf if g.random() < .6 else l2, "root", .004, turn(a, b) @ rot(Z, 26))
        if g.random() < .52:
            s.limb(V(x, .02, z), V(x, .22, z), .014, .012, st, "root")
            for k in range(7): a = k * 2.4; s.ball(V(x + np.cos(a) * .036, .20 + .022 * k, z + np.sin(a) * .036), V(.034, .026, .034), li if k % 3 else pu, "root", .004)
            s.ball(V(x + .035, .27, z), .012, ye, "root", .001)
    return s, dict(voxel=.0105, faces=9000)

def rocks(kind):
    """Where the river stops being polite. On the left one lives a heron who has seen everything."""
    s = Prop(2.4, floor=-.25); rk, r2, mo, fo, wh, bk, bl = s.mat((.34, .29, .26), STONE, rough=.7), s.mat((.46, .40, .35), STONE, rough=.7), s.mat((.20, .28, .08), HAIR), s.mat((.90, .92, .88), CLOTH), glaze(s, (.95, .94, .90)), s.mat((.10, .09, .10), LEATHER), glaze(s, (.94, .66, .16)); g = np.random.default_rng(kind * 7 + 3)
    for i, (a, b) in enumerate(around(6, kind)):
        r = g.uniform(.16, .30); d = .12 + .30 * (i % 2); c = V(a * d, .04 + r * .25, b * d); s.slab(c, V(r, r * g.uniform(.6, 1.0), r * .85), rk if i % 3 else r2, "root", .02, R=rot(Y, g.uniform(0, 90)) @ rot(X, g.uniform(-22, 22)) @ rot(Z, g.uniform(-22, 22)), bevel=r * .45)
    s.ball(V(.05, .22, -.05), V(.16, .05, .13), mo, "root", .03)
    if kind == 0:
        s.limb(V(0, .24, 0), V(0, .52, 0), .010, .012, bk, "root"); s.limb(V(.02, .24, .05), V(.01, .52, .02), .010, .012, bk, "root"); s.ball(V(-.02, .60, 0), V(.16, .085, .075), wh, "root", .02, rot(Z, 18)); s.limb(V(.10, .66, 0), V(.07, .80, 0), .032, .022, wh, "root", .02); s.limb(V(.07, .80, 0), V(.13, .92, 0), .020, .022, wh, "root", .01); s.ball(V(.14, .93, 0), V(.036, .028, .026), wh, "root", .01); s.limb(V(.17, .93, 0), V(.30, .905, 0), .012, .004, bl, "root"); s.limb(V(.12, .95, 0), V(.02, .97, 0), .008, .003, bk, "root")
    return s, dict(voxel=.0100, faces=6500)

def signal(kind):
    """What is left of the railway: a signal nobody has obeyed since, and a heap of coal somebody still counts."""
    s = Prop(2.3); ir, wh, rd, st, wd, co, fl, gn = s.mat((.20, .19, .20), METAL, rough=.5, metal=.3), glaze(s, (.94, .91, .82)), glaze(s, (.84, .18, .12)), s.mat(CONC, STONE), s.mat(WOODY, WOOD), s.mat((.060, .055, .055), STONE, rough=.35), s.mat((1.0, .34, .12), GLOW, glow=3.6), s.mat((.30, 1.0, .50), GLOW, glow=2.4); g = np.random.default_rng(5)
    if kind == 0:
        s.slab(V(0, .0, 0), V(.17, .09, .17), st, "root", bevel=.02); s.limb(V(0, .05, 0), V(0, 1.42, 0), .040, .030, wh, "root"); [s.lathe(V(0, y, 0), [(0, .044), (.10, .043)], rd, "root") for y in (.20, .52, .84)]; s.lathe(V(0, 1.42, 0), [(0, .045), (.03, .05), (.10, .01)], rd, "root")
        s.slab(V(.05, 1.22, .24), V(.014, .055, .25), rd, "root", R=rot(X, -24), bevel=.006); s.slab(V(.055, 1.185, .35), V(.016, .055, .025), wh, "root", R=rot(X, -24)); s.slab(V(.05, 1.12, -.09), V(.030, .055, .040), ir, "root", bevel=.01); s.ball(V(.080, 1.14, -.09), V(.014, .024, .024), fl, "root"); s.ball(V(.080, 1.09, -.09), V(.014, .020, .020), gn, "root")
        for i in range(9): s.limb(V(-.06, .12 + .13 * i, -.055), V(-.06, .12 + .13 * i, .055), .008, .008, ir, "root")
        [s.limb(V(-.06, .05, z), V(-.06, 1.25, z), .010, .010, ir, "root") for z in (.06, -.06)]; s.limb(V(.10, .0, .20), V(.16, .34, .26), .014, .012, ir, "root"); s.ball(V(.16, .35, .26), .022, rd, "root"); s.lit = [(V(.08, 1.12, -.09), .16, .5)]
    else:
        s.slab(V(0, -.02, 0), V(.48, .05, .40), wd, "root", bevel=.01); [s.slab(V(x, .10, z), V(hx, .09, hz), wd, "root", bevel=.006) for x, z, hx, hz in ((-.47, 0, .02, .40), (0, .39, .48, .02), (0, -.39, .48, .02))]
        for i in range(60): r = .36 * np.sqrt(g.random()); a = g.uniform(0, 6.28); q = g.uniform(.045, .085); s.slab(V(np.cos(a) * r * 1.1, .05 + (.36 - r) * .85 * g.uniform(.8, 1), np.sin(a) * r), V(q, q * .8, q), co, "root", .008, R=rot(Y, g.uniform(0, 90)) @ rot(X, g.uniform(0, 60)), bevel=.02)
        s.limb(V(.34, .06, .16), V(.10, .66, .20), .014, .014, wd, "root"); s.slab(V(.37, .03, .155), V(.012, .10, .07), ir, "root", R=rot(Z, 22), bevel=.004); s.slab(V(.09, .68, .20), V(.012, .012, .05), wd, "root")
    return s, dict(voxel=.0090, faces=7500)

ALL = {f.__name__: (f, None) for f in (tower, robot, shoe, station, bandstand, hippo, watertower, barge)}
ALL.update({f"{n}{k}": (f, k) for n, f in (("hyac", hyac), ("rocks", rocks), ("signal", signal)) for k in range(2)})
