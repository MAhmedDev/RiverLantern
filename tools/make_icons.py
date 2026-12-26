"""The pictures of all abilities, toppings and items, 192 dots each, eight to a row: art/abilities.png, art/toppings.png, art/items.png, art/cast/abilities.webp (heroes to come).   tools/make_icons.sh
Abilities stand in the order of Heroes.DB (four each, then Shortcut, Emergency Espresso and Nonna's Slipper), toppings and items in the order of their lists."""
import json, os, re, sys
from concurrent.futures import ProcessPoolExecutor
import cv2, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from icon_lib import *
WOOD, PALE, IRON, STEEL, GOLD, RED, CREAM, GREEN, LEMON, BLUE, BROWN, CRUST = "b8702e", "e9b872", "39405a", "c9d4e6", "ffc23a", "f03a2a", "fff1d2", "3fb04a", "ffdc2e", "3f8df0", "6b3a20", "e8a04a"
# ground colours: lit, deep
C = dict(gennaro=("ff7a2a", "7a1420"), concetta=("ffb22a", "7d2a12"), nunzia=("22d6bf", "083a5c"), ciuccio=("d9a45c", "4a2526"), fiammetta=("ff4a78", "52093e"), pasquale=("7f86ff", "1c1650"), carmela=("b9e02c", "0c5a3c"), gaetano=("ffb400", "143a78"),
    rosaria=("ff9a5c", "5e1f1c"), pulcinella=("ff5a4a", "2a1c58"), totonno=("4aa8ff", "14246a"), munaciello=("b07cff", "2a1450"), assunta=("e05cff", "3a0c5e"), mimi=("5cd0ff", "1b2c78"), sasa=("fff04a", "0f8a78"), all=("8fb2e8", "1c2a5a"), top=("ffd890", "a03a1c"))
D = {}
def icon(hero, n, how="rays", at=(50, 50)):
    def deco(f): D[(hero, n)] = (f, how, at); return f
    return deco
# ---- things that turn up more than once
def ball(s, x, y, r, deg=0):
    m = s.put(oval(x, y, r), "f6f8ff", fat=r * .95, shine=.5); black = [turn(star(x, y, r * .40, r * .325, 5, -90 + deg), 0)]
    for i in range(5): a = np.radians(-90 + deg + i * 72); q = (x + r * .92 * np.cos(a), y + r * .92 * np.sin(a)); black.append(star(*q, r * .42, r * .34, 5, 90 + deg + i * 72)); s.flat(tape(np.array([[x + r * .36 * np.cos(a), y + r * .36 * np.sin(a)], q]), r * .07), "23283c", 1, m)
    s.flat(black, "23283c", 1, m); s.flat(oval(x - r * .38, y - r * .46, r * .24, r * .13, -38), "ffffff", .85, m)
def lemon(s, x, y, r, deg=0, c=LEMON, **k): p = path("M -1.42 0 C -1.25 -.12 -1.1 -.28 -.95 -.50 C -.6 -.95 .5 -.95 .92 -.52 C 1.08 -.30 1.22 -.18 1.46 -.02 C 1.22 .16 1.08 .32 .92 .54 C .5 .95 -.6 .95 -.95 .52 C -1.1 .30 -1.25 .14 -1.42 0"); m = s.put(turn(p * r, deg, (0, 0), 1, (x, y)), c, fat=r * .9, low="f2a516", **k); s.flat(oval(x - r * .30, y - r * .45, r * .34, r * .14, deg - 14), "fffbd0", .85, m)
def leaf(s, x, y, l, deg, c=GREEN): p = path("M 0 0 C .25 -.36 .75 -.32 1 0 C .72 .26 .25 .30 0 0"); s.put(turn(p * l, deg, (0, 0), 1, (x, y)), c, fat=l * .16, low="1c7a3c", ink=2); s.flat(turn(tape(np.array([[.08, 0], [.88, 0]]) * l, .8, .6, .2), deg, (0, 0), 1, (x, y)), "bff08a", .8)
def cup(s, x, y, k, c="fdf6ea", fill_="5a2c14", saucer=False):
    T = lambda p: turn(p * k, 0, (0, 0), 1, (x, y))
    if saucer: s.put(T(oval(0, 20, 27, 6)), c, fat=4)
    s.put(T(oval(20, 1, 11, 10)), c, cut=T(oval(20, 1, 5.5, 5)), fat=3); s.put(T(path("M -21 -10 C -21 10 -13 21 0 21 C 13 21 21 10 21 -10 L -21 -10")), c, fat=13 * k); s.put(T(oval(0, -10, 21, 6.4)), "fffaf0", ink=0, fat=3); s.flat(T(oval(0, -9.4, 17.4, 4.6)), fill_); s.flat(T(oval(-4, -8.6, 9, 1.7)), "b06a34", .8)
def note(s, x, y, k, c, deg=0):
    T = lambda p: turn(p * k, deg, (0, 0), 1, (x, y)); s.put([T(oval(-9, 20, 11, 8, -20)), T(path("M -2 18 L -2 -26 L 4 -27 C 8 -16 22 -14 19 6 C 16 -3 10 -6 4 -7 L 4 19 L -2 18"))], c, fat=5 * k, shine=.6)
def fire(s, x, y, k, a="ff5a1c", b="ffc02e", c="fff3b0", ink=2.4):
    p = path("M 0 24 C -16 24 -22 10 -16 -3 C -13 -10 -14 -15 -15 -21 C -8 -18 -5 -13 -4 -8 C 0 -14 1 -23 -2 -31 C 10 -25 12 -14 11 -7 C 14 -9 15 -12 15 -16 C 22 -5 22 24 0 24"); T = lambda q, m, d=0: turn(q * k * m, 0, (0, 0), 1, (x, y + d * k)); s.glow(T(p, 1), a, 6, .8); s.put(T(p, 1), a, ink, fat=6 * k, low="ffa01e"); s.flat(T(p, .66, 7), b); s.flat(T(p, .36, 14), c)
def pan(s, x, y, r, deg): s.put(turn(box(x + r * .8, y - 3.4, x + r * 2.5, y + 3.4, 3.4), deg, (x, y)), "2c3148"); s.put(oval(x, y, r), "4a526e", fat=5); s.put(oval(x, y, r * .78), "272c40", ink=0, fat=3)
def horn(s, x, y, k, deg=0): T = lambda p: turn(p * k, deg, (0, 0), 1, (x, y)); m = s.put(T(path("M -14 -26 C -12 -31 12 -31 14 -26 C 19 -6 16 16 -14 36 C -4 20 -14 0 -14 -26")), RED, fat=11 * k, shine=.8); s.flat(T(path("M -8 -20 C -6 -2 -3 10 -3 20 C 3 4 2 -8 -1 -22 L -8 -20")), "ffb3a0", .75, m); s.put(T(box(-16, -35, 16, -24, 4)), GOLD, fat=4); s.put(T(oval(0, -39, 5.5)), GOLD, cut=T(oval(0, -39, 2.2)), fat=2)
def sparks(s, x, y, r0, r1, n, c, w=2.6, off=0): 
    for i in range(n): a = np.radians(off + i * 360 / n); d = np.array([np.cos(a), np.sin(a)]); p = tape(np.array([[x, y] + d * r0, [x, y] + d * r1]), .5, w, .3); s.glow(p, c, 2.5, .6); s.flat(p, c)

@icon("gennaro", 0, "speed")
def _(s): s.swoosh("M 8 62 C 14 20 50 2 88 14", 13, "fff3d8"); T = lambda p: turn(p, 42, (50, 50)); s.put(T(box(46, 46, 54, 118, 4)), WOOD, fat=4); s.put(T(path("M 25 14 C 25 4 75 4 75 14 L 73 50 C 72 58 28 58 27 50 L 25 14")), PALE, fat=6, low="b8702e"); [s.flat(T(box(32 + 10 * i, 14, 33.4 + 10 * i, 48, .7)), "a8662a", .55) for i in range(4)]
@icon("gennaro", 1, "rings")
def _(s):
    s.put(path("M 8 66 C 10 20 90 20 92 66 C 80 80 20 80 8 66"), CRUST, fat=20, low="b8602a"); [s.put(oval(13 + i * 9.3, 70 + 5.5 * np.sin(np.pi * i / 8), 7.4, 6.6), "ffc878", fat=5, ink=1.8, drop=False) for i in range(9)]; [s.flat(tape(f"M {38 + i * 11} 36 L {42 + i * 11} 46", 2.2), "8a4418", .8) for i in range(3)]
    [s.swoosh(f"M {30 + i * 20} 26 C {24 + i * 20} 18 {36 + i * 20} 14 {30 + i * 20} 5", 4, "fff6e0", .8, 0) for i in range(3)]
@icon("gennaro", 2, "speed")
def _(s):
    T = lambda p: turn(p, -12, (50, 50)); s.put(T(oval(56, 62, 40, 13)), IRON, fat=5); s.put(T(oval(56, 55, 35, 12)), CRUST, fat=5); m = s.put(T(oval(56, 53, 29, 8.8)), RED, ink=0, fat=3); [s.put(T(oval(x, y, 6, 3)), CREAM, ink=0, fat=2) for x, y in ((40, 51), (56, 57), (68, 50), (54, 48))]; [leaf(s, *turn(np.array([[x, y]]), -12)[0], 9, d) for x, y, d in ((46, 57, -30), (62, 53, 20))]
    [s.swoosh(f"M {28 + i * 16} {42 - i * 4} C {12 + i * 16} {34 - i * 4} {30 + i * 16} {22 - i * 3} {8 + i * 18} {16 - i * 3}", 6, "fff0d0", .85, 1) for i in range(3)]
@icon("gennaro", 3, "rays", (50, 60))
def _(s):
    s.put(path("M 6 94 L 6 52 C 6 -2 94 -2 94 52 L 94 94 L 6 94"), "c8502c", fat=9, low="8a2a20"); [s.flat(tape(np.array([[50 + r * np.cos(a), 54 + r * .92 * np.sin(a)] for r in (33, 45)]), 1.6), "6a1c18", .8) for a in np.radians(np.linspace(185, 355, 11))]
    m = s.put(path("M 20 94 L 20 54 C 20 22 80 22 80 54 L 80 94 L 20 94"), "3a0c10", fat=4, shine=0); s.glow(m * sm(yy, 40, 90), "ff5a10", 8, .8); fire(s, 50, 68, 1.12); fire(s, 31, 78, .55, ink=0); fire(s, 69, 78, .55, ink=0)
def cheese(s, x, y, r):
    m = s.put(oval(x, y, r, r * .96), "ffc02a", fat=r * .9, low="e07c14", shine=.6)
    for i in (-1, 0, 1): s.flat(tape(np.array([[x + i * r * .95 * np.sin(t), y - r * .96 * np.cos(t)] for t in np.linspace(0, np.pi, 20)]) if i else np.array([[x, y - r], [x, y + r]]), r * .09), "a8551a", .85, m)
    s.flat(tape(np.array([[x - r, y + r * .05], [x, y + r * .25], [x + r, y + r * .05]]), r * .09), "a8551a", .85, m); s.flat(oval(x - r * .42, y - r * .50, r * .22, r * .12, -40), "fff6c8", .9, m)
@icon("concetta", 0, "speed")
def _(s): cheese(s, 60, 52, 32); [s.swoosh(f"M 2 {74 + i * 9} C 12 {72 + i * 8} 22 {70 + i * 8} {32 + i * 7} {74 + i * 7}", 5, "fff2cc", .9, 1.2) for i in range(2)]; [s.put(oval(x, y, r), "c89058", fat=r, ink=1.6) for x, y, r in ((22, 88, 6), (12, 78, 4), (34, 92, 4))]
@icon("concetta", 1, "swirl")
def _(s): s.swoosh("M 84 22 C 100 58 72 96 34 88", 11); s.swoosh("M 16 78 C 0 42 28 4 66 12", 11); T = lambda p: turn(p, -45, (50, 50)); s.put([T(box(4, 46, 96, 54, 4))], RED, fat=4); s.put(T(box(20, 36, 80, 64, 11)), PALE, fat=13, low="c07a34"); [s.flat(T(tape(f"M {x} 38 L {x} 62", 1.6)), "9a5a24", .7) for x in (27, 73)]
@icon("concetta", 2, "speed")
def _(s):
    T = lambda p: turn(p, 14, (54, 50)); s.put(T(box(30, 8, 80, 90, 5)), CREAM, fat=3, cut=[T(oval(30, 34, 6)), T(oval(80, 34, 6))]); s.flat(T(box(36, 14, 74, 24, 2)), GREEN); s.put(T(path("M 45 42 L 59 32 L 66 32 L 66 70 L 74 70 L 74 79 L 46 79 L 46 70 L 56 70 L 56 45 L 48 50 L 45 42")), RED, ink=0, fat=3); [s.swoosh(f"M 0 {30 + 20 * i} L 24 {28 + 20 * i}", 6, "fff2cc", .9, 1.2) for i in range(3)]
@icon("concetta", 3, "rays")
def _(s): sparks(s, 50, 52, 36, 52, 14, "fff3b0", 5); cheese(s, 50, 56, 32); [s.put(turn(path("M 50 24 C 40 8 22 8 22 20 C 22 32 40 30 50 24"), 0) if z else path("M 50 24 C 60 8 78 8 78 20 C 78 32 60 30 50 24"), RED, fat=5) for z in (0, 1)]; s.put(oval(50, 24, 6), "ff6a50", fat=4)
def cutter(s, x, y, r, deg=0): s.put(star(x, y, r, r * .87, 16, deg), STEEL, fat=5, low="8fa0c0"); s.put(oval(x, y, r * .70), "e6eefc", ink=0, fat=8, low="9fb0d0"); s.put(oval(x, y, r * .24), RED, fat=5, ink=1.8); s.flat(oval(x - r * .34, y - r * .36, r * .22, r * .09, -45), "ffffff", .95)
@icon("nunzia", 0, "speed")
def _(s): s.swoosh("M 2 92 C 14 60 28 44 44 34", 18, "d8fff6", .9); cutter(s, 59, 44, 34, 8); [s.flat(star(x, y, r, r * .3, 4), "ffffff") for x, y, r in ((86, 16, 8), (20, 34, 5))]
@icon("nunzia", 1, "speed")
def _(s): s.put(oval(54, 48, 38), "f4f7ff", fat=6); s.put(oval(54, 48, 33), RED, ink=0, fat=9, low="c01c22"); s.put(box(30, 40, 78, 56, 3), "ffffff", ink=0, fat=4); s.swoosh("M 6 90 C 40 96 78 86 96 58", 9, "c8fff4"); s.put(turn(path("M 84 50 L 100 46 L 98 66 L 84 50"), 0), "e8fffa", fat=3)
@icon("nunzia", 2, "speed")
def _(s):
    T = lambda p: turn(p, -24, (50, 58)); [s.put(T(oval(x, 76, 14)), "272c40", fat=5) or s.put(T(oval(x, 76, 6.5)), STEEL, ink=0, fat=4) for x in (24, 80)]
    s.put(T(path("M 8 62 C 8 48 20 44 40 48 L 50 62 L 60 62 L 70 26 L 78 26 L 84 56 C 92 60 94 68 90 72 C 84 58 70 60 66 74 L 40 76 C 36 62 18 60 14 74 C 9 72 8 68 8 62")), "1fc9b4", fat=8, low="0c8a94"); s.put(T(box(8, 40, 42, 49, 4)), BROWN, fat=4); s.put(T(tape("M 70 26 L 60 20", 5)), IRON); s.put(T(oval(80, 28, 6.5)), "fff4b0", fat=4); s.glow(T(oval(86, 28, 6)), "fff4b0", 6, .8)
@icon("nunzia", 3, "rays")
def _(s):
    s.put(box(30, 2, 70, 98, 10), "2c3350", fat=7)
    for y, c in ((20, "ff3a2e"), (50, "ffc22a"), (80, "3df070")): s.glow(oval(50, y, 11), c, 7, .8); s.put(oval(50, y, 12), c, fat=9, shine=.9)
    [s.swoosh(f"M {50 + z * 26} {y} L {50 + z * 49} {y + d}", 5, "e8fffa", .95, 1) for z in (-1, 1) for y, d in ((20, -8), (50, 0), (80, 8))]
@icon("ciuccio", 0, "rays")
def _(s):
    shoe = path("M -18 26 C -30 4 -26 -28 0 -28 C 26 -28 30 4 18 26 L 9 24 C 16 6 14 -16 0 -16 C -14 -16 -16 6 -9 24 L -18 26"); s.flat(star(62, 34, 44, 20, 9, 10), "ffe25a"); s.flat(star(62, 34, 30, 15, 9, 10), "fff8d0")
    for x, y, d, k in ((36, 60, 34, 1.15), (68, 38, 34, 1.15)): s.put(turn(shoe * k, d, (0, 0), 1, (x, y)), STEEL, fat=5, low="8898b8"); [s.flat(oval(*turn(np.array([[q * k, r * k]]), d, (0, 0), 1, (x, y))[0], 1.9), "2a3048") for q, r in ((-20, 0), (20, 0), (-14, -16), (14, -16), (-18, 12), (18, 12))]
@icon("ciuccio", 1, "rings")
def _(s):
    [s.put(turn(path("M 30 40 C 16 26 14 8 20 -2 C 32 4 42 20 42 34 L 30 40"), 0, (50, 50)) * [z, 1] + [0 if z > 0 else 100, 0], "8a8494", fat=7) for z in (1, -1)]; s.put(path("M 28 34 C 30 22 70 22 72 34 C 74 52 68 62 70 76 C 70 96 30 96 30 76 C 32 62 26 52 28 34"), "9a94a6", fat=16); s.put(path("M 32 70 C 34 60 66 60 68 70 C 72 96 28 96 32 70"), "f3e8dc", ink=0, fat=9); [s.flat(oval(x, 78, 3.6, 4.6), "3a2a30") for x in (42, 58)]
    [s.put(oval(x, 45, 8, 7.4), "ffffff", ink=1.6, fat=5, drop=False) for x in (38, 62)]; [s.flat(oval(x, 47, 3.8), "1c1830") for x in (39.5, 60.5)]; [s.flat(tape(f"M {50 - z * 22} 33 L {50 - z * 5} 41", 5), "3a3444") for z in (1, -1)]; s.flat(tape("M 40 90 C 46 86 54 86 60 90", 2.2), "3a2a30")
@icon("ciuccio", 2, "speed")
def _(s): s.put(path("M -4 52 L 104 88 L 104 104 L -4 104 L -4 52"), "8a7466", fat=6); [s.flat(tape(f"M {8 + 30 * i} {68 + 10 * i} L {22 + 30 * i} {72.6 + 10 * i}", 2.4), "ffe9c0", .9) for i in range(3)]; lemon(s, 34, 34, 17, 24); lemon(s, 70, 54, 20, 10); leaf(s, 18, 20, 14, -150); [s.swoosh(f"M {2 + 30 * i} {14 + i * 14} L {18 + 34 * i} {20 + i * 14}", 4, "fff8d8", .9, 1) for i in range(2)]
@icon("ciuccio", 3, "rings", (50, 80))
def _(s): s.put(path("M 34 -4 L 66 -4 L 66 46 L 34 46 L 34 -4"), "a59caa", fat=11); s.put(path("M 30 42 C 40 36 60 36 70 42 L 84 82 L 16 82 L 30 42"), "4a4052", fat=8, low="2c2438"); [s.flat(tape(d, 3.4, 2.4, .3), "2a0e14") for d in ("M 26 84 L 14 90 L 4 98", "M 40 84 L 36 98", "M 60 84 L 66 98", "M 76 84 L 88 90 L 98 96")]; s.put(tape("M 6 84 L 94 84", 5), "ffcf6a", fat=3)
@icon("fiammetta", 0, "rings")
def _(s): [s.flat(tape(f"M 0 {28 + 11 * i} C 30 {18 + 11 * i} 70 {40 + 11 * i} 100 {26 + 11 * i}", 1.5), "ffd0dc", .7) for i in range(5)]; note(s, 48, 52, 1.55, "fff2ea", 8); s.glow(oval(38, 82, 10), "ff8aa8", 5, .5); [s.flat(star(x, y, r, r * .28, 4), "ffffff") for x, y, r in ((82, 20, 11), (18, 30, 7), (86, 74, 6))]
@icon("fiammetta", 1, "rays", (50, 34))
def _(s):
    s.put(box(46, 60, 54, 90, 2), "d8ecff", fat=3); s.put(oval(50, 91, 20, 5), "d8ecff", fat=3); s.put(path("M 24 8 L 76 8 C 78 42 68 62 50 62 C 32 62 22 42 24 8"), "c8e6ff", fat=8, shine=.8); s.flat(path("M 28 28 L 72 28 C 70 46 62 57 50 57 C 38 57 30 46 28 28"), "f0365e", .92); s.flat(path("M 58 2 L 44 26 L 54 30 L 42 58 L 64 26 L 54 22 L 66 2 L 58 2"), "ffffff"); s.flat(path("M 31 12 L 37 12 C 36 30 39 44 44 52 C 34 44 31 28 31 12"), "ffffff", .7)
    [s.put(turn(path("M 0 -7 L 5 4 L -5 5 L 0 -7"), d, (0, 0), 1, p), "e8f6ff", fat=2, ink=1.6) for d, p in ((20, (88, 24)), (-40, (12, 20)), (70, (90, 52)), (-80, (10, 50)))]
@icon("fiammetta", 2, "plain")
def _(s):
    s.glow(oval(50, 60, 24), "ffe2a0", 12, .9); [s.put([path("M 0 6 L 46 6 C 44 40 32 60 14 70 L 20 100 L -4 100 L 0 6") * [z, 1] + [0 if z > 0 else 100, 0]], "e8203e", fat=8, low="8a0c2c") for z in (1, -1)]; [s.flat(tape(np.array([[x, 10], [x * .72, 40], [x * .3, 66]]) * [z, 1] + [0 if z > 0 else 100, 0], 2.4, 2, .4), "8a0c2c", .8) for z in (1, -1) for x in (14, 25, 36)]
    s.put(box(-4, -4, 104, 13, 3), GOLD, fat=5); s.put(path("M 86 56 L 44 56 L 44 42 L 16 64 L 44 86 L 44 72 L 86 72 L 86 56"), "fff8e4", fat=5)
@icon("fiammetta", 3, "rays", (50, 30))
def _(s):
    s.put(tape("M 50 -4 L 50 40", 5), GOLD); s.put([tape("M 50 58 C 34 66 16 58 14 38", 6), tape("M 50 58 C 66 66 84 58 86 38", 6), tape("M 50 58 C 42 54 34 46 34 34", 5), tape("M 50 58 C 58 54 66 46 66 34", 5)], GOLD, fat=3, shine=.7); s.put(oval(50, 56, 11, 9), GOLD, fat=8)
    for x, y in ((14, 32), (34, 28), (66, 28), (86, 32)): s.put(box(x - 4, y, x + 4, y + 11, 1.5), CREAM, fat=3, ink=1.8); fire(s, x, y - 7, .30, ink=1.4)
    [s.put(path("M 0 -9 L 5 0 L 0 12 L -5 0 L 0 -9") * k + [x, y], "d8f2ff", fat=3, shine=.9, ink=1.7) for x, y, k in ((22, 72, 1), (36, 78, 1.1), (50, 84, 1.35), (64, 78, 1.1), (78, 72, 1))]
@icon("pasquale", 0, "speed")
def _(s): T = lambda p: turn(p, -14, (54, 50)); s.put(T(box(18, 24, 92, 78, 4)), "fff6e2", fat=4, low="e6d2b0"); s.flat(T(path("M 19 26 L 55 56 L 91 26 L 91 30 L 55 61 L 19 30 L 19 26")), "a88a68"); s.put(T(star(55, 56, 14, 12.4, 14)), RED, fat=6, shine=.6); s.flat(T(star(55, 56, 7, 3, 5)), "ffb0a0"); [s.swoosh(f"M 0 {46 + 18 * i} L 20 {41 + 18 * i}", 6, "e4e6ff", .95, 1.2) for i in range(3)]
@icon("pasquale", 1, "rays", (50, 74))
def _(s): s.flat(star(50, 80, 56, 30, 14, 4), "ffe07a", .95); T = lambda p: turn(p, 10, (50, 50)); s.put(T(oval(50, 17, 13)), "a8602c", fat=11); s.put(T(path("M 43 26 L 57 26 C 56 40 64 46 72 54 L 28 54 C 36 46 44 40 43 26")), "a8602c", fat=8, low="743a1c"); s.put(T(box(20, 53, 80, 68, 3)), "7a3f20", fat=5); s.put(T(box(20, 68, 80, 77, 2)), RED, fat=3); s.put(box(6, 80, 94, 98, 3, -2), "fff6e2", fat=3); [s.flat(turn(box(15 + 15 * i, 85, 23 + 15 * i, 93, 1), -12), RED) for i in range(5)]
@icon("pasquale", 2, "swirl")
def _(s): s.put([tape("M 62 70 C 84 78 74 96 98 98", 15)], RED, fat=5, low="b01424"); s.put(oval(46, 46, 38), "ff4a3a", fat=9, cut=oval(46, 46, 12), low="c01c2a"); [s.flat(tape(np.array([[46 + r * np.cos(a), 46 + r * np.sin(a)] for a in np.linspace(o, o + 5.2, 50)]), 1.8), "8a0e1e", .75) for r, o in ((19, 0), (25.5, 2), (32, 4))]; s.put(oval(46, 46, 12), "3a3560", ink=0, fat=4, cut=oval(46, 46, 6))
@icon("pasquale", 3, "rays")
def _(s): T = lambda p: turn(p, -7, (50, 50)); s.put(T(box(22, 14, 76, 88, 2)), "fff1cf", fat=3, low="e8cc98"); s.put(T(box(14, 6, 84, 20, 7)), "ffe2ac", fat=6); s.put(T(box(14, 82, 84, 96, 7)), "ffe2ac", fat=6); [s.flat(T(tape(f"M 30 {30 + 9 * i} L {[66, 62, 67, 50, 58][i]} {30 + 9 * i}", 2.8)), "5a4a78") for i in range(5)]; s.put(path("M 98 4 C 76 12 62 34 56 62 L 60 62 C 78 54 94 32 98 4"), "e8ecff", fat=6); s.flat(tape("M 94 10 C 80 26 66 44 54 70", 2), "7f86c8")
@icon("carmela", 0, "speed")
def _(s): [s.swoosh(f"M {-4 + 6 * i} {92 + 2 * i} C 18 {74 + 6 * i} 28 {60 + 9 * i} {42 + 5 * i} {50 + 11 * i}", 9, ["ffffff", "ffef6a", "ffffff"][i], .95, 1.3) for i in range(3)]; ball(s, 62, 38, 32, 14)
@icon("carmela", 1, "rays", (56, 30))
def _(s): ball(s, 58, 28, 24, 0); s.put(path("M 4 52 L 30 48 C 34 62 40 68 56 68 C 76 68 88 74 88 88 L 88 92 L 14 92 C 4 80 2 66 4 52"), "2c3350", fat=9); [s.flat(turn(box(32 + 9 * i, 70, 36 + 9 * i, 82, 1), -28), "ffffff") for i in range(3)]; s.put(box(12, 90, 90, 97, 3), "f03a2a", fat=3); s.swoosh("M 88 56 C 96 40 94 24 86 14", 5)
@icon("carmela", 2, "swirl")
def _(s): ball(s, 44, 68, 24, 20); s.put([tape("M 8 48 C 18 10 60 2 76 34", 11), path("M 60 36 L 96 28 L 82 60 L 60 36")], "ffdf2e", fat=5, shine=.6); [s.put(oval(x, y, r), "d8f7b0", fat=r, ink=1.5) for x, y, r in ((14, 88, 6), (6, 76, 4))]
@icon("carmela", 3, "rays", (50, 100))
def _(s): [s.swoosh(f"M 50 104 C {50 + (x - 50) * .3} 80 {50 + (x - 50) * .7} 60 {x} {y}", 9, "fff7b8", .85, 1) for x, y in ((12, 44), (30, 26), (70, 26), (88, 44), (50, 20))]; [ball(s, x, y, r, d) for x, y, r, d in ((12, 46, 14, 0), (88, 46, 14, 30), (29, 28, 16, 50), (71, 28, 16, 10), (50, 26, 22, 0))]
def rocket(s, x, y, k, c, deg=0):
    T = lambda p: turn(p * k, deg, (0, 0), 1, (x, y)); s.put(T(tape("M 0 20 L 0 52", 3)), PALE, fat=1.5, ink=1.6); s.put(T(box(-8, -14, 8, 24, 2)), c, fat=8, shine=.6); s.put(T(path("M -11 -12 L 0 -36 L 11 -12 L -11 -12")), "fff6e0", fat=5); s.flat(T(box(-8, 6, 8, 11, 0)), GOLD)
@icon("gaetano", 0, "rays", (50, 30))
def _(s): [rocket(s, x, y, 1.05, c, d) for x, y, c, d in ((26, 36, RED, -14), (74, 36, "35c060", 14), (50, 30, BLUE, 0))]; T = lambda p: turn(p, -4); s.put(T(box(10, 52, 90, 96, 3)), "c47a34", fat=6); [s.flat(T(box(11, y, 89, y + 1.8, 0)), "7a4418", .9) for y in (66, 81)]; s.put(T(star(50, 74, 15, 7, 5)), RED, fat=4, ink=1.8); [s.flat(T(oval(x, y, 1.6)), "4a2810") for x in (15, 85) for y in (59, 74, 89)]
@icon("gaetano", 1, "rings", (46, 70))
def _(s): s.put(tape("M 62 -4 C 66 6 58 10 60 18", 2.4), "fff6e0", fat=1.2); s.put([tape("M 60 26 L 60 62 C 60 98 20 96 20 66", 9, 9, 7), path("M 10 72 L 20 44 L 34 66 L 25 62 L 20 74 L 10 72")], STEEL, fat=4.4, shine=.9, low="93a6c8"); s.put(oval(60, 22, 9), STEEL, cut=oval(60, 22, 4), fat=3); s.put(oval(42, 88, 13, 8, 16), "ff8a7a", fat=6); s.swoosh("M 74 88 C 92 74 94 50 86 32", 5, "fff4c0")
@icon("gaetano", 2, "speed")
def _(s): s.put(path("M -4 78 C 10 34 44 6 78 18 C 96 26 98 46 84 52 C 86 40 74 34 66 42 C 56 54 74 74 104 72 L 104 104 L -4 104 L -4 78"), "36a4ff", fat=13, low="1358b8", shine=.6); [s.flat(tape(d, .4, w, .3), "e8fbff", .95) for d, w in (("M 8 74 C 22 40 48 20 74 26", 4.5), ("M 22 84 C 32 60 44 46 58 40", 3.5), ("M 40 92 C 46 78 54 72 62 72", 3))]; [s.put(oval(x, y, r), "ffffff", fat=r, ink=1.5) for x, y, r in ((88, 14, 5), (96, 30, 3.4), (60, 8, 3.4), (84, 60, 4))]
@icon("gaetano", 3, "plain")
def _(s):
    s.mix(sm(yy, 0, 100) * .35, "0a1440")
    for n, r0, r1, c, w, o in ((16, 9, 45, "ff4a3a", 4.6, 0), (16, 7, 34, "ffd23a", 4.4, 11), (10, 3, 20, "ffffff", 4, 5)): sparks(s, 50, 46, r0, r1, n, c, w, o); [s.glow(oval(50 + r1 * np.cos(a), 46 + r1 * np.sin(a), 2.4), c, 2, 1) or s.flat(oval(50 + r1 * np.cos(a), 46 + r1 * np.sin(a), 2.6), "fffbe0") for a in np.radians(o + np.arange(n) * 360 / n)]
    s.glow(oval(50, 46, 9), "fff2c0", 9, 1); s.put(path("M -4 92 C 20 84 34 94 50 90 C 66 86 80 94 104 88 L 104 104 L -4 104 L -4 92"), "1a4a9a", fat=4)
@icon("rosaria", 0, "speed")
def _(s): s.put(path("M 4 60 C 18 58 26 50 34 40 C 40 26 50 24 54 10 C 58 24 66 24 80 12 C 76 28 82 34 96 36 C 84 44 84 52 94 64 C 80 60 74 66 74 82 C 66 70 56 70 46 82 C 46 72 36 68 4 60"), "7a3a18", fat=9, shine=.9, low="4a1e10"); s.flat(tape("M 24 57 C 40 50 46 38 58 34", .5, 5, .4), "d08a4c", .9); [s.put(oval(x, y, r), "7a3a18", fat=r, shine=.9, ink=1.8) for x, y, r in ((88, 84, 6), (20, 34, 5), (94, 18, 4), (60, 92, 4))]; [s.swoosh(f"M {44 + 18 * i} 24 C {36 + 18 * i} 16 {52 + 18 * i} 10 {42 + 18 * i} 0", 4, "fff0dc", .7, 0) for i in range(2)]
def heart(s, x, y, k, c="ff3f62"): m = s.put(path("M 0 20 C -30 0 -24 -22 -10 -21 C -4 -21 0 -16 0 -12 C 0 -16 4 -21 10 -21 C 24 -22 30 0 0 20") * k + [x, y], c, fat=11 * k, shine=.7); s.flat(oval(x - 11 * k, y - 11 * k, 5 * k, 3 * k, -40), "ffd8e0", .9, m)
@icon("rosaria", 1, "rays", (50, 34))
def _(s): cup(s, 47, 68, 1.35, saucer=True); s.glow(oval(50, 28, 14), "ff7a90", 8, .7); heart(s, 48, 28, 1.15)
@icon("rosaria", 2, "rings")
def _(s): cup(s, 47, 74, 1.25); [s.put(oval(x, y, a, b), "fffaf0", fat=b * .9, ink=0 if i else 2.4) for i, (x, y, a, b) in enumerate(((47, 56, 27, 12), (47, 44, 21, 11), (49, 32, 14, 9)))]; s.put(path("M 40 28 C 40 18 52 16 50 4 C 62 12 62 24 58 30 L 40 28"), "fffaf0", fat=6, ink=0); [s.flat(oval(x, y, 1.7), "8a4a20") for x, y in ((36, 52), (52, 48), (44, 38), (60, 56), (54, 28), (47, 60))]; s.swoosh("M 12 70 C 4 40 16 14 40 6", 5, "fff4e0"); s.swoosh("M 88 30 C 94 42 94 52 92 60", 5, "fff4e0")
@icon("rosaria", 3, "rays")
def _(s): s.put(oval(50, 58, 46, 34), "c8d4e8", fat=7, low="8898b8"); s.put(oval(50, 56, 38, 27), "a8b8d4", ink=0, fat=4); [cup(s, x, y, k, c) for x, y, k, c in ((50, 34, .78, "fff6ea"), (28, 60, .78, "ff8a78"), (70, 62, .78, "6fdcc0"))]; [s.swoosh(f"M {x} {y} C {x - 6} {y - 7} {x + 6} {y - 11} {x - 1} {y - 19}", 3.4, "fffaf0", .85, 0) for x, y in ((50, 20), (28, 46), (70, 48))]
@icon("pulcinella", 0, "speed")
def _(s): s.swoosh("M 6 30 C 30 2 66 0 92 22", 11); T = lambda p: turn(p, 40, (50, 50)); s.put(T(box(46, 44, 54, 112, 4)), WOOD, fat=4); s.put(T(path("M 20 22 L 80 22 C 80 60 20 60 20 22")), "6a7492", fat=12, shine=.9); s.put(T(oval(50, 22, 30, 9)), "aab6d0", fat=3); s.flat(T(oval(50, 22.6, 25, 6.4)), "e8461e"); s.flat(T(oval(44, 21.4, 11, 2.2)), "ffb060", .9)
@icon("pulcinella", 1, "rays")
def _(s):
    s.put(oval(50, 52, 42), "fff4e4", fat=20); m = s.put(path("M 9 48 C 12 4 88 4 91 48 C 78 60 64 54 58 60 C 56 72 44 72 42 60 C 36 54 22 60 9 48"), "20243a", ink=0, fat=9, shine=.9); [s.flat(tape(f"M {50 - z * 30} 46 C {50 - z * 26} 32 {50 - z * 16} 32 {50 - z * 11} 44", 5), "ffffff") for z in (1, -1)]; s.put(path("M 24 66 C 40 74 60 74 76 66 C 74 96 26 96 24 66"), "8a1020", ink=2, fat=4, shine=0); s.flat(path("M 27 68 C 40 75 60 75 73 68 L 71 74 C 60 80 40 80 29 74 L 27 68"), "ffffff"); s.flat(oval(50, 86, 12, 5), "ff6a6a")
    [s.put(path("M 0 -8 C 6 0 6 6 0 7 C -6 6 -6 0 0 -8") + [x, y], "6ad0ff", fat=4, ink=1.6) for x, y in ((8, 26), (93, 28))]
@icon("pulcinella", 2, "swirl")
def _(s): s.put(oval(50, 50, 40), RED, fat=6); m = s.put(oval(50, 50, 31), "fff3da", fat=6); [s.flat(turn(path("M 50 47 C 40 40 42 28 50 24 C 58 28 60 40 50 47"), 60 * i, (50, 50)), [GREEN, RED][i % 2]) for i in range(6)]; [s.put(oval(50 + 36 * np.cos(a), 50 + 36 * np.sin(a), 6.4), GOLD, fat=5, shine=.9, ink=1.8) for a in np.radians(np.arange(8) * 45 + 22)]; [s.swoosh(d, 5, "fff0d8") for d in ("M 3 34 C 0 46 0 58 4 68", "M 97 32 C 100 44 100 56 96 66")]
@icon("pulcinella", 3, "rays", (50, 44))
def _(s):
    [s.put(tape(np.array([[50 + z * 42, 0], [50 + z * 12, 38]]), 4, 4, 5), PALE, fat=2) or s.put(oval(50 + z * 12, 38, 7), CREAM, fat=5) for z in (1, -1)]
    s.put(path("M 12 48 L 16 88 C 30 98 70 98 84 88 L 88 48 L 12 48"), RED, fat=10, low="a81828"); [s.flat(tape(d, 2.6), "ffd23a") for d in ("M 14 56 L 30 90 L 42 58 L 52 94 L 62 58 L 72 90 L 86 56",)]; s.put(oval(50, 48, 40, 13), GOLD, fat=4); s.put(oval(50, 47, 34, 9.6), "fff3da", ink=0, fat=4); [s.flat(oval(50, 47, r, r * .28), "e0b880", .7) for r in (20,)]; s.flat(oval(50, 47, 15, 4.2), "fff3da"); [s.flat(star(x, y, 9, 2.8, 4), "ffffff") for x, y in ((38, 32), (63, 30))]
@icon("totonno", 0, "speed")
def _(s):
    s.swoosh("M 2 56 C 8 20 40 0 78 8", 12); T = lambda p: turn(p, -42, (50, 52)); s.put(T(box(-12, 36, 86, 68, 14)), "d8303a", fat=14, low="8a1230"); [s.put(T(box(x, 34.6, x + 7, 69.4, 3)), GOLD, fat=4, ink=1.6) for x in (14, 56)]; e = T(np.array([[86, 52]]))[0]; s.put(oval(*e, 16.5, 9.4, 48), "ffb04a", fat=3)
    s.flat(tape(np.array([[e[0] + (3 + 2.0 * a) * .9 * np.cos(a * 1.0 + 1) * 1.0, e[1] + (3 + 2.0 * a) * .62 * np.sin(a + 1)] for a in np.linspace(0, 5.6, 40)]), 2), "a81c30"); [s.put(oval(x, y, r), "c8b8a0", fat=r, ink=1.4) for x, y, r in ((90, 60, 5), (78, 80, 6), (94, 80, 3.5))]
def piano(s, T, c="a8481f"):
    s.put(T(box(10, 12, 90, 80, 3)), c, fat=6, low="6a2412"); s.put(T(box(5, 6, 95, 16, 3)), "c8622c", fat=4); [s.put(T(box(x, 24, x + 30, 46, 2)), "c8622c", fat=3, ink=1.4, drop=False) for x in (16, 54)]; s.put(T(box(4, 54, 96, 72, 3)), "fffaf0", fat=3); [s.flat(T(box(9 + i * 11.6, 55, 9.9 + i * 11.6, 71, 0)), "8a90a8") for i in range(8)]; [s.flat(T(box(16 + i * 11.6, 54, 22.4 + i * 11.6, 64, .8)), "1c2036") for i in (0, 1, 3, 4, 5)]
@icon("totonno", 1, "rings")
def _(s): piano(s, lambda p: turn(p, 0, (50, 50), .98, (0, 7))); s.put(path("M 50 26 L 70 33 C 70 56 62 66 50 72 C 38 66 30 56 30 33 L 50 26"), "ffd23a", fat=6, shine=.8); s.put(path("M 50 33 L 63 38 C 63 54 58 60 50 65 C 42 60 37 54 37 38 L 50 33"), "3f8df0", ink=0, fat=5)
@icon("totonno", 2, "speed")
def _(s): s.put(path("M -4 40 L 24 40 L 24 60 L 50 60 L 50 80 L 78 80 L 78 104 L -4 104 L -4 40"), "d8c4a4", fat=5, low="9a8468"); s.put(turn(box(38, 12, 82, 50, 3), 26), "b0522a", fat=6, low="74301a"); [s.put(turn(box(x, 18, x + 15, 32, 1.5), 26, (60, 31)), "d87a44", fat=3, ink=1.4, drop=False) for x in (43, 62)]; [s.flat(turn(oval(x, 40, 2), 26, (60, 31)), GOLD) for x in (50, 70)]; [s.swoosh(f"M {8 + 16 * i} {2 - 2 * i} L {26 + 13 * i} {22 - 5 * i}", 5, "ffffff", .95, 1.2) for i in range(3)]; [s.flat(star(x, y, r, r * .4, 6), "ffe86a") for x, y, r in ((66, 72, 9), (92, 70, 6))]
@icon("totonno", 3, "rays", (50, 96))
def _(s): piano(s, lambda p: turn(p, -15, (50, 50), .84, (0, -4))); [s.swoosh(f"M {x} -2 L {x + 2} {y}", 5, "ffffff", .95, 1.2) for x, y in ((8, 26), (94, 16))]; s.flat(star(50, 100, 44, 22, 15, 5) * [1, .42] + [0, 57], "ffe86a"); s.flat(star(50, 100, 28, 15, 15, 5) * [1, .42] + [0, 57], "ffffff"); note(s, 14, 72, .5, "ffd23a", -16); note(s, 88, 66, .5, "ffd23a", 14)
def key(s, x, y, k, c, deg): T = lambda p: turn(p * k, deg, (0, 0), 1, (x, y)); s.put([T(oval(-16, 0, 14)), T(box(-4, -3.8, 38, 3.8, 2)), T(box(22, 0, 28, 14, 1)), T(box(32, 0, 38, 17, 1))], c, cut=T(oval(-16, 0, 6.5)), fat=4, shine=.8)
@icon("munaciello", 0, "speed")
def _(s): key(s, 50, 34, 1.25, STEEL, -36); key(s, 54, 72, 1.15, "ff9a5a", 28); key(s, 48, 54, 1.35, GOLD, -4); s.put(oval(20, 54, 15), "e0e8f8", cut=oval(20, 54, 10.5), fat=2.4); [s.swoosh(f"M -2 {22 + 62 * i} L 18 {22 + 58 * i}", 5, "f0e4ff", .95, 1.2) for i in range(2)]
@icon("munaciello", 1, "plain")
def _(s): [s.put(oval(x, 30, 8, 9), "ffe23a", fat=6, shine=.9) or s.flat(oval(x + 2, 31, 2.4, 6), "2a0c3c") for x in (56, 80)]; [s.put(tape(d, .8, w, w * .8), "eadcff", fat=3, shine=.7) for d, w in (("M -2 40 C 20 34 34 40 42 34 C 54 24 38 10 32 22", 7), ("M 0 62 C 30 56 60 64 78 58 C 100 50 84 32 74 44", 9), ("M 4 82 C 24 78 40 84 54 80 C 72 76 72 94 58 92", 7))]; s.glow(oval(68, 30, 12), "ffe23a", 8, .5)
@icon("munaciello", 2, "plain")
def _(s):
    for r in range(7): [s.put(box(-14 + 30 * i + 15 * (r % 2), -1 + 15 * r, 14 + 30 * i + 15 * (r % 2), 12 + 15 * r, 1.5), ["d0583a", "b8442e", "e06a44"][(i * 2 + r) % 3], fat=3, ink=0) for i in range(5)]
    s.flat(star(50, 52, 44, 26, 11, 12), "14081e"); s.glow(oval(50, 54, 18), "a05cff", 9, .9); s.put(path("M 50 16 C 26 26 26 56 30 84 L 70 84 C 74 56 74 26 50 16"), "7a4a2c", fat=11, low="4a2818"); s.flat(oval(50, 50, 14, 17), "1c0c18"); [s.glow(oval(x, 49, 4), "ffe23a", 4, 1) or s.flat(oval(x, 49, 3.8, 5), "ffe95a") for x in (44, 56)]
@icon("munaciello", 3, "swirl")
def _(s):
    s.swoosh("M 88 16 C 104 54 70 100 30 90", 7, "ecd8ff"); s.swoosh("M 12 84 C -6 44 30 -2 70 10", 7, "ecd8ff"); T = lambda p: turn(p, -20, (27, 32)); s.put([T(box(14, 6, 19, 58, 1.5)), T(box(36, 30, 41, 58, 1.5)), T(box(14, 28, 41, 35, 1.5)), T(box(14, 6, 38, 13, 2))], "c47a34", fat=3); s.put(oval(72, 28, 19), "ffffff", fat=5); s.put(oval(72, 28, 12), "8ab8ff", ink=0, fat=3); s.put(oval(72, 28, 9), "ffffff", ink=0, fat=3); pan(s, 32, 76, 16, -30); s.put([turn(oval(80, 62, 7, 9), 24, (76, 74)), turn(box(77.6, 68, 82.4, 96, 2), 24, (76, 74))], STEEL, fat=3, shine=.9); s.glow(oval(50, 50, 7), "c89aff", 8, .8)
@icon("assunta", 0, "rays", (50, 90))
def _(s):
    for d, x, f in ((-26, -24, 0), (26, 24, 2), (0, 0, 1)):
        T = lambda p: turn(p, d, (50, 110)); s.put(T(box(30, 12, 70, 74, 4)), "fff6e2", fat=3)
        if f == 0: s.put(T(oval(50, 43, 13)), GOLD, fat=5, ink=1.8); s.flat(T(star(50, 43, 8, 4, 8)), "c8781a")
        if f == 1: h = T(np.array([[50, 43]]))[0]; heart(s, *h, .82)
        if f == 2: [s.put(turn(T(box(47, 26, 53, 60, 2)), z, T(np.array([[50, 43]]))[0]), BLUE, fat=3, ink=1.6) for z in (28, -28)]
@icon("assunta", 1, "speed")
def _(s): T = lambda p: turn(p, 128, (38, 30)); s.put(T(path("M 24 22 L 52 22 L 58 62 L 18 62 L 24 22")), "e8f2ff", fat=8, shine=.8, low="b0c4e4"); s.put(T(path("M 24 24 L 26 12 C 30 4 46 4 50 12 L 52 24 L 24 24")), STEEL, fat=5); g = np.random.default_rng(3); [s.put(turn(box(-r, -r, r, r, .6), a, (0, 0), 1, (54 + u * 30 + v * 8, 44 + u * 34 + v * 10)), "ffffff", fat=2, ink=1.2, drop=False) for u, v, r, a in zip(np.linspace(0, .95, 17), g.uniform(-1, 1, 17), g.uniform(1.6, 3.2, 17), g.uniform(0, 90, 17))]; s.put(path("M 36 100 C 52 82 76 76 104 88 L 104 104 L 36 104 L 36 100"), "ffffff", fat=7)
@icon("assunta", 2, "rings")
def _(s):
    sparks(s, 50, 50, 41, 54, 12, "ffd0ff", 4, 8); s.put(box(30, 74, 72, 104, 3), "7a1fa8", fat=5); s.put(box(27, 72, 75, 80, 3), GOLD, fat=3); s.put([box(28, 8, 40, 56, 6), box(62, 14, 73, 56, 5.5)], "f0b07c", fat=6); s.put(path("M 28 46 C 28 40 73 40 73 48 L 71 74 C 60 80 40 80 32 74 C 28 66 28 56 28 46"), "f0b07c", fat=9); [s.put(box(x, 38, x + 11.5, 62, 5.5), "ffc490", fat=5, ink=1.8, drop=False) for x in (39.5, 51)]; s.put(tape("M 28 62 C 34 70 46 70 60 58", 11), "ffc490", fat=5, ink=1.8, drop=False)
@icon("assunta", 3, "rays")
def _(s): sparks(s, 50, 50, 34, 56, 16, "ffd84a", 6, 4); horn(s, 52, 52, 1.28, 4)
@icon("mimi", 0, "speed")
def _(s): s.put(tape("M -4 60 C 14 40 24 78 40 54 C 48 42 52 46 58 44", 5), "f0dca0", fat=2.4, shine=.8); s.flat(star(64, 42, 38, 9, 8, 10), "ffd84a"); s.glow(oval(64, 42, 12), "fff2a0", 7, 1); s.flat(star(64, 42, 24, 7, 8, 32), "ffffff"); s.put(tape("M 70 40 C 80 34 78 20 98 14", 4, 4, 1.4), "f0dca0", fat=2, shine=.8); s.put(tape("M 70 46 C 84 50 82 66 98 72", 4, 4, 1.4), "f0dca0", fat=2, shine=.8)
@icon("mimi", 1, "rays", (50, 90))
def _(s):
    [leaf(s, 50, 38, l, d, "4cc84a") for l, d in ((38, -160), (38, -20), (42, -125), (42, -55), (40, -90))]; [s.put(oval(x, y, 6.4), "ff5a8a", fat=5, ink=1.6) or s.flat(oval(x, y, 2.2), "ffe86a") for x, y in ((28, 14), (70, 12), (50, 5))]
    T = lambda p: turn(p, 9, (50, 60)); s.put(T(path("M 28 48 L 72 48 L 65 90 L 35 90 L 28 48")), "e8703a", fat=9, low="a83e20"); s.put(T(box(23, 38, 77, 52, 3)), "ff8a4c", fat=5); [s.swoosh(f"M {x} 2 L {x} 32", 5, "ffffff", .95, 1.2) for x in (8, 94)]
@icon("mimi", 2, "plain")
def _(s):
    s.put(box(18, 6, 82, 90, 3), "fff0d0", fat=4); s.put(box(26, 14, 74, 84, 1), "1c2a78", ink=0, fat=2, shine=0); s.put(oval(60, 32, 11), "fff2b0", ink=0, fat=5, cut=oval(65, 29, 10)); [s.flat(star(x, y, r, r * .3, 4), "ffffff") for x, y, r in ((38, 24, 4), (46, 50, 3), (34, 42, 2.4))]; [s.put(p, "2fb870", fat=4, low="127a58") for p in (path("M 0 8 L 24 14 L 24 84 L 0 94 L 0 8"), path("M 100 8 L 76 14 L 76 84 L 100 94 L 100 8"))]; [s.flat(tape(f"M {x} {y} L {x + 15} {y}", 2), "0c6a4c") for x in (4, 81) for y in range(24, 84, 9)]
    s.put(box(12, 84, 88, 96, 3), "fff0d0", fat=4); s.put([tape("M 42 66 C 52 44 74 46 80 66", 9), path("M 66 66 L 96 62 L 84 90 L 66 66")], "ffdf2e", fat=4)
@icon("mimi", 3, "rings", (30, 60))
def _(s): [s.flat(tape(f"M -2 {40 + 12 * i} C 30 {52 + 9 * i} 60 {20 + 13 * i} 102 {24 + 15 * i}", 1.7), "e0f6ff", .8) for i in range(5)]; note(s, 46, 54, 1.5, "ff5a6e", 6); note(s, 84, 34, .62, "ffd84a", 14); note(s, 14, 30, .5, "ffd84a", -12)
@icon("sasa", 0, "speed")
def _(s): s.put(path("M 28 74 C 36 58 40 46 50 38 C 48 24 60 26 66 8 C 70 22 78 22 94 14 C 86 26 88 36 98 42 C 86 44 82 52 86 66 C 76 58 68 58 60 62 C 50 66 42 74 36 82 L 28 74"), "ffe84a", fat=8, shine=1, low="ffb81e"); s.flat(tape("M 40 64 C 50 50 60 46 72 40", .4, 5, .4), "ffffff", .9); lemon(s, 18, 84, 22, -44); s.put(oval(31, 71, 15, 7, 45), "fff8c0", fat=3, ink=1.8); [s.put(oval(x, y, r), "ffe84a", fat=r, shine=1, ink=1.6) for x, y, r in ((92, 80, 5), (40, 20, 4.5), (76, 84, 3.4))]
@icon("sasa", 1, "rays", (50, 60))
def _(s):
    s.put(tape("M 40 60 L 28 0", 6), RED, fat=3); s.put(path("M 20 24 L 74 24 L 68 96 L 26 96 L 20 24"), "d8f6ff", fat=8, shine=.8); s.flat(path("M 24 40 L 71 40 L 66.6 92 L 27.8 92 L 24 40"), "ffe34a", .92); [s.put(turn(box(x - 8, y - 8, x + 8, y + 8, 2.4), d), "f2fcff", fat=4, shine=.9, ink=0) for x, y, d in ((37, 52, 14), (55, 58, -20), (42, 74, 30))]; s.flat(tape("M 28 34 L 31 86", 3), "ffffff", .75)
    s.put(oval(74, 28, 20), "ffd21e", fat=4); s.put(oval(74, 28, 16), "fffbd8", ink=0, fat=2); [s.flat(turn(path("M 74 26 L 69 16 C 72 13 76 13 79 16 L 74 26"), 60 * i, (74, 28)), "ffe34a") for i in range(6)]
@icon("sasa", 2, "swirl")
def _(s):
    s.put(tape("M 72 12 C 40 4 26 26 52 34 C 90 42 86 62 48 60 C 14 58 14 84 44 88 C 62 92 78 86 86 80", 6, 19, 5), "ffdc2e", fat=7, shine=.6, low="f0a81e"); s.flat(tape("M 58 13 C 42 12 36 24 54 29", 1, 4, .8), "fffbe0", .85); s.flat(tape("M 62 41 C 80 48 70 55 48 54", 1, 4, .8), "fffbe0", .85); s.flat(tape("M 28 72 C 28 80 42 83 54 84", 1, 4, .8), "fffbe0", .85)
    [s.put(star(x, y, r, r * .42, 5, d), "ffffff", fat=3, ink=1.6) for x, y, r, d in ((14, 20, 10, -80), (88, 26, 8, -60), (92, 60, 6, -100))]
@icon("sasa", 3, "rays")
def _(s): sparks(s, 50, 50, 38, 56, 14, "ffffff", 6); lemon(s, 50, 46, 31, -14); leaf(s, 78, 26, 20, -40); [s.put(path(d), RED, fat=3) for d in ("M 34 72 L 26 100 L 36 94 L 44 100 L 46 74 L 34 72", "M 50 74 L 54 100 L 62 94 L 70 100 L 60 72 L 50 74")]; s.put(star(48, 66, 17, 14.4, 14), "e8f0ff", fat=5, ink=2); s.put(path("M 44 60 L 50 56 L 53 56 L 53 76 L 47 76 L 47 63 L 44 64 L 44 60"), RED, ink=0, fat=2)
@icon("all", 0, "speed")
def _(s): s.put(box(30, 4, 84, 97, 3), "fff0d0", fat=4); s.glow(box(36, 10, 78, 96, 1), "ffe28a", 6, .8); s.flat(box(36, 10, 78, 96, 1), "ffeaa0"); s.put(path("M 36 10 L 58 20 L 58 104 L 36 96 L 36 10"), "2a9a6a", fat=4, low="136048"); [s.put(p, "36b87e", ink=1.4, fat=3, drop=False) for p in (path("M 40 20 L 54 26 L 54 52 L 40 48 L 40 20"), path("M 40 56 L 54 60 L 54 90 L 40 86 L 40 56"))]; s.put(oval(54.6, 56, 2.8), GOLD, fat=2, ink=1.2); [s.swoosh(f"M -2 {30 + 20 * i} L 26 {30 + 20 * i}", 6, "ffffff", .95, 1.2) for i in range(3)]
@icon("all", 1, "rays", (50, 30))
def _(s): cup(s, 46, 70, 1.32, saucer=True); s.glow(oval(50, 28, 12), "ffe23a", 8, .8); s.put(path("M 60 -2 L 32 32 L 47 34 L 38 58 L 70 24 L 54 22 L 66 -2 L 60 -2"), "ffdf2e", fat=5, shine=.7)
@icon("all", 2, "speed")
def _(s): s.swoosh("M 2 70 C 4 30 30 4 70 4", 11); T = lambda p: turn(p, -40, (50, 54)); s.put(T(path("M 0 50 C 2 38 34 40 50 40 C 80 34 104 42 104 56 C 104 70 80 74 50 68 C 34 68 0 66 0 50")), "e8b478", fat=7, low="b87a40"); s.put(T(path("M 46 40 C 60 24 104 30 104 56 C 100 74 60 78 46 68 C 54 58 54 50 46 40")), RED, fat=12, shine=.7, low="a81828"); [s.put(T(oval(80 + 9 * np.cos(a), 44 + 8 * np.sin(a), 6)), "ffffff", ink=0, fat=5) for a in np.linspace(0, 6.28, 6)]; [s.flat(tape(d, .4, 4, .3), "ffe86a") for d in ("M 18 88 L 4 98", "M 32 94 L 26 104", "M 10 76 L -4 80")]
# ---- toppings: the thing itself, large
@icon("top", 0, "rays")
def _(s): s.put(tape("M 72 20 C 76 10 84 10 88 4", 6, 5, 4), GREEN, fat=3); s.put(path("M 58 18 C 72 10 88 22 84 38 C 78 66 46 86 10 90 C 34 74 40 60 44 40 C 46 28 50 22 58 18"), RED, fat=12, shine=.9, low="b81428"); s.put(path("M 54 22 C 62 8 86 14 88 28 C 78 22 66 22 54 22"), "4cc84a", fat=5); s.flat(tape("M 58 32 C 56 50 46 64 34 74", .6, 5, .4), "ffc0a8", .85); fire(s, 84, 70, .55)
@icon("top", 1, "rings")
def _(s): s.put(path("M 12 46 C 10 18 90 14 90 46 C 90 58 84 60 82 70 C 80 84 74 84 73 70 C 72 62 64 62 63 72 C 62 96 52 96 51 74 C 50 62 41 62 40 70 C 39 82 32 82 30 68 C 28 58 12 58 12 46"), "fffaf0", fat=14, low="f2dcb0", shine=.7); s.flat(oval(36, 32, 13, 5, -18), "ffffff", .95); leaf(s, 56, 40, 24, 12)
@icon("top", 2, "swirl")
def _(s):
    for y, d, c in ((34, -16, "6aa4d8"), (64, -16, "4a84c0")): T = lambda p: turn(p, d, (50, y)); s.put([T(path("M 6 0 C 24 -17 58 -15 80 0 C 58 15 24 17 6 0") + [0, y]), T(path("M 74 0 L 97 -13 L 91 0 L 97 13 L 74 0") + [0, y])], c, fat=8, low="cfe4f4", shine=.9); s.flat(T(oval(18, y - 2, 3.4)), "ffffff"); s.flat(T(oval(17.6, y - 2, 1.8)), "0a0d1c"); s.flat(T(tape(f"M 28 {y - 7} C 31 {y} 30 {y + 4} 28 {y + 8}", 1.6)), "20406a", .8); s.flat(T(tape(f"M 34 {y - 5} C 50 {y - 8} 62 {y - 6} 74 {y - 1}", .4, 2.6, .3)), "ffffff", .8)
@icon("top", 3, "rings")
def _(s): s.put(path("M 46 6 L 56 6 C 54 18 58 26 66 34 C 92 44 96 88 50 92 C 4 88 8 44 34 34 C 44 26 48 18 46 6"), "fbf3ff", fat=15, low="d6bfe6", shine=.6); [s.flat(tape(d, .6, 2.6, .6), "b48ccc", .85) for d in ("M 48 26 C 34 40 26 64 36 88", "M 52 26 C 66 40 74 64 64 88", "M 50 24 L 50 90")]; [s.swoosh(d, 4, "e8ffb0", .8, 0) for d in ("M 12 32 C 4 24 16 18 8 8", "M 90 34 C 82 26 96 20 88 10")]
@icon("top", 4, "speed")
def _(s): T = lambda p: turn(p, 24, (50, 50)); s.put(T(box(41, 2, 57, 14, 2)), "c47a34", fat=4); s.put(T(path("M 42 12 L 56 12 L 56 28 C 72 36 74 44 74 54 L 74 90 C 74 96 24 96 24 90 L 24 54 C 24 44 26 36 42 28 L 42 12")), "b8c832", fat=13, shine=.9, low="7a8a18"); s.put(T(box(27, 54, 71, 80, 2)), CREAM, fat=3, ink=1.4, drop=False); s.put(T(oval(47, 66, 6.4, 8)), "6a8a1e", ink=0, fat=5); leaf(s, *T(np.array([[52, 60]]))[0], 14, -10); s.flat(T(tape("M 32 46 L 31 88", 3.4)), "f4ffb0", .75)
@icon("top", 5, "rays", (50, 70))
def _(s): s.put(path("M 4 74 C 2 20 98 20 96 74 C 86 90 74 70 64 80 C 56 88 44 88 36 80 C 26 70 14 90 4 74"), "f0a850", fat=17, low="b8602a", shine=.6); [s.put(oval(x, y, a, b, d), "8a4418", ink=0, fat=3, shine=.1) for x, y, a, b, d in ((28, 48, 7, 4, -30), (52, 38, 8, 4, 0), (74, 50, 6, 4, 30), (46, 60, 5, 3, 10))]; s.swoosh("M 14 38 C 26 18 48 12 66 16", 4, "fff4d0", .8, 0)
@icon("top", 6, "rings")
def _(s): leaf(s, 50, 62, 52, -150, "38b048"); leaf(s, 50, 62, 52, -30, "38b048"); leaf(s, 50, 66, 62, -90, "56d05a"); s.put(tape("M 50 60 L 50 98", 6, 5, 4), "2a8a3a", fat=2.6); leaf(s, 50, 76, 26, 24, "56d05a"); leaf(s, 50, 76, 26, 156, "56d05a")
@icon("top", 7, "swirl")
def _(s): s.put(path("M 12 50 C 8 28 30 12 50 18 C 72 8 94 30 88 52 C 94 76 66 92 48 84 C 26 92 6 74 12 50"), "5e4032", fat=16, low="2e1c1a", shine=.5); g = np.random.default_rng(5); [s.put(oval(x, y, 3.6, 3), "7c5a46", ink=0, fat=3) for x, y in zip(g.uniform(22, 78, 20), g.uniform(26, 76, 20))]; m = s.put(oval(62, 62, 24, 20, -20), "f2dfc0", fat=3); [s.flat(tape(d, 1.8, 2.4, .5), "8a6448", .9, m) for d in ("M 42 60 C 52 52 60 66 72 54 C 78 48 82 56 88 52", "M 46 72 C 56 66 64 78 78 68", "M 54 48 C 58 54 66 48 70 44")]
@icon("top", 8, "rays")
def _(s):
    for x, y, k, d in ((36, 40, .84, -14), (58, 58, 1.0, 8)): T = lambda p: turn(p * k, d, (0, 0), 1, (x, y)); s.put(T(path("M -34 -22 C -14 -34 14 -34 34 -22 L 2 42 L -2 42 L -34 -22")), "ffc84a", fat=5, low="f0a030"); s.put(T(path("M -38 -20 C -16 -36 16 -36 38 -20 C 38 -10 30 -10 28 -14 C 12 -22 -12 -22 -28 -14 C -30 -10 -38 -10 -38 -20")), CRUST, fat=6); [s.put(T(oval(a, b, 7)), RED, fat=4, ink=1.4, drop=False) for a, b in ((-12, -6), (12, -4), (0, 14))]
    s.put(oval(84, 18, 15), RED, fat=6); s.put(path("M 76 13 C 78 5 92 6 91 15 C 91 20 85 22 83 25 L 92 25 L 92 30 L 75 30 L 75 25 C 78 20 85 18 85 14 C 85 11 81 12 81 15 L 76 13"), "ffffff", ink=0, fat=2)
HEROES = "gennaro concetta nunzia ciuccio fiammetta pasquale carmela gaetano rosaria pulcinella totonno munaciello assunta mimi sasa signal ngubu pelejo bufeo kapi".split()          # in the order of Heroes.DB
def one(k):
    if k[0] == "item": from icon_items import I; f, bg, how, at = I[k[1]]; n = len(k[1])
    elif k[0] == "cast": from icon_cast import CAST; f, bg, how, at = CAST[k[1:]]; n = k[2]
    elif k[0] in ("signal", "ngubu", "pelejo", "bufeo", "kapi"): from icon_cast import CAST; f, bg, how, at = CAST[k]; n = k[1]
    else: f, how, at = D[k]; bg = C[k[0]]; n = k[1]
    s = Icon(*bg, how, at, seed=sum(map(ord, k[1] if k[0] == "cast" else k[0])) + n); f(s); return k, s.done()
def main(out):
    items = re.findall(r'^\t"(\w+)": \{"name"', open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../data/items.gd")).read(), re.M)
    cast = [("cast", k, n) for k in json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../data/cast.json"))) for n in range(4)]; todo = list(D) + [(h, n) for h in ("signal", "ngubu", "pelejo", "bufeo", "kapi") for n in range(4)] + [("item", i) for i in items] + cast
    with ProcessPoolExecutor(6) as ex: P = dict(ex.map(one, todo, chunksize=2))
    def sheet(name, keys, kind="png"):
        im = np.zeros(((len(keys) + 7) // 8 * N, 8 * N, 3), np.uint8)
        for i, k in enumerate(keys): im[i // 8 * N:i // 8 * N + N, i % 8 * N:i % 8 * N + N] = P[k]
        cv2.imwrite(f"{out}/{name}.{kind}", im, [cv2.IMWRITE_WEBP_QUALITY, 92] if kind == "webp" else [])
    sheet("abilities", [(k, n) for k in HEROES for n in range(4)] + [("all", n) for n in range(3)]); sheet("toppings", [("top", n) for n in range(9)]); sheet("items", [("item", i) for i in items]); sheet("cast/abilities", cast, "webp")
if __name__ == "__main__": sys.modules["make_icons"] = sys.modules["__main__"]; main(sys.argv[1])
