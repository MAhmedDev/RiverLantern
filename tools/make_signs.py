"""Paints the hands the heroes speak with and the small signs for numbers (original, no samples): art/hands.png and art/signs.png.
    uv run --with numpy --with pillow python tools/make_signs.py"""
import os
import numpy as np
from PIL import Image
N, OUT = 288, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "art")        # drawn three times too large, then shrunk
SIZE, COLS = 96, 8
y, x = np.mgrid[N - 1:-1:-1, 0:N] * 2.0 / (N - 1) - 1.0
STEEL, IRON, WOOD, GOLD, CREAM, RED, GREEN, YEL, INK = (.78, .80, .84), (.34, .35, .40), (.68, .44, .22), (.95, .72, .28), (.97, .94, .86), (.86, .16, .11), (.27, .58, .22), (1.0, .83, .20), (.12, .10, .12)

# ---- shapes
def turn(a, cx=0, cy=0): a = np.radians(a); u, v = x - cx, y - cy; return u * np.cos(a) + v * np.sin(a), -u * np.sin(a) + v * np.cos(a)
def ball(cx, cy, rx, ry=None, a=0): ry = ry or rx; u, v = turn(a, cx, cy); k = np.hypot(u / rx, v / ry); return (k - 1) * min(rx, ry)
def box(cx, cy, w, h, r=.06, a=0): u, v = turn(a, cx, cy); p, q = np.abs(u) - w + r, np.abs(v) - h + r; return np.hypot(np.maximum(p, 0), np.maximum(q, 0)) + np.minimum(np.maximum(p, q), 0) - r
def rod(ax, ay, bx, by, ra, rb=None):
    rb = ra if rb is None else rb; dx, dy = bx - ax, by - ay; t = np.clip(((x - ax) * dx + (y - ay) * dy) / (dx * dx + dy * dy), 0, 1); return np.hypot(x - ax - dx * t, y - ay - dy * t) - (ra + (rb - ra) * t)
def poly(*P):
    P = np.array(P, float); d = np.full_like(x, 9.0); inside = np.zeros_like(x, bool)
    for (ax, ay), (bx, by) in zip(P, np.roll(P, -1, 0)):
        t = np.clip(((x - ax) * (bx - ax) + (y - ay) * (by - ay)) / ((bx - ax) ** 2 + (by - ay) ** 2 + 1e-9), 0, 1); d = np.minimum(d, np.hypot(x - ax - (bx - ax) * t, y - ay - (by - ay) * t)); inside ^= ((ay > y) != (by > y)) & (x < (bx - ax) * (y - ay) / (by - ay + 1e-12) + ax)
    return np.where(inside, -d, d)
def curve(P, r): return np.minimum.reduce([rod(*P[i], *P[i + 1], r[i], r[i + 1]) for i in range(len(P) - 1)])
def ring(cx, cy, R, r, ry=None): return np.abs(ball(cx, cy, R, ry)) - r
def both(*d): return np.maximum.reduce(d)
def any_(*d): return np.minimum.reduce(d)
def soft(d, r): return d - r

class Icon:
    def __init__(s): s.c = np.zeros((N, N, 3)); s.a = np.zeros((N, N))
    def flat(s, d, c, a=1.0): k = np.clip(.5 - d * N / 2.4, 0, 1) * a; s.c = s.c * (1 - k[..., None]) + np.array(c, float) * k[..., None]; s.a = s.a + (1 - s.a) * k
    def put(s, d, c, bevel=.16, edge=.050, shine=.30):
        if edge: s.flat(d - edge, tuple(np.array(c) * .16))
        gy, gx = np.gradient(d); L = np.hypot(gx, gy) + 1e-9; rim = np.clip(1 + d / bevel, 0, 1); lit = (-gx * .55 + -gy * -.0 + gy * -.80) / L          # rows run downward, so gy is flipped
        k = np.clip(.5 - d * N / 2.4, 0, 1); f = 1 + rim * (-gx / L * .30 * 1.0 + gy / L * -.38) * 1.0 + .10 * y; col = np.array(c, float) * f[..., None] + (shine * rim ** 2 * np.clip((-gx * .55 - gy * .80) / L, 0, 1) ** 6)[..., None]
        s.c = s.c * (1 - k[..., None]) + np.clip(col, 0, 1) * k[..., None]; s.a = s.a + (1 - s.a) * k
    def steam(s, cx, cy, h=.34): [s.flat(curve([(cx + o + .055 * np.sin(q * 7), cy + h * q) for q in np.linspace(0, 1, 14)], [.040 * (1 - q) ** .6 + .006 for q in np.linspace(0, 1, 14)]), (1, 1, 1), .6) for o in (-.12, .12)]

# ---- the items
def swoosh(s, cx, cy, R, a0, a1, w=.09, c=(1, 1, 1), al=.85):
    q = np.radians(np.linspace(a0, a1, 14)); s.flat(curve([(cx + R * np.cos(a), cy + R * np.sin(a)) for a in q], list(np.linspace(.008, w, 13)) + [.004]), c, al)
def star(cx, cy, R, r, n=5, a=90): q = np.radians(a + np.arange(2 * n) * 180 / n); return poly(*[(cx + (R if i % 2 == 0 else r) * np.cos(t), cy + (R if i % 2 == 0 else r) * np.sin(t)) for i, t in enumerate(q)])
def heart(cx, cy, k): return any_(ball(cx - .24 * k, cy + .12 * k, .30 * k), ball(cx + .24 * k, cy + .12 * k, .30 * k), poly((cx - .50 * k, cy - .02 * k), (cx + .50 * k, cy - .02 * k), (cx, cy - .62 * k)))
# ---- hands: what the heroes say with them (view/match_view.gd, GESTURES), in the order of the keys 1 to 4
FLESH, SHADE = (.93, .69, .51), (.80, .55, .39)
def cuff(s, cx, cy, a=0): s.put(box(cx, cy, .30, .17, .05, a), (.16, .30, .54), .06); u, v = turn(a, cx, cy); s.flat(both(np.abs(v - .10) - .025, np.abs(u) - .28), (.97, .94, .86))
def pinched(s):
    [s.flat(rod(z * .62, .30, z * .80, .52, .030, .012), (1, .86, .42)) or s.flat(rod(z * .66, .04, z * .92, .08, .030, .012), (1, .86, .42)) for z in (1, -1)]; cuff(s, 0, -.80)
    [s.put(curve([(b, -.26), (b * 1.45, .16), (b * .42, .66)], [.13, .135, .095]), SHADE, .10) for b in (-.09, .10)]; s.put(any_(ball(0, -.38, .35, .29), box(0, -.54, .20, .16, .08)), FLESH, .16); [s.put(curve([(b, -.24), (b * 1.42, .14), (b * .34, .68)], [.14, .135, .092]), FLESH, .10) for b in (-.27, .28)]; s.put(curve([(.06, -.36), (.05, .10), (.0, .56)], [.16, .145, .10]), FLESH, .10); s.flat(ball(.0, .56, .055, .075), (1, .88, .78), .8)
def perfect(s):
    cuff(s, .10, -.82); s.put(rod(.34, -.20, .66, .46, .125, .100), FLESH, .10); s.put(rod(.24, -.12, .36, .70, .130, .105), FLESH, .10); s.put(rod(.08, -.08, .04, .82, .135, .110), FLESH, .10); s.put(any_(ball(.12, -.36, .36, .30), box(.10, -.54, .20, .16, .08)), FLESH, .16)
    s.put(curve([(-.06, -.12), (-.18, .32), (-.46, .40), (-.62, .16)], [.135, .125, .115, .095]), FLESH, .10); s.put(curve([(-.04, -.46), (-.34, -.36), (-.60, .02)], [.15, .135, .10]), FLESH, .10); [s.flat(star(a, b, r, r * .3, 4), (1, .86, .42)) for a, b, r in ((-.70, .74, .20), (-.90, -.40, .13), (.84, .82, .13))]
def horns_down(s):
    cuff(s, 0, .82); s.put(rod(-.26, .16, -.36, -.74, .125, .095), FLESH, .10); s.put(rod(.28, .16, .40, -.62, .115, .085), FLESH, .10); s.put(any_(box(0, .32, .37, .31, .15), box(0, .56, .20, .16, .08)), FLESH, .16); [s.put(rod(b, .24, b, .04, .125, .115), FLESH, .10) for b in (-.09, .13)]; s.put(curve([(-.36, .40), (-.18, .20), (.14, .16)], [.13, .125, .10]), FLESH, .10); [s.flat(rod(a, -.40, a + d, -.66, .012, .034), (1, .86, .42)) for a, d in ((-.04, -.02), (.10, .02))]
def beckon(s):
    cuff(s, -.80, .16, 86); [s.put(curve([(-.06, .32 - .02 * i), (.40 + .05 * i, .34 - .10 * i), (.56 + .04 * i, .04 - .13 * i), (.40 + .03 * i, -.22 - .12 * i)], [.125, .120, .105, .085]), FLESH if i % 2 else SHADE, .10) for i in range(4)]; s.put(any_(ball(-.20, .14, .38, .29), box(-.46, .15, .16, .20, .08)), FLESH, .16); s.put(curve([(-.28, .0), (.0, -.26), (.24, -.34)], [.14, .125, .090]), FLESH, .10); [swoosh(s, .10, .0, r, -150, -100, .05, (1, .86, .42)) for r in (.78, .98)]
# ---- small white signs for the numbers of an item, in the order of Ui.SIGNS
W1 = (1, 1, 1)
def g_ad(s): s.flat(poly((-.34, -.14), (.62, .90), (.90, .62), (-.14, -.34)), W1); s.flat(rod(-.62, -.02, -.02, -.62, .10), W1); s.flat(rod(-.44, -.44, -.76, -.76, .13), W1)
def g_ap(s): s.flat(star(0, 0, .95, .30, 4), W1); s.flat(star(.62, .62, .34, .10, 4), W1)
def g_aspd(s): s.flat(poly((.20, .96), (-.56, -.12), (-.04, -.12), (-.24, -.96), (.58, .20), (.06, .20)), W1)
def g_crit(s): s.flat(ring(0, 0, .60, .11), W1); [s.flat(rod(a * .44, b * .44, a * .92, b * .92, .10), W1) for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))]; s.flat(ball(0, 0, .16), W1)
def shield_(k=1.0): return soft(poly((-.66 * k, .70 * k), (0, .90 * k), (.66 * k, .70 * k), (.58 * k, -.16 * k), (0, -.90 * k), (-.58 * k, -.16 * k)), .04)
def g_armor(s): s.flat(shield_(), W1)
def g_mr(s): s.flat(np.maximum(shield_(), -star(0, .04, .50, .17, 4)), W1)
def g_hp(s): s.flat(heart(0, -.02, 1.55), W1)
def g_mana(s): s.flat(any_(ball(0, -.30, .56), poly((-.50, -.10), (0, .95), (.50, -.10))), W1)
def g_ms(s): s.flat(soft(poly((-.46, .80), (.10, .80), (.12, .0), (.72, -.24), (.80, -.60), (-.46, -.60)), .08), W1); [s.flat(rod(-.96, b, -.66, b, .06), W1) for b in (.42, .06, -.30)]
def g_haste(s): s.flat(ring(0, 0, .74, .12), W1); s.flat(rod(0, 0, 0, .46, .09), W1); s.flat(rod(0, 0, .32, -.16, .09), W1)
def g_ls(s): s.flat(np.maximum(heart(0, -.02, 1.55), -any_(box(0, .02, .12, .38, .02), box(0, .02, .38, .12, .02))), W1)
def g_pen(s): s.flat(np.maximum(shield_(.86), -rod(-1, -1, 1, 1, .17)), W1); s.flat(rod(-.86, -.86, .62, .62, .07), W1); s.flat(poly((.92, .92), (.36, .74), (.74, .36)), W1)
# for the scoreboard: ovens, the boss in the water, the boss in the middle, gold
def g_oven(s): s.flat(both(any_(ball(0, .02, .80), box(0, -.42, .80, .44, .06)), -both(any_(ball(0, -.22, .44), box(0, -.54, .44, .33, .02)), -.80 - y)), W1); s.flat(box(.36, .80, .13, .18, .03), W1); s.flat(any_(ball(0, -.48, .19), poly((-.17, -.42), (.03, .06), (.18, -.42))), W1)
def g_song(s): [s.flat(curve([(a, b + .13 * np.sin(a * 6.4)) for a in np.linspace(-.84, .84, 22)], [.085] * 22), W1) for b in (-.70, -.34)]; s.flat(any_(rod(.0, -.20, .0, .34, .17, .09), poly((0, .20), (-.74, .88), (-.60, .36)), poly((0, .20), (.74, .88), (.60, .36)), poly((-.16, .26), (-.70, .84), (0, .56), (.70, .84), (.16, .26))), W1)
def g_mountain(s): s.flat(soft(poly((-.90, -.74), (-.26, .30), (-.10, .16), (.08, .32), (.24, .18), (.90, -.74)), .05), W1); s.flat(any_(ball(-.04, .58, .15), ball(.20, .74, .19), ball(.46, .84, .11)), W1)
def g_coin(s): s.flat(both(ball(0, 0, .86), -ring(0, 0, .62, .05), -box(0, 0, .11, .32, .04)), W1)
SIGNS = [g_ad, g_ap, g_aspd, g_crit, g_armor, g_mr, g_hp, g_mana, g_ms, g_haste, g_ls, g_pen, g_oven, g_song, g_mountain, g_coin]
HANDS = [pinched, perfect, horns_down, beckon]
def paint(name, icons):
    sheet = Image.new("RGBA", (COLS * SIZE, -(-len(icons) // COLS) * SIZE))
    for i, f in enumerate(icons):
        s = Icon(); f(s); rgba = (np.dstack([np.clip(s.c, 0, 1), np.clip(s.a, 0, 1)]) * 255).astype(np.uint8); sheet.paste(Image.fromarray(rgba).resize((SIZE, SIZE), Image.LANCZOS), (i % COLS * SIZE, i // COLS * SIZE))
    sheet.save(os.path.join(OUT, name + ".png"), optimize=True); print("painted", len(icons), name)
if __name__ == "__main__": paint("hands", HANDS); paint("signs", SIGNS)
