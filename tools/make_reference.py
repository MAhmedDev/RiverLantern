"""Reference pictures from which a hero is modelled (CLAUDE.md, "Reference pictures"): review/reference/<hero>/front.png, side.png, back.png, and one picture for
each thing the hero holds. Flat views at one scale, soles on one line, hands empty, on one colour the hero does not wear. In side.png the hero faces right.
uv run --with numpy --with opencv-python-headless python tools/make_reference.py [hero ...]"""
import os, sys
import cast_lib, icon_lib as L
from cast_lib import *
W, H, TALL = (1200, 1500, 1.25) if "DRAFT" not in os.environ else (400, 500, 1.25)            # the same frame for every view: 100 units wide, 125 high, soles at y = 118
VIEWS, GROUND = {}, dict(ngubu="58b46e", pelejo="6aa8e8", bufeo="4aa872")
def view(hero, name):
    def deco(f): VIEWS.setdefault(hero, {})[name] = f; return f
    return deco
class Plain(Icon):
    def __init__(s, c): super().__init__(c, c, "plain"); s.c = np.broadcast_to(rgb(c), s.c.shape).copy()
    def put(s, *a, **k): k["drop"] = False; k.setdefault("shine", .15); return super().put(*a, **k)       # nothing casts a shadow here
    def done(s): return (cv2.resize(np.clip(s.c, 0, 1), (W, H), interpolation=cv2.INTER_AREA) * 255 + .5).astype(np.uint8)

# ---------------------------------------------------------------- Ngubu, who is his own ferry: a hippo with a captain's cap and tyres for fenders
HIDE, LO, PALE_, PK, NAIL, ROPE, HOLE, GOLD = "8a86a8", "6a6890", "b8a8bc", "f0a0a8", "f0e4d8", "e8c890", "3a3458", "ffc93c"
def tyre_(s, x, y, a=10.4):
    b = 10.4; s.put(oval(x, y, a, b), "2c2c40", fat=4.4 * a / b, cut=oval(x, y, 4.8 * a / b, 4.8), shine=.4)
    [s.flat(tape(pts(*[(x + a / b * r * np.cos(t), y + r * np.sin(t)) for r in (8.6, 10)]), 1), "5a5a78", .9) for t in np.arange(0, 6.2, .52)]; s.put(limb((x, y - 9), (x, y - 13.5), w=(3 * max(a / b, .6),) * 3), ROPE, fat=1.4, ink=1)
def rope(s, x0, x1, dip):
    n = np.linspace(0, 1, 9); up = smooth(*[(x0 + (x1 - x0) * t, 78 + dip * np.sin(np.pi * t)) for t in n], closed=False); s.put(np.vstack([up, up[::-1] + (0, 4.6)]), ROPE, fat=2.2, ink=1.2)
    [s.flat(tape(pts((x, 78.4 + dip * np.sin(np.pi * (x - x0) / (x1 - x0))), (x + 2.2, 82.2 + dip * np.sin(np.pi * (x + 2.2 - x0) / (x1 - x0)))), .8), "8a6a34", .8) for x in np.arange(x0 + 3, x1 - 3, 5)]
def foot(s, x, wide, nails): s.put(smooth((x - wide, 100), (x + wide, 100), (x + wide * 1.06, 114), (x + wide * .9, 118), (x - wide * .9, 118), (x - wide * 1.06, 114)), HIDE, fat=7, low=LO); [s.put(oval(x + d, 115.6, 2.9, 2.4), NAIL, fat=2, ink=1) for d in nails]
def arm(s, k, nails=True, thumb=1):
    """k: 1 for the arm on the right of the picture. Straight, 40 degrees off the body, palm to the thigh."""
    X = lambda x: 50 + k * (x - 50); s.put(limb((X(69), 63), (X(83), 77), (X(91), 88), w=(18, 15.5, 13)), HIDE, fat=7, low=LO); s.put(smooth((X(86), 84), (X(94), 80), (X(99), 88), (X(98), 97), (X(91), 98.5), (X(86), 92)), HIDE, fat=5, low=LO, ink=1.3)
    s.put(limb((X(88), 86), (X(85.4), 91), (X(86.4), 95), w=(4.4, 4.2, 3.6)), HIDE, fat=2, ink=1)
    if nails: [s.put(oval(X(91.4 + 2.9 * i), 97.6 - .5 * i, 1.7, 1.9), NAIL, fat=1.4, ink=.8) for i in range(3)]
def cap(s, x, w, badge=None, peak=0):
    """w: half its width; peak: how far the visor stands out to the right"""
    s.put(smooth((x - w * .86, 17), (x - w, 10), (x - w * .5, 7), (x, 6.4), (x + w * .5, 7), (x + w, 10), (x + w * .86, 17), (x, 19)), "fffaf0", fat=5, low="e4e0ee"); s.put(smooth((x - w * .92, 15.6), (x, 17.4), (x + w * .92, 15.6), (x + w * .94, 20.4), (x, 22.6), (x - w * .94, 20.4)), "24407a", fat=2.4, ink=1.1)
    if peak: s.put(smooth((x + w * .70, 18.6), (x + w + peak, 21.6), (x + w + peak * .9, 23.4), (x + w * .66, 22.6)), "1a2c58", fat=1.6, ink=1.1)
    if badge is not None: s.put(oval(badge, 18.6, 2.5), GOLD, fat=2, ink=.8)

@view("ngubu", "front")
def _(s):
    [foot(s, x, 9.6, (-6, 0, 6)) for x in (35, 65)]; [arm(s, k) for k in (-1, 1)]
    s.put(smooth((27, 58), (50, 52), (73, 58), (83, 76), (82, 95), (68, 106), (50, 108), (32, 106), (18, 95), (17, 76)), HIDE, fat=24, low=LO); s.flat(smooth((34, 72), (50, 69), (66, 72), (71, 90), (60, 103.5), (40, 103.5), (29, 90)), PALE_, .8, s.last)
    rope(s, 17.4, 82.6, 6); tyre_(s, 24.5, 94, 7.4); tyre_(s, 75.5, 94, 7.4); tyre_(s, 50, 97)
    [s.put(oval(x, 21, 5, 5.4), HIDE, fat=4) or s.flat(oval(x, 21.4, 2.6, 3), PK) for x in (29.5, 70.5)]; s.put(smooth((29, 34), (34, 22), (50, 18), (66, 22), (71, 34), (74, 46), (26, 46)), HIDE, fat=12)
    s.put(smooth((23, 56), (24, 49), (50, 48), (76, 49), (77, 56), (68, 65), (50, 67.5), (32, 65)), HIDE, fat=8, low=LO)      # the lower jaw, shut
    s.put(smooth((18, 47), (25, 39), (37, 37), (50, 39.5), (63, 37), (75, 39), (82, 47), (80, 56), (68, 58.4), (50, 56), (32, 58.4), (20, 56)), HIDE, fat=9)
    [s.put(oval(x, 44, 3.6, 2.6, d), HOLE, fat=2, ink=.9, shine=0) for x, d in ((34, -16), (66, 16))]; [s.flat(oval(x, y, .8), LO) for x, y in ((26, 50), (29, 52.4), (24, 47), (74, 50), (71, 52.4), (76, 47))]; [s.put(smooth((x - 1.6, 55.6), (x + 1.6, 55.6), (x + 1.2, 61), (x - 1.2, 61)), "fff6e0", fat=2, ink=1) for x in (37, 63)]
    [lids(s, eye(s, x, 30, 3.8, (0, .3), iris="6a3a1c"), x, 30, 3.8, HIDE, .28, 0, t) for x, t in ((40, 10), (60, -10))]; cap(s, 50, 15, 50)
    s.put(smooth((35.4, 20.2), (50, 22.4), (64.6, 20.2), (66, 23.4), (50, 26), (34, 23.4)), "1a2c58", fat=1.6, ink=1.1)

@view("ngubu", "side")
def _(s):
    s.put(limb((25, 84), (19.6, 88), (19.4, 93), w=(3.6, 3, 2.4)), HIDE, fat=1.6, ink=1.2); s.put(oval(19.4, 94.4, 2.3, 2.8), LO, fat=1.6, ink=1)      # the tail
    foot(s, 50, 10.4, (3.4, 8.6)); s.put(smooth((32, 60), (48, 54), (63, 58), (75, 72), (78, 88), (70, 103), (52, 107), (34, 104), (24, 92), (24, 74)), HIDE, fat=24, low=LO); s.flat(smooth((69, 66), (90, 66), (90, 104), (64, 104), (71, 90)), PALE_, .8, s.last)
    rope(s, 23.6, 77.4, 3); s.put(box(77.4, 86.6, 84.4, 107.4, 3.2), "2c2c40", fat=3); [s.flat(box(78.2, y, 83.6, y + .9, .3), "5a5a78", .9) for y in np.arange(89, 106, 2.6)]; s.put(limb((80, 88), (77.4, 81.6), w=(3, 3, 3)), ROPE, fat=1.4, ink=1); tyre_(s, 64.5, 94, 7.4)
    s.put(oval(40.5, 21, 3.6, 5.4, -14), HIDE, fat=4) or s.flat(oval(41.2, 21.4, 1.9, 3.2, -14), PK)
    s.put(smooth((36, 58), (33, 44), (35, 28), (44, 19.6), (56, 19), (66, 27), (72, 40), (70, 58), (54, 62)), HIDE, fat=12)
    s.put(smooth((50, 54), (66, 50), (88, 50), (91.4, 56), (84, 65), (66, 67.5), (48, 63)), HIDE, fat=8, low=LO); s.put(smooth((58, 46), (66, 39), (80, 37), (91, 40), (96, 48), (93, 56), (82, 58.4), (66, 57), (56, 54)), HIDE, fat=9)
    s.put(oval(86, 42.6, 3.4, 2.2, 24), HOLE, fat=2, ink=.9, shine=0); [s.flat(oval(x, y, .8), LO) for x, y in ((85, 51), (88.6, 49), (81.6, 52.6))]; s.put(smooth((84.4, 56.6), (87.6, 56), (87, 61.4), (84.8, 61.4)), "fff6e0", fat=2, ink=1)
    lids(s, eye(s, 61, 30, 3.3, (.5, .3), iris="6a3a1c"), 61, 30, 3.3, HIDE, .28, 0, 8); cap(s, 51, 14, None, 8); s.put(oval(64.4, 18.4, 1.2, 2.5), GOLD, fat=1.4, ink=.8)
    s.put(limb((46, 64), (45.4, 78), (47, 90), w=(18, 15.5, 13)), HIDE, fat=7, low=LO); s.put(smooth((40.6, 86), (53, 86), (54.6, 94), (51, 99), (43, 99), (39.6, 94)), HIDE, fat=5, low=LO, ink=1.3); s.put(limb((51, 88), (55, 92), (54.6, 96), w=(4.4, 4.2, 3.6)), HIDE, fat=2, ink=1); [s.put(oval(x, 98, 1.9, 1.8), NAIL, fat=1.4, ink=.8) for x in (43.4, 47, 50.6)]

@view("ngubu", "back")
def _(s):
    [tyre_(s, x, 94, 5.0) for x in (18.6, 81.4)]; [foot(s, x, 9.6, ()) for x in (35, 65)]; [arm(s, k) for k in (-1, 1)]
    s.put(smooth((27, 58), (50, 52), (73, 58), (83, 76), (82, 95), (68, 106), (50, 108), (32, 106), (18, 95), (17, 76)), HIDE, fat=24, low=LO); rope(s, 17.4, 82.6, 6); s.put([oval(50, 85.6, 3.4, 3), limb((50, 85), (45, 91), w=(3, 3, 2.4)), limb((50, 85), (55.4, 90), w=(3, 3, 2.4))], ROPE, fat=1.6, ink=1.1)
    s.put(limb((50, 89), (50.6, 95), (49.6, 100), w=(3.8, 3.2, 2.4)), HIDE, fat=1.6, ink=1.2); s.put(oval(49.6, 101.4, 2.6, 2.9), LO, fat=1.6, ink=1); [s.flat(tape(d, .4, 1.1, .4), LO, .8) for d in ("M 36 68 C 44 72 56 72 64 68", "M 40 62 C 46 65 54 65 60 62")]
    s.put(smooth((18, 47), (25, 40), (75, 40), (82, 47), (80, 56), (66, 60), (34, 60), (20, 56)), HIDE, fat=9, low=LO)      # the muzzle is wider than the head and shows from behind
    [s.put(oval(x, 21, 5, 5.4), HIDE, fat=4) for x in (29.5, 70.5)]; s.put(smooth((29, 34), (34, 22), (50, 18), (66, 22), (71, 34), (73, 50), (64, 61), (36, 61), (27, 50)), HIDE, fat=14, low=LO); cap(s, 50, 15)

@view("ngubu", "bird")
def _(s):
    s.put(smooth((24, 58), (34, 40), (52, 36), (62, 50), (82, 58), (64, 70), (38, 74)), "ffd24a", fat=12, low="f0a030"); s.put(smooth((44, 54), (60, 56), (74, 62), (58, 68), (44, 64)), "f0a030", fat=5, ink=1.4); s.put(pts((25, 46), (25, 57), (6, 53)), "f0442e", fat=5); s.put(oval(36, 49, 3), "140a10", ink=.6, fat=1); s.flat(oval(35.2, 48, 1), "ffffff")
    [s.put(limb((x, 73), (x - 1, 86), w=(2.2, 2.2, 2.2)), "8a4a20", ink=1.2, fat=1) or [s.put(limb((x - 1, 86), (x + d, 90), w=(1.8, 1.8, 1.5)), "8a4a20", ink=1, fat=1) for d in (-6, -1, 4)] for x in (45, 55)]
@view("ngubu", "pole")
def _(s): s.put(limb((50, 6), (50, 60), (50, 118), w=(3.8, 3.8, 3.6)), "e8b468", fat=1.8, ink=1.2); s.put(limb((50, 100), (50, 118), w=(4.8, 4.8, 4.6)), "b8bccc", fat=2, ink=1.2); [s.flat(tape(pts((49.2, y), (49.6, y + 9)), .5), "a87434", .7) for y in (14, 33, 52, 74)]
@view("ngubu", "ticket")
def _(s): s.put(box(16, 44, 84, 80, 4), "ffd84a", fat=3, cut=[oval(16, 62, 5), oval(84, 62, 5)]); [s.put(box(28, y, x, y + 4.4, 2), "a8541a", ink=0, fat=1) for y, x in ((53, 72), (62, 60), (71, 66))]

# ---------------------------------------------------------------- Pelejo, who delivers: a sloth with a crash helmet and a box on his back. Arms down to his knees, legs like an afterthought
FUR, FLO, PALEF, CLAW, HELM, BOX_, BUCK, RED = "a88662", "6a4e42", "f0dcb8", "fff0d0", "ffd62e", "f0442e", "39405a", "f03a2a"
def paw(s, x, k, side=False):
    """k: which way his toes point in the picture; seen from the side they all point to the right"""
    s.put(smooth((x - 7, 100), (x + 7, 100), (x + 8, 111), (x + 7, 117), (x - 7, 117), (x - 8, 111)), FUR, fat=6, low=FLO)
    [s.put(limb((x + d, y), (x + d * 1.16 + (3 if side else 0), y + 1.8), (x + d * 1.2 + (5.4 if side else 0), 118), w=(4, 3.2, 1.6)), CLAW, fat=1.6, ink=1) for d, y in (((6.4, 112.6), (2, 114.6)) if side else ((-5, 114.4), (0, 114.4), (5, 114.4)))]
def longarm(s, k, claws=True):
    X = lambda x: 50 + k * (x - 50); s.put(limb((X(66), 58), (X(80), 72), (X(87), 88), w=(15, 13.5, 11.5)), FUR, fat=6.5, low=FLO)
    [s.put(limb((X(84.4 + 3.6 * i), 92), (X(85.4 + 3.8 * i), 98.4), (X(84.6 + 3.5 * i), 104), w=(3.6, 3, 1.4)), CLAW, fat=1.6, ink=1) for i in range(3)]; s.put(oval(X(87.8), 90, 6.2, 5.6), FUR, fat=5, low=FLO, ink=1.2)
def moss(s, spots): [s.flat(smooth(*[(x + r * np.cos(a) * (1 + .2 * np.sin(3 * a)), y + r * .8 * np.sin(a)) for a in np.linspace(0, 6.0, 9)]), "7aa84a", .85, s.last) for x, y, r in spots]
def tufts(s, seed, x0, x1, y0, y1, n=60):
    g = np.random.default_rng(seed); [s.flat(tape(pts((x, y), (x + dx, y + 3.8)), .3, 1.0, .2), c, .5, s.last) for x, y, dx, c in zip(g.uniform(x0, x1, n), g.uniform(y0, y1, n), g.uniform(-1.4, 1.4, n), g.choice(["5a4038", "d0b088"], n))]
@view("pelejo", "front")
def _(s):
    s.put(box(25, 40, 75, 84, 4), BOX_, fat=5, low="a01c24"); [paw(s, x, 0) for x in (39, 61)]; [longarm(s, k) for k in (-1, 1)]
    s.put(smooth((32, 54), (50, 48), (68, 54), (75, 72), (72, 92), (60, 104), (40, 104), (28, 92), (25, 72)), FUR, fat=20, low=FLO); s.flat(smooth((39, 60), (50, 57), (61, 60), (65, 77), (59, 96), (50, 99), (41, 96), (35, 77)), PALEF, .9, s.last); tufts(s, 2, 27, 73, 54, 100); moss(s, ((30, 88, 3.4), (69, 92, 2.6)))
    [s.put(tape(d, 4.6), "ffd24a", fat=2, ink=1.1) for d in ("M 35 53 C 37 66 35 80 30 92", "M 65 53 C 63 66 65 80 70 92")]; [s.put(box(x - 3.6, 69, x + 3.6, 74.4, 1), BUCK, fat=1.4, ink=.8) for x in (36.4, 63.6)]
    s.put(smooth((26, 35), (31, 19), (50, 13), (69, 19), (74, 35), (67, 49), (50, 55), (33, 49)), FUR, fat=14, low=FLO); f = s.put(smooth((32, 35), (38, 27), (50, 29), (62, 27), (68, 35), (63, 46), (50, 51), (37, 46)), PALEF, fat=8, ink=.8, low="d8b890")
    [s.flat(smooth((50 + k * 5, 34), (50 + k * 11, 31), (50 + k * 18, 37), (50 + k * 18, 42), (50 + k * 12, 40)), "6a4438", .95, f) for k in (-1, 1)]; [lids(s, eye(s, x, 35.4, 3.6, (0, .3), iris="3a2214"), x, 35.4, 3.6, "8a5e4a", .5, 0, t) for x, t in ((40.4, 6), (59.6, -6))]
    s.put(smooth((45, 37), (50, 35.6), (55, 37), (54, 41), (50, 42.6), (46, 41)), "3a2430", fat=2.6, ink=.6, shine=.9); s.flat(tape("M 38 43 C 43 47.6 57 47.6 62 43", .8, 1.4, .8), "4a2428")
    s.put(smooth((25, 28), (30, 13), (50, 6.4), (70, 13), (75, 28), (62, 24), (50, 23), (38, 24)), HELM, fat=9, low="e08a14"); s.put(smooth((46, 6.8), (54, 6.8), (54.6, 23), (45.4, 23)), RED, fat=3, ink=.8); [s.put(limb((50 + k * 23.4, 28), (50 + k * 22, 43), (50 + k * 10, 53.6), w=(2, 2, 2)), BUCK, fat=1, ink=.7) for k in (-1, 1)]; s.put(box(44.6, 51.6, 55.4, 56, 1.6), BUCK, fat=1.6, ink=.8)
@view("pelejo", "side")
def _(s):
    s.put(box(8, 40, 32, 84, 4), BOX_, fat=5, low="a01c24"); s.put(box(10.4, 36.6, 30, 41.4, 1.6), "fffaf0", fat=2, ink=1); paw(s, 48, 1, True)
    s.put(smooth((36, 54), (49, 49), (60, 54), (68, 72), (68, 90), (60, 103), (42, 104), (32, 92), (30, 72)), FUR, fat=20, low=FLO); s.flat(smooth((61, 58), (80, 58), (80, 100), (58, 100), (63, 82)), PALEF, .9, s.last); tufts(s, 3, 32, 62, 54, 100); moss(s, ((40, 92, 3.2),))
    s.put(tape("M 35 54 C 46 47 59 51 60 64 C 60 78 48 86 33 84", 4.6), "ffd24a", fat=2, ink=1.1)
    s.put(smooth((29, 35), (32, 20), (47, 13), (61, 19), (67, 33), (69, 42), (62, 50), (46, 54), (33, 48)), FUR, fat=14, low=FLO); f = s.put(smooth((54, 28), (64, 28), (68, 34), (74, 39), (74, 45), (66, 50), (56, 49), (51, 40)), PALEF, fat=7, ink=.8, low="d8b890")
    s.flat(smooth((62, 32), (58, 31), (51, 38), (51, 43), (56, 41)), "6a4438", .95, f); lids(s, eye(s, 61, 35.4, 3.3, (.5, .3), iris="3a2214"), 61, 35.4, 3.3, "8a5e4a", .5, 0, 5); s.put(smooth((71, 36.4), (75.4, 37.4), (75.6, 41), (72, 42)), "3a2430", fat=2, ink=.6, shine=.9); s.flat(tape("M 73 45 C 69 47.6 65 47 62.6 44.6", .8, 1.2, .8), "4a2428")
    s.put(smooth((27, 30), (30, 14), (47, 6.4), (63, 12), (69, 27), (56, 26), (50, 32), (38, 34)), HELM, fat=9, low="e08a14"); s.put(tape("M 30 15 C 37 7.4 58 5.4 66 18", 3), RED, fat=2, ink=.8); s.put(limb((49, 31), (52, 44), (60, 53), w=(2, 2, 2)), BUCK, fat=1, ink=.7)
    s.put(limb((47, 59), (47, 74), (49, 89), w=(15, 13.5, 11.5)), FUR, fat=6.5, low=FLO); [s.put(limb((45.4 + 3.6 * i, 92), (47.4 + 3.6 * i, 98.4), (48 + 3.6 * i, 104), w=(3.6, 3, 1.4)), CLAW, fat=1.6, ink=1) for i in range(3)]; s.put(oval(49, 90, 6.4, 5.6), FUR, fat=5, low=FLO, ink=1.2)
@view("pelejo", "back")
def _(s):
    [paw(s, x, 0) for x in (39, 61)]; [longarm(s, k) for k in (-1, 1)]; s.put(smooth((32, 54), (50, 48), (68, 54), (75, 72), (72, 92), (60, 104), (40, 104), (28, 92), (25, 72)), FUR, fat=20, low=FLO); tufts(s, 4, 27, 73, 84, 101, 40); moss(s, ((34, 94, 3.6), (62, 97, 3), (70, 88, 2.4)))
    s.put(smooth((26, 35), (31, 19), (50, 13), (69, 19), (74, 35), (67, 49), (50, 55), (33, 49)), FUR, fat=14, low=FLO); s.put(smooth((25, 30), (30, 13), (50, 6.4), (70, 13), (75, 30), (68, 40), (50, 43), (32, 40)), HELM, fat=9, low="e08a14"); s.put(smooth((46, 6.8), (54, 6.8), (54.6, 42.4), (45.4, 42.4)), RED, fat=3, ink=.8)
    s.put(box(25, 40, 75, 84, 4), BOX_, fat=5, low="a01c24"); s.put(box(26.4, 36.8, 73.6, 43, 1.6), "fffaf0", fat=2, ink=1); s.put(oval(50, 63, 12), "fffaf0", fat=2, ink=1.2); s.flat([tape("M 50 63 L 50 54.6", 1.8), tape("M 50 63 L 55.6 65.6", 1.8)], "2a2030"); [s.flat(oval(50 + 9.6 * np.cos(a), 63 + 9.6 * np.sin(a), .8), "2a2030") for a in np.arange(0, 6.2, np.pi / 2)]
@view("pelejo", "parcel")
def _(s): s.put(box(14, 34, 86, 90, 3), "e0a860", fat=5, low="a8703a"); s.put(box(42, 34, 58, 90, 0), "fff0c8", fat=1, ink=.8); s.put(box(14, 54, 86, 64, 0), "f03a2a", fat=1, ink=.8); s.put(box(20, 70, 38, 84, 1), "fffaf0", fat=1, ink=.8); [s.flat(tape(pts((22.6, y), (x, y)), .8), "2a2030") for y, x in ((74, 35), (77.4, 32), (80.6, 34))]

# ---------------------------------------------------------------- Señor Bufeo, who is certainly not a dolphin: a linen suit, a hat that never comes off, and what sticks out of the jacket behind
DOL, DEEP, LINEN, LSH, HAT_, BAND, SHOE, CHIEF = "ff9ab0", "e0607e", "fffaf0", "c8bcd4", "ffeec4", "4a1838", "8a4a2a", "e8323a"
def shoe(s, x, k, side=False):
    q = ((x - 8, 108), (x + 7, 107), (x + 18, 112), (x + 19, 118), (x - 8, 118)) if side else ((x - 6.4 + k, 106), (x + 6.4 + k, 106), (x + 8 + 2 * k, 113), (x + 7 + 2 * k, 118), (x - 7 + 2 * k, 118), (x - 8 + 2 * k, 113)); s.put(smooth(*q), SHOE, fat=5, low="5a2a1a"); s.put(box(x - 8, 116.4, x + (18 if side else 7.6) + (0 if side else 2 * k), 118.4, .8), "fff4e0", fat=1, ink=.8)
def trouser(s, x, k=0): s.put(smooth((x - 8.4, 84), (x + 8.4, 84), (x + 8 + k, 104), (x + 7.4 + k, 110), (x - 7.4 + k, 110), (x - 8 + k, 104)), LINEN, fat=7, low=LSH)
def sleeve(s, k):
    X = lambda x: 50 + k * (x - 50); s.put(limb((X(66), 56), (X(77), 70), (X(84), 84), w=(14, 12.5, 11)), LINEN, fat=6, low=LSH); s.put(limb((X(83), 82.6), (X(85), 86.6), w=(12, 12)), "fffdf8", fat=2, ink=1.1)
    s.put(smooth((X(81), 87), (X(88), 85), (X(92), 91), (X(91), 98), (X(85), 100), (X(81), 95)), DOL, fat=4, low=DEEP, ink=1.3); [s.flat(tape(pts((X(84.4 + 2.5 * i), 94 - .5 * i), (X(85 + 2.4 * i), 99 - .7 * i)), .7), "a83a5e", .8) for i in range(3)]; s.put(limb((X(82), 88), (X(79.4), 92), (X(80.4), 95.6), w=(4, 3.8, 3)), DOL, fat=2, ink=1)
def fluke(s, x, w): s.put(smooth((x, 80), (x - w * .5, 75), (x - w, 76), (x - w * .9, 82), (x - w * .4, 87), (x, 87.6), (x + w * .4, 87), (x + w * .9, 82), (x + w, 76), (x + w * .5, 75)), DOL, fat=6, low=DEEP)
def hat(s, x, w, brim, side=False):
    s.put(smooth((x - w, 22), (x - w * .92, 9), (x - w * .4, 5), (x, 7.4), (x + w * .4, 5), (x + w * .92, 9), (x + w, 22)), HAT_, fat=8, low="d8b880"); s.put(smooth((x - w * 1.02, 16.4), (x, 18), (x + w * 1.02, 16.4), (x + w * 1.04, 22), (x, 23.6), (x - w * 1.04, 22)), BAND, fat=2.6, ink=1)
    s.put(smooth((x - brim, 20.6), (x - brim * .6, 21.6), (x, 23), (x + brim * .6, 21.6), (x + brim, 20.6), (x + brim * .94, 24), (x + brim * .5, 26.6), (x, 27.4), (x - brim * .5, 26.6), (x - brim * .94, 24)), HAT_, fat=3, low="d8b880")
@view("bufeo", "front")
def _(s):
    fluke(s, 50, 38); [(trouser(s, 50 + 10 * k, k), shoe(s, 50 + 10 * k, k)) for k in (-1, 1)]; [sleeve(s, k) for k in (-1, 1)]
    s.put(smooth((34, 50), (50, 46), (66, 50), (72, 66), (73, 84), (68, 95), (50, 93), (32, 95), (27, 84), (28, 66)), LINEN, fat=16, low=LSH); shirt = s.put(smooth((42, 48), (58, 48), (56, 66), (50, 84), (44, 66)), "ff6a9a", fat=5, low="c42a6a", ink=1.1); [s.flat(oval(x, y, 1.5), "ffd0e0", .9, shirt) for x, y in ((47, 60), (53, 66), (49, 72), (54, 58), (50, 78))]
    [s.put(smooth((50 + k * 8.4, 47), (50 + k * 6, 60), (50 + k * .6, 84), (50 + k * 5, 87), (50 + k * 15, 66), (50 + k * 14, 51)), LINEN, fat=4, ink=1.1, low=LSH) for k in (-1, 1)]; [s.put(oval(53, y, 1.5), SHOE, fat=1.2, ink=.8) for y in (86.4, 91)]; s.put(smooth((57, 63), (65, 61.6), (65.6, 64.2), (57.6, 65.8)), "fffdf8", fat=1.6, ink=1)
    s.put(smooth((32, 40), (33, 27), (41, 20), (50, 18), (59, 20), (67, 27), (68, 40), (61, 50), (50, 53), (39, 50)), DOL, fat=15, low="f07a98"); s.put(smooth((39, 44), (42, 37), (50, 35), (58, 37), (61, 44), (57, 51), (50, 53), (43, 51)), DOL, fat=8, low="f58aa4"); s.flat(tape("M 40.4 45.4 C 44 50 56 50 59.6 45.4", .9, 1.5, .9), INK)
    [lids(s, eye(s, x, 33, 3.7, (0, .2), iris="3a78c8"), x, 33, 3.7, "f58aa4", .30, 0, t) for x, t in ((36.6, 8), (63.4, -8))]; s.put([smooth((40.6, 40.6), (45, 38), (50, 39.6), (55, 38), (59.4, 40.6), (54, 42.4), (50, 41.6), (46, 42.4))], BAND, fat=2, ink=.8)
    s.put(smooth((36, 50), (50, 54.6), (64, 50), (65, 54), (50, 59.4), (35, 54)), CHIEF, fat=3, ink=1.3); s.put([smooth((49, 57), (42, 60), (42, 67), (48, 64)), smooth((51, 57), (58, 60), (58, 67), (52, 64))], CHIEF, fat=2.4, ink=1.2); s.put(oval(50, 57.4, 2.8), "b81c22", fat=2, ink=1.1); hat(s, 50, 16, 29)
@view("bufeo", "side")
def _(s):
    s.put(limb((38, 86), (24, 95), (12, 90), w=(15, 10, 6)), DOL, fat=7, low=DEEP); s.put(smooth((15, 92), (10, 84), (3, 77), (2, 82), (5, 89), (3, 96), (9, 97), (17, 95)), DOL, fat=5, low=DEEP); trouser(s, 49); shoe(s, 49, 0, True)
    s.put(smooth((37, 51), (49, 46), (59, 51), (67, 66), (68, 84), (64, 94), (48, 93), (32, 96), (30, 84), (32, 66)), LINEN, fat=16, low=LSH); s.put(smooth((57, 50), (62, 56), (67, 68), (67.6, 82), (64, 74), (59, 62)), "ff6a9a", fat=3, low="c42a6a", ink=1)
    s.put(smooth((34, 40), (35, 27), (43, 20), (53, 18.6), (62, 22), (66, 32), (67, 44), (60, 51), (48, 53), (38, 50)), DOL, fat=15, low="f07a98"); s.put(smooth((58, 34), (66, 34), (78, 36), (92, 36.6), (96, 40), (94, 43.6), (80, 45), (62, 46), (56, 41)), DOL, fat=7, low="f58aa4"); s.put(smooth((58, 45), (72, 45), (92, 43.6), (92, 47), (78, 50.6), (62, 51.6), (56, 49)), "ffb8c4", fat=4, low=DEEP, ink=1.2)
    s.flat(tape("M 95 43.4 C 82 45.6 68 46 60 42.6", 1.1, 1.4, .9), INK); [s.flat(pts((x - 1, 44.6), (x + 1, 44.6), (x, 46.8)), "ffffff") for x in (70, 74.6, 79.2, 83.8, 88.4)]; lids(s, eye(s, 57.6, 33, 3.6, (.5, .2), iris="3a78c8"), 57.6, 33, 3.6, "f58aa4", .30, 0, 6); s.put([smooth((88, 38.4), (82, 36), (76, 38.6), (69, 36), (66, 38.6), (72, 41), (80, 41.6))], BAND, fat=2, ink=.8)
    s.put(smooth((36, 49), (48, 53.6), (61, 51), (62, 55), (48, 58), (35.4, 53)), CHIEF, fat=3, ink=1.3); hat(s, 50, 16, 28, True)
    s.put(limb((48, 57), (47.4, 71), (49, 85), w=(14, 12.5, 11)), LINEN, fat=6, low=LSH); s.put(limb((48.8, 83.4), (49.2, 87.4), w=(12, 12)), "fffdf8", fat=2, ink=1.1); s.put(smooth((44, 88), (54, 87.6), (56, 94), (53, 100), (46, 100), (43.6, 95)), DOL, fat=4, low=DEEP, ink=1.3); [s.flat(tape(pts((46.6 + 2.6 * i, 95), (46.8 + 2.6 * i, 99.6)), .7), "a83a5e", .8) for i in range(3)]; s.put(limb((53, 89), (57, 92.6), (56.4, 96.4), w=(4, 3.8, 3)), DOL, fat=2, ink=1)
@view("bufeo", "back")
def _(s):
    [(trouser(s, 50 + 10 * k, k), shoe(s, 50 + 10 * k, k)) for k in (-1, 1)]; [sleeve(s, k) for k in (-1, 1)]; s.put(smooth((34, 50), (50, 46), (66, 50), (72, 66), (73, 84), (68, 95), (50, 93), (32, 95), (27, 84), (28, 66)), LINEN, fat=16, low=LSH); s.flat(tape("M 50 54 L 50 80", .7), "a890b0", .9)
    s.put(limb((50, 82), (50, 90), (50, 86), w=(15, 12, 9)), DOL, fat=6, low=DEEP); fluke(s, 50, 38); s.put(smooth((32, 40), (33, 27), (41, 20), (50, 18), (59, 20), (67, 27), (68, 40), (61, 50), (50, 53), (39, 50)), DOL, fat=15, low="f07a98"); s.put(smooth((36, 49), (50, 53), (64, 49), (65, 53.6), (50, 58), (35, 53.6)), CHIEF, fat=3, ink=1.3); hat(s, 50, 16, 29)
@view("bufeo", "rose")
def _(s):
    s.put(limb((50, 112), (48, 80), (50, 46), w=(2.6, 2.4, 2.2)), "2f9a48", fat=1.2, ink=1.2); [s.put(smooth(*q), "3fb85a", fat=3, ink=1.2, low="1c6a34") for q in (((48, 86), (34, 78), (27, 84), (38, 92)), ((49, 72), (62, 62), (70, 68), (60, 78)))]
    for r, c in ((20, "d81e3c"), (15, "f0405a"), (9.6, "ff6a7e"), (4.4, "ffa0a8")): s.put(smooth(*[(50 + r * (1 + .09 * np.sin(5 * a + r)) * np.cos(a), 34 + r * .92 * (1 + .09 * np.sin(5 * a + r)) * np.sin(a)) for a in np.linspace(0, 6.0, 16)]), c, fat=6, ink=1.4 if r > 18 else .7)

def one(hero, out):
    canvas(W, TALL, 2); L.EDGE = 1.5; L.FIT = (.92, 4.0, 9.4); [m.__dict__.update({v: getattr(L, v) for v in ("N", "SS", "S", "T", "U", "yy", "xx", "EDGE", "FIT")}) for m in (cast_lib, sys.modules[__name__])]
    os.makedirs(f"{out}/{hero}", exist_ok=True); ims = {}
    for name, f in VIEWS[hero].items(): s = Plain(GROUND[hero]); f(s); ims[name] = s.done(); cv2.imwrite(f"{out}/{hero}/{name}.png", ims[name])
    cv2.imwrite(f"{out}/{hero}/sheet.jpg", np.hstack([cv2.resize(i, (400, 500), interpolation=cv2.INTER_AREA) for i in ims.values()]), [cv2.IMWRITE_JPEG_QUALITY, 90]); print(hero, *ims)
if __name__ == "__main__": [one(h, "review/reference") for h in sys.argv[1:] or VIEWS]
