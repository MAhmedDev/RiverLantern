"""The animals of Iquitos, its two bosses, and the mototaxi with everybody in it. make_creatures.py hands over its tools with use()."""
def use(m): globals().update({k: v for k, v in vars(m).items() if not k.startswith("__")}); return ALL_()

def blotch(p, f, seed=0.0): return wob(p, f, seed)

def tigrillo():
    """An ocelot, which is a cat that was painted by somebody with a lot of time. Eats at the harbour, never pays."""
    s = Creature(dict(hips=(0, .60, 0), head=(.40, .88, 0), skirt_b=(-.58, .80, 0), arm_r=(.32, .58, .16), arm_l=(.32, .58, -.16), leg_r=(-.40, .56, .17), leg_l=(-.40, .56, -.17), hair=(0, 9, 0)), BEAST)
    fur, spot, pale, nose, eye, pup, rust = s.mat((.80, .52, .20), HAIR), s.mat((.085, .040, .022), HAIR), s.mat((.96, .90, .76), HAIR), s.mat((.70, .30, .28), LEATHER), s.mat((.98, .72, .20), GLOW, glow=1.1), s.mat((.02, .02, .02), LEATHER, rough=.1), s.mat((.62, .30, .085), HAIR)
    s.ball(V(.20, .74, 0), V(.33, .265, .225), fur, "chest", .10); s.ball(V(-.28, .72, 0), V(.39, .265, .245), fur, "chest", .12); s.ball(V(-.04, .58, 0), V(.44, .16, .19), pale, "chest", .05); s.ball(V(.40, .70, 0), V(.15, .19, .15), pale, "chest", .05)
    h = V(.60, 1.02, 0); s.limb(V(.32, .84, 0), h, .18, .165, fur, "head", .08); s.ball(h, V(.215, .190, .220), fur, "head", .05); [s.ball(h + V(.135, -.065, .072 * z), V(.100, .070, .082), pale, "head", .025) for z in (1, -1)]; s.ball(h + V(.14, -.125, 0), V(.07, .05, .07), pale, "head", .02); s.ball(h + V(.232, -.030, 0), V(.026, .024, .036), nose, "head", .004)
    for z in (1, -1):
        s.ball(h + V(.155, .050, .098 * z), V(.054, .054, .054), eye, "head", .002); s.ball(h + V(.199, .052, .112 * z), V(.016, .030, .020), pup, "head", .002); s.limb(h + V(.190, .115, .050 * z), h + V(.135, .105, .160 * z), .020, .014, spot, "head", .01); s.ball(h + V(.165, .000, .096 * z), V(.040, .016, .040), pale, "head", .01)
        s.ball(h + V(-.03, .185, .150 * z), V(.045, .095, .080), fur, "head", .03, rot(X, 18 * z)); s.ball(h + V(.000, .185, .152 * z), V(.026, .066, .052), nose, "head", .008, rot(X, 18 * z)); [s.limb(h + V(.19, -.06, .08 * z), h + V(.22, -.04 - .040 * i, .27 * z), .011, .008, pale, "head", .002) for i in range(3)]
        for b, x, y, r in (("arm_", .32, .62, .115), ("leg_", -.40, .60, .150)):
            q = b + ("r" if z > 0 else "l"); m = V(x + (.02 if b == "arm_" else -.10), .29, .175 * z); s.limb(V(x, y, .15 * z), m, r, .074, fur, q, .06); s.limb(m, V(x + .02, .09, .175 * z), .070, .060, fur, q, .04); s.ball(V(x + .055, .058, .175 * z), V(.110, .060, .086), pale, q, .02)
    def rings(p):           # rosettes: a dark ring round a rusty middle, stretched along the body
        q = np.stack([p[:, 0] / .165 + .16 * np.sin(p[:, 1] * 19), np.arctan2(p[:, 2], p[:, 1] - .62) / .62 + .25 * np.sin(p[:, 0] * 7)], 1); row = np.floor(q[:, 1]); u = q[:, 0] + .5 * (row % 2); d = np.hypot((u % 1 - .5) * .165, (q[:, 1] % 1 - .5) * .115); return d
    s.paint(rust, fur, lambda p: rings(p) - .040, "chest", .004); s.paint(spot, fur, lambda p: np.abs(rings(p) - .050) - .013, "chest", .006); s.paint(spot, fur, lambda p: np.abs(p[:, 2]) - .016 + np.maximum(.84 - p[:, 1], 0), "chest", .006)
    for q, x in (("arm_r", .32), ("arm_l", .32), ("leg_r", -.42), ("leg_l", -.42)): s.paint(spot, fur, lambda p, x=x: np.hypot((p[:, 1] % .10) - .05, ((np.arctan2(p[:, 2] - np.sign(p[:, 2]) * .17, p[:, 0] - x) * .10 + .05 * np.floor(p[:, 1] / .10)) % .095) - .047) - .022, q, .005)
    s.paint(spot, fur, lambda p: np.maximum(np.minimum(np.abs(np.abs(p[:, 2]) - .030) - .010, np.abs(np.abs(p[:, 2]) - .080) - .010), h[1] + .095 - p[:, 1]), "head", .005)
    C, _, _ = s.curve([V(-.56, .78, 0), V(-.80, .74, .02), V(-.98, .92, .05), V(-1.02, 1.16, .06), V(-.92, 1.34, .02)], 13); [s.limb(C[i], C[i + 1], .070 - .002 * i, .068 - .002 * i, spot if i % 3 == 2 else fur, "skirt_b", .010) for i in range(12)]; s.ball(C[12], .046, spot, "skirt_b", .02)
    return s, dict(voxel=.0105, faces=10500)

def lobo():
    """A giant river otter. Local name: wolf of the river. Holds a fish the way others hold a grudge."""
    s = Creature(dict(hips=(0, .34, 0), head=(.34, .62, 0), skirt_b=(-.62, .32, 0), arm_r=(.24, .32, .17), arm_l=(.24, .32, -.17), leg_r=(-.42, .28, .18), leg_l=(-.42, .28, -.18), hair=(0, 9, 0)), BEAST)
    fur, dark, bib, nose, eye, web, fish, fin, w = s.mat((.30, .165, .080), HAIR, rough=.45), s.mat((.185, .095, .050), HAIR, rough=.45), s.mat((.95, .86, .62), HAIR), s.mat((.05, .035, .035), LEATHER, rough=.25), s.mat((.03, .02, .02), LEATHER, rough=.05), s.mat((.13, .075, .050), LEATHER), glaze_(s, (.62, .70, .70)), glaze_(s, (.88, .34, .18)), s.mat((.98, .96, .90), GLOSS_(), rough=.1)
    s.ball(V(.10, .43, 0), V(.38, .235, .245), fur, "chest", .12); s.ball(V(-.34, .35, 0), V(.42, .235, .255), fur, "chest", .14); s.ball(V(.27, .42, 0), V(.20, .18, .16), bib, "chest", .02)
    h = V(.48, .86, 0); s.limb(V(.16, .50, 0), h, .205, .155, fur, "head", .09); s.limb(V(.30, .50, 0), V(.52, .74, 0), .125, .105, bib, "head", .03); s.ball(h + V(.02, .01, 0), V(.215, .150, .185), fur, "head", .05); s.ball(h + V(.17, -.055, 0), V(.115, .078, .135), fur, "head", .04); [s.ball(h + V(.215, -.060, .055 * z), V(.075, .052, .064), bib, "head", .015) for z in (1, -1)]; s.ball(h + V(.275, -.012, 0), V(.030, .026, .052), nose, "head", .004); s.ball(h + V(.18, -.125, 0), V(.10, .035, .085), bib, "head", .02)
    for z in (1, -1):
        s.ball(h + V(.135, .062, .100 * z), .040, eye, "head", .002); s.ball(h + V(.165, .082, .108 * z), .011, w, "head", .001); s.ball(h + V(-.07, .085, .165 * z), V(.034, .042, .026), dark, "head", .012); [s.limb(h + V(.22, -.05, .09 * z), h + V(.20, -.03 - .045 * i, .30 * z), .010, .007, bib, "head", .002) for i in range(3)]
        for b, x, y, r in (("arm_", .24, .34, .100), ("leg_", -.42, .28, .140)): q = b + ("r" if z > 0 else "l"); s.limb(V(x, y, .15 * z), V(x + .02, .10, .215 * z), r, .062, fur, q, .05); s.ball(V(x + .085, .045, .225 * z), V(.135, .036, .100), web, q, .02); [s.limb(V(x + .11, .045, (.225 + d) * z), V(x + .215, .030, (.225 + d * 1.35) * z), .024, .012, web, q, .01) for d in (-.06, 0, .06)]
    C, _, _ = s.curve([V(-.62, .33, 0), V(-.88, .20, .02), V(-1.14, .13, .06), V(-1.38, .16, .04)], 12); [s.limb(C[i], C[i + 1], .135 - .0085 * i, .127 - .0085 * i, fur if i < 8 else dark, "skirt_b", .03, flat=(1, 1.35, 1)) for i in range(11)]
    c = h + V(.265, -.105, 0); s.limb(c + V(0, 0, -.20), c + V(.01, .01, .14), .062, .072, fish, "head", .02, flat=(1, .8, 1)); s.limb(c + V(.01, .01, .14), c + V(.02, .0, .26), .070, .034, fish, "head", .02); s.limb(c + V(0, 0, -.20), c + V(-.01, .05, -.33), .026, .070, fin, "head", .01, flat=(2.2, 1, 1)); s.limb(c + V(0, .055, -.04), c + V(0, .115, .06), .012, .030, fin, "head", .01, flat=(2, 1, 1)); [s.ball(c + V(.068 * x, .024, .19), .017, eye, "head", .001) for x in (1, -1)]; s.limb(c + V(.075, .0, .11), c + V(.03, -.05, .16), .008, .010, fin, "head", .003)
    return s, dict(voxel=.0105, faces=9500)

def motelo():
    """A tortoise who has carried the same roof since before there was a town. Somebody planted something on it."""
    s = Creature(dict(hips=(0, .40, 0), head=(.46, .46, 0), skirt_b=(-.60, .30, 0), arm_r=(.34, .34, .36), arm_l=(.34, .34, -.36), leg_r=(-.38, .34, .36), leg_l=(-.38, .34, -.36), hair=(0, 9, 0)), BEAST)
    sh, sc, rim, sk, dot, eye, bel, pot, lf, fl, claw = s.mat((.120, .070, .038), LEATHER, rough=.60), s.mat((.72, .47, .16), LEATHER, rough=.50), s.mat((.30, .175, .075), LEATHER, rough=.55), s.mat((.20, .165, .12), LEATHER, rough=.65), s.mat((.95, .42, .10), LEATHER, rough=.5), s.mat((.03, .02, .02), LEATHER, rough=.05), s.mat((.78, .62, .34), LEATHER, rough=.5), s.mat((.72, .36, .20), STONE), s.mat((.18, .42, .10), CLOTH), s.mat((.94, .26, .34), CLOTH), s.mat((.70, .60, .42), STONE)
    s.ball(V(0, .50, 0), V(.62, .40, .52), sh, "chest", .02); s.slab(V(0, .20, 0), V(.8, .10, .8), sh, "chest", cut=True); s.ball(V(0, .34, 0), V(.60, .13, .50), bel, "chest", .02)
    dome = lambda x, z: .50 + .40 * np.sqrt(max(.0, 1 - (x / .62) ** 2 - (z / .52) ** 2))
    plates = [(x, 0, .155) for x in (-.36, -.12, .12, .36)] + [(x, z, .145) for z in (.26, -.26) for x in (-.26, 0, .26)] + [(np.cos(a) * .535, np.sin(a) * .450, .105) for a in np.arange(12) * np.pi / 6 + .26]
    for x, z, r in plates:       # each plate a little hill with a light top
        n = V(x / .62 ** 2, (dome(x, z) - .5) / .40 ** 2, z / .52 ** 2); n /= np.linalg.norm(n); p = V(x, dome(x, z), z); a = np.cross(n, V(0, 0, 1)); a /= np.linalg.norm(a); R = np.stack([a, n, np.cross(a, n)], 1)
        s.lathe(p - n * .03, [(0, r), (.045, r * .86), (.075, r * .52), (.092, r * .20)], rim, "chest", .004, R=R); s.lathe(p + n * .040, [(0, r * .50), (.040, r * .22), (.050, r * .08)], sc, "chest", .002, R=R)
    for i in range(18): a = i * np.pi / 9; p = V(np.cos(a) * .60, .385, np.sin(a) * .505); s.ball(p, V(.085, .070, .095), rim if i % 2 else sc, "chest", .010, rot(Y, -np.degrees(a)))
    h = V(.80, .66, 0); s.limb(V(.46, .42, 0), V(.68, .56, 0), .115, .095, sk, "head", .04); s.ball(h, V(.165, .125, .130), sk, "head", .04); s.ball(h + V(.12, -.030, 0), V(.075, .070, .095), sk, "head", .03); s.limb(h + V(.165, -.055, .06), h + V(.185, -.058, 0), .012, .014, rim, "head", .004); s.limb(h + V(.165, -.055, -.06), h + V(.185, -.058, 0), .012, .014, rim, "head", .004)
    for z in (1, -1):
        s.ball(h + V(.085, .050, .098 * z), .042, eye, "head", .002); s.ball(h + V(.080, .088, .098 * z), V(.054, .022, .046), dot, "head", .006, rot(X, 14 * z)); s.ball(h + V(-.04, .075, .092 * z), V(.045, .026, .030), dot, "head", .004); s.ball(h + V(.01, -.03, .125 * z), V(.040, .026, .014), dot, "head", .004)
        for b, x in (("arm_", .36), ("leg_", -.40)):
            q = b + ("r" if z > 0 else "l"); s.limb(V(x, .34, .34 * z), V(x + .05, .08, .47 * z), .125, .115, sk, q, .04); s.ball(V(x + .06, .055, .48 * z), V(.130, .055, .115), sk, q, .02); [s.ball(V(x + .165, .035, (.48 + d) * z), V(.030, .020, .020), claw, q, .004) for d in (-.06, 0, .06)]; [s.ball(V(x + .10 + .03 * (i % 2), .15 + .065 * i, (.555 - .025 * i) * z), V(.032, .026, .022), dot, q, .003) for i in range(3)]
    s.limb(V(-.58, .32, 0), V(-.76, .22, .02), .055, .018, sk, "skirt_b", .02); s.lathe(V(-.04, .90, 0), [(0, .085), (.13, .115), (.15, .125), (.165, .120)], pot, "chest"); s.ball(V(-.04, 1.07, 0), V(.11, .02, .11), sh, "chest", .004)
    for i, (a, b) in enumerate(AROUND(7)): q = V(-.04, 1.06, 0); m = q + V(a * .11, .15 + .03 * (i % 2), b * .11); s.limb(q, m, .014, .040, lf, "chest", .01); s.limb(m, m + V(a * .10, -.02, b * .10), .040, .006, lf, "chest", .01)
    [s.ball(V(-.04 + a * .055, 1.27 + .02 * i, b * .055), V(.050, .040, .050), fl, "chest", .01) for i, (a, b) in enumerate(AROUND(3))]; return s, dict(voxel=.0110, faces=9500)

def hut(s, o, R, k, b, wall, roof, dark, fl, wd):
    """A house on poles, small enough to ride on something."""
    o = V(*o); s.slab(o + R @ V(0, .17, 0) * k, V(.115, .075, .095) * k, wall, b, R=R, bevel=.005); [s.limb(o + R @ V(x * .10, -.08, z * .08) * k, o + R @ V(x * .10, .12, z * .08) * k, .011 * k, .011 * k, wd, b) for x in (1, -1) for z in (1, -1)]; s.slab(o + R @ V(.02, .095, 0) * k, V(.150, .010, .115) * k, wd, b, R=R)
    [s.slab(o + R @ V(0, .290, .062 * d) * k, V(.150, .013, .090) * k, roof, b, R=R @ rot(X, 36 * d), bevel=.004) for d in (1, -1)]; s.slab(o + R @ V(.116, .165, -.035) * k, V(.006, .052, .022) * k, dark, b, R=R); s.slab(o + R @ V(.117, .185, .040) * k, V(.006, .022, .022) * k, fl, b, R=R)
def palmlet(s, o, h, r, b, tr, lf, n=8, lean=.05):
    o = V(*o); t = o + V(lean, h, 0); s.limb(o, t, .024, .017, tr, b)
    for i, (a, c) in enumerate(AROUND(n)): m = t + V(a * r * .55, r * (.34 if i % 2 else .16), c * r * .55); s.limb(t, m, .014, .034, lf, b, .008, flat=(1, 1.6, 1)); s.limb(m, t + V(a * r, -r * .28, c * r), .034, .006, lf, b, .008, flat=(1, 1.6, 1))

def yacumama():
    """Mother of the river. So long that nobody has seen both ends on the same day; a family lives on the third coil and pays no rent."""
    s = Creature(dict(hips=(0, .35, 0), chest=(0, .8, 0), head=(-.06, .84, 0), skirt_b=(-.72, .30, -.30), cape1=(-.10, 1.52, 0), hair=(0, 9, 0)), BEAST, size=2.15)
    mud, foam, sk, dk, ye, bel, eye, pup, red, tong, fang = s.mat((.20, .125, .060), GLASS, rough=.10), s.mat((.84, .76, .60), CLOTH, rough=.5), s.mat((.115, .235, .100), LEATHER, rough=.26), s.mat((.035, .060, .035), LEATHER, rough=.24), s.mat((.80, .58, .13), LEATHER, rough=.3), s.mat((.86, .74, .42), LEATHER, rough=.34), s.mat((1.0, .66, .12), GLOW, glow=3.0), s.mat((.03, .02, .02), LEATHER, rough=.05), s.mat((.62, .13, .12), LEATHER, rough=.3), s.mat((.88, .16, .18), LEATHER, rough=.3), s.mat((.96, .92, .80), STONE, rough=.3)
    lily, rim, pk, moss, wall, roof, wd, fl, lf = s.mat((.20, .40, .13), LEATHER, rough=.5), s.mat((.42, .22, .16), LEATHER, rough=.5), s.mat((.95, .52, .62), CLOTH), s.mat((.16, .28, .07), HAIR), s.mat((.26, .56, .60), WOOD), s.mat((.74, .58, .30), CLOTH), s.mat((.40, .27, .17), WOOD), s.mat((1.0, .80, .42), GLOW, glow=3.0), s.mat((.14, .38, .08), CLOTH)
    s.lathe(V(0, 0, 0), [(0, .98), (.06, .90), (.13, .74), (.20, .55)], mud, "root", folds=11, amp=.05); [s.ball(V(np.cos(a) * r, .055 + .03 * np.sin(5 * a), np.sin(a) * r), V(.085, .030, .060), foam, "root", .02, rot(Y, -np.degrees(a) + 90)) for a, r in zip(np.linspace(0, 6.28, 27)[:-1], np.tile([.93, .86, .97], 9))]
    # two coils on the water, then the neck goes up
    def body(P, W, b, n):
        C, _, _ = s.curve(P, n); w = np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(W)), W)
        for i in range(n - 1): s.limb(C[i], C[i + 1], w[i], w[i + 1], sk, b[int(i / (n - 1) * len(b))], .03)
        return C, w
    turn = lambda r, y0, y1, a0, a1, n: [V(np.cos(a) * r, y0 + (y1 - y0) * t, np.sin(a) * r) for a, t in zip(np.linspace(a0, a1, n), np.linspace(0, 1, n))]
    A, wa = body([V(-.98, .06, -.62), V(-.74, .20, -.44)] + turn(.62, .22, .30, 3.7, 8.6, 9), (.045, .13, .175, .190, .195), ["skirt_b", "root", "root", "root", "root", "root"], 34)
    B, wb = body(turn(.58, .34, .52, 8.6, 11.6, 6) + turn(.44, .60, .74, 12.2, 15.2, 6), (.195, .205, .205, .200), ["root", "chest", "chest"], 30)
    N, wn = body([B[-1], V(-.36, .92, .16), V(-.30, 1.14, .02), V(-.16, 1.40, -.02), V(.02, 1.64, 0), V(.20, 1.80, 0)], (.200, .190, .172, .150, .138), ["chest", "head", "head", "head", "head"], 22)
    for C, w, b in ((A, wa, "root"), (B, wb, "chest"), (N, wn, "head")):      # blotches in pairs along the back, each with a yellow rim
        for i in range(2, len(C) - 2, 3):
            d = C[i + 1] - C[i]; d /= np.linalg.norm(d); u = V(0, 1, 0) - d * d[1]; u = u / np.linalg.norm(u) if np.linalg.norm(u) > .3 else V(-1, 0, 0); sd = np.cross(d, u); R = np.stack([d, u, sd], 1); bb = "skirt_b" if C is A and i < 6 else b
            for z in (1, -1): p = C[i] + (u * .80 + sd * z * .60) * w[i]; Q = np.stack([d, (u * .80 + sd * z * .60), np.cross(d, u * .80 + sd * z * .60)], 1); s.ball(p, V(.080, .030, .070) * (w[i] / .17), ye, bb, .003, Q); s.ball(p + Q @ V(0, .012, 0), V(.056, .030, .048) * (w[i] / .17), dk, bb, .002, Q)
    for i in range(5, 21): d = N[i + 1] - N[i]; d /= np.linalg.norm(d); f = np.cross(V(0, 0, 1), d); f = -f; s.slab(N[i] + f * wn[i] * .74, V(.050, .024, .098 * wn[i] / .15), bel, "head", .012, R=np.stack([f, d, np.cross(f, d)], 1), bevel=.02)      # belly plates
    H = V(.34, 1.86, 0); s.ball(H + V(-.06, .02, 0), V(.215, .150, .205), sk, "head", .06); s.ball(H + V(.16, -.010, 0), V(.215, .100, .165), sk, "head", .07); s.limb(H + V(-.05, -.115, 0), H + V(.27, -.165, 0), .105, .062, bel, "head", .04, flat=(1, 1, .72)); s.limb(H + V(.02, -.088, 0), H + V(.31, -.095, 0), .060, .045, red, "head", .01, flat=(1, 1, .50))
    for z in (1, -1):
        s.ball(H + V(.075, .105, .130 * z), V(.075, .066, .062), eye, "head", .003); s.ball(H + V(.118, .118, .160 * z), V(.018, .046, .022), pup, "head", .002); s.limb(H + V(.175, .150, .085 * z), H + V(-.03, .190, .175 * z), .038, .030, dk, "head", .02); s.ball(H + V(.340, .040, .050 * z), V(.018, .014, .014), dk, "head", .002)
        s.limb(H + V(-.02, .02, .195 * z), H + V(.24, -.015, .150 * z), .020, .012, ye, "head", .006); s.limb(H + V(-.02, .02, .195 * z), H + V(-.24, .04, .165 * z), .020, .010, ye, "head", .006); s.limb(H + V(.285, -.075, .085 * z), H + V(.290, -.150, .080 * z), .016, .003, fang, "head", .002)
    s.limb(H + V(.28, -.115, 0), H + V(.46, -.16, 0), .013, .011, tong, "head"); [s.limb(H + V(.46, -.16, 0), H + V(.56, -.15, .05 * z), .011, .004, tong, "head") for z in (1, -1)]
    # a lily leaf for a hat, with the flower on it; weed hanging down her neck
    s.lathe(H + V(-.09, .175, 0), [(-.012, .165), (.016, .185), (.030, .185)], lily, "head", R=rot(Z, 10)); s.ring(H + V(-.09, .195, 0), .180, .013, rim, "head", R=rot(Z, 10)); q = H + V(-.12, .21, .03)
    [s.limb(q, q + V(a * .085, .055 + .035 * k, b * .085) * (1 - .25 * k), .010, .024, pk, "head", .003) for k in range(3) for a, b in AROUND(8 - k, k * .4)]; s.ball(q + V(0, .05, 0), .026, ye, "head", .002)
    for i in range(7): z = -.18 + .06 * i; o = H + V(-.20 - .03 * abs(np.cos(i)), .04, z); s.limb(o, o + V(-.10, -.20, .02), .020, .024, moss, "head", .01); s.limb(o + V(-.10, -.20, .02), o + V(-.10, -.40 - .06 * (i % 3), .03), .024, .008, moss, "head", .01)
    p = B[4]; g = np.random.default_rng(4); hut(s, V(.16, .60, .56), rot(Y, -52), 1.45, "root", wall, roof, dk, fl, wd); palmlet(s, V(.40, .46, .44), .40, .24, "root", wd, lf); [s.ball(V(np.cos(a) * .60, .50 + .03 * np.sin(a * 9), np.sin(a) * .60), V(.11, .035, .09), moss, "root", .03) for a in g.uniform(.4, 1.6, 7)]
    for a, r, k in ((3.0, .84, .15), (5.2, .86, .13), (.1, .88, .12)): c = V(np.cos(a) * r, .115, np.sin(a) * r); s.lathe(c, [(-.02, k), (.022, k)], lily, "root"); s.ring(c + V(0, .018, 0), k, .014, rim, "root")
    s.lit = [(V(.30, .85, .70), .2, .3)]; return s, dict(voxel=.0110, faces=26000)

def isla():
    """For forty years it was the island opposite the market. Then somebody lit a cooking fire on it and it opened one eye."""
    s = Creature(dict(hips=(0, .52, 0), chest=(0, .6, 0), head=(.62, .64, 0), arm_r=(.42, .46, .44), arm_l=(.42, .46, -.44), leg_r=(-.44, .46, .44), leg_l=(-.44, .46, -.44), skirt_b=(-.78, .52, 0), hair=(-.16, 1.18, -.20)), BEAST, size=2.05)
    sk, dk, bel, ridge, eye, pup, tooth, gum, claw = s.mat((.150, .170, .095), LEATHER, rough=.45), s.mat((.065, .072, .045), LEATHER, rough=.45), s.mat((.74, .66, .40), LEATHER, rough=.5), s.mat((.22, .22, .12), STONE, rough=.7), s.mat((1.0, .72, .14), GLOW, glow=2.8), s.mat((.03, .02, .02), LEATHER, rough=.05), s.mat((.96, .91, .78), STONE, rough=.35), s.mat((.70, .26, .22), LEATHER, rough=.35), s.mat((.30, .24, .16), STONE, rough=.4)
    earth, grass, wall, roof, wd, fl, lf, hot, cl1, cl2 = s.mat((.36, .19, .10), STONE, rough=.95), s.mat((.22, .38, .08), HAIR), s.mat((.84, .42, .26), WOOD), s.mat((.76, .60, .32), CLOTH), s.mat((.40, .27, .17), WOOD), s.mat((1.0, .80, .42), GLOW, glow=3.0), s.mat((.14, .38, .08), CLOTH), s.mat((1.0, .56, .08), GLOW, glow=2.8), s.mat((.90, .30, .20), CLOTH), s.mat((.95, .90, .80), CLOTH); g = np.random.default_rng(6)
    s.ball(V(-.06, .60, 0), V(.80, .36, .50), sk, "chest", .12); s.ball(V(-.04, .44, 0), V(.74, .25, .43), bel, "chest", .05); s.ball(V(.50, .60, 0), V(.32, .27, .36), sk, "chest", .10)
    # the island on its back
    s.ball(V(-.12, .86, 0), V(.62, .20, .43), earth, "chest", .03); s.ball(V(-.12, .915, 0), V(.60, .18, .415), grass, "chest", .03); [s.ball(V(-.12 + np.cos(a) * .60, .86 + .03 * np.sin(a * 5), np.sin(a) * .415), V(.10, .055, .085), grass, "chest", .04) for a in np.linspace(0, 6.28, 17)[:-1]]
    hut(s, V(-.30, 1.08, .10), rot(Y, -62), 1.75, "chest", wall, roof, dk, fl, wd); palmlet(s, V(.16, 1.02, -.12), .66, .36, "chest", wd, lf, 9, .10); palmlet(s, V(-.54, .98, -.20), .46, .28, "chest", wd, lf, 8, -.08); palmlet(s, V(.30, 1.0, .18), .34, .22, "chest", wd, lf, 7, .05)
    a, b = V(.17, 1.36, -.10), V(-.12, 1.40, .10); s.limb(a, b, .006, .006, cl2, "chest"); [s.slab(a + (b - a) * t + V(0, -.055, 0), V(.030, .052, .006), (cl1, cl2)[i % 2], "chest", R=rot(Y, 35)) for i, t in enumerate((.25, .5, .75))]
    s.joints["hair"] = V(.06, 1.10, .22); flame(s, V(.06, 1.09, .22), .17, hot); [s.limb(V(.06 + c * .07, 1.085, .22 + d * .07), V(.06, 1.13, .22), .014, .012, wd, "chest") for c, d in AROUND(5)]
    # head: long, flat, patient
    H = V(.92, .72, 0); s.ball(H + V(-.12, .04, 0), V(.27, .19, .27), sk, "head", .08); s.limb(H + V(.0, .035, 0), H + V(.50, .010, 0), .165, .115, sk, "head", .06, flat=(1, 1.35, .82)); s.ball(H + V(.555, .045, 0), V(.105, .070, .115), sk, "head", .03); s.limb(H + V(-.12, -.135, 0), H + V(.50, -.120, 0), .150, .100, bel, "head", .04, flat=(1, 1.7, .80)); s.limb(H + V(.0, -.058, 0), H + V(.52, -.058, 0), .150, .108, gum, "head", .006, flat=(1, 2.6, .80))
    for z in (1, -1):
        s.ball(H + V(.03, .190, .135 * z), V(.110, .095, .090), sk, "head", .04); s.ball(H + V(.075, .205, .165 * z), V(.070, .068, .062), eye, "head", .003); s.ball(H + V(.122, .212, .188 * z), V(.018, .048, .022), pup, "head", .002); s.limb(H + V(.150, .262, .125 * z), H + V(-.03, .275, .200 * z), .034, .028, dk, "head", .02); s.ball(H + V(.600, .110, .045 * z), V(.032, .026, .026), dk, "head", .01)
        for i in range(8): x = .06 + .068 * i; w = .200 - .062 * (x / .5); s.limb(H + V(x, -.032, w * z), H + V(x + .004, -.105 - .025 * (i % 2), (w + .012) * z), .021, .004, tooth, "head", .002); s.limb(H + V(x + .034, -.090, (w - .005) * z), H + V(x + .034, -.026, (w + .010) * z), .018, .004, tooth, "head", .002)
        [s.ball(H + V(.10 + .09 * i, .115 - .012 * i, (.10 - .012 * i) * z), V(.042, .028, .030), ridge, "head", .012) for i in range(5)]
        for b_, x in (("arm_", .42), ("leg_", -.46)):
            q = b_ + ("r" if z > 0 else "l"); s.limb(V(x, .50, .38 * z), V(x - .05, .30, .62 * z), .180, .135, sk, q, .06); s.limb(V(x - .05, .30, .62 * z), V(x + .04, .08, .64 * z), .130, .110, sk, q, .04); s.ball(V(x + .10, .055, .65 * z), V(.165, .060, .135), sk, q, .03); [s.limb(V(x + .20, .055, (.65 + d) * z), V(x + .30, .022, (.65 + d * 1.25) * z), .036, .008, claw, q, .008) for d in (-.085, 0, .085)]; [s.ball(V(x - .02 + .05 * i, .40 - .05 * i, (.60 + .03 * i) * z), V(.05, .035, .04), ridge, q, .012) for i in range(3)]
        for i in range(8): s.ball(V(.52 - .17 * i, .70 + .05 * np.sin(i), (.425 + .035 * np.sin(np.pi * i / 7)) * z), V(.070, .045, .050), ridge, "chest", .014)
    C, _, _ = s.curve([V(-.74, .58, 0), V(-1.02, .46, .06), V(-1.28, .30, .20), V(-1.44, .20, .44)], 13); w = [.27 - .0195 * i for i in range(13)]; [s.limb(C[i], C[i + 1], w[i], w[i + 1], sk, "skirt_b", .05) for i in range(12)]
    for i in range(12): [s.limb(C[i] + V(0, w[i] * .75, .055 * z * (i < 7)), C[i] + V(-.035, w[i] * .85 + .095 - .003 * i, .070 * z * (i < 7)), .040, .010, ridge, "skirt_b", .012) for z in ((1, -1) if i < 7 else (0,))]
    s.lit = [(V(.06, 1.12, .22), .18, .6), (V(-.20, 1.35, .28), .2, .3)]; return s, dict(voxel=.0112, faces=28000)

def glaze_(s, c): return s.mat(c, LEATHER, rough=.16)
def GLOSS_(): return LEATHER

def mototaxi(paint=(.80, .13, .08), roof=(.12, .42, .50), lit=True):
    """Three wheels, one bench, no doors, and a horn that plays the first half of a cumbia. Wheels turn with the walk phase; it points along +X."""
    s = Creature(dict(hips=(0, 5, 0), cape1=(.82, .20, 0), cape2=(-.46, .20, 0), hair=(0, 9, 0)), dict(PEOPLE, cape1=WHEEL, cape2=WHEEL), floor=-.02)
    bd, cr, ty, rm, st, rf, ch, ye = glaze_(s, paint), glaze_(s, (.95, .90, .74)), s.mat((.05, .05, .055), LEATHER, rough=.8), s.mat((.76, .77, .80), METAL, rough=.2), s.mat((.13, .09, .07), LEATHER, rough=.5), s.mat(roof, CLOTH, rough=.7), s.mat((.66, .68, .70), METAL, rough=.22), s.mat((.96, .72, .18), CLOTH); lamp, tail = (s.mat((1.0, .92, .70), GLOW, glow=4.0), s.mat((1.0, .15, .06), GLOW, glow=3.0)) if lit else (s.mat((.90, .88, .78), LEATHER, rough=.08), s.mat((.62, .06, .04), LEATHER, rough=.12)); R9 = rot(X, 90)
    for b, x, zs in (("cape1", .82, (0,)), ("cape2", -.46, (.45, -.45))):
        for z in zs: c = V(x, .20, z); s.ring(c, .152, .048, ty, b, R=R9); s.lathe(c, [(-.026, .106), (.026, .106)], rm, b, R=R9); [s.ball(c + V(a * .068, e * .068, k * .030), V(.020, .020, .010), ty, b) for a, e in AROUND(5) for k in (1, -1)]
    [s.limb(V(.82, .22, .075 * z), V(.63, .80, .075 * z), .022, .022, ch, "root") for z in (1, -1)]; s.ball(V(.82, .395, 0), V(.185, .042, .078), bd, "root", .01, rot(Z, -8)); s.limb(V(.61, .84, -.27), V(.61, .84, .27), .018, .018, ch, "root"); [s.limb(V(.61, .84, .18 * z), V(.585, .835, .30 * z), .028, .028, st, "root") for z in (1, -1)]
    s.ball(V(.71, .70, 0), V(.080, .088, .090), bd, "root", .02); s.ball(V(.768, .70, 0), V(.026, .064, .064), lamp, "root"); s.ring(V(.762, .70, 0), .066, .011, ch, "root", R=rot(Z, 90)); s.limb(V(.56, .56, 0), V(.24, .57, 0), .110, .085, bd, "root", .02); s.limb(V(.26, .645, 0), V(-.02, .645, 0), .075, .085, st, "root", .01); s.slab(V(.36, .31, 0), V(.15, .10, .09), ch, "root", bevel=.03); s.limb(V(.56, .36, 0), V(-.42, .24, 0), .036, .036, st, "root")
    s.slab(V(-.44, .335, 0), V(.38, .040, .37), bd, "root", bevel=.03); s.slab(V(-.78, .58, 0), V(.055, .25, .37), bd, "root", bevel=.04)
    for z in (1, -1): s.slab(V(-.50, .47, .380 * z), V(.29, .11, .022), bd, "root", bevel=.02); s.slab(V(-.50, .48, .400 * z), V(.23, .030, .010), cr, "root"); s.ball(V(-.46, .38, .45 * z), V(.225, .055, .070), bd, "root", .01); s.ball(V(-.838, .50, .28 * z), V(.018, .042, .046), tail, "root"); s.limb(V(-.12, .37, .35 * z), V(-.12, 1.27, .35 * z), .016, .016, ch, "root"); s.limb(V(-.80, .37, .35 * z), V(-.80, 1.27, .35 * z), .016, .016, ch, "root"); s.limb(V(-.12, .72, .35 * z), V(-.80, .72, .35 * z), .012, .012, ch, "root")
    s.slab(V(-.56, .485, 0), V(.17, .055, .33), st, "root", bevel=.03); s.slab(V(-.70, .68, 0), V(.040, .15, .33), st, "root", bevel=.03); s.slab(V(-.843, .66, 0), V(.008, .055, .20), cr, "root")
    s.add(lambda p: np.maximum(np.abs(p[:, 1] - 1.32 + .15 * (p[:, 2] / .42) ** 2 + .05 * ((p[:, 0] + .42) / .5) ** 2) - .020, np.maximum(np.abs(p[:, 0] + .42) - .50, np.abs(p[:, 2]) - .43)) * .8, V(-.95, 1.05, -.45), V(.12, 1.37, .45), rf, "root", .01)
    for i in range(11): z = -.40 + .08 * i; s.ball(V(.085, 1.245 - .15 * (z / .42) ** 2, z), V(.012, .036, .032), ye if i % 2 else cr, "root", .002)
    return s, dict(voxel=.0095, faces=9000)
def aboard(who):
    """The people in it, made to its measure: a driver, and whoever fits on the bench. That is always one more than you think."""
    s = Creature(dict(hips=(0, 5, 0), cape1=(-.30, 1.0, 0), hair=(0, 9, 0))); hold = ((.585, .855, .30), (.585, .855, -.30)); lap = lambda x: ((x + .24, .72, .09), (x + .24, .72, -.09)); leaf, ban, cre, red, wh = s.mat((.16, .40, .10), CLOTH), s.mat((.60, .64, .18), LEATHER, rough=.45), s.mat((.62, .44, .24), WOOD), glaze_(s, (.86, .20, .12)), glaze_(s, (.96, .93, .85))
    brown, dark = (.52, .31, .19), (.05, .035, .03)
    if who == "bananas":
        g = np.random.default_rng(2)
        for i in range(26): c = V(g.uniform(-.70, -.22), .60 + .075 * (i // 6), g.uniform(-.24, .24)); a = g.uniform(0, 6.28); d = V(np.cos(a), .25, np.sin(a)) * .085; s.limb(c - d, c + V(0, .02, 0), .026, .036, ban, "root", .010); s.limb(c + V(0, .02, 0), c + d, .036, .018, ban, "root", .010)
        [s.limb(V(-.46, .98, 0), V(-.46 + a * .30, .92, b * .26), .02, .05, leaf, "root", .01, flat=(1, 2, 1)) for a, b in AROUND(7)]
    elif who == "abuela": p, c, k, m = sit(s, dict(skin=(.55, .34, .22), hair=(.62, .60, .58), cloth=(.80, .28, .44), metal=(.8, .6, .3)), -.52, .34, .150, .140, (.94, .60, .22), lap(-.52), behind=True, mous=False, y=.545, skirt=s.mat((.20, .42, .56), CLOTH)); s.ball(V(-.27, .76, 0), V(.10, .09, .11), wh, "root", .02); s.ball(V(-.20, .88, .02), V(.050, .055, .050), wh, "root", .02); s.limb(V(-.16, .885, .02), V(-.12, .875, .02), .016, .004, ban, "root"); s.ball(V(-.205, .940, .02), V(.040, .022, .012), red, "root", .006)          # and a hen, who is not for sale
    else:
        for z, coat, hr in ((.17, (.24, .50, .62), dark), (-.17, (.92, .84, .60), (.08, .05, .04))): q = Moved(s, V(0, 0, z), "root"); q.joints = {}; p, c, k, m = sit(q, dict(skin=brown, hair=hr, cloth=(.88, .30, .18), metal=(.8, .6, .3)), -.52, .27, .115, .125, coat, lap(-.52), behind=True, mous=False, y=.545)
    p, c, k, m = sit(s, dict(skin=brown, hair=dark, cloth=(.94, .70, .20), metal=(.2, .16, .14)), .10, .345, .150, .150, {"bananas": (.20, .46, .40), "abuela": (.88, .86, .78)}.get(who, (.86, .34, .16)), hold, mous=who == "abuela", y=.70, trousers=(.16, .22, .30))
    cap = red if who != "abuela" else s.mat((.86, .74, .46), CLOTH); flat_cap(p, c, cap, k)
    return s, dict(voxel=.0090, faces=9000)

def ALL_():
    A = {f.__name__: (f, None) for f in (tigrillo, lobo, motelo, yacumama, isla)}
    P = {"": ((.80, .13, .08), (.12, .42, .50)), "_r": ((.10, .36, .52), (.88, .64, .16)), "_y": ((.95, .66, .10), (.62, .16, .12))}
    A.update({"mototaxi" + k: ((lambda c=c: mototaxi(*c)), None) for k, c in P.items()})
    def idle(c): s, o = mototaxi(*c, lit=False); return s, dict(voxel=.0150, faces=1900)
    A.update({"motopark" + k: ((lambda c=c: idle(c)), None) for k, c in P.items()})
    A.update({"aboard_" + w: ((lambda w=w: aboard(w)), None) for w in ("bananas", "abuela", "school")})
    return A
