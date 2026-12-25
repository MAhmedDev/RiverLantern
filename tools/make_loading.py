"""Step 2 of the pictures on the loading screen (tools/make_loading.sh): turns the photographs of step 1 into a printed poster: a few flat tones
with hard edges, drawn over in ink.   make_loading.py <folder of step 1> <art/loading> [heroes|places|extras]"""
import json, os, sys
import cv2, numpy as np

RAW, OUT = sys.argv[1], sys.argv[2]
WHAT = sys.argv[3] if len(sys.argv) > 3 else "all"
INK = np.array([26, 14, 12], np.float32)          # blue, green, red: warm near-black
STEPS = np.array([0.0, 0.13, 0.27, 0.44, 0.63, 0.82, 1.0], np.float32)      # brightness goes to the nearest of these

def save(path, im): cv2.imwrite(path, im, [cv2.IMWRITE_WEBP_QUALITY, 92])

def smooth(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)

def flat(bgr, strength=1.0, crisp=0.018, rich=1.28):
    """Flat areas of paint. Fine texture goes first, then brightness falls into steps while the hue stays."""
    x = bgr
    for _ in range(4): x = cv2.bilateralFilter(x, 11, 30, 7)
    lab = cv2.cvtColor(x.astype(np.float32) / 255, cv2.COLOR_BGR2LAB); L = lab[..., 0] / 100
    L = np.clip((L - 0.03) / 0.90, 0, 1) ** 0.88; y = np.zeros_like(L)
    for a, b in zip(STEPS[:-1], STEPS[1:]): y += (b - a) * smooth(L, (a + b) / 2 - crisp, (a + b) / 2 + crisp)
    L = L + (y - L) * strength
    lab[..., 0] = L * 100; lab[..., 1:] *= rich
    lab[..., 2] += (L - 0.5) * 9 * strength          # light is warm, shade is cool
    return np.clip(cv2.cvtColor(lab, cv2.COLOR_LAB2BGR), 0, 1) * 255

def lines(shape, light, a, thick=1.0):
    """Where a surface turns away or something stands before something else, and where the paint changes."""
    s = cv2.GaussianBlur(shape.astype(np.float32) / 255, (0, 0), 0.8); e = np.zeros(a.shape, np.float32)
    for c, w in ((0, 1.9), (1, 1.0), (2, 1.0)):
        gx = cv2.Sobel(s[..., c], cv2.CV_32F, 1, 0, ksize=3); gy = cv2.Sobel(s[..., c], cv2.CV_32F, 0, 1, ksize=3); e += w * np.hypot(gx, gy)
    ink = smooth(e, 0.62, 1.30)
    g = cv2.GaussianBlur(cv2.cvtColor(light, cv2.COLOR_BGR2GRAY).astype(np.float32) / 255, (0, 0), 1.2)
    d = cv2.GaussianBlur(g, (0, 0), 1.0) - 0.98 * cv2.GaussianBlur(g, (0, 0), 2.4)
    ink = np.maximum(ink, 0.8 * smooth(-d, 0.022, 0.060) * smooth(g, 0.06, 0.22))          # dark paint needs no lines of its own
    k = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (3, 3)); ink = np.maximum(ink, 0.75 * cv2.dilate(ink, k))
    return cv2.GaussianBlur(ink, (0, 0), 0.6) * thick

def hero(key):
    p = cv2.imread(f"{RAW}/{key}_light.png", cv2.IMREAD_UNCHANGED); q = cv2.imread(f"{RAW}/{key}_shape.png", cv2.IMREAD_UNCHANGED)
    a = p[..., 3].astype(np.float32) / 255; rgb = p[..., :3].copy(); hole = (a < 0.5).astype(np.uint8)
    rgb = cv2.inpaint(rgb, cv2.dilate(hole, np.ones((3, 3), np.uint8)) & (cv2.dilate(1 - hole, np.ones((13, 13), np.uint8))), 3, cv2.INPAINT_TELEA)
    paint = flat(rgb); ink = lines(q[..., :3], rgb, a) * smooth(a, 0.3, 0.9)
    col = paint * (1 - np.clip(ink, 0, 1)[..., None]) + INK * np.clip(ink, 0, 1)[..., None]
    solid = (a > 0.5).astype(np.uint8); r = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (23, 23))
    rim = cv2.GaussianBlur(cv2.dilate(solid, r).astype(np.float32), (0, 0), 1.0)            # a heavy outline all round
    body = smooth(cv2.GaussianBlur(a, (0, 0), 0.7), 0.35, 0.85)[..., None]
    col = col * body + INK * (1 - body)
    out = np.dstack([col, np.clip(rim, 0, 1) * 255]).round().clip(0, 255).astype(np.uint8)
    ys, xs = np.where(out[..., 3] > 8); return out, (xs.min(), ys.min(), xs.max() + 1, ys.max() + 1)

if WHAT in ("all", "heroes"):
    heads = json.load(open(f"{RAW}/heads.json")); marks = {}; os.makedirs(OUT, exist_ok=True)
    for key, (hx, hy) in heads.items():
        im, (x0, y0, x1, y1) = hero(key); n = im.shape[0]
        k = 1500 / n; im = im[y0:y1, x0:x1].astype(np.float32); al = im[..., 3:] / 255          # drawn large, printed smaller
        im = cv2.resize(np.dstack([im[..., :3] * al, im[..., 3]]), None, fx=k, fy=k, interpolation=cv2.INTER_AREA); al = np.maximum(im[..., 3:] / 255, 1e-3)
        save(f"{OUT}/{key}.webp", np.dstack([im[..., :3] / al, im[..., 3]]).round().clip(0, 255).astype(np.uint8)); marks[key] = [round((hx * n - x0) * k), round((hy * n - y0) * k)]
    json.dump(marks, open(f"{OUT}/heads.json", "w"), separators=(",", ":"))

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
    size = (1024, 768); far = cv2.imread(f"{RAW}/{name}_far.png")[..., :3]; near = cv2.imread(f"{RAW}/{name}_near.png", cv2.IMREAD_UNCHANGED)
    g = cv2.GaussianBlur(cv2.cvtColor(far, cv2.COLOR_BGR2GRAY).astype(np.float32) / 255, (0, 0), 1.0)
    ink = 0.55 * smooth(cv2.GaussianBlur(g, (0, 0), 3.0) - g, 0.03, 0.10)[..., None]
    f = graded(flat(far, 0.9, 0.03), name, 0.78); f = f * (1 - ink) + INK * ink
    save(f"{OUT}/{name}_far.webp", cv2.resize(f, size, interpolation=cv2.INTER_AREA).round().clip(0, 255).astype(np.uint8))
    rgb = near[..., :3]; a = near[..., 3].astype(np.float32) / 255
    if name == "ovens":          # the glow round the flame brings a black square with it
        h = near.shape[0] // 2; a[:h] *= smooth(cv2.GaussianBlur(rgb[:h].max(2).astype(np.float32), (0, 0), 1.0), 70, 120)
    solid = cv2.GaussianBlur(a, (0, 0), 0.8); g = cv2.GaussianBlur(cv2.cvtColor(rgb, cv2.COLOR_BGR2GRAY).astype(np.float32) / 255, (0, 0), 1.0)
    ink = np.maximum(0.9 * smooth(cv2.GaussianBlur(g, (0, 0), 2.6) - g, 0.025, 0.075), 1 - smooth(solid, 0.45, 0.95))[..., None]
    n = graded(flat(rgb, 1.0, 0.025), name, 0.50); n = n * (1 - ink) + INK * ink
    k = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (7, 7)); rim = cv2.GaussianBlur(cv2.dilate((a > 0.5).astype(np.float32), k), (0, 0), 0.9)[..., None]
    im = cv2.resize(np.dstack([n * rim, rim * 255]), size, interpolation=cv2.INTER_AREA); al = np.maximum(im[..., 3:] / 255, 1e-3)
    save(f"{OUT}/{name}_near.webp", np.dstack([im[..., :3] / al, im[..., 3]]).round().clip(0, 255).astype(np.uint8))

if WHAT in ("all", "places"):
    os.makedirs(OUT, exist_ok=True)
    for name in INKS: place(name)

def poster(rgb, a, wide, drop=0):
    """Ink all round flat paint, with an ink shadow falling down to the right."""
    k = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * wide + 1, 2 * wide + 1)); r = cv2.dilate(a, k); out = r.copy()
    for i in range(0, drop, 2): out = np.maximum(out, cv2.warpAffine(r, np.float32([[1, 0, i * 0.7], [0, 1, i]]), a.shape[::-1]))
    return np.dstack([rgb * a[..., None] + INK * (1 - a[..., None]), out * 255])

def small(im, by):
    im = im.astype(np.float32); al = im[..., 3:] / 255; im = cv2.resize(np.dstack([im[..., :3] * al, im[..., 3]]), None, fx=1 / by, fy=1 / by, interpolation=cv2.INTER_AREA)
    al = np.maximum(im[..., 3:] / 255, 1e-3); return np.dstack([im[..., :3] / al, im[..., 3]]).round().clip(0, 255).astype(np.uint8)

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
    save(f"{OUT}/title.webp", small(lettering("RiverRivals", "/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf"), 2.6)); save(f"{OUT}/slice.webp", small(slice_(), 3))
