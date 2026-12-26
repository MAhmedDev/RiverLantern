"""The animals of Kinshasa, its two bosses, and the minibus with everybody in it. make_creatures.py hands over its tools with use()."""
def use(m): globals().update({k: v for k, v in vars(m).items() if not k.startswith("__")}); return ALL_()
def glaze_(s, c): return s.mat(c, LEATHER, rough=.16)

def goat():
    """Has the right of way everywhere, knows it, and is halfway through somebody's election poster."""
    s = Creature(dict(hips=(0, .56, 0), head=(.36, .78, 0), skirt_b=(-.50, .84, 0), arm_r=(.26, .52, .13), arm_l=(.26, .52, -.13), leg_r=(-.34, .54, .14), leg_l=(-.34, .54, -.14), hair=(0, 9, 0)), BEAST)
    fur, br, dk, horn, eye, pup, pink, paper, ink, rope, bell = s.mat((.93, .87, .76), HAIR), s.mat((.47, .23, .11), HAIR), s.mat((.10, .065, .05), HAIR), s.mat((.36, .29, .23), STONE, rough=.5), s.mat((.98, .76, .22), GLOW, glow=.9), s.mat((.02, .02, .02), LEATHER, rough=.1), s.mat((.82, .50, .46), LEATHER), s.mat((.95, .92, .82), CLOTH), glaze_(s, (.12, .38, .62)), s.mat((.84, .20, .14), CLOTH), s.mat((.88, .64, .24), METAL, rough=.2, metal=.7)
    s.ball(V(.14, .70, 0), V(.30, .235, .20), fur, "chest", .10); s.ball(V(-.22, .69, 0), V(.32, .245, .225), fur, "chest", .10); s.ball(V(.0, .58, 0), V(.34, .17, .19), fur, "chest", .06)
    h = V(.52, 1.12, 0); s.limb(V(.26, .74, 0), h + V(-.05, -.06, 0), .165, .115, fur, "head", .08); s.ball(h, V(.165, .150, .140), br, "head", .04); s.limb(h + V(.05, -.02, 0), h + V(.25, -.115, 0), .115, .082, br, "head", .05); s.ball(h + V(.275, -.115, 0), V(.055, .065, .075), fur, "head", .02); s.limb(h + V(.02, .12, 0), h + V(.24, -.035, 0), .040, .030, fur, "head", .015)
    for z in (1, -1):
        s.ball(h + V(.320, -.095, .030 * z), V(.012, .014, .012), dk, "head", .002); s.ball(h + V(.075, .035, .112 * z), V(.050, .046, .042), eye, "head", .002); s.ball(h + V(.100, .037, .142 * z), V(.032, .012, .012), pup, "head", .001); s.limb(h + V(.115, .092, .070 * z), h + V(.02, .080, .150 * z), .020, .014, dk, "head", .008)
        s.limb(h + V(-.06, .045, .115 * z), h + V(-.10, -.02, .300 * z), .050, .024, br, "head", .02, flat=(1, 1.7, 1)); s.limb(h + V(-.045, .040, .140 * z), h + V(-.08, -.015, .270 * z), .026, .012, pink, "head", .004, flat=(1, 1.7, 1))
        P = [h + V(-.01, .12, .055 * z), h + V(-.05, .27, .075 * z), h + V(-.15, .37, .105 * z), h + V(-.28, .36, .140 * z), h + V(-.34, .26, .165 * z)]; C, _, _ = s.curve(P, 13); [s.limb(C[i], C[i + 1], .046 - .0032 * i, .046 - .0032 * (i + 1) - .004 * (i % 2), horn, "head", .004) for i in range(12)]
        for b, x, y, r in (("arm_", .26, .56, .085), ("leg_", -.34, .58, .125)):
            q = b + ("r" if z > 0 else "l"); m = V(x + (.02 if b == "arm_" else -.07), .30, .125 * z); s.limb(V(x, y, .115 * z), m, r, .052, fur if b == "arm_" else br, q, .05); s.limb(m, V(x + .01, .08, .125 * z), .048, .038, dk, q, .03); s.slab(V(x + .025, .035, .125 * z), V(.048, .036, .040), horn, q, .008, bevel=.016)
    s.paint(br, fur, lambda p: np.hypot((p[:, 0] + .26) * .8, (p[:, 1] - .84) * 1.1) - .20 - .035 * np.sin(np.arctan2(p[:, 1] - .84, p[:, 0] + .26) * 5), "chest", .006); s.paint(br, fur, lambda p: np.hypot(p[:, 0] - .10, p[:, 1] - .66) - .095, "chest", .006)
    [s.limb(h + V(.19, -.18, .018 * k), h + V(.17 - .01 * abs(k), -.34, .012 * k), .026, .006, fur, "head", .01) for k in (-1, 0, 1)]                      # the beard
    s.lathe(V(.36, .86, 0), [(-.022, .165), (.022, .160)], rope, "head", R=rot(Z, -36)); s.lathe(V(.50, .74, 0), [(-.06, .052), (.01, .040), (.03, .012)], bell, "head", R=rot(Z, -10))
    s.limb(V(-.50, .82, 0), V(-.62, .96, 0), .050, .058, br, "skirt_b", .02); s.limb(V(-.62, .96, 0), V(-.61, 1.05, 0), .055, .012, fur, "skirt_b", .02)
    for i in range(3): s.slab(h + V(.345 + .035 * i, -.150 - .045 * i, .035 - .03 * i), V(.050, .008, .085 - .012 * i), paper if i != 1 else ink, "head", R=rot(Z, -40 + 14 * i) @ rot(X, 12 * i), bevel=.004)       # lunch
    return s, dict(voxel=.0102, faces=9500)

def shoebill():
    """Stands still for three hours, then looks at you. Most people apologise."""
    s = Creature(dict(hips=(0, .60, 0), head=(.14, 1.06, 0), arm_r=(9, 0, 0), arm_l=(9, 0, 0), leg_r=(-.02, .60, .12), leg_l=(-.02, .60, -.12), skirt_b=(-.36, .74, 0), hair=(0, 9, 0)), BEAST)
    gr, g2, g3, dk, bl, b2, eye, pup, leg = s.mat((.44, .51, .58), HAIR), s.mat((.32, .38, .46), HAIR), s.mat((.60, .66, .71), HAIR), s.mat((.13, .15, .19), HAIR), s.mat((.88, .66, .40), LEATHER, rough=.32), s.mat((.62, .40, .26), LEATHER, rough=.4), s.mat((1.0, .84, .30), GLOW, glow=1.2), s.mat((.02, .02, .02), LEATHER, rough=.05), s.mat((.17, .16, .18), LEATHER, rough=.6)
    s.ball(V(-.06, .86, 0), V(.38, .25, .24), gr, "chest", .08, rot(Z, 24)); s.ball(V(.08, .92, 0), V(.21, .24, .20), g3, "chest", .07); s.limb(V(.10, 1.0, 0), V(.17, 1.30, 0), .125, .095, gr, "head", .07); H = V(.20, 1.42, 0); s.ball(H, V(.165, .145, .150), gr, "head", .05)
    # a bill like a wooden shoe
    def bill(p, up):
        q = p - (H + V(.09, -.045, 0)); x = q[:, 0]; t = np.clip(x / .40, 0, 1); w = .100 + .035 * np.sin(np.pi * np.clip(t * 1.05, 0, 1)) - .055 * t ** 4; ht = .095 - .025 * t; y = q[:, 1] + .115 * t ** 2 - (.018 if up else -.052); return (np.sqrt((q[:, 2] / w) ** 2 + (np.maximum(y, -y * 1.8) / ht) ** 2 + (np.maximum(np.maximum(-x, x - .36), 0) / .055) ** 2) - 1) * .045
    s.add(lambda p: bill(p, True), H + V(-.0, -.30, -.17), H + V(.56, .12, .17), bl, "head", .012); s.add(lambda p: np.maximum(bill(p, False), p[:, 1] - H[1] + .040 + .30 * np.clip(p[:, 0] - H[0] - .1, 0, 1)), H + V(-.0, -.34, -.17), H + V(.52, .05, .17), b2, "head", .004); s.limb(H + V(.47, -.150, 0), H + V(.485, -.235, 0), .030, .008, b2, "head", .01)
    s.paint(b2, bl, lambda p: wob(p, 16.0, 3.0) * .05 + .018, "head", .003)
    for z in (1, -1):
        s.ball(H + V(.085, .045, .110 * z), V(.048, .046, .040), eye, "head", .002); s.ball(H + V(.110, .042, .138 * z), V(.018, .020, .014), pup, "head", .001); s.limb(H + V(.150, .080, .065 * z), H + V(.02, .100, .145 * z), .026, .018, g2, "head", .008)       # the look
        s.ball(V(-.06, .92, .195 * z), V(.30, .165, .070), g2, "chest", .03, rot(Z, 26) @ rot(X, 10 * z))
        for r, (n, y0, ln, m) in enumerate(((7, .84, .30, dk), (6, .92, .22, gr), (5, 1.0, .17, g3))):          # wing feathers in three rows
            for i in range(n): x = .10 - .072 * i; a = V(x, y0 - .035 * i, (.232 + .012 * r) * z); s.limb(a, a + V(-ln * .86, -ln * .52, -.03 * z), .044, .020, m, "chest", .004, flat=(1, 1, 2.0))
        q = "leg_" + ("r" if z > 0 else "l"); s.limb(V(-.02, .74, .11 * z), V(-.03, .48, .12 * z), .080, .036, g2, q, .04); s.limb(V(-.03, .48, .12 * z), V(.0, .05, .125 * z), .028, .026, leg, q, .01); s.ball(V(-.028, .40, .121 * z), .036, leg, q, .01); [s.limb(V(.0, .04, .125 * z), V(.0 + np.cos(a) * .17, .018, .125 * z + np.sin(a) * .17), .024, .012, leg, q, .01) for a in (-.6, 0, .6, 3.14)]
    for i in range(6): s.limb(H + V(-.11, .07 + .012 * i, .02 * (i - 2.5)), H + V(-.26 - .012 * i, .15 - .02 * (i % 2), .035 * (i - 2.5)), .022, .005, g2, "head", .008)              # uncombed, on principle
    for i in range(5): z = (i - 2) * .055; s.limb(V(-.34, .74, z), V(-.62, .56 - .01 * abs(i - 2), z * 1.8), .050, .024, dk if i % 2 else g2, "skirt_b", .006, flat=(1, 1.6, 1))
    return s, dict(voxel=.0098, faces=10000)

def pangolin():
    """Walks on its hind legs with its hands folded, like somebody about to mention the bill."""
    s = Creature(dict(hips=(0, .36, 0), head=(.22, .74, 0), skirt_b=(-.30, .32, 0), arm_r=(.20, .58, .13), arm_l=(.20, .58, -.13), leg_r=(-.02, .32, .17), leg_l=(-.02, .32, -.17), hair=(0, 9, 0)), dict(BEAST, arm_r=0, arm_l=0))
    sc, s2, s3, sk, eye, claw, bel = s.mat((.52, .33, .15), LEATHER, rough=.42), s.mat((.66, .46, .22), LEATHER, rough=.40), s.mat((.36, .21, .10), LEATHER, rough=.45), s.mat((.74, .57, .46), LEATHER, rough=.6), s.mat((.025, .02, .02), LEATHER, rough=.05), s.mat((.90, .82, .64), STONE, rough=.35), s.mat((.84, .70, .58), LEATHER, rough=.7); ms = (sc, s2, s3)
    # one long back from the brow to the tip of the tail
    B = [V(.46, .97, 0), V(.32, .95, 0), V(.12, .84, 0), V(-.08, .62, 0), V(-.24, .38, 0), V(-.50, .22, .02), V(-.80, .15, .10), V(-1.06, .11, .26), V(-1.24, .08, .46)]; W = [.075, .125, .185, .250, .245, .195, .150, .105, .040]
    n = 34; C, _, _ = s.curve(B, n); w = np.interp(np.linspace(0, 1, n), np.linspace(0, 1, 9), W); bone = lambda i: "head" if i < 7 else ("chest" if i < 17 else "skirt_b")
    for i in range(n - 1): s.limb(C[i], C[i + 1], w[i] * .93, w[i + 1] * .93, s3, bone(i), .03)
    for i in range(1, n - 1):                                                                                 # the scales, each over the next, points down the back
        d = C[i + 1] - C[i]; d /= np.linalg.norm(d); u = V(0, 1, 0) - d * d[1]; u = u / np.linalg.norm(u) if np.linalg.norm(u) > .2 else V(-1, 0, 0); sd = np.cross(d, u); m = max(5, int(2 * np.pi * w[i] / .105)); half = 2.15 if i < 17 else 2.9
        for k in range(-(m // 2) - 1, m // 2 + 2):
            a = (k + .5 * (i % 2)) * 2 * np.pi / m
            if abs(a) > half: continue
            o = u * np.cos(a) + sd * np.sin(a); p = C[i] + o * w[i] * .93; q = d * np.cos(.34) + o * np.sin(.34); R = np.stack([q, np.cross(np.cross(q, o), q), np.cross(q, o)], 1); r = min(.075, w[i] * .52); s.ball(p + q * r * .45, V(r * 1.15, r * .26, r * .80), ms[(i * 5 + k * 3) % 3], bone(i), .003, R)
    s.ball(V(.10, .56, 0), V(.155, .24, .175), bel, "chest", .03)                                              # a bare belly in front
    h = V(.46, .95, 0); s.limb(h + V(-.04, -.02, 0), h + V(.20, -.085, 0), .092, .044, sk, "head", .03); s.ball(h + V(.215, -.088, 0), V(.030, .030, .034), eye, "head", .006)
    for z in (1, -1):
        s.ball(h + V(.045, .020, .072 * z), V(.034, .034, .026), eye, "head", .002); s.ball(h + V(.057, .032, .090 * z), .009, claw, "head", .001); s.ball(h + V(-.055, -.005, .100 * z), V(.030, .045, .020), sk, "head", .008)
        q = "leg_" + ("r" if z > 0 else "l"); s.limb(V(-.02, .36, .15 * z), V(.06, .12, .185 * z), .135, .088, sc, q, .04); s.ball(V(.10, .055, .19 * z), V(.130, .056, .082), sk, q, .02); [s.limb(V(.19, .055, (.19 + e) * z), V(.27, .022, (.19 + e * 1.2) * z), .026, .006, claw, q, .006) for e in (-.045, 0, .045)]
        for i in range(8): a = V(-.10 + .045 * (i % 4), .36 - .11 * (i // 4), (.255 - .02 * (i // 4)) * z); s.ball(a, V(.050, .058, .018), ms[i % 3], q, .003, rot(X, -14 * z))
        q = "arm_" + ("r" if z > 0 else "l"); e = V(.30, .50, .165 * z); s.limb(V(.17, .66, .13 * z), e, .072, .052, sc, q, .03); s.limb(e, V(.40, .60, .035 * z), .050, .040, sk, q, .02); [s.limb(V(.40, .60, (.030 + c * .02) * z), V(.455, .57 - .02 * c, (-.010 + c * .022) * z), .020, .006, claw, q, .004) for c in range(3)]
    return s, dict(voxel=.0100, faces=12000)

def mokele():
    """The one who stops the river. Seen by everybody's uncle. Two fishermen landed on her in the dry season and have not found out yet."""
    s = Creature(dict(hips=(0, .40, 0), chest=(0, .5, 0), head=(.40, .74, 0), skirt_b=(-.74, .34, 0), cape1=(-.10, 1.52, 0), hair=(0, 9, 0)), BEAST, size=2.15)
    sk, lt, dk, bel, eye, pup, foam, moss, lf, fl, wd, w2, net, cork, hat, coat, c2, skin = s.mat((.30, .24, .21), LEATHER, rough=.24), s.mat((.44, .35, .28), LEATHER, rough=.28), s.mat((.15, .12, .11), LEATHER, rough=.24), s.mat((.72, .57, .42), LEATHER, rough=.32), s.mat((1.0, .74, .20), GLOW, glow=2.4), s.mat((.03, .02, .02), LEATHER, rough=.05), s.mat((.90, .91, .86), CLOTH, rough=.5), s.mat((.20, .30, .08), HAIR), s.mat((.22, .46, .12), LEATHER, rough=.4), s.mat((.68, .50, .88), CLOTH), s.mat((.38, .23, .13), WOOD), s.mat((.20, .50, .56), WOOD), s.mat((.80, .74, .58), CLOTH), glaze_(s, (.94, .42, .14)), s.mat((.86, .70, .40), HAIR), s.mat((.92, .62, .14), CLOTH), s.mat((.20, .44, .66), CLOTH), s.mat((.30, .18, .11), LEATHER, rough=.5)
    g = np.random.default_rng(11)
    for a in np.linspace(0, 6.28, 47)[:-1]: r = g.uniform(.80, .96); s.ball(V(np.cos(a) * r * 1.10, .015, np.sin(a) * r * .90), V(g.uniform(.06, .15), g.uniform(.022, .045), g.uniform(.03, .05)), foam, "root", .035, rot(Y, -np.degrees(a) + 90 + g.uniform(-14, 14)))
    s.ball(V(-.04, .36, 0), V(.80, .44, .56), sk, "chest", .12); s.ball(V(.34, .44, 0), V(.44, .36, .40), sk, "chest", .12); s.ball(V(.34, .24, 0), V(.46, .28, .36), bel, "chest", .05)
    P = [V(.46, .60, 0), V(.72, .88, .02), V(.80, 1.20, .03), V(.74, 1.50, .02), V(.78, 1.76, 0), V(.94, 1.90, 0)]; C, _, _ = s.curve(P, 22); w = np.interp(np.linspace(0, 1, 22), np.linspace(0, 1, 6), [.285, .225, .185, .160, .145, .140]); [s.limb(C[i], C[i + 1], w[i], w[i + 1], sk, "head", .05) for i in range(21)]
    for i in range(1, 20): d = C[i + 1] - C[i]; d /= np.linalg.norm(d); f = -np.cross(V(0, 0, 1), d); s.slab(C[i] + f * w[i] * .72, V(.050, .024, .095 * w[i] / .15), bel, "head", .012, R=np.stack([f, d, np.cross(f, d)], 1), bevel=.02); s.ball(C[i] - f * w[i] * .98, V(.050, .050 + .012 * (i % 2), .026), dk, "head", .012)      # belly plates before, a ridge behind
    H = V(1.06, 1.95, 0); s.ball(H + V(-.06, .02, 0), V(.215, .160, .190), sk, "head", .07); s.ball(H + V(.17, -.030, 0), V(.215, .115, .165), sk, "head", .07); s.ball(H + V(.15, -.105, 0), V(.200, .060, .145), bel, "head", .02); s.limb(H + V(.02, -.082, .148), H + V(.34, -.070, .070), .012, .010, dk, "head", .004); s.limb(H + V(.02, -.082, -.148), H + V(.34, -.070, -.070), .012, .010, dk, "head", .004)
    for z in (1, -1):
        s.ball(H + V(.045, .100, .125 * z), V(.072, .064, .060), eye, "head", .003); s.ball(H + V(.085, .110, .155 * z), V(.022, .040, .022), pup, "head", .002); s.limb(H + V(.13, .150, .085 * z), H + V(-.05, .185, .160 * z), .034, .028, lt, "head", .02); s.ball(H + V(.335, .020, .055 * z), V(.020, .016, .016), dk, "head", .002); s.ball(H + V(-.15, .06, .185 * z), V(.060, .030, .050), lt, "head", .02, rot(X, 30 * z))
        for x, zz, r in ((.44, .46, .17), (-.46, .48, .18)): s.ball(V(x, .10, zz * z), V(r * 1.4, .12, r), sk, "chest", .06, rot(Y, 24 * z))       # shoulders of the flippers
    for i, a in enumerate(np.linspace(0, 6.28, 15)[:-1]): s.ball(H + V(-.06 + .15 * np.cos(a), .165 + .018 * (i % 2), .14 * np.sin(a)), V(.060, .015, .046), lf, "head", .006, rot(Y, -np.degrees(a)) @ rot(Z, 18)); (i % 3 == 0) and [s.ball(H + V(-.06 + .11 * np.cos(a) + .022 * np.cos(q), .205 + .012 * k, .10 * np.sin(a) + .022 * np.sin(q)), V(.024, .020, .024), fl, "head", .003) for k, q in enumerate((0, 2, 4))]      # a wreath of hyacinth
    T, _, _ = s.curve([V(-.70, .36, 0), V(-1.0, .22, .06), V(-1.24, .16, .24), V(-1.34, .30, .46), V(-1.28, .50, .58)], 15); tw = [.26 - .0165 * i for i in range(15)]; [s.limb(T[i], T[i + 1], tw[i], tw[i + 1], sk, "skirt_b", .05) for i in range(14)]
    for i in range(13): t = i / 12; s.ball(V(.34 - .98 * t, .795 - .10 * abs(t - .4) - .14 * t * t, .0), V(.055, .060, .026), dk, "chest", .015)
    g = np.random.default_rng(3)
    for i in range(22): a = g.uniform(0, 6.28); r = g.uniform(.55, .95); x, z = -.04 + .78 * r * np.cos(a), .54 * r * np.sin(a); y = .36 + .43 * np.sqrt(max(0, 1 - (x + .04) ** 2 / .64 - z * z / .3136)); (x < .30 and y > .30) and s.ball(V(x, y, z), V(.055, .018, .045), lt if i % 2 else moss, "chest", .012, rot(X, np.degrees(np.arctan2(z, .5))) @ rot(Z, -np.degrees(np.arctan2(x, .9))))
    # the dugout stranded on her back, and its crew: one pulls, one explains
    o = V(-.20, .86, .12); R = rot(Y, 24) @ rot(X, 9)
    def hull(p): q = (p - o) @ R; x = q[:, 0] / .46; hw = .105 * np.sqrt(np.clip(1 - np.clip(np.abs(x), 0, 1) ** 2.6, 0, 1)); y = q[:, 1] - .10 * x * x; return np.maximum(np.abs(q[:, 2]) - hw * (.70 + 2.2 * np.clip(y + .06, 0, .13)), np.maximum(-.065 - y, y - .055)) * .6
    s.add(hull, o - V(.5, .12, .35), o + V(.5, .22, .35), w2, "chest", .004); s.limb(o + R @ V(-.32, .055, 0), o + R @ V(.32, .055, 0), .066, .066, wd, "chest", .004, flat=(1, 2.2, 1))
    for x, co, lean in ((-.17, coat, .10), (.15, c2, -.05)):
        b = o + R @ V(x, .06, 0); t = b + R @ V(lean, .20, 0); s.limb(b, t, .058, .050, co, "chest", .01); s.ball(t + V(0, .080, 0), V(.050, .055, .048), skin, "chest", .004); s.lathe(t + V(0, .105, 0), [(0, .095), (.02, .060), (.055, .012)], hat, "chest")
        [s.limb(t + R @ V(0, -.02, .05 * z), t + R @ V(.13, .04 * (1 if x > 0 else -1), .085 * z), .020, .016, skin, "chest", .004) for z in (1, -1)]
    s.limb(o + R @ V(-.02, .31, .08), o + R @ V(.02, -.10, .30), .010, .010, wd, "chest"); s.ball(o + R @ V(.03, -.12, .31), V(.030, .055, .014), wd, "chest")
    for i in range(9): a = -1.3 + .33 * i; c = C[4] + (V(.0, .02, 0) + V(np.cos(a) * .14, -.10 * np.cos(a), np.sin(a))) * (w[4] + .012); s.ball(c, .030, cork if i % 2 else net, "head", .003)      # floats of a net, worn as a necklace
    def mottle(P_, N, col, rough, glow, mi): n = wob(P_, 7.0, 2.0); k = np.clip((n - .15) * 4, 0, 1) * (mi == sk); u = np.clip(1 - (P_[:, 1] - .10) * 2.2, 0, .6) * (mi == sk); col[:, :3] = col[:, :3] * (1 - .55 * k[:, None]) + .55 * k[:, None] * np.array([.16, .125, .10]); col[:, :3] = col[:, :3] * (1 - u[:, None]) + u[:, None] * np.array([.17, .20, .10]); return col, rough, glow
    s.lit = [(H + V(.05, .1, 0), .25, .15)]; return s, dict(voxel=.0112, faces=26000, extra=mottle)

def engine():
    """Number seven. Retired with honours, a brass plate and a speech, and nobody told it. It has got up on four pistons to do its rounds."""
    s = Creature(dict(hips=(0, .56, 0), chest=(0, .7, 0), head=(.52, .84, 0), arm_r=(.42, .52, .36), arm_l=(.42, .52, -.36), leg_r=(-.42, .52, .36), leg_l=(-.42, .52, -.36), skirt_b=(-.86, .50, 0), hair=(.42, 1.60, 0)), BEAST, size=2.05)
    gn, bk, rd, br, st, ye, eye, hot, tn, wd, smoke, coal, ir, wh = glaze_(s, (.10, .34, .25)), s.mat((.075, .075, .080), METAL, rough=.35, metal=.4), glaze_(s, (.76, .17, .10)), s.mat((.90, .66, .26), METAL, rough=.16, metal=.85), s.mat((.66, .66, .65), METAL, rough=.25, metal=.7), glaze_(s, (.96, .74, .20)), s.mat((1.0, .90, .56), GLOW, glow=3.4), s.mat((1.0, .46, .08), GLOW, glow=3.2), s.mat((.55, .27, .17), METAL, rough=.6, metal=.2), s.mat((.42, .26, .15), WOOD), s.mat((.86, .84, .80), CLOTH, rough=1.0), s.mat((.05, .05, .05), STONE, rough=.4), s.mat((.24, .22, .22), METAL, rough=.4, metal=.5), glaze_(s, (.96, .93, .84))
    s.limb(V(-.30, .86, 0), V(.50, .86, 0), .300, .300, gn, "chest", .01); [s.lathe(V(x, .86, 0), [(-.020, .312), (.020, .312)], br, "chest", R=rot(Z, -90)) for x in (-.26, .02, .30)]; s.slab(V(-.05, .56, 0), V(.78, .055, .30), rd, "chest", bevel=.02); [s.slab(V(-.05, .60, .335 * z), V(.76, .016, .040), wd, "chest", bevel=.004) for z in (1, -1)]
    # the face: smokebox door, two lamps for eyes, a buffer beam to chew on, a cowcatcher for a beard
    F = V(.60, .86, 0); s.lathe(F, [(-.16, .322), (.10, .322), (.13, .300)], bk, "head", R=rot(Z, -90)); s.lathe(F, [(.10, .245), (.165, .225), (.185, .10)], ir, "head", R=rot(Z, -90)); [s.ball(F + V(.115, np.cos(a) * .275, np.sin(a) * .275), .017, st, "head", .002) for a in np.linspace(0, 6.283, 17)[:-1]]
    for z in (1, -1):
        c = F + V(.14, .115, .150 * z); s.lathe(c, [(-.05, .098), (.055, .110), (.060, .098)], br, "head", R=rot(Z, -90)); s.ball(c + V(.050, 0, 0), V(.030, .086, .086), eye, "head", .002); s.ball(c + V(.080, -.010, -.018 * z), V(.012, .034, .030), bk, "head", .001); s.slab(c + V(.045, .090, -.008 * z), V(.060, .018, .115), gn, "head", R=rot(X, 20 * z), bevel=.008)       # and brows of sheet iron
        s.limb(F + V(.165, -.115, .0), F + V(.150, -.075, .150 * z), .015, .012, br, "head", .004); s.lathe(F + V(.14, -.300, .215 * z), [(0, .070), (.075, .058), (.080, .088), (.105, .088)], st, "head", R=rot(Z, -90))
    s.ball(F + V(.205, .02, 0), V(.030, .034, .034), br, "head", .004); s.slab(F + V(.08, -.300, 0), V(.055, .062, .345), rd, "head", bevel=.012); s.slab(F + V(.140, -.300, 0), V(.008, .026, .10), wh, "head", bevel=.004)
    for i in range(9): z = -.30 + .075 * i; s.limb(F + V(.10, -.36, z), F + V(.29 - .28 * abs(z), -.62, z * .72), .022, .018, ye if i % 2 else rd, "head", .004)
    s.slab(F + V(.115, .335, 0), V(.014, .062, .110), br, "head", bevel=.02); s.slab(F + V(.128, .368, 0), V(.008, .011, .048), bk, "head"); s.limb(F + V(.130, .362, .034), F + V(.130, .290, -.012), .011, .011, bk, "head", .002)                             # 7
    # chimney, bell, dome, whistle
    s.lathe(V(.42, 1.10, 0), [(0, .110), (.14, .085), (.32, .100), (.38, .155), (.44, .155), (.445, .115)], bk, "chest"); s.lathe(V(.42, 1.10, 0), [(.375, .165), (.405, .165)], br, "chest"); s.joints["hair"] = V(.42, 1.54, 0); flame(s, V(.42, 1.50, 0), .20, hot)
    s.lathe(V(.08, 1.12, 0), [(0, .130), (.10, .125), (.16, .085), (.185, .02)], br, "chest"); s.limb(V(-.16, 1.14, .07), V(-.16, 1.34, .07), .011, .011, st, "chest"); s.limb(V(-.16, 1.14, -.07), V(-.16, 1.34, -.07), .011, .011, st, "chest"); s.limb(V(-.16, 1.33, -.08), V(-.16, 1.33, .08), .012, .012, st, "chest"); s.lathe(V(-.16, 1.18, 0), [(0, .080), (.05, .058), (.11, .045), (.14, .012)], br, "chest")
    # cab, with a light on and a kettle
    s.slab(V(-.60, .92, 0), V(.23, .32, .34), gn, "chest", bevel=.012); s.slab(V(-.60, 1.13, 0), V(.17, .115, .38), gn, "chest", cut=True); s.slab(V(-.60, 1.13, 0), V(.27, .110, .25), gn, "chest", cut=True); s.slab(V(-.60, .99, 0), V(.21, .015, .30), hot, "chest"); [s.slab(V(-.60, .82, .345 * z), V(.17, .13, .008), ye, "chest", bevel=.004) for z in (1, -1)]; [s.slab(V(-.60, .82, .352 * z), V(.15, .11, .006), gn, "chest", bevel=.004) for z in (1, -1)]
    s.add(lambda p: np.maximum(np.abs(np.hypot(p[:, 1] - .86, p[:, 2] * .92) - .455) - .020, np.maximum(np.abs(p[:, 0] + .62) - .33, 1.18 - p[:, 1])), V(-.96, 1.16, -.52), V(-.28, 1.36, .52), tn, "chest", .004)
    for i in range(14): g = np.random.default_rng(i); s.slab(V(-.90 + g.uniform(-.06, .06), .70 + g.uniform(0, .09), g.uniform(-.20, .20)), V(.05, .045, .05), coal, "chest", .006, R=rot(Y, g.uniform(0, 90)) @ rot(X, 30), bevel=.014)
    s.slab(V(-.90, .64, 0), V(.10, .07, .29), rd, "chest", bevel=.012)
    # legs: cylinders, rods, and wheels for feet
    for z in (1, -1):
        for b, x in (("arm_", .42), ("leg_", -.42)):
            q = b + ("r" if z > 0 else "l"); s.limb(V(x, .56, .34 * z), V(x + .03, .33, .43 * z), .105, .095, bk, q, .01); s.lathe(V(x + .03, .34, .43 * z), [(-.02, .108), (.02, .108)], br, q); s.limb(V(x + .03, .33, .43 * z), V(x, .16, .45 * z), .045, .045, st, q, .004)
            c = V(x, .165, .47 * z); s.ring(c, .135, .034, ir, q, R=rot(X, 90)); s.lathe(c, [(-.020, .052), (.030, .052)], rd, q, R=rot(X, 90)); [s.limb(c, c + V(d * .13, e * .13, 0), .015, .013, rd, q, .003) for d, e in AROUND(8, .2)]; s.slab(c + V(0, -.150, 0), V(.12, .020, .070), ir, q, bevel=.012)
    s.limb(V(-1.0, .56, 0), V(-1.18, .50, 0), .040, .036, ir, "skirt_b"); [s.ring(V(-1.24 - .10 * i, .47 - .035 * i, .02 * i), .055, .017, st, "skirt_b", R=rot(X, 90 * (i % 2))) for i in range(4)]        # the coupling, trailing
    s.lit = [(V(-.60, 1.05, 0), .32, .6), (V(.42, 1.52, 0), .16, .5), (F + V(.2, .11, 0), .3, .25)]
    def soot(P_, N, col, rough, glow, mi): k = np.clip((wob(P_, 3.0, 1.0) - .05) * 1.6, 0, .55) * ((mi == gn) | (mi == rd)) * np.clip(1.3 - P_[:, 1], .3, 1); col[:, :3] = col[:, :3] * (1 - k[:, None]) + k[:, None] * np.array([.20, .13, .09]); return col, rough, glow
    return s, dict(voxel=.0112, faces=30000, extra=soot)

def minibus(paint=(.97, .73, .10), low=(.10, .32, .58), lit=True):
    """Twelve seats, twenty-six passengers, one door tied with string. Wheels turn with the walk phase; it points along +X."""
    s = Creature(dict(hips=(0, 5, 0), cape1=(.66, .19, 0), cape2=(-.62, .19, 0), hair=(0, 9, 0)), dict(PEOPLE, cape1=WHEEL, cape2=WHEEL), floor=-.02)
    bd, lo, ty, rm, dk, ch, wh, rk = glaze_(s, paint), glaze_(s, low), s.mat((.05, .05, .055), LEATHER, rough=.8), s.mat((.80, .80, .80), METAL, rough=.2), s.mat((.06, .055, .055), LEATHER, rough=.6), s.mat((.68, .69, .70), METAL, rough=.22), glaze_(s, (.96, .93, .84)), s.mat((.40, .26, .15), WOOD); lamp, tail = (s.mat((1.0, .92, .70), GLOW, glow=4.0), s.mat((1.0, .15, .06), GLOW, glow=3.0)) if lit else (s.mat((.90, .88, .78), LEATHER, rough=.08), s.mat((.62, .06, .04), LEATHER, rough=.12)); R9 = rot(X, 90)
    s.slab(V(0, .47, 0), V(1.0, .25, .435), lo, "root", bevel=.07); s.slab(V(0, .60, 0), V(1.005, .055, .440), bd, "root", bevel=.02); s.slab(V(-.02, .99, 0), V(.95, .27, .415), bd, "root", .03, bevel=.10)
    s.slab(V(-.02, .93, 0), V(.80, .135, .60), bd, "root", cut=True, bevel=.05); s.slab(V(.70, .93, 0), V(.60, .135, .35), bd, "root", cut=True, bevel=.05); s.slab(V(-.85, .95, 0), V(.30, .11, .30), bd, "root", cut=True, bevel=.04); s.slab(V(-.05, .70, 0), V(.84, .02, .38), dk, "root")
    [s.slab(V(x, .93, .400 * z), V(.026, .15, .016), bd, "root", bevel=.004) for x in (-.42, .02, .44) for z in (1, -1)]; s.slab(V(.95, .93, 0), V(.030, .15, .014), bd, "root", R=rot(Z, 8))
    for b, x in (("cape1", .66), ("cape2", -.62)):
        for z in (.40, -.40): c = V(x, .19, z); s.ball(V(x, .24, z), V(.225, .215, .10), lo, "root", cut=True); s.ring(c, .140, .052, ty, b, R=R9); s.lathe(c, [(-.026, .098), (.026, .098)], rm, b, R=R9); [s.ball(c + V(a * .060, e * .060, k * .030), V(.018, .018, .010), ty, b) for a, e in AROUND(5) for k in (1, -1)]
    for z in (1, -1): s.ball(V(.985, .52, .30 * z), V(.035, .070, .070), lamp, "root"); s.ring(V(.985, .52, .30 * z), .072, .013, ch, "root", R=rot(Z, 90)); s.ball(V(-.990, .52, .34 * z), V(.018, .070, .040), tail, "root"); s.limb(V(.93, .82, .42 * z), V(.99, .90, .52 * z), .010, .010, ch, "root"); s.slab(V(.99, .92, .53 * z), V(.012, .050, .035), ch, "root", bevel=.006)
    s.slab(V(1.01, .31, 0), V(.035, .040, .42), wh, "root", bevel=.012); s.slab(V(-1.01, .31, 0), V(.030, .040, .42), wh, "root", bevel=.012); s.slab(V(1.000, .52, 0), V(.016, .050, .17), dk, "root", bevel=.006); [s.slab(V(1.012, .49 + .03 * i, 0), V(.008, .008, .16), ch, "root") for i in range(3)]
    for z in (1, -1):                                                                                              # painted waves along the side
        for i in range(17): x = -.80 + .10 * i; s.ball(V(x, .455 + .035 * np.sin(i * 1.25), .438 * z), V(.060, .022, .008), wh, "root", .008)
    s.slab(V(.22, .52, .446), V(.21, .19, .012), bd, "root", bevel=.02); s.slab(V(.05, .60, .465), V(.035, .012, .010), ch, "root")
    for x in (-.80, -.40, .0, .40): s.limb(V(x, 1.30, -.36), V(x, 1.30, .36), .015, .015, rk, "root"); [s.limb(V(x, 1.24, .34 * z), V(x, 1.36, .34 * z), .012, .012, rk, "root") for z in (1, -1)]
    [s.limb(V(-.84, 1.36, .35 * z), V(.44, 1.36, .35 * z), .014, .014, rk, "root") for z in (1, -1)]
    return s, dict(voxel=.0098, faces=9500)

def busload(who):
    """Everybody on it, made to its measure: heads at the windows, the driver, the conductor on the step, and whatever would not go inside."""
    s = Creature(dict(hips=(0, 5, 0), cape1=(-.30, 1.0, 0), hair=(0, 9, 0))); g = np.random.default_rng({"market": 1, "band": 2, "mattress": 3}[who])
    skins = [s.mat(c, LEATHER, rough=.55) for c in ((.40, .24, .15), (.33, .19, .115), (.48, .30, .19))]; cl = [s.mat(c, CLOTH) for c in ((.90, .34, .16), (.16, .40, .66), (.96, .72, .18), (.20, .54, .34), (.94, .90, .80), (.56, .24, .52))]; hr, wd, br, st = s.mat((.045, .035, .03), HAIR), s.mat((.56, .38, .22), WOOD), s.mat((.92, .68, .26), METAL, rough=.18, metal=.8), s.mat((.80, .66, .42), CLOTH); wh, lip = s.mat((.86, .82, .74), LEATHER, rough=.3), s.mat((.36, .16, .13), LEATHER, rough=.5)
    def bust(p, i, R=None, wrap=False, bone="root", arm=None, k=1.0):
        M = np.eye(3) if R is None else R; c = cl[(i * 2 + 1) % 6]; s.ball(p, V(.085, .100, .120) * k, c, bone, .02, M); h = p + M @ V(.01, .175 * k, 0); s.limb(p + V(0, .06, 0), h, .040 * k, .036 * k, skins[i % 3], bone, .01); s.ball(h, V(.076, .088, .074) * k, skins[i % 3], bone, .01, M)
        if wrap: s.ball(h + M @ V(-.02, .055, 0) * k, V(.088, .060, .086) * k, cl[(i + 2) % 6], bone, .006, M); s.ball(h + M @ V(-.07, .10, .02) * k, V(.040, .034, .050) * k, cl[(i + 2) % 6], bone, .01, M)
        else: s.ball(h + M @ V(-.014, .030, 0) * k, V(.078, .072, .078) * k, hr, bone, .006, M)
        [s.ball(h + M @ V(.062, .012, .028 * z) * k, V(.011, .014, .013) * k, wh, bone, .001) for z in (1, -1)]; [s.ball(h + M @ V(.074, .012, .028 * z) * k, V(.007, .010, .009) * k, hr, bone, .001) for z in (1, -1)]; s.limb(h + M @ V(.070, -.036, -.022) * k, h + M @ V(.070, -.036, .022) * k, .007 * k, .007 * k, lip, bone, .002)
        if arm is not None: e = (p + arm) / 2 + V(0, -.03, 0); s.limb(p + M @ V(0, .05, 0), e, .034, .030, c, bone, .01); s.limb(e, arm, .027, .024, skins[i % 3], bone, .01); s.ball(arm, .030, skins[i % 3], bone, .004)
        return h
    for i, (x, z) in enumerate(((-.62, .20), (-.62, -.20), (-.20, .22), (-.20, -.22), (.22, -.22), (.22, .20))): bust(V(x, .80, z), i, rot(Y, (-70, 70)[z < 0] * (i % 3 != 0)), wrap=i % 2 == 0)
    d = bust(V(.60, .80, -.17), 7, arm=V(.78, .84, -.10)); s.ring(V(.78, .84, -.16), .085, .012, hr, "root", R=rot(Z, 62))                    # the driver
    p = V(.02, .74, .53); s.limb(V(.0, .30, .50), p + V(0, -.06, 0), .052, .062, cl[1], "root", .02); s.limb(V(.05, .28, .52), V(.05, .30, .60), .038, .036, hr, "root"); bust(p, 4, rot(Y, -40), arm=V(-.05, 1.32, .37))           # the conductor, outside as always
    if who == "market":
        for i, (x, z) in enumerate(((-.62, .10), (-.30, -.14), (.02, .12))): s.lathe(V(x, 1.31, z), [(0, .100), (.10, .150), (.11, .135)], wd, "root", folds=12, amp=.005); [s.ball(V(x + a * .075, 1.44 + .03 * (k % 2), z + b * .075), .055, s.mat(((.94, .56, .14), (.80, .20, .12), (.50, .62, .16))[i], LEATHER, rough=.4), "root", .004) for k, (a, b) in enumerate(AROUND(5))]
        for k in range(5): a = V(.24 + .05 * (k % 3), 1.35 + .07 * (k // 3), -.18); s.limb(a, a + V(.02, .02, .36), .042, .036, s.mat((.34, .48, .14), LEATHER), "root", .006)
        s.ball(V(-.80, 1.42, -.12), V(.085, .075, .065), cl[4], "root", .02); s.ball(V(-.74, 1.50, -.12), V(.036, .040, .034), cl[4], "root", .01); s.ball(V(-.735, 1.545, -.12), V(.030, .018, .010), cl[0], "root", .004)
    elif who == "band":
        h = bust(V(-.46, 1.48, .04), 1, arm=V(-.20, 1.62, .06)); s.limb(V(-.62, 1.33, .04), V(-.30, 1.36, .15), .060, .050, cl[1], "root", .03); s.limb(V(-.62, 1.33, 0), V(-.30, 1.36, -.09), .060, .050, cl[1], "root", .03); s.limb(h + V(.075, -.035, 0), V(-.10, 1.66, .02), .014, .016, br, "root"); s.lathe(V(-.10, 1.66, .02), [(0, .016), (.07, .030), (.12, .080), (.125, .070)], br, "root", R=rot(Z, -86))
        bust(V(.16, 1.48, -.14), 2, arm=V(.34, 1.50, -.06)); s.lathe(V(.36, 1.31, -.10), [(0, .085), (.20, .115), (.21, .100)], cl[0], "root"); s.lathe(V(.36, 1.31, .15), [(0, .070), (.16, .095), (.17, .085)], cl[3], "root"); s.limb(V(.0, 1.34, -.14), V(.24, 1.36, -.24), .055, .045, cl[2], "root", .03)
        s.slab(V(-.80, 1.45, 0), V(.09, .14, .20), hr, "root", bevel=.012); [s.lathe(V(-.885, 1.45, .09 * z), [(0, .07), (.012, .068), (.016, .03)], cl[2], "root", R=rot(Z, 90)) for z in (1, -1)]
    else:
        s.slab(V(-.26, 1.40, 0), V(.62, .065, .32), cl[4], "root", bevel=.05, R=rot(Z, 2)); [s.slab(V(-.26 + .20 * k, 1.402, 0), V(.040, .068, .324), cl[1], "root", bevel=.05, R=rot(Z, 2)) for k in (-2, 0, 2)]; [s.limb(V(x, 1.30, -.36), V(x, 1.49, 0), .009, .009, st, "root") or s.limb(V(x, 1.49, 0), V(x, 1.30, .36), .009, .009, st, "root") for x in (-.62, .10)]
        c = V(-.44, 1.56, .02); s.slab(c, V(.13, .018, .13), cl[0], "root", bevel=.006); s.slab(c + V(-.12, .13, 0), V(.016, .13, .12), cl[0], "root", bevel=.006); [s.limb(c + V(a * .11, 0, b * .11), c + V(a * .13, .24, b * .13), .013, .012, cl[0], "root") for a, b in ((1, 1), (1, -1))]
        bust(V(.10, 1.58, -.02), 5, arm=V(.02, 1.50, .24)); s.limb(V(.04, 1.49, .06), V(.32, 1.42, .12), .052, .044, cl[1], "root", .02); s.limb(V(.04, 1.49, -.08), V(.32, 1.42, -.12), .052, .044, cl[1], "root", .02)
    return s, dict(voxel=.0088, faces=11000)

def ALL_():
    A = {f.__name__: (f, None) for f in (goat, shoebill, pangolin, mokele, engine)}
    P = {"": ((.97, .73, .10), (.10, .32, .58)), "_r": ((.96, .92, .82), (.78, .20, .12)), "_y": ((.98, .74, .14), (.12, .44, .30))}
    A.update({"minibus" + k: ((lambda c=c: minibus(*c)), None) for k, c in P.items()})
    def idle(c): s, o = minibus(*c, lit=False); return s, dict(voxel=.0160, faces=1900)
    A.update({"buspark" + k: ((lambda c=c: idle(c)), None) for k, c in P.items()})
    A.update({"busload_" + w: ((lambda w=w: busload(w)), None) for w in ("market", "band", "mattress")})
    return A
