"""Makes dropped-in clips ready for the game: cuts silence at the start (a late sound feels like a slow game), sets each to the loudness its kind
should have, folds effects to mono so they can be placed left and right, and turns long ones into Ogg Vorbis.
uv run --with numpy --with scipy python tools/pack_clips.py          Safe to run again: finished files are left alone.
The file as it was goes to audio/originals/ and is never overwritten there."""
import os, re, sys, glob, json, shutil, hashlib
import numpy as np
from scipy.ndimage import maximum_filter1d
from sound_lib import SR, BEDS, read, write, finish, loudness, level

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "audio"); KEEP = os.path.join(ROOT, "originals"); DONE = os.path.join(KEEP, "packed.json")
sha = lambda p: hashlib.sha1(open(p, "rb").read()).hexdigest()
plain = lambda p: re.sub(r"_\d+$", "", os.path.splitext(os.path.basename(p))[0])
builtin = {}
for p in glob.glob(ROOT + "/*.wav") + glob.glob(ROOT + "/*.ogg"): builtin.setdefault(plain(p), p)

def trim(y):
    m = np.abs(np.atleast_2d(y)).max(0); m = maximum_filter1d(m, 221); on = np.nonzero(m > m.max() * .03)[0]; end = np.nonzero(m > m.max() * .003)[0]; return y[..., max(0, on[0] - int(.004 * SR)):end[-1] + 1]
def pack(path, folder):
    name = plain(path); y = read(path); notes = []; y = y / max(1.0, np.abs(y).max())
    if np.abs(y).max() < .003: return None, ["is silent: moved to audio/originals/ so that the built-in sound stays; make it again"]
    if (np.abs(y) > .999).mean() > .002: notes.append("is distorted (peaks cut off); consider making it again")
    late = len(y.T) - len(trim(y).T)
    if folder == "voice": y = trim(y if y.ndim == 1 else y.mean(0)); y = y * 10 ** ((-17 - loudness(y)) / 20); y = np.tanh(y * 1.05) / 1.05 if np.abs(y).max() > .8 else y; return y, notes
    if name in BEDS or name.startswith("music_"):
        y = trim(y)
        if name.startswith("amb_"): m = int(1.5 * SR); w = np.sin(np.linspace(0, np.pi / 2, m)); z = y[..., :-m].copy(); z[..., :m] = z[..., :m] * w + y[..., -m:] * np.sqrt(1 - w ** 2); y = z      # the end runs under the start, so the loop has no seam
        else: n = int(.02 * SR); y[..., :n] *= np.linspace(0, 1, n); y[..., -n:] *= np.linspace(1, 0, n)
        return finish(y, name), notes
    y = trim(y if y.ndim == 1 else y.mean(0))
    if name in builtin:      # a hit with a long tail piles up in a fight
        most = int(max(2.2 * len(read(builtin[name]).T), .35 * SR))
        if len(y) > most: y = y[:most] * np.r_[np.ones(most - most // 3), np.linspace(1, 0, most // 3) ** 2]; notes.append(f"was long, faded out at {most / SR:.1f} s")
    return finish(y, name), notes
def main():
    os.makedirs(KEEP, exist_ok=True); done = json.load(open(DONE)) if os.path.exists(DONE) else {}; n = 0
    for folder in ("clips", "voice"):
        for path in sorted(glob.glob(f"{ROOT}/{folder}/*.wav")):
            k = f"{folder}/{os.path.basename(path)[:-4]}"
            if done.get(k) == sha(path): continue
            try: y, notes = pack(path, folder)
            except Exception as e: print(f"{k}: could not be read, left as it is ({str(e)[:80]})"); continue
            if folder == "clips" and plain(path) not in builtin and not re.match(r"music_(calm|tension|fight|boss|menu|victory|defeat)$", plain(path)): notes.append("is a name the game does not use yet")
            if folder == "voice" and not re.match(r"(announcer_\w+|[a-z]+_(pick|move|attack|ult|kill|low|death|rival))_\d+$", os.path.basename(path)[:-4]): notes.append("is a name the game does not use")
            for x in notes: print(f"{k}: {x}")
            to = os.path.join(KEEP, k + ".wav"); os.makedirs(os.path.dirname(to), exist_ok=True); i = 2
            while os.path.exists(to) and sha(to) != sha(path): to = os.path.join(KEEP, f"{k}.old{i}.wav"); i += 1
            shutil.copy2(path, to); assert sha(to) == sha(path)
            if y is None: os.remove(path); continue
            out = write(path[:-4], y); n += 1; done[k] = sha(out) if out.endswith(".wav") else ""; json.dump(done, open(DONE, "w"), indent=0)
    print(n, "clips made ready;", len(done), "in all. Originals are in audio/originals/.")
if __name__ == "__main__": main()
