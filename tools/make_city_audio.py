"""Music and background sounds of Iquitos and Kinshasa, composed for this game and synthesised here: no samples, no quotations.
uv run --with numpy --with scipy --with soundfile python tools/make_city_audio.py [name ...]
Writes audio/<name>_<town>.ogg, which is played there instead of audio/<name>.ogg (Sfx.town).

Iquitos: a river cumbia in E minor. A wet electric guitar has the tune, a scraper and hand drums keep it walking; in the evening a cane flute.
Kinshasa: a rumba in G. Three guitars answer each other over a bass that sings, and halfway the fast part begins; in the evening thumb pianos in 12/8.

A bar is a line of tokens on a grid: degrees of the scale, ' an octave up, , an octave down, . goes on, - silence."""
import os, sys
import numpy as np
import soundfile as sf
from scipy.signal import lfilter, fftconvolve
import sound_lib as S
from sound_lib import SR, u, t, lp, hp, bp, unit, bubble, voice, noise

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "audio")
MAJOR, MINOR = (0, 2, 4, 5, 7, 9, 11), (0, 2, 3, 5, 7, 8, 10)
hz = lambda m: 440 * 2 ** ((m - 69) / 12)

# ---------------------------------------------------------------- instruments: (Hz, seconds, loudness 0-1) -> sound
def guitar(f, d, v, bright=.5, pick=.17, ring=.996, damp=.35):
    """An electric guitar: a string plucked near the bridge, heard by a pickup, through a small amplifier"""
    n = int(SR * (d + .10)); N = SR / f; k = int(N - damp); fr = N - damp - k; burst = lp(S.rng.standard_normal(k + 1), 1500 + 6500 * bright * (.5 + .5 * v)); x = np.zeros(n); x[:len(burst)] = burst - burst.mean()
    p = max(1, int(N * pick)); x[p:] -= .9 * x[:-p]
    a = np.zeros(k + 3); a[0] = 1; g = ring; a[k] -= g * (1 - damp) * (1 - fr); a[k + 1] -= g * ((1 - damp) * fr + damp * (1 - fr)); a[k + 2] -= g * damp * fr
    y = lfilter([1], a, x); y = unit(y); y = .8 * y + .35 * bp(y, 700, 2600, 1)
    y[int(SR * d):] *= np.linspace(1, 0, n - int(SR * d)) ** 2; return lp(np.tanh(y * 1.3), 5200, 1) * v
def bass(f, d, v):
    x = t(d + .06); e = np.minimum(1, x / .006) * np.exp(-x / .55) * np.minimum(1, (d + .06 - x) / .05); th = noise(.03, 200, 1500, .008); y = (np.sin(2 * np.pi * f * x) + .45 * np.sin(4 * np.pi * f * x + .4) * np.exp(-x / .25) + .22 * np.sin(6 * np.pi * f * x) * np.exp(-x / .12)) * e
    y[:len(th)] += th * .12; return np.tanh(y * 1.4) * .43 * v
def flute(f, d, v):
    """A cane flute: breath first, then the note, which begins to shake when it is held"""
    d = max(d, .12); x = t(d + .05); e = np.minimum(1, x / .05) ** .7 * np.minimum(1, (d + .05 - x) / .07); shake = np.clip((x - .28) / .4, 0, 1); p = f * (1 - .018 * np.exp(-x / .035)) * (1 + .006 * shake * np.sin(2 * np.pi * 5.2 * x)); ph = 2 * np.pi * np.cumsum(p) / SR
    y = np.sin(ph) + .28 * np.sin(2 * ph) + .13 * np.sin(3 * ph) + .04 * np.sin(4 * ph); air = noise(d + .05, f * .9, f * 3.2)[:len(x)]; air = np.pad(air, (0, len(x) - len(air))); return (y * (1 - .12 * shake * (1 + np.sin(2 * np.pi * 5.2 * x))) + air * (.10 + .5 * np.exp(-x / .04))) * e * .6 * v
def thumb(f, d, v):
    """A thumb piano: an iron tongue on a hollow board, with a bottle top that buzzes along"""
    x = t(max(d, .9)); y = np.sin(2 * np.pi * f * x) * np.exp(-x / .42) + .22 * np.sin(2 * np.pi * f * 2.01 * x) * np.exp(-x / .2) + .16 * np.sin(2 * np.pi * f * 6.2 * x) * np.exp(-x / .035); b = bp(np.sign(np.sin(2 * np.pi * f * x)) * np.exp(-x / .16), 2500, 6000) * .10; k = noise(.03, 200, 900, .008); y[:len(k)] += k * .25
    return (y + b) * np.minimum(1, x / .0015) * np.minimum(1, (x[-1] - x) / .05) * .8 * v
def organ(f, d, v): x = t(d + .03); return sum(a * np.sin(2 * np.pi * f * h * x * (1 + s)) for h, a in ((1, 1), (2, .6), (3, .25), (4, .18)) for s in (-.0015, .0018)) * np.minimum(1, x / .012) * np.minimum(1, (d + .03 - x) / .03) * .26 * v
def box(f, d, v):
    x = t(d + .02); return sum(k * np.sin(2 * np.pi * f * (i + 1) * r * x + i) for i, k in enumerate((1.0, .55, .62, .30, .34, .16, .16, .07)) for r in (.9985, 1.0015)) * np.minimum(1, x / .02) * np.minimum(1, (d + .02 - x) / .04) * (.6 + .4 * np.exp(-x * 5)) * .22 * v
def conga(f, open_, v): d = .34 if open_ else .12; x = t(d); y = np.sin(2 * np.pi * np.cumsum(f * (1 + .10 * np.exp(-x / .018))) / SR) * np.exp(-x / (.095 if open_ else .022)) + .35 * np.sin(2 * np.pi * f * 1.59 * x) * np.exp(-x / .04); k = noise(d, 500, 3800, .007 if open_ else .012); return (y + k * (.28 if open_ else .6)) * np.minimum(1, (d - x) / .02) * 1.45 * v
def kick(v, f=62): x = t(.24); return (np.sin(2 * np.pi * np.cumsum(f * (1 + 1.3 * np.exp(-x / .016))) / SR) * np.exp(-x / .075) + noise(.24, 900, 3500, .004) * .18) * v
def snare(v): return (noise(.17, 1200, 8000, .045) * .8 + S.sweep(230, 175, .17, .035)[:int(SR * .17)] * .6) * v
def stick(v, f=2350): return S.wood(f, .09, .0002, .02) * .75 * v
def shaker(v, k=.018): return noise(.09, 4800, 12000, k, .012) * 2.4 * v
def scrape(d, v):
    """A stick drawn over a notched gourd"""
    n = int(SR * d); y = np.zeros(n); at = 0.0
    while at < d: y[min(n - 1, int(at * SR))] = u(.6, 1); at += 1 / (95 + 60 * at / d) * u(.92, 1.08)
    x = np.linspace(0, 1, n); return unit(fftconvolve(y, noise(.03, 1900, 6500, .0045, .0003))[:n]) * np.minimum(1, x * 12) * (1 - x) ** .6 * 1.9 * v
def cow(v, f=640): x = t(.16); return sum(a * np.sin(2 * np.pi * f * r * x) for r, a in ((1, 1), (1.48, .7), (2.7, .2))) * np.exp(-x / .035) * .9 * v

# ---------------------------------------------------------------- the player
class Piece:
    def __init__(p, bpm, bars, key, scale, steps=16, beats=4, swing=0.0):
        p.step = 60 / bpm * beats / steps; p.steps = steps; p.bars = bars; p.key = key; p.scale = scale; p.swing = swing; p.len = int(SR * p.step * steps * bars); p.out = np.zeros((2, p.len + SR * 4)); p.wet = np.zeros((2, p.len + SR * 4))
    def pitch(p, tok, octave=0):
        up = tok.count("'") - tok.count(",") + octave; tok = tok.strip("',"); sharp = tok.count("#"); d = int(tok.strip("#")) - 1; return p.key + 12 * (up + d // 7) + p.scale[d % 7] + sharp
    def put(p, bar, step, y, pan=0.0, wet=.15, loose=.004):
        at = (bar * p.steps + step + (p.swing if int(step) % 2 else 0)) * p.step + (S.rng.normal(0, loose) if loose else 0); i = int(at * SR) % p.len; y = y[:p.out.shape[1] - i]; a = (pan + 1) * np.pi / 4
        for c, g in enumerate((np.cos(a), np.sin(a))): p.out[c, i:i + len(y)] += y * g; p.wet[c, i:i + len(y)] += y * g * wet
    def line(p, bar, text, play, v=1.0, octave=0, pan=0.0, wet=.2, hold=1.0, accent=(1, .72, .85, .74), under=None, loose=.004):
        """One bar of notes. under: a chord; then a second voice goes along on its nearest note at least a third below."""
        k = text.split(); assert len(k) in (p.steps, p.steps // 2), (len(k), text); w = p.steps // len(k)
        for i, n in enumerate(k):
            if n in ".-": continue
            L = 1
            while i + L < len(k) and k[i + L] == ".": L += 1
            m = p.pitch(n, octave); d = L * w * p.step * hold; g = v * accent[i % len(accent)] * u(.9, 1.06); p.put(bar, i * w, play(hz(m), d, g), pan, wet, loose)
            if under:
                low = [q for q in range(m - 9, m - 2) if any((q - p.pitch(c)) % 12 == 0 for c in under.split())]
                if low: p.put(bar, i * w, play(hz(low[-1]), d, g * .7), pan + (.25 if pan < 0 else -.25), wet, loose)
    def beat(p, bar, text, hits, pan=0.0, wet=.1, loose=.003):
        """Letters on the grid, each a sound of its own"""
        k = text.replace(" ", ""); w = p.steps / len(k)
        for i, c in enumerate(k):
            if c in hits: p.put(bar, i * w, hits[c](u(.85, 1.08)), pan, wet, loose)
    def done(p, room=1.1, dark=4200, wet=1.0):
        n = int(SR * room * 1.3); out = p.out.copy()
        for c in range(2):
            tail = lp(S.rng.standard_normal(n), dark) * np.exp(-np.arange(n) / SR / (room / 5)); tail /= np.sqrt((tail ** 2).sum()); w = fftconvolve(p.wet[c], tail)[:p.out.shape[1] - 600]; out[c, 600:600 + len(w)] += hp(w, 180) * wet
        y = out[:, :p.len].copy(); rest = out[:, p.len:]; y[:, :rest.shape[1]] += rest      # what still sounds at the end belongs to the beginning: no seam
        return np.tanh(y / np.percentile(np.abs(y), 99.9) * .9)

# ---------------------------------------------------------------- Iquitos
IQ_A = [("1 3 5", "1' . . . 7 . 5 . 4 . 5 . . . . ."), ("1 3 5", "3 . 4 . 5 . 4 . 3 . 1 . . . . ."), ("3 5 7", "3 . . . 4 . 5 . 7 . 5 . . . 4 ."), ("3 5 7", "5 . . . . . . . 5 . 7 . 1' . . ."),
        ("7 2 4", "2' . . . 1' . 7 . 1' . 7 . 5 . . ."), ("7 2 4", "4 . 5 . 7 . 5 . 4 . . . 3 . . ."), ("1 3 5", "1 . 3 . 4 . 3 . 5 . 4 . 3 . . ."), ("1 3 5", "1 . . . . . . . . . . . 5 . 7 .")]
IQ_B = [("6 1 3", "3' . . . 3' . 2' . 1' . . . 7 . . ."), ("7 2 4", "2' . . . 2' . 1' . 7 . . . 4 . . ."), ("1 3 5", "1' . 7 . 5 . 7 . 1' . . . . . . ."), ("1 3 5", "5 . . . 7 . . . 5 . 4 . 3 . . ."),
        ("6 1 3", "3' . . . 3' . 2' . 1' . . . 7 . . ."), ("7 2 4", "2' . . . 4' . 2' . 1' . 7 . . . . ."), ("1 3 5", "1' . . 1' . . 7 . 5 . 4 . 3 . 4 ."), ("1 3 5", "1 . . . . . . . . . . . . . . .")]
IQ_C = [("1 3 5", "5 . . . . . 4 . 5 . 7 . 5 . . ."), ("6 1 3", "3' . . . . . 1' . 7 . 1' . . . . ."), ("3 5 7", "7 . . . . . 5 . 4 . 5 . 7 . . ."), ("7 2 4", "4 . . . 5 . 4 . 2 . . . . . . ."),
        ("6 1 3", "1' . . . 7 . 1' . 3' . . . 1' . . ."), ("7 2 4", "2' . . . 1' . 7 . 4 . . . 5 . . ."), ("1 3 5", "3 . 4 . 5 . 7 . 5 . 4 . 3 . 1 ."), ("1 3 5", "1 . . . . . . . . . . . . . . .")]
def cumbia(bpm, form, drive):
    p = Piece(bpm, len(form), 64, MINOR); lead = lambda f, d, v: guitar(f, d * .96, v, .75, .12, .9975, .25) * (1 + .20 * np.sin(2 * np.pi * 6.1 * t(d * .96 + .10)[:int(SR * (d * .96 + .10))]))
    for b, (ch, mel, who) in enumerate(form):
        c = ch.split(); last = b % 8 == 7; r, th, fi = c
        if who == "guitar": p.line(b, mel, lead, .62, 0, -.18, .42)
        elif who == "both": p.line(b, mel, lead, .55, 0, -.3, .4, under=ch); p.line(b, mel, organ, .42, 0, .35, .3)
        elif who == "flute": p.line(b, mel, flute, .40, 0, .1, .5)
        for s in (2, 6, 10, 14):                                                               # the chord, chopped, off the beat
            for i, n in enumerate(c): p.put(b, s + i * .06, guitar(hz(p.pitch(n, -1 if p.pitch(n) > 69 else 0)), p.step * 1.1, .20 * u(.85, 1.1), .45, .3, .985, .5), .45, .12)
        p.line(b, f"{r} . . . . . . . {fi} . . . {r}' . . ." if b % 2 == 0 else f"{r} . . . . . {r} . {fi} . . . {th}' . {fi} .", bass, .95 if drive else .85, -2 if p.pitch(r) < 70 else -3, 0, .02, .9, (1,))
        p.beat(b, "L.ssL.ssL.ssL.ss", {"L": lambda v: scrape(p.step * 1.7, .16 * v), "s": lambda v: scrape(p.step * .8, .09 * v)}, .55, .08)
        p.beat(b, "h.t.h.o.h.t.h.oo" if not last else "h.t.o.oOh.oOo.OO", {"h": lambda v: conga(190, False, .16 * v), "t": lambda v: conga(300, False, .13 * v), "o": lambda v: conga(236, True, .30 * v), "O": lambda v: conga(172, True, .36 * v)}, -.4, .16)
        p.beat(b, "k...k...k...k..." if drive else "k.......k.....k.", {"k": lambda v: kick((.62 if drive else .45) * v)}, 0, .02)
        if who == "both" or drive: p.beat(b, "c...c...c...c.c.", {"c": lambda v: cow(.10 * v, 720)}, .25, .15)
        if drive: p.beat(b, "....x..x.x..x..." if not last else "x.xxx.xxxxxxxxxx", {"x": lambda v: conga(420, True, .22 * v) + np.pad(noise(.1, 2500, 9000, .02) * .08, (0, int(SR * .34) - int(SR * .1)))}, .15, .2)
    return p
def form(*parts): return [(c, m, who) for bars, who in parts for c, m in bars]
def iq_evening():
    """Slow, on the water: a cane flute over a guitar picked with the fingers, one big soft drum"""
    f = form((IQ_C, ""), (IQ_C, "flute"), (IQ_A, "guitar"), (IQ_B, "flute")); p = Piece(76, len(f), 64, MINOR); soft = lambda f_, d, v: guitar(f_, d, v, .30, .28, .9965, .45)
    for b, (ch, mel, who) in enumerate(f):
        r, th, fi = ch.split(); o = -2 if p.pitch(r) < 70 else -3
        p.line(b, f"{r} . {fi} . {r}' . {th}' . {fi}' . {th}' . {r}' . {fi} .", lambda f_, d, v: soft(f_, .9, v), .34, o + (1 if p.pitch(r, o) < 45 else 0), .3, .3)
        if who == "flute": p.line(b, mel, flute, .36, 0, -.1, .75)
        if who == "guitar": p.line(b, mel, lambda f_, d, v: guitar(f_, d, v, .6, .14, .9975, .3), .46, 0, -.3, .6, under=ch)
        p.line(b, f"{r} . . . . . . . . . {fi} . . . . .", bass, .85, o, 0, .03, .95, (1,))
        p.beat(b, "D.......d.....d.", {"D": lambda v: conga(98, True, .50 * v), "d": lambda v: conga(122, True, .30 * v)}, -.1, .35)
        p.beat(b, "s.s.S.s.s.s.S.s.", {"s": lambda v: shaker(.035 * v, .02), "S": lambda v: shaker(.07 * v, .03)}, .5, .15)
    return p

# ---------------------------------------------------------------- Kinshasa
KI_A = [("1 3 5", "5 . . 5 . 6 . 5 . . 3 . . . 1 ."), ("1 3 5", "3 . . 5 . . 3 . 2 . 1 . . . . ."), ("4 6 1", "6 . . 6 . 1' . 6 . . 4 . . . 6 ."), ("4 6 1", "5 . . 4 . . 6 . 5 . . . . . . ."),
        ("5 7 2", "7 . . 7 . 1' . 2' . . 7 . . . 5 ."), ("5 7 2", "6 . . 5 . . 4 . 2 . . . 5 . 6 ."), ("4 6 1", "1' . . 6 . . 5 . 4 . 3 . 4 . 5 ."), ("5 7 2", "4 . . 2 . . 7, . 1 . . . . . . .")]
KI_V = [("1 3 5", "3' . . 3' . 2' . 1' . . 5 . . . 6 ."), ("1 3 5", "5 . . 3 . . 5 . 1' . . . . . . ."), ("4 6 1", "1' . . 6 . 1' . 4' . . 1' . . . 6 ."), ("4 6 1", "6 . . 5 . . 4 . 6 . . . . . . ."),
        ("5 7 2", "2' . . 2' . 1' . 7 . . 5 . . . 7 ."), ("5 7 2", "2' . . 1' . . 7 . 5 . . . 4 . 5 ."), ("4 6 1", "6 . 1' . 6 . 5 . 4 . 6 . 5 . 4 ."), ("5 7 2", "2 . . 5 . . 7, . 1 . . . . . . .")]
RUNS = [("1' 5 3 5 1' 5 3 5", "1' 6 4 6 1' 6 4 6"), ("2' 7 5 7 2' 7 5 7", "1' 6 4 6 1' . 7 6"), ("3' 1' 5 1' 3' 1' 5 1'", "4' 1' 6 1' 4' 1' 6 1'"), ("5' 2' 7 2' 5' 2' 7 2'", "4' 1' 6 1' 3' 2' 1' 7"),
        ("5 1' 3' 1' 5 1' 3' 1'", "6 1' 4' 1' 6 1' 4' 1'"), ("7 2' 5' 2' 7 2' 5' 2'", "6 1' 4' 1' 6 5 4 6"), ("1' . 1' 5 . 1' 5 3", "4' . 4' 1' . 4' 1' 6"), ("5' . 5' 2' . 5' 2' 7", "4' 3' 2' 1' 7 6 5 7")]
def fast(k): return [(("1 3 5", "4 6 1") if i % 2 == 0 else ("5 7 2", "4 6 1"), " ".join(RUNS[(i + k) % 8]), "fast") for i in range(8)]
def rumba(bpm, form_, drive):
    p = Piece(bpm, len(form_), 67, MAJOR); solo = lambda f, d, v: guitar(f, d * .95, v, .70, .11, .997, .28); dry = lambda f, d, v: guitar(f, min(d, .16), v, .55, .16, .99, .45)
    for b, (ch, mel, who) in enumerate(form_):
        halves = ch if who == "fast" else (ch, ch); last = b % 8 == 7
        if who == "solo": p.line(b, mel, solo, .52, 0, -.12, .32, under=halves[0])
        elif who == "voice": p.line(b, mel, box, .34, 0, -.05, .32, under=halves[0]); p.line(b, mel, solo, .20, 0, -.2, .3)
        elif who == "fast": p.line(b, mel, solo, .50, 0, -.15, .30, 1.4, (1, .7, .88, .72))
        for h, c in enumerate(halves):
            r, th, fi = c.split(); low = -1 if p.pitch(r) > 70 else 0; first = h * 8
            for i, n in enumerate((r, None, fi, th, None, r + "'", None, fi)):                    # the first guitar walks through the chord
                if n: p.put(b, first + i, dry(hz(p.pitch(n, low - 1 if p.pitch(n, low) > 74 else low) - (12 if p.pitch(r, low) > 72 else 0)), p.step * 2.5, .30 * u(.85, 1.1) * (1.1 if i == 0 else .9)), .5, .12)
            for i, n in enumerate((None, th, None, fi, th, None, fi, None)):                      # the second answers in its gaps, higher
                if n and who != "": p.put(b, first + i, dry(hz(p.pitch(n, low + 1 if p.pitch(n, low) < 70 else low)), p.step * 2, (.24 if who == "fast" else .17) * u(.85, 1.1)), -.55, .15)
            o = -2 if p.pitch(r) < 72 else -3
            for s, n, L in ((0, r, 3), (3, fi + ("," if p.pitch(fi) > p.pitch(r) + 6 else ""), 3), (6, th, 2)) if who == "fast" or h == 1 else ((0, r, 5), (6, fi, 2)): p.put(b, first + s, bass(hz(p.pitch(n, o)), p.step * L * .92, .88), 0, .02)
        p.beat(b, "x..x..x...x.x...", {"x": lambda v: stick(.62 * v)}, .35, .22)
        p.beat(b, "S.s.S.s.S.s.S.s." if who != "fast" else "SssSSssSSssSSssS", {"s": lambda v: shaker(.045 * v, .012), "S": lambda v: shaker(.085 * v, .02)}, -.35, .06)
        p.beat(b, "h.t.S.t.h.t.oo.." if not last else "h.t.S.oOh.oOoOoO", {"h": lambda v: conga(205, False, .12 * v), "t": lambda v: conga(320, False, .10 * v), "S": lambda v: conga(390, False, .24 * v), "o": lambda v: conga(262, True, .27 * v), "O": lambda v: conga(196, True, .32 * v)}, .2, .18)
        p.beat(b, ("k...k...k...k..." if who == "fast" or drive else "k.......k......."), {"k": lambda v: kick((.60 if drive else .46) * v)}, 0, .02)
        if who == "fast" or drive: p.beat(b, "...x..x....x..x." if not last else "...x..x.x.xxxxxx", {"x": lambda v: snare((.20 if drive else .12) * v)}, .08, .15)
    return p
def ki_evening():
    """Two thumb pianos in 12/8 that only make a tune together, a bottle, a soft bass; now and then a guitar from the next yard"""
    HI = ["5 . 3 . 5 . 6 . 5 . 3 .", "5 . 3 . 2 . 3 . 5 . 6 .", "1' . 6 . 1' . 2' . 1' . 6 .", "5 . 6 . 5 . 3 . 2 . 3 ."]; LO = [". 1 . 5, . 1 . 3 . 1 . 5,", ". 1 . 5, . 6, . 1 . 5, . 6,", ". 4 . 1 . 4 . 6 . 4 . 1", ". 2 . 5, . 2 . 7, . 5, . 7,"]
    CH = ["1 3 5", "6 1 3", "4 6 1", "5 7 2"]; TU = ["3' . . 2' . . 1' . . 6 . .", "5 . . . . . 6 . . 1' . .", "1' . . 2' . . 1' . . 6 . .", "5 . . . . . . . . . . .", "5 . . 6 . . 1' . . 2' . .", "3' . . . . . 1' . . . . .", "6 . . 1' . . 6 . . 4 . .", "5 . . 2 . . 5 . . . . ."]
    n = 40; p = Piece(66, n, 67, MAJOR, 12, 4)
    for b in range(n):
        k = b % 4; r, th, fi = CH[k].split(); o = -2 if p.pitch(r) < 72 else -3; part = b // 8
        p.line(b, HI[k], thumb, .42, 0, -.4, .35, 1, (1, .8, .9)); p.line(b, LO[k], thumb, .38, 0, .4, .35, 1, (.9, .8, 1))
        if part in (1, 3): p.line(b, TU[b % 8], lambda f, d, v: guitar(f, d, v, .45, .2, .9972, .38), .40, 0, .05, .6, under=CH[k])
        if part == 4: p.line(b, TU[b % 8], thumb, .34, 1, .0, .6)
        p.line(b, f"{r} . . . . {fi} {r} . . . {th} .", bass, .85, o, 0, .03, .9, (1,))
        p.beat(b, "x.x.xx.x.x.x", {"x": lambda v: cow(.055 * v, 1180)}, .6, .3)
        p.beat(b, "D..o.oD..o..", {"D": lambda v: conga(104, True, .34 * v), "o": lambda v: conga(208, True, .14 * v)}, -.15, .3)
        p.beat(b, "s.ss.ss.ss.s", {"s": lambda v: shaker(.035 * v, .016)}, .2, .1)
    return p

# ---------------------------------------------------------------- the corner musicians: the same squeezebox, the city's own tune
def corner(bars, bpm, key, scale, back):
    p = Piece(bpm, len(bars), key, scale)
    for b, (ch, mel) in enumerate(bars):
        p.line(b, mel, box, .50, 0, 0, .05, .97, (1, .85, .92, .86), under=ch); c = ch.split()
        for s, i in back:
            for n in (c[:1] if i == 0 else c): p.put(b, s, box(hz(p.pitch(n, -2 if i == 0 else -1)), p.step * (2.4 if i == 0 else 1.4), .30 if i == 0 else .14), 0, .05)
    y = p.done(.6); return y.mean(0)

# ---------------------------------------------------------------- the city around you
def bed(d): return np.zeros((2, int(SR * (d + 2))))
def add(y, at, s, pan=0.0):
    i = int(at * SR) % (y.shape[1] - 2 * SR); s = s[:y.shape[1] - i]; a = (pan + 1) * np.pi / 4; y[0, i:i + len(s)] += s * np.cos(a); y[1, i:i + len(s)] += s * np.sin(a)
def closed(y, sec=2.0):
    m = int(sec * SR); w = np.sin(np.linspace(0, np.pi / 2, m)); z = y[:, :-m].copy(); z[:, :m] = z[:, :m] * w + y[:, -m:] * np.sqrt(1 - w ** 2); return z
def wander(n, hz_, lo): x = lp(S.rng.standard_normal(n + SR * 4), hz_, 1)[SR * 4:]; return lo + (1 - lo) * np.clip(.5 + x / (np.std(x) * 4), 0, 1)
def air(y, lo, hi, g, speed=.3, floor=.5):
    for c in range(2): n = y.shape[1]; y[c] += unit(bp(S.rng.standard_normal(n), lo, hi)) * wander(n, speed, floor) * g
def whistle(notes, step, v=1.0):
    """A bird: a pure tone sliding along the points"""
    d = step * (len(notes) - 1); x = t(d); f = np.interp(x / step, range(len(notes)), notes); return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * x / d) ** .5 * v
def insects(y, f, rate, duty, g, pan):
    n = y.shape[1]; x = np.arange(n) / SR; q = np.mod(x * rate, 1); y_ = np.sin(2 * np.pi * f * x + .6 * np.sin(2 * np.pi * 47 * x)) * np.clip(np.sin(np.pi * np.clip(q / duty, 0, 1)), 0, 1) ** 2 * wander(n, .15, .1) * g; a = (pan + 1) * np.pi / 4; y[0] += y_ * np.cos(a); y[1] += y_ * np.sin(a)
def frog(f, v): d = .13; x = t(d); return np.sin(2 * np.pi * f * (1 + .10 * x / d) * x) * (.55 + .45 * np.sign(np.sin(2 * np.pi * 62 * x))) * np.sin(np.pi * x / d) * v
def murmur(y, who, g):
    d = y.shape[1] / SR
    for _ in range(who):
        at = u(0, 2); f = S.rng.choice([115, 130, 150, 190, 215, 240]); pan = u(-.9, .9); far = u(.3, 1)
        while at < d - 2.5:
            for _ in range(S.rng.integers(3, 9)):
                s = u(.09, .2); a, b = [[750, 1200], [500, 1850], [350, 2200], [480, 900], [350, 780]][S.rng.integers(0, 5)]; k = f * u(.88, 1.2); add(y, at, voice(s, lambda q, k=k: k * (1 - .1 * q), [(a, 1), (b, .5)], .02, .1) * np.hanning(int(SR * s)) * g * far, pan); at += s * u(.9, 1.15)
            at += u(.6, 4)
def motor(d, f0, f1, v): x = np.linspace(0, 1, int(SR * d)); f = f0 + (f1 - f0) * np.sin(np.pi * x); ph = 2 * np.pi * np.cumsum(f * (1 + .01 * np.sin(2 * np.pi * 7 * x * d))) / SR; return lp(np.tanh(2 * np.sin(ph) + 1.1 * np.sin(2 * ph + 1) + .7 * np.sin(5 * ph)), 1400) * np.sin(np.pi * x) ** 2 * v
def river():
    y = bed(48); air(y, 90, 380, .34, .35, .35); air(y, 400, 1500, .10, .8, .1)
    for _ in range(1500): add(y, u(0, 48), bubble(u(2.2, 9)) * u(.05, .5), u(-.9, .9))
    for at in np.arange(1, 47, 3.1): s = unit(S.moving(1.9, lambda q: 500 + 700 * np.sin(np.pi * q), 1.0)) * np.hanning(int(SR * 1.9)) * u(.05, .13); add(y, at + u(-.7, .7), s, u(-.7, .7))      # small waves against the hulls
    return closed(y)
def iq_day():
    y = bed(52); air(y, 200, 900, .035, .2); murmur(y, 7, .028); insects(y, 5200, 9.0, .6, .010, -.6); insects(y, 6100, 13.0, .5, .008, .7)
    for _ in range(26): f = u(1900, 3600); k = S.rng.integers(0, 4); s = [[f, f * 1.3, f * .9, f * 1.2], [f, f * .8, f, f * .8, f, f * .8], [f * .7, f * 1.25], [f, f, f * 1.5, f * 1.1, f * .7]][k]; [add(y, at + r * .34, whistle(s, .07 if k else .11, u(.01, .035)), pan) for at, pan in [(u(0, 50), u(-.9, .9))] for r in range(S.rng.integers(1, 4))]
    for at in (6.0, 21.5, 39.0): [add(y, at + i * .05, bubble(5.5 - i * .32) * .12, .5) for i in range(12)]; add(y, at + .62, whistle([900, 2100, 1500], .12, .03), .5)      # the bird that sounds like a drop falling into a jar
    for at, pan in ((12, -.6), (31, .6), (44, 0)): add(y, at, motor(5.5, 48, 92, .05), pan)
    return closed(y)
def iq_night():
    y = bed(52); air(y, 150, 700, .02, .2)
    for f, r, q, g, pan in ((4300, 2.1, .35, .020, -.7), (4750, 2.9, .3, .016, .6), (5600, 17, .6, .010, .1), (3900, 1.3, .5, .010, .9)): insects(y, f, r, q, g, pan)
    for _ in range(9):
        f = u(420, 1250); pan = u(-.9, .9); at = u(0, 3); gap = u(.55, 1.7); g = u(.015, .05)
        while at < 50: add(y, at, frog(f * u(.99, 1.01), g), pan); at += gap * u(.92, 1.1) if u(0, 1) > .08 else u(2, 6)
    for at in (9, 27, 43): add(y, at, voice(1.1, lambda q: 330 - 60 * q, [(420, 1), (900, .3)], .01, .3) * np.hanning(int(SR * 1.1)) * .035, u(-.8, .8))
    return closed(y)
def radio(p_, lo=350, hi=2600): y = p_.mean(0) if p_.ndim == 2 else p_; return unit(bp(y, lo, hi))
def ki_day():
    y = bed(52); air(y, 180, 800, .04, .25); murmur(y, 13, .034)
    m = radio(rumba(112, [(c, m, "solo") for c, m in KI_A] + fast(0), False).done()); m = m[:min(len(m), y.shape[1])]; m = m * wander(len(m), .08, .2) * .055; add(y, 3, m * np.minimum(1, np.linspace(0, 6, len(m))) * np.minimum(1, np.linspace(6, 0, len(m))), .55)      # somebody's radio
    for at, pan, f in ((8, -.5, 392), (8.35, -.5, 392), (26, .7, 330), (41, -.8, 440), (41.3, -.8, 440), (41.6, -.8, 440)): add(y, at, lp(S.horn(f, .24, .01, 4) + S.horn(f * 1.26, .24, .01, 4), 2200) * .022, pan)
    for at, pan in ((5, -.4), (24, .5), (38, 0)): add(y, at, motor(6.5, 38, 70, .06), pan)
    for at in (14, 14.4, 14.8, 33, 33.4, 33.8): add(y, at, S.wood(1250, .12, .0004, .02) * .022, -.7)                    # the shoeshine knocks on his box
    return closed(y)
def ki_night():
    y = bed(52); air(y, 120, 600, .025, .2)
    for f, r, q, g, pan in ((4100, 3.3, .4, .017, -.7), (4600, 2.4, .35, .015, .7), (5200, 21, .6, .007, 0)): insects(y, f, r, q, g, pan)
    x = np.arange(y.shape[1]) / SR; y += (np.sin(2 * np.pi * 100 * x) + .5 * np.sin(2 * np.pi * 150 * x + 1) + .3 * np.sin(2 * np.pi * 300 * x)) * .006 * wander(y.shape[1], .5, .7)      # a generator behind the houses
    m = radio(rumba(112, fast(0) + fast(3), False).done(), 120, 900); m = m[:y.shape[1]] * .05; add(y, 0, np.pad(m, (0, max(0, y.shape[1] - len(m)))), .3); murmur(y, 4, .012)      # a dance, some streets away
    return closed(y)
def horn_moto(): return S.mix((0, lp(S.horn(560, .12, .008, 6) + S.horn(700, .12, .008, 6), 4000)), (.17, lp(S.horn(560, .20, .008, 6) + S.horn(700, .20, .008, 6), 4000)), (.05, motor(1.5, 55, 110, .5)))
def horn_bus(): return S.mix((0, S.horn(392, .22, .01, 5) + S.horn(494, .22, .01, 5)), (.28, S.horn(392, .5, .01, 5) + S.horn(494, .5, .01, 5)), (0, motor(1.9, 40, 75, .6)))
def parrots(): return S.mix(*[(i * .17 + u(0, .05), voice(.15, lambda q: 950 + 500 * np.sin(np.pi * q), [(1800, 1), (3200, .8)], .06, .5) * np.hanning(int(SR * .15)) * u(.4, 1)) for i in range(5)])
def ibis(): return S.mix(*[(o, voice(.42, lambda q: 620 - 170 * q, [(900, 1), (1900, .7)], .05, .3) * np.hanning(int(SR * .42)) * g) for o, g in ((0, .7), (.45, 1), (.92, .8))])

ALL = {
    "music_calm_iquitos": lambda: cumbia(98, form((IQ_A, ""), (IQ_A, "guitar"), (IQ_B, "both"), (IQ_A, "flute"), (IQ_C, "guitar"), (IQ_B, "both")), False).done(1.5),
    "music_evening_iquitos": lambda: iq_evening().done(2.2, 3600),
    "music_fight_iquitos": lambda: cumbia(124, form((IQ_A, "guitar"), (IQ_B, "both"), (IQ_C, "both"), (IQ_B, "both")), True).done(.9),
    "music_calm_kinshasa": lambda: rumba(112, form((KI_A, ""), (KI_A, "solo"), (KI_V, "voice"), (KI_A, "solo")) + fast(0) + fast(4), False).done(1.0),
    "music_evening_kinshasa": lambda: ki_evening().done(1.8, 3800),
    "music_fight_kinshasa": lambda: rumba(134, fast(0) + form((KI_V, "solo")) + fast(4) + fast(2), True).done(.8),
    "organetto_iquitos": lambda: corner(IQ_A + IQ_B, 104, 64, MINOR, ((0, 0), (2, 1), (6, 1), (8, 0), (10, 1), (14, 1))),
    "organetto_kinshasa": lambda: corner(KI_A + KI_V, 116, 67, MAJOR, ((0, 0), (3, 1), (6, 1), (8, 0), (11, 1), (14, 1))),
    "amb_sea_iquitos": river, "amb_sea_kinshasa": river, "amb_street_iquitos": iq_day, "amb_night_iquitos": iq_night, "amb_street_kinshasa": ki_day, "amb_night_kinshasa": ki_night,
    "scooter_iquitos": horn_moto, "scooter_kinshasa": horn_bus, "squawk_iquitos": parrots, "squawk_kinshasa": ibis}

def main(names):
    for n in names or ALL:
        S.seed(n); y = ALL[n](); S.BEDS.update({"organetto_iquitos": -17, "organetto_kinshasa": -17}); base = n.rsplit("_", 1)[0]
        if base in S.BEDS: S.BEDS[n] = S.BEDS[base]
        y = S.finish(y, n); path = f"{OUT}/{n}.ogg"; z = np.clip(y, -1, 1).T
        with sf.SoundFile(path, "w", SR, 1 if z.ndim == 1 else 2, format="OGG", subtype="VORBIS", compression_level=.7 if n in S.BEDS else .5) as f:
            for i in range(0, len(z), 32768): f.write(z[i:i + 32768])
        print("%-24s %5.1f s %5d KB  peak %.2f  %.1f LUFS" % (n, len(z) / SR, os.path.getsize(path) // 1024, np.abs(z).max(), S.loudness(y, None if n in S.BEDS else .4)), flush=True)
if __name__ == "__main__": main(sys.argv[1:])
