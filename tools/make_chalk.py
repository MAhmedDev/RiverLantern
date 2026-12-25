"""Draws what children chalk on the paving, and the ironwork set into it, into art/chalk.png: four to a row, 256 pixels each (original).
Usage: uv run --no-project --with numpy --with pillow python tools/make_chalk.py
Order: hopscotch, goal, sun, fish, noughts and crosses, cat, pizza, volcano; then two manhole covers, a gutter grate and a keyhole cover."""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
S, K, COLS = 256, 3, 4
N = S * K
WHITE, PINK, YEL, BLUE, GREEN = (245, 243, 235), (244, 150, 160), (250, 214, 110), (140, 196, 240), (150, 214, 140)
rng = np.random.default_rng(7)

class Chalk:
    def __init__(s): s.im = Image.new("RGBA", (N, N), (255, 255, 255, 0)); s.d = ImageDraw.Draw(s.im)
    def line(s, P, c=WHITE, w=7):
        """A shaky stroke through points given from -1 to 1, y up."""
        P = np.array(P, float); L = np.hypot(*(P[1:] - P[:-1]).T); t = np.r_[0, np.cumsum(L)]; n = max(4, int(t[-1] * 26)); q = np.linspace(0, t[-1], n); X = np.interp(q, t, P[:, 0]) + rng.normal(0, .006, n); Y = np.interp(q, t, P[:, 1]) + rng.normal(0, .006, n)
        s.d.line([((x + 1) * N / 2, (1 - y) * N / 2) for x, y in zip(X, Y)], fill=c + (255,), width=w * K // 2, joint="curve")
    def loop(s, cx, cy, r, c=WHITE, w=7, ry=None, a0=0, a1=360): a = np.radians(np.linspace(a0, a1 + (6 if a1 - a0 == 360 else 0), 40)); s.line(np.stack([cx + r * np.cos(a), cy + (ry or r) * np.sin(a)], 1), c, w)
    def box(s, x, y, w, h, c=WHITE): s.line([(x, y), (x + w, y), (x + w, y + h), (x, y + h), (x, y)], c)
    def scrub(s, cx, cy, r, c, n=7):
        for i in range(n): f = (i + .5) / n * 2 - 1; h = r * np.sqrt(max(0, 1 - f * f)); s.line([(cx + f * r - h * .3, cy - h), (cx + f * r + h * .3, cy + h)], c, 4)
    def done(s):
        a = np.array(s.im.filter(ImageFilter.GaussianBlur(.8)), float); g = rng.random((N // 2, N // 2)); g = np.array(Image.fromarray((g * 255).astype(np.uint8)).resize((N, N), Image.BILINEAR), float) / 255; big = np.array(Image.fromarray((rng.random((9, 9)) * 255).astype(np.uint8)).resize((N, N), Image.BICUBIC), float) / 255
        a[..., 3] *= np.clip((g - .30) * 2.4, 0, 1) * np.clip(.35 + big * 1.1, 0, 1); return Image.fromarray(a.astype(np.uint8)).resize((S, S), Image.LANCZOS)

DIGIT = {1: [[(-.3, .5), (.1, 1), (.1, -1)]], 2: [[(-.6, .6), (0, 1), (.6, .5), (-.6, -1), (.6, -1)]], 3: [[(-.6, 1), (.6, 1), (0, .2), (.6, -.4), (0, -1), (-.6, -.7)]], 4: [[(.3, -1), (.3, 1), (-.6, -.3), (.7, -.3)]], 5: [[(.6, 1), (-.5, 1), (-.5, .1), (.4, .1), (.5, -.7), (-.5, -1)]], 6: [[(.5, 1), (-.4, .1), (-.4, -.8), (.4, -.9), (.5, -.2), (-.4, -.1)]], 7: [[(-.6, 1), (.6, 1), (-.1, -1)]], 8: [[(0, 0), (.5, .5), (0, 1), (-.5, .5), (.5, -.5), (0, -1), (-.5, -.5), (0, 0)]]}
def hopscotch(s):
    for i, (x, y) in enumerate([(-.13, -.94), (-.13, -.68), (-.27, -.42), (.0, -.42), (-.13, -.16), (-.27, .10), (.0, .10), (-.13, .36)]):
        s.box(x, y, .27, .26, (WHITE, PINK, YEL, BLUE)[i % 4]); [s.line([(x + .135 + a * .06, y + .13 + b * .08) for a, b in P], WHITE, 5) for P in DIGIT[i + 1]]
    s.loop(0, .74, .24, YEL, a0=-60, a1=240); s.line([(-.04, .70), (.04, .78)], PINK)
def goal(s): s.line([(-.86, -.5), (-.86, .5), (.86, .5), (.86, -.5)], WHITE, 11); [s.line([(x, -.5), (x, .5)], WHITE, 3) for x in np.arange(-.7, .8, .2)]; [s.line([(-.86, y), (.86, y)], WHITE, 3) for y in np.arange(-.35, .5, .2)]; s.loop(.40, .16, .16, YEL, 9); s.scrub(.40, .16, .13, YEL); s.line([(-.2, -.9), (.05, -.5), (.26, 0)], YEL, 4)
def sun(s): s.loop(0, 0, .40, YEL, 10); s.scrub(0, 0, .36, YEL, 9); [s.line([(.5 * np.cos(a), .5 * np.sin(a)), (.84 * np.cos(a), .84 * np.sin(a))], (YEL, PINK)[i % 2], 9) for i, a in enumerate(np.arange(0, 6.2, .524))]; s.loop(-.14, .08, .03, WHITE, 9); s.loop(.14, .08, .03, WHITE, 9); s.loop(0, .0, .20, WHITE, 8, a0=200, a1=340)
def fish(s): s.loop(-.08, 0, .56, BLUE, 9, .32); s.line([(.44, .06), (.86, .36), (.74, 0), (.86, -.36), (.44, -.06)], BLUE, 9); s.loop(-.40, .08, .05, WHITE, 8); [s.loop(x, 0, .16, WHITE, 5, .20, -70, 70) for x in (-.24, -.02, .18)]; [s.loop(-.76 - .03 * i, .25 + .2 * i, .04 + .02 * i, WHITE, 5) for i in range(3)]
def noughts(s):
    for v in (-.26, .26): s.line([(v, -.8), (v, .8)]); s.line([(-.8, v), (.8, v)])
    [s.loop(x, y, .16, PINK, 8) for x, y in ((0, 0), (-.52, .52), (.52, -.52))]; [s.line([(x - .14, y - .14), (x + .14, y + .14)], YEL, 8) or s.line([(x - .14, y + .14), (x + .14, y - .14)], YEL, 8) for x, y in ((.52, .52), (-.52, -.52), (0, .52))]; s.line([(-.78, .78), (.78, -.78)], WHITE, 6)
def cat(s): s.loop(0, -.30, .42, WHITE, 9, .50); s.loop(0, .40, .32, WHITE, 9, .28); [s.line([(.30 * z, .52), (.32 * z, .90), (.08 * z, .68)], WHITE, 9) or s.loop(.12 * z, .44, .04, GREEN, 8) or s.line([(.10 * z, .30), (.52 * z, .38)], WHITE, 4) or s.line([(.10 * z, .26), (.52 * z, .24)], WHITE, 4) for z in (-1, 1)]; s.line([(-.05, .33), (.05, .33), (0, .28)], PINK, 8); s.line([(.36, -.62), (.74, -.50), (.80, -.10), (.66, .08)], WHITE, 9); [s.line([(-.30, y), (.30, y + .05)], PINK, 6) for y in (-.5, -.3, -.1)]
def pizza(s): s.loop(0, 0, .82, YEL, 13); s.loop(0, 0, .68, PINK, 9); [s.line([(0, 0), (.68 * np.cos(a), .68 * np.sin(a))], PINK, 5) for a in np.arange(.2, 6.3, 1.047)]; [s.loop(.42 * np.cos(a), .42 * np.sin(a), .10, WHITE, 8) or s.scrub(.42 * np.cos(a), .42 * np.sin(a), .08, WHITE, 4) for a in np.arange(.72, 6.4, 1.047)]; [s.loop(.2 * np.cos(a), .2 * np.sin(a), .06, GREEN, 8, .03) for a in (1, 3, 5)]
def volcano(s): s.line([(-.94, -.60), (-.50, -.30), (-.20, .24), (-.08, .16), (.08, .18), (.20, .24), (.46, -.28), (.94, -.60)], PINK, 11); s.line([(-.94, -.66), (.94, -.66)], BLUE, 9); [s.line([(x, -.78 - .06 * (i % 2)), (x + .24, -.74 - .06 * (i % 2)), (x + .40, -.80 - .06 * (i % 2))], BLUE, 6) for i, x in enumerate((-.8, -.3, .2, .56))]; [s.loop(x, y, r, WHITE, 8) for x, y, r in ((.0, .40, .13), (.16, .60, .18), (.40, .78, .14))]; [s.line([(x, .16), (x * 1.4, -.12)], YEL, 9) for x in (-.06, .07)]

y, x = np.mgrid[1:-1:N * 1j, -1:1:N * 1j]
def iron(height, cut):
    """Cast iron from a height map: lit from the upper left, worn bright on top, rust and dirt below."""
    gy, gx = np.gradient(np.array(Image.fromarray((np.clip(height, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(K)), float) / 255 * 26); lit = .5 - gx * .35 - gy * .45; g = rng.random((N, N)); w = np.array(Image.fromarray((rng.random((14, 14)) * 255).astype(np.uint8)).resize((N, N), Image.BICUBIC), float) / 255
    c = np.array([72, 68, 66]) * (.55 + .55 * lit[..., None]) * (.55 + .7 * height[..., None]) + np.array([46, 22, 8]) * np.clip(w * 1.6 - .7, 0, 1)[..., None] + (g[..., None] - .5) * 10; a = np.clip(-cut * N / 5 + .5, 0, 1) * 255
    return Image.fromarray(np.dstack([np.clip(c, 0, 255), a]).astype(np.uint8)).resize((S, S), Image.LANCZOS)
r, t = np.hypot(x, y), np.arctan2(y, x)
def step(v, e=.03): return np.clip(v / e + .5, 0, 1)
def cover_a(): h = .45 + .55 * np.maximum(step(np.sin(r * 34)) * step(np.abs(np.sin(t * 8)) - .25, .1), step(.05 - np.abs(r - .84), .02)); h = np.where(r < .24, .5 + .5 * step(.09 - np.minimum(np.abs(x), np.abs(y)) * 2.2, .03), h); return iron(h * step(.93 - r, .02), r - .94)
def cover_b(): u, v = (x + y) * 7, (x - y) * 7; h = .4 + .6 * step(np.where((np.floor(u) + np.floor(v)) % 2 > .5, .22 - np.abs((u % 1) - .5), .22 - np.abs((v % 1) - .5)), .1); h = np.where(r > .80, .5 + .5 * step(.05 - np.abs(r - .87), .02), h); [h.__setitem__(np.hypot(x - .5 * z, y) < .07, .02) for z in (-1, 1)]; return iron(h, r - .94)
def grate(): b = np.maximum(np.abs(x) - .92, np.abs(y) - .46); slot = step(.24 - np.abs(((x * 7) % 1) - .5), .1) * step(.34 - np.abs(y), .02) * step(.84 - np.abs(x), .02); return iron(1 - slot * .98, b)
def small_cover(): b = np.maximum(np.abs(x), np.abs(y)) - .50; h = .45 + .55 * step(np.sin(x * 40) * np.sin(y * 40) - .1, .3); h = np.where(b > -.09, .9, h); h = np.where(np.hypot(x, y) < .08, .05, h); return iron(h, b)

if __name__ == "__main__":
    cells = []
    for f in (hopscotch, goal, sun, fish, noughts, cat, pizza, volcano): s = Chalk(); f(s); cells.append(s.done())
    cells += [cover_a(), cover_b(), grate(), small_cover()]; sheet = Image.new("RGBA", (COLS * S, -(-len(cells) // COLS) * S))
    for i, c in enumerate(cells): sheet.paste(c, (i % COLS * S, i // COLS * S))
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "art", "chalk.png"); sheet.save(out, optimize=True); print("drew", len(cells), "to chalk.png")
