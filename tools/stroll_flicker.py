"""Finds flicker in the pictures of tools/stroll.gd part=look. usage: stroll_flicker.py <folder>
Each .raw holds two pictures at rest and four with the camera 4 mm further each time. A point flickers when it jumps between light and
dark and back within those steps: a real edge that slides by changes only once."""
import glob, os, sys
import numpy as np
JUMP = 24           # of 255
LISTED = .25        # % of a picture; the usual amount everywhere is in the DONE line, and that is the number to bring down
folder = sys.argv[1]; found = []; shares = []; files = sorted(glob.glob(folder + "/*.raw"))
for path in files:
    raw = np.fromfile(path, np.uint8); w, h = np.frombuffer(raw[:8].tobytes(), "<u4"); f = raw[8:].reshape(-1, h, w).astype(np.int16)
    x, y = os.path.basename(path)[:-4].split("_"); os.remove(path)
    rest = (np.abs(f[1] - f[0]) > JUMP).mean()
    if rest > .0005:
        r, c = (int(np.median(v)) for v in np.nonzero(np.abs(f[1] - f[0]) > JUMP)); np.save(path[:-4] + "_rest.npy", np.abs(f[1] - f[0]) > JUMP) if "keep" in sys.argv else None
        found.append((rest * 100, x, y, "changes", f"% of the picture changes although nothing moves, around pixel {c},{r}"))
    d = np.diff(f[1:], axis=0); up, down = (d > JUMP).sum(0), (d < -JUMP).sum(0); bad = (up > 0) & (down > 0)
    share = bad.mean() * 100
    shares.append(share)
    if share > LISTED:
        cells = bad[:h // 50 * 50, :w // 50 * 50].reshape(h // 50, 50, w // 50, 50).mean((1, 3)); r, c = np.unravel_index(cells.argmax(), cells.shape)
        found.append((share, x, y, "flicker", f"% of the picture, worst around pixel {c * 50 + 25},{r * 50 + 25} ({cells.max():.0%} there)"))
for bad, x, y, kind, words in sorted(found, reverse=True): print(f"STROLL {kind} {x},{y} {bad:.2f} {words}")
print(f"DONE flicker: {len(files)} places, {np.median(shares):.3f}% of a picture on average (median), {max(shares):.3f}% at worst")
