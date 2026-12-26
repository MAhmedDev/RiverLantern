"""The pictures of the shop, one function for each item, by its name in data/items.gd. The ground tells what an item is for: red attacks, violet is magic, blue protects,
green is about health, teal is about walking.   Drawn by tools/make_icons.sh"""
from icon_lib import *
from make_icons import WOOD, PALE, IRON, STEEL, GOLD, RED, CREAM, GREEN, LEMON, BLUE, BROWN, CRUST, cup, fire, heart, horn, leaf, lemon, note, sparks, cutter, D as ABILITY
HOT, MAGIC, GUARD, HEALTH, WALK = ("e8483a", "3a0c1e"), ("9a58f0", "1c0e42"), ("4a90ea", "0e1c4c"), ("3cb46a", "0c3434"), ("22b8b0", "0a3048")
I = {}
def item(k, ground, how="plain", at=(50, 50)):
    def deco(f): I[k] = (f, ground, how, at); return f
    return deco
def steam(s, *xs, y=26, h=22): [s.swoosh(f"M {x} {y} C {x - 7} {y - h * .4} {x + 7} {y - h * .6} {x - 1} {y - h}", 4, "fff6e8", .85, 0) for x in xs]
def T_(deg, at=(50, 50)): return lambda p: turn(p, deg, at)
def grip(s, T, x0, y0, x1, y1, c=BROWN): s.put(T(box(x0, y0, x1, y1, 4)), c, fat=5); n = 2 if y1 - y0 < 34 else 3; [s.flat(T(oval((x0 + x1) / 2, y0 + (i + .7) * (y1 - y0) / (n + .4), 1.7)), "ffdf9a") for i in range(n)]
@item("knife", HOT, "speed")
def _(s): T = T_(42); s.put(T(path("M 43 58 L 43 6 C 58 14 62 34 60 58 L 43 58")), "e4ecfa", fat=8, low="a8b8d4", shine=.9); s.flat(T(path("M 45 56 L 45 12 L 48 16 L 48 56 L 45 56")), "8796b4", .7); s.put(T(box(40, 55, 63, 62, 2)), STEEL, fat=2); grip(s, T, 43, 61, 59, 100)
@item("rolling_pin", HOT)
def _(s): T = T_(45); s.put(T(box(44, -4, 56, 104, 5)), "9a5226", fat=5); s.put(T(box(34, 18, 66, 82, 11)), PALE, fat=14, low="c07a34"); [s.flat(T(tape(f"M 35 {y} L 65 {y}", 1.7)), "9a5a24", .7) for y in (25, 75)]; s.flat(T(tape("M 42 30 L 42 68", 4)), "fff0cc", .7)
@item("espresso", MAGIC, "rings")
def _(s): cup(s, 46, 62, 1.45, saucer=True); steam(s, 36, 54, y=42, h=34)
def moka(s, a="c4cfe4", b="7e8cac", dark=False):
    s.put(tape("M 64 26 C 88 26 88 48 80 60", 8), "23283c", fat=4); s.put(path("M 32 52 L 25 92 L 73 92 L 66 52 L 32 52"), a, fat=8, low=b, shine=.7); [s.flat(tape(f"M {40 + 9 * i} 56 L {36 + 13 * i} 90", 1.5), b, .8) for i in range(3)]; s.put(path("M 33 46 L 27 20 L 14 12 L 68 14 L 65 46 L 33 46"), a, fat=8, low=b, shine=.8); s.put(box(28, 44, 70, 54, 2.5), b, fat=4); s.put(oval(47, 9, 6, 5.4), "23283c", fat=5)
@item("moka", MAGIC)
def _(s): moka(s)
@item("pan_lid", GUARD, "rings")
def _(s): s.put(oval(50, 50, 43), "a8b6d0", fat=6, shine=.8); s.put(oval(50, 50, 35), "d8e2f4", ink=1.4, fat=22, low="8a9abc", drop=False); s.put(oval(50, 50, 12), "2c3350", fat=9, shine=.9); s.flat(tape("M 24 44 C 27 32 34 26 42 23", 1, 5, 1), "ffffff", .9)
@item("apron", GUARD)
def _(s): s.put(tape("M 34 26 C 34 -4 66 -4 66 26", 5), RED, fat=2.6); [s.put(tape(d, 5, 5, 3), RED, fat=2.6) for d in ("M 26 54 C 14 52 8 60 0 58", "M 74 54 C 86 52 92 60 100 58")]; s.put(path("M 32 22 C 42 28 58 28 68 22 C 68 38 74 48 82 52 L 86 94 C 64 100 36 100 14 94 L 18 52 C 26 48 32 38 32 22"), "fff6e4", fat=9, low="d8cdb8"); s.put(box(34, 60, 66, 82, 3), "f0e2c6", fat=3, ink=1.4, drop=False); s.flat([oval(24, 70, 5, 3), oval(60, 44, 5, 3), oval(76, 84, 4, 3)], "ffffff"); s.put(oval(50, 42, 6, 5), RED, fat=4, ink=1.4, drop=False)
@item("tomato", HEALTH, "rays")
def _(s): s.put(path("M 50 24 C 78 10 98 34 92 58 C 86 86 66 94 50 92 C 34 94 14 86 8 58 C 2 34 22 10 50 24"), "ff4a30", fat=30, low="c01828", shine=.7); s.flat(oval(28, 42, 10, 5, -50), "ffd2c0", .85); s.put(turn(star(50, 24, 27, 7, 5, -90) * [1, .62] + [0, 9]), "3fb84a", fat=4, low="1c7a34"); s.put(tape("M 50 24 C 50 14 54 8 60 3", 6), "2f9a3e", fat=3)
@item("scooter_gloves", WALK, "speed")
def _(s): T = T_(8); s.put([T(box(22 + 13.5 * i, y, 33.5 + 13.5 * i, 56, 5.7)) for i, y in enumerate((18, 8, 8, 16))] , "d87a3a", fat=5); s.put(T(tape("M 26 66 C 14 58 8 48 6 38", 13)), "d87a3a", fat=6); s.put(T(path("M 21 48 L 76 48 L 74 76 L 28 76 L 21 48")), "d87a3a", fat=8, low="a84e22"); [s.flat(T(tape(f"M {34.7 + 13.5 * i} 34 L {34.7 + 13.5 * i} 52", 1.6)), "4a1c10", .8) for i in range(3)]; s.put(T(box(29, 48, 71, 60, 5)), "2c3350", fat=4, ink=1.6, drop=False); [s.flat(T(oval(36 + 9.4 * i, 54, 2.7)), "e8eefc") for i in range(4)]; s.put(T(box(25, 74, 77, 94, 4)), "2c3350", fat=5); s.flat(T(box(28, 81, 74, 85, 1)), RED)
@item("lemon", GUARD, "rays")
def _(s): lemon(s, 50, 54, 32, -18); leaf(s, 78, 30, 24, -52)
def shoe(s, c, low, sole="fff6e8", lace="ffffff", studs=False, mark=None):
    if studs: [s.put(path(f"M {x} 86 L {x + 9} 86 L {x + 7} 98 L {x + 2} 98 L {x} 86"), "23283c", fat=3, ink=1.8) for x in (12, 32, 56, 76)]
    m = s.put(path("M 12 26 C 22 32 34 32 42 24 C 48 40 58 48 72 52 C 90 56 96 64 94 80 L 8 80 C 6 60 14 48 12 26"), c, fat=11, low=low, shine=.6); s.put(path("M 6 76 L 95 76 C 98 90 92 91 88 91 L 12 91 C 6 91 5 84 6 76"), sole, fat=5); s.flat(path("M 74 53 C 88 56 94 64 93 75 L 78 75 C 78 66 77 58 74 53"), sole, .9, m)
    [s.put(tape(f"M {41 + 8.5 * i} {38 + 5.2 * i} L {52 + 8.5 * i} {32 + 5.6 * i}", 4.4), lace, fat=2, ink=1.2, drop=False) for i in range(4)]
    if mark: mark(s)
@item("boots", WALK)
def _(s): shoe(s, "b0a89c", "7c746c", "e8e0d0", "d8d0c0"); s.put(turn(box(54, 60, 72, 71, 1), -9), "d8b890", fat=2, ink=1.2, drop=False); s.flat(tape("M 24 76 L 30 91", 1.6), "6a6058")
@item("boots_haste", WALK, "speed")
def _(s): shoe(s, "ff5a3a", "c4202c", mark=lambda s: s.flat(path("M 22 70 L 44 50 L 40 60 L 58 58 L 34 73 L 37 65 L 22 70"), "ffe04a")); [s.swoosh(f"M -4 {30 + 17 * i} L {12 - 3 * i} {30 + 17 * i}", 5, "ffffff", .95, 1) for i in range(3)]
@item("boots_war", WALK, "rays")
def _(s): shoe(s, "ffd02a", "e08a14", "23283c", "ffffff", True, lambda s: [s.flat(tape(f"M {20 + 9 * i} 70 L {28 + 9 * i} 50", 4.4), "1c7a4a") for i in range(3)])
@item("boots_guard", WALK)
def _(s): s.put(path("M 6 60 C 8 50 30 46 42 34 C 60 22 92 40 96 66 C 98 76 96 80 92 80 L 10 80 C 4 80 4 68 6 60"), PALE, fat=16, low="b06a2c", shine=.6); s.put(oval(24, 56, 17, 8, -16), "5a2a16", fat=4, ink=1.6, shine=.1, drop=False); s.put(path("M 6 76 L 95 76 L 93 90 L 74 90 L 70 84 L 34 84 L 30 92 L 10 92 L 6 76"), "9a5a28", fat=4); s.put(oval(70, 50, 8), RED, fat=6, ink=1.6, drop=False); [leaf(s, 70, 50, 14, d) for d in (150, 20)]
@item("boots_ward", WALK, "rings", (50, 88))
def _(s): s.put(path("M 30 8 L 62 8 L 62 52 C 78 56 92 62 93 80 L 28 80 L 30 8"), "38a85a", fat=12, low="14664a", shine=.9); s.put(box(26, 4, 66, 15, 4), "ffd84a", fat=4); s.put(path("M 25 76 L 96 76 L 95 89 L 25 89 L 25 76"), "ffd84a", fat=4); s.flat(tape("M 38 22 L 38 62", 5), "d0ffdc", .75); [s.put(oval(x, y, r), "8ad8ff", fat=r, ink=1.5) for x, y, r in ((12, 74, 6), (84, 42, 5), (16, 50, 4))]
@item("long_peel", HOT, "rays")
def _(s): T = T_(42); s.put(T(box(45.5, 40, 54.5, 118, 4)), "9a5226", fat=4); s.put(T(path("M 22 6 C 22 -4 78 -4 78 6 L 75 44 C 74 54 58 54 55 60 L 45 60 C 42 54 26 54 25 44 L 22 6")), PALE, fat=7, low="c07a34"); s.put(T(oval(50, 25, 21)), CRUST, fat=5, ink=1.8, drop=False); s.put(T(oval(50, 25, 16)), RED, fat=3, ink=0); [s.put(T(oval(x, y, 4.6)), CREAM, fat=3, ink=0) for x, y in ((43, 19), (57, 23), (46, 33))]; leaf(s, *T(np.array([[50, 25]]))[0], 9, 10)
@item("mandolin", HOT, "speed")
def _(s): T = T_(38); s.put(T(box(45, -8, 55, 46, 2)), BROWN, fat=4); [s.flat(T(tape(f"M 45 {y} L 55 {y}", 1.4)), GOLD) for y in (6, 14, 22, 30)]; s.put(T(path("M 36 -12 C 40 -22 46 -14 50 -14 C 54 -14 60 -22 64 -12 L 58 2 L 42 2 L 36 -12")), RED, fat=4); s.put(T(path("M 50 36 C 62 40 82 54 80 76 C 78 98 22 98 20 76 C 18 54 38 40 50 36")), "f0502e", fat=14, low="a01a26", shine=.6); s.put(T(oval(50, 66, 11)), "2a0c14", fat=3, shine=0, ink=0); s.put(T(oval(50, 66, 13.4)), GOLD, cut=T(oval(50, 66, 10.4)), fat=2, ink=0); [s.flat(T(tape(f"M {x} 4 L {x} 86", 1.1)), "fff6d8") for x in (47, 50, 53)]; s.put(T(box(40, 84, 60, 89, 1)), "2c3350", fat=2, ink=1)
@item("pizza_wheel", HOT, "swirl")
def _(s): T = T_(42); s.put(T(box(44, 50, 56, 106, 5)), RED, fat=6, shine=.8); s.put(T(box(42, 44, 58, 60, 3)), STEEL, fat=4); cutter(s, 63, 36, 33, 6); s.flat(oval(63, 36, 3), "ffd84a")
@item("red_horn", HOT, "rays")
def _(s): horn(s, 51, 52, 1.35, 6)
@item("swordfish", HOT, "speed")
def _(s):
    T = T_(-42); s.put([T(path("M 6 52 C 24 34 56 34 72 47 L 112 50 L 72 53 C 56 68 24 68 6 52")), T(path("M 14 52 L -12 32 L -4 52 L -12 72 L 14 52")), T(path("M 32 40 C 36 26 46 20 56 18 C 52 28 52 34 56 42 L 32 40"))], "54b4f4", fat=9, low="d8f2ff", shine=.8); s.flat(T(oval(63, 47, 3.4)), "ffffff"); s.flat(T(oval(63.6, 47, 2)), "0a0d1c")
    [s.put(turn(path("M 0 -11 L 7 0 L 0 11 L -7 0 L 0 -11"), d, (0, 0), k, p), "eafaff", fat=4, shine=1, ink=1.7) for d, k, p in ((10, 1, (18, 26)), (-14, 1.1, (80, 76)), (20, .7, (60, 90)), (0, .6, (38, 10)))]
@item("grater", HOT)
def _(s):
    s.put(tape("M 36 20 C 36 -4 64 -4 64 20", 7), RED, fat=3.5); s.put(path("M 32 16 L 68 16 L 82 94 L 18 94 L 32 16"), "ccd8ee", fat=6, low="8a9aba", shine=.8); s.flat(path("M 60 18 L 66 18 L 79 92 L 68 92 L 60 18"), "5a6888", .45)
    [s.flat(oval(32 + (x + .5 * (y % 2)) * (8.6 + y * .5) - y * 2.0, 28 + y * 10.4, 2.7, 1.9), "2c3350") or s.flat(oval(32 + (x + .5 * (y % 2)) * (8.6 + y * .5) - y * 2.0, 29.4 + y * 10.4, 2.7, 1.2), "ffffff", .9) for y in range(6) for x in range(4)]
def bottle(s, c, low, label, deg=0, cap=WOOD): T = T_(deg); s.put(T(box(43, 0, 57, 13, 2)), cap, fat=4); s.put(T(path("M 42 11 L 58 11 L 58 30 C 72 36 75 42 75 52 L 75 91 C 75 97 25 97 25 91 L 25 52 C 25 42 28 36 42 30 L 42 11")), c, fat=13, low=low, shine=.9); s.put(T(box(28, 52, 72, 82, 2)), label, fat=3, ink=1.4, drop=False); s.flat(T(tape("M 33 44 L 33 50", 3)), "ffffff", .8); return T
@item("limoncello", MAGIC, "rings")
def _(s): T = bottle(s, "ffe640", "e0a814", CREAM); lemon(s, 50, 67, 11, -14, ink=1.4); leaf(s, 58, 60, 9, -40)
@item("dream_book", MAGIC, "swirl")
def _(s): T = T_(-6); s.put(T(box(20, 12, 86, 94, 3)), "fff4dc", fat=3); s.put(T(box(13, 6, 80, 88, 4)), "8a3ae0", fat=6, low="4a1a9a"); s.flat(T(box(18, 7, 22, 87, 0)), "3a0e7a"); s.put(T(oval(50, 44, 21)), "ffd84a", ink=0, fat=8, cut=T(oval(59, 39, 18))); [s.put(T(star(x, y, r, r * .4, 5)), "fff0a0", ink=0, fat=2) for x, y, r in ((62, 34, 8), (68, 58, 5), (34, 74, 5), (32, 18, 4.4))]
@item("chilli_oil", MAGIC, "rays")
def _(s): bottle(s, "f4532a", "a81420", CREAM, 0, "23283c"); s.put(path("M 58 57 C 66 62 62 78 38 79 C 48 74 50 70 51 60 C 52 56 55 55 58 57"), RED, fat=4, ink=1.4, drop=False); s.put(tape("M 57 58 C 58 54 61 54 63 53", 3), GREEN, ink=1, fat=1.5, drop=False)
@item("opening_night", MAGIC, "rays")
def _(s): s.put(path("M 14 84 L 5 34 L 28 54 L 50 14 L 72 54 L 95 34 L 86 84 L 14 84"), GOLD, fat=8, low="e08a14", shine=.8); s.put(box(12, 76, 88, 92, 4), "e8203e", fat=5); [s.put(oval(x, y, r), RED, fat=r, shine=.9, ink=2) for x, y, r in ((5, 32, 6), (50, 12, 7.4), (95, 32, 6))]; [s.put(oval(x, 84, 4.4), c, fat=4, shine=.9, ink=1.3, drop=False) for x, c in ((28, "6ad0ff"), (50, "ffffff"), (72, "6ad0ff"))]; s.put(star(50, 58, 11, 5, 5), "fff2b8", fat=3, ink=1.4, drop=False)
@item("granita", MAGIC, "rings")
def _(s): s.put(tape("M 70 46 L 90 4", 6), RED, fat=3); [s.put(oval(x, y, r), c, fat=r, shine=.8) for x, y, r, c in ((34, 38, 17, "fff6b0"), (64, 38, 17, "ffee80"), (49, 24, 17, "fffad0"))]; s.put(oval(20, 34, 14), "ffd21e", fat=3); s.put(oval(20, 34, 10.6), "fffbd8", ink=0, fat=2); [s.flat(turn(path("M 20 32 L 17 26 C 19 24 21 24 23 26 L 20 32"), 60 * i, (20, 34)), "ffe34a") for i in range(6)]; s.put(path("M 14 44 L 86 44 L 72 82 L 28 82 L 14 44"), "c8ecff", fat=9, low="8ac0ec", shine=.8); s.flat(path("M 20 48 L 26 48 L 34 78 L 30 78 L 20 48"), "ffffff", .8); s.put(box(24, 84, 76, 94, 4), "c8ecff", fat=4)
@item("sfogliatella", MAGIC)
def _(s): m = s.put(path("M 6 78 C 2 44 30 12 58 14 C 84 18 98 50 94 78 C 66 90 34 90 6 78"), "f4b45a", fat=16, low="c0702c", shine=.5); [s.flat(tape(f"M {6 + 4 * i} {78 - 0 * i} C {8 + 9 * i} {40 + 5 * i} {34 + 6 * i} {18 + 9 * i} {60 + 4 * i} {17 + 9 * i} C {78 + 2 * i} {24 + 8 * i} {90} {52 + 4 * i} {93 - i} 78", 1, 2.6, 1), "9a4e1c", .85, m) for i in range(1, 7)]; g = np.random.default_rng(4); [s.flat(oval(x, y, r), "ffffff", .95, m) for x, y, r in zip(g.uniform(26, 78, 34), g.uniform(16, 52, 34), g.uniform(.8, 2.0, 34))]
@item("sea_urchin", MAGIC, "rays")
def _(s): s.put(oval(50, 80, 44, 12), "f4f7ff", fat=5); s.put(oval(50, 78, 32, 7), "c8d4ec", ink=0, fat=3); s.put(star(50, 48, 46, 21, 19, -90), "6a2cc0", fat=5, low="32127a"); s.put(oval(50, 50, 24), "8a44e0", fat=20, ink=0, low="4a1a9a", shine=.8); s.put(oval(50, 50, 10, 9), "ff9a4a", fat=6, ink=1.6, drop=False); [s.flat(oval(50 + 17 * np.cos(a), 50 + 17 * np.sin(a), 1.8), "d8b0ff") for a in np.linspace(0, 5.6, 9)]
@item("laundry_cape", GUARD, "speed")
def _(s): s.put(tape("M -4 16 C 30 22 70 22 104 14", 3), "fff0d0", fat=1.5, ink=1.5); m = s.put(path("M 14 18 C 38 23 62 23 86 18 C 84 44 98 62 90 92 C 78 84 70 98 56 90 C 44 84 34 98 10 90 C 20 64 12 44 14 18"), "fdfaff", fat=9, low="c4d0ec"); [s.flat(tape(np.array([[x, 14], [x + 1, 50], [x + d, 98]]), 9), "4a9cf0", .92, m) for x, d in ((28, -3), (50, 2), (72, 6))]; [s.put(turn(box(x - 3.4, 8, x + 3.4, 28, 2), d, (x, 18)), "e0a050", fat=3, ink=1.6) for x, d in ((20, 4), (80, -6))]
@item("parmigiana", HEALTH)
def _(s): [s.put(oval(x, y, 13, 8), c, fat=7, shine=.7, ink=1.8) for x, y, c in ((24, 42, "7a2ca0"), (48, 38, "ff4a30"), (74, 42, "7a2ca0"), (36, 47, "ffd86a"), (62, 48, "ff4a30"))]; [s.put(box(x, 52, x + 14, 60, 3), "a8481f", fat=3) for x in (0, 86)]; s.put(path("M 8 48 L 92 48 L 84 90 L 16 90 L 8 48"), "e06a34", fat=9, low="9a3418"); s.put(path("M 6 46 L 94 46 L 93 56 C 82 54 80 66 72 58 C 62 52 58 70 48 60 C 38 54 30 66 24 58 C 16 54 12 58 7 56 L 6 46"), "fff0c0", fat=4, ink=1.6, drop=False); steam(s, 34, 52, 70, y=26, h=24)
@item("drain_cover", GUARD, "rings")
def _(s): s.put(oval(50, 50, 45), "6e7a98", fat=6, low="3a4460", shine=.6); s.put(oval(50, 50, 37), "4a5474", ink=1.6, fat=5, drop=False); [s.put(box(50 - w, y - 3.2, 50 + w, y + 3.2, 3), "0e1224", ink=0, fat=2, shine=0) for y, w in ((26, 18), (38, 27), (50, 30), (62, 27), (74, 18))]; [s.flat(oval(50 + 41 * np.cos(a), 50 + 41 * np.sin(a), 2), "c8d4f0") for a in np.radians(np.arange(8) * 45 + 22)]
@item("coffee_tray", HEALTH, "rings")
def _(s): s.put(oval(50, 74, 47, 17), "a8b8d8", fat=6, shine=.7, low="6a7a9e"); s.put(oval(50, 72, 38, 11), "8494b8", ink=0, fat=4); cup(s, 28, 56, .95); cup(s, 68, 60, .95, "ff8a78"); steam(s, 28, 67, y=38, h=28)
@item("cleaver", HOT, "speed")
def _(s): T = T_(42); s.put(T(path("M 28 2 L 72 2 C 74 24 73 44 70 60 L 40 60 L 28 54 L 28 2")), "dfe8f8", fat=6, low="98a8c8", shine=.8, cut=T(oval(62, 12, 4))); s.flat(T(path("M 28 4 L 33 4 L 33 55 L 28 53 L 28 4")), "ffffff", .9); grip(s, T, 50, 59, 66, 104)
@item("cards", HOT)
def _(s):
    for d, k in ((-24, 0), (0, 1), (24, 2)):
        T = T_(d, (50, 104)); s.put(T(box(30, 14, 70, 76, 4)), "fff8e8", fat=3); c = T(np.array([[50, 45]]))[0]
        if k == 0: s.put(turn(path("M 0 -13 L 9 0 L 0 13 L -9 0 L 0 -13"), d, (0, 0), 1, c), RED, fat=4, ink=0)
        if k == 1: s.put(T(oval(50, 45, 13)), GOLD, fat=5, ink=1.8, drop=False); s.flat(T(star(50, 45, 8, 4, 8)), "c8781a"); s.flat(T(box(63, 17, 67, 23, 1)), RED)
        if k == 2: s.put(T(path("M 50 30 C 62 44 66 48 60 54 C 56 58 52 55 52 53 L 54 60 L 46 60 L 48 53 C 48 55 44 58 40 54 C 34 48 38 44 50 30")), "2c3350", fat=4, ink=0)
@item("anchovies", HOT)
def _(s):
    s.put(turn(box(8, 30, 92, 92, 12)), "ffc23a", fat=5, low="d8821a"); s.put(box(15, 37, 85, 85, 8), "7a3a18", ink=0, fat=4, shine=0)
    for i in range(4): y = 44 + 11.4 * i; s.put([path(f"M 19 {y} C 32 {y - 7.4} 58 {y - 6} 70 {y} C 58 {y + 6} 32 {y + 7.4} 19 {y}"), path(f"M 67 {y} L 81 {y - 5.4} L 78 {y} L 81 {y + 5.4} L 67 {y}")], "a8d0f0", fat=4, low="5a90c4", ink=1.3, drop=False); s.flat(oval(26, y - .6, 1.6), "0a0d1c")
    s.put(path("M 10 32 C 14 2 78 -6 90 26 C 80 14 72 12 64 14 C 44 12 24 20 10 32"), "e8eefc", fat=5, low="98a8c8", shine=.8); s.put(oval(74, 18, 7), GOLD, cut=oval(74, 18, 3.4), fat=2, ink=1.6)
@item("cutter", HOT)
def _(s): s.put(path("M 12 34 L 88 34 L 90 90 L 10 90 L 12 34"), "d8e2f4", fat=6, low="8e9ec0", shine=.8); s.put(box(6, 10, 94, 36, 11), PALE, fat=11, low="b06a2c"); [s.flat(tape(f"M {x} 40 L {x} {52 if i % 2 else 58}", 2.2), "4a5474") for i, x in enumerate((26, 38, 50, 62, 74))]; s.flat(path("M 11 84 L 89 84 L 90 90 L 10 90 L 11 84"), "ffffff", .9)
@item("cassata", MAGIC)
def _(s): s.put(path("M 4 82 L 14 34 L 90 28 L 96 82 L 4 82"), "fff6e6", fat=7, low="f0d8b8"); [s.flat(path(f"M {9 - i * .5} {58 + i * 12} L 94 {55 + i * 12} L 95 {61 + i * 12} L {8 - i * .5} {64 + i * 12} L {9 - i * .5} {58 + i * 12}"), c) for i, c in ((0, "e0a050"),)]; s.put(path("M 14 36 L 10 54 C 18 60 22 50 30 52 C 40 58 46 48 54 50 C 64 56 70 46 78 48 C 86 52 90 46 92 44 L 90 28 L 14 36"), "54c878", fat=5, ink=1.5, drop=False); s.put(path("M 0 80 L 100 80 L 94 93 L 6 93 L 0 80"), "2fa85a", fat=4); [s.put(oval(x, y, 8.4), c, fat=8, shine=.9) for x, y, c in ((28, 26, RED), (51, 23, "ff9a2a"), (74, 21, RED))]
@item("score", MAGIC, "rings")
def _(s): T = T_(-7); s.put(T(box(14, 6, 80, 94, 3)), "fff6e0", fat=3, low="e8d4ac"); [s.flat(T(tape(f"M 20 {y} L 74 {y}", 1.3)), "6a5a80") for y in (22, 29, 36, 60, 67, 74)]; note(s, 36, 32, .72, "7a2ce0", -7); note(s, 58, 66, .72, "e8203e", -7); s.put(tape("M 98 34 L 56 100", 6, 5, 3), PALE, fat=3); s.put(oval(96, 37, 7), RED, fat=6)
@item("pepper", MAGIC)
def _(s): s.put(tape("M 50 -4 L 50 58", 4.4), "e0c080", fat=2); [s.put(turn(path("M 0 -4 C 8 -8 12 0 12 8 C 12 22 6 32 -6 40 C 0 26 -4 16 -7 8 C -9 0 -6 -4 0 -4"), d, (0, 0), k, p), RED, fat=6, low="b01428", shine=.9) or s.put(turn(path("M -6 0 C -5 -7 8 -8 10 0 C 6 -2 0 -1 -6 0"), d, (0, 0), k, p), GREEN, fat=2, ink=1.4) for d, k, p in ((52, 1.0, (43, 14)), (-62, 1.0, (57, 18)), (46, 1.05, (42, 36)), (-52, 1.05, (58, 40)), (-4, 1.15, (50, 54)))]
@item("mussels", HEALTH)
def _(s): s.put(tape("M 12 44 C 14 -10 86 -10 88 44", 4.4), STEEL, fat=2); [s.put(turn(path("M 0 -16 C 13 -12 15 8 0 18 C -15 8 -13 -12 0 -16"), d, (0, 0), 1, p), "2f3c80", fat=8, shine=1, low="141c48") or s.flat(turn(tape("M -4 -8 C -8 0 -6 6 -2 11", .6, 2.4, .6), d, (0, 0), 1, p), "b0c0ff", .9) for d, p in ((-60, (28, 36)), (50, (72, 36)), (10, (50, 28)), (-30, (40, 42)), (36, (61, 43)))]; s.put(path("M 12 46 L 88 46 L 78 94 L 22 94 L 12 46"), "3f9af0", fat=10, low="1a56b0", shine=.7); s.put(box(7, 42, 93, 53, 5), "8ac8ff", fat=5); s.flat(tape("M 25 60 L 31 86", 4.6), "d0ecff", .8)
@item("umbrella", GUARD, "rays", (50, 30))
def _(s):
    s.put(box(46.8, 40, 53.2, 104, 2), PALE, fat=3); m = s.put(path("M 4 54 C 6 -6 94 -6 96 54 C 90 47 80 47 73 54 C 66 47 57 47 50 54 C 43 47 34 47 27 54 C 20 47 10 47 4 54"), "fff6e6", fat=16, low="e8d8c0"); s.flat([path("M 50 8 C 36 20 28 38 27 54 C 20 47 10 47 4 54 C 5 26 24 8 50 8"), path("M 50 8 C 57 22 73 40 73 54 C 66 47 57 47 50 54 L 50 8")], "f0402e", .9, m); s.put(oval(50, 7, 5), GOLD, fat=4); s.put(path("M -4 94 C 30 84 70 84 104 94 L 104 104 L -4 104 L -4 94"), "f0d08a", fat=4)
@item("aubergine", HEALTH, "rays")
def _(s): s.put(path("M 66 26 C 82 30 80 48 70 60 C 66 84 44 98 24 92 C 2 84 4 56 24 48 C 40 42 44 24 66 26"), "8a34c8", fat=19, low="42126e", shine=1); s.flat(tape("M 18 68 C 20 58 32 56 42 50", 1, 6, 1), "e8c0ff", .8); s.put(turn(star(68, 27, 19, 8, 5, 40)), "48c052", fat=4, low="1c7a34"); s.put(tape("M 70 26 C 76 18 80 12 88 6", 8), "3aa848", fat=4)
@item("cornetto", HEALTH)
def _(s): m = s.put(path("M 4 74 C 2 40 24 16 50 16 C 76 16 98 40 96 74 C 90 82 82 76 76 66 C 68 52 60 50 50 50 C 40 50 32 52 24 66 C 18 76 10 82 4 74"), "f0a848", fat=16, low="c06a26", shine=.7); [s.flat(tape(d, 1.2, 2.8, 1.2), "8a4418", .85, m) for d in ("M 22 32 C 26 44 24 56 26 64", "M 38 18 C 40 30 38 42 40 52", "M 62 18 C 60 30 62 42 60 52", "M 78 32 C 74 44 76 56 74 64")]; [s.flat(oval(x, y, r), "ffffff", .9, m) for x, y, r in ((46, 28, 1.7), (54, 34, 1.4), (30, 40, 1.6), (70, 40, 1.6), (50, 22, 1.2), (16, 56, 1.4), (84, 58, 1.4))]; [s.put(oval(x, y, r), CRUST, fat=r, ink=1.5) for x, y, r in ((40, 84, 5), (54, 88, 3.4), (64, 82, 4))]
@item("slingshot", HOT, "speed")
def _(s): T = T_(8); s.put([T(tape("M 50 56 L 50 104", 11)), T(tape("M 50 60 C 46 46 28 44 24 14", 10, 10, 9)), T(tape("M 50 60 C 54 46 72 44 76 14", 10, 10, 9))], "b0672c", fat=6, low="74381a"); [s.put(T(tape(d, 4.4)), RED, fat=2) for d in ("M 24 22 C 30 34 38 42 46 44", "M 76 22 C 70 34 62 42 54 44")]; s.put(T(oval(50, 42, 10)), STEEL, fat=9, shine=1); [s.put(T(box(x - 7, 18, x + 7, 26, 2)), GOLD, fat=2, ink=1.4) for x in (24.6, 75.4)]
@item("thermos", MAGIC, "rings")
def _(s): s.put(tape("M 70 46 C 92 46 92 76 70 76", 7), "23283c", fat=3.5); s.put(box(26, 32, 72, 94, 7), "2f8ad8", fat=14, low="164a90", shine=.8); s.put(box(26, 50, 72, 70, 1), "fff0d0", ink=0, fat=9); [s.flat(box(26, y, 72, y + 3.4, 0), RED) for y in (53, 63)]; s.put(box(32, 14, 66, 35, 4), "d4def2", fat=9, shine=.9, low="8a9aba"); s.flat(tape("M 33 40 L 33 88", 3.4), "c8e8ff", .75); steam(s, 42, 57, y=11, h=16)
@item("garlic", MAGIC, "rings")
def _(s):
    s.put([tape("M 50 -4 C 44 20 56 34 50 56", 9)], "e8d4a0", fat=3); [s.flat(tape(f"M 46 {y} L 54 {y + 6}", 1.6), "a8843c") for y in (4, 14, 24, 34)]
    for d, k, p in ((58, .44, (26, 30)), (-58, .44, (74, 34)), (40, .46, (28, 62)), (-40, .46, (72, 66)), (0, .52, (50, 74))):
        T = lambda q: turn(q - np.array([50, 50]), d, (0, 0), k, p); s.put(T(path("M 45 2 L 57 2 C 54 18 58 26 66 34 C 92 44 96 88 50 92 C 4 88 8 44 34 34 C 44 26 48 18 45 2")), "fbf3ff", fat=13 * k * 1.3, low="cdb0e4", shine=.6); [s.flat(T(tape(q, 1, 5, 1)), "a87cc8", .85) for q in ("M 48 30 C 34 44 28 64 36 86", "M 52 30 C 66 44 72 64 64 86", "M 50 28 L 50 88")]
@item("burnt_moka", MAGIC, "rays", (50, 80))
def _(s): moka(s, "5a6078", "23263a"); [fire(s, x, y, k) for x, y, k in ((26, 88, .5), (74, 88, .5), (50, 90, .62))]; [s.swoosh(d, 6, "c8b8dc", .8, 0) for d in ("M 16 10 C 6 2 20 -2 12 -10", "M 84 16 C 74 8 92 2 82 -6")]; s.flat(tape("M 52 22 L 46 30 L 54 34 L 48 44", 2), "ff7a2a")
@item("second_slice", HOT, "rays")
def _(s): s.glow(oval(52, 50, 26), "ffd86a", 12, .5); T = T_(10); s.put(T(path("M 18 24 C 36 10 64 10 82 24 L 52 96 L 48 96 L 18 24")), "ffc84a", fat=6, low="f09a2a"); [s.put(T(oval(x, y, 8.4)), RED, fat=5, ink=1.5, drop=False) for x, y in ((38, 36), (61, 40), (49, 60))]; s.put(T(path("M 11 25 C 34 4 66 4 89 25 C 90 35 82 35 78 30 C 62 17 38 17 22 30 C 18 35 10 35 11 25")), CRUST, fat=6); s.put([tape("M 62 95 C 88 92 98 70 88 54", 6), path("M 76 60 L 86 38 L 99 57 L 76 60")], "8af08a", fat=3)
@item("drum", GUARD, "rays", (50, 44))
def _(s): ABILITY[("pulcinella", 3)][0](s)
