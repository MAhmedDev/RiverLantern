"""Measures sounds, because the people who make them here cannot listen. Prints what looks wrong and draws spectrograms.
uv run --with numpy --with scipy --with matplotlib python tools/audio_report.py <out-dir> [folder=audio] [only=prefix,prefix] [sheet=prefix,prefix]

For each file: length, loudest moment (LUFS), peak (dB), start (ms until it is within 10 dB of its loudest 5 ms), brightness (Hz, centre of its energy).
Heroes: how alike their sounds are (1 = same). Dangers: in how many of 24 ear bands a warning stands out of a big fight."""
import os, sys, csv, re, glob
import numpy as np
from sound_lib import SR, read, loudness, level, lp
HEROES = "brannoc ondra kessa hobb iveth quill tamsin fenwick maren osk".split()
EDGE = np.r_[60, 600 * np.sinh(np.arange(1, 25) * .93 / 6)]      # about one critical band each, 60 Hz to 15 kHz
def bands(y, hop=.01):
    """Energy per ear band and per 10 ms (dB)"""
    n = 1024; h = int(SR * hop); y = np.r_[y, np.zeros(n)]; F = np.abs(np.fft.rfft(np.lib.stride_tricks.sliding_window_view(y, n)[::h] * np.hanning(n), axis=1)) ** 2; f = np.fft.rfftfreq(n, 1 / SR)
    return 10 * np.log10(np.stack([F[:, (f >= a) & (f < b)].sum(1) if ((f >= a) & (f < b)).any() else F[:, np.argmin(np.abs(f - (a + b) / 2))] for a, b in zip(EDGE[:-1], EDGE[1:])], 1) + 1e-9)
def start(y): e = np.sqrt(np.convolve(y ** 2, np.ones(220) / 220, "same")); return np.argmax(e > e.max() * .316) / SR * 1000
def bright(y): P = np.abs(np.fft.rfft(y)) ** 2; f = np.fft.rfftfreq(len(y), 1 / SR); return (P * f).sum() / P.sum()
def alike(a, b):
    """Compares shape over time and pitch, loudness removed"""
    n = max(len(a), len(b)); A, B = [np.maximum(np.r_[bands(y)[:n], np.full((max(0, n - len(bands(y))), 24), -90)], bands(y).max() - 45) for y in (a, b)]; m = min(len(A), len(B)); A, B = A[:m], B[:m]; return np.corrcoef((A - A.max()).ravel(), (B - B.max()).ravel())[0, 1]
def main():
    out = sys.argv[1]; o = dict(a.split("=", 1) for a in sys.argv[2:]); src = o.get("folder", "audio"); os.makedirs(out, exist_ok=True); snd, rows, odd = {}, [], []
    for p in sorted(glob.glob(src + "/*.wav") + glob.glob(src + "/*.ogg")):
        k = os.path.splitext(os.path.basename(p))[0]
        if "only" in o and not k.startswith(tuple(o["only"].split(","))): continue
        y = read(p); snd[k] = y; m = y if y.ndim == 1 else y.mean(0); name = re.sub(r"_\d+$", "", k); goal, avg = level(name)
        r = dict(name=k, sec=round(len(m) / SR, 2), lufs=round(loudness(y, None if avg else .4), 1), goal=goal, peak=round(20 * np.log10(np.abs(y).max() + 1e-9), 1), start=round(start(m)), bright=round(bright(m)), low=round(float((np.abs(np.fft.rfft(m)[:int(120 * len(m) / SR)]) ** 2).sum() / (np.abs(np.fft.rfft(m)) ** 2).sum()), 2)); rows.append(r)
        if abs(r["lufs"] - goal) > 1.5: odd.append(f"{k}: loudness {r['lufs']}, wanted {goal}")
        if r["peak"] > -.5: odd.append(f"{k}: peak {r['peak']} dB")
        if re.match(r"hit_|mat_|step_|danger_low|kill|death|click|.*_hit$|tower_hit", name) and r["start"] > 25: odd.append(f"{k}: starts late, {r['start']} ms")
        if r["low"] > .8 and "stem" not in k: odd.append(f"{k}: {round(r['low'] * 100)}% of its energy is under 120 Hz, lost on small speakers")
    with open(out + "/report.csv", "w", newline="") as f: w = csv.DictWriter(f, rows[0].keys()); w.writeheader(); w.writerows(rows)
    print(len(rows), "files;", len(odd), "to look at"); [print("  ", x) for x in odd]
    one = lambda n: snd.get(n, snd.get(n + "_1"))
    for kind in ("atk_{}", "hit_{}", "{}_r_hit", "{}_q"):
        S = {h: one(kind.format(h)) for h in HEROES}; S = {h: y for h, y in S.items() if y is not None}
        if len(S) > 2: M = sorted(((alike(S[a], S[b]), a, b) for i, a in enumerate(S) for b in list(S)[i + 1:]), reverse=True); print(kind, "average likeness %.2f; closest:" % np.mean([m[0] for m in M]), ", ".join("%s-%s %.2f" % (a, b, c) for c, a, b in M[:4]))
    if one("atk_osk") is not None:      # a fight with everything going on, at the loudness the game plays it, and each warning on top
        g = np.random.default_rng(3); n = SR * 6; bed = np.zeros(n)
        for h in HEROES:
            for k, gain in ((f"atk_{h}", .7), (f"hit_{h}", .7), (f"{h}_q", .7), (f"{h}_q_hit", .7)):
                y = one(k)
                if y is not None: i = g.integers(0, n - len(y)); bed[i:i + len(y)] += y * gain
        if one("stem_fight") is not None:
            for s, a in (("calm", .45), ("tension", .7), ("fight", 1.0)): y = one("stem_" + s); y = y.mean(0)[SR * 8:SR * 14]; bed += y * a * .4 ** 1.5 / .8 ** 1.5
        B = bands(bed); B = np.percentile(B, 75, axis=0)
        for k in [k for k in snd if re.match(r"danger_|death|kill$|tower_fall|tower_shot_1|.*_r_hit$|quill_r_fly|last_hit_1|ping|level", k)]: y = snd[k]; y = y if y.ndim == 1 else y.mean(0); T = np.sort(bands(y), axis=0)[-8:].mean(0); print("   over a fight: %-16s %2d of 24 bands clear by 6 dB" % (k, (T > B + 6).sum()))
    if "sheet" in o:
        import matplotlib; matplotlib.use("Agg"); import matplotlib.pyplot as plt
        ks = [k for w in o["sheet"].split(",") for k in snd if k.startswith(w)]; c = 6; r = -(-len(ks) // c); fig, ax = plt.subplots(r, c, figsize=(3.1 * c, 2.0 * r), squeeze=False); [a.axis("off") for a in ax.ravel()]
        for a, k in zip(ax.ravel(), ks):
            y = snd[k] if snd[k].ndim == 1 else snd[k].mean(0); n = 1024; h = max(64, len(y) // 400); F = 20 * np.log10(np.abs(np.fft.rfft(np.lib.stride_tricks.sliding_window_view(np.r_[y, np.zeros(n)], n)[::h] * np.hanning(n), axis=1)).T + 1e-6)
            a.axis("on"); a.pcolormesh(np.arange(F.shape[1]) * h / SR, np.fft.rfftfreq(n, 1 / SR)[1:], F[1:], vmin=F.max() - 75, vmax=F.max(), cmap="magma"); a.set_yscale("log"); a.set_ylim(43, 18000); a.set_title(k, fontsize=8); a.tick_params(labelsize=6)
        fig.tight_layout(); fig.savefig(out + "/sheet.png", dpi=75); print("drew", len(ks), "->", out + "/sheet.png")
if __name__ == "__main__": main()
