"""The voices of the heroes who came after the first fifteen: synthesised here, no samples.
uv run --with numpy --with scipy --with soundfile python tools/make_hero_audio.py [name ...]
Names as view/sfx.gd wants them: atk_<hero>_1 to 3, hit_<hero>_1 to 3, <hero>_<q|w|e|r> when it is cast and <hero>_<q|w|e|r>_hit when it lands."""
import os, sys
import numpy as np
import soundfile as sf
import sound_lib as S
from sound_lib import SR, u, t, mix, lp, hp, bp, unit, noise, thump, iron, sweep

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "audio")

# ---------------------------------------------------------------- Signal: relays, lamps, two water tanks, and one very official whistle
def relay(k=1.0): return mix((0, noise(.03, 1800, 9000, .003) * .8), (.004, iron(u(1500, 1900) * k, .07, .0002, .02, 10) * .5), (.022, noise(.02, 900, 5000, .004) * .4))
def lamp(f, d=.12):
    """The hum with which a lamp comes on: square at the edges, soft in the middle"""
    x = t(d); return lp(np.tanh(2.2 * np.sin(2 * np.pi * f * x + .15 * np.sin(2 * np.pi * 50 * x))), 3600) * np.minimum(1, x / .004) * np.minimum(1, (d - x) / .03) * .5
def pea(d, f=2780, rate=34, push=1.0):
    """A whistle with a pea in it: two tones that rub against each other, and the pea going round"""
    x = t(d); e = np.minimum(1, x / .012) * np.minimum(1, (d - x) / .035); flap = .5 + .5 * np.sin(2 * np.pi * rate * x + 1.1 * np.sin(2 * np.pi * 5.3 * x)); p = 2 * np.pi * np.cumsum(f * (1 + .028 * flap - .05 * np.exp(-x / .018))) / SR
    return (np.sin(p) * (.55 + .45 * flap) + .42 * np.sin(p * 1.083) * flap + .16 * np.sin(2 * p) + noise(d, 2200, 7500)[:len(x)] * .22 * push) * e
def tank(f=150, d=.5): return mix((0, iron(f, d, .0012, .010, 18) * .8), (0, thump(78, .2, .05) * .8))
def skid(d=.4): x = t(d); return (np.sign(np.sin(2 * np.pi * np.cumsum(u(880, 960) * (1 - .22 * x / d) * (1 + .02 * np.sin(2 * np.pi * 31 * x))) / SR)) * .10 + noise(d, 900, 3600)[:len(x)] * .5) * np.minimum(1, x / .02) * (1 - x / d) ** 1.4

def shot(k): return lambda: mix((0, relay(k)), (.016, lamp(620 * k, .10) * .8), (.02, sweep(1500 * k, 700 * k, .10, .04) * .28))
def struck(k): return lambda: mix((0, noise(.05, 700, 6000, .010) * .7), (0, thump(130 * k, .13, .03)), (.006, iron(900 * k, .16, .0003, .02, 9) * .35), (.012, lamp(410 * k, .06) * .3))
def whistle(): return mix((0, pea(.13)), (.165, pea(.36, 2830)))
def crossing(): return mix((0, tank(170, .35) * .8), (.05, relay()), (.14, lamp(440)), (.20, relay(1.1) * .7), (.30, lamp(554)), (.36, relay(1.2) * .7), (.46, lamp(740, .20)))
def pulled_over(): return mix((0, thump(92, .3, .07) * 1.1), (0, noise(.10, 300, 2600, .02) * .7), (.03, skid(.42) * .6), (.02, tank(230, .3) * .35))
def all_red(): x = t(.62); return mix((0, relay(.8)), (.03, lp(np.tanh(3 * np.sin(2 * np.pi * np.cumsum(100 + 120 * (x / .62) ** 2) / SR)), 1500) * (x / .62) ** 1.4 * .7), (.02, lamp(554, .14) * .6), (.30, lamp(554, .14) * .8))
def stop(): return mix((0, thump(52, .6, .16) * 1.5), (0, iron(110, .9, .0016, .007, 22) * .7), (.004, relay(.7)), (.02, pea(.74, 2690, 38) * .42), (.05, skid(.62) * .50), (.13, skid(.50) * .32), (.02, lamp(220, .60) * .55), (.02, lamp(277, .60) * .40))

ALL = {f"atk_signal_{i + 1}": shot(k) for i, k in enumerate((1.0, .94, 1.07))} | {f"hit_signal_{i + 1}": struck(k) for i, k in enumerate((1.0, .92, 1.08))} | {
    "signal_q": whistle, "signal_w": crossing, "signal_e_hit": pulled_over, "signal_r": all_red, "signal_r_hit": stop}

if __name__ == "__main__":
    for n in sys.argv[1:] or ALL:
        S.seed(n); y = S.finish(S.room(ALL[n](), .5, .12), n)
        if len(y) > SR: sf.write(f"{OUT}/{n}.ogg", np.clip(y, -1, 1), SR, format="OGG", subtype="VORBIS")
        else: S.write(f"{OUT}/{n}", y, ogg=False)
        print("%-14s %.2f s  peak %.2f  %.1f LUFS" % (n, len(y) / SR, np.abs(y).max(), S.loudness(y)), flush=True)
