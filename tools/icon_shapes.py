"""First half of the icon pipeline (see tools/build_icons.sh): turns the drawings in make_icons.py into solid layers for Blender.
Every shape becomes a rounded body lying on what was put down before it; flat strokes become paint on the body below them, or light where there is none."""
import sys, os, json
import numpy as np
from scipy.ndimage import gaussian_filter
import make_icons as M

G = 2      # keep every second point: 144 x 144 is plenty for meshes
class Solid:
    def __init__(s): s.top = np.zeros((M.N, M.N)); s.own = np.full((M.N, M.N), -1); s.layers = []; s.glow = np.zeros((M.N, M.N, 4))
    def put(s, d, c, bevel=.16, edge=.05, shine=.3):
        ins = d < 0
        if not ins.any(): return
        R = -d.min(); b = min(R, max(bevel * 2.0, .05)); t = np.clip(-d / b, 0, 1); h = np.sqrt(t * (2 - t)) * b * .85
        h = np.where(ins, gaussian_filter(h, 1.6), 0); under = np.where(ins, s.top, 0); off = 0.0
        if (under > 0).any(): off = (.35 if R > .12 else .75) * np.percentile(under[ins], 85)
        z = np.maximum(off + h, gaussian_filter(s.top, 1.0) + np.minimum(h, .035) + .004); col = np.empty((M.N, M.N, 3)); col[:] = c
        s.layers.append({"d": d, "z": z, "off": off, "c": np.array(c, float), "col": col}); s.top = np.where(ins, z, s.top); s.own[ins] = len(s.layers) - 1
    def flat(s, d, c, a=1.0):
        k = np.clip(.5 - d * M.N / 2.4, 0, 1) * a; c = np.array(c, float)
        for i in np.unique(s.own[k > 0]):
            m = (s.own == i)[..., None] * k[..., None]
            if i < 0: s.glow[..., :3] = s.glow[..., :3] * (1 - m) + c * m; s.glow[..., 3:] = s.glow[..., 3:] + (1 - s.glow[..., 3:]) * m
            else: L = s.layers[i]; soft = .45 if a < 1 and c.min() > .9 else 1.0; L["col"] = L["col"] * (1 - m * soft) + c * m * soft      # painted highlights are only hinted at: the light makes its own
    steam = M.Icon.steam

def glow(c):
    """The hero's own colour, clean and strong enough to shine behind the picture"""
    import colorsys; h, s, v = colorsys.rgb_to_hsv(*c); return colorsys.hsv_to_rgb(h, min(1, max(s, .45) * 1.05), .62)
def tints():
    """What an item is mostly for, or whose ability it is, as the colour of the cloth behind it"""
    import re; root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "data"); out = {}; T = (("ap", (.30, .20, .78)), ("ad", (.74, .16, .10)), ("mr", (.06, .50, .56)), ("armor", (.16, .38, .74)), ("hp", (.14, .56, .24)))
    db = open(root + "/items.gd", encoding="utf8").read(); db = db[db.index("const DB"):db.index("const STAT_LABEL")]
    for i, st in enumerate(re.findall(r'"stats": \{([^}]*)\}', db)): out[f"items_{i:03d}"] = next((c for k, c in T if f'"{k}"' in st), (.18, .44, .66))
    cs = re.findall(r'"color": Color\(([^)]*)\)', open(root + "/heroes.gd", encoding="utf8").read())
    for i, c in enumerate(cs):
        v = [int(c.strip('"# ')[k:k + 2], 16) / 255 for k in (0, 2, 4)] if '"' in c else [float(q) for q in c.split(",")[:3]]
        for k in range(4): out[f"abilities_{i * 4 + k:03d}"] = tuple(glow(v))
    return out

if __name__ == "__main__":
    out = sys.argv[1]; want = sys.argv[2:]; os.makedirs(out, exist_ok=True); json.dump(tints(), open(out + "/tints.json", "w"))
    for sheet, fs in (("items", M.ITEMS), ("abilities", M.ABILITIES)):
        for i, f in enumerate(fs):
            if want and f.__name__ not in want: continue
            s = Solid(); f(s); D = {"n": len(s.layers), "glow": np.dstack([s.glow[..., :3], gaussian_filter(s.glow[..., 3], 1.8) * .92]).astype("f4"), "name": f.__name__}
            for j, L in enumerate(s.layers):
                gy, gx = np.gradient(L["d"], 2 / (M.N - 1)); D[f"d{j}"] = L["d"][::G, ::G].astype("f4"); D[f"z{j}"] = L["z"][::G, ::G].astype("f4"); D[f"g{j}"] = np.dstack([gx, -gy])[::G, ::G].astype("f4"); D[f"c{j}"] = L["c"]; D[f"o{j}"] = L["off"]
                D[f"t{j}"] = L["col"].astype("f4") if np.ptp(L["col"].reshape(-1, 3), 0).max() > .01 else np.zeros(0, "f4")
            np.savez_compressed(f"{out}/{sheet}_{i:03d}.npz", **D)
