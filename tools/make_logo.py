"""The game's logo, one drawing for the title, the loading screen and the window icon.   tools/make_logo.sh
RIVER stands in water, RIVALS glows like an oven, a river winds between them and two small boats steam at each other on it.
The seven letters are our own, drawn here as outlines; no font is used."""
import sys
import cv2, numpy as np
OUT, ICON = sys.argv[1], sys.argv[2]; K = float(sys.argv[3]) if len(sys.argv) > 3 else 1.0          # K: 0.5 for a quick look
W, H = int(2720 * K), int(1280 * K)
rgb = lambda h: np.array([int(h[i:i + 2], 16) for i in (4, 2, 0)], np.float32) / 255
INK, NIGHT = rgb("0b1226"), rgb("060a18")

# ---- letters: height 1, y up. L x y: straight on. C: a curve with two handles.
def path(d):
    out = []; t = d.split(); i = 0
    while i < len(t):
        c = t[i]; n = {"M": 2, "L": 2, "C": 6}[c]; v = [float(x) for x in t[i + 1:i + 1 + n]]; i += 1 + n
        if c == "M": out.append((v[0], v[1])); continue
        p0 = np.array(out[-1])
        if c == "L": out += [tuple(p0 + (np.array(v) - p0) * s) for s in np.linspace(0, 1, 13)[1:]]
        else:
            a, b, e = np.array(v[:2]), np.array(v[2:4]), np.array(v[4:]); out += [tuple((1 - s) ** 3 * p0 + 3 * (1 - s) ** 2 * s * a + 3 * (1 - s) * s * s * b + s ** 3 * e) for s in np.linspace(0, 1, 29)[1:]]
    return np.array(out)
def stroke(d, w0, w1):
    p = path(d); g = np.gradient(p, axis=0); g /= np.hypot(*g.T)[:, None]; n = np.stack([-g[:, 1], g[:, 0]], 1); t = np.linspace(0, 1, len(p)); w = (w0 + (w1 - w0) * np.sin(np.pi * t))[:, None]
    return np.vstack([p + n * w, (p - n * w)[::-1]])
R = (.90, [path("M 0 0 L -.03 1 L .44 1 C .74 1 .84 .87 .84 .69 C .84 .53 .75 .44 .64 .40 L .93 -.05 L .56 0 L .375 .345 L .305 .345 L .315 0 L 0 0"), path("M .30 .78 L .42 .78 C .50 .78 .53 .745 .53 .69 C .53 .625 .49 .585 .42 .585 L .305 .585 L .30 .78")])
I = (.32, [path("M .01 0 L -.02 1 L .335 1 L .315 0 L .01 0")])
V = (.90, [path("M -.04 1 L .30 1 L .455 .42 L .60 1 L .94 1 L .625 0 L .275 0 L -.04 1")])
E = (.66, [path("M 0 0 L -.03 1 L .66 1 L .615 .755 L .295 .755 L .30 .62 L .56 .62 L .55 .39 L .305 .39 L .31 .245 L .63 .245 L .69 0 L 0 0")])
A = (.93, [path("M -.03 0 L .29 1 L .64 1 L .97 0 L .63 0 L .585 .165 L .36 .165 L .315 0 L -.03 0"), path("M .405 .365 L .535 .365 L .468 .66 L .405 .365")])
LL = (.62, [path("M 0 0 L -.03 1 L .305 1 L .31 .26 L .61 .26 L .66 0 L 0 0")])
S = (.74, [stroke("M .665 .715 C .60 .84 .48 .865 .37 .865 C .20 .865 .145 .79 .145 .715 C .145 .60 .25 .56 .37 .515 C .50 .465 .595 .41 .595 .285 C .595 .19 .51 .135 .36 .135 C .22 .135 .11 .18 .02 .285", .125, .150)])
def word(ls, kern):
    x = 0; out = []
    for i, (w, cs) in enumerate(ls): out.append([c + [x, 0] for c in cs]); x += w + kern[i]
    lo = min(c[:, 0].min() for l in out for c in l); hi = max(c[:, 0].max() for l in out for c in l); return [[np.stack([(c[:, 0] - lo) / (hi - lo), c[:, 1]], 1) for c in l] for l in out]
UP = word([R, I, V, E, R], [.035, .055, .045, .045, 0]); LOW = word([R, I, V, A, LL, S], [.035, .055, -.17, .045, .02, 0])

# ---- the space they fill: outer edges bulge, the river bends in between
C = 1360; X0, X1 = C - 960, C + 960; mid = lambda x: 655 + 40 * np.sin((x - C) / 1900 * 2 * np.pi) ; bend = lambda x: ((x - C) / 950) ** 2
GAP = 62; roof = lambda x: 92 + 78 * bend(x) - 26 * (x - C) / 950; floor = lambda x: 1150 - 62 * bend(x) - 26 * (x - C) / 950
def warp(c, top, bot): x = X0 + c[:, 0] * (X1 - X0); y = bot(x) + (top(x) - bot(x)) * c[:, 1]; return np.stack([x, y], 1)
SS = 2
def fill(polys, w=W, h=H):
    m = np.zeros((h * SS, w * SS), np.uint8); cv2.fillPoly(m, [np.round(p * K * SS * 16).astype(np.int32) for p in polys], 255, cv2.LINE_AA, 4); return cv2.resize(m, (w, h), interpolation=cv2.INTER_AREA).astype(np.float32) / 255
up = [fill([warp(c, roof, lambda x: mid(x) - GAP) for c in l]) for l in UP]; low = [fill([warp(c, lambda x: mid(x) + GAP, floor) for c in l]) for l in LOW]
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32) / K
G = lambda m, r: cv2.GaussianBlur(m, (0, 0), r * K); st = lambda x, a, b: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
inside = lambda m: cv2.distanceTransform((m > .5).astype(np.uint8), cv2.DIST_L2, 5) / K
grow = lambda m, r: np.clip(r + .5 / K - cv2.distanceTransform((m < .5).astype(np.uint8), cv2.DIST_L2, 5) / K, 0, 1 / K) * K if r > 0 else m
def drop(m, dx, dy, n): return np.maximum.reduce([cv2.warpAffine(m, np.float32([[1, 0, dx * K * i / n], [0, 1, dy * K * i / n]]), (W, H)) for i in range(n + 1)])
col = np.zeros((H, W, 3), np.float32); alpha = np.zeros((H, W), np.float32)
def lay(m, c):
    global col, alpha
    m = np.clip(m, 0, 1); a = m + alpha * (1 - m); col = np.where(a[..., None] > 1e-5, (np.asarray(c, np.float32) * m[..., None] + col * (alpha * (1 - m))[..., None]) / np.maximum(a, 1e-5)[..., None], col); alpha = a
def ramp(t, *stops): t = np.clip(t, 0, 1); at = [s[0] for s in stops]; cs = np.array([rgb(s[1]) for s in stops]); return np.dstack([np.interp(t, at, cs[:, i]) for i in range(3)]).astype(np.float32)

# ---- the river, wider than the words, thin at its ends
L0, L1 = 70, 2650
def band(off): xs = np.linspace(L0, L1, 240); t = (xs - L0) / (L1 - L0); w = off * np.clip(np.sin(np.pi * np.clip(t, 0.0, 1)) * 3.2, 0, 1) ** .7; return xs, w
xs, w = band(46); ripple = 5 * np.sin(xs / 41); river = fill([np.vstack([np.stack([xs, mid(xs) - w + ripple], 1), np.stack([xs, mid(xs) + w + 4 * np.sin(xs / 53 + 1)], 1)[::-1]])])

# ---- two boats
def boat(cx, face, hull, sail):
    cy = float(mid(cx)) - 40; T = lambda pts: np.array([(cx + face * x * 1.62, cy + y * 1.62) for x, y in pts], np.float64)
    parts = [(T([(-66, -14), (74, -26), (52, 26), (-46, 26)]), hull), (T([(-40, -52), (10, -52), (14, -20), (-40, -16)]), "f7ead0"), (T([(-28, -92), (-4, -92), (-2, -50), (-30, -50)]), hull), (T([(-28, -80), (-4, -80), (-4, -68), (-29, -68)]), "f7ead0")]
    puffs = [(-30, -116, 17), (-50, -138, 22), (-82, -152, 27)]
    return parts, [(cx + face * x * 1.62, cy + y * 1.62, r * 1.62) for x, y, r in puffs], T([(-34, -42), (-20, -42), (-20, -30), (-34, -30)]), T([(-10, -42), (4, -42), (4, -31), (-10, -31)]), sail
AT = (C - 1105, C + 1105); boats = [boat(AT[0], 1, "1f9d63", ""), boat(AT[1], -1, "e8432a", "")]

letters = np.maximum.reduce(up + low); steam = np.zeros((H, W), np.float32)
for _, ps, *_r in boats:
    for x, y, r in ps: cv2.circle(steam, (int(x * K), int(y * K)), int(r * K), 1.0, -1, cv2.LINE_AA)
wood = np.maximum.reduce([fill([p]) for b in boats for p, _ in b[0]])
# ---- from the back: night all round, sides, faces
whole = np.maximum(np.maximum(drop(letters, 0, 46, 24), river), np.maximum(wood, steam)); lay(grow(whole, 30), NIGHT)
lay(grow(np.maximum(np.maximum(letters, river), wood), 17), INK)
deep = lambda ls, dy: drop(np.maximum.reduce(ls), 0, dy, 24)
lay(deep(low, 40), ramp((yy - 700) / 480, (0, "7a1420"), (1, "4a0d1c")))
def face(m, tone, width, lo, hi):
    """Chiselled: a bevel all round, lit from the upper left, and the tone in the middle."""
    f = 3; big = cv2.resize(m, None, fx=f, fy=f, interpolation=cv2.INTER_CUBIC); d = cv2.distanceTransform((big > .5).astype(np.uint8), cv2.DIST_L2, cv2.DIST_MASK_PRECISE) / K / f
    e = cv2.GaussianBlur(np.minimum(d, width + 3), (0, 0), 2.2 * K * f); gy, gx = np.gradient(e); n = np.hypot(gx, gy) + 1e-5; small = lambda q: cv2.resize(q, (W, H), interpolation=cv2.INTER_AREA)
    li = small((gx * .50 + gy * .86) / n); d = small(d)
    on = 1 - st(d, width - 1.5, width + 1.0); c = tone; up_ = np.clip(li, 0, 1)[..., None]; dn = np.clip(-li, 0, 1)[..., None]
    c = c * (1 - up_ * on[..., None] * .75) + rgb(hi) * up_ * on[..., None] * .75; c = c * (1 - dn * on[..., None] * .62) + rgb(lo) * dn * on[..., None] * .62; return c
# RIVALS: an oven's mouth, dark red above, white-hot at the foot
rng = np.random.default_rng(4); noise = lambda sx, sy: (lambda n: (n - n.mean()) / n.std())(cv2.resize(cv2.GaussianBlur(rng.standard_normal((int(1280 / sy) + 4, int(2720 / sx) + 4)).astype(np.float32), (0, 0), 1.0), (W, H), interpolation=cv2.INTER_CUBIC))
span = lambda a, b: (yy - a(xx)) / (b(xx) - a(xx))
v = span(lambda x: mid(x) + GAP, floor); lick = .075 * noise(38, 120) + .05 * np.sin(xx / 47 + 3 * v)
hot = ramp(v + lick, (.0, "d6242a"), (.30, "ee3d24"), (.55, "ff6a1f"), (.78, "ffa62b"), (1.0, "ffe27a"))
tongue = st(v + lick * 1.6, .60, .625); hot = hot * (1 - .30 * tongue[..., None]) + rgb("ffd65a") * .30 * tongue[..., None]
# RIVER: sunlit above, standing in water below
u = span(roof, lambda x: mid(x) - GAP); dry = ramp(u, (0, "fffdf2"), (.45, "fff0c8"), (.72, "ffdf9c"))
line = .60 + .035 * np.sin(xx / 66 + .6) + .018 * np.sin(xx / 27); wet = ramp((u - line) / .42, (0, "35d0c8"), (.45, "1697b4"), (1, "0f5f93")); caust = st(np.abs(noise(70, 26)), .0, .16); wet = wet * (1 - .20 * (1 - caust)[..., None] ) + rgb("c9fff2") * .20 * (1 - caust)[..., None]
in_ = st(u - line, 0, .006); cold = dry * (1 - in_[..., None]) + wet * in_[..., None]; foam = (st(u - line, -.022, -.016) * (1 - st(u - line, .004, .010))); cold = cold * (1 - foam[..., None]) + rgb("ffffff") * foam[..., None]
lay(deep(up, 40) * 1.0, ramp((yy - 150) / 520, (0, "a8702f"), (.55, "7d4a22"), (.62, "0d4a72"), (1, "0a3358")))
# the river lies over the sides of the upper word and under the lower one
lay(grow(river, 10), INK); t = (yy - mid(xx)) / 46; body = ramp((t + 1) / 2, (0, "7cf0dc"), (.25, "2cc4c4"), (.7, "1384b0"), (1, "0d5a94")); streak = st(np.sin(xx / 60 + 2.2 * np.sin(yy / 13) + noise(180, 40) * .9 + t * 2), .80, .90) * (np.abs(t) < .72); lay(river, body * (1 - .8 * streak[..., None]) + rgb("eafff8") * .8 * streak[..., None])
for l in low: lay(grow(l, 9), INK)
lay(np.maximum.reduce(low), face(np.maximum.reduce(low), hot, 15, "8f1622", "fff0b0"))
for l in up: lay(grow(l, 9), INK)
lay(np.maximum.reduce(up), face(np.maximum.reduce(up), cold, 15, "b9813c", "ffffff"))
lay(np.maximum.reduce(up) * in_ * (1 - st(inside(np.maximum.reduce(up)), 13, 15.5)) * .55, rgb("0c4f86"))
# steam, then boats
lay(grow(steam, 9), INK); lay(steam, ramp(np.clip((yy - 440) / 160, 0, 1), (0, "ffffff"), (1, "cfe0ea")))
for parts, _, w1, w2, _s in boats:
    lay(grow(np.maximum.reduce([fill([p]) for p, _ in parts]), 10), INK)
    for p, c in parts: m = fill([p]); lay(m, rgb(c)); lay(m * (1 - st(inside(m), 5, 7)) * (yy > p[:, 1].mean()), rgb(c) * .62)
    lay(fill([w1]), INK); lay(fill([w2]), INK)
bow = np.zeros((H, W), np.float32)
for cx in AT: xs = np.linspace(cx - 150, cx + 150, 60); bow = np.maximum(bow, fill([np.vstack([np.stack([xs, mid(xs) + 6 + 9 * np.sin(xs / 13)], 1), np.stack([xs, mid(xs) + 52 * np.sqrt(np.clip(1 - ((xs - cx) / 150) ** 2, 0, 1))], 1)[::-1]])]))
lay(bow, ramp((yy - 600) / 100, (0, "56e0d4"), (1, "1384b0"))); lay(bow * (1 - st(inside(bow), 6, 8)) * (yy < mid(xx) + 6), rgb("f2fffb"))

def write(path, wide):
    im = (np.dstack([col, alpha]) * 255).round().clip(0, 255).astype(np.float32); ys, xs = np.where(im[..., 3] > 6); im = im[ys.min():ys.max() + 1, xs.min():xs.max() + 1]; a = im[..., 3:] / 255
    im = cv2.resize(np.dstack([im[..., :3] * a, im[..., 3]]), (wide, round(wide * im.shape[0] / im.shape[1])), interpolation=cv2.INTER_AREA); a = np.maximum(im[..., 3:] / 255, 1e-3)
    im = np.dstack([im[..., :3] / a, im[..., 3]]).round().clip(0, 255).astype(np.uint8); cv2.imwrite(path, im, [cv2.IMWRITE_WEBP_QUALITY, 96] if path.endswith("webp") else []); print(path, im.shape)
write(OUT, 1500)

# ---- the window icon: one R, water above, embers below, the river through its waist
col = np.zeros((H, W, 3), np.float32); alpha = np.zeros((H, W), np.float32); s = 1000; x0, y0 = C - 440, 1120
big = fill([np.stack([x0 + c[:, 0] * s, y0 - c[:, 1] * s], 1) for c in R[1]]); wave = 640 + 34 * np.sin((xx - C) / 150); cut = st(yy - wave, -1, 1)
frame = fill([np.stack([C + 590 * np.sign(np.cos(a)) * np.abs(np.cos(a)) ** .42, 640 + 590 * np.sign(np.sin(a)) * np.abs(np.sin(a)) ** .42], 1) for a in [np.linspace(0, 2 * np.pi, 400)]])
lay(frame, ramp((yy - 60) / 1160, (0, "1f6f8f"), (.5, "123a63"), (.52, "4a1026"), (1, "7a1a26"))); lay(frame * (1 - st(inside(frame), 26, 30)), INK)
lay(grow(drop(big, 0, 40, 20), 24) * frame, NIGHT)
line = 330 + 16 * np.sin(xx / 70); above = ramp((yy - 120) / 210, (0, "fffdf2"), (1, "ffe2a6")); sea = ramp((yy - 330) / 300, (0, "35d0c8"), (1, "0f5f93")); w_ = st(yy - line, -1, 1)[..., None]; above = above * (1 - w_) + sea * w_
v = (yy - 640) / 480; below = ramp(v, (0, "e02b28"), (.35, "ff5a22"), (.7, "ffa62b"), (1, "ffe27a")); lay(big, face(big, above * (1 - cut[..., None]) + below * cut[..., None], 24, "6b3a2a", "ffffff"))
belt = np.clip(st(yy - wave, -46, -43) - st(yy - wave, 43, 46), 0, 1) * (inside(frame) > 28); lay(np.clip(st(yy - wave, -60, -57) - st(yy - wave, 57, 60), 0, 1) * (inside(frame) > 28), INK)
lay(belt, ramp((yy - wave + 46) / 92, (0, "7cf0dc"), (.4, "2cc4c4"), (1, "0d5a94"))); lay(belt * (st(np.sin(xx / 58 + 2 * np.sin(yy / 13)), .82, .92)), rgb("eafff8")); write(ICON, 256)
