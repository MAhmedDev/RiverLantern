"""Makes recorded or generated clips ready for the game and puts them in audio/.
uv run --with numpy --with scipy python tools/pack_clips.py <folder with the clips> [name ...]
Cuts silence at the start (a late sound feels like a slow game), takes away bass that small speakers turn into nothing, sets each to the loudness
its kind should have, folds effects to mono so they can be placed left and right, joins the ends of loops, and makes three takes of every blow."""
import os, re, sys, glob
import numpy as np
from concurrent.futures import ProcessPoolExecutor
from scipy.ndimage import maximum_filter1d
from scipy.signal import resample
from sound_lib import SR, BEDS, read, write, finish, lp

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "audio")
STING = ("music_win", "music_lose")

def trim(y):
    m = maximum_filter1d(np.abs(np.atleast_2d(y)).max(0), 221); on = np.nonzero(m > m.max() * .05)[0]; end = np.nonzero(m > m.max() * .003)[0]
    return y[..., max(0, on[0] - int(.004 * SR)):end[-1] + 1]
def low_share(y):
    m = np.atleast_2d(y).mean(0)[:SR * 40]; F = np.abs(np.fft.rfft(m)) ** 2; f = np.fft.rfftfreq(len(m), 1 / SR); return F[f < 120].sum() / F.sum()
def lighter(y, most):
    """Turns the bass down, 1.5 dB at a time and 12 at most, until no more than this share of the sound is under 120 Hz"""
    low = np.stack([lp(c, 170, 1) for c in np.atleast_2d(y)]).reshape(y.shape); out = y; cut = 0.0
    while low_share(out) > most and cut < 12: cut += 1.5; out = y - low * (1 - 10 ** (-cut / 20))
    return out, cut
def loop(y, sec):
    """The end runs under the start, so the loop has no seam"""
    m = int(sec * SR); w = np.sin(np.linspace(0, np.pi / 2, m)); z = y[..., :-m].copy(); z[..., :m] = z[..., :m] * w + y[..., -m:] * np.sqrt(1 - w ** 2); return z
def even(y):
    """Cuts a fade at either end of a piece that should go round: from the first to the last second that is about as loud as the rest"""
    m = np.atleast_2d(y).mean(0); n = len(m) // SR; r = np.sqrt((m[:n * SR].reshape(n, SR) ** 2).mean(1)); ok = np.nonzero(r > np.median(r) * .45)[0]; return y[..., ok[0] * SR:(ok[-1] + 1) * SR]

def pack(path):
    name = os.path.basename(path)[:-4]; y = read(path); note = ""
    if np.abs(y).max() < .02: return name + ": nearly silent, left out"
    for old in glob.glob(f"{OUT}/{name}.*") + glob.glob(f"{OUT}/{name}_[0-9].*"): os.remove(old)
    if name in BEDS:
        y, cut = lighter(trim(y), .30 if name.startswith("music_") else .25); y = y if name in STING else loop(even(y), 2.5 if name.startswith("music_") else 1.5); write(f"{OUT}/{name}", finish(y, name), True)
    else:
        y = trim(y if y.ndim == 1 else y.mean(0)); y, cut = lighter(y, .5)
        if re.match("(atk|hit)_", name):
            y = y[:int(.6 * SR)]
            for i, k in enumerate((1.0, .93, 1.08)): write(f"{OUT}/{name}_{i + 1}", finish(resample(y, int(len(y) * k)), name))
        else: write(f"{OUT}/{name}", finish(y, name))
    return f"{name}: bass turned down {cut:.0f} dB" if cut else ""

if __name__ == "__main__":
    want = sys.argv[2:]; files = [p for p in sorted(glob.glob(sys.argv[1] + "/*.wav")) if not want or os.path.basename(p)[:-4] in want]
    with ProcessPoolExecutor(8) as ex:
        for x in ex.map(pack, files):
            if x: print(x)
    print(len(files), "clips")
