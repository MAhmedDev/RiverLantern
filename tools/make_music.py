"""Writes and plays the music: one original piece in D dorian, cut into layers of equal length that fit on top of each other, and two endings.
The game fades the layers in and out with the state of the match (view/sfx.gd): calm, lead (the tune), tension, fight, boss.
uv run --with numpy --with scipy python tools/make_music.py [stem_calm ...]"""
import os, sys
from multiprocessing import Pool
import numpy as np
from sound_lib import *

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "audio")
BEAT, BARS = 60 / 72, 16; BAR = BEAT * 4; TOTAL = BAR * BARS
NOTE = {n: i for i, n in enumerate("C . D . E F . G . A . B".split()) if n != "."}
def hz(n): return 440 * 2 ** ((NOTE[n[0]] + (1 if "#" in n else 0) + 12 * (int(n[-1]) + 1) - 69) / 12)
CH = {"Dm": ["D2", "A2", "D3", "F3", "A3"], "G": ["G2", "D3", "G3", "B3", "D4"], "F": ["F2", "C3", "F3", "A3", "C4"], "C": ["C2", "G2", "E3", "G3", "C4"], "Am": ["A2", "E3", "A3", "C4", "E4"]}
SONG = "Dm Dm G Dm F C Dm Am Dm G F C G Am Dm Dm".split()
TUNE = """A4 1.5 D5 .5 E5 1 F5 1 | E5 1 D5 1 A4 2 | B4 1.5 A4 .5 G4 1 B4 1 | A4 3 - 1 | C5 1.5 D5 .5 F5 1 A5 1 | G5 1.5 E5 .5 C5 2 | D5 1 E5 .5 F5 .5 E5 1 D5 1 | E5 3 - 1 |
A4 1.5 D5 .5 E5 1 F5 1 | G5 1.5 F5 .5 D5 1 B4 1 | C5 1 A4 1 F5 1 E5 1 | E5 1.5 D5 .5 C5 1 G4 1 | B4 1 D5 1 G5 1.5 F5 .5 | E5 1.5 C5 .5 A4 2 | D5 1 F5 .5 E5 .5 D5 1 C5 .5 A4 .5 | D5 3 - 1"""

# ---------------------------------------------------------------- instruments
def dulcimer(f, d=2.6, hard=.6):
    """Two wire strings a hair apart, struck with a small wooden hammer, over a spruce box"""
    y = mix((0, string(f, d, .42, .9965, hard)), (.0006, string(f * 1.0016, d, .42, .9965, hard))); return unit(y + .35 * bp(y, 180, 420) + .10 * np.pad(wood(520, .06, .0005), (0, len(y)))[:len(y)]) * np.minimum(1, (len(y) - np.arange(len(y))) / 3000)
def flute(f, d, soft=1.0):
    x = t(d + .12); e = np.minimum(1, x / .09) * np.minimum(1, (d + .12 - x) / .14); vib = 1 + .0045 * np.sin(2 * np.pi * 5.1 * x + u(0, 6)) * np.clip((x - .25) / .5, 0, 1); ph = 2 * np.pi * np.cumsum(f * vib * (1 - .02 * np.exp(-x / .025))) / SR
    return (np.sin(ph) + .28 * np.sin(2 * ph + .4) + .12 * np.sin(3 * ph) + .03 * np.sin(4 * ph)) * e * (1 + .10 * np.sin(2 * np.pi * 5.1 * x)) + .10 * soft * unit(bp(rng_n(len(x)), f * .9, f * 3.2)) * e + .16 * unit(bp(rng_n(len(x)), 1500, 5000)) * np.exp(-x / .03)
def rng_n(n): import sound_lib; return sound_lib.rng.standard_normal(n)
def bowed(f, d, attack=.5, bright=1500, voices=4, rel=.6):
    x = t(d + rel); e = np.minimum(1, x / attack) ** 1.2 * np.minimum(1, (d + rel - x) / rel); y = np.zeros(len(x))
    for _ in range(voices): g = f * (1 + u(-.0035, .0035)); ph = np.cumsum(g * (1 + .003 * np.sin(2 * np.pi * u(4.4, 5.6) * x + u(0, 6)))) / SR + u(0, 1); y += 2 * np.mod(ph, 1) - 1
    return unit(lp(lp(y, bright), bright * 2)) * e
def reed(f, d, rel=.8): x = t(d + rel); return unit(sum(np.sin(2 * np.pi * f * h * (1 + s) * x + u(0, 6)) * h ** -1.1 for h in range(1, 8) for s in (-.0011, .0013))) * np.minimum(1, x / .9) * np.minimum(1, (d + rel - x) / rel)
def skin(f=92, d=.9, hard=.5): return unit(ring(f * np.array([1, 1.59, 2.14, 2.30, 2.65, 2.92, 3.6]), [1, .55, .4, .3, .25, .2, .12], d, .05, .004 - .003 * hard, .01) + .35 * hard * np.pad(noise(.05, 300, 4000, .008), (0, int(SR * d)))[:int(SR * d)] + .8 * np.pad(thump(f * 1.15, d * .8, .13, .75), (0, int(SR * d)))[:int(SR * d)])
def rosin(f, d): x = t(d + .05); y = 2 * np.mod(np.cumsum(f * (1 + .004 * np.sin(2 * np.pi * 5.5 * x))) / SR, 1) - 1; return unit(lp(hp(y, 250), 3200) + .35 * lp(y * (np.sin(2 * np.pi * f * .5 * x) > .3), 2400)) * np.minimum(1, x / .03) * np.minimum(1, (d + .05 - x) / .06)      # a wheel fiddle

class Tape:
    """Stereo buffer. What rings past the end of a loop comes back at its start."""
    def __init__(s, sec, tail=7.0): s.n = int(round(SR * sec)); s.y = np.zeros((2, s.n + int(SR * tail)))
    def add(s, at, y, gain=1.0, side=0.0, wide=0.0):
        i = int(max(0, at) * SR); y = y[:s.y.shape[1] - i]; a = np.sqrt((1 - side) / 2) * gain; b = np.sqrt((1 + side) / 2) * gain; s.y[0, i:i + len(y)] += y * a; j = i + int(wide * SR); y = y[:s.y.shape[1] - j]; s.y[1, j:j + len(y)] += y * b
    def done(s, wet=.25, sec=2.4, dark=4200, loop=True):
        out = np.stack([room(c, sec, wet, dark, .02) for c in s.y]); n = s.n; y = out[:, :n].copy()
        if loop:
            rest = out[:, n:]
            while rest.shape[1]: m = min(n, rest.shape[1]); y[:, :m] += rest[:, :m]; rest = rest[:, m:]
            return y
        out *= np.minimum(1, (out.shape[1] - np.arange(out.shape[1])) / (SR * 2.0)); return out
def tune(): return [[(w[i], float(w[i + 1])) for i in range(0, len(w), 2)] for w in (b.split() for b in TUNE.replace("\n", " ").split("|"))]

# ---------------------------------------------------------------- the layers
def calm():
    T = Tape(TOTAL)
    for b, c in enumerate(SONG):
        ch = [hz(n) for n in CH[c]]; at = b * BAR; T.add(at, reed(ch[0] * 2, BAR), .16, -.2, .004)
        for i, f in enumerate(ch[1:]): T.add(at - .05, bowed(f, BAR, 1.1, 900 + 150 * i, rel=1.4), .17, (-.7, .5, -.3, .7)[i], .011)
        up = [ch[2] * 2, ch[3] * 2, ch[4] * 2, ch[2] * 4]
        for beat, k in ([(0, 0), (1.5, 2), (2.5, 1)], [(.5, 1), (2, 3)], [(0, 2), (1, 1), (3, 0)], [(1, 3), (2.5, 2), (3.5, 1)])[b % 4]: T.add(at + beat * BEAT + u(-.012, .012), dulcimer(up[k], 3.0, u(.35, .6)), u(.26, .38), u(-.5, .5), .002)
        if b % 8 == 0: T.add(at, unit(bronze(hz("D3"), 5.0, .005, .0007)), .20, .25, .003)
    return T.done(.32)
def lead(gain=.5):
    T = Tape(TOTAL)
    for b, bar in enumerate(tune()):
        at = b * BAR
        for n, d in bar:
            if n != "-": T.add(at + u(0, .015), flute(hz(n), d * BEAT * .96), gain, .12, .003)
            at += d * BEAT
    return T.done(.42, 2.8)
def tension():
    T = Tape(TOTAL)
    for b, c in enumerate(SONG):
        ch = [hz(n) for n in CH[c]]; at = b * BAR
        for i in range(8): T.add(at + i * BEAT / 2 + u(-.006, .006), bowed(ch[1] if i % 4 != 3 else ch[2], .16, .02, 750, 3, .16), .42 if i % 4 == 0 else .28, -.25, .006)
        for o, g in ((0, .5), (.42, .32), (2, .42), (2.42, .28)): T.add(at + o * BEAT, skin(78, .8, .15), g, .05)
        for i, k in enumerate((2, 4, 3, 4, 2, 4, 3, 1)): T.add(at + (i + .5) * BEAT / 2, dulcimer(ch[k] * 2, 1.1, .3), .13, .55, .002)
        if b % 4 == 3: T.add(at + BEAT, unit(iron(hz("A4"), 4.2, .004, .0012, 7)) * swell(4.2, .5, 1.6, 1.4), .14, -.6, .012)
    return T.done(.22, 1.9)
def fight():
    T = Tape(TOTAL)
    H = tune()
    for b, c in enumerate(SONG):
        ch = [hz(n) for n in CH[c]]; at = b * BAR; e = BEAT / 4      # sixteenths here are the eighths of a pulse twice as fast
        for i, g in enumerate((1, 0, .3, .55, 0, .35, .8, .3, .95, 0, .35, .55, 0, .8, .45, .6)):
            if g: T.add(at + i * e + u(-.004, .004), skin(86 if g > .7 else 118, .6, .35 + .5 * g), .62 * g, -.15 if g > .7 else .3)
        for i in range(16): T.add(at + i * e + u(-.003, .003), unit(wood(1150 if i % 2 else 900, .06, .0003, .04)), (.16, .07, .11, .07)[i % 4], .55)
        for i in range(16): T.add(at + i * e, bowed(ch[(0, 1, 1, 2, 1, 1, 2, 1)[i % 8]] * 2, .07, .008, 1500, 3, .07), (.34, .20, .24, .20)[i % 4], -.45, .005)
        T.add(at, unit(bronze(hz("D4") if c in ("Dm", "G") else ch[2] * 2, 2.2, .0009, .0012)), .24, .2, .002)
        if b % 4 == 3: [T.add(at + (12 + i) * e, skin(140 - 14 * i, .5, .8), .4 + .08 * i, .4 - .2 * i) for i in range(4)]
        x = at
        for n, d in H[b]:
            if n != "-": T.add(x, rosin(hz(n) / 2, d * BEAT * .94), .20, .1, .008); T.add(x, rosin(hz(n), d * BEAT * .94), .11, .3, .011)
            x += d * BEAT
    return T.done(.16, 1.4)
def boss():
    T = Tape(TOTAL)
    for b, c in enumerate(SONG):
        ch = [hz(n) for n in CH[c]]; at = b * BAR
        for o, g in ((0, 1), (1.5, .5), (2, .85), (3.5, .55), (3.75, .6)) if b % 2 else ((0, 1), (2, .8), (3, .45)): T.add(at + o * BEAT, skin(54, 1.6, .7), .85 * g, u(-.2, .2), .001); T.add(at + o * BEAT, skin(71, 1.2, .5), .45 * g, .4)
        T.add(at, horn(ch[0] * 2, BAR * .98, .35, 7), .20, -.35, .009); T.add(at, horn(ch[0] * 3, BAR * .98, .5, 5), .11, .35, .013)
        if b % 2 == 0: T.add(at + 2 * BEAT, horn(ch[0] * 2 * 2 ** (1 / 12), BEAT * 1.9, .7, 5), .10, .1, .01)      # a semitone rub that never settles
        T.add(at, bowed(ch[0], BAR, .3, 420, 5, .8), .42, 0, .008)
        if b % 2 == 0: T.add(at, unit(bronze(hz("D2") * 1.0, 6.0, .0012, .0008)), .36, -.2, .003); T.add(at + 1.02 * BEAT, unit(bronze(hz("D3") * 1.06, 4.0, .0012, .0011)), .15, .5, .003)
        for o in (1, 3): T.add(at + o * BEAT, unit(chain(7, .3, 1300)), .11, .6 if o == 1 else -.6)
    return T.done(.30, 2.8)
def victory():
    T = Tape(9.6, 6.0); k = [("D3", "A3", "D4", "F#4"), ("G3", "B3", "D4", "G4"), ("A3", "C#4", "E4", "A4"), ("D3", "A3", "D4", "F#4", "A4", "D5")]
    for i, ch in enumerate(k):
        at = i * 1.667 * (1 if i < 3 else 1); d = 1.667 if i < 3 else 4.6
        for j, n in enumerate(ch): T.add(at, bowed(hz(n), d, .15 if i else .4, 2300, 4, 1.2), .17, (-.6, .4, -.2, .6, -.4, .3)[j], .010)
        T.add(at, bowed(hz(ch[0]) / 2, d, .1, 700, 4, 1.0), .28); T.add(at, skin(66, 1.4, .6), .6)
        for j in range(8 if i < 3 else 14): T.add(at + j * 1.667 / 8, dulcimer(hz(ch[j % len(ch)]) * (2 if j < 8 else 4), 2.6, .7), .22, -.5 + .14 * (j % 8), .002)
    for at, n, d in ((0, "D5", .62), (.62, "E5", .21), (.83, "F#5", .8), (1.67, "G5", .62), (2.29, "F#5", .21), (2.5, "D5", .8), (3.33, "E5", .62), (3.95, "F#5", .21), (4.16, "E5", .4), (4.57, "A5", .42), (5.0, "D5", .4), (5.42, "F#5", .4), (5.83, "D6", 3.6)): T.add(at, flute(hz(n), d), .34, .1, .003)
    for i, n in enumerate(("D3", "D4", "A4", "D5")): T.add(5.0 + .05 * i, unit(bronze(hz(n), 6.0, .0012, .0008)), .30, .3 - .2 * i, .003)
    return T.done(.34, 2.8, loop=False)
def defeat():
    T = Tape(10.4, 6.0)
    for at, ch in ((0, ("D3", "A3", "F4")), (3.4, ("G2", "D3", "B3")), (6.8, ("A2", "E3", "B3"))): [T.add(at, bowed(hz(n), 3.4, 1.3, 1100, 3, 1.8), .16, (-.5, .1, .5)[j], .012) for j, n in enumerate(ch)]
    for at, n, d in ((.7, "A4", 1.2), (1.9, "F4", .6), (2.5, "E4", .9), (3.9, "D4", 1.2), (5.1, "F4", .6), (5.7, "D4", 1.0), (7.3, "E4", 3.0)): T.add(at, flute(hz(n), d, 1.6), .34, .05, .003)
    for at in (0, 6.8): T.add(at, unit(bronze(hz("D3") if at == 0 else hz("A2"), 6.0, .004, .0008)), .30, .2, .003)
    return T.done(.42, 3.2, loop=False)
R = {"stem_calm": calm, "stem_lead": lead, "stem_tension": tension, "stem_fight": fight, "stem_boss": boss, "music_victory": victory, "music_defeat": defeat}
def make(name):
    seed(name); y = R[name]()
    if name.startswith("music_"): y = y[:, :np.nonzero(np.abs(y).max(0) > np.abs(y).max() * .002)[0][-1]]
    return os.path.basename(write(os.path.join(OUT, name), finish(y, name), True)), y.shape[1] / SR
if __name__ == "__main__":
    with Pool(int(os.environ.get("JOBS", "4"))) as p: [print(*x) for x in p.imap(make, [k for k in R if len(sys.argv) < 2 or k in sys.argv[1:]])]
