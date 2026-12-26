"""Panels, buttons, frames and bars of the interface: flat colour, a dark edge as round the logo's letters, a raised lower lip. Drawn from distances,
twice as fine as the screen.   tools/make_skins.sh"""
import sys
import cv2, numpy as np
OUT = sys.argv[1]; K, SS = 2, 3
hexa = lambda h: np.array([int(h[i:i + 2], 16) for i in (4, 2, 0)], np.float64) / 255
INK, EDGE, TOP, LOW, WELL, CREAM = "070b18", "3d4d7d", "1b2747", "101830", "0a1022", "fff0cf"

class Sheet:
    def __init__(s, w, h, pad): s.w, s.h, s.pad = w, h, pad; H, W = (h + 2 * pad) * K * SS, (w + 2 * pad) * K * SS; s.y, s.x = (np.mgrid[0:H, 0:W] + .5) / (K * SS) - pad; s.c = np.zeros((H, W, 3)); s.a = np.zeros((H, W))
    def box(s, x0, y0, x1, y1, r): p, q = np.abs(s.x - (x0 + x1) / 2) - (x1 - x0) / 2 + r, np.abs(s.y - (y0 + y1) / 2) - (y1 - y0) / 2 + r; return np.hypot(np.maximum(p, 0), np.maximum(q, 0)) + np.minimum(np.maximum(p, q), 0) - r
    def ball(s, x, y, r): return np.hypot(s.x - x, s.y - y) - r
    def put(s, d, c, a=1.0, low=None, span=None, soft=.0):
        """Fills where d is below nought; low: the colour at the foot; soft: a blurred edge."""
        c = hexa(c) if isinstance(c, str) else c
        if low is not None: y0, y1 = span or (0, s.h); t = np.clip((s.y - y0) / (y1 - y0), 0, 1)[..., None]; c = c * (1 - t) + hexa(low) * t
        m = np.clip(.5 - d * K * SS, 0, 1) if not soft else np.clip(.5 - d / (2 * soft), 0, 1) ** 1.6; m = m * a; o = m + s.a * (1 - m); s.c = (c * m[..., None] + s.c * (s.a * (1 - m))[..., None]) / np.maximum(o, 1e-6)[..., None]; s.a = o
    def line(s, d, wide, c, a=1.0, where=None): m = np.maximum(d, -d - wide); s.put(m if where is None else np.maximum(m, where), c, a)
    def shade(s, d, a=.45, r=5, dy=3, hole=None):
        s.put(np.roll(d, dy * K * SS, 0), "000000", a, soft=r)
        if hole is not None: s.a *= np.clip(.5 + hole * K * SS, 0, 1)
    def save(s, n):
        H, W = s.a.shape; p = np.dstack([s.c * s.a[..., None], s.a]).reshape(H // SS, SS, W // SS, SS, 4).mean((1, 3)); a = p[..., 3:]; im = np.dstack([p[..., :3] / np.maximum(a, 1e-6), a]); cv2.imwrite(f"{OUT}/{n}.png", (im.clip(0, 1) * 255).round().astype(np.uint8))

def plate(s, d, top=TOP, low=LOW, a=.96, line=EDGE, span=None, glow=.9):
    s.put(d, INK, 1); s.put(d + 2.0, top, a, low, span); s.line(d + 2.0, 1.1, line, .55); s.line(d + 2.0, 1.3, "8ea2d8", glow, s.y - (span[0] if span else 0) - 7)
def key(n, top, low, lip, light):
    s = Sheet(96, 44, 4); d = s.box(0, 0, 96, 44, 9); s.put(d, INK); s.put(d + 1.8, lip); f = np.maximum(s.box(1.8, 1.8, 94.2, 38.6, 7.4), -99); s.put(f, top, 1, low, (2, 38)); s.line(f, 1.3, light, .75, s.y - 7); s.line(f, 1.0, light, .22); s.save(n)
s = Sheet(220, 220, 10); d = s.box(0, 0, 220, 220, 15); s.shade(d); plate(s, d); s.save("panel")
s = Sheet(120, 120, 10); d = s.box(0, 0, 120, 120, 10); s.shade(d); plate(s, d, "22305a", "182243", .97); s.save("tip")
key("button_off", "2f3f6e", "25325a", "131b36", "9db0e6"); key("button_hot", "4a62a6", "3a4f8c", "1b2750", "d3defc"); key("button_on", "ff7440", "e8372a", "8a1524", "ffd9a8")
s = Sheet(64, 64, 4); d = s.box(0, 0, 64, 64, 11); h = s.box(5, 5, 59, 59, 7); s.put(np.maximum(d, -h), INK); s.put(np.maximum(d + 1.6, -s.box(4.2, 4.2, 59.8, 59.8, 7.6)), "c3cdec", 1, "7f8dba"); s.save("slot")
s = Sheet(64, 64, 4); d = s.box(0, 0, 64, 64, 10); s.put(d, INK, .9); s.put(d + 1.8, WELL, .95, "17203c"); s.line(d + 1.8, 1.1, EDGE, .45); s.save("empty")
s = Sheet(132, 132, 10); q = s.ball(66, 66, 0); s.shade(q - 62, .5, hole=q - 47); s.put(np.maximum(q - 63, 46.5 - q), INK); s.put(np.maximum(q - 61, 49 - q), "33457a", 1, "1c2850"); s.line(q - 61, 1.4, "a9bbee", .8, s.y - 40); s.put(np.maximum(q - 50.6, 49 - q), CREAM, .9); s.save("medal")
s = Sheet(64, 64, 4); q = s.ball(32, 32, 0); s.put(np.maximum(q - 31.5, 26 - q), INK); s.put(np.maximum(q - 30, 27.4 - q), "c3cdec", 1, "7f8dba"); s.save("ring")
s = Sheet(860, 150, 10); d = s.box(34, 8, 860, 200, 18); s.shade(d, .5, 6, 0); plate(s, d, "1d2a4e", "0f1730", .95, span=(8, 150))
for x0, x1 in ((128, 278), (282, 634), (638, 768), (772, 852)): b = s.box(x0, 20, x1, 200, 10); s.put(b, WELL, .62); s.line(b, 1.0, EDGE, .35)
s.save("dock")
s = Sheet(420, 78, 10); L = np.maximum(s.box(0, -40, 176, 42, 13), -s.ball(210, 34, 43)); Rr = np.maximum(s.box(244, -40, 420, 42, 13), -s.ball(210, 34, 43))
for m, c, e, l in ((L, "1c7a57", "10412f", "7be3b4"), (Rr, "b5342a", "5c1620", "ffb08c")): s.shade(m, .4, 4, 2); s.put(m, INK); s.put(m + 2, c, .97, e, (0, 42)); s.line(m + 2, 1.2, l, .55)
q = s.ball(210, 34, 0); s.shade(q - 40, .5, 5, 2); s.put(q - 41, INK); s.put(q - 39, "33457a", 1, "17213f", (-4, 74)); s.line(q - 39, 1.4, "a9bbee", .8, s.y - 20); s.put(q - 33, INK, .75); s.put(q - 32, WELL, .9, "1a2546", (4, 66)); s.save("top")
s = Sheet(328, 214, 10); o = s.box(0, 0, 328, 214, 14); h = s.box(12, 12, 316, 202, 5); s.shade(o, .5, hole=h); s.put(np.maximum(o, -h), INK); s.put(np.maximum(o + 2, -h + 1.6), "2a3964", 1, "162042"); s.line(o + 2, 1.2, "8ea2d8", .8, s.y - 9); s.line(o + 2, 1.0, EDGE, .5); s.save("map")
s = Sheet(120, 16, 2); d = s.box(0, 0, 120, 16, 6); s.put(np.maximum(d, -s.box(2, 2, 118, 14, 4.4)), INK); s.line(d + .6, .8, "6f80b4", .6); s.save("tube")
# a card for one hero in the choice of heroes: a frame that is tinted, and the glow behind the chosen one
s = Sheet(72, 88, 6); d = s.box(0, 0, 72, 88, 11); s.shade(d, .5, 4, 2, hole=s.box(4.4, 4.4, 67.6, 83.6, 7.4)); s.put(np.maximum(d, -s.box(4.4, 4.4, 67.6, 83.6, 7.4)), INK); s.put(np.maximum(d + 1.8, -s.box(3.6, 3.6, 68.4, 84.4, 8)), "ffffff", 1, "c4cbe0"); s.save("card")
# two stripes of an awning, repeated along the top of a panel
s = Sheet(52, 46, 0); n = 26; u = np.abs(s.x % n - n / 2); d = np.where(s.y < 28, -1.0 - np.minimum(s.y, 28 - s.y) * 0, np.hypot(u, s.y - 28) - n / 2); d = np.maximum(d, 6 - s.y)
s.shade(d, .35, 3, 2); s.put(np.where(s.y < 28, d, np.hypot(u, s.y - 28) - n / 2 - 1.6), INK); red = (np.floor(s.x / n) % 2 == 0)[..., None]; col = np.where(red, hexa("ee3c28"), hexa("fff3dc")) * (.74 + .26 * np.clip((s.y - 6) / 14, 0, 1))[..., None]
s.put(np.maximum(d, u - n / 2 + .5), col); s.put(np.maximum(np.maximum(d, u - n / 2 + .5), 34 - s.y - 3 * 0), np.where(red, hexa("c3241c"), hexa("e8d8b8")), .8); s.put(s.box(-9, 2, 61, 9, 3), INK); s.put(s.box(-9, 3.4, 61, 7.6, 2), "ffb54a"); s.save("awning")
