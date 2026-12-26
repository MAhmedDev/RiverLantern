"""Drawing small pictures in the manner of the logo: big shapes, a dark ink edge, light from the upper left, a glowing ground. Everything is given in units
of a hundredth of the picture, y down. Used by tools/make_ability_icons.py."""
import cv2, numpy as np
def canvas(n=192, high=1.0, ss=3):
    """How large the picture is: n dots wide; high: its height over its width. Drawn ss times finer. Called anew for the large drawings of docs/cast."""
    global N, SS, S, T, U, yy, xx
    N, SS = n, ss; S, T = n * ss, int(round(n * high)) * ss; U = S / 100; yy, xx = (np.mgrid[0:T, 0:S].astype(np.float32) + .5) / U
canvas(); FIT = (1.0, 0.0, 0.0)          # shapes are drawn this much smaller and moved this far, for a margin
EDGE = 2.4          # how wide the ink round a shape is, where nothing else is said
rgb = lambda h: np.array([int(h[i:i + 2], 16) for i in (4, 2, 0)], np.float32) / 255 if isinstance(h, str) else np.asarray(h, np.float32)
INK = rgb("0a0d1c"); sm = lambda x, a, b: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1)); G = lambda m, r: cv2.GaussianBlur(m, (0, 0), max(r * U, .1))
def turn(p, deg=0, at=(50, 50), k=1.0, by=(0, 0)): a = np.radians(deg); c, s = np.cos(a), np.sin(a); q = (np.asarray(p, float) - at) * k; return np.stack([q[:, 0] * c - q[:, 1] * s, q[:, 0] * s + q[:, 1] * c], 1) + at + np.asarray(by, float)
def path(d):
    """An outline: M x y, L x y, C with two handles, Q with one."""
    out, t, i = [], d.split(), 0
    while i < len(t):
        n = {"M": 2, "L": 2, "C": 6, "Q": 4}[t[i]]; v = np.array([float(x) for x in t[i + 1:i + 1 + n]]).reshape(-1, 2); c = t[i]; i += 1 + n
        if c == "M": out.append(v[0]); continue
        p = out[-1]; s = np.linspace(0, 1, 2 if c == "L" else 24)[1:, None]
        out += list(p + (v[0] - p) * s if c == "L" else (1 - s) ** 2 * p + 2 * (1 - s) * s * v[0] + s * s * v[1] if c == "Q" else (1 - s) ** 3 * p + 3 * (1 - s) ** 2 * s * v[0] + 3 * (1 - s) * s * s * v[1] + s ** 3 * v[2])
    return np.array(out)
def oval(x, y, a, b=None, deg=0, t0=0, t1=360): t = np.radians(np.linspace(t0, t1, 72)); return turn(np.stack([x + a * np.cos(t), y + (b or a) * np.sin(t)], 1), deg, (x, y))
def box(x0, y0, x1, y1, r=2, deg=0, at=None):
    r = min(r, abs(x1 - x0) / 2, abs(y1 - y0) / 2); p = np.vstack([oval(cx, cy, r, r, 0, a, a + 90) for cx, cy, a in ((x1 - r, y1 - r, 0), (x0 + r, y1 - r, 90), (x0 + r, y0 + r, 180), (x1 - r, y0 + r, 270))]); return turn(p, deg, at or ((x0 + x1) / 2, (y0 + y1) / 2))
def tape(d, w0, w1=None, w2=None):
    """A band along a line, w0 wide at its start, w1 in the middle, w2 at the end."""
    p = path(d) if isinstance(d, str) else np.asarray(d, float); l = np.r_[0, np.cumsum(np.hypot(*np.diff(p, axis=0).T))]; q = np.linspace(0, l[-1], 60); p = np.stack([np.interp(q, l, p[:, i]) for i in (0, 1)], 1)
    w1 = w0 if w1 is None else w1; w = np.interp(np.linspace(0, 1, 60), [0, .5, 1], [w0, w1, w1 if w2 is None else w2]) / 2; g = np.gradient(p, axis=0); g /= np.maximum(np.hypot(*g.T), 1e-6)[:, None]; n = np.stack([-g[:, 1], g[:, 0]], 1) * w[:, None]
    a = np.degrees(np.arctan2(*g[-1][::-1])); b = np.degrees(np.arctan2(*g[0][::-1])); return np.vstack([p + n, oval(*p[-1], max(w[-1], .05), None, 0, a + 90, a - 90), (p - n)[::-1], oval(*p[0], max(w[0], .05), None, 0, b - 90, b - 270)])
def star(x, y, R, r, n=5, deg=-90): a = np.radians(deg + np.arange(2 * n) * 180 / n); q = np.where(np.arange(2 * n) % 2, r, R); return np.stack([x + q * np.cos(a), y + q * np.sin(a)], 1)
def fill(*ps):
    m = np.zeros((T, S), np.uint8); cv2.fillPoly(m, [np.round((p * FIT[0] + FIT[1:]) * U * 16).astype(np.int32) for p in ps], 255, cv2.LINE_AA, 4); return m.astype(np.float32) / 255
def dist(m): return cv2.distanceTransform((m > .5).astype(np.uint8), cv2.DIST_L2, 5) / U
def grow(m, r): return np.clip((r - cv2.distanceTransform((m < .5).astype(np.uint8), cv2.DIST_L2, 5) / U) * U + .5, 0, 1)

class Mask(np.ndarray):
    def __bool__(s): return False          # so that several shapes can be put down in one line: s.put(...) or s.flat(...)

class Icon:
    def __init__(s, lit, deep, how="rays", at=(50, 50), seed=0):
        """The ground: lit in the middle, deep at the corners. how: rays, speed (streaks flying to the right and up), rings, swirl, plain."""
        lit, deep = rgb(lit), rgb(deep); d = np.hypot(xx - at[0], yy - at[1]); t = sm(d, 4, 74 * T / S)[..., None]; s.c = lit * (1 - t) + deep * t; a = np.arctan2(yy - at[1], xx - at[0]); g = np.random.default_rng(seed); hi = np.minimum(lit * 1.25 + .10, 1)
        if how == "rays": k = sm(np.cos(a * 11 + seed), .15, .45) * sm(d, 10, 45) * .34; s.mix(k, hi)
        if how == "speed":
            u, v = (xx * .94 - yy * .34), (xx * .34 + yy * .94)
            for _ in range(15): y0, w, x0, l = g.uniform(5, 125), g.uniform(.6, 3.2), g.uniform(-50, 55), g.uniform(25, 70); s.mix(sm(w - np.abs(v - y0) * 1.0, 0, .7) * sm(u, x0, x0 + l * .9) * (1 - sm(u, x0 + l * .92, x0 + l)) * .50, hi)
        if how == "rings":
            for r in (20, 31, 42, 53): s.mix(np.clip(1.5 - np.abs(d - r), 0, 1) * (.62 - r * .007), hi)
        if how == "swirl": s.mix(sm(np.sin(a * 3 + d * .16 + seed), .25, .75) * sm(d, 8, 40) * .36, hi)
        s.mix(sm(np.maximum(np.abs(xx - 50), np.abs(yy - T / U / 2) - T / U / 2 + 50), 38, 52) * .45, INK); s.all = np.zeros((T, S), np.float32)
    def mix(s, m, c): m = np.clip(m, 0, 1)[..., None]; s.c = s.c * (1 - m) + rgb(c) * m if not (isinstance(c, np.ndarray) and c.ndim == 3) else s.c * (1 - m) + c * m
    def glow(s, m, c, r=5, a=.8): m = fill(m) if isinstance(m, np.ndarray) and m.ndim == 2 and m.shape[1] == 2 else m; g = np.clip(G(m, r) * a * 1.6, 0, 1)[..., None]; s.c = 1 - (1 - s.c) * (1 - rgb(c) * g)
    def put(s, ps, c, ink=None, fat=7, shine=.35, low=None, cut=None, drop=True, on=None):
        """A shape: ps outline(s); fat: how round it looks; shine: highlight; low: colour at its foot; cut: holes; on: only inside this mask."""
        ink = EDGE if ink is None else ink; ps = [ps] if isinstance(ps, np.ndarray) else ps; q = np.vstack(ps) * FIT[0] + FIT[1:]; e = ink + 9; x0, y0 = (int(max(v, 0)) for v in (q.min(0) - e) * U); x1, y1 = int(min((q[:, 0].max() + e) * U, S)), int(min((q[:, 1].max() + e) * U, T)); out = np.zeros((T, S), np.float32)
        if x1 - x0 < 3 or y1 - y0 < 3: s.last = out; return out.view(Mask)
        w = np.s_[y0:y1, x0:x1]; m = np.maximum.reduce([fill(p) for p in ps])
        if cut is not None: m = m * (1 - np.maximum.reduce([fill(p) for p in ([cut] if isinstance(cut, np.ndarray) else cut)]))
        if on is not None: m = m * np.asarray(on)
        out = m; m = m[w]; keep, s.c = s.c, s.c[w].copy()                      # only the part of the picture round the shape is worked on
        if ink and drop: e = grow(m, ink); s.mix(G(np.roll(e, (int(2.6 * U), int(1.4 * U)), (0, 1)), 1.8) * .5, INK)
        if ink: s.mix(grow(m, ink), INK)
        c = rgb(c); ys = np.where(m.max(1) > .5)[0]; Y = yy[w]
        if low is not None and len(ys): t = np.clip((Y - Y[ys[0], 0]) / max((ys[-1] - ys[0]) / U, 1), 0, 1)[..., None]; c = c * (1 - t) + rgb(low) * t
        else: c = np.broadcast_to(c, s.c.shape)
        d = np.minimum(dist(m) / fat, 1); h = G(np.sqrt(np.clip(1 - (1 - d) ** 2, 0, 1)) * fat, .5); gy, gx = np.gradient(h, 1 / U); nz = 1 / np.sqrt(gx * gx + gy * gy + 1); l = (gx * .52 + gy * .68) * nz + .52 * nz
        shade = c * np.array([.62, .42, .40], np.float32); light = np.minimum(c * 1.16 + np.array([.03, .07, .10], np.float32), 1); t = sm(l, .02, .50)[..., None]; q = shade * (1 - t) + c * t; t = sm(l, .60, .92)[..., None]; q = q * (1 - t) + light * t
        q = q + (sm(l, .86, .985) * shine)[..., None] * (1 - q); back = sm(-(gx * .6 + gy * .8) * nz, .35, .85) * .30; q = q * (1 - back[..., None]) + np.minimum(c * .8 + np.array([.35, .22, .12], np.float32), 1) * back[..., None]
        s.mix(m, q.astype(np.float32)); keep[w] = s.c; s.c = keep; s.all = np.maximum(s.all, out); s.last = out; return out.view(Mask)
    def flat(s, ps, c, a=1.0, on=None): ps = [ps] if isinstance(ps, np.ndarray) else ps; m = np.maximum.reduce([fill(p) for p in ps]); s.mix(m * a * (1 if on is None else on), c)
    def swoosh(s, d, w, c="ffffff", a=.95, ink=1.6): p = tape(d, .4, w, .2); s.mix(grow(fill(p), ink) * .8, INK); s.glow(p, c, 3, .5); s.flat(p, c, a)
    def done(s):
        s.mix(np.clip(1.2 - np.minimum(np.minimum(xx, 100 - xx), np.minimum(yy, T / U - yy)), 0, 1) * .8, INK); c = np.clip(s.c, 0, 1); g = c.mean(2, keepdims=True); c = np.clip(g + (c - g) * 1.12, 0, 1)
        return (cv2.resize(c, (S // SS, T // SS), interpolation=cv2.INTER_AREA) * 255 + .5).astype(np.uint8)
