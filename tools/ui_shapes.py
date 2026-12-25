"""The wooden, tiled and brass parts of the interface, as solid layers for tools/ui_render.py. Units are pixels of a 1600 x 900 screen, y goes down.
Usage: tools/build_ui.sh"""
import sys, os
import numpy as np
from scipy.ndimage import gaussian_filter
K = 2      # drawn at twice the size
BLUE, DARK, CREAM, COBALT, LEMON, LEAF, BRASS, MARBLE, STONE, TERRA = (.045, .19, .47), (.040, .115, .27), (.93, .90, .82), (.06, .17, .46), (.96, .72, .10), (.20, .44, .20), (.98, .76, .44), (.86, .84, .80), (.80, .70, .56), (.60, .17, .09)

class Piece:
    def __init__(s, w, h, pad=10):
        s.w, s.h, s.pad = w, h, pad; H, W = (h + 2 * pad) * K, (w + 2 * pad) * K; s.y, s.x = np.mgrid[0:H, 0:W] / K + .5 / K - pad; s.top = np.zeros((H, W)); s.L = []
    def box(s, x0, y0, x1, y1, r=8): cx, cy, w, h = (x0 + x1) / 2, (y0 + y1) / 2, (x1 - x0) / 2, (y1 - y0) / 2; p, q = np.abs(s.x - cx) - w + r, np.abs(s.y - cy) - h + r; return np.hypot(np.maximum(p, 0), np.maximum(q, 0)) + np.minimum(np.maximum(p, q), 0) - r
    def ball(s, cx, cy, r): return np.hypot(s.x - cx, s.y - cy) - r
    def seg(s, ax, ay, bx, by, r): dx, dy = bx - ax, by - ay; t = np.clip(((s.x - ax) * dx + (s.y - ay) * dy) / (dx * dx + dy * dy), 0, 1); return np.hypot(s.x - ax - dx * t, s.y - ay - dy * t) - r
    def put(s, d, kind, c, b=4.0, high=3.0, lift=0.0, col=None, flat=False):
        """flat: lies at lift, whatever is below. Otherwise it lies on top of what is there."""
        ins = d < 0; t = np.clip(-d / b, 0, 1); h = np.sqrt(t * (2 - t)) * high; off = lift if flat or not ins.any() else lift + np.percentile(s.top[ins], 60)
        z = np.where(ins, off + h, 0); s.top = np.where(ins, z, s.top); s.L.append(dict(d=d, z=z, off=off, kind=kind, c=c, col=col))
    def rim(s, d, w, kind="brass", c=BRASS, high=2.2, lift=0.0): s.put(np.abs(d + w / 2) - w / 2, kind, c, w / 2, high, lift)
    def save(s, out, name):
        D = dict(n=len(s.L), w=s.w, h=s.h, pad=s.pad)
        for i, l in enumerate(s.L):
            gy, gx = np.gradient(l["d"], 1 / K); D |= {f"d{i}": l["d"].astype("f4"), f"z{i}": l["z"].astype("f4"), f"g{i}": np.dstack([gx, gy]).astype("f4"), f"o{i}": l["off"], f"k{i}": l["kind"], f"c{i}": np.array(l["c"]), f"t{i}": l["col"].astype("f4") if l["col"] is not None else np.zeros(0, "f4")}
        np.savez_compressed(f"{out}/{name}.npz", **D)

def ink(col, d, c, soft=.5): k = np.clip(.5 - d / soft / 2, 0, 1)[..., None]; return col * (1 - k) + np.array(c) * k
def majolica(x, y, n, odd=True):
    """A hand-painted tile n wide: a cobalt flower with a lemon heart, leaves on the diagonals, quarter rounds in the corners"""
    u, v = (x % n) / n * 2 - 1, (y % n) / n * 2 - 1; a = np.arctan2(v, u); r = np.hypot(u, v); col = np.ones(x.shape + (3,)) * np.array(CREAM); e = 1.6 / n
    p = np.abs(np.cos(2 * a)); col = ink(col, r - .20 - .46 * p ** .8, COBALT, e); col = ink(col, r - .10 - .30 * p ** 1.3, (.36, .56, .82), e); q = np.abs(np.sin(2 * a)); col = ink(col, np.maximum(r - .74 * q ** 1.6, .26 - r), LEAF, e)
    col = ink(col, r - .17, LEMON, e); k = np.hypot(np.abs(u) - 1, np.abs(v) - 1); col = ink(col, np.abs(k - .40) - .055, COBALT, e); col = ink(col, k - .22, (.85, .36, .12), e); return ink(col, .985 - np.maximum(np.abs(u), np.abs(v)), (.45, .42, .36), e)
def tile(P, x0, y0, n, lift=0.0):
    d = P.box(x0, y0, x0 + n, y0 + n, 2.5); P.put(d, "tile", CREAM, 2.0, 1.8, lift, majolica(P.x - x0, P.y - y0, n)); P.rim(P.box(x0 - 1.6, y0 - 1.6, x0 + n + 1.6, y0 + n + 1.6, 3.5), 2.4, high=1.8)
def veins(P, seed=3):
    r = np.random.default_rng(seed); n = sum(gaussian_filter(r.standard_normal(P.x.shape), q) * q for q in (6, 14, 30)); n /= n.std(); v = np.exp(-np.abs(n) * 9)[..., None]; return np.array(MARBLE) * (1 - .32 * v) + np.array((.34, .36, .42)) * .32 * v

def panel(o):
    P = Piece(220, 220); d = P.box(0, 0, 220, 220, 16); P.put(d, "enamel", BLUE, 5, 6); P.put(P.box(12, 12, 208, 208, 7), "paint", DARK, 2, .4, 6.2, flat=True); P.rim(P.box(9.5, 9.5, 210.5, 210.5, 9), 3.2, lift=1)
    for x in (3.5, 220 - 27.5):
        for y in (3.5, 220 - 27.5): tile(P, x, y, 24, 5)
    P.save(o, "panel")
def tipp(o): P = Piece(120, 120); P.put(P.box(0, 0, 120, 120, 11), "enamel", BLUE, 4, 4); P.put(P.box(5, 5, 115, 115, 7), "paint", DARK, 2, .4, 6.2, flat=True); P.rim(P.box(3.6, 3.6, 116.4, 116.4, 8), 2.2, lift=1); P.save(o, "tip")
def buttons(o):
    for n, c, kind in (("off", (.055, .125, .27), "enamel"), ("hot", (.08, .30, .62), "enamel"), ("on", (.80, .16, .08), "enamel")): P = Piece(96, 44, 4); d = P.box(0, 0, 96, 44, 10); P.put(d, "brass", BRASS, 2.5, 2.6); P.put(P.box(2.2, 2.2, 93.8, 41.8, 8), kind, c, 5, 3.4, -.5); P.save(o, "button_" + n)
def slot(o):
    P = Piece(64, 64, 4); d = P.box(0, 0, 64, 64, 10); P.put(np.maximum(d, -P.box(4.6, 4.6, 59.4, 59.4, 6)), "brass", BRASS, 2.3, 3.2); P.save(o, "slot")
    P = Piece(64, 64, 4); P.put(P.box(0, 0, 64, 64, 9), "paint", (.03, .05, .10), 3, .8); P.put(np.maximum(P.box(0, 0, 64, 64, 9), -P.box(3, 3, 61, 61, 6)), "enamel", BLUE, 1.5, 2); P.save(o, "empty")
def plate(P, cx, cy, R, r):
    """A painted plate with a hole for a face"""
    x, y = P.x - cx, P.y - cy; q = np.hypot(x, y); a = np.arctan2(y, x); col = np.ones(P.x.shape + (3,)) * np.array(CREAM); n = 16; m = (R + r) / 2; s = (a / (2 * np.pi) * n) % 1 - .5; along = s * 2 * np.pi * m / n; w = R - r
    col = ink(col, np.hypot(along / 1.0, (q - m)) - w * .30, COBALT); col = ink(col, np.hypot(along, (q - m)) - w * .14, LEMON); s2 = (a / (2 * np.pi) * n + .5) % 1 - .5; al2 = s2 * 2 * np.pi * m / n; col = ink(col, np.maximum(np.abs(al2) - w * .07, np.abs(q - m) - w * .30), LEAF); col = ink(col, np.abs(q - R + w * .10) - w * .05, COBALT); col = ink(col, np.abs(q - r - w * .14) - w * .05, COBALT)
    P.put(np.maximum(q - R, r - q), "tile", CREAM, w * .5, 5, 3, col); P.rim(q - r - 3.0, 3.6, high=2.6, lift=2); P.rim(q - R - 1.0, 2.6, high=2, lift=1)
def medal(o): P = Piece(132, 132); plate(P, 66, 66, 64, 47); P.save(o, "medal")
def ring(o): P = Piece(64, 64, 4); q = P.ball(32, 32, 31); P.put(np.maximum(q, -P.ball(32, 32, 26.5)), "brass", BRASS, 2.2, 3.2); P.save(o, "ring")
def dock(o):
    W, H = 860, 150; P = Piece(W, H); d = P.box(34, 0, W, H + 40, 16); P.put(d, "enamel", BLUE, 5, 6); P.put(P.box(30, -4, W + 4, 7, 5.5), "marble", MARBLE, 4, 5, 2, veins(P)); f = P.box(118, 9.5, W - 8, 24.5, 1.5); P.put(f, "tile", CREAM, 1.2, 1.2, 0, majolica(P.x - 118, P.y - 9.5, 15)); P.rim(P.box(116.5, 8, W - 6.5, 26, 2.5), 1.9, high=1.6)
    for x0, x1 in ((128, 278), (282, 634), (638, 768), (772, 852)): P.put(P.box(x0, 30, x1, H + 40, 7), "paint", DARK, 2, .4, 6.2, flat=True); P.rim(P.box(x0 - 1.4, 28.6, x1 + 1.4, H + 41, 8), 2.0, high=1.8, lift=1)
    P.save(o, "dock")
def top(o):
    W = 420; P = Piece(W, 78); body = np.minimum(P.box(0, -30, W, 46, 15), P.ball(W / 2, 34, 42)); P.put(body, "enamel", BLUE, 5, 6)
    for x0, x1, c in ((9, W / 2 - 34, (.035, .24, .20)), (W / 2 + 34, W - 9, (.36, .055, .045))): P.put(P.box(x0, -30, x1, 38, 9), "enamel", c, 4, 1.5, 0); P.rim(P.box(x0 - 1.5, -32, x1 + 1.5, 39.5, 10), 2.2, high=2)
    plate(P, W / 2, 34, 38, 28); P.put(P.ball(W / 2, 34, 28.5), "tile", CREAM, 3, 1, 2); P.save(o, "top")
def chart(o):
    W, H = 328, 214; P = Piece(W, H); hole = P.box(12, 12, W - 12, H - 12, 4); P.put(np.maximum(P.box(0, 0, W, H, 13), -hole), "enamel", BLUE, 5, 6); P.put(np.maximum(P.box(9.6, 9.6, W - 9.6, H - 9.6, 6), -P.box(12.4, 12.4, W - 12.4, H - 12.4, 4)), "brass", BRASS, 1.4, 2.2, 1)
    for x in (2.5, W - 26.5):
        for y in (2.5, H - 26.5): tile(P, x, y, 24, 5)
    P.save(o, "map")
def awning(o):
    n = 26; W = n * 10; P = Piece(W, 34, 6); i = np.floor(P.x / n); u = P.x - (i + .5) * n; d = np.maximum(np.where(P.y < 22, np.abs(u) - n / 2 - .3, np.hypot(u, P.y - 22) - n / 2), -P.y); col = np.where((i % 2 == 0)[..., None], np.array((.74, .11, .07)), np.array((.95, .91, .82))); col = col * (.72 + .28 * np.clip(P.y / 16, 0, 1))[..., None]
    P.put(np.where(np.abs(P.x - W / 2) > W / 2 + 4, 9, d), "cloth", CREAM, 7, 5, 2, col); P.put(P.box(-9, -3, W + 9, 4, 3), "brass", BRASS, 3, 3, 1); P.save(o, "awning")
def arch(o):
    W, H = 118, 148
    for n, kind, c in (("arch", "stone", STONE), ("arch_on", "brass", BRASS)):
        P = Piece(W, H); def_ = lambda m: np.where(P.y < W / 2, np.hypot(P.x - W / 2, P.y - W / 2) - (W / 2 - m), np.maximum(np.abs(P.x - W / 2) - (W / 2 - m), P.y - H + m)); o_, i_ = def_(0), def_(8); P.put(np.maximum(o_, -i_), kind, c, 4, 6); P.put(np.maximum(np.abs(i_ + .2) - 1.3, P.y - H + 26), "brass", BRASS, 1.3, 2, 1)
        k = P.box(W / 2 - 9, -4, W / 2 + 9, 14, 3); P.put(k, "tile", CREAM, 2, 2, 5, majolica(P.x - W / 2 + 9, P.y + 4, 18)); P.put(P.box(-4, H - 27, W + 4, H + 3, 5), "marble" if kind == "stone" else "enamel", MARBLE if kind == "stone" else TERRA, 4, 5, 4, veins(P, 5) * .92 if kind == "stone" else None); P.rim(P.box(-2, H - 25, W + 2, H + 1, 4), 1.8, high=1.5); P.save(o, n)
def glass(o): P = Piece(120, 16, 2); P.put(np.maximum(P.box(0, 0, 120, 16, 7), -P.box(2, 2, 118, 14, 5.5)), "brass", BRASS, 1.0, 1.6); P.save(o, "tube")

if __name__ == "__main__":
    o = sys.argv[1]; os.makedirs(o, exist_ok=True); fs = [panel, tipp, buttons, slot, medal, ring, dock, top, chart, awning, arch, glass]
    for f in fs:
        if len(sys.argv) < 3 or f.__name__ in sys.argv[2:]: f(o)
