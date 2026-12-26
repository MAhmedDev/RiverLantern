"""The pictures of the abilities of the heroes to come, in the order of data/cast.json, four each: art/cast/abilities.webp. Those of Signal, who can be played, go to art/abilities.png.   Drawn by tools/make_icons.sh"""
from icon_lib import *
from make_icons import ball, leaf, cup, note, fire, horn, sparks, heart, WOOD, PALE, IRON, STEEL, GOLD, RED, CREAM, GREEN, LEMON, BLUE, BROWN, CRUST
CAST = {}
GROUND = dict(eusebio=("ffb45a", "5a2418"), zoraida=("ff8a3a", "0e3a5e"), pelejo=("a8d86a", "174a3c"), shapi=("7ae05a", "0c2e3a"), bufeo=("ff9ab8", "3a1058"), aurelia=("7ac8ff", "24306e"), lorita=("ffcf3a", "7a1430"), casimiro=("6ab0ff", "141c54"),
    bea=("ffc22a", "8a1450"), kapi=("b8d878", "123a34"), signal=("ffa83a", "1a2a6a"), dieudonne=("b8a0ff", "3a1450"), merveille=("5ae0e0", "4a1468"), tonton=("ffb45a", "1c1a4a"), ngubu=("6ad0c8", "143a6a"))
def pic(hero, n, how="rays", at=(50, 50)):
    def deco(f): CAST[(hero, n)] = (f, GROUND[hero], how, at); return f
    return deco
# ---- things that turn up more than once
def at_(x, y, k=1.0, deg=0): return lambda p: turn(np.asarray(p, float) * k, deg, (0, 0), 1, (x, y))
def drop(s, x, y, k, c="7ad8ff", deg=0): s.put(at_(x, y, k, deg)(path("M 0 -14 C 4 -5 9 0 9 6 C 9 15 -9 15 -9 6 C -9 0 -4 -5 0 -14")), c, fat=7 * k, ink=2, shine=.8, drop=False)
def bolt(s, x, y, k, c="ffe23a", deg=0): p = at_(x, y, k, deg)(path("M 10 -38 L -20 6 L -3 8 L -14 38 L 20 -6 L 3 -8 L 10 -38")); s.glow(p, "fff3a0", 7, .9); s.put(p, c, fat=6 * k, shine=.7, low="ff9a1c")
def cloud(s, x, y, k, c="f2f6ff", low="8fa4d0"): T = at_(x, y, k); s.put([T(oval(-20, 4, 16, 14)), T(oval(-4, -8, 19, 18)), T(oval(18, 0, 17, 15)), T(box(-34, 2, 34, 18, 8))], c, fat=12 * k, low=low, shine=.6)
def wave(s, c="2f8cf0", low="1450b0", foam="ffffff"):
    s.put(path("M -4 74 C 8 30 44 4 78 16 C 96 24 98 46 84 50 C 84 40 74 34 66 42 C 56 54 74 76 104 74 L 104 104 L -4 104 L -4 74"), c, fat=11, low=low, shine=.6); [s.flat(tape(d, .5, 3.4, .5), foam, .8) for d in ("M 8 82 C 18 50 38 30 62 26", "M 24 92 C 28 68 38 52 52 44", "M 44 96 C 44 82 48 72 54 64")]; [s.put(oval(x, y, r), foam, fat=r, ink=1.6, drop=False) for x, y, r in ((82, 10, 5), (94, 20, 4), (66, 7, 3.4), (92, 54, 3.6))]
def bubble(s, x, y, k, c, deg=0, flip=1): T = at_(x, y, k, deg); q = T(path("M -28 -16 C -28 -24 28 -24 28 -16 C 32 -8 32 6 28 12 C 22 18 0 18 -6 17 L -20 30 L -17 15 C -30 14 -32 -4 -28 -16") * np.array([flip, 1])); s.put(q, c, fat=6 * k, shine=.5); return T
def bang(s, T, c=RED): s.put([T(path("M -5 -17 C -5 -20 5 -20 5 -17 L 3 4 L -3 4 L -5 -17")), T(oval(0, 11, 4.2))], c, ink=0, fat=3, drop=False)
def hand(s, T, c, low=None, cuff=None):      # palm to the viewer, thumb to the left
    if cuff: s.put(T(box(-17, 30, 17, 52, 3)), cuff, fat=6)
    s.put([T(tape(np.array(q), 5.6, 6.6, 5.2)) for q in ([(-13, 6), (-16, -14), (-19, -30)], [(-4, 4), (-5, -20), (-6, -39)], [(6, 4), (7, -19), (8, -36)], [(14, 8), (18, -10), (21, -25)], [(-12, 26), (-25, 14), (-34, -1)])] + [T(path("M -20 4 C -18 -4 18 -4 20 6 C 22 24 16 36 0 36 C -16 36 -22 22 -20 4"))], c, fat=6, low=low)
    [s.flat(T(tape(d, .6, 1.8, .6)), "6a3020", .55) for d in ("M -12 10 C -6 14 8 12 13 7", "M -8 32 C -10 22 -4 16 6 18")]
def cap(s, x, y, r, c, deg=0): s.put(star(x, y, r * 1.12, r * .94, 13, deg), c, fat=r * .22, shine=.6); s.put(oval(x, y, r * .74), c, ink=1.3, fat=r * .3, shine=.6, drop=False); s.flat(star(x, y, r * .42, r * .19, 5, -90 + deg), "ffffff", .95)
def tyre(s, x, y, r): s.put(oval(x, y, r), "363c50", fat=r * .30, shine=.7, cut=oval(x, y, r * .46), low="161a2a"); [s.flat(turn(box(x - r * .07, y - r * .97, x + r * .07, y - r * .80, .4), a, (x, y)), "12141f", .9) for a in range(0, 360, 24)]; s.flat(tape(oval(x, y, r * .62, t0=190, t1=320), .5, r * .07, .5), "aab6d8", .7)
def shield(s, T, c, low, rim=GOLD): q = path("M 0 -40 C 12 -32 24 -29 36 -29 C 38 6 26 30 0 44 C -26 30 -38 6 -36 -29 C -24 -29 -12 -32 0 -40"); s.put(T(q), rim, fat=6, shine=.6); s.put(T(q * .80), c, ink=1.6, fat=9, low=low, drop=False)
def clock(s, x, y, r, h, m): s.put(oval(x, y, r), GOLD, fat=r * .22, shine=.6); s.put(oval(x, y, r * .80), "fffaf0", ink=1.6, fat=3, drop=False); [s.flat(turn(box(x - r * .035, y - r * .74, x + r * .035, y - r * .60, .3), a, (x, y)), "2a2440") for a in range(0, 360, 30)]; [s.flat(turn(tape(np.array([[x, y + r * .08], [x, y - r * l]]), w, w, .8), a, (x, y)), "2a1440") for l, w, a in ((.40, r * .13, h), (.62, r * .09, m))]; s.flat(oval(x, y, r * .10), RED)

@pic("eusebio", 0, "speed")
def _(s): s.swoosh("M 6 66 C 12 22 46 4 84 12", 11, "fff3d8"); T = lambda p: turn(p, 40, (50, 50)); s.put([T(box(43, 34, 57, 116, 5)), T(oval(50, 24, 25))], STEEL, fat=8, shine=.8, cut=T(path("M 40 -8 L 60 -8 L 59 20 L 50 27 L 41 20 L 40 -8")), low="7486b0"); s.flat(T(box(47.4, 46, 52.6, 100, 2)), "7486b0", .8); s.put(T(oval(50, 38, 4.4)), GOLD, fat=3, ink=1.4, drop=False)
@pic("eusebio", 1, "rings")
def _(s):
    s.put(path("M 16 94 L 16 30 C 16 -4 84 -4 84 30 L 84 94 L 16 94"), "c9d4e6", fat=5, low="7486b0"); s.put(path("M 24 92 L 24 32 C 24 6 76 6 76 32 L 76 92 L 24 92"), "2f9a72", fat=5, low="14604c"); [s.put(box(*b, 2), "3cb486", ink=1.6, fat=4, drop=False, low="1c7a5a") for b in ((31, 56, 47, 84), (53, 56, 69, 84))]; s.put(path("M 32 46 L 32 32 C 34 12 66 12 68 32 L 68 46 L 32 46"), "ffe08a", ink=1.8, fat=3, drop=False); s.flat([box(48.8, 17, 51.2, 46, 0), box(32, 32, 68, 34.2, 0)], "14604c"); s.put(oval(70, 58, 3.6), GOLD, fat=3, ink=1.4, drop=False)
    [s.put(oval(20, y, 1.9), "f4f8ff", fat=1.5, ink=.8, drop=False) or s.put(oval(80, y, 1.9), "f4f8ff", fat=1.5, ink=.8, drop=False) for y in (36, 52, 68, 84)]; s.put(box(6, 90, 94, 99, 2), "b8702e", fat=3, low="7a4420")
@pic("eusebio", 2, "speed")
def _(s):
    [s.swoosh(f"M {-2 + 5 * i} {30 + 23 * i} L {22 + 3 * i} {25 + 22 * i}", 6, "fff3d8", .95, 1) for i in range(3)]; T = lambda p: turn(p, 24, (56, 54)); s.put(T(box(34, 46, 84, 88, 1)), "dfe6f4", fat=5, low="7c8cb4"); s.put(T(path("M 20 52 L 59 10 L 98 52 L 90 60 L 59 28 L 28 60 L 20 52")), "e2583a", fat=7, low="8a2420", shine=.7); s.put(T(oval(59, 48, 7)), "ffd84a", ink=1.8, fat=3, drop=False); s.flat([T(box(58.2, 41, 59.8, 55, 0)), T(box(52, 47.2, 66, 48.8, 0))], "3a2a4a"); s.put(T(path("M 51 88 L 51 68 C 52 61 66 61 67 68 L 67 88 L 51 88")), "2f9a72", ink=1.8, fat=4, drop=False); sparks(s, 88, 22, 8, 22, 8, "fff3a0", 5, 10)
@pic("eusebio", 3, "rays", (50, 60))
def _(s):
    s.glow(oval(50, 62, 40, 30), "ffe08a", 9, .6); s.put(box(17, 42, 83, 92, 1), "dfe6f4", fat=5, low="8a9ac0"); s.put(path("M 6 46 L 28 16 L 72 16 L 94 46 L 6 46"), "e2583a", fat=7, low="8a2420", shine=.6); [s.flat(tape(np.array([[a, 18], [b, 44]]), 1.3), "8a2420", .7) for a, b in ((36, 26), (45, 42), (55, 58), (64, 74))]; s.put(box(40, 6, 60, 18, 1), "dfe6f4", fat=3, low="8a9ac0")
    [s.put(box(x, 54, x + 15, 74, 1), "ffd84a", ink=1.8, fat=2, drop=False) or s.flat([box(x + 6.8, 54, x + 8.4, 74, 0), box(x, 63, x + 15, 64.6, 0)], "3a2a4a") for x in (22, 63)]; s.put(path("M 42 92 L 42 62 C 44 54 56 54 58 62 L 58 92 L 42 92"), "2f9a72", ink=2, fat=4, drop=False); s.put(box(8, 90, 92, 97, 1), "8a9ac0", fat=3)
@pic("zoraida", 0, "swirl")
def _(s):
    s.swoosh("M 92 26 C 100 56 78 92 44 94", 8, "d8f6ff"); s.swoosh("M 8 74 C 0 44 22 8 56 6", 8, "d8f6ff"); B = path("M -5 -6 C -26 -22 -22 -44 0 -46 C 16 -44 16 -20 6 -6 L -5 -6"); [s.put(turn(B, a, (0, 0), 1, (50, 50)), GOLD, fat=8, shine=.8, low="c07a1c") for a in (10, 130, 250)]; s.put(oval(50, 50, 12), STEEL, fat=8, shine=.8, low="7486b0"); s.flat(star(50, 50, 5.4, 4.7, 6), "39405a")
@pic("zoraida", 1, "speed")
def _(s):
    s.put(oval(80, 80, 32), "39405a", fat=10, shine=.7); s.put(oval(80, 80, 21), "ff7a2a", ink=1.8, fat=7, low="b0341c", drop=False); [s.flat(turn(box(78, 63, 82, 73, 1), a, (80, 80)), "8a2414", .9) for a in range(0, 360, 45)]; s.put(oval(80, 80, 6.4), STEEL, ink=1.6, fat=4, drop=False); s.put(tape("M 60 60 C 54 52 48 46 36 33", 4.2), "fff1d2", fat=3, ink=2.4, low="c0a060"); T = lambda p: turn(p, -45, (31, 28)); s.put(T(box(5, 19, 57, 37, 8)), RED, fat=10, shine=.9, low="a0142a"); s.flat(T(box(13, 23, 45, 26, 1.2)), "ffc0b0", .85)
    [s.swoosh(d, 6, "fff0c0", .95, 1) for d in ("M 66 40 C 62 30 54 20 46 12", "M 40 66 C 30 62 20 54 12 46")]
@pic("zoraida", 2, "speed")
def _(s):
    s.put(path("M -4 78 C 20 70 40 84 60 78 C 76 73 90 80 104 76 L 104 104 L -4 104 L -4 78"), "2f9ae0", fat=6, low="1450a0"); T = lambda p: turn(p, -13, (50, 60)); s.put(T(path("M 4 54 L 70 54 C 82 53 92 48 102 38 C 98 66 84 80 62 80 L 14 80 C 6 76 4 66 4 54")), "ff7a2a", fat=9, shine=.6, low="b0341c"); s.flat(T(path("M 8 62 L 76 62 L 72 67 L 9 67 L 8 62")), "fff1d2"); s.swoosh("M -2 90 C 24 78 50 84 78 74", 6, "ffffff", .95, 1)
    for x, d, h in ((12, -8, 70), (24, 4, 58), (88, 9, 74), (78, -4, 60)): s.put(turn(tape(np.array([[x, 104], [x, 104 - h]]), 4, 3, .6), d, (x, 104)), "4cc05a", fat=3, ink=1.8, low="1c7a3c"); s.put(turn(box(x - 3, 98 - h, x + 3, 118 - h, 3), d, (x, 104)), "8a5a2c", fat=3, ink=1.5, drop=False)
@pic("zoraida", 3, "speed")
def _(s): wave(s, "2f9af0", "104a9a"); T = lambda p: turn(p, 0, (32, 78)); s.put(path("M -8 62 L 32 62 C 44 60 52 54 58 46 C 60 72 48 90 28 92 L -8 92 L -8 62"), "ff7a2a", fat=8, low="b0341c", shine=.6); s.flat(path("M -8 69 L 40 69 L 37 75 L -8 75 L -8 69"), "fff1d2"); [s.put(oval(x, y, r), "ffffff", fat=r, ink=1.6, drop=False) for x, y, r in ((56, 90, 8), (68, 94, 6), (46, 96, 6.5), (61, 78, 4))]
@pic("pelejo", 0, "speed")
def _(s):
    T = lambda p: turn(p, 9, (62, 52)); s.put(T(box(36, 10, 92, 94, 4)), "b8702e", fat=4, low="7a4420"); s.put(T(box(42, 20, 86, 88, 1)), "fffaf0", ink=1.6, fat=2, drop=False); s.put(T(box(53, 4, 75, 18, 4)), STEEL, fat=4); [s.flat(T(box(47, y, w, y + 3, 1)), "8a90b0") for y, w in ((30, 80), (38, 74), (46, 79))]; s.flat(T(tape("M 48 72 C 52 58 56 60 55 72 C 58 60 63 62 62 71 C 66 66 70 70 80 66", 2.2)), "2a4ad0"); s.flat(T(box(46, 78, 82, 79.6, 0)), "d05a4a")
    s.put(tape("M -8 104 C 4 84 14 74 34 68", 12, 11, 8), "9a7a54", fat=10, low="5a4230"); [s.put(tape(f"M {30 + i} {62 + 7 * i} C {42 + i} {58 + 7 * i} {50 + i} {60 + 7 * i} {55 + i} {66 + 7 * i}", 4, 3.4, .8), "fff1d2", fat=3, ink=1.8) for i in range(3)]
@pic("pelejo", 1, "rings")
def _(s):
    shield(s, at_(50, 50, 1.04), "58b848", "1c6a34", "8a5a34"); g = np.random.default_rng(4); [s.put(oval(50 + r * np.cos(a), 46 + r * np.sin(a), z), c, fat=z * .8, ink=.8, drop=False, shine=.5) for r, a, z, c in zip(g.uniform(0, 25, 26), g.uniform(0, 6.28, 26), g.uniform(4, 7, 26), ["7ad85a", "4aa83e", "a4e86a", "68c850"] * 7)]; s.put([oval(50 + 6.5 * np.cos(a), 44 + 6.5 * np.sin(a), 5) for a in np.radians(np.arange(0, 360, 72))], "ff9ac0", fat=3, ink=1.6); s.put(oval(50, 44, 4), LEMON, fat=3, ink=1.2, drop=False)
@pic("pelejo", 2, "rays")
def _(s):
    T = lambda p: turn(p, -7, (50, 56)); s.put(T(box(14, 28, 86, 92, 3)), "d89a54", fat=7, low="9a5a28", shine=.5); s.flat([T(box(46, 28, 54, 92, 0)), T(box(14, 55, 86, 62, 0))], "f4e6c8"); s.put([T(path("M 50 30 C 34 6 18 14 24 24 C 28 32 42 32 50 30")), T(path("M 50 30 C 66 6 82 14 76 24 C 72 32 58 32 50 30"))], RED, fat=6, low="a0142a", shine=.6); s.put(T(oval(50, 29, 6)), RED, fat=4, ink=1.6)
    s.put(T(box(60, 66, 82, 88, 1)), "fffaf0", ink=1.6, fat=2, drop=False); s.put(T(path("M 65 69 L 77 69 C 77 76 73 78 72 80 L 72 84 L 76 86 L 66 86 L 70 84 L 70 80 C 69 78 65 76 65 69")), RED, ink=0, fat=1); [s.flat(turn(box(x - 1.4, y - 7, x + 1.4, y + 7, 1), d, (x, y)), "fff3a0") for x, y, d in ((5, 40, 70), (6, 58, 100), (95, 34, -66), (96, 52, -96))]
@pic("pelejo", 3, "speed")
def _(s):
    s.flat(star(50, 74, 62, 34, 16, 4), "fff3a0", .92); s.put(tape("M -6 10 C 30 20 60 4 106 14", 8, 9, 7), "8a5a34", fat=7, low="4e3020"); leaf(s, 78, 14, 22, 40); leaf(s, 14, 14, 18, 120); [s.swoosh(f"M {x} {y} L {x} {y + 22}", 6, "ffffff", .95, 1.4) for x, y in ((18, 28), (82, 32), (50, 14))]; s.put(oval(50, 66, 34, 30), "a08058", fat=16, low="5a4230"); s.put(oval(50, 68, 26, 21), "f0dcb4", ink=1.6, fat=6, drop=False); s.put([oval(36, 66, 10, 7, -28), oval(64, 66, 10, 7, 28)], "4e3426", ink=0, fat=4, drop=False); [s.flat(oval(x, 65.5, 4.2), "ffffff") or s.flat(oval(x, 66, 2.6), "14101c") for x in (38, 62)]; s.put(oval(50, 73, 5.8, 4.2), "2c1c1c", ink=0, fat=3, drop=False); s.flat(tape("M 38 80 C 44 86 56 86 62 80", 1, 2.2, 1), "4e3426")
@pic("shapi", 0, "swirl")
def _(s):
    def foot(x, y, k, d, c): T = at_(x, y, k, d); s.put([T(path("M -9 26 C -14 10 -14 -10 -8 -16 C 0 -22 12 -20 13 -8 C 14 4 8 12 8 24 C 6 34 -6 34 -9 26"))] + [T(oval(a, b, r)) for a, b, r in ((-9, -24, 5.6), (0, -28, 4.6), (8, -27, 4), (15, -22, 3.4))], c, fat=6, low="6a3a20")
    foot(31, 56, .98, 180, "c88a54"); foot(70, 46, .98, 0, "f2c48a"); s.put([tape("M 40 92 C 44 98 60 98 70 90", 4), path("M 64 82 L 82 82 L 74 97 L 64 82")], "ffe23a", fat=3, ink=2); [s.put(star(x, y, 8, 2.6, 4, d), "e8ffd0", fat=2, ink=1.6) for x, y, d in ((50, 14, 10), (92, 84, 30), (10, 18, 20))]
@pic("shapi", 1, "rings")
def _(s):
    def man(x, y, c, low, e): s.put(path(f"M {x - 25} 104 C {x - 26} {y + 28} {x - 12} {y + 20} {x} {y + 20} C {x + 12} {y + 20} {x + 26} {y + 28} {x + 25} 104 L {x - 25} 104"), c, fat=9, low=low); s.put(oval(x, y + 6, 14, 16), c, fat=9, low=low); s.put(path(f"M {x - 29} {y - 1} C {x - 18} {y - 7} {x - 15} {y - 8} {x - 13} {y - 18} C {x - 8} {y - 26} {x + 8} {y - 26} {x + 13} {y - 18} C {x + 15} {y - 8} {x + 18} {y - 7} {x + 29} {y - 1} C {x + 16} {y + 7} {x - 16} {y + 7} {x - 29} {y - 1}"), c, fat=6, low=low); [s.flat(oval(x + a, y + 9, 3, 3.6), e) for a in (-5.5, 5.5)]
    man(64, 36, "c8ffd8", "6ad0a0", "2a8a6a"); man(36, 46, "3a5a3c", "142a24", "ffe23a"); s.swoosh("M 86 88 C 98 74 98 56 92 46", 5, "ffffff", .9, 1)
@pic("shapi", 2, "speed")
def _(s):
    s.put([path("M 26 -6 L 74 -6 C 70 30 74 52 80 62 C 88 76 100 82 106 84 L 106 92 C 90 92 78 88 70 82 L 74 104 L 26 104 L 30 82 C 22 88 10 92 -6 92 L -6 84 C 0 82 12 76 20 62 C 26 52 30 30 26 -6")], "9a6a40", fat=10, low="4e3020"); [s.flat(tape(d, .6, 2, .6), "5a3a24", .8) for d in ("M 34 0 C 36 16 34 26 32 36", "M 66 2 C 63 18 66 30 69 40", "M 50 -2 L 50 18")]; s.put(path("M 34 92 C 28 60 34 34 50 32 C 66 34 72 60 66 92 L 34 92"), "0c1a24", ink=2, fat=2, shine=0, drop=False); s.put([tape("M 44 82 C 48 66 58 60 76 60", 8, 8, 7), path("M 70 42 L 98 60 L 70 78 L 70 42")], "c8ff6a", fat=6, shine=.6, low="58a83a"); leaf(s, 84, 18, 20, 30); leaf(s, 16, 22, 20, 150)
@pic("shapi", 3, "plain")
def _(s):
    s.mix(np.clip((np.hypot(*(np.mgrid[0:s.c.shape[0], 0:s.c.shape[1]] / s.c.shape[0] - .5)) - .16) * 1.6, 0, .85), "050a18"); s.put(tape("M 32 26 C 32 0 68 0 68 26", 3.2), STEEL, fat=3); s.put(path("M 28 34 L 38 18 L 62 18 L 72 34 L 28 34"), GOLD, fat=5, low="a86a1c"); s.put(path("M 32 36 L 68 36 C 76 50 74 68 66 80 L 34 80 C 26 68 24 50 32 36"), "9ac8d8", fat=8, low="3a5a78", shine=.9); s.put(box(24, 80, 76, 94, 3), GOLD, fat=6, low="a86a1c"); s.put(box(47, 66, 53, 80, 1), "4a3a3a", ink=1.2, fat=2, drop=False); s.flat(oval(50, 65, 2.6), "ff8a3a"); s.swoosh("M 50 62 C 40 54 60 50 50 42 C 44 36 52 34 60 40", 4.4, "f4f8ff", .95, 1)
    [s.put([oval(x, y, 5, 6.4)], "ffe23a", ink=1.4, fat=3, drop=False) or s.flat(oval(x, y, 1.6, 5), "14101c") for x, y in ((8, 52), (20, 52), (82, 24), (94, 24))]
@pic("bufeo", 0, "speed")
def _(s):
    s.swoosh("M 2 96 C 8 76 16 66 26 60", 8, "ffe0ec"); s.put(tape("M 8 98 C 24 82 38 68 52 52", 4.4), "3aa84a", fat=3, low="1c6a34"); leaf(s, 30, 74, 26, 20); leaf(s, 26, 78, 22, -120); s.put([oval(64 + 18 * np.cos(a), 36 + 18 * np.sin(a), 15) for a in np.radians(np.arange(20, 380, 72))], RED, fat=10, low="8a0c2a", shine=.5); s.put(oval(64, 36, 18), "ff4a4a", ink=1.8, fat=9, low="b0142c", drop=False); s.flat(tape("M 64 36 C 66 30 74 34 70 41 C 64 48 52 42 55 31 C 60 20 78 22 80 36", .8, 3, .8), "8a0c2a", .9); [s.put(star(x, y, 7, 2.2, 4), "ffffff", ink=1.2, fat=2, drop=False) for x, y in ((90, 72), (22, 22))]
@pic("bufeo", 1, "rays", (50, 58))
def _(s): s.put(path("M 4 82 C 6 70 24 72 26 68 L 32 40 C 36 32 64 32 68 40 L 74 68 C 76 72 94 70 96 82 C 90 94 10 94 4 82"), "fffaf0", fat=10, low="d0c0e0"); s.put(path("M 28.5 58 L 71.5 58 L 74 68 C 66 74 34 74 26 68 L 28.5 58"), "ff5a8a", ink=1.6, fat=4, low="b01c5a", drop=False); s.put(tape("M 50 34 C 38 26 62 20 50 10 C 42 2 62 0 72 6 C 80 12 74 20 68 17", 5, 6, 1.5), "7ae0ff", fat=5, ink=2, low="2a8ad0", shine=.8); [drop(s, x, y, .6, "7ae0ff", d) for x, y, d in ((22, 24, -20), (86, 30, 20), (28, 46, -8))]
@pic("bufeo", 2, "rings")
def _(s): T = at_(44, 62, 1.0, 58); s.put(T(box(-16, 28, 16, 60, 3)), "fffaf0", fat=6); s.put(T(oval(0, 34, 3)), GOLD, ink=1, fat=2, drop=False); hand(s, T, "ffb0c4", "e0688c"); heart(s, 74, 26, .92); note(s, 24, 22, .56, "ffffff", -8); [s.put(star(x, y, 6, 2, 4), "ffffff", ink=1.1, fat=2, drop=False) for x, y in ((50, 12), (92, 52))]
@pic("bufeo", 3, "plain")
def _(s): s.put(oval(24, 26, 15), "fff3c0", fat=8, cut=oval(32, 21, 13), ink=2); [s.flat(star(x, y, 4, 1.4, 4), "ffffff") for x, y in ((46, 10), (8, 52), (54, 24))]; wave(s, "ff7aa8", "8a1c78", "fff0f8"); clock(s, 34, 70, 24, 150, 0)
@pic("aurelia", 0, "speed")
def _(s): cloud(s, 48, 26, 1.16); bolt(s, 54, 68, .92, deg=6); sparks(s, 46, 98, 6, 18, 7, "fff3a0", 4, 180)
@pic("aurelia", 1, "plain")
def _(s): [drop(s, x, y, k, "7ad8ff", 12) for x, y, k in ((18, 66, .9), (38, 78, 1.0), (60, 68, .95), (82, 78, .9), (28, 94, .7), (74, 97, .7), (50, 98, .7))]; cloud(s, 50, 30, 1.32, "dfe8fa", "6a7cb4")
@pic("aurelia", 2, "speed")
def _(s):
    [s.swoosh(d, 6, "f0fbff", .95, 1) for d in ("M 60 16 C 74 10 88 18 98 8", "M 70 40 C 80 34 90 42 100 34", "M 72 64 C 82 58 92 68 102 60")]; T = lambda p: turn(p, 74, (40, 50)); s.put(T(tape("M 40 46 L 40 92 C 40 100 28 100 28 91", 3.2)), WOOD, fat=3)
    s.put(T(path("M -4 50 C -2 8 82 8 84 50 C 78 42 68 42 62 50 C 56 42 46 42 40 50 C 34 42 24 42 18 50 C 12 42 2 42 -4 50")), "ffd23a", fat=10, low="e07a1c", shine=.6); s.flat([T(path("M 40 18 C 24 24 18 36 18 50 C 24 42 34 42 40 50 L 40 18")), T(path("M 40 18 C 56 24 62 36 62 50 C 68 42 78 42 84 50 C 82 26 60 16 40 18"))], "ff5a3a", .75); s.put(T(oval(40, 14, 3.6)), GOLD, ink=1.6, fat=2)
@pic("aurelia", 3, "rays")
def _(s): clock(s, 50, 58, 38, 90, 0); cloud(s, 30, 20, .80, "dfe8fa", "6a7cb4"); cloud(s, 74, 22, .72, "dfe8fa", "6a7cb4"); bolt(s, 24, 66, .74, deg=8); bolt(s, 82, 70, .66, deg=-4)
@pic("lorita", 0, "speed")
def _(s): T = bubble(s, 58, 42, 1.32, "ffffff"); [bang(s, at_(58 + x, 42, 1.45, d)) for x, d in ((-13, -8), (13, 8))]; [s.swoosh(d, 5, "fff3a0", .95, 1) for d in ("M 6 60 L 24 66", "M 4 78 L 22 78", "M 12 96 L 26 88")]
@pic("lorita", 1, "swirl")
def _(s): bubble(s, 64, 30, .96, "ff6a5a", 0, -1); bang(s, at_(64, 29, .95), "ffffff"); bubble(s, 38, 66, 1.12, "ffffff"); bang(s, at_(38, 65, 1.1)); s.put([tape("M 74 60 C 90 66 88 84 72 86", 4.6), path("M 76 74 L 76 98 L 60 86 L 76 74")], "ffe23a", fat=4, low="e08a1c"); s.put([tape("M 26 40 C 10 34 12 16 26 14", 4.6), path("M 23 2 L 23 26 L 39 14 L 23 2")], "ffe23a", fat=4, low="e08a1c")
@pic("lorita", 2, "speed")
def _(s):
    for i in range(6): x = 4 + i * 15.4; s.put(path(f"M {x + 6 - i * 1.2} 60 L {x + 20.3 - i * 1.2} 60 L {x + 15.4} 86 C {x + 13} 97 {x + 2.4} 97 {x} 86 L {x + 6 - i * 1.2} 60"), "fffaf0" if i % 2 else RED, fat=4, ink=2)
    s.put(box(4, 54, 96, 63, 2), "b8702e", fat=4); F = path("M 26 44 L 20 36 L 28 34 C 28 28 32 24 37 20 L 40 24 L 42 15 C 54 6 72 0 92 2 C 92 18 84 32 72 40 L 66 36 L 66 44 C 56 49 44 52 32 50 L 26 44"); s.put(F, "ff4a3a", fat=7, low="a0142a", shine=.6); m = fill(F); s.flat(path("M 58 -2 L 104 -2 L 104 40 L 74 46 L 58 -2"), "ffd23a", .92, m); s.flat(path("M 78 -4 L 104 -4 L 104 34 L 88 34 L 78 -4"), "3a8af0", .95, m); s.flat(tape("M 12 53 C 34 42 58 26 86 7", 3.2, 2.4, .8), "fffaf0"); [s.flat(tape(d, .5, 1.5, .5), "7a1430", .55, m) for d in ("M 40 40 L 38 24", "M 54 31 L 54 12", "M 46 37 L 62 44", "M 60 27 L 78 34", "M 68 21 L 70 5")]; s.swoosh("M 4 46 C 0 30 6 14 18 6", 6, "ffffff", .95, 1)
@pic("lorita", 3, "rays", (20, 60))
def _(s):
    for x, y, k, c, f in ((76, 24, .72, "ffd83a", 1), (80, 58, .74, "ffffff", 1), (72, 88, .60, "7ad8ff", 1), (46, 14, .54, "ff9ac0", 1)): T = bubble(s, x, y, k, c, 0, f); bang(s, at_(x, y - 1, k * .95), "b0142c")
    s.put(path("M -6 104 L -6 34 C 4 14 34 12 44 32 L 40 58 C 48 70 44 92 30 104 L -6 104"), "2fc05a", fat=10, low="14703a"); s.put(path("M 32 30 C 50 24 62 36 62 52 C 52 46 42 48 34 50 L 32 30"), "ffb42a", fat=6, low="c0601c", shine=.7); s.put(path("M 32 66 C 42 64 50 70 50 78 C 42 80 34 80 30 76 L 32 66"), "ffb42a", fat=4, low="c0601c"); s.put(path("M 32 52 C 42 50 50 56 52 60 C 44 64 36 66 32 64 L 32 52"), "8a1430", ink=1.2, fat=2, drop=False); s.put(oval(18, 36, 10), "fffaf0", ink=1.6, fat=4, drop=False); s.flat(oval(21, 36, 5), "14101c"); s.flat(oval(22.6, 34, 1.7), "ffffff")
@pic("casimiro", 0, "speed")
def _(s): s.put(tape("M 72 20 C 90 6 88 -6 104 -4", 4), "f2dcae", fat=3, low="b08a50"); T = lambda p: turn(p, 28, (50, 50)); s.put([T(box(45, 18, 55, 86, 3)), T(box(28, 26, 72, 35, 4)), T(path("M 6 58 L 24 60 L 18 66 C 26 78 38 80 50 80 C 62 80 74 78 82 66 L 76 60 L 94 58 L 92 76 L 87 71 C 78 90 64 95 50 95 C 36 95 22 90 13 71 L 8 76 L 6 58"))], "dfe6f4", fat=7, shine=.8, low="6a7cac"); s.put(T(oval(50, 10, 10)), "dfe6f4", cut=T(oval(50, 10, 4.6)), fat=4, low="6a7cac"); [drop(s, x, y, .5, "bfeaff", d) for x, y, d in ((12, 26, -30), (90, 84, 30))]
@pic("casimiro", 1, "rings")
def _(s):
    [s.put(box(x, 4, x + 9, 98, 3), WOOD, fat=5, low="6a3a20") for x in (1, 90)]; [s.flat(tape(d, 1.8), "f2dcae") for d in ("M 6 24 C 14 30 18 34 24 40", "M 94 24 C 86 30 82 34 76 40")]; s.put(path("M 8 28 C 22 50 78 50 92 28 C 90 72 70 86 50 86 C 30 86 10 72 8 28"), "ff6a4a", fat=12, low="a01c3a"); [s.flat(tape(f"M {10 + 3.4 * i} {38 + 10 * i} C {28 + 2 * i} {58 + 8 * i} {72 - 2 * i} {58 + 8 * i} {90 - 3.4 * i} {38 + 10 * i}", 1, 3.6, 1), c, .9) for i, c in enumerate(("ffe08a", "fffaf0", "6ad0ff"))]
    s.put(oval(50, 24, 18), "ffffff", fat=5); s.flat(oval(50, 29.5, 7.6), "2a4ad0"); s.flat(tape("M 56 12 C 46 15 43 23 44.4 30", 2.6, 4.4, 4.4), "2a4ad0"); s.flat(oval(50.2, 29.6, 3.1), "ffffff")
@pic("casimiro", 2, "swirl")
def _(s):
    T = lambda p: turn(p, -12, (48, 62)); s.put(T(path("M 8 42 C 30 48 66 48 88 42 C 94 38 98 44 93 50 C 88 62 88 70 93 82 C 98 88 92 94 86 90 C 64 84 32 84 10 90 C 4 94 -2 88 3 82 C 8 70 8 62 3 50 C -2 44 2 38 8 42")), "f4f8ff", fat=15, low="8fa4d8", shine=.5); [s.flat(T(tape(d, .6, 2, .6)), "8fa4d8", .9) for d in ("M 34 60 C 42 68 54 68 62 60", "M 14 52 C 18 56 20 58 26 60", "M 82 52 C 78 56 76 58 70 60")]
    for x, y, k in ((56, 26, .62), (74, 16, .86)): s.put(at_(x, y, k)(path("M -13 -14 L 13 -14 L 13 -8 L -3 8 L 13 8 L 13 14 L -13 14 L -13 8 L 3 -8 L -13 -8 L -13 -14")), "ffe23a", fat=4, low="e08a1c")
    s.swoosh("M 90 60 C 102 76 92 96 72 98", 6, "ffffff", .95, 1)
@pic("casimiro", 3, "rays", (50, 40))
def _(s):
    s.put(oval(84, 14, 9), "fff3c0", ink=1.6, fat=5); s.put(box(41, 8, 59, 34, 1), RED, fat=5, low="8a1424"); s.put(box(39, 6, 61, 14, 1), "2c3350", fat=3); s.swoosh("M 50 6 C 40 -4 24 6 14 -2", 9, "e8f0ff", .95, 1); s.put(box(22, 32, 78, 52, 2), "fffaf0", fat=4, low="c0c8e0"); s.put(box(14, 48, 86, 68, 2), "fffaf0", fat=4, low="c0c8e0"); [s.flat(box(x, 37, x + 7, 45, 1), "ffc83a") for x in (28, 40, 53, 65)]; [s.flat(box(x, 54, x + 7, 62, 1), "ffc83a") for x in (20, 33, 46, 60, 73)]
    s.put(path("M 2 66 L 98 66 C 96 80 90 88 84 94 L 14 94 C 8 86 4 78 2 66"), "2f6ad0", fat=8, low="14286a", shine=.5); s.flat(path("M 4 72 L 96 72 L 95 76 L 5 76 L 4 72"), "ffffff", .9); s.put(path("M -4 90 C 16 82 30 96 50 89 C 70 82 84 96 104 88 L 104 104 L -4 104 L -4 90"), "3aa0e8", fat=5, low="1450a0")
@pic("bea", 0, "rays")
def _(s): [s.swoosh(d, 6, "fff3d8", .95, 1) for d in ("M 4 24 C -2 44 2 64 12 80", "M 96 24 C 102 44 98 64 88 80")]; hand(s, at_(51, 48, 1.16, 4), "b8703c", "6a3420", "ff3f8a"); s.put(at_(51, 48, 1.16, 4)(box(-18, 33, 18, 38, 1)), GOLD, ink=1.2, fat=2, drop=False)
@pic("bea", 1, "swirl")
def _(s):
    s.flat(star(17, 84, 24, 11, 10, 6), "fff3a0", .95); T = at_(20, 62, .9, -152); s.put([T(oval(0, -21, 9)), T(path("M -11 -10 C -6 -13 6 -13 11 -10 L 9 16 L -9 16 L -11 -10")), T(tape("M -9 -7 L -22 -20", 3.4)), T(tape("M 9 -7 L 22 -18", 3.4)), T(tape("M -5 14 L -14 32", 4)), T(tape("M 5 14 L 12 32", 4))], "8fb2ff", fat=5, low="3a4ab0")
    s.put(path("M 44 104 C 42 74 50 58 70 56 C 90 58 98 74 96 104 L 44 104"), "ff3f8a", fat=12, low="8a1450"); s.put(oval(70, 42, 15, 17), "b8703c", fat=9, low="6a3420"); s.put([oval(70, 30, 17, 13), oval(70, 14, 8)], "2c1820", fat=7, low="140a10", shine=.5); s.put(star(70, 82, 12, 5.4, 5), "ffd83a", ink=1.6, fat=3, drop=False)
    s.put([tape("M 97 44 C 98 -6 46 -10 26 22", 5.6, 6.4, 5.4), path("M 40 26 L 13 18 L 18 46 L 40 26")], "ffe23a", fat=5, low="e08a1c", shine=.7)
@pic("bea", 2, "speed")
def _(s):
    [s.put(tape(f"M 40 {-4} C {30 - 4 * i} 22 {2 + 9 * i} 34 {2 + 9 * i} 52 C {2 + 9 * i} 70 {30 - 4 * i} 82 40 104", 3.4), c, fat=3, ink=2.2, low=l) for i, (c, l) in enumerate((("4aa0ff", "1c4ab0"), ("fffaf0", "b0b8d0"), (RED, "a0142a")))]; s.put([tape("M 26 52 L 66 52", 9), path("M 58 28 L 94 52 L 58 76 L 58 28")], "ffe23a", fat=8, low="e08a1c", shine=.7); s.flat(star(94, 52, 15, 5.4, 8, 10), "ffffff"); sparks(s, 94, 52, 13, 26, 8, "fff3a0", 5, 10); [s.swoosh(d, 5, "ffffff", .95, 1) for d in ("M 38 26 L 58 18", "M 38 78 L 58 86")]
@pic("bea", 3, "rays", (50, 30))
def _(s):
    s.flat(star(50, 88, 62, 32, 16, 5), "fff3a0", .95); s.put(path("M 36 14 C 30 40 14 60 -4 72 C 6 72 10 78 10 88 C 18 78 26 80 32 92 C 38 82 44 84 50 98 C 56 84 62 82 68 92 C 74 80 82 78 90 88 C 90 78 94 72 104 72 C 86 60 70 40 64 14 L 36 14"), "ff3f8a", fat=11, low="8a1450", shine=.6); [s.flat(tape(d, .6, 2.8, .6), "8a1450", .75) for d in ("M 38 26 C 34 50 26 66 14 78", "M 43 28 C 42 54 38 72 33 84", "M 62 26 C 66 50 74 66 86 78", "M 57 28 C 58 54 62 72 67 84")]; s.put(star(50, 54, 20, 9, 5), "ffd83a", fat=6, low="e08a1c", shine=.7); s.put(path("M 32 8 C 40 16 60 16 68 8 L 68 20 C 58 27 42 27 32 20 L 32 8"), GOLD, fat=5, low="c07a1c"); [s.swoosh(d, 6, "ffffff", .95, 1) for d in ("M 12 8 L 12 34", "M 88 8 L 88 34")]
@pic("kapi", 0, "speed")
def _(s):
    s.flat(star(74, 34, 36, 15, 11, 6), "fff3a0", .95); T = lambda p: turn(p, 48, (46, 56)); s.put(T(path("M 32 18 L 60 18 C 62 40 60 70 66 118 L 26 118 C 32 70 30 40 32 18")), "6a3a2c", fat=9, low="3a1c1c"); [s.flat(T(path(f"M 31.6 {y} C 40 {y + 5} 52 {y + 5} 60.6 {y} L 60.8 {y + 7} C 52 {y + 12} 40 {y + 12} 31 {y + 7} L 31.6 {y}")), "fffaf0", .97) for y in (40, 56, 72, 88, 104)]; s.put(T(path("M 27 24 C 24 8 30 -2 38 -4 L 45 10 L 47 10 L 54 -4 C 62 -2 68 8 65 24 C 56 30 36 30 27 24")), "2c2434", fat=7, shine=.8); sparks(s, 76, 30, 20, 34, 9, "ffffff", 4, 12)
@pic("kapi", 1, "speed")
def _(s): s.put(path("M -6 14 C 14 10 34 20 38 36 C 40 46 36 50 30 50 L -6 54 L -6 14"), "7a4632", fat=9, low="4a241c"); s.put(path("M -6 60 C 10 62 26 62 32 68 C 32 78 18 88 -6 88 L -6 60"), "7a4632", fat=7, low="4a241c"); s.put(oval(29, 30, 3.4, 4.6, -20), "24141c", ink=0, fat=2, drop=False); s.put(tape("M 0 57 C 30 54 40 70 58 64 C 78 56 74 32 88 28 C 98 26 100 38 92 40", 10, 8, 5), "7a6ae8", fat=8, low="3a2a9a", shine=.8); [drop(s, x, y, .46, "d8f0ff", d) for x, y, d in ((62, 84, 0), (76, 74, -10), (62, 40, 20))]
@pic("kapi", 2, "rings")
def _(s):
    s.put([path("M 34 24 C 22 2 14 -2 10 4 C 8 14 16 28 28 34 L 34 24"), path("M 66 24 C 78 2 86 -2 90 4 C 92 14 84 28 72 34 L 66 24")], "7a4632", fat=6, low="4a241c"); s.put(path("M 26 44 C 26 14 74 14 74 44 L 72 60 L 28 60 L 26 44"), "7a4632", fat=9, low="4a241c"); [s.put(oval(x, 36, 7), "fffaf0", ink=1.6, fat=3, drop=False) or s.flat(oval(x + d, 37, 3.6), "14101c") for x, d in ((38, 1.4), (62, 1.4))]
    s.put(path("M 4 46 L 50 52 L 96 46 L 96 94 L 50 100 L 4 94 L 4 46"), "f6f0e0", fat=4, low="c8bca4"); s.flat(tape("M 50 53 L 50 99", 1.4), "a89c88"); s.flat([box(11, 54, 44, 60, 0), box(56, 54, 89, 60, 0)], "2c2434"); s.flat(box(11, 65, 27, 86, 0), "8fa89c"); [s.flat(box(a, y, b, y + 2.2, 0), "8a8478") for a, b in ((30, 44), (56, 71), (75, 89)) for y in (66, 71, 76, 81, 86)]
@pic("kapi", 3, "swirl")
def _(s):
    for i, r in enumerate((60, 50, 40, 30, 20, 10)): s.flat(oval(50 + (i % 2) * 2, 52, r, r * .94), "fffaf0" if i % 2 else "4a2430", .96)
    s.put([path("M 6 -4 L 40 -4 C 30 26 34 66 22 104 L -4 104 L -4 20 L 6 -4"), path("M 94 -4 L 60 -4 C 70 26 66 66 78 104 L 104 104 L 104 20 L 94 -4")], "c8a45c", fat=9, low="6a4a2a"); [s.put(oval(x, y, 3.4), "4a2a1c", fat=2, ink=1.2, drop=False) for x, y in ((25, 44), (22, 66), (75, 44), (78, 66))]; s.put([path("M 14 -4 L 40 -4 L 34 26 L 14 -4"), path("M 86 -4 L 60 -4 L 66 26 L 86 -4")], "e8cc8a", fat=4, ink=2)
@pic("signal", 0, "rings")
def _(s): [s.swoosh(d, 6, "fff3a0", .95, 1) for d in ("M 12 30 C 4 22 4 14 8 6", "M 28 24 C 24 14 26 6 32 0", "M 44 24 C 46 14 52 8 60 6")]; T = lambda p: turn(p, -8, (50, 56)); s.put([T(oval(60, 62, 30)), T(box(4, 34, 62, 60, 4))], "e8eefc", fat=10, shine=.9, low="7486b8"); s.put(T(box(22, 33, 36, 47, 1)), "2c3350", ink=1.4, fat=2, drop=False); s.put(T(oval(60, 62, 14)), RED, fat=7, ink=2, low="a0142a", shine=.7, drop=False); s.put(T(oval(92, 44, 7)), GOLD, cut=T(oval(92, 44, 3)), fat=3)
@pic("signal", 1, "plain")
def _(s):
    [s.flat(path(f"M {4 + 24 * i} 104 L {16 + 18 * i} 62 L {25 + 18 * i} 62 L {18 + 24 * i} 104 L {4 + 24 * i} 104"), "ffffff", .9) for i in range(4)]; s.put(box(2, 14, 98, 54, 13), "2c3350", fat=8, shine=.6)
    for x, c, l in ((19, "ff3a2a", "a0101c"), (50, "ffc22a", "c0601c"), (81, "3ae06a", "14803a")): s.glow(oval(x, 34, 12), c, 6, .7); s.put(oval(x, 34, 12), c, fat=10, low=l, shine=.9, drop=False)
@pic("signal", 2, "speed")
def _(s): s.put(box(-6, 38, 22, 82, 3), "4a6ad0", fat=7, low="1c2a7a"); s.put([path("M 18 42 C 28 34 46 34 54 42 L 58 70 C 52 84 32 84 18 78 L 18 42"), tape("M 44 45 L 92 41", 8, 8, 6.4), tape("M 34 42 C 38 32 44 26 48 22", 7, 7, 5)], "fffaf0", fat=8, low="b0bce0"); [s.flat(tape(d, 1.6), "5a6aa0", .85) for d in ("M 40 54 L 58 54", "M 40 64 L 58 64", "M 40 73 L 54 73")]; sparks(s, 92, 40, 11, 22, 8, "ffe23a", 4, 20)
@pic("signal", 3, "rays")
def _(s): s.glow(oval(50, 50, 42), "ff5a3a", 8, .7); O = lambda r: np.array([[50 + r * np.cos(a), 50 + r * np.sin(a)] for a in np.radians(np.arange(22.5, 382.5, 45))]); s.put(O(48), "ffffff", fat=5); s.put(O(41), "f02a2a", ink=1.8, fat=6, low="a0101c", drop=False); hand(s, at_(51, 53, .78, 0), "ffffff", "c8d4f0")
@pic("dieudonne", 0, "speed")
def _(s): [s.swoosh(f"M {0 + 4 * i} {58 + 16 * i} L {22 + 4 * i} {50 + 15 * i}", 5, "f0e0ff", .95, 1) for i in range(3)]; T = at_(58, 46, 1.06, 38); hand(s, T, "ffd23a", "c0741c", "fffaf0"); [s.flat(T(tape(d, .8, 2, .8)), "a0601c", .8) for d in ("M -8 6 L -9 20", "M 1 5 L 1 20", "M 10 6 L 10 19")]; s.put(T(oval(0, 41, 4)), RED, ink=1.4, fat=3, drop=False)
@pic("dieudonne", 1, "swirl")
def _(s):
    s.swoosh("M 12 88 C 30 106 80 104 94 76", 8, "f0e0ff"); s.swoosh("M 88 16 C 70 -2 24 0 10 30", 8, "f0e0ff"); s.put(path("M 12 30 L 36 26 C 40 44 52 50 68 52 C 86 54 94 62 94 74 L 12 74 L 12 30"), "fffaf0", fat=9, low="c8bcd8"); s.put(path("M 64 52 C 84 52 95 60 94 74 L 62 74 C 60 66 60 58 64 52"), "8a3420", ink=2, fat=6, low="4a1420", shine=.7, drop=False); s.put(path("M 12 40 L 28 44 L 28 74 L 12 74 L 12 40"), "8a3420", ink=2, fat=5, low="4a1420", drop=False); s.put(path("M 10 74 L 95 74 L 95 80 L 44 80 L 34 80 L 34 90 L 10 90 L 10 74"), "2c1c2c", fat=3); [s.flat(tape(np.array([[a, b], [a + 9, b - 7]]), 1.8), "8a3420") for a, b in ((39, 45), (46, 50), (53, 54))]
@pic("dieudonne", 2, "rays")
def _(s):
    s.put(path("M 30 8 L 70 8 L 74 104 L 26 104 L 30 8"), "fffaf0", fat=3, low="d0c4e0"); s.put(path("M 50 14 L 57 22 L 53 30 L 58 70 L 50 80 L 42 70 L 47 30 L 43 22 L 50 14"), RED, fat=4, low="8a1430")
    for m in (1, -1): F = lambda p: np.array([50, 0]) + (np.asarray(p, float) - [50, 0]) * [m, 1]; s.put(F(path("M 66 6 C 82 8 98 16 106 28 L 106 104 L 70 104 C 76 70 74 36 66 6")), "ff9ae8" if m == 1 else "ffd83a", fat=6, low="b0349a" if m == 1 else "e07a1c", shine=.7); s.put(F(path("M 62 4 C 70 10 78 36 76 60 L 68 44 L 62 4")), "4a2a9a", fat=5, low="24104a"); [s.put(F(star(x, y, 6.5, 2.2, 4)), "ffffff", ink=0, fat=2, drop=False) for x, y in ((88, 36), (84, 74), (97, 56), (95, 90))]
@pic("dieudonne", 3, "plain")
def _(s):
    [s.flat(p, "fff3c0", .42) for p in (path("M 4 -4 L 18 -4 L 84 104 L 20 104 L 4 -4"), path("M 96 -4 L 82 -4 L 16 104 L 80 104 L 96 -4"))]; s.put(oval(50, 90, 42, 9), "ffe08a", ink=0, fat=4, drop=False, shine=.2); T = lambda p: turn(p, -36, (50, 56)); s.put(T(tape("M 50 10 L 50 104", 3.8)), "4a2430", fat=3); s.put(T(oval(50, 8, 7)), GOLD, fat=5, shine=.8)
    s.put(path("M 28 70 L 25 28 C 32 20 68 20 75 28 L 72 70 L 28 70"), "5a3ab8", fat=9, low="24104a", shine=.7); s.put(path("M 27 56 L 73 56 L 72 70 L 28 70 L 27 56"), "ff5a8a", ink=1.4, fat=3, drop=False); s.put(oval(50, 72, 40, 9), "5a3ab8", fat=6, low="24104a", shine=.7); [s.put(star(x, y, 8, 2.6, 4), "ffffff", ink=1.2, fat=2, drop=False) for x, y in ((14, 40), (88, 34), (80, 12))]
@pic("merveille", 0, "speed")
def _(s): [s.swoosh(f"M {4 + 2 * i} {98 - 5 * i} L {30 + 8 * i} {70 - 7 * i + abs(i - 2) * 4}", 5, "e0ffff", .9, 1) for i in range(5)]; [cap(s, x, y, r, c, d) for x, y, r, c, d in ((22, 34, 15, "ff5a4a", 5), (48, 18, 14, "ffd23a", 20), (80, 20, 16, "4aa0ff", 40), (54, 52, 17, "4ad06a", 10), (84, 60, 16, "ff8ac8", 30))]
@pic("merveille", 1, "swirl")
def _(s): s.swoosh("M 6 66 C -4 26 40 -4 76 8", 9, "e0ffff"); s.swoosh("M 94 34 C 104 74 60 104 24 92", 9, "e0ffff"); s.put([turn(box(46, 13, 54, 24, 1.5), a, (50, 50)) for a in range(0, 360, 20)] + [oval(50, 50, 34)], "ffd23a", fat=6, low="c0741c", shine=.8); s.put(oval(50, 50, 28), "ff5a4a", ink=1.8, fat=8, low="a01c2a", shine=.5, drop=False); s.put(oval(50, 50, 17), "ffd23a", ink=1.6, fat=5, low="c0741c", drop=False); s.flat(star(50, 50, 13, 5.6, 5), "ffffff")
@pic("merveille", 2, "rings")
def _(s): T = at_(50, 52, 1.0, 14); s.put(T(box(-24, -36, 24, 38, 3)), "dfe8f6", fat=11, low="6a7cac", shine=.9); [s.put(T(oval(0, y, 25, 6)), "f4f8ff", fat=3) for y in (-36, 38)]; s.put(T(path("M -24 -18 C -10 -12 10 -12 24 -18 L 24 20 C 10 26 -10 26 -24 20 L -24 -18")), "ff5a8a", ink=1.6, fat=5, low="a01c5a", drop=False); c = T(np.array([[0, 4]]))[0]; cap(s, *c, 12, "ffd23a", 14); [s.swoosh(d, 6, "ffffff", .95, 1) for d in ("M 14 26 C 6 40 4 54 8 70", "M 90 28 C 98 42 98 58 92 76", "M 2 38 C -3 48 -3 56 0 64")]; [cap(s, x, y, 7, c_, 0) for x, y, c_ in ((80, 12, "4aa0ff"), (20, 92, "4ad06a"))]
@pic("merveille", 3, "rays")
def _(s):
    sparks(s, 50, 50, 18, 62, 16, "ffffff", 5, 11); g = ["ff5a4a", "ffd23a", "4aa0ff", "4ad06a", "ff8ac8", "ffa03a", "a07aff"]; [cap(s, 50 + 39 * np.cos(a), 50 + 39 * np.sin(a), 9.5, g[i % 7], i * 17) for i, a in enumerate(np.radians(np.arange(0, 360, 36)))]; [cap(s, 50 + 21 * np.cos(a), 50 + 21 * np.sin(a), 9, g[(i + 3) % 7], i * 31) for i, a in enumerate(np.radians(np.arange(18, 378, 72)))]; cap(s, 50, 50, 15, "ffd23a", 0)
@pic("tonton", 0, "rings", (40, 70))
def _(s): [s.flat(tape(oval(38, 74, r, t0=-78, t1=14), 1, 4.4, 1), "ffe0a0", .9) for r in (42, 54, 66)]; note(s, 42, 54, 1.36, "ff9a3a", 0)
@pic("tonton", 1, "swirl")
def _(s):
    s.put(path("M 22 -6 C 14 14 30 24 22 40 C 14 50 12 62 14 74 C 16 92 26 104 30 106 L 70 106 C 74 104 84 92 86 74 C 88 62 86 50 78 40 C 70 24 86 14 78 -6 L 22 -6"), "c0602a", fat=11, low="6a2a1c", shine=.6); [s.flat(tape(d, 1, 3, 1), "2c1420") for d in ("M 28 50 C 20 58 34 70 26 80", "M 72 50 C 80 58 66 70 74 80")]; s.put(path("M 38 -6 L 62 -6 L 60 74 L 40 74 L 38 -6"), "2c1c2c", ink=1.6, fat=4, drop=False); [s.flat(tape(np.array([[x, -4], [x, 100]]), 1.1), "f4f8ff") for x in (42, 47.4, 52.8, 58)]; s.put(box(35, 82, 65, 88, 1), "e9b872", ink=1.6, fat=3, drop=False)
    T = lambda p: turn(p, -16, (50, 58)); s.put(T(box(-8, 60, 108, 64, 1)), "fffaf0", ink=1.8, fat=2); s.put(T(tape("M -8 56 C 30 48 70 48 100 54", 3.4)), "8a3a1c", fat=3); s.put(T(box(90, 50, 102, 68, 2)), "2c1c2c", fat=3)
@pic("tonton", 2, "rings")
def _(s): p = tape(oval(50, 52, 37, t0=-50, t1=230), 7.6); s.put([p, path("M 14 6 L 46 16 L 20 42 L 14 6")], "ffe23a", fat=7, low="e08a1c", shine=.7); note(s, 50, 56, .92, "ffffff", 0)
@pic("tonton", 3, "rays")
def _(s): [s.flat(tape(f"M -2 {22 + 15 * i} C 34 {16 + 15 * i} 66 {28 + 15 * i} 102 {20 + 15 * i}", 1.6), "ffe8c0", .75) for i in range(5)]; [note(s, x, y, k, c, d) for x, y, k, c, d in ((15, 34, .66, "ffffff", -6), (35, 34, .66, "ffffff", -2), (55, 34, .66, "ffffff", 2))]; note(s, 70, 64, 1.24, "ff5a3a", 6); sparks(s, 58, 90, 20, 32, 9, "fff3a0", 4, 130)
def hippo(s, x, y, k): T = at_(x, y, k); s.put([T(oval(-25, -29, 8, 9)), T(oval(25, -29, 8, 9))], "7a86b8", fat=5, low="444c80"); s.put([T(oval(0, -10, 29, 26)), T(oval(0, 14, 38, 21))], "8f9ccc", fat=14, low="4c568e", shine=.6); [s.put(T(oval(a, -21, 7.5)), "fffaf0", ink=1.6, fat=3, drop=False) or s.flat(T(oval(a, -20, 3.6)), "14101c") for a in (-14, 14)]; [s.flat(T(oval(a, 4, 4.4, 3.2, d)), "343a6a") for a, d in ((-15, -20), (15, 20))]; return T
@pic("ngubu", 0, "rays")
def _(s):
    s.put([oval(22, 9, 9), oval(78, 9, 9)], "7a86b8", fat=5, low="444c80"); s.put(path("M 6 36 C 2 4 98 4 94 36 C 96 44 90 50 84 46 L 16 46 C 10 50 4 44 6 36"), "8f9ccc", fat=12, low="4c568e", shine=.6); [s.put(oval(x, 15, 6.4), "fffaf0", ink=1.6, fat=3, drop=False) or s.flat(tape(f"M {x - 5} 15 C {x - 2} 18 {x + 2} 18 {x + 5} 15", 1.6), "14101c") for x in (34, 66)]; [s.flat(oval(x, 32, 5, 3.4), "343a6a") for x in (38, 62)]
    s.put(path("M 14 42 L 86 42 C 92 60 90 76 84 86 L 16 86 C 10 76 8 60 14 42"), "b0244a", ink=2, fat=8, low="5a0c30", drop=False, shine=.1); s.put(path("M 28 86 C 28 66 72 66 72 86 L 28 86"), "ff7a9a", ink=1.4, fat=7, low="c83a6a", drop=False); s.put(path("M 4 78 C 14 86 86 86 96 78 C 98 98 80 106 50 106 C 20 106 2 98 4 78"), "8f9ccc", fat=9, low="4c568e"); s.put([path(f"M {x - 6} 82 C {x - 6} 70 {x - 2} 62 {x} 58 C {x + 2} 62 {x + 6} 70 {x + 6} 82 L {x - 6} 82") for x in (22, 78)] + [path(f"M {x - 5} 44 L {x + 5} 44 L {x} 58 L {x - 5} 44") for x in (26, 74)], "fff6d8", fat=4, ink=2, low="d8b87a")
@pic("ngubu", 1, "rings")
def _(s): T = hippo(s, 50, 58, 1.18); s.flat(T(tape("M -28 20 C -14 30 14 30 28 20", 1, 2.6, 1)), "343a6a"); s.put([T(path("M -12 24 L -5 26 L -9 16 L -12 24")), T(path("M 12 24 L 5 26 L 9 16 L 12 24"))], "fff6d8", ink=1.2, fat=2, drop=False); shield(s, at_(78, 76, .50), "4aa0ff", "1c4ab0"); heart(s, 78, 75, .44, "ffffff")
@pic("ngubu", 2, "speed")
def _(s): [s.swoosh(f"M -2 {30 + 20 * i} L {24 - 4 * abs(i - 1)} {30 + 20 * i}", 6, "e0ffff", .95, 1) for i in range(3)]; tyre(s, 56, 50, 37); s.put([turn(box(51, 10, 61, 34, 1), a, (56, 50)) for a in (45, 135, 225, 315)], "f2dcae", ink=1.6, fat=3, low="b08a50", drop=False); s.flat(star(97, 50, 14, 5, 8, 8), "ffffff"); sparks(s, 97, 50, 10, 20, 8, "fff3a0", 4, 20)
@pic("ngubu", 3, "plain")
def _(s): wave(s, "35b8c8", "14508a"); T = hippo(s, 34, 78, .72); s.put(path("M -4 92 C 14 84 30 98 48 91 C 68 84 84 98 104 90 L 104 104 L -4 104 L -4 92"), "6ae0e0", fat=5, low="1c80a8"); [drop(s, x, y, .5, "e0ffff", d) for x, y, d in ((14, 40, -20), (30, 28, -8), (6, 58, -30))]
