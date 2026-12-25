"""Generates every surface texture in the game from maths alone (original, no photos). All tile seamlessly.
Usage: uv run --with numpy --with scipy --with pillow python tools/make_textures.py [name ...]
Each material writes  <name>_albedo.png, <name>_normal.png, <name>_orm.png (occlusion, roughness, height)."""
import os, sys
from concurrent.futures import ProcessPoolExecutor
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import gaussian_filter
from scipy.spatial import cKDTree

N = 1024
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "art")

def fbm(seed, beta=2.0, lo=1, hi=400, n=N):
    """Spectral noise in 0..1; tiles because it is built from whole-number frequencies."""
    r = np.random.default_rng(seed)
    f = np.hypot(*np.meshgrid(np.fft.fftfreq(n) * n, np.fft.fftfreq(n) * n))
    amp = np.where((f >= lo) & (f <= hi), 1.0 / np.maximum(f, 1) ** (beta / 2 + .5), 0)
    y = np.real(np.fft.ifft2(np.fft.fft2(r.standard_normal((n, n))) * amp))
    a, b = np.percentile(y, [1, 99]); return np.clip((y - a) / (b - a), 0, 1)

def cells(seed, count, warp=0.0, jitter=1.0):
    """Tiling Voronoi: distance to nearest seed, gap to the second nearest, and a random value per cell."""
    r = np.random.default_rng(seed); k = int(np.sqrt(count))
    g = (np.stack(np.meshgrid(np.arange(k), np.arange(k)), -1).reshape(-1, 2) + .5 + (r.random((k * k, 2)) - .5) * jitter) / k
    p = np.stack(np.meshgrid(np.arange(N), np.arange(N)), -1).astype(float) / N
    if warp: p = p + np.stack([fbm(seed + 1, 2.4) - .5, fbm(seed + 2, 2.4) - .5], -1) * warp
    d, i = cKDTree(g % 1.0, boxsize=1.0).query(p % 1.0, k=2, workers=2)
    return d[..., 0] * k, (d[..., 1] - d[..., 0]) * k, r.random(k * k)[i[..., 0]]

def ss(a, b, x): x = np.clip((x - a) / (b - a), 0, 1); return x * x * (3 - 2 * x)
def lerp(a, b, t): return a + (b - a) * t
def ramp(x, *stops):
    xs = [s[0] for s in stops]; return np.stack([np.interp(x, xs, [s[1][c] for s in stops]) for c in range(3)], -1)
def blur(x, s): return gaussian_filter(x, s, mode="wrap")

def save(name, rgb, height, rough, strength):
    gx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * strength; gy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * strength
    n = np.stack([-gx, gy, np.ones_like(gx)], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True)
    ao = np.clip(1 - (blur(height, 14) - height) * 1.5 - (blur(height, 4) - height) * 1.4, .15, 1)
    img = lambda a: Image.fromarray((np.clip(a, 0, 1) * 255 + .5).astype(np.uint8))
    img(rgb).save(f"{OUT}/{name}_albedo.png"); img(n * .5 + .5).save(f"{OUT}/{name}_normal.png")
    img(np.stack([ao, np.clip(rough, .03, 1), height], -1)).save(f"{OUT}/{name}_orm.png")

def cobble():
    d, gap, rnd = cells(3, 121, .035, .72); fine, mid = fbm(5, 1.3, 8), fbm(6, 2.2)
    stone = ss(.05, .30, gap); h = stone * (.62 + .22 * rnd + .10 * (1 - np.clip(d, 0, 1) ** 2)) + (fine - .5) * .10 * stone + (1 - stone) * .16 * mid
    chips = ss(.72, .80, fbm(8, 1.7, 5)) * stone; h -= chips * .08
    base = ramp(rnd, (0, (.27, .25, .245)), (.4, (.37, .335, .30)), (.75, (.45, .40, .345)), (1, (.32, .32, .345)))
    rgb = base * (.72 + .5 * fine[..., None]) * (.86 + .28 * mid[..., None])
    rgb = lerp(rgb, np.array([.13, .105, .08]) * (.7 + .6 * fine[..., None]), (1 - stone)[..., None])
    moss = ss(.52, .74, fbm(9, 2.3, 2)) * ss(.62, .10, gap + (fine - .5) * .4)
    rgb = lerp(rgb, ramp(fine, (0, (.10, .15, .05)), (1, (.26, .33, .11))), (moss * .85)[..., None]); h += moss * .05
    worn = ss(.55, .85, h); save("cobble", rgb, h, lerp(.92, .55, worn * (1 - moss)), 9.0)

def rock():
    strata = fbm(21, 2.0, 1, 60); y = np.arange(N)[:, None] / N
    band = .5 + .5 * np.sin(2 * np.pi * (y * 9 + strata * 1.6)); d, gap, rnd = cells(22, 49, .16)
    crack = ss(.0, .07, gap); fine = fbm(23, 1.2, 10); big = fbm(24, 2.6)
    h = np.clip(.30 * band + .38 * big + .22 * rnd * crack + .16 * fine, 0, 1) * (.45 + .55 * crack)
    rgb = ramp(np.clip(big * .6 + band * .25 + rnd * .2, 0, 1), (0, (.20, .185, .18)), (.45, (.36, .325, .295)), (.8, (.49, .44, .385)), (1, (.58, .53, .47)))
    rgb = rgb * (.68 + .55 * fine[..., None]) * (.55 + .45 * crack[..., None])
    lichen = ss(.70, .82, fbm(26, 1.9, 4)) * crack; rgb = lerp(rgb, np.array([.50, .50, .30]) * (.7 + .5 * fine[..., None]), (lichen * .55)[..., None])
    save("rock", rgb, h, .72 + .25 * fine, 11.0)

def slab():
    """Dressed flagstones in staggered rows, for the Causeway."""
    y, x = np.mgrid[0:N, 0:N] / N; fine, mid = fbm(105, 1.3, 8), fbm(106, 2.2); warp = (fbm(107, 2.4, 1, 60) - .5) * .012; r = np.random.default_rng(104); rows = 7; v = (y + warp) * rows; row = np.floor(v).astype(int) % rows
    gap = np.abs(v - np.rint(v)) / rows; rnd = np.zeros((N, N))
    for k in range(rows):
        cuts = np.sort((np.arange(4) + r.uniform(-.22, .22, 4) + r.random()) / 4 % 1.0); q = row == k; xx = (x + warp.T)[q] % 1.0; i = np.searchsorted(cuts, xx) % 4; d = np.min([np.minimum(np.abs(xx - c), 1 - np.abs(xx - c)) for c in cuts], 0); gap[q] = np.minimum(gap[q], d); rnd[q] = r.random(4)[i]
    chip = (fbm(108, 1.7, 4) - .5) * .010; stone = ss(.002, .011, gap + chip); h = stone * (.66 + .16 * rnd) + (fine - .5) * .08 * stone + (1 - stone) * .18 * mid; crack = ss(.012, .0, np.abs(fbm(109, 2.3, 2) - .5)) * (rnd > .62) * stone; h -= crack * .12
    base = ramp(rnd, (0, (.36, .33, .30)), (.35, (.44, .405, .355)), (.7, (.50, .455, .395)), (1, (.40, .39, .385))); rgb = base * (.80 + .32 * fine[..., None]) * (.88 + .24 * mid[..., None]) * (1 - .35 * crack[..., None]); rgb = lerp(rgb, np.array([.17, .14, .10]) * (.7 + .6 * fine[..., None]), (1 - stone)[..., None])
    moss = ss(.60, .80, fbm(110, 2.3, 2)) * ss(.03, .0, gap + (fine - .5) * .02); rgb = lerp(rgb, ramp(fine, (0, (.12, .16, .06)), (1, (.27, .33, .13))), (moss * .8)[..., None]); save("slab", rgb, h, lerp(.92, .60, stone * (1 - moss)), 7.0)

def bark():
    x = np.arange(N) / N; w = fbm(81, 2.2, 1, 40); ridge_ = np.abs(np.sin(np.pi * (x[None] * 11 + w * 2.4))) ** .7; fine = fbm(82, 1.2, 10)
    d, gap, rnd = cells(83, 64, .10); h = np.clip(ridge_ * .7 + fine * .22, 0, 1) * (.55 + .45 * ss(0, .10, gap))
    rgb = ramp(h, (0, (.07, .05, .04)), (.55, (.24, .175, .125)), (1, (.42, .335, .255))) * (.75 + .45 * fine[..., None])
    m = ss(.62, .80, fbm(85, 2.2, 2)); rgb = lerp(rgb, np.array([.19, .26, .09]) * (.6 + .7 * fine[..., None]), (m * .6)[..., None]); save("bark", rgb, h, .85 + .12 * fine, 10.0)

def cloth():
    u = np.arange(N) / N * 2 * np.pi * 96; a, b = np.sin(u)[None], np.sin(u)[:, None]; over = (np.sin(u / 2)[None] * np.sin(u / 2)[:, None]) > 0
    h = np.where(over, .5 + .5 * np.abs(a), .5 + .5 * np.abs(b)) * .7 + fbm(91, 1.4, 6) * .3; g = .72 + .28 * h; save("cloth", np.stack([g] * 3, -1), h, .88 + .08 * h, 3.0)
def metal():
    f = fbm(95, 1.3, 6); big = fbm(96, 2.3, 2); r = np.random.default_rng(97); im = Image.new("L", (N, N)); dr = ImageDraw.Draw(im)
    for _ in range(420):
        x, y = r.random(2) * N; a = r.normal(.5, .7); s = r.uniform(12, 90); dr.line([(x, y), (x + np.cos(a) * s, y + np.sin(a) * s)], fill=int(r.uniform(60, 230)))
    sc = np.asarray(im.filter(ImageFilter.GaussianBlur(.6)), float) / 255; d, gap, _ = cells(98, 144, .05); dent = ss(.55, .0, d) * .25
    h = .6 + .15 * big - dent * .5 - sc * .25; g = .80 + .2 * f - .25 * ss(.6, .85, big); save("metal", np.stack([g] * 3, -1), h, .30 + .35 * ss(.45, .85, big) + .15 * f + .15 * sc, 4.0)

def foliage():
    """Leaf-cluster cards with transparency: broadleaf, needle and fern, side by side in one 1536x512 atlas."""
    S = 1024; atlas = Image.new("RGBA", (S * 3, S))
    r = np.random.default_rng(5)
    for k in range(3):
        im = Image.new("RGBA", (S, S)); d = ImageDraw.Draw(im)
        def leaf(x, y, a, s, c, shp):
            rot = np.array([[np.cos(a), np.sin(a)], [-np.sin(a), np.cos(a)]]); d.polygon([tuple(p) for p in shp(r) @ rot * s + (x, y)], fill=(*[int(255 * min(1, v)) for v in c], 255))
            m = np.array([[-1.0, 0], [.9, 0]]) @ rot * s + (x, y); d.line([tuple(m[0]), tuple(m[1])], fill=(*[int(255 * min(1, v * 1.35)) for v in c], 255), width=3)
        if k == 0:
            for i in range(120):      # few and large: on screen a card is only 40 to 60 points wide
                q = r.random() ** .5 * S * .41; t = r.random() * 6.283; g = .42 + .58 * i / 120 + r.uniform(-.12, .12); leaf(S / 2 + np.cos(t) * q, S / 2 + np.sin(t) * q, r.random() * 6.283, r.uniform(46, 74), (g, g, g), leaf_shape)
        elif k == 1:
            for side in range(-7, 8):
                a = -np.pi / 2 + side * .19; L = S * (.50 - .012 * abs(side)); x0, y0 = S / 2, S * .95
                d.line([(x0, y0), (x0 + np.cos(a) * L * 1.6, y0 + np.sin(a) * L * 1.6)], fill=(70, 60, 50, 255), width=7)
                for j in np.linspace(.12, 1.6, 74):
                    for sg in (-1, 1): g = .5 + .35 * j / 1.6 + r.uniform(-.12, .12); leaf(x0 + np.cos(a) * L * j, y0 + np.sin(a) * L * j, a + sg * .75, r.uniform(20, 34) * (1.25 - .4 * j / 1.6), (g, g, g), blade_shape)
        else:
            for f in range(5):      # wide gaps between leaflets, so a frond is still a frond when it is small
                a = -np.pi / 2 + (f - 2) * .50; x, y = S / 2, S * .97
                for j in range(19):
                    a += (f - 2) * .030; nx, ny = x + np.cos(a) * 44, y + np.sin(a) * 44; d.line([(x, y), (nx, ny)], fill=(120, 120, 120, 255), width=max(4, 13 - j // 2)); x, y = nx, ny; w = 118 * np.sin(np.pi * min(1, (j + 3) / 22)) ** .8
                    for sg in (-1, 1): g = .55 + .4 * j / 19 + r.uniform(-.10, .10); leaf(x + np.cos(a + sg * 1.05) * w * .52, y + np.sin(a + sg * 1.05) * w * .52, a + sg * 1.05, max(12, w * .56), (g, g, g), lambda q: blade_shape(q) * np.array([1, 1.7]))
        a = np.asarray(im).copy(); mask = a[..., 3:] / 255.0; bl = [gaussian_filter(a[..., c] * mask[..., 0], 12) / np.maximum(gaussian_filter(mask[..., 0], 12), 1e-3) for c in range(3)]
        for c in range(3): a[..., c] = np.where(a[..., 3] > 8, a[..., c], np.clip(bl[c], 0, 255))   # bleed colour past the edges so mipmaps stay clean
        atlas.paste(Image.fromarray(a), (S * k, 0))
    atlas.resize((1536, 512), Image.LANCZOS).save(f"{OUT}/foliage.png")

def ripples():
    h = .6 * fbm(71, 2.6, 2, 40) + .4 * fbm(72, 2.0, 8, 120); gx, gy = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 14, (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 14
    n = np.stack([-gx, gy, np.ones_like(h)], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True); Image.fromarray(((n * .5 + .5) * 255).astype(np.uint8)).save(f"{OUT}/ripples_normal.png")
    Image.fromarray((np.stack([fbm(73, 2.2, 1), fbm(74, 1.6, 4), fbm(75, 2.8, 1)], -1) * 255).astype(np.uint8)).save(f"{OUT}/noise.png")

ALL = [cobble, slab, rock, bark, cloth, metal, foliage, ripples]
def job(n): globals()[n](); return n
if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True); names = sys.argv[1:] or [f.__name__ for f in ALL]
    with ProcessPoolExecutor(5) as ex:
        for n in ex.map(job, names): print("made", n, flush=True)
