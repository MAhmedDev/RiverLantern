"""Step 2 of the pictures on the loading screen (tools/make_loading.sh): turns the photographs of step 1 into a printed poster: a few flat tones
with hard edges, drawn over in ink. Heroes in DRAWN (make_loading.gd) are drawn from their plain paint instead, see drawn().   make_loading.py <folder of step 1> <art/loading> [heroes|places|extras]
Everything comes in the size of the small boxes, and in <art/loading>/big once more for the big frame in the middle."""
import json, os, sys
import cv2, numpy as np

RAW, OUT = sys.argv[1], sys.argv[2]; os.makedirs(OUT + "/big", exist_ok=True)
WHAT = sys.argv[3] if len(sys.argv) > 3 else "all"
INK = np.array([26, 14, 12], np.float32)          # blue, green, red: warm near-black
STEPS = np.array([0.0, 0.13, 0.27, 0.44, 0.63, 0.82, 1.0], np.float32)      # brightness goes to the nearest of these

def save(path, im): cv2.imwrite(path, im, [cv2.IMWRITE_WEBP_QUALITY, 95])

def small(im, by):
    im = im.astype(np.float32); al = im[..., 3:] / 255; im = cv2.resize(np.dstack([im[..., :3] * al, im[..., 3]]), None, fx=1 / by, fy=1 / by, interpolation=cv2.INTER_AREA)
    al = np.maximum(im[..., 3:] / 255, 1e-3)
    im = np.dstack([im[..., :3] / al, im[..., 3]]).round().clip(0, 255).astype(np.uint8); return im if im[..., 3].min() < 255 else im[..., :3]

def smooth(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)

def ell(d): return cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (int(d) | 1, int(d) | 1))

def flat(bgr, strength=1.0, crisp=0.018, rich=1.28, q=1.0):
    """Flat areas of paint. Fine texture goes first, then brightness falls into steps while the hue stays."""
    x = bgr
    for _ in range(4): x = cv2.bilateralFilter(x, int(11 * q) | 1, 30, 7 * q)
    lab = cv2.cvtColor(x.astype(np.float32) / 255, cv2.COLOR_BGR2LAB); L = lab[..., 0] / 100
    L = np.clip((L - 0.03) / 0.90, 0, 1) ** 0.88; y = np.zeros_like(L)
    for a, b in zip(STEPS[:-1], STEPS[1:]): y += (b - a) * smooth(L, (a + b) / 2 - crisp, (a + b) / 2 + crisp)
    L = L + (y - L) * strength
    lab[..., 0] = L * 100; lab[..., 1:] *= rich
    lab[..., 2] += (L - 0.5) * 9 * strength          # light is warm, shade is cool
    return np.clip(cv2.cvtColor(lab, cv2.COLOR_LAB2BGR), 0, 1) * 255

def lines(shape, light, a, q=1.0):
    """Where a surface turns away or something stands before something else, and where the paint changes."""
    s = cv2.GaussianBlur(shape.astype(np.float32) / 255, (0, 0), 0.8 * q); e = np.zeros(a.shape, np.float32)
    for c, w in ((0, 1.9), (1, 1.0), (2, 1.0)):
        gx = cv2.Sobel(s[..., c], cv2.CV_32F, 1, 0, ksize=3); gy = cv2.Sobel(s[..., c], cv2.CV_32F, 0, 1, ksize=3); e += w * np.hypot(gx, gy)
    ink = smooth(e * q, 0.62, 1.30)
    g = cv2.GaussianBlur(cv2.cvtColor(light, cv2.COLOR_BGR2GRAY).astype(np.float32) / 255, (0, 0), 1.2 * q)
    d = cv2.GaussianBlur(g, (0, 0), 1.0 * q) - 0.98 * cv2.GaussianBlur(g, (0, 0), 2.4 * q)
    ink = np.maximum(ink, 0.8 * smooth(-d, 0.022, 0.060) * smooth(g, 0.06, 0.22))          # dark paint needs no lines of its own
    ink = np.maximum(ink, 0.75 * cv2.dilate(ink, ell(3 * q)))
    return cv2.GaussianBlur(ink, (0, 0), 0.6 * q)

def hero(key):
    p = cv2.imread(f"{RAW}/{key}_light.png", cv2.IMREAD_UNCHANGED); q = cv2.imread(f"{RAW}/{key}_shape.png", cv2.IMREAD_UNCHANGED)
    a = p[..., 3].astype(np.float32) / 255; rgb = p[..., :3].copy(); hole = (a < 0.5).astype(np.uint8)
    rgb = cv2.inpaint(rgb, cv2.dilate(hole, np.ones((3, 3), np.uint8)) & (cv2.dilate(1 - hole, np.ones((13, 13), np.uint8))), 3, cv2.INPAINT_TELEA)
    s = a.shape[0] / 2600; f = s ** 0.6          # finer brushes than the size asks for: that is what makes it sharp
    paint = flat(rgb, q=f); ink = lines(q[..., :3], rgb, a, f) * smooth(a, 0.3, 0.9)
    col = paint * (1 - np.clip(ink, 0, 1)[..., None]) + INK * np.clip(ink, 0, 1)[..., None]
    solid = (a > 0.5).astype(np.uint8); r = ell(23 * s)
    rim = cv2.GaussianBlur(cv2.dilate(solid, r).astype(np.float32), (0, 0), 1.0)            # a heavy outline all round
    body = smooth(cv2.GaussianBlur(a, (0, 0), 0.7), 0.35, 0.85)[..., None]
    col = col * body + INK * (1 - body)
    out = np.dstack([col, np.clip(rim, 0, 1) * 255]).round().clip(0, 255).astype(np.uint8)
    ys, xs = np.where(out[..., 3] > 8); return out, (xs.min(), ys.min(), xs.max() + 1, ys.max() + 1)

def G(x, r): return cv2.GaussianBlur(x, (0, 0), r)
def lab(x): return cv2.cvtColor(np.clip(x, 0, 1).astype(np.float32), cv2.COLOR_BGR2LAB)
def bgr(x): return np.clip(cv2.cvtColor(x.astype(np.float32), cv2.COLOR_LAB2BGR), 0, 1)
def spread(x, open_, reach):
    """Blurs inside a shape but never across a line, `reach` pixels far. At half size: what it makes is soft anyway."""
    H, W = open_.shape; two = (W // 2, H // 2); w = (cv2.resize(open_.astype(np.float32), two, interpolation=cv2.INTER_AREA) > 0.99).astype(np.float32)
    many = x.ndim == 3; up = (lambda m: m[..., None]) if many else (lambda m: m); y = cv2.resize(x.astype(np.float32), two, interpolation=cv2.INTER_AREA) * up(w)
    d = 1.0 / np.maximum(cv2.blur(w, (5, 5)), 0.04) * w
    for i in range(int((reach / 2 / 1.41) ** 2)): y = cv2.blur(y, (5, 5)) * up(d)
    k = w.copy()
    for i in range(12):          # out over the lines, where the ink will be
        b = cv2.blur(k, (5, 5)); g = (k == 0) & (b > 0.001); y = np.where(up(g), cv2.blur(y * up(k), (5, 5)) / up(np.maximum(b, 1e-4)), y); k = np.maximum(k, g.astype(np.float32))
    return cv2.resize(np.where(up(k > 0), y, cv2.resize(x.astype(np.float32), two)), (W, H), interpolation=cv2.INTER_LINEAR)
def edge_of(f, r):
    k = ell(r); return cv2.dilate(f, k) - cv2.erode(f, k)

def drawn(key):
    """A hero drawn from plain paint, material and shape: a few clear tones to a surface, one smooth edge of shadow, a clean face."""
    rd = lambda n: cv2.imread(f"{RAW}/{key}_{n}.png", cv2.IMREAD_UNCHANGED)
    P, T, N = rd("paint"), rd("stuff"), rd("shape"); full = P.shape[0]
    ys, xs = np.where(P[..., 3] > 4); y0, x0 = max(ys.min() - 40, 0) & ~1, max(xs.min() - 40, 0) & ~1; cut = (slice(y0, (ys.max() + 40) & ~1), slice(x0, (xs.max() + 40) & ~1)); P, T, N = P[cut], T[cut], N[cut]
    a = P[..., 3].astype(np.float32) / 255; solid = (a > 0.5)
    hole = (a < 0.98).astype(np.uint8); near = cv2.dilate((a > 0.02).astype(np.uint8), ell(9)) & hole
    fill = lambda im: cv2.inpaint(im[..., :3], near, 3, cv2.INPAINT_TELEA).astype(np.float32) / 255
    P, T, N = fill(P), fill(T), fill(N)
    kind = np.rint(T[..., 2] * 10); ao = T[..., 1]; metal = T[..., 0]
    n = np.dstack([N[..., 2] * 2 - 1, N[..., 1] * 2 - 1]); z = N[..., 0]
    skin = kind == 0; eye = kind == 9; hair = kind == 4; met = (kind == 3) | (metal > 0.6)
    # ---- where lines go
    p = lab(P); q = cv2.bilateralFilter(p, 9, 14, 5)
    paint_e = np.sqrt(sum(edge_of(q[..., c] * w, 3) ** 2 for c, w in ((0, 1.0), (1, 0.8), (2, 0.8))))
    depth_e = edge_of(z, 3) * 4.0          # metres
    turn = np.sqrt(edge_of(G(n[..., 0], 1.2), 3) ** 2 + edge_of(G(n[..., 1], 1.2), 3) ** 2)
    e_paint = smooth(paint_e, 11, 20); e_depth = smooth(depth_e, 0.045, 0.09); e_turn = smooth(turn, 0.34, 0.60)
    e_turn = np.where(skin | hair | eye, e_turn * 0.0, e_turn)
    wall = (np.maximum(np.maximum(e_paint, e_depth), e_turn) < 0.4) & solid
    # ---- the paint: one flat colour per part
    base = p
    for _ in range(5): base = cv2.bilateralFilter(base, 15, 7, 9)
    wall = cv2.erode(wall.astype(np.uint8), ell(5)) > 0          # thick enough that no light leaks across
    m = skin & (p[..., 0] > 35) & solid
    if m.sum() > 500:
        med = np.median(base[m], axis=0); s = skin & (np.abs(base[..., 0] - med[0]) < 22) & (np.abs(base[..., 1] - med[1]) < 14)
        w = G(s.astype(np.float32), 1.0)[..., None]; base = base * (1 - w) + (med * np.array([0.72, 0.60, 0.72]) + base * np.array([0.28, 0.40, 0.28])) * w
    L = np.clip(base[..., 0], 0, 100) / 100; dark = 1 - smooth(L, 0.10, 0.30); chroma = np.hypot(base[..., 1], base[..., 2])
    lift = 0.13 + 0.09 * skin * smooth(L, 0.35, 0.5) + 1.02 * L ** 0.72 + 0.05 * smooth(chroma, 30, 60); base[..., 0] = 100 * np.clip(np.where(met, lift * 0.92, lift), 0, 0.965)
    base[..., 1:] *= (1.12 + 0.38 * smooth(chroma, 14, 40) * (1 - 0.6 * skin))[..., None]; hot = smooth(base[..., 1], 14, 34) * (base[..., 2] > 6); base[..., 1] += 13 * hot; base[..., 2] -= 3 * hot; base[..., 0] -= 5 * hot * skin; base[..., 1] += 3 * hair; base[..., 2] += 4 * hair + 5 * skin
    col = bgr(base)
    # ---- light: broad forms on cloth, finer ones on face and hair
    wide = spread(n, wall, 26); fine = spread(n, wall, 7); f = G((skin | hair | met | eye).astype(np.float32), 1.5)[..., None]; ns = wide * (1 - f) + fine * f
    nz = np.sqrt(np.clip(1 - (ns ** 2).sum(2), 0, 1)); aos = spread(ao, wall, 16)
    dot = lambda d: (ns[..., 0] * d[0] + ns[..., 1] * d[1] + nz * d[2]) / np.linalg.norm(d)
    aa = 0.012; cutoff = lambda v, t: smooth(v, t - aa, t + aa)
    lit = dot((0.62, 0.50, 0.60)) - 0.34 * (1 - aos)
    sh = 1 - cutoff(lit, np.where(skin, 0.33, 0.34)); sh = np.where(eye, 0, sh)
    deep = 1 - cutoff(lit, np.where(skin, -0.40, -0.06)); deep = np.where(eye, 0, deep)
    white = smooth(base[..., 0], 80, 90) * (1 - smooth(np.hypot(base[..., 1], base[..., 2]), 12, 22))
    tint = np.array([0.72, 0.54, 0.62], np.float32) * np.ones(col.shape, np.float32)
    tint = np.where(skin[..., None], np.array([0.60, 0.64, 0.88], np.float32), tint)
    tint = tint * (1 - white[..., None]) + np.array([0.93, 0.76, 0.72], np.float32) * white[..., None]
    col = col * (1 - sh[..., None] * (1 - tint)); col = col * (1 - deep[..., None] * (1 - np.array([0.88, 0.66, 0.70], np.float32)))
    mixin = lambda c, k, to: c * (1 - k[..., None]) + np.array(to, np.float32) * k[..., None]
    top = cutoff(lit, np.where(skin, 0.80, 0.93)) * (~eye) * (~met) * (~hair) * (1 - white); col = col * (1 - top[..., None]) + (1 - (1 - col) * np.array([0.86, 0.72, 0.62], np.float32)) * top[..., None]          # where the sun hits
    # ---- light that is seen: metal, hair, wet eyes
    col = mixin(col, met * cutoff(dot((0.27, 0.42, 0.87)), 0.95) * 0.9, (0.93, 0.98, 1.0)); col = mixin(col, met * cutoff(dot((-0.8, 0.25, 0.35)), 0.88) * 0.5, (0.95, 0.80, 0.62))
    band = cutoff(dot((0.34, 0.72, 0.60)), 0.925) * hair; col = mixin(col, band * 0.8, (0.24, 0.36, 0.60)); col = mixin(col, cutoff(dot((0.34, 0.72, 0.60)), 0.975) * hair * 0.8, (0.42, 0.60, 0.86))
    # ---- a cool light from behind, on everybody's left side, so that they stand off the street
    back = cutoff(dot((-0.90, 0.38, 0.10)), 0.86) * solid * (~eye) * (~skin); col = mixin(col, back * (0.35 + 0.35 * dark), (0.98, 0.74, 0.50))
    # ---- a spark in each eye
    count, _, st, mid = cv2.connectedComponentsWithStats(cv2.morphologyEx((eye & solid).astype(np.uint8), cv2.MORPH_OPEN, ell(5)))
    for c in range(1, count):
        if st[c][4] > 90:
            d = st[c][3]; spot = np.zeros(a.shape, np.uint8); cv2.circle(spot, (int(mid[c][0] + 0.16 * d), int(mid[c][1] - 0.20 * d)), max(2, int(0.15 * d)), 255, -1, cv2.LINE_AA); col = mixin(col, spot.astype(np.float32) / 255, (1, 1, 1))
    # ---- ink
    fat = lambda e, d: G(cv2.dilate(e, ell(d)), 0.9)
    face = G(skin.astype(np.float32), 2.0)
    lash = cv2.dilate((eye & solid).astype(np.uint8), ell(7)).astype(np.float32); lash = G(np.clip(lash - cv2.erode((eye & solid).astype(np.uint8), ell(3)), 0, 1), 0.9)
    ink = np.maximum(fat(e_depth, 5), np.maximum(fat(e_paint, 3) * (1 - 0.35 * face), fat(e_turn, 3) * 0.9)); ink = np.clip(ink * 1.15, 0, 1) * np.where(eye, 0.0, 1); ink = np.maximum(ink, 0.95 * lash)
    line = INK / 255 * (1 - 0.35 * face[..., None]) + np.array([0.10, 0.12, 0.30], np.float32) * 0.35 * face[..., None]
    col = col * (1 - ink[..., None]) + line * ink[..., None]
    s = full / 2600; rim = G(cv2.dilate(solid.astype(np.uint8), ell(25 * s)).astype(np.float32), 1.0); body = smooth(G(a, 0.8), 0.35, 0.85)[..., None]
    col = col * 255 * body + INK * (1 - body)
    big = np.zeros((full, full, 4), np.uint8); big[cut] = np.dstack([col, np.clip(rim, 0, 1) * 255]).round().clip(0, 255).astype(np.uint8); ys, xs = np.where(big[..., 3] > 8); return big, (xs.min(), ys.min(), xs.max() + 1, ys.max() + 1)

if WHAT in ("all", "heroes"):
    heads = json.load(open(f"{RAW}/heads.json")); at = f"{OUT}/heads.json"; marks = json.load(open(at)) if os.path.exists(at) else {}
    for key, (hx, hy) in heads.items():
        im, (x0, y0, x1, y1) = drawn(key) if os.path.exists(f"{RAW}/{key}_paint.png") else hero(key); n = im.shape[0]
        k = 1500 / n; im = im[y0:y1, x0:x1]; save(f"{OUT}/{key}.webp", small(im, 1 / k)); save(f"{OUT}/big/{key}.webp", small(im, n / 3000)); marks[key] = [round((hx * n - x0) * k), round((hy * n - y0) * k)]
    json.dump(marks, open(at, "w"), separators=(",", ":"))

# Every street in its own few inks, from dark to light, so that nine pictures side by side stay apart. Red, green, blue.
INKS = {
    "wheel": ["2a1420", "8c2f2a", "e8743a", "ffd08a"], "ovens": ["24121a", "8a2a22", "ee8a34", "ffe09a"], "street": ["1d1838", "5a3a78", "d9708a", "ffd2b0"],
    "moka": ["0f2430", "1f6470", "6cb8b0", "f4ecc8"], "alley": ["2a1230", "8a2a5a", "ea6a78", "ffd6b4"], "steps": ["2a1a14", "a0561e", "f0ae3c", "fff0b8"],
    "seafront": ["0e2038", "1e6a8a", "62c0c8", "fbeec4"], "corner": ["2c1610", "a8441e", "f49a3a", "ffe6a6"], "market": ["12241a", "2f6a3c", "a4bc58", "fbf0c0"]}

def graded(paint, name, share):
    """The picture's own colours, mixed with the inks of its street by brightness."""
    lum = cv2.cvtColor(np.clip(paint, 0, 255).astype(np.float32) / 255, cv2.COLOR_BGR2LAB)[..., 0] / 100
    stops = np.array([[int(h[i:i + 2], 16) for i in (4, 2, 0)] for h in INKS[name]], np.float32); at = [0.04, 0.32, 0.62, 0.90]
    tone = np.dstack([np.interp(lum, at, stops[:, c]) for c in range(3)]); return paint * (1 - share) + tone * share

def place(name):
    far = cv2.imread(f"{RAW}/{name}_far.png")[..., :3]; near = cv2.imread(f"{RAW}/{name}_near.png", cv2.IMREAD_UNCHANGED)
    q = (far.shape[1] / 1440) ** 0.6; blur = lambda x, r: cv2.GaussianBlur(x, (0, 0), r * q); grey = lambda x: blur(cv2.cvtColor(x, cv2.COLOR_BGR2GRAY).astype(np.float32) / 255, 1.0)
    def both(end, im):
        save(f"{OUT}/{name}_{end}.webp", small(im, far.shape[1] / 1280)); save(f"{OUT}/big/{name}_{end}.webp", small(im, far.shape[1] / 2048))
    g = grey(far); ink = 0.55 * smooth(blur(g, 3.0) - g, 0.03, 0.10)[..., None]
    f = graded(flat(far, 0.9, 0.03, q=q), name, 0.78); f = f * (1 - ink) + INK * ink; both("far", np.dstack([f, np.full(g.shape, 255, np.float32)]))
    rgb = near[..., :3]; a = near[..., 3].astype(np.float32) / 255
    if name == "ovens":          # the glow round the flame brings a black square with it
        h = near.shape[0] // 2; a[:h] *= smooth(blur(rgb[:h].max(2).astype(np.float32), 1.0), 70, 120)
    solid = blur(a, 0.8); g = grey(rgb)
    ink = np.maximum(0.9 * smooth(blur(g, 2.6) - g, 0.025, 0.075), 1 - smooth(solid, 0.45, 0.95))[..., None]
    n = graded(flat(rgb, 1.0, 0.025, q=q), name, 0.50); n = n * (1 - ink) + INK * ink
    rim = blur(cv2.dilate((a > 0.5).astype(np.float32), ell(7 * q)), 0.9)[..., None]; both("near", np.dstack([n, rim * 255]))

if WHAT in ("all", "places"):
    os.makedirs(OUT, exist_ok=True)
    for name in INKS: place(name)

def poster(rgb, a, wide, drop=0):
    """Ink all round flat paint, with an ink shadow falling down to the right."""
    k = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * wide + 1, 2 * wide + 1)); r = cv2.dilate(a, k); out = r.copy()
    for i in range(0, drop, 2): out = np.maximum(out, cv2.warpAffine(r, np.float32([[1, 0, i * 0.7], [0, 1, i]]), a.shape[::-1]))
    return np.dstack([rgb * a[..., None] + INK * (1 - a[..., None]), out * 255])

def lettering(text, font):
    from PIL import Image, ImageDraw, ImageFont
    f = ImageFont.truetype(font, 520); w = int(f.getlength(text)); m = Image.new("L", (w + 700, 900)); d = ImageDraw.Draw(m); x = 260
    for i, ch in enumerate(text):          # the two capitals stand taller, everything a little tighter
        g = ImageFont.truetype(font, 640 if ch.isupper() else 520); d.text((x, 690), ch, 255, font=g, anchor="ls", stroke_width=9, stroke_fill=255); x += g.getlength(ch) * 0.95
    a = np.asarray(m).astype(np.float32) / 255; h, w = a.shape; a = cv2.warpAffine(a, np.float32([[1, -0.10, 80], [-0.045, 1, 40]]), (w, h))
    y = np.linspace(0, 1, h)[:, None]; t = smooth(y + 0.03 * np.sin(np.arange(w) / 90.0)[None], 0.545, 0.55)[..., None]          # cream above, tomato below, as if dipped
    im = poster(np.array([196, 236, 252], np.float32) * (1 - t) + np.array([52, 84, 236], np.float32) * t, a, 22, 46)
    ys, xs = np.where(im[..., 3] > 8); return im[ys.min():ys.max() + 1, xs.min():xs.max() + 1]

def slice_():
    """An eighth of a Margherita, its tip in the middle of the lower edge, pointing down."""
    n = 1200; yy, xx = np.mgrid[0:n, 0:n].astype(np.float32); x = xx - n / 2; y = n - 70 - yy; r = np.hypot(x, y); th = np.arctan2(x, y); rng = np.random.default_rng(5)
    wob = 10 * np.sin(th * 23) + 7 * np.sin(th * 51 + 1); half = np.pi / 8 - 0.022
    a = smooth(half - np.abs(th), 0, 0.004) * smooth(1050 + wob - r, 0, 3); im = np.zeros((n, n, 3), np.float32); im[:] = (74, 150, 222)          # crust
    def lay(m, c): im[:] = im * (1 - m[..., None]) + np.array(c, np.float32) * m[..., None]
    lay(smooth(r, 1000, 1006) * 0.8, (44, 98, 176)); lay(smooth(900 + wob - r, 0, 4), (26, 40, 128)); lay(smooth(884 + wob - r, 0, 4), (44, 62, 214))
    for cx, cy, s in ((-70, 700, 120), (110, 560, 92), (-20, 380, 78), (190, 780, 74)):
        d = np.hypot(x - cx, (y - cy) * 1.15) + 9 * np.sin(np.arctan2(y - cy, x - cx) * 4 + cx); lay(smooth(s + 9 - d, 0, 4), (26, 40, 128)); lay(smooth(s - d, 0, 4), (206, 238, 252)); lay(smooth(s * 0.62 - np.hypot(d, 0) + 0.25 * (x - cx), 0, 4) * 0.7, (232, 250, 255))
    for cx, cy, t in ((60, 740, 0.6), (-120, 500, -0.7), (60, 440, 0.2)):
        u = (x - cx) * np.cos(t) + (y - cy) * np.sin(t); v = -(x - cx) * np.sin(t) + (y - cy) * np.cos(t); w = 40 * np.sqrt(np.clip(1 - (u / 92) ** 2, 0, 1)) * (1 - 0.2 * u / 92)
        lay(smooth(w + 7 - np.abs(v), 0, 4) * (np.abs(u) < 98), (20, 46, 22)); lay(smooth(w - np.abs(v), 0, 4) * (np.abs(u) < 92), (62, 148, 58)); lay(smooth(5 - np.abs(v), 0, 3) * (np.abs(u) < 80), (110, 190, 100))
    return poster(im, a.astype(np.float32), 16)

if WHAT in ("all", "extras"):
    save(f"{OUT}/title.webp", small(lettering("RiverRivals", "/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf"), 1.7)); save(f"{OUT}/slice.webp", small(slice_(), 3))
