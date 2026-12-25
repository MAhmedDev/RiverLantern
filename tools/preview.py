"""Draws sculpts on the processor alone (no graphics card, no engine) so shapes can be judged quickly.
Usage: uv run --with numpy --with pillow python tools/preview.py out.png full|face key [key ...]     (BIG=2 in front draws twice the size)"""
import json, struct, sys, os
import numpy as np
from PIL import Image
A = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "art"); D = A + "/heroes"
def load(k):
    if os.path.exists(f"{A}/landmarks/{k}.bin"):
        b = open(f"{A}/landmarks/{k}.bin", "rb").read(); a = struct.unpack("<I", b[:4])[0]; h = json.loads(b[4:4 + a]); n, m = h["verts"], h["tris"]; o = 4 + a; r = []
        for c in (3, 3, 4, 2, 2): r.append(np.frombuffer(b, "<f4", n * c, o).reshape(-1, c)); o += n * c * 4
        return r, np.frombuffer(b, "<i4", m * 3, o).reshape(-1, 3), {}
    if os.path.exists(f"{A}/creatures/{k}.bin"):
        b = open(f"{A}/creatures/{k}.bin", "rb").read(); a = struct.unpack("<I", b[:4])[0]; h = json.loads(b[4:4 + a]); n, m = h["verts"], h["tris"]; o = 4 + a; r = []
        for c in (3, 3, 4, 2, 2, 4): r.append(np.frombuffer(b, "<f4", n * c, o).reshape(-1, c)); o += n * c * 4
        return r, np.frombuffer(b, "<i4", m * 3, o).reshape(-1, 3), {}
    b = open(f"{D}/{k}.bin", "rb").read(); a = struct.unpack("<I", b[:4])[0]; h = json.loads(b[4:4 + a]); n, m = h["verts"], h["tris"]; o = 4 + a; r = []
    for c, ty in ((3, "<f4"), (3, "<f4"), (4, "<f4"), (2, "<f4"), (2, "<f4"), (4, "<f4"), (4, "<i4"), (4, "<f4")): r.append(np.frombuffer(b, ty, n * c, o).reshape(-1, c)); o += n * c * 4
    return r, np.frombuffer(b, "<i4", m * 3, o).reshape(-1, 3), {q["name"]: np.array(q["at"]) for q in h["bones"]}
def draw(k, W, H, mode):
    f = f"{k}_hi" if os.path.exists(f"{D}/{k}_hi.bin") else k; (P, N, C, S, K, *_), T, J = load(f); a = np.radians(-32); R = np.array([[np.cos(a), 0, np.sin(a)], [0, 1, 0], [-np.sin(a), 0, np.cos(a)]])
    tl = np.radians(8 if mode == "face" else 16); X = np.array([[np.cos(tl), np.sin(tl), 0], [-np.sin(tl), np.cos(tl), 0], [0, 0, 1]]) @ R; p, n = P @ X.T, N @ X.T
    if mode == "face": c = (J["head"] + np.array([0, .11, 0])) @ X.T; sc = H / .46
    if mode == "face": T = T[(np.abs(p[T].mean(1) - c)[:, 1:] < .30).all(1)]
    else: c = (p.min(0) + p.max(0)) / 2; sc = min(H / (np.ptp(p[:, 1]) * 1.06), W / (np.ptp(p[:, 2]) * 1.06))
    A = np.linalg.norm(np.cross(p[T[:, 1]] - p[T[:, 0]], p[T[:, 2]] - p[T[:, 0]]), axis=1) / 2 * sc * sc; cnt = np.clip(np.ceil(A * 5), 1, 900).astype(int); q = np.repeat(np.arange(len(T)), cnt); r = np.random.default_rng(0); u, v = r.random((2, len(q))); s = u + v > 1; u[s], v[s] = 1 - u[s], 1 - v[s]; w = np.stack([1 - u - v, u, v], 1)
    mix = lambda Z: (Z[T[q]] * w[..., None]).sum(1); pp, nn, cc, kk = mix(p), mix(n), mix(C), mix(K); nn /= np.maximum(np.linalg.norm(nn, axis=1, keepdims=True), 1e-6)
    x = (W / 2 - (pp[:, 2] - c[2]) * sc).astype(int); y = (H / 2 - (pp[:, 1] - c[1]) * sc).astype(int); ok = (x >= 0) & (x < W) & (y >= 0) & (y < H); x, y, pp, nn, cc, kk = x[ok], y[ok], pp[ok], nn[ok], cc[ok], kk[ok]
    L = np.array([.62, .62, .48]); L /= np.linalg.norm(L); dif = np.clip(nn @ L, 0, 1); hv = L + np.array([1, 0, 0]); hv /= np.linalg.norm(hv); sp = np.clip(nn @ hv, 0, 1) ** 40 * .25; amb = .30 + .16 * nn[:, 1]
    col = cc[:, :3] * ((dif * 1.25)[:, None] * np.array([1, .93, .82]) + (amb * cc[:, 3])[:, None] * np.array([.85, .95, 1.2])) + sp[:, None] * (.4 + (np.rint(kk[:, 0]) == 9)[:, None] * 3); col = np.where((kk[:, 1] > .5)[:, None], cc[:, :3] * 1.6, col)
    img = np.zeros((H, W, 3)) + np.array([.055, .065, .085]); o = np.argsort(pp[:, 0]); img[y[o], x[o]] = col[o]; return (np.clip(img, 0, 1) ** (1 / 2.2) * 255).astype(np.uint8)
out, mode, keys = sys.argv[1], sys.argv[2], sys.argv[3:]; n = len(keys); cols = min(5, n); rows = -(-n // cols); big = float(os.environ.get("BIG", 1)); W, H = [int(v * big) for v in ((320, 360) if mode == "face" else (320, 420))]; sheet = Image.new("RGB", (cols * W, rows * H))
for i, k in enumerate(keys): sheet.paste(Image.fromarray(draw(k, W, H, mode)), (i % cols * W, i // cols * H))
sheet.save(out)
