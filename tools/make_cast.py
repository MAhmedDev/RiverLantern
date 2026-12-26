"""The drawings of the fifteen heroes to come (docs/cast): one figure each, by our own hand, no model yet.   tools/make_cast.sh [key ...]"""
import os, sys
from concurrent.futures import ProcessPoolExecutor
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cast_lib
from cast_lib import *
WOOD, PALE, IRON, STEEL, GOLD, RED, CREAM, GREEN, BLUE = "a8642c", "e9b872", "39405a", "c9d4e6", "ffc23a", "f03a2a", "fff1d2", "3fb04a", "3f8df0"
CAST = {}
def hero(key, lit, deep, how="rays", at=(50, 56), fit=(.93, 3.5, 6.0)):
    def deco(f): CAST[key] = (f, (lit, deep), how, at, fit); return f
    return deco
@hero("bufeo", "ff9ab8", "3a1058", "rings", (50, 52))
def _(s):
    PINK, DEEP, LINEN, SH = "ff9ab0", "e0607e", "fffaf0", "d8c8c0"
    # a puddle that follows him everywhere, and what gives him away behind
    s.put(smooth((8, 116), (24, 110), (52, 112), (82, 109), (95, 115), (80, 121), (46, 122), (18, 121)), "5cc8f0", ink=1.4, fat=4, low="2a7ac0"); s.flat([oval(24, 116, 7, 1.2), oval(72, 118, 9, 1.2), oval(56, 114, 4, .8)], "ffffff", .7)
    s.put(limb((56, 88), (74, 98), (84, 90), w=(16, 11, 7)), PINK, fat=7, low=DEEP); s.put(smooth((80, 94), (84, 84), (80, 72), (90, 74), (94, 82), (103, 80), (106, 88), (96, 95), (88, 97)), PINK, fat=6, low=DEEP); s.flat(tape("M 86 92 C 90 88 92 84 92 80", .4, 1.2, .4), "a83a5e", .6)
    # legs: too short, trousers wet to the knee
    for x, k in ((41, -1), (58, 1)):
        s.put(smooth((x - 8, 84), (x + 8, 84), (x + 8 + k, 106), (x + 6 + k, 111), (x - 7 + k, 111), (x - 8, 104)), LINEN, fat=7, low="b8b0d0"); s.put(smooth((x - 6 + k, 109), (x + 5 + k, 109), (x + 7 + 4 * k, 114), (x + 4 + 4 * k, 118), (x - 6 + 5 * k, 118), (x - 9 + 3 * k, 114)), "8a4a2a", fat=5, shine=.8); s.flat(tape(pts((x - 7 + 3 * k, 112.6), (x + 5 + 3 * k, 112.6)), 1.6), "fff4e0", .9)
    # the arm behind must never let go of the hat
    s.put(limb((66, 58), (88, 56), (85, 34), (76, 22), w=(13, 12, 9)), LINEN, fat=6, low=SH); s.put(box(73.5, 22, 86, 27, 2, 52), "fffdf8", fat=2, ink=1.3)
    # body: jacket over a belly full of fish
    s.put(smooth((34, 48), (50, 44), (67, 48), (74, 64), (72, 84), (66, 94), (50, 92), (33, 94), (27, 84), (26, 64)), LINEN, fat=15, low="d4c4dc"); shirt = s.put(smooth((44, 46), (57, 46), (56, 66), (51, 88), (46, 66)), "ff6a9a", fat=6, low="c42a6a", ink=1.2, drop=False)
    [s.flat(oval(x, y, 1.6), "ffd0e0", .9, shirt) for x, y in ((47, 60), (54, 66), (49, 72), (52, 80), (50, 53), (55, 56), (46, 67))]; s.put(smooth((42, 45), (48, 58), (50, 87), (46, 90), (36, 66), (37, 50)), LINEN, fat=4, ink=1.1, drop=False); s.put(smooth((59, 45), (54, 58), (51.5, 87), (55, 90), (65, 66), (64, 50)), LINEN, fat=4, ink=1.1, drop=False, low=SH)
    [s.put(oval(54.4, y, 1.4), "8a4a2a", fat=1.2, ink=.8, drop=False) for y in (76, 83)]; s.put(smooth((59, 63), (66, 61.5), (66.5, 64), (59.5, 65.6)), "fffdf8", fat=1.6, ink=1); s.put([smooth((60, 63), (61, 56), (64, 59), (66, 55), (66, 62))], "ff6a9a", fat=1.6, ink=1, drop=False); folds(s, s.all, "a890b0", "M 32 82 C 38 85 42 84 46 82", "M 30 76 C 34 79 38 79 42 77", "M 70 80 C 66 84 62 84 58 83")
    # head: long, smiling, far too pink
    s.put(smooth((36, 46), (32, 34), (36, 21), (50, 15), (65, 20), (70, 33), (67, 46), (52, 52)), PINK, fat=16, low="f07a98", shine=.45); s.put(smooth((36, 33), (28, 32), (13, 35), (3, 39), (3.6, 45), (16, 47.6), (34, 49), (42, 44)), PINK, fat=8, low="f58aa4", shine=.5)
    s.put(smooth((5, 44), (18, 46), (34, 46), (46, 40), (44, 49), (33, 54), (18, 52.4), (6, 49)), "ffb8c4", fat=5, low=DEEP, ink=1.4, drop=False); s.flat(tape("M 3.6 44 C 16 47.6 32 47.6 41 42.4 C 45 40 48 39 50 35", 1.2, 1.6, 1.0), INK); [s.flat(pts((x - 1.1, y - .2), (x + 1.1, y - .2), (x, y + 2.3)), "ffffff") for x, y in ((7.6, 45.4), (11.6, 46.2), (15.6, 46.8), (19.6, 47.1), (23.6, 47.1), (27.6, 46.8), (31.6, 46.2))]
    s.flat(oval(46, 42, 5, 3), "ff5a80", .45); s.flat(oval(24, 34.2, 6, 1, -8), "ffffff", .65); e = eye(s, 43, 32, 4.3, (-.7, .1), iris="3a78c8"); lids(s, e, 43, 32, 4.3, "f58aa4", .30, .08, -6); s.put(tape("M 36.5 26 C 40 22.6 45 22.6 48.5 25", 1, 2.6, 1), "4a1838", fat=1, ink=.6, drop=False)
    s.put([smooth((9, 40), (15, 36.6), (20, 39.4), (25, 37), (32, 35.6), (33, 32.4), (35, 37), (29, 41.8), (21, 43), (13, 42.4))], "4a1838", fat=2, ink=.8, drop=False, shine=.6)
    # neckerchief, and the arm that must never let go of the hat
    s.put(smooth((40, 48), (52, 53), (66, 46), (67, 50), (53, 58), (41, 53)), RED, fat=3, ink=1.4); s.put([smooth((44, 53), (39, 61), (45, 62), (49, 55)), smooth((49, 55), (50, 63), (55, 61), (53, 54))], RED, fat=2.4, ink=1.3); s.put(oval(48.6, 55, 2.8), "c01c22", fat=2, ink=1.2)
    hat = s.put(smooth((24, 24), (34, 20), (52, 15.5), (70, 13), (80, 14), (79, 19), (66, 23.5), (48, 26.6), (31, 28.6)), "ffeec4", fat=4, low="d8b880", shine=.5); s.put(smooth((36, 21), (38, 6), (46, 2.4), (53, 5), (61, 1.4), (67, 6), (69, 15), (54, 21)), "ffeec4", fat=8, low="e4c48c", shine=.5); s.put(smooth((36.2, 21), (36.6, 15.6), (52, 14.4), (68, 9.6), (69, 14.6), (54, 20.6)), "4a1838", fat=2.6, ink=1, drop=False); folds(s, s.all, "b89058", "M 48 5 C 51 8 54 8 57 5", w=1.4)
    [s.put(smooth((x, y - r * 1.7), (x + r, y), (x, y + r), (x - r, y)), "8ae0ff", fat=r, ink=1.1, shine=.9) for x, y, r in ((74, 6, 2.6), (80, 9, 1.9), (71, -1, 1.8), (32, 12, 1.8), (28, 17, 1.4))]
    s.put(smooth((79, 24), (76, 18), (69, 14), (64, 16), (67, 21), (73, 26)), PINK, fat=4, ink=1.3, low=DEEP); [s.put(limb((75, 19 + 2.4 * i), (69, 16.6 + 2.4 * i), (64.6, 16.6 + 2.2 * i), w=(2.6, 2.6, 2.2)), PINK, fat=1.3, ink=.9, drop=False) for i in range(3)]
    # and a rose for somebody
    s.put(limb((14, 92), (11, 70), (15, 56), w=(1.8, 1.6, 1.4)), "2f9a48", fat=1, ink=1.1); s.put([smooth((12, 74), (4, 70), (2, 75), (8, 79)), smooth((13, 67), (20, 63), (22, 67), (16, 71))], "3fb85a", fat=2, ink=1.1)
    for r, c in ((9.4, "d81e3c"), (7, "f0405a"), (4.4, "ff6a7e"), (2, "ffa0a8")): s.put(smooth(*[(15.5 + r * (1 + .09 * np.sin(5 * a + r)) * np.cos(a), 55 + r * .9 * (1 + .09 * np.sin(5 * a + r)) * np.sin(a)) for a in np.linspace(0, 6.0, 16)]), c, fat=4, ink=1.4 if r > 8 else .6, drop=r > 8)
    s.put(limb((34, 58), (24, 74), (17, 84), w=(13, 12, 9)), LINEN, fat=6, low=SH); s.put(box(10, 80, 23, 85, 2, -48), "fffdf8", fat=2, ink=1.3); s.flat(oval(20.5, 86, 1), GOLD); s.put(smooth((18, 86), (12, 80), (7, 82), (6, 89), (11, 94), (17, 92)), PINK, fat=4, ink=1.3, low=DEEP); [s.put(limb((9, 83.4 + 3 * i), (13, 82.6 + 3 * i), (17, 84.6 + 2.6 * i), w=(2.7, 2.7, 2.2)), PINK, fat=1.3, ink=.9, drop=False) for i in range(3)]
def grin(s, d0, d1, teeth="fffaf0", tongue=None):
    """A mouth: the outline d0 filled dark, teeth along d1, a tongue."""
    m = s.put(d0, "5a1020", ink=1.0, fat=3, shine=0, drop=False)
    if tongue is not None: s.flat(tongue, "f0607a", 1, m)
    if d1 is not None: s.flat(d1, teeth, 1, m)
@hero("eusebio", "ffc46a", "5a2418", "rays", (50, 50))
def _(s):
    SKIN, IR, LO, RUST = "c4825a", "aab8c8", "66748e", "d0713a"
    # thin legs in rubber boots under a whole house
    for x, k in ((38, -1), (62, 1)): s.put(limb((x, 88), (x + k, 104), w=(9, 8, 8)), "4a5a86", fat=4); s.put(smooth((x - 6, 100), (x + 6, 100), (x + 7 + 2 * k, 110), (x + 7 + 5 * k, 118), (x - 7 + 5 * k, 118), (x - 7 + 2 * k, 110)), "e8b22a", fat=6, low="b0741a", shine=.7)
    # the far arm holds the front door like a shield
    s.put(limb((74, 52), (88, 60), (86, 74), w=(12, 11, 9)), IR, fat=5, low=LO)
    # the house: four walls, numbered
    s.put(pts((22, 42), (78, 42), (82, 92), (18, 92)), IR, fat=4, low=LO, shine=.5); [s.flat(tape(pts(a, b), 1), "3c4660", .8) for a, b in (((21, 58), (79.6, 58)), ((19.8, 75), (80.6, 75)), ((38, 42), (36, 92)), ((62, 42), (64, 92)))]
    [s.put(oval(x, y, 1), "e4ecf4", fat=1, ink=.4, drop=False) for y in (45.5, 55, 61, 72, 78, 89) for x in (24.5, 35, 41, 59, 65, 75.5)]; s.flat([smooth((22, 80), (30, 78), (33, 86), (26, 91), (20, 91)), smooth((68, 44), (77, 44), (78, 52), (72, 55))], RUST, .55)
    s.put(box(38.5, 59.5, 61.5, 79, 1), "2a3452", ink=1.2, fat=2, drop=False); s.glow(box(41, 62, 59, 77, 0), "ffd870", 3, .7); s.flat(box(41, 62, 59, 77, .5), "ffe08a"); s.flat([box(49.3, 62, 50.7, 77, 0), box(41, 68.4, 59, 69.8, 0)], "2a3452"); s.put(smooth((42, 77), (45, 70), (49, 71), (50, 77)), "3a2a3a", fat=2, ink=0); s.flat([pts((44.4, 71.6), (45.4, 68.6), (46.8, 70.8)), pts((47, 70.8), (48.6, 68.8), (49, 71.8))], "3a2a3a")
    [s.put(p, "3f9a7a", fat=2, ink=1.1, low="1f6a5a") for p in (pts((29.5, 58.4), (38, 60), (38, 79), (28.5, 80.6)), pts((70.5, 58.4), (62, 60), (62, 79), (71.5, 80.6)))]; [s.flat(tape(pts((a, y), (b, y)), .8), "1a5046", .9) for a, b in ((30.4, 36.4), (63.6, 69.6)) for y in (63, 66.6, 70.2, 73.8)]
    # a balcony for a collar
    s.put(box(18, 82, 82, 86, 1), "4a5672", fat=2, ink=1.2); [s.put(tape(f"M {x} 85 C {x - 2} 89 {x + 2} 90 {x} 95", 1.5), "4a5672", fat=1, ink=.8, drop=False) for x in range(21, 82, 6)]; s.put(box(17, 94, 83, 97.6, 1), "4a5672", fat=2, ink=1.2); [s.put(oval(x, 81, 3.4, 2.8), c, fat=2, ink=.9) for x, c in ((24, "ff6a8a"), (30, "ffd24a"), (71, "ff6a8a"), (77, "ffffff"))]
    # head: a kind old man who counts everything
    s.put(smooth((38, 30), (39, 20), (50, 16), (61, 20), (62, 31), (59, 42), (50, 46), (41, 42)), SKIN, fat=9, low="9a5a3c"); [s.put(oval(x, 31, 3.2, 4.4), SKIN, fat=2, ink=1.2) for x in (36.6, 63.4)]
    [lids(s, eye(s, x, 28.4, 3.1, (.2, .1)), x, 28.4, 3.1, "b0704a", .28, .12, t) for x, t in ((44.6, 8), (55.4, -8))]; [s.put(limb((x - 4, y), (x, y - 1.8), (x + 4, y + d), w=(2, 3, 1.6)), "f4f0ea", fat=1.4, ink=.8, drop=False) for x, y, d in ((44, 23.6, 0), (56, 23.6, 0))]; s.put(smooth((47.6, 28), (52, 28), (54.4, 34.4), (50, 36.8), (45.6, 34.4)), "d08a62", fat=3, ink=.9, drop=False)
    s.put(smooth((50, 35.4), (56, 35), (64, 40), (67, 46), (58, 44), (50, 40.6), (42, 44), (33, 46), (36, 40), (44, 35)), "fdf8f0", fat=4, ink=1.2, low="d4ccd4"); folds(s, s.last, "a8a0b4", "M 52 38 C 57 38 61 41 64 44", "M 48 38 C 43 38 39 41 36 44", w=.9)
    # the roof, and the numbers on it
    s.put(pts((50, 1), (88, 24), (84, 28.4), (50, 10), (16, 28.4), (12, 24)), "e2733a", fat=4, low="a03c22", shine=.5); [s.flat(tape(pts((50 + k * x, 3.4 + .60 * x), (50 + k * x, 9.4 + .54 * x)), .9), "7a2a1a", .8) for x in (6, 12, 18, 24, 30) for k in (-1, 1)]; s.put(box(63, .6, 70, 14, .6), "c05a3a", fat=2, ink=1.2, drop=True); s.put(box(61.6, -1, 71.4, 3, .6), "e8ecf4", fat=1.4, ink=1)
    # the door
    s.put(pts((76, 52), (99, 50), (99, 105), (76, 100)), "2f9a7a", fat=4, low="14604e"); [s.put(p, "38b48e", fat=2, ink=.9, drop=False) for p in (pts((79.6, 56), (95.6, 54.6), (95.6, 73), (79.6, 72.4)), pts((79.6, 77), (95.6, 77.6), (95.6, 99), (79.6, 96)))]; s.put(oval(80.6, 75, 1.8), GOLD, fat=1.6, ink=.9); s.put(oval(87.4, 65, 5.4, 5.4), "fffaf0", fat=2, ink=.9, drop=False); s.flat([pts((85.6, 63.4), (87.6, 61.4), (88.8, 61.4), (88.8, 68), (90, 68), (90, 69.2), (85.6, 69.2), (85.6, 68), (87, 68), (87, 64), (85.8, 64.6))], "1c2a4a")
    # the near arm: a spanner as long as a leg
    s.put(limb((12, 112), (13, 84), (13, 56), w=(4.6, 4.2, 4.2)), STEEL, fat=2.4, low="8896b4"); s.put(smooth((6, 56), (4, 47), (8, 41), (10.4, 43), (9.6, 49), (13.4, 51.6), (17, 49), (16.6, 43), (19, 41), (22.4, 47), (20, 56), (13, 59)), STEEL, fat=3, low="8896b4", shine=.8)
    s.put(limb((26, 50), (13, 60), (14, 74), w=(13, 12, 9)), IR, fat=5, low=LO); [s.put(oval(x, y, 1), "e4ecf4", fat=1, ink=.4, drop=False) for x, y in ((21, 51), (13.4, 60), (12, 67))]; fist(s, 14, 78, 6, SKIN, 6, 1)
@hero("zoraida", "ff8a3a", "0e3a5e", "speed", (50, 54))
def _(s):
    SKIN, LO, VEST = "b8713f", "7e4526", "ff7a1c"
    # hair first: a plait that is always behind her
    s.put(limb((56, 24), (74, 22), (84, 32), (96, 28), w=(9, 8, 3)), "2a1a2a", fat=4, shine=.7); [s.flat(tape(d, .4, 1, .4), "6a4a6a", .8) for d in ("M 64 19 L 68 26", "M 72 20 L 74 27", "M 79 24 L 78 32", "M 86 28 L 85 34")]; s.put(oval(92, 29.4, 2.4, 3), "ffd24a", fat=1.6, ink=1)
    # back leg, front leg: she has already left
    s.put(limb((56, 82), (72, 94), (84, 108), w=(15, 12, 9)), "2f5a9a", fat=6, low="1a3466"); s.put(smooth((80, 106), (88, 102), (94, 110), (97, 114), (90, 118), (82, 113)), "3a2a3a", fat=4, shine=.7); s.put(limb((44, 82), (28, 90), (27, 108), w=(16, 13, 9)), "3a6cb4", fat=6, low="1e3c74"); s.put(box(20.6, 101, 33.4, 106, 2, 4), SKIN, fat=3, ink=1.3); s.put(smooth((20, 106), (33, 105), (34, 114), (28, 118), (14, 118), (13, 113)), "3a2a3a", fat=4, shine=.7); s.flat(tape("M 13 116 L 33 116", 1.6), "ff7a1c")
    # the motor, longer than she is tall
    s.put(limb((90, 66), (50, 77), (12, 90), w=(4.4, 4, 3.4)), STEEL, fat=2.2, low="7886a4", shine=.9)
    for a in (20, 140, 260): s.put(turn(smooth((0, 0), (4, -3), (14, -5), (16, 0), (10, 4), (3, 3)), a, (0, 0), 1, (11, 90)), "ffc23a", fat=3, ink=1.2, low="d07a1a")
    s.put(oval(11, 90, 4), "e8543a", fat=3, ink=1.3, shine=.8); [s.swoosh(d, 2.6, "ffffff", .8, .6) for d in ("M 1 76 C 6 72 14 71 20 74", "M 2 104 C 8 108 15 108 21 104")]
    s.put(box(74, 50, 97, 72, 4, -15), "e23a2a", fat=6, low="8a1420", shine=.6); [s.flat(turn(box(77, y, 88, y + 1.8, .5), -15, (85.5, 61)), "3a0c14", .9) for y in (54.6, 58.4, 62.2, 66)]; s.put(turn(box(76, 45, 92, 51.4, 2), -15, (85.5, 61)), "39405a", fat=3, ink=1.3); s.put(turn(oval(92.4, 60, 4.6), -15, (85.5, 61)), "39405a", fat=2, ink=1.2, drop=False); s.put(turn(oval(92.4, 60, 2), -15, (85.5, 61)), GOLD, fat=1.4, ink=.8, drop=False); [s.put(oval(x, y, r), "d8dce8", fat=r, ink=1) for x, y, r in ((90, 42, 4), (96, 36, 2.8), (84, 39, 2.2))]
    # body bent into the wind, life jacket open
    s.put(smooth((36, 46), (52, 42), (64, 50), (63, 66), (62, 82), (50, 88), (38, 85), (36, 68)), "fff4e4", fat=12, low="d8c4c8"); s.put(smooth((33, 46), (43, 43), (47, 50), (46, 66), (43, 80), (34, 80), (32, 64)), VEST, fat=5, low="c8421a"); s.put(smooth((54, 43), (64, 47), (67, 60), (65, 80), (54, 82), (54, 66), (52, 50)), VEST, fat=5, low="c8421a"); [s.flat(tape(d, 2.6), "ffe9a0", .95) for d in ("M 33 60 L 46 61", "M 54.4 62 L 66 60", "M 33.6 72 L 44.6 73", "M 54.6 74 L 65.6 72")]; s.put(box(45, 63, 55, 67.4, 1), "39405a", fat=1.6, ink=1)
    # head down, eyes on the next bend
    s.put(limb((48, 46), (46, 40), w=(9, 9, 9)), LO, fat=4); s.put(smooth((26, 24), (32, 13), (46, 10), (58, 17), (59, 30), (52, 40), (40, 44), (30, 38)), SKIN, fat=11, low="9a5a32"); s.put(oval(56.4, 30, 3.4, 4.4), SKIN, fat=2, ink=1.2); s.put(oval(57, 36.6, 1.6), "ffd24a", fat=1.2, ink=.8)
    for x, r in ((34.4, 3.5), (46.6, 3.8)): lids(s, eye(s, x, 28.6, r, (-.6, .1), iris="3a2214"), x, 28.6, r, SKIN, .22, .10, 12 if x < 40 else -10)
    [s.put(tape(d, 1.4, 2.4, .8), "2a1a2a", fat=1, ink=.5, drop=False) for d in ("M 30 22.6 L 38 24.6", "M 51.6 21 L 43 24.4")]; s.put(smooth((37.4, 29), (40.4, 29.6), (41, 34), (37.6, 35), (35.6, 33.6)), "c88050", fat=2, ink=.8, drop=False); grin(s, smooth((32, 36.6), (40, 38), (48.6, 35.4), (45, 41), (38, 42)), smooth((32.6, 36.8), (40, 38), (48, 35.8), (45.6, 38.6), (38, 40)))
    s.flat(oval(49, 34.4, 3, 1.8), "ff6a4a", .30); s.put(smooth((25, 21), (28, 11), (40, 4), (55, 6), (63, 16), (61, 24), (56, 18), (42, 14), (31, 17)), "2a1a2a", fat=6, shine=.6); s.put(smooth((26, 19), (30, 9), (42, 3), (55, 5), (62, 14), (60, 19), (44, 12.6), (33, 15)), "1fa8a0", fat=6, low="0c6a74"); s.put(smooth((58, 14), (68, 16), (73, 22), (64, 22)), "1fa8a0", fat=3, low="0c6a74")
    s.put(limb((30, 17.6), (43, 13), (57, 18), w=(3, 3, 3)), "39405a", fat=1.4, ink=1); [s.put(oval(x, y, 5.6, 4.4, d), "ffd070", fat=3, ink=1.4, shine=1) for x, y, d in ((36, 13.6, -14), (48.6, 12.6, 10))]
    # arms: one steers, one pulls the cord
    s.put(limb((60, 50), (72, 60), (66, 72), w=(11, 10, 7)), SKIN, fat=5, low=LO); fist(s, 65, 74, 5.6, SKIN, 160, -1); s.put(limb((36, 50), (24, 60), (32, 78), w=(12, 10, 7)), SKIN, fat=5, low=LO); fist(s, 33.6, 82, 5.8, SKIN, 14, 1); s.put(limb((26, 58), (28.4, 65), w=(10.4, 10, 10)), "ffd24a", fat=2, ink=1)
@hero("pelejo", "a8d86a", "174a3c", "plain", (50, 52))
def _(s):
    FUR, LO, PALEF = "a88662", "6a4e42", "f0dcb8"
    [s.put(smooth(*q), c, fat=5, ink=1.0, low="1c6a44") for q, c in [([(-4, 20), (10, 8), (26, 6), (18, 18), (4, 28)], "3a9a54"), ([(104, 24), (92, 6), (76, 2), (82, 16), (96, 30)], "3a9a54"), ([(-4, 60), (8, 48), (18, 50), (10, 62)], "2f8a50")]]; s.put(tape("M -4 8 C 30 14 70 2 104 12", 7), "8a5a34", fat=3.4, low="5a3420")
    # box on the back: urgent since Tuesday
    s.put(box(22, 34, 80, 80, 4, 3), "f0442e", fat=5, low="a01c24", shine=.5); s.put(oval(74, 42, 8), "fffaf0", fat=2, ink=1.2, drop=False); s.flat([tape("M 74 42 L 74 36.4", 1.3), tape("M 74 42 L 77.6 43.6", 1.3)], "2a2030"); s.put(box(72, 32.6, 76, 35, .8), GOLD, fat=1, ink=.8)
    # one arm holds on to the branch, just in case
    s.put(limb((70, 58), (88, 44), (90, 20), (84, 9), w=(14, 12, 9)), FUR, fat=6, low=LO); [s.put(limb((82 + 3.4 * i, 9), (80 + 3.6 * i, 3), (76 + 3.8 * i, 5), w=(3, 2.6, 1)), "fff0d0", fat=1.4, ink=1) for i in range(3)]
    # legs: he is walking. No, really
    for x, k in ((40, -1), (60, 1)): s.put(limb((x, 92), (x + 5 * k, 104), (x + 4 * k, 112), w=(16, 14, 12)), FUR, fat=7, low=LO); s.put(smooth((x - 8 + 5 * k, 108), (x + 7 + 5 * k, 108), (x + 8 + 6 * k, 116), (x - 8 + 4 * k, 116)), LO, fat=4); [s.put(limb((x - 5 + 5 * i + 5 * k, 114), (x - 7 + 6 * i + 6 * k, 118), (x - 9 + 6 * i + 6 * k, 118.6), w=(3, 2.4, 1)), "fff0d0", fat=1.4, ink=.9) for i in range(3)]
    body = s.put(smooth((30, 52), (50, 46), (70, 52), (77, 70), (74, 90), (60, 101), (40, 101), (26, 90), (23, 70)), FUR, fat=18, low=LO, shine=.2); s.flat(smooth((38, 60), (50, 57), (62, 60), (66, 76), (60, 93), (50, 96), (40, 93), (34, 76)), PALEF, .9, body)
    g = np.random.default_rng(2); [s.flat(tape(pts((x, y), (x + dx, y + 3.6)), .3, 1.0, .2), c, .55, body) for x, y, dx, c in zip(g.uniform(24, 76, 90), g.uniform(50, 98, 90), g.uniform(-1.4, 1.4, 90), np.random.default_rng(3).choice(["5a4038", "d0b088"], 90))]; [s.flat(smooth(*[(x + r * np.cos(a) * (1 + .2 * np.sin(3 * a)), y + r * .7 * np.sin(a)) for a in np.linspace(0, 5.6, 9)]), "6cc04a", .85, body) for x, y, r in ((29, 60, 4.4), (72, 78, 4), (27, 84, 3.4))]
    [s.put(tape(d, 5), "ffd24a", fat=2, ink=1.1) for d in ("M 34 52 C 36 64 34 78 28 90", "M 66 52 C 64 64 66 78 72 90")]; s.put(box(33, 68, 40, 73, 1), "39405a", fat=1.4, ink=.8); s.put(box(60, 68, 67, 73, 1), "39405a", fat=1.4, ink=.8)
    # head and the most relaxed face in the city
    s.put(smooth((26, 34), (31, 18), (50, 12), (69, 18), (74, 34), (66, 48), (50, 53), (34, 48)), FUR, fat=14, low=LO, shine=.2); f = s.put(smooth((32, 34), (38, 26), (50, 28), (62, 26), (68, 34), (63, 45), (50, 49.6), (37, 45)), PALEF, fat=8, ink=.8, drop=False, shine=.2, low="d8b890")
    [s.flat(smooth((50 + k * 5, 33), (50 + k * 11, 30), (50 + k * 18, 36), (50 + k * 18, 41), (50 + k * 12, 39)), "6a4438", .95, f) for k in (-1, 1)]; [lids(s, eye(s, x, 34.4, 3.6, (.35, .3), iris="3a2214"), x, 34.4, 3.6, "8a5e4a", .52, 0, t) for x, t in ((40.4, 6), (59.6, -6))]
    s.put(smooth((45, 36), (50, 34.6), (55, 36), (54, 40), (50, 41.6), (46, 40)), "3a2430", fat=2.6, ink=.6, drop=False, shine=.9); s.flat(tape("M 38 42 C 43 46.6 57 46.6 62 42", .8, 1.4, .8), "4a2428"); [s.flat(tape(d, .8, 1, .6), "4a2428") for d in ("M 37 40.8 L 39 43", "M 63 40.8 L 61 43")]
    # helmet
    s.put(smooth((25, 27), (30, 12), (50, 5), (70, 12), (75, 27), (62, 23), (50, 22), (38, 23)), "ffd62e", fat=9, low="e08a14", shine=.8); s.put(smooth((46, 5.4), (54, 5.4), (54.6, 22), (45.4, 22)), RED, fat=3, ink=.8, drop=False); [s.put(limb((50 + k * 24, 28), (50 + k * 23, 42), (50 + k * 12, 52), w=(2, 2, 2)), "39405a", fat=1, ink=.8, drop=False) for k in (-1, 1)]; s.put(box(45, 50.4, 55, 54.4, 1.4), "39405a", fat=1.6, ink=.9)
    # and the parcel
    s.put(limb((30, 60), (12, 72), (12, 92), w=(15, 13, 10)), FUR, fat=6, low=LO); s.put(box(-2, 90, 30, 110, 1.6, -5), "e0a860", fat=4, low="a8703a"); s.flat(turn(box(11, 90, 16.4, 110, 0), -5, (14, 100)), "fff0c8", .9); s.flat(turn(box(-2, 97.4, 30, 101, 0), -5, (14, 100)), "f03a2a", .85); [s.put(limb((7 + 4.4 * i, 88), (6 + 4.6 * i, 94), (7 + 4.6 * i, 99), w=(3.4, 2.8, 1)), "fff0d0", fat=1.4, ink=1) for i in range(3)]
@hero("shapi", "7ae05a", "0c2e3a", "swirl", (50, 50))
def _(s):
    BARK, LO, MOSS = "8a5a3a", "4a2c2a", "58b848"
    # one foot is a foot. The other is not, and points backwards
    s.put(limb((42, 86), (34, 98), (38, 110), w=(9, 7, 6)), BARK, fat=4, low=LO); s.put(smooth((34, 107), (42, 107), (44, 113), (40, 118), (22, 118), (22, 113), (30, 112)), BARK, fat=4); [s.flat(oval(23 + 3.2 * i, 116.6, 1.3), "ffe0b0") for i in range(4)]
    s.put(limb((60, 86), (68, 96), (62, 108), w=(10, 7, 5)), "b07a4a", fat=4, low=LO); s.put([smooth((58, 105), (66, 105), (72, 112), (74, 118), (65, 118), (62, 112)), smooth((57, 107), (63, 108), (65, 118), (56, 118))], "2a1c24", fat=3, shine=.9); g = np.random.default_rng(1); [s.flat(tape(pts((x, y), (x + 1.4, y + 3.4)), .3, .9, .2), "6a3c26", .9) for x, y in zip(g.uniform(59, 69, 16), g.uniform(90, 104, 16))]
    # footprints that lead the wrong way
    [s.flat([oval(x, y, 3.4, 1.4), oval(x + 4.4, y - .8, 1.2, .8)], "e8ffc0", .55) for x, y in ((8, 118), (88, 119), (94, 113))]
    # arm behind his back with the lamp somebody lost
    s.put(limb((64, 58), (84, 60), (88, 74), w=(9, 7, 5.6)), BARK, fat=3.4, low=LO); s.put(tape("M 86 80 C 80 84 82 88 86 88 C 92 88 94 84 88 80", 1.4), STEEL, fat=1, ink=1); s.glow(oval(87, 98, 9), "ffe070", 7, .9); s.put(box(80, 88, 94, 92, 1.4), "39405a", fat=2, ink=1.2); s.put(box(81.4, 91, 92.6, 105, 2), "ffe890", fat=5, ink=1.2, shine=.9); s.put(smooth((87, 94), (89.6, 99), (87, 103), (84.6, 99)), "ff8a2a", fat=2, ink=0); s.put(box(79.6, 104, 94.4, 108, 1.4), "39405a", fat=2, ink=1.2); fist(s, 88, 77, 4.2, BARK, 80, 1)
    # body: root, bark, leaves
    b = s.put(smooth((38, 54), (50, 50), (62, 54), (68, 70), (64, 86), (56, 92), (44, 92), (35, 86), (32, 70)), BARK, fat=11, low=LO); folds(s, b, "4a2c2a", "M 42 56 C 38 68 40 78 42 90", "M 50 54 C 52 66 48 78 50 90", "M 58 56 C 62 68 60 78 58 88", w=1.2, a=.7); s.flat(smooth((48, 66), (52, 65), (54, 69), (51, 73), (47, 71)), "3a2024", .9, b)
    for d, x, y, l in ((78, 38, 80, 18), (100, 50, 82, 20), (118, 62, 80, 18), (62, 32, 78, 14), (132, 68, 78, 14), (88, 44, 82, 18), (110, 57, 82, 18)): leaf(s, x, y, l, d, MOSS)
    # arms like roots, one finger at his lips
    s.put(limb((36, 58), (18, 72), (26, 52), (36, 46), w=(9, 7, 4.6)), BARK, fat=3.4, low=LO)
    # head: all grin
    s.put([smooth((20, 34), (6, 26), (2, 14), (16, 20), (26, 28)), smooth((80, 34), (94, 26), (98, 14), (84, 20), (74, 28))], "a86c44", fat=4, low=LO); s.flat([smooth((18, 30), (9, 24), (6, 18), (16, 23)), smooth((82, 30), (91, 24), (94, 18), (84, 23))], "e0986a", .8)
    h = s.put(smooth((20, 30), (30, 14), (50, 9), (70, 14), (80, 30), (72, 47), (50, 55), (28, 47)), "9a6844", fat=14, low="5a3630"); folds(s, h, "4a2c2a", "M 26 36 C 24 30 26 24 30 19", "M 74 36 C 76 30 74 24 70 19", "M 46 12 C 45 16 46 18 45 21", "M 55 12 C 56 16 54 18 55 21", w=1.2, a=.7)
    for x, r, t in ((37, 6.6, 12), (63, 7.6, -10)): s.glow(oval(x, 28, r), "ffe44a", 3, .5); lids(s, eye(s, x, 28, r, (.0, .15), iris="ff9a1c", white="fff6a0"), x, 28, r, "9a6844", .20, .0, t)
    s.put(smooth((47, 31), (53, 31), (56, 38), (50, 40), (44, 38)), "b87a50", fat=3, ink=.9, drop=False); grin(s, smooth((27, 39), (38, 43), (50, 44), (62, 43), (73, 38.6), (66, 48), (50, 52), (34, 48)), None); [s.flat(p, "fff0c0") for p in [pts((31 + 6.4 * i, 41.4 + 2.1 * np.sin(np.pi * (i + .5) / 6.2)), (36.6 + 6.4 * i, 41.4 + 2.1 * np.sin(np.pi * (i + 1.2) / 6.2)), (34 + 6.4 * i, 46.4 + 1.6 * np.sin(np.pi * i / 5))) for i in range(6)]]
    for d, l, x, y in ((-160, 20, 34, 16), (-20, 20, 66, 16), (-135, 22, 40, 12), (-45, 22, 60, 12), (-112, 22, 46, 11), (-68, 22, 54, 11), (-90, 20, 50, 13)): leaf(s, x, y, l, d, "6cd04a" if l > 20 else MOSS)
    s.put(oval(44, 12, 3), "f0442e", fat=2.4, ink=1, shine=.9); s.put(oval(57, 13, 2.4), "f0442e", fat=2, ink=1, shine=.9); s.put(limb((30, 50), (38, 48), (43, 40), w=(5, 4, 3)), BARK, fat=1.8, ink=1.2); [s.put(limb((31, 52 + 2 * i), (36, 53 + 2.2 * i), w=(3.4, 3, 3)), BARK, fat=1.6, ink=.9, drop=False) for i in range(3)]
@hero("aurelia", "8ad8ff", "24306e", "plain", (50, 46))
def _(s):
    SKIN, LO, COAT = "c98a5c", "9a5c3e", "ffd62e"
    g = np.random.default_rng(8); [s.flat(tape(pts((x, y), (x - 2, y + 7)), .3, .8, .3), "e0f4ff", .7) for x, y in zip(g.uniform(56, 100, 34), g.uniform(26, 100, 34))]
    # boots and thin knees
    for x, k in ((42, -1), (57, 1)): s.put(limb((x, 88), (x, 102), w=(7, 6.6, 6.6)), SKIN, fat=3, low=LO); s.put(smooth((x - 5.4, 99), (x + 5.4, 99), (x + 5.4 + k, 109), (x + 6 + 5 * k, 118), (x - 6 + 5 * k, 118), (x - 6 + k, 109)), "f0442e", fat=5, shine=.9, low="a81c28")
    s.put(smooth((20, 117), (34, 114), (66, 114), (80, 117), (64, 120), (34, 120)), "9ae0ff", ink=0, fat=2); [s.flat(tape(pts((x, 114), (x + d, 109)), .8, 1.2, .3), "e8faff") for x, d in ((26, -3), (32, 0), (68, 1), (74, 4))]
    # the cloud, on a lead
    s.put(limb((80, 60), (76, 46), (80, 32), w=(1.3, 1.3, 1.3)), RED, fat=.8, ink=.9); s.put([oval(70, 18, 9), oval(80, 12, 11), oval(91, 17, 9), oval(82, 21, 12, 8), oval(96, 22, 6), oval(65, 23, 6)], "f4f8ff", fat=8, low="8a9cd0", shine=.4); [lids(s, eye(s, x, 18, 2.2, (-.5, .5)), x, 18, 2.2, "c8d4f0", .30, 0, t) for x, t in ((76, 14), (85, -14))]; s.flat(tape("M 77.4 25 C 79.4 23 81.6 23 83.6 25", .8, 1.1, .8), "2a3468")
    # raincoat, open like a bell
    s.put(smooth((40, 50), (50, 47), (61, 50), (70, 70), (77, 92), (64, 97), (50, 98), (35, 97), (22, 92), (31, 70)), COAT, fat=14, low="e8941a", shine=.7); [s.flat(tape(d, .4, 1.4, .8), "b86a14", .6) for d in ("M 50 56 L 50 97", "M 38 74 C 36 82 33 88 31 94", "M 63 74 C 65 82 68 88 70 94")]; [s.put(oval(53.4, y, 1.8), "f0442e", fat=1.4, ink=.8, drop=False) for y in (64, 74, 84)]; s.put(smooth((38, 78), (46, 79), (45, 87), (36.6, 86)), "ffe26a", fat=2, ink=.9, drop=False)
    # barometer on a chain: it says rain. It always says rain
    s.flat(tape("M 41 52 C 43 60 46 64 47 66", 1), "8a5a14"); s.flat(tape("M 58 52 C 55 58 50 62 47.6 66", 1), "8a5a14"); s.put(oval(47, 70, 6), GOLD, fat=2.4, ink=1.2, shine=.9); s.flat(oval(47, 70, 4.2), "fffaf0"); s.flat(pts((43.4, 70), (47, 65.8), (47, 70)), "8ac8ff"); s.flat(tape("M 47 70 L 44.6 67.6", 1), "e0202a")
    # the arm that holds the lead
    s.put(limb((62, 54), (76, 66), (80, 60), w=(13, 11, 9)), COAT, fat=5, low="e8941a"); fist(s, 80.6, 57, 4.8, SKIN, -70, 1)
    # hair like a storm front
    hair = "3a2230"; s.put([oval(30, 34, 13), oval(26, 22, 11), oval(38, 11, 12), oval(54, 9, 12), oval(68, 18, 11), oval(70, 32, 11), oval(64, 43, 8), oval(33, 45, 8)], hair, fat=7, shine=.5, low="1c1024"); [s.flat(tape(d, .3, 1, .3), "8a5a70", .8) for d in ("M 20 22 C 20 16 26 13 30 15", "M 34 6 C 38 3 44 4 46 7", "M 56 4 C 62 4 65 8 65 12", "M 22 34 C 21 38 24 43 28 43", "M 74 26 C 77 30 76 36 73 38")]
    s.put(smooth((34, 32), (36, 20), (49, 15), (62, 20), (64, 32), (59, 45), (49, 50), (39, 45)), SKIN, fat=10, low="b06e48"); [lids(s, eye(s, x, 31, 3.8, (.55, -.5), iris="5a3418"), x, 31, 3.8, "b87450", .10, 0, 0) for x in (42.4, 56)]; [s.put(tape(d, 1, 1.8, .7), hair, fat=.8, ink=.4, drop=False) for d in ("M 37 24.4 C 40 21.6 44 21.8 46 23.6", "M 52.6 21.6 C 55 19 59 19.8 61 22.4")]
    s.put(smooth((48, 32), (51, 32), (52.6, 37), (49.4, 38.6), (46.6, 37)), "d89a6c", fat=2.4, ink=.8, drop=False); grin(s, smooth((43, 41.4), (49.4, 42.6), (56, 41), (53, 46), (46, 46.4)), smooth((43.4, 41.4), (49.4, 42.6), (55.6, 41.2), (53, 43.6), (46.4, 44))); s.flat([oval(39, 38.6, 3, 1.8), oval(60, 38.4, 3, 1.8)], "ff6a5a", .35); s.put([limb((34, 38), (33, 42), w=(1.4, 1.2, 1.2)), smooth((31, 42), (33.4, 40), (36, 42), (33.4, 46))], "8ae0ff", fat=1.4, ink=.8)
    # an umbrella held upside down, to collect the evidence
    s.put(limb((38, 54), (22, 62), (17, 50), w=(13, 11, 9)), COAT, fat=5, low="e8941a"); s.put(limb((18, 64), (15, 30), (13, 6), w=(1.8, 1.8, 1.8)), WOOD, fat=1, ink=1.1); s.put(tape("M 18.4 63 C 19.4 70 13 71 13 66", 2), WOOD, fat=1.2, ink=1.1); fist(s, 17, 46, 4.8, SKIN, -80, -1)
    u = s.put(smooth((-6, 6), (0, 17), (12, 25), (26, 20), (34, 9), (29, 10), (24, 7), (19, 9.4), (12, 6), (6, 8.6), (0, 5)), "8a4ae0", fat=6, low="4a1a9a", shine=.5); folds(s, u, "3a1078", "M 0 6 C 4 14 8 20 12 24", "M 12 7 C 12 14 12 20 12 24", "M 24 8 C 22 16 17 21 13 24", w=1.1, a=.8); s.put(smooth((-4, 6), (0, 2.6), (12, 1), (26, 3), (33, 8), (24, 8.6), (12, 7), (2, 8.4)), "7ad4ff", fat=2, ink=1, shine=.8); s.put(smooth((8, 3), (12, -1), (19, 1), (22, -1.6), (21.6, 5.6), (16, 6), (10, 5.6)), "ff9a3a", fat=2, ink=1)
@hero("lorita", "ffd84a", "7a1430", "rays", (44, 34))
def _(s):
    R, LO = "f0342e", "a01428"
    # a fruit crate to stand on: she is not tall
    s.put(box(16, 96, 84, 119, 2), "c88a4a", fat=4, low="8a5428"); [s.flat(box(17, y, 83, y + 1.6, 0), "5a3018", .9) for y in (103, 111)]; [s.flat(oval(x, y, 1), "4a2810") for x in (20, 80) for y in (99.4, 107, 115.4)]; s.put(star(50, 107.4, 7, 3.2, 5), "ffd84a", fat=2, ink=1)
    # tail, straight down behind the crate
    for d, c in (((62, 88), "2f6ae0"), ((68, 86), "ffc82e"), ((56, 88), R)): s.put(limb((56, 80), ((56 + d[0]) / 2 + 10, 96), (d[0] + 22, 118), w=(8, 8, 3)), c, fat=3, ink=1.3)
    # far wing: on the hip
    s.put(smooth((64, 48), (80, 52), (88, 64), (78, 74), (66, 76), (70, 66)), R, fat=6, low=LO); s.put([smooth((80, 58), (89, 62), (86, 72), (76, 76), (72, 74), (78, 68))], "ffc82e", fat=3, ink=1.1, drop=False); s.put(smooth((80, 66), (86, 68), (82, 78), (70, 81), (67, 77), (74, 74)), "2f6ae0", fat=3, ink=1.1, drop=False)
    # legs
    [(s.put(limb((x, 84), (x, 94), w=(5, 4, 4)), "4a4658", fat=2), s.put([limb((x, 94), (x + d, 97), w=(3.4, 3, 2)) for d in (-6, 0, 6)], "4a4658", fat=1.6, ink=1.2)) for x in (42, 56)]
    s.put(smooth((36, 44), (52, 38), (66, 46), (71, 64), (64, 82), (50, 90), (35, 84), (28, 66)), R, fat=17, low=LO); [s.flat(tape(f"M {x} {y} C {x + 1.5} {y + 2.4} {x + 4} {y + 2.4} {x + 5.5} {y}", .4, 1, .4), "ffa088", .7, s.last) for x, y in ((56, 52), (62, 58), (57, 60), (32, 62), (63, 66))]
    # an apron with money in it
    a = s.put(smooth((36, 58), (48, 60), (61, 57), (67, 72), (62, 88), (49, 92), (35, 88), (30, 72)), "3fc0a0", fat=5, low="1a7a74", ink=1.2, drop=False); [s.flat(oval(x, y, 1.8), "fff4c0", .85, a) for x, y in ((37, 64), (47, 66), (58, 63), (34, 74), (63, 73), (42, 88), (56, 87))]; s.put(smooth((38, 72), (48, 74), (59, 71), (58, 82), (48, 85), (39, 82)), "2aa088", fat=2, ink=.9, drop=False); [s.put(oval(x, y, 2.6), GOLD, fat=1.6, ink=.8, drop=False) for x, y in ((44, 72.6), (49, 71.6), (54, 72))]
    # head: beak first
    s.put(smooth((32, 26), (38, 12), (54, 6), (69, 13), (74, 28), (69, 44), (56, 50), (42, 48), (34, 40)), R, fat=14, low="c01c28"); s.put([limb((56, 9), (62, -1), (70, -3), w=(5, 4, 1.4)), limb((60, 10), (70, 4), (78, 5), w=(5, 4, 1.4)), limb((62, 14), (74, 12), (80, 16), w=(5, 4, 1.4))], R, fat=2, ink=1.3)
    c = s.put(smooth((36, 28), (42, 19), (54, 18), (61, 26), (59, 37), (50, 43), (40, 40)), "fff6ea", fat=7, low="ecc8c0", ink=1, drop=False); [s.flat(tape(d, .3, .9, .3), "e0606a", .9, c) for d in ("M 46 34 C 50 35 54 34 57 31", "M 45 37 C 49 38.6 53 38 56 35.6", "M 48 40 C 51 41 53 40 55 39")]; e = eye(s, 48.4, 27, 4.8, (-.55, -.1), iris="ffb81e"); lids(s, e, 48.4, 27, 4.8, "f4c8b8", .22, 0, -14); s.put(tape("M 40 20.4 C 44 15.6 50 15 55 17.6", 1, 2.4, .8), "7a1024", fat=1, ink=.4, drop=False)
    s.put(smooth((40, 38), (34, 42), (27, 47), (25, 53), (31, 56), (39, 53), (45, 46)), "2a2438", fat=5, shine=.7); s.put(smooth((34, 42), (28, 45), (27.6, 49), (34, 50), (40, 46)), "ff6a7a", fat=3, ink=1, drop=False); s.put(smooth((42, 20), (30, 16), (15, 20), (6, 32), (8, 46), (12, 50), (16, 42), (26, 38.6), (40, 40)), "fff0d4", fat=9, low="e0b888", shine=.6); s.flat(oval(33, 22, 1.6, 1), "6a4030")
    # what she says, word for word
    for x, y, r, d in ((9, 60, 5.4, 10), (22, 68, 4.4, -14), (8, 76, 3.8, 24)): s.put(star(x, y, r * 1.35, r * .62, 5, d), "ffe04a", fat=2.4, ink=1.3, shine=.8)
    # near wing: pointing at whoever has not paid
    s.put(smooth((40, 50), (30, 56), (12, 88), (18, 92), (34, 82), (46, 66)), R, fat=6, low=LO); s.put([limb((30, 72), (20, 84), (6, 92), w=(6, 5, 2.4)), limb((32, 76), (22, 89), (10, 98), w=(6, 5, 2.4))], "ffc82e", fat=2.6, ink=1.2); s.put([limb((34, 80), (27, 92), (16, 102), w=(6, 5, 2.4)), limb((38, 82), (32, 94), (24, 104), w=(6, 5, 2.4))], "2f6ae0", fat=2.6, ink=1.2); s.put(smooth((42, 50), (32, 56), (24, 72), (32, 80), (44, 70), (48, 58)), R, fat=6, low=LO, ink=1.1, drop=False)
@hero("casimiro", "6ab0ff", "141c54", "rings", (50, 40))
def _(s):
    SKIN, LO, NAVY = "b0764e", "7a4a34", "2f4a8c"
    # bare feet that know the way
    for x, k in ((38, -1), (60, 1)): s.put(limb((x, 92), (x + k, 108), w=(16, 14, 13)), "fff4e4", fat=6, low="c0b4cc"); s.put(smooth((x - 7 + k, 109), (x + 7 + k, 109), (x + 9 + 3 * k, 116), (x + 4 + 3 * k, 119), (x - 9 + 3 * k, 119), (x - 10 + 3 * k, 115)), SKIN, fat=4); [s.flat(tape(pts((x - 6 + 3.2 * i + 3 * k, 116), (x - 6 + 3.2 * i + 3 * k, 119)), .7), LO, .8) for i in range(5)]
    # the hammock, slung behind him like a sail
    h = s.put(smooth((74, 14), (92, 26), (101, 52), (98, 84), (84, 104), (74, 98), (84, 76), (82, 48), (72, 28)), "ffd24a", fat=8, low="e07a2a"); [s.flat(tape(d, w), c, .95, h) for d, w, c in (("M 74 20 C 92 36 96 66 80 100", 3, "f0442e"), ("M 78 18 C 98 38 100 68 86 101", 2.4, "2fa89a"), ("M 72 26 C 86 42 90 66 78 94", 2, "ffffff"))]; [s.put(tape(d, .9), "fff0d0", fat=.6, ink=.8) for d in ("M 74 14 L 66 40", "M 78 14 L 68 42", "M 84 104 L 70 92", "M 79 102 L 68 90")]
    # an anchor on a rope, dragged along
    s.put(limb((20, 78), (8, 90), (10, 102), w=(2.2, 2.2, 2.2)), "e8c890", fat=1.1, ink=1.1); s.put([limb((11, 100), (12, 114), w=(3, 3, 3)), tape("M 2 108 C 4 118 20 118 23 107", 3.6, 3.6, 3.6), pts((-1, 110), (2, 103), (6, 109)), pts((19, 108), (24, 102), (26, 110)), limb((6, 104), (17, 103), w=(2.4, 2.4, 2.4))], "5a6684", fat=2, shine=.8); s.put(oval(11, 99, 2.8), "5a6684", cut=oval(11, 99, 1.3), fat=1, ink=1.1)
    # a belly in a uniform jacket
    s.put(smooth((32, 50), (50, 45), (68, 50), (78, 70), (74, 90), (62, 99), (38, 99), (25, 90), (22, 70)), NAVY, fat=18, low="16224e"); s.put(smooth((42, 48), (58, 48), (60, 72), (56, 97), (44, 97), (40, 72)), "fff6ea", fat=9, low="d0c0c8", ink=1.1, drop=False); [s.flat(oval(50, y, .9), "8a7a90") for y in (56, 64)]; [s.put(oval(x, y, 1.6), GOLD, fat=1.2, ink=.8, drop=False) for x, y in ((37, 60), (63, 60), (36, 67), (64, 67))]
    # life belt: worn since 1998
    s.put(oval(50, 82, 33, 13), "fffaf0", fat=6, low="d0c4d0", cut=oval(50, 77, 23, 6)); s.put(smooth((25, 76), (30, 73), (50, 71), (70, 73), (75, 76), (66, 81), (50, 83), (34, 81)), NAVY, fat=9, ink=1, low="233a74", drop=False); m = s.put(np.vstack([oval(50, 84, 34, 13, 0, 0, 180), oval(50, 78, 30, 7, 0, 180, 0)]), "fffaf0", fat=6, low="d0c4d0"); [s.flat(turn(box(-6, -14, 6, 14, 0), d, (0, 0), 1, p), "f0442e", .97, m) for d, p in ((52, (22, 87)), (0, (50, 91)), (-52, (78, 87)))]
    # sleeping head, cap over it
    s.put(smooth((33, 34), (36, 22), (50, 17), (64, 22), (67, 34), (63, 47), (50, 53), (37, 47)), SKIN, fat=11, low="8e5638"); [s.put(oval(x, 35, 3.2, 4.4), SKIN, fat=2, ink=1.1) for x in (32, 68)]; s.put(smooth((34, 36), (39, 40), (50, 41), (61, 40), (66, 36), (66, 46), (59, 54), (50, 57), (41, 54), (34, 46)), "6a6a80", fat=7, low="3e3e58", ink=1.1); [s.flat(tape(d, .3, .8, .3), "a8a8bc", .8, s.last) for d in ("M 40 45 L 42 52", "M 46 47 L 47 55", "M 54 47 L 53 55", "M 60 45 L 58 52")]
    [s.flat(tape(d, .8, 1.5, .8), "2a1420") for d in ("M 38.6 33 C 41 35.6 45 35.6 47 33.4", "M 53 33.4 C 55 35.6 59 35.6 61.4 33")]; s.put(smooth((46.6, 33), (53.4, 33), (56, 39), (50, 42), (44, 39)), "c48660", fat=4, ink=.9, drop=False); s.put(oval(50, 47, 3.2, 3.6), "4a1420", fat=1.4, ink=.9, shine=0, drop=False); s.put(oval(57.4, 46, 5.2), "c8f0ff", fat=4, ink=1.1, shine=1)
    s.put(smooth((28, 30), (32, 24), (50, 19.6), (68, 24), (72, 30), (62, 31.6), (50, 30), (38, 31.6)), "1c2444", fat=3, shine=.9); s.put(smooth((30, 26), (26, 14), (36, 6), (50, 3.6), (64, 6), (74, 14), (70, 26), (50, 21)), "fffaf0", fat=8, low="ccc4dc"); s.put(smooth((30.4, 26.4), (30, 20.6), (50, 15.4), (70, 20.6), (69.6, 26.4), (50, 21.4)), NAVY, fat=2.4, ink=1); s.put(star(50, 14.6, 5, 2.4, 6), GOLD, fat=2, ink=1, shine=.8)
    # z
    for x, y, k in ((80, 12, 1.0), (89, 3, .7)): s.put(turn(pts((-5, -5), (5, -5), (5, -2.4), (-.6, 3), (5, 3), (5, 6), (-5.4, 6), (-5.4, 3.4), (.4, -2), (-5, -2)), -8, (0, 0), k, (x, y)), "ffffff", fat=1.6, ink=1.3)
    # arms hang; one holds a cup that has never spilled
    s.put(limb((72, 56), (86, 70), (82, 84), w=(14, 13, 10)), NAVY, fat=6, low="16224e"); [s.flat(turn(tape(pts((-5, y), (5, y)), 1.3), 16, (0, 0), 1, (82, 83)), GOLD) for y in (-3, -.6)]; s.put(smooth((77, 86), (85, 85), (88, 91), (84, 98), (78, 97), (75, 91)), SKIN, fat=4, ink=1.3); s.put(limb((28, 56), (12, 62), (20, 72), w=(14, 13, 10)), NAVY, fat=6, low="16224e"); [s.flat(turn(tape(pts((-5, y), (5, y)), 1.3), -40, (0, 0), 1, (18.6, 70)), GOLD) for y in (-2, .4)]; s.put(limb((28, 68), (32, 69), (31, 74), (27, 75), w=(2, 2, 2)), "f0f4ff", fat=1, ink=1); s.put(smooth((15, 64), (28, 64), (27, 76), (22, 78), (16, 76)), "f0f4ff", fat=5, low="a8b8dc", ink=1.3); s.flat(oval(21.5, 64.6, 5.4, 1.5), "5a2c14"); fist(s, 20, 76, 5.2, SKIN, -10, 1)
@hero("bea", "ffd23a", "8a1450", "rays", (50, 50))
def _(s):
    SKIN, LO, SUIT = "945c3c", "643c2c", "18b0a0"
    # the cape: her mother's best cloth, and it has opinions
    c = s.put(smooth((36, 48), (66, 48), (84, 66), (94, 100), (88, 112), (72, 106), (50, 110), (28, 106), (12, 112), (6, 100), (17, 66)), "f0562a", fat=9, low="a01c34")
    for x, y, r in ((16, 98, 6.6), (22, 80, 5.6), (84, 98, 6.6), (79, 80, 5.6), (33, 101, 5), (68, 100, 5)): s.flat(oval(x, y, r), "ffd84a", 1, c); s.flat(oval(x, y, r * .66), "2a3a9a", 1, c); s.flat(oval(x, y, r * .30), "ffffff", 1, c)
    # legs like bridge posts
    for x, k in ((38, -1), (62, 1)): s.put(limb((x, 84), (x + 3 * k, 98), (x + 2 * k, 106), w=(19, 15, 12)), SKIN, fat=8, low=LO); s.put(smooth((x - 7 + 2 * k, 96), (x + 7 + 2 * k, 96), (x + 7 + 3 * k, 108), (x + 9 + 4 * k, 118), (x - 9 + 4 * k, 118), (x - 7 + 3 * k, 108)), "f4f0ff", fat=5, low="b0a8d0", shine=.6); [s.flat(tape(pts((x - 3.4 + 3 * k, y), (x + 3.4 + 3 * k, y + 1.8)), 1), "f0342e") for y in (99.6, 103.4, 107.2)]
    b = s.put(smooth((34, 50), (50, 46), (66, 50), (70, 64), (74, 82), (66, 93), (50, 97), (34, 93), (26, 82), (30, 64)), SUIT, fat=17, low="0a5a66", shine=.7); s.flat(smooth((41, 46), (59, 46), (56, 57), (50, 60), (44, 57)), SKIN, 1, b); g = np.random.default_rng(5); [s.flat(star(x, y, r, r * .3, 4), "e8fff4", .9, b) for x, y, r in zip(g.uniform(30, 70, 20), g.uniform(60, 92, 20), g.uniform(1, 2.2, 20))]; s.flat(tape("M 41 47 C 42 57 47 60 50 60 C 53 60 58 57 59 47", 1.4), "ffd84a", 1, b)
    # the belt: undefeated since Sunday
    s.put(smooth((26, 78), (50, 82), (74, 78), (74.6, 85), (50, 90), (25.4, 85)), "5a2a1a", fat=3, ink=1.3); s.put(oval(50, 84.6, 10.6, 9), GOLD, fat=4, shine=1, low="d07a14"); s.put(oval(50, 84.6, 7.2, 6), "e8445a", fat=3, ink=.9, drop=False); s.put(star(50, 84.6, 5.4, 2.4, 5), "fff2b0", fat=2, ink=.7, drop=False); [s.put(oval(x, 82.4, 3.4, 3), GOLD, fat=2, ink=1, shine=1) for x in (34, 66)]
    # arm on the hip
    s.put(limb((66, 54), (86, 64), (76, 78), w=(16, 14, 9)), SKIN, fat=7, low=LO); s.put(box(72.4, 69, 84, 74, 2, 40), "ffd84a", fat=2.6, ink=1.2); fist(s, 73, 79, 5.6, SKIN, 165, -1)
    # head: chin up, one eyebrow higher
    s.put(limb((50, 50), (50, 42), w=(13, 12, 12)), LO, fat=5); s.put(smooth((36, 30), (39, 19), (50, 15), (61, 19), (64, 30), (61, 42), (50, 48), (39, 42)), SKIN, fat=11, low="744630"); [s.put(oval(x, 40, 2.6), GOLD, fat=2, ink=1, shine=1) for x in (35.6, 64.4)]
    for x, y, r, t in ((43.4, 30, 3.5, 6), (56.6, 30, 3.5, -8)): lids(s, eye(s, x, y, r, (.1, -.1), iris="3a2018"), x, y, r, "b0305a", .32, .08, t)
    [s.put(tape(d, 1.2, 2.1, .7), "1c1016", fat=.8, ink=.3, drop=False) for d in ("M 38.4 25 C 41 23.2 44.6 23.4 47 25", "M 53 22.6 C 55.6 19.4 59.4 19.4 62 22.4")]; s.put(smooth((47.6, 31), (52.4, 31), (54.4, 36), (50, 37.8), (45.6, 36)), "8a583c", fat=3, ink=.8, drop=False); grin(s, smooth((41.6, 39.4), (50, 41), (59.4, 38.4), (55.6, 44), (46, 44.4)), smooth((42, 39.6), (50, 41), (59, 38.6), (55, 41.8), (46, 42.4))); s.flat([oval(39.6, 36.4, 2.6, 1.6), oval(60.4, 36.4, 2.6, 1.6)], "f0545a", .35)
    # head cloth, tied to win
    s.put([smooth((56, 10), (62, -2), (74, 0), (72, 9), (62, 14)), smooth((58, 13), (72, 9), (80, 17), (72, 21), (60, 18))], "f0562a", fat=4, low="b0283a"); h = s.put(smooth((34, 27), (33, 14), (44, 3), (58, 3), (67, 13), (66, 27), (58, 19), (50, 17.4), (42, 19)), "f0562a", fat=9, low="b0283a"); [(s.flat(oval(x, y, r), "ffd84a", 1, h), s.flat(oval(x, y, r * .6), "2a3a9a", 1, h)) for x, y, r in ((42, 11, 3.6), (53, 8, 3.6), (62, 17, 3), (36, 21, 2.4))]; s.put(oval(60, 13, 4), "ffd84a", fat=3, ink=1.1)
    # and the arm everybody has paid to see
    s.put(limb((33, 55), (10, 58), (14, 36), w=(17, 18, 11)), SKIN, fat=8, low=LO); s.put(smooth((6, 58), (6, 46), (14, 44), (20, 50), (17, 58)), SKIN, fat=6, ink=0, low=LO); s.flat(tape("M 8 47 C 12 44.4 16 45 18.6 48", .5, 1.3, .5), "ffc8a0", .6); s.put(box(8, 33.6, 20.6, 39, 2, 8), "ffd84a", fat=2.6, ink=1.2); fist(s, 15.6, 28, 7.4, SKIN, -82, 1)
    [s.flat(star(x, y, r, r * .28, 4), "ffffff") for x, y, r in ((4, 34, 4), (28, 40, 3), (24, 16, 2.6))]
@hero("kapi", "b8d878", "123a34", "plain", (50, 50))
def _(s):
    COAT, FUR, LO, STR = "d8b078", "7a3a2a", "42201e", "f8f0e2"
    [leaf(s, x, y, l, d, c) for x, y, l, d, c in ((-2, 30, 30, 20, "2f8a4a"), (-4, 70, 34, -12, "3a9a54"), (102, 24, 32, 165, "2f8a4a"), (104, 78, 34, 190, "3a9a54"), (-4, 104, 28, -24, "2f8a4a"), (104, 50, 26, 172, "46a85a"))]
    # stripes: the only proof
    for x, k in ((40, -1), (60, 1)):
        m = s.put(limb((x, 86), (x + 2 * k, 100), (x + k, 112), w=(13, 9, 8)), FUR, fat=5, low=LO); [s.flat(tape(f"M {x - 9} {y} C {x - 3} {y - 2.6} {x + 4} {y - 2.4} {x + 9} {y + .6}", 2.4), STR, 1, m) for y in (92, 96.6, 101.2, 105.8)]; s.put(smooth((x - 5 + k, 109), (x + 5 + k, 109), (x + 7 + 2 * k, 118), (x - 7 + 2 * k, 118)), "2a1c28", fat=3, shine=.9); s.flat(tape(pts((x + 2 * k, 112), (x + 2 * k, 118)), .8), "0c0a14")
    # neck, long, and coat with the collar up
    s.put(limb((52, 62), (54, 46), (52, 34), w=(17, 14, 13)), FUR, fat=7, low=LO); s.put(smooth((36, 58), (50, 54), (66, 57), (74, 74), (78, 97), (64, 102), (50, 100), (36, 102), (22, 97), (27, 74)), COAT, fat=13, low="8a6238"); s.put(smooth((36, 58), (31, 47), (36, 42), (45, 54), (50, 64), (47, 71)), "e8c48c", fat=3, ink=1.2, low="a87a48"); s.put(smooth((66, 57), (71, 46), (66, 41), (58, 54), (52, 64), (55, 71)), "e8c48c", fat=3, ink=1.2, low="a87a48")
    s.flat(tape("M 51 68 L 51 100", 1), "6a4628", .8); s.put(smooth((25, 79), (50, 82), (75, 79), (75.6, 84), (50, 87.4), (24.4, 84)), "9a6a3a", fat=2.4, ink=1.1); s.put(box(46, 79.6, 56, 88, 1.4), GOLD, cut=box(48.4, 82, 53.6, 85.6, .6), fat=1.4, ink=1); [s.put(oval(x, y, 1.5), "6a3a20", fat=1.2, ink=.7, drop=False) for x in (44.6, 57.4) for y in (74, 94)]
    # head turned to see who has seen
    s.put([smooth((40, 22), (28, 20), (18, 8), (22, 2), (34, 6), (43, 14)), smooth((62, 20), (74, 18), (86, 8), (84, 1), (71, 3), (60, 11))], FUR, fat=5, low=LO); s.flat([smooth((38, 18), (29, 16), (22, 8), (26, 6), (36, 11)), smooth((64, 16), (73, 14), (81, 7), (78, 4), (68, 8))], "e8a890", .9)
    s.put([limb((46, 12), (44, 4), w=(4.4, 4, 4)), limb((57, 11), (59, 3), w=(4.4, 4, 4))], FUR, fat=2, ink=1.3); [s.put(oval(x, y, 2.6), "f0d8b0", fat=2, ink=1, drop=False) for x, y in ((43.8, 3), (59.2, 2))]
    s.put(smooth((36, 20), (42, 10), (54, 8), (65, 14), (67, 28), (58, 40), (50, 44), (40, 40)), FUR, fat=11, low="5a2a24"); s.put(smooth((38, 26), (24, 32), (14, 39), (13, 47), (20, 52), (32, 50), (46, 43), (48, 32)), "f2dcc4", fat=8, low="c89a84"); s.put(smooth((13, 40), (18, 36.4), (25, 38), (26, 45), (19, 49), (13, 46)), "5a3438", fat=4, ink=.9, drop=False, shine=.6); s.flat(oval(17.4, 41.6, 1.5, 1), "1c0c14"); s.flat(tape("M 17 50.4 C 26 50.6 34 48 40 43.6", .8, 1.3, .6), "3a1c22")
    # tongue: blue, long, true
    s.put(limb((24, 51), (22, 62), (10, 66), (5, 58), (12, 54), w=(6, 5.6, 2)), "5a6ae0", fat=2.6, ink=1.3, shine=.9, low="2f38a0"); s.flat(tape("M 24 54 C 22 62 13 66 8 62", .4, 1, .4), "2a3090", .8)
    # sunglasses: nobody will know
    s.put(smooth((36, 21), (48, 19), (50, 26), (46, 31), (39, 31), (35, 27)), "1c2036", fat=4, shine=1); s.put(smooth((54, 18.6), (65, 17), (66, 24), (62, 29), (55, 29), (53, 24)), "1c2036", fat=4, shine=1); s.flat(tape("M 49 22 L 54 21", 1.8), "1c2036"); [s.flat(tape(pts((x, y), (x + 4, y + 5)), 1.2), "a8c8ff", .8) for x, y in ((39.6, 21.6), (57.4, 19.6))]
    # today's paper, with two holes in it
    s.put(limb((70, 64), (84, 74), (74, 82), w=(14, 12, 10)), COAT, fat=5, low="8a6238"); s.put(turn(box(50, 66, 88, 96, 1), 8, (70, 80)), "fffaf0", fat=3, low="d8d0d0"); T = lambda p: turn(p, 8, (70, 80)); s.flat(T(box(53, 69, 85, 73.6, 0)), "2a2438"); [s.flat(T(box(53, y, 66, y + 1.2, 0)), "8a8498") for y in (86, 88.8, 91.6)]; [s.flat(T(box(71, y, 85, y + 1.2, 0)), "8a8498") for y in (86, 88.8, 91.6)]; s.put([T(oval(62, 79.6, 4)), T(oval(76, 79.6, 4))], "123a34", fat=3, ink=.9, shine=0, drop=False); s.put(smooth((72, 80), (80, 76), (84, 82), (80, 88), (73, 87)), "2a1c28", fat=3, shine=.8, ink=1.2)
    s.put(limb((32, 62), (20, 76), (30, 88), w=(14, 12, 10)), COAT, fat=5, low="8a6238"); s.put(smooth((27, 84), (34, 82), (39, 89), (36, 96), (28, 94)), "2a1c28", fat=3, shine=.8, ink=1.2)
@hero("signal", "ffa83a", "1a2a6a", "rings", (50, 40), (.90, 5, 9.5))
def _(s):
    TIN, LO, OR = "c4d0e2", "6a789c", "ff8a1e"
    # one foot on a round island in the middle of everything
    s.put(oval(50, 114, 34, 7), "e8ecf4", fat=4, low="8a94b0"); [s.flat(turn(box(-4.4, -4, 4.4, 4, 0), 0, (0, 0), 1, (50 + 31 * np.cos(a), 115.4 + 4.6 * np.sin(a))), "f0342e", .95, s.last) for a in np.radians(np.arange(10, 180, 32))]; s.put(oval(50, 111, 25, 4.4), "f8faff", ink=.8, fat=2, drop=False)
    for x in (41, 59): s.put(box(x - 6, 82, x + 6, 106, 3), TIN, fat=5, low=LO, shine=.8); s.put(box(x - 7.4, 92, x + 7.4, 97, 2), OR, fat=2.4, ink=1.1); s.put(smooth((x - 8, 104), (x + 8, 104), (x + 9, 112), (x - 9, 112)), "39405a", fat=4)
    # far arm: STOP
    s.put(box(72, 46, 90, 56, 4), TIN, fat=4, low=LO); s.put(oval(88, 50, 6), OR, fat=4, ink=1.3); s.put(box(83, 22, 93, 46, 4), TIN, fat=4, low=LO); s.put(box(82, 34, 94, 38.6, 1.4), OR, fat=2, ink=1.1); open_hand(s, 88, 15, 7.6, "fdfcff", -90, 1, 1.0, 1.4); s.put(oval(88.6, 15.6, 3.4), "f0342e", fat=2.4, ink=.8, drop=False)
    # chest with the lights in it
    s.put(smooth((24, 44), (50, 40), (76, 44), (74, 70), (68, 86), (50, 89), (32, 86), (26, 70)), TIN, fat=9, low=LO, shine=.9); [s.put(oval(x, y, 1.3), "f4f8ff", fat=1, ink=.5, drop=False) for x, y in ((29, 48), (71, 48), (31, 80), (69, 80), (28, 64), (72, 64))]
    s.put(box(39, 45, 61, 84, 6), "232a44", fat=4, ink=1.2, drop=False)
    for y, c, on in ((52, "ff3a2e", 1), (64.4, "ffc22a", 0), (76.8, "3df070", 0)):
        if on: s.glow(oval(50, y, 6), c, 6, .8)
        s.put(oval(50, y, 5.2), c if on else {"ffc22a": "8a6a20", "3df070": "1f7a40"}[c], fat=4, ink=1, shine=.9, drop=False); s.put(smooth((43.6, y - 1.6), (46, y - 6.6), (54, y - 6.6), (56.4, y - 1.6), (50, y - 4.6)), "3a4468", fat=1.4, ink=.7, drop=False)
    # head: a camera that means well
    s.put(box(45, 33, 55, 43, 2), "39405a", fat=3); s.put(box(28, 10, 72, 36, 8), TIN, fat=8, low=LO, shine=.9); s.put(box(33, 14.6, 67, 30, 5), "1a2140", fat=4, ink=1, shine=.3, drop=False)
    for x in (42, 58): s.glow(oval(x, 22, 4), "7af0ff", 3, .8); s.flat(oval(x, 22, 4.6, 5), "8af4ff"); s.flat(oval(x - .6, 22.4, 2.2, 2.6), "0c1a40"); s.flat(oval(x - 1.6, 20.4, 1.1), "ffffff")
    s.flat(tape("M 45.6 27.4 C 48 29 52 29 54.4 27.4", .7, 1.1, .7), "8af4ff"); [s.put(box(x - 3, 17, x + 3, 29, 2), OR, fat=2.4, ink=1.2) for x in (26.6, 73.4)]; s.flat(tape("M 36 33.4 L 64 33.4", 1.2), "5a6690", .8)
    # cap, and the sun on top of it
    s.put(smooth((30, 11), (34, 3), (50, 0), (66, 3), (70, 11), (50, 8)), "f8faff", fat=4, low="b8c0dc"); s.put(smooth((28, 11), (50, 7.4), (72, 11), (72, 14), (50, 11.4), (28, 14)), "39405a", fat=2, ink=1.1); T = lambda p: turn(p, -10, (50, -4)); s.put(T(box(34, -7, 66, -2, 1)), "2a4ad0", fat=2, shine=1); [s.flat(T(tape(pts((x, -6.6), (x, -2.4)), .6)), "a8c0ff") for x in (40, 45.4, 50.6, 56, 61)]
    # near arm: YOU may go
    s.put(box(10, 48, 30, 58, 4), TIN, fat=4, low=LO); s.put(oval(12, 54, 6.4), OR, fat=4, ink=1.3); s.put(turn(box(-5, 0, 5, 24, 4), 14, (0, 0), 1, (12, 56)), TIN, fat=4, low=LO); s.put(turn(box(-6, 12, 6, 16.6, 1.4), 14, (0, 0), 1, (12, 56)), OR, fat=2, ink=1.1); s.put([smooth((0, 80), (9, 78), (14, 84), (11, 91), (2, 91), (-2, 86)), limb((11, 82), (18, 84), (25, 81), w=(4.4, 4, 3.4))], "fdfcff", fat=3, ink=1.4, low="c8cce0"); [s.flat(tape(pts((3 + 2.6 * i, 86), (4 + 2.6 * i, 90.4)), .7), "8a90b0") for i in range(3)]; [s.swoosh(d, 2.2, "ffffff", .9, .5) for d in ("M 22 90 C 27 90 31 87 32 82", "M 24 96 C 32 95 37 91 38 86")]
@hero("dieudonne", "b8a0ff", "3a1450", "rays", (46, 40), (.88, 6, 12))
def _(s):
    SKIN, LO, SUN, SUNL, VIO = "8a5438", "5a3426", "ffcf2a", "e08a14", "7a2ad0"
    # legs: crossed, so that both shoes can be seen
    s.put(limb((46, 74), (44, 92), (44, 108), w=(11, 9, 8.4)), SUN, fat=4, low=SUNL); s.flat(tape("M 45 76 L 43.4 106", .8), "b86a0c", .7); s.put(box(39.4, 106, 48.6, 111, 1), VIO, fat=3, ink=1.2); s.put(smooth((39, 110), (49, 110), (51, 115), (49, 119), (32, 119), (28, 116), (34, 113.4)), "ffffff", fat=4, low="b8a8d8", shine=.9); s.flat(smooth((28.6, 116), (33, 114), (36, 118.6), (31, 118.8)), VIO)
    s.put(limb((57, 74), (60, 92), (32, 104), w=(11.6, 10, 8)), SUN, fat=4, low=SUNL); s.flat(tape("M 58 76 C 61 90 58 95 38 102", .8), "b86a0c", .7); s.put(turn(box(26, 99, 33, 108, 1), 24, (30, 104)), VIO, fat=3, ink=1.2); s.put(smooth((27, 101), (30, 109), (24, 113), (14, 119), (8, 117), (10, 112), (20, 106)), "ffffff", fat=4, low="b8a8d8", shine=.9); s.flat(smooth((8.6, 116.6), (11, 112), (16, 113), (14, 118.4)), VIO)
    # the cane does the standing
    s.put(limb((80, 64), (82, 92), (84, 118), w=(2.6, 2.4, 2)), VIO, fat=1.2, ink=1.2, shine=.9); s.put(oval(79.6, 61, 3.6), "ffffff", fat=3, ink=1.2, shine=1)
    # jacket: cut to the millimetre
    s.put(limb((64, 46), (80, 54), (79, 64), w=(11, 10, 8)), SUN, fat=5, low=SUNL); s.put(smooth((36, 44), (50, 40), (64, 44), (66, 56), (62, 68), (69, 84), (52, 82), (50, 78), (48, 82), (32, 84), (39, 68), (35, 56)), SUN, fat=10, low=SUNL, shine=.6); s.put(smooth((44, 41), (56, 41), (55, 54), (50, 65), (45, 54)), "ffffff", fat=4, ink=1, low="d0c0ec", drop=False)
    s.put(smooth((48, 45), (52, 45), (53.4, 58), (50, 63), (46.6, 58)), VIO, fat=2.4, ink=.9, drop=False); s.put(smooth((44, 40), (40, 50), (44, 52), (41, 55), (49, 68), (49, 62), (46, 52)), "ffdc5a", fat=2, ink=1, drop=False, low=SUNL); s.put(smooth((56, 40), (60, 50), (56, 52), (59, 55), (51, 68), (51, 62), (54, 52)), "ffdc5a", fat=2, ink=1, drop=False, low=SUNL); [s.put(oval(50.6, y, 1.3), VIO, fat=1, ink=.7, drop=False) for y in (70, 75)]
    s.put([smooth((56.6, 55), (58, 49), (60, 52.4), (62, 48.6), (63, 54.6))], VIO, fat=1.6, ink=.9, drop=False); s.flat(tape("M 56 55.8 L 64 55", 1), "b86a0c"); folds(s, s.all, "a85a0c", "M 41 66 C 45 69 47 69 49 68", "M 60 66 C 56 70 54 70 52 69", w=1)
    # the face: everybody else is a matter of regret
    s.put(limb((50, 43), (51, 34), w=(9, 8.4, 8.4)), LO, fat=4); s.put(box(44.4, 37, 56.4, 42, 1.4, -4), "ffffff", fat=2, ink=1); s.put(smooth((37, 18), (42, 9), (53, 6), (63, 11), (65, 22), (61, 33), (52, 39), (43, 35), (37.6, 27)), SKIN, fat=10, low="6e402c"); s.put(oval(63, 24, 2.8, 3.8), SKIN, fat=2, ink=1.1); s.flat(tape("M 62.6 16 C 63.6 21 62 28 60 31", 2.2), "1c1016", .75)
    for x in (44.4, 55): s.put(oval(x, 21, 5, 4.6), "c8a0ff", fat=3, ink=1.3, shine=.7, drop=False); s.flat(tape(pts((x - 4.4, 20), (x + 4.4, 19.4)), 3.4), "6e402c", .92); s.flat(tape(pts((x - 4.4, 21.4), (x + 4.4, 20.8)), .9), "140a10"); s.flat(oval(x - 1, 22.8, 1.4, 1.1), "140a10")
    s.flat(tape("M 49 20.6 L 50.6 20.4", 1.2), "140a10"); [s.flat(tape(d, .7, 1.7, .6), "140a10") for d in ("M 39.6 13.4 C 42 11 45.6 11 48 13", "M 51.6 12.4 C 54 9.8 58 9.8 60.4 12")]; s.put(smooth((47.6, 21), (51, 21), (53, 27), (49, 28.6), (45.6, 27)), "7e4e34", fat=2.6, ink=.7, drop=False); s.flat(tape("M 45 31.8 C 48 33.4 52 33 55.4 30.4", .8, 1.4, .7), "240c12"); s.flat(tape("M 44 29.6 C 47 28.6 51 28.6 54 29.2", .5, 1.5, .5), "1c1016")
    # bowler, tipped exactly eleven degrees
    T = lambda p: turn(p, -11, (52, 8)); s.put(T(smooth((38, 8), (39, -4), (52, -10), (65, -4), (66, 8), (52, 11))), VIO, fat=8, low="4a1290", shine=.8); s.put(T(smooth((38, 4), (52, 7), (66, 4), (66, 8.4), (52, 11), (38, 8.4))), SUN, fat=2, ink=1); s.put(T(smooth((31, 8), (52, 12.4), (73, 8), (74, 11), (52, 16), (30, 11))), VIO, fat=2.6, low="4a1290", shine=.7)
    # hand on the cane, and a glove for whoever is wearing brown shoes
    s.put(box(74, 61, 84, 65, 1), "ffffff", fat=1.6, ink=1); fist(s, 79.6, 68, 4.8, SKIN, 100, -1); s.put(limb((36, 48), (18, 52), (14, 38), w=(11, 10, 8)), SUN, fat=5, low=SUNL); s.put(box(9, 34, 19, 38, 1, -14), "ffffff", fat=1.6, ink=1); fist(s, 13, 29.4, 4.8, SKIN, -96, 1); s.put([limb((10, 26), (2, 19), w=(3, 2.8, 2.4)), limb((11, 24.6), (5, 14), w=(3, 2.8, 2.4)), limb((13, 24), (11, 12), w=(3, 2.8, 2.4)), limb((15.4, 24.6), (17.4, 13.4), w=(3, 2.8, 2.4))], "ffffff", fat=1.6, ink=1.2, low="d0c0ec")
    [s.flat(star(x, y, r, r * .26, 4), "ffffff") for x, y, r in ((7, 109, 4.4), (90, 58, 3.4), (30, 122, 3), (76, 22, 4))]
@hero("merveille", "5ae0e0", "4a1468", "rays", (50, 46), (.89, 5.5, 11.5))
def _(s):
    SKIN, LO = "8e5838", "603828"; CAPS = ["f0342e", "ffc82a", "2f7ae8", "f4f6fc", "26b070", "ff7a1c", "d8dfec"]; g = np.random.default_rng(11)
    def cap(x, y, r, c): s.put(star(x, y, r * 1.12, r * .94, 13, g.uniform(0, 90)), c, fat=1.5, ink=.9, shine=.8); s.put(oval(x, y, r * .62), c, fat=1.2, ink=0, shine=.5); s.flat(oval(x - r * .30, y - r * .34, r * .22, r * .12, -40), "ffffff", .9)
    for x in (40, 60): s.put(limb((x, 92), (x, 108), w=(9, 8, 8)), SKIN, fat=4, low=LO); s.put(smooth((x - 7, 106), (x + 7, 106), (x + 8, 118), (x - 8, 118)), "f4f6fc", fat=4, low="a8b0d0"); s.flat(tape(pts((x - 8, 115.4), (x + 8, 115.4)), 1.4), "f0342e")
    # arms of caps
    s.put(limb((68, 56), (86, 52), (90, 34), w=(15, 13, 9)), "5a3a6a", fat=5)
    for x, y, r in ((72, 56, 5), (79, 57, 4.8), (85, 53, 4.8), (75, 50, 4.6), (88, 46, 4.6), (82, 47, 4.4), (91, 40, 4), (85, 40, 4)): cap(x, y, r, CAPS[g.integers(7)])
    # ten thousand of them, sewn on one by one, and it still opens at the back
    s.put(smooth((30, 54), (50, 48), (70, 54), (82, 76), (80, 96), (64, 102), (50, 103), (36, 102), (20, 96), (18, 76)), "5a3a6a", fat=16, low="2a1a40")
    for y in np.arange(57, 103, 6.0):
        w = 18 + 14 * np.sin(np.pi * min((y - 50) / 60, 1)) + (y - 57) * .06; n = int(w * 2 / 6.4)
        for i in range(n + 1): x = 50 - w + 2 * w * i / n + (1.4 if int(y) % 2 else -1.4); cap(x + g.uniform(-.6, .6), y + 2.2 * np.sin(np.pi * i / n) + g.uniform(-.5, .5), g.uniform(3.6, 4.4), CAPS[(i * 2 + int((y - 57) // 6) * 3 + g.integers(2)) % 7])
    # near arm draws the slingshot: inner tube, best quality
    s.put(limb((90, 40), (91, 30), w=(3, 3, 3)), "8a5a34", fat=1.6); s.put([limb((90, 32), (91, 24), w=(4, 4, 4)), limb((91, 25), (84, 18), (83, 10), w=(4, 4, 3.4)), limb((91, 25), (97, 18), (98, 10), w=(4, 4, 3.4))], "a8683a", fat=2, low="6a3c22"); [s.put(tape(d, 2), "2a2438", fat=1, ink=.9) for d in ("M 83 12 C 64 20 44 30 26 40", "M 98 12 C 74 26 48 38 26 42")]; fist(s, 90.6, 31, 5, SKIN, -80, -1)
    s.put(limb((32, 58), (12, 62), (20, 46), w=(15, 13, 9)), "5a3a6a", fat=5)
    for x, y, r in ((29, 60, 5), (22, 63, 4.8), (15, 63, 4.8), (25, 55, 4.4), (12, 56, 4.6), (18, 55, 4.4), (15, 49, 4), (21, 49, 3.8)): cap(x, y, r, CAPS[g.integers(7)])
    fist(s, 22, 41.6, 5, SKIN, -20, 1); cap(28.6, 40.6, 4.6, "f0342e")
    # face: missing one tooth, not one shot
    s.put(smooth((37, 32), (40, 22), (50, 18), (60, 22), (63, 32), (59, 44), (50, 49), (41, 44)), SKIN, fat=10, low="704430"); lids(s, eye(s, 43.8, 32, 3.4, (-.5, .1), iris="3a2018"), 43.8, 32, 3.4, "7a4a32", .12, .10, 0); s.flat(tape("M 53 32.4 C 55 30.4 58.4 30.4 60.4 32.6", .8, 1.7, .8), "140a10"); [s.flat(tape(d, .4, 1, .3), "140a10") for d in ("M 54 31.6 L 52.8 29.6", "M 59.4 31.2 L 61 29.4")]; [s.put(tape(d, 1, 1.8, .7), "1c1016", fat=.8, ink=.2, drop=False) for d in ("M 39.6 26.4 C 42 24.2 45 24.2 47.4 26", "M 53 27.4 C 55.4 26 58.4 26 60.6 27.6")]
    s.put(smooth((48, 33), (52, 33), (53.6, 37.6), (50, 39), (46.4, 37.6)), "925c3e", fat=2.6, ink=.7, drop=False); grin(s, smooth((42, 40.6), (50, 42.4), (58.6, 40), (55, 46), (46, 46)), smooth((42.6, 40.8), (50, 42.4), (58, 40.2), (54.6, 43.8), (46, 44))); s.flat(box(50.6, 41.8, 53, 44.6, 0), "5a1020"); s.flat([oval(40.6, 38.6, 2.6, 1.6), oval(59.6, 38.4, 2.6, 1.6)], "ff6a5a", .35); [s.flat(oval(x, y, .9), "ffe04a") for x, y in ((38.6, 34), (39.6, 36.4), (61.6, 34), (60.8, 36.4))]
    # crown: aerials, a fan blade, somebody's spoon
    [s.put(limb((50 + k * 3, 14), (50 + k * a, b), w=(1.6, 1.4, 1.2)), STEEL, fat=.8, ink=1) for k, a, b in ((-1, 16, -4), (1, 17, -3), (-1, 25, 5), (1, 26, 6), (1, 3, -5))]; [cap(x, y, 3.6, c) for x, y, c in ((34, -3, "ffc82a"), (67, -2, "f0342e"), (25, 5, "2f7ae8"), (76, 6, "26b070"), (53, -5, "ff7a1c"))]
    s.put(smooth((34, 27), (33, 16), (42, 9), (58, 9), (67, 16), (66, 27), (58, 20), (50, 18.6), (42, 20)), "4a2a5a", fat=6); [cap(x, y, 4, CAPS[(i * 3) % 7]) for i, (x, y) in enumerate(((36, 22), (39, 15.6), (45.4, 13), (52, 12.4), (58.6, 14), (63, 18.4), (64.6, 24)))]
@hero("tonton", "ffb45a", "1c1a4a", "rays", (60, 40))
def _(s):
    SKIN, LO = "8e5a3c", "5c382c"
    # shoes, polished; trousers, pressed; socks, two different ones
    for x, k, c in ((36, -1, "f0442e"), (52, 1, "2fa8d8")): s.put(limb((x, 84), (x, 98), (x, 107), w=(11, 9.6, 9)), "2a2c48", fat=4); s.put(box(x - 4.4, 105, x + 4.4, 111, 1), c, fat=3, ink=1.2); s.put(smooth((x - 5, 110), (x + 5, 110), (x + 6 + 2 * k, 118.6), (x - 9 + 2 * k, 118.6), (x - 11 + 2 * k, 115.6)), "1c1a2c", fat=4, shine=1)
    # tails of a coat that belonged to a taller man
    s.put(smooth((30, 50), (44, 46), (58, 50), (62, 68), (62, 90), (52, 96), (48, 84), (40, 84), (34, 97), (24, 92), (25, 68)), "30345c", fat=9, low="181a38"); s.put(smooth((37, 47), (50, 47), (52, 64), (47, 80), (40, 80), (35, 64)), "fffaf4", fat=5, ink=1, low="d0c8dc", drop=False); [s.flat(oval(43.6, y, 1), "30345c") for y in (60, 67, 74)]
    # his head leans on the scroll: he is listening for the B flat
    T = lambda p: turn(p, 9, (42, 34)); s.put(limb((43, 48), (43, 41), w=(9, 9, 9)), LO, fat=4); s.put(T(smooth((29, 28), (32, 18), (42, 13), (53, 18), (56, 28), (52, 40), (42, 45), (33, 40))), SKIN, fat=10, low="74482f"); s.put(T(oval(29.6, 30, 2.8, 3.8)), SKIN, fat=2, ink=1.1)
    s.put([T(oval(x, y, r)) for x, y, r in ((30, 21, 5), (34, 14.6, 5.4), (41, 11, 5.6), (49, 12.6, 5.4), (54.4, 18.6, 5))], "e4e4f0", fat=4, ink=1.3, low="a8a8c4"); [s.flat(T(tape(d, .8, 1.6, .8)), "20101a") for d in ("M 34.4 28.6 C 36.4 30.8 39 30.8 41 28.8", "M 45.6 28.8 C 47.6 30.8 50.2 30.8 52.2 28.6")]; [s.put(T(oval(x, 28.4, 5.6)), "fff6d8", fat=2, ink=0, cut=T(oval(x, 28.4, 4.7)), drop=False) for x in (37.6, 49)]; [s.flat(T(oval(x, 28.4, 5.6)), "20101a", .0) for x in (37.6, 49)]; s.flat(T(tape("M 42 27.6 C 43 26.8 44 26.8 45 27.6", 1)), "fff6d8"); [s.put(T(tape(d, 1, 2.2, .8)), "e4e4f0", fat=1, ink=.6, drop=False) for d in ("M 33 21.6 C 36 19.4 39 19.8 41 21.6", "M 45.6 21.6 C 48 19.6 51 19.4 53.4 21.6")]
    s.put(T(smooth((41.4, 29), (45, 29), (47, 35), (43.2, 37), (39.4, 35))), "9a6648", fat=3, ink=.8, drop=False); s.put(T(smooth((37, 38), (43, 36.6), (49.6, 38), (48, 40.4), (43, 39.4), (38, 40.4))), "e4e4f0", fat=1.6, ink=.8, drop=False); s.flat(T(tape("M 39.6 41.6 C 42 43 45 43 47 41.4", .6, 1.1, .6), ), "240c12"); s.put([smooth((43, 49), (36, 45.4), (35.6, 53)), smooth((44, 49), (51, 45.4), (51.4, 53))], "f0442e", fat=2, ink=1.2); s.put(oval(43.6, 49, 2), "c01c22", fat=1.6, ink=1)
    # the bass: an oil drum, a door, a bicycle and eleven years
    s.put(limb((68, 116), (68, 122), w=(2, 2, 1.4)), STEEL, fat=1, ink=1.1); b = s.put(smooth((68, 50), (80, 53), (86, 62), (82, 71), (84, 78), (95, 88), (94, 105), (82, 115), (68, 117), (54, 115), (42, 105), (41, 88), (52, 78), (54, 71), (50, 62), (56, 53)), "e8813a", fat=8, low="9a3a1c", shine=.8); s.flat(smooth((41, 88), (52, 78), (54, 84), (50, 100), (46, 108), (42, 104)), "2f8ae0", .95, b); s.flat(smooth((95, 88), (86, 80), (82, 92), (86, 110), (94, 104)), "ffc82a", .95, b); [s.flat(tape(d, 1), "5a2414", .8, b) for d in ("M 53 79 C 55 86 50 100 46 108", "M 85.6 79 C 81 90 84 104 87 111")]
    g = np.random.default_rng(4); [s.put(oval(x, y, .9), "ffe0b0", fat=.8, ink=.4, drop=False) for x, y in ((56, 58), (80, 58), (57, 74), (79, 74), (58, 111), (78, 111), (68, 113.6))]; [s.put(tape(d, .8, 1.8, .8), "2a1020", fat=1, ink=0, drop=False, shine=0) for d in ("M 58 84 C 55 88 62 92 59 97", "M 78 84 C 81 88 74 92 77 97")]
    s.put(pts((65.4, 4), (70.6, 4), (72, 80), (64, 80)), "4a2a20", fat=2.4, shine=.6, low="2a1614"); [s.flat(tape(pts((66.2 + 1.2 * i, 6), (65 + 2 * i, 101)), .55), "fff2d0") for i in range(4)]; s.put(smooth((61, 95), (75, 95), (76, 100), (60, 100)), "ffe0a8", fat=2, ink=1); s.put(oval(68, 1.6, 5), "4a2a20", fat=3, shine=.7); s.put(oval(68, 1.6, 2), "e8813a", fat=1.4, ink=.8, drop=False); [s.put(limb((68, y), (68 + k * 9, y - 1.4), w=(1.6, 1.6, 2.6)), STEEL, fat=1, ink=1) for k, y in ((-1, 8), (1, 10), (-1, 13.6), (1, 15.6))]
    # left hand on the neck, right hand with the bow
    s.put(limb((56, 54), (60, 44), (66, 34), w=(11, 10, 8)), "30345c", fat=5, low="181a38"); s.put(box(60.6, 33, 69, 37, 1, -50), "fffaf4", fat=1.6, ink=1); s.put(smooth((64, 24), (71, 23), (75, 28), (72, 33), (65, 33)), SKIN, fat=3, ink=1.3, low=LO); [s.put(limb((72.6, 24.4 + 2.5 * i), (67, 24.6 + 2.5 * i), w=(2.4, 2.4, 2)), SKIN, fat=1.2, ink=.8, drop=False) for i in range(4)]
    s.put(limb((10, 84), (50, 90), (98, 88), w=(2.2, 2, 1.6)), "8a4a2a", fat=1, ink=1.1); s.flat(tape("M 12 87 C 40 92.6 70 93.4 97 90.4", .9), "fffaf0"); s.put(limb((30, 54), (12, 64), (17, 78), w=(12, 11, 8)), "30345c", fat=5, low="181a38"); s.put(box(12, 76, 23, 80, 1, -14), "fffaf4", fat=1.6, ink=1); fist(s, 19, 84.6, 5, SKIN, 40, 1)
    for x, y, k, d in ((90, 40, 1, -8), (86, 20, .8, 10), (10, 38, .8, -12)): q = lambda p: turn(p * k, d, (0, 0), 1, (x, y)); s.put([q(oval(-3, 6, 3.4, 2.6, -20)), q(path("M -.6 5.6 L -.6 -8 L 1 -8.4 C 2 -5 7 -4.6 6 2 C 5 -1 3 -2 1 -2.2 L 1 5.8 L -.6 5.6"))], "ffe04a", fat=1.6, ink=1.2, shine=.8)
@hero("ngubu", "6ad0c8", "143a6a", "rings", (50, 58))
def _(s):
    HIDE, LO, PK = "8a86a8", "4a4870", "f0a0a8"
    # he brings his own water
    s.put(smooth((-4, 112), (16, 106), (50, 109), (84, 106), (104, 112), (104, 126), (-4, 126)), "3aa0e0", fat=5, low="1a5aa0", ink=1.3); [s.flat(tape(d, .4, 1.4, .4), "d0f4ff", .9) for d in ("M 4 114 C 10 111 16 111 22 114", "M 74 112 C 82 109 90 110 96 113")]
    for x, k in ((30, -1), (70, 1)): s.put(limb((x, 92), (x + 2 * k, 108), w=(22, 20, 20)), HIDE, fat=8, low=LO); [s.put(oval(x + 2 * k - 6 + 6 * i, 115, 3.2, 2.8), "f0e4d8", fat=2, ink=1) for i in range(3)]
    s.put(smooth((24, 48), (50, 42), (76, 48), (90, 70), (88, 94), (70, 106), (50, 108), (30, 106), (12, 94), (10, 70)), HIDE, fat=26, low=LO, shine=.35); s.flat(smooth((32, 74), (50, 70), (68, 74), (72, 92), (60, 104), (40, 104), (28, 92)), "b8a8bc", .8, s.last)
    # tyres for fenders, rope for everything else
    s.put(smooth((10, 76), (30, 83), (50, 85), (70, 83), (90, 76), (90.6, 80), (70, 88), (50, 90), (30, 88), (9.4, 80)), "e8c890", fat=2.2, ink=1.2, low="a88850"); [s.flat(tape(pts((x, 79 + 7 * np.sin(np.pi * (x - 8) / 84)), (x + 2.4, 84.6 + 5 * np.sin(np.pi * (x - 8) / 84))), .8), "8a6a34", .8) for x in range(13, 88, 5)]
    for x, y in ((21, 94), (50, 98), (79, 94)): s.put(oval(x, y, 10.4), "2c2c40", fat=4.4, cut=oval(x, y, 4.8), shine=.7); [s.flat(tape(np.array([[x + r * np.cos(a), y + r * np.sin(a)] for r in (8.6, 10)]), 1), "5a5a78", .9) for a in np.arange(0, 6.2, .52)]; s.put(limb((x, y - 9), (x, y - 13), w=(3, 3, 3)), "e8c890", fat=1.4, ink=1)
    # head, mostly mouth, open for boarding
    [s.put(oval(x, 13, 5, 5.4), HIDE, fat=4, low=LO) or s.flat(oval(x, 13.4, 2.6, 3), PK) for x in (29, 71)]; s.put(smooth((28, 22), (36, 13), (50, 10), (64, 13), (72, 22), (74, 36), (26, 36)), HIDE, fat=12, low="6a6890"); s.put(smooth((20, 62), (22, 50), (50, 46), (78, 50), (80, 62), (68, 73), (50, 76), (32, 73)), HIDE, fat=9, low=LO)
    m = s.put(smooth((22, 48), (26, 36), (50, 32), (74, 36), (78, 48), (74, 62), (62, 68), (50, 69), (38, 68), (26, 62)), "7a1c34", fat=6, shine=0); s.flat(smooth((32, 60), (50, 53), (68, 60), (62, 68.6), (38, 68.6)), PK, 1, m); s.flat(tape("M 50 57 L 50 67", 1.2), "c05a70", .8, m); [s.put(p, "fff6e0", fat=3, ink=1.2, low="e8c8a0") for p in (smooth((29, 64), (28, 53), (32, 50), (36, 54), (36, 66)), smooth((71, 64), (72, 53), (68, 50), (64, 54), (64, 66)))]
    s.put(smooth((17, 38), (24, 29), (36, 27), (50, 30), (64, 27), (76, 29), (83, 38), (80, 46), (68, 47), (50, 44), (32, 47), (20, 46)), HIDE, fat=9, low="6a6890", shine=.5); [s.put(oval(x, 34.6, 3.6, 2.6, d), "3a3458", fat=2, ink=.9, drop=False, shine=0) for x, d in ((34, -16), (66, 16))]; [s.flat(oval(x, y, .8), "4a4870") for x, y in ((26, 41), (29, 43), (24, 38), (74, 41), (71, 43), (76, 38))]; [s.put(p, "fff6e0", fat=2, ink=1) for p in (smooth((38, 45.4), (41, 45), (40.6, 50), (38.4, 50)), smooth((62, 45.4), (59, 45), (59.4, 50), (61.6, 50)))]
    [lids(s, eye(s, x, 21, 3.8, (0, .3), iris="6a3a1c"), x, 21, 3.8, HIDE, .28, 0, t) for x, t in ((39, 10), (61, -10))]
    # captain's cap, and the bird who really decides
    s.put(smooth((36, 9), (38, 1), (50, -2), (62, 1), (64, 9), (50, 6)), "fffaf0", fat=5, low="c8c4dc"); s.put(smooth((35, 9), (50, 5.4), (65, 9), (65, 13), (50, 10), (35, 13)), "24407a", fat=2.4, ink=1.1); s.put(oval(50, 7.6, 2.4), GOLD, fat=2, ink=.8, drop=False); s.put(smooth((72, 6), (76, -1), (82, -2), (86, 3), (93, 6), (86, 10), (77, 12)), "ffd24a", fat=4, low="e07a2a"); s.put(pts((72.6, 1), (72.4, 5), (66, 4)), "f0442e", fat=1.6, ink=1); s.flat(oval(76.4, 2.4, 1.1), "140a10"); [s.flat(tape(pts((x, 11), (x - .6, 15)), 1), INK) for x in (79, 82)]
    # arms: a pole, and a ticket
    s.put(limb((86, 30), (90, 72), (94, 118), w=(3.4, 3.4, 3)), PALE, fat=1.8, ink=1.2, low="a06a34"); s.put(limb((78, 58), (94, 66), (90, 78), w=(18, 16, 13)), HIDE, fat=7, low=LO); s.put(smooth((83, 72), (92, 70), (98, 76), (95, 84), (86, 84)), HIDE, fat=5, low=LO, ink=1.3); [s.put(oval(85.6 + 4.2 * i, 83.4, 2, 1.8), "f0e4d8", fat=1.4, ink=.8, drop=False) for i in range(3)]
    s.put(limb((22, 58), (5, 68), (12, 80), w=(18, 16, 13)), HIDE, fat=7, low=LO); s.put(turn(box(-7, -4, 9, 4, .8), -18, (0, 0), 1, (10, 70)), "ffd84a", fat=2, ink=1.2); s.flat(turn(tape(pts((-4, -1.4), (5, -1.4)), 1), -18, (0, 0), 1, (10, 70)), "a8541a"); s.flat(turn(tape(pts((-4, 1.4), (2, 1.4)), 1), -18, (0, 0), 1, (10, 70)), "a8541a"); s.put(smooth((5, 74), (14, 72), (20, 78), (17, 86), (8, 86), (3, 80)), HIDE, fat=5, low=LO, ink=1.3); s.put(limb((8, 76), (12, 73.4), (16, 74), w=(4, 4, 3.4)), HIDE, fat=2, ink=1, drop=False)
def one(a):
    k, out, n, ss = a; canvas(n, 1.25, ss); L.EDGE = 1.5;  [cast_lib.__dict__.update({v: getattr(L, v)}) or globals().update({v: getattr(L, v)}) for v in ("N", "SS", "S", "T", "U", "yy", "xx")]
    f, bg, how, at, L.FIT = CAST[k]; s = Icon(*bg, how, at, seed=sum(map(ord, k))); ground(s, 117, 40); f(s); cv2.imwrite(f"{out}/{k}.{'png' if n < 500 else 'jpg'}", s.done(), [] if n < 500 else [cv2.IMWRITE_JPEG_QUALITY, 90]); return k
TRADE = dict(steps="Top", alleys="Alleys", mid="Middle", carry="Carry", support="Support"); CITY = dict(iquitos="Iquitos, on the Amazon", kinshasa="Kinshasa, on the Congo"); KEYS = "QWER"
def page(out):
    """docs/cast/README.md from data/cast.json, so that the words are written down in one place only."""
    import json
    d = json.load(open("data/cast.json")); t = ["# Ten heroes to come", "", "Drawings and abilities only, no models yet. Five of the fifteen can be played already: Signal, the traffic robot ([drawing](signal.jpg), `tools/make_robot.py`), Ngubu, the hippo ([drawing](ngubu.jpg), `tools/blender/ngubu.py`), Pelejo, the sloth ([drawing](pelejo.jpg), `tools/blender/pelejo.py`), Señor Bufeo, who is certainly not a dolphin ([drawing](bufeo.jpg), `tools/blender/bufeo.py`), and Monsieur Kapi, who does not exist ([drawing](kapi.jpg), `tools/blender/kapi.py`). Together with the twenty there are now, every place in a team would have six.",
        "Names, stories and numbers live in `data/cast.json`, in the same words as `data/heroes.gd`, so that a hero can be moved over as it is. **New** marks what the rules cannot do yet.",
        "The numbers are first guesses taken from heroes of the same kind; nothing has been played. The drawings come from `tools/make_cast.sh`.", ""]
    for city, where in CITY.items():
        t += [f"## {where}", "", f"![{where}]({city}.jpg)", ""]
        for k, h in d.items():
            if h["city"] != city: continue
            p = h["passive"]; t += [f"### {h['name']}, {h['title']}", "", f"<img src=\"{k}.jpg\" width=\"260\" align=\"right\" alt=\"{h['name']}\">", "", f"*{TRADE[h['role']]}, {h['style']}*", "", h["blurb"], "", f"- **{p['name']}** (always): {p['desc']}{' **New.**' if p.get('new') else ''}"]
            for i, a in enumerate(h["abilities"]):
                n = lambda x, r=3 if i == 3 else 5: "/".join(f"{x[0] + x[1] * j:g}" for j in range(r)); bits = [f"{w} {n(a[f])}" for f, w in (("dmg", "damage"), ("dps", "damage per second"), ("heal", "heal"), ("ally_heal", "heals allies"), ("shield", "shield"), ("cd", "ready after")) if f in a]
                t.append(f"- **{KEYS[i]}, {a['name']}**: {a['desc']} *{', '.join(bits)} s.*{' **New:** ' + a['new'] + '.' if a.get('new') else ''}")
            t += ["", f"Worth knowing: {h['trick']}", "", "<br clear=\"right\">", ""]
        ks = [k for k, h in d.items() if h["city"] == city]; ims = [cv2.imread(f"{out}/{k}.jpg") for k in ks]
        [cv2.imwrite(f"art/cast/{k}.webp", cv2.resize(i, (640, 800), interpolation=cv2.INTER_AREA), [cv2.IMWRITE_WEBP_QUALITY, 82]) for k, i in zip(ks, ims) if i is not None]      # for the choice of hero
        if all(i is not None for i in ims): cv2.imwrite(f"{out}/{city}.jpg", np.hstack([cv2.resize(i, (240, 300), interpolation=cv2.INTER_AREA) for i in ims]), [cv2.IMWRITE_JPEG_QUALITY, 88])
    open(f"{out}/README.md", "w").write("\n".join(t))
if __name__ == "__main__":
    out, quick, keys = sys.argv[1], sys.argv[2] == "quick", sys.argv[3:] or list(CAST)
    with ProcessPoolExecutor(5) as ex: print(*ex.map(one, [(k, out, 480 if quick else 800, 2) for k in keys]))
    if not quick: page(out)
