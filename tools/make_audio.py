"""Synthesizes every sound in the game (original, no samples). Usage: uv run --with numpy tools/make_audio.py"""
import os, wave
import numpy as np

SR = 44100
OUT = os.path.join(os.path.dirname(__file__), "..", "audio")
rng = np.random.default_rng(7)

def t(d): return np.arange(int(SR * d)) / SR
def env(x, a, d): return np.minimum(1, x / max(a, 1e-4)) * np.exp(-x / d)
def tone(f, d, a=0.005, k=0.15, harm=(1, .3, .12)):
    x = t(d); return sum(h * np.sin(2 * np.pi * f * (i + 1) * x) for i, h in enumerate(harm)) * env(x, a, k)
def sweep(f0, f1, d, k):
    x = t(d); f = f0 * (f1 / f0) ** (x / d); return np.sin(2 * np.pi * np.cumsum(f) / SR) * env(x, .003, k)
def noise(d, k, lo=0.0, hi=1.0):
    n = np.fft.rfft(rng.standard_normal(int(SR * d))); f = np.linspace(0, 1, len(n))
    n[(f < lo) | (f > hi)] = 0
    y = np.fft.irfft(n, int(SR * d)); return y / np.abs(y).max() * env(t(d), .002, k)
def bell(f, d, k):
    x = t(d); return sum(a * np.sin(2 * np.pi * f * r * x) * np.exp(-x * (1 + i) / k) for i, (r, a) in enumerate([(1, 1), (2.0, .5), (2.76, .4), (5.4, .2)]))
def mix(*parts):
    n = max(int(o * SR) + len(p) for o, p in parts); y = np.zeros(n)
    for o, p in parts: i = int(o * SR); y[i:i + len(p)] += p
    return y
def save(name, y, vol=.8, sr=SR):
    y = y / max(1e-6, np.abs(y).max()) * vol
    if name not in ("music", "sea", "street", "rain"): fade = min(len(y), 400); y[-fade:] *= np.linspace(1, 0, fade)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(sr); w.writeframes((y * 32767).astype("<i2").tobytes())
def voice(f, d, formants, k=8):
    """A throat: a buzzy wave whose pitch follows f (list), louder around the formants."""
    x = t(d); fr = np.interp(x / d, np.linspace(0, 1, len(f)), f); ph = 2 * np.pi * np.cumsum(fr) / SR; y = np.zeros(len(x))
    for h in range(1, 24): y += np.sin(h * ph) / h * sum(a * np.exp(-((h * fr - np.interp(x / d, np.linspace(0, 1, len(c)), c)) / 260) ** 2) for a, c in formants)
    return y * np.minimum(1, x / .03) * np.minimum(1, (d - x) / .08)

os.makedirs(OUT, exist_ok=True)
save("hit", mix((0, noise(.12, .025, .02, .35)), (0, sweep(190, 80, .12, .04))), .6)
save("hit_big", mix((0, noise(.3, .06, 0, .25)), (0, sweep(150, 45, .3, .1))), .8)
save("shoot", mix((0, noise(.12, .02, .1, .6) * .6), (0, sweep(900, 300, .12, .03))), .4)
save("tower_shot", mix((0, sweep(320, 90, .4, .13)), (0, noise(.3, .06, .05, .3) * .5)), .6)
save("cast_magic", mix((0, sweep(420, 980, .3, .12)), (.03, bell(1180, .4, .12) * .35)), .5)
save("cast_phys", mix((0, noise(.22, .05, .04, .3)), (0, sweep(260, 120, .2, .07))), .6)
save("dash", noise(.28, .09, .03, .25), .5)
save("burst", mix((0, noise(.7, .16, 0, .16)), (0, sweep(130, 32, .6, .2))), .85)
save("ult", mix((0, sweep(90, 340, .5, .4)), (.1, bell(294, 1.0, .5) * .5), (.1, noise(.6, .2, 0, .1))), .8)
save("heal", mix(*[(i * .06, tone(f, .5, .01, .16)) for i, f in enumerate((523, 659, 784))]), .45)
save("gold", mix((0, bell(1568, .3, .08)), (.05, bell(2093, .3, .09))), .3)
save("level", mix(*[(i * .08, bell(f, .8, .3)) for i, f in enumerate((392, 494, 587, 784))]), .55)
save("kill", mix((0, bell(330, 1.2, .5)), (.12, bell(494, 1.2, .5)), (0, noise(.2, .05, 0, .2) * .5)), .7)
save("death", mix((0, bell(220, 1.6, .7)), (.2, bell(165, 1.6, .8))), .7)
save("tower_fall", mix((0, noise(1.8, .5, 0, .09)), (.1, sweep(80, 26, 1.5, .6)), (.35, noise(1.0, .3, .02, .2) * .4)), .95)
save("cafe", mix((0, noise(.35, .16, .25, .8) * .25), (.10, bell(1760, .5, .10) * .7), (.22, bell(2217, .6, .14) * .7), (.24, noise(.06, .01, .2, .7) * .5)), .5)      # steam, then cup on saucer
save("boss", mix((0, sweep(60, 44, 2.0, 1.0)), (0, bell(110, 2.0, 1.0) * .6)), .9)
save("recall", mix(*[(i * .5, tone(f, 1.4, .2, .6)) for i, f in enumerate((262, 330, 392))]), .3)
save("click", tone(740, .06, .001, .015), .3)
save("buy", mix((0, noise(.08, .015, .1, .5) * .6), (.05, bell(1318, .4, .12))), .45)
save("horn", mix((0, tone(147, 1.4, .08, .7, (1, .6, .4, .25))), (0, tone(220, 1.4, .1, .7, (1, .5, .3)))), .6)
save("win", mix(*[(i * .18, bell(f, 2.0, .8)) for i, f in enumerate((392, 494, 587, 784, 988))]), .7)
save("lose", mix(*[(i * .3, bell(f, 2.0, .8)) for i, f in enumerate((330, 294, 247, 196))]), .7)

save("kick", mix((0, sweep(230, 60, .22, .06)), (0, noise(.08, .018, .05, .4) * .6)), .65)
save("splat", mix((0, noise(.25, .05, .01, .12)), (.02, sweep(420, 120, .14, .04) * .5), (.03, noise(.18, .06, .1, .4) * .3)), .5)
def beep(f, d): x = t(d); return np.tanh(3 * (np.sin(2 * np.pi * f * x) + .6 * np.sin(2 * np.pi * f * 1.26 * x))) * np.minimum(1, x / .01) * np.minimum(1, (d - x) / .02)
def engine(d): x = t(d); f = 70 + 60 * np.minimum(1, x / d * 1.6); ph = 2 * np.pi * np.cumsum(f) / SR; return np.tanh(2.2 * np.sin(ph) + 1.2 * np.sin(2 * ph + 1) + .8 * np.sin(5 * ph)) * np.minimum(1, x / .08) * np.minimum(1, (d - x) / .5)
save("scooter", mix((0, beep(466, .13)), (.20, beep(466, .24)), (.10, engine(1.6) * .55)), .5)
save("miao", voice([520, 760, 700, 430], .75, [(1, [700, 1500, 1100, 600]), (.6, [2300, 2700, 2300, 1900])]), .5)
save("squawk", mix(*[(i * .19, voice([900, 1350, 1050], .17, [(1, [1700, 2300, 1800]), (.7, [3100, 3400, 3000])]) + noise(.17, .1, .08, .3) * .15) for i in range(3)]), .4)

# Background music: an original tune in the manner of a tarantella (6/8, A minor), kept gentle because it plays for twenty minutes.
# Mandolin on top, squeezebox chords, plucked bass, tambourine. The last part leans on the chord named after the city: B flat in A minor.
N = {n: 12 * o + i for o in range(9) for i, n in enumerate(f"{x}{o}" for x in ("C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "Bb", "B"))}
hz = lambda n: 440 * 2 ** ((N[n] - N["A4"]) / 12)
EI = 60 / 104 / 3 ; BAR = EI * 6                                       # one eighth note, one bar
def pluck(f, d, bright=.5, decay=.996):
    n = max(2, int(SR / f)); b = rng.uniform(-1, 1, n); b = b * bright + np.roll(b, 1) * (1 - bright); L = int(SR * d); out = np.zeros(L); m = 0
    while m < L: e = min(n, L - m); out[m:m + e] = b[:e]; b = decay * .5 * (b + np.roll(b, 1)); m += n
    return out * np.minimum(1, np.arange(L)[::-1] / 600)
CH = {"Am": "A2 A3 C4 E4", "Dm": "D3 A3 D4 F4", "E7": "E2 G#3 D4 E4", "G": "G2 G3 B3 D4", "C": "C3 G3 C4 E4", "F": "F2 A3 C4 F4", "Bb": "D3 F3 Bb3 D4"}
A = [("Am", "E5 . D5 C5 . B4"), ("Am", "A4 . C5 E5 . ."), ("Dm", "F5 . E5 D5 . F5"), ("Am", "E5 . . C5 . ."), ("E7", "D5 . C5 B4 . D5"), ("E7", "G#4 . B4 E5 . D5"), ("Am", "C5 . B4 A4 . C5"), ("Am", "A4 . . . . ."),
     ("Am", "E5 . D5 C5 . B4"), ("Am", "A4 . C5 E5 . A5"), ("Dm", "F5 . A5 F5 E5 D5"), ("G", "G5 . F5 D5 . B4"), ("C", "E5 . D5 C5 . G4"), ("E7", "B4 C5 D5 B4 . G#4"), ("Am", "A4 . C5 B4 . G#4"), ("Am", "A4 . . . . .")]
B = [("C", "G4 . C5 E5 . C5"), ("C", "G5 . E5 C5 . ."), ("G", "D5 . E5 F5 . D5"), ("G", "B4 . D5 G4 . ."), ("Dm", "F5 E5 D5 A4 . D5"), ("Am", "E5 D5 C5 A4 . C5"), ("E7", "B4 . C5 D5 C5 B4"), ("Am", "A4 . . E4 . .")]
C = [("F", "A4 . . C5 . ."), ("C", "G4 . . E4 . ."), ("Dm", "F4 . A4 D5 . ."), ("Am", "C5 . B4 A4 . ."), ("Bb", "D5 . . F5 . D5"), ("Bb", "Bb4 . . D5 . ."), ("E7", "G#4 . B4 D5 . B4"), ("Am", "A4 . . . . .")]
tune = [(b, 1) for b in A] + [(b, 1) for b in B] + [(b, 1) for b in B[:6] + A[14:]] + [(b, 0) for b in C] + [(b, 0) for b in C[:4] + A[4:8]]
total = int(SR * BAR * len(tune)); music = np.zeros(total + SR * 4)
def put(at, y): o = int(at * SR); music[o:o + len(y)] += y[:len(music) - o]
for i, ((ch, mel), lively) in enumerate(tune):
    s = i * BAR; notes = CH[ch].split(); m = mel.split()
    put(s, pluck(hz(notes[0]), 1.0, .25, .994) * .55); put(s + 3 * EI, pluck(hz(notes[0] if ch in ("Dm", "C", "Bb") else notes[1]), .7, .25, .992) * .34)
    for e in (1, 2, 4, 5) if lively else (2, 5):                                     # squeezebox, off the beat
        x = t(EI * 1.1); y = sum(np.sin(2 * np.pi * hz(n) * r * x) + .4 * np.sin(4 * np.pi * hz(n) * r * x) + .2 * np.sin(6 * np.pi * hz(n) * r * x) for n in notes[1:] for r in (.998, 1.003)); put(s + e * EI, y * np.minimum(1, x / .02) * np.minimum(1, (x[-1] - x) / .05) * .020)
    for e in range(6):
        if lively: put(s + e * EI, noise(.09, .022, .3, .9) * (.10 if e % 3 == 0 else .035)); 
        if e == 0 or (e == 3 and lively): put(s + e * EI, sweep(150, 90, .16, .05) * .16)
        if m[e] == ".": continue
        L = 1
        while e + L < 6 and m[e + L] == ".": L += 1
        f = hz(m[e])
        if L >= 3:                                                                    # long notes shimmer
            n = int(L * EI / .072); [put(s + e * EI + q * .072 + rng.uniform(0, .004), pluck(f, .22, .6) * .15 * (1 - .4 * q / n)) for q in range(n)]
        else: put(s + e * EI, pluck(f, .55, .65) * .26); put(s + e * EI + .012, pluck(f * 1.003, .5, .6) * .16)
music[:SR * 4] += music[total:]
y = music[:total]; y = np.fft.irfft(np.fft.rfft(y)[:len(y) // 4 + 1], len(y) // 2)       # half the rate: half the file
save("music", np.tanh(y / np.abs(y).max() * 1.6), .5, SR // 2)
save("flutter", mix(*[(i * .042 + .004 * (i % 3), noise(.05, .014, .03, .22) * (1 - i / 22)) for i in range(20)]), .45)      # a flock going up
save("bell", mix(*[(i * .21, bell(1180 if i % 2 else 1240, .5, .16)) for i in range(5)]), .4)                                      # the crier's hand bell
save("rattle", mix(*[(i * .055 + .012 * (i % 4), noise(.05, .008, .25, .8) + tone(900 + 170 * (i * 5 % 7), .05, .001, .012) * .5) for i in range(14)]), .45)      # wooden tiles in a basket
save("jackpot", mix(*[p for i, n in enumerate("A4 C#5 E5 A5 E5 A5".split()) for p in ((i * .085, pluck(hz(n), .7, .6)), (i * .085, bell(hz(n) * 2, .5, .12) * .25))]), .5)

save("drum", mix((0, sweep(105, 46, 1.1, .32)), (0, noise(.10, .02, .02, .3) * .5), (.02, tone(62, 1.0, .004, .35) * .5)), .95)      # once is enough
save("shatter", mix((0, noise(.5, .06, .3, 1.0)), *[(rng.uniform(0, .5), bell(rng.uniform(1900, 5200), .5, rng.uniform(.03, .12)) * rng.uniform(.1, .4)) for i in range(34)], (0, sweep(170, 60, .3, .08) * .8)), .6)

save("piano", mix((0, noise(.25, .002, .06, .5)), (0, sweep(120, 42, .6, .16)), *[(rng.uniform(0, .10), bell(f, 1.6, .55) * rng.uniform(.18, .34)) for f in (65, 98, 131, 139, 185, 208, 262, 294, 370, 415, 554, 622)], *[(rng.uniform(.1, .7), bell(rng.uniform(500, 2200), .7, .2) * .12) for i in range(12)]), .9)      # every key at once

# Two quiet beds that never stop: the sea by the quay, and the street. Low rate, and the end is laid over the beginning so that they loop.
def loop(y, over): n = len(y) - over; k = np.linspace(0, 1, over); z = y[:n].copy(); z[:over] = z[:over] * np.sqrt(k) + y[n:] * np.sqrt(1 - k); return z
def slow(d, every, lo, hi): n = int(d / every) + 3; return np.interp(np.arange(int(SR * d)) / SR, np.arange(n) * every, rng.uniform(lo, hi, n))      # something that wanders
def hiss(d, lo, hi): n = np.fft.rfft(rng.standard_normal(int(SR * d))); f = np.linspace(0, SR / 2, len(n)); n *= np.exp(-(np.log(np.maximum(f, 1) / np.sqrt(lo * hi)) / np.log(hi / lo) * 1.6) ** 2); y = np.fft.irfft(n, int(SR * d)); return y / np.abs(y).max()
def half(y): y = np.fft.irfft(np.fft.rfft(y)[:len(y) // 4 + 1], len(y) // 2); return y / np.abs(y).max()
D = 18.0; x = t(D); sea = hiss(D, 90, 420) * (.45 + .55 * np.sin(np.pi * x / 4.5) ** 2) + hiss(D, 900, 3200) * .30 * np.clip(np.sin(np.pi * (x - .9) / 4.5), 0, 1) ** 6 + hiss(D, 300, 900) * .25 * slow(D, .35, 0, 1)      # swell, and the wash at the top of it
for at in (3.1, 3.7, 12.4): c = voice([1250, 1900, 1500, 1150], .34, [(1, [1900, 2600, 2100])]) * .10; i = int(at * SR); sea[i:i + len(c)] += c                      # a gull, some way off
save("sea", half(loop(sea, int(SR * 2))), .5, SR // 2)
D = 20.0; street = hiss(D, 160, 700) * .05
for who in range(14):                                                                                                       # people talking, none of it words
    at = rng.uniform(0, 1.5); f = rng.choice([115, 130, 150, 190, 215, 240]) * rng.uniform(.92, 1.08); far = rng.uniform(.25, 1)
    while at < D - 1.2:
        for syl in range(rng.integers(3, 9)):
            if at > D - .5: break
            d = rng.uniform(.10, .22); a, b = rng.choice([[750, 1200], [500, 1850], [350, 2200], [480, 900], [350, 780]]); c = voice([f * rng.uniform(.9, 1.25), f * rng.uniform(.85, 1.1)], d, [(1, [a, a]), (.5, [b, b])]); i = int(at * SR); street[i:i + len(c)] += c * .10 * far; at += d * rng.uniform(.85, 1.15)
        at += rng.uniform(.5, 3.5)
for q in range(16): c = bell(rng.uniform(2300, 3900), .18, .035) * rng.uniform(.02, .07); i = int(rng.uniform(0, D - .4) * SR); street[i:i + len(c)] += c      # cups and spoons
c = engine(3.2) * np.sin(np.pi * np.linspace(0, 1, int(SR * 3.2))) ** 2 * .05; i = int(11 * SR); street[i:i + len(c)] += c                      # a scooter, two streets away
street = np.fft.irfft(np.fft.rfft(street) * np.exp(-(np.linspace(0, SR / 2, len(street) // 2 + 1) / 3000) ** 2), len(street))
save("street", half(loop(street, int(SR * 2))), .5, SR // 2)
print("wrote", len(os.listdir(OUT)), "files")

# A shower on cobbles and awnings: a broad hush, and drops near enough to tell apart
D = 12.0; wet = hiss(D, 700, 5200) * .55 * slow(D, .5, .75, 1) + hiss(D, 200, 800) * .22 * slow(D, .8, .5, 1)
for i in range(420): at = int(rng.uniform(0, D - .1) * SR); p = noise(.02, .003, .06, .5) * rng.uniform(.05, .35) ** 1.5 * 1.6; wet[at:at + len(p)] += p
save("rain", half(loop(wet, int(SR * 1.5))), .5, SR // 2)

# The corner musicians: two tunes of our own, each a loop. One breath from beginning to end, so the notes are one line with a moving pitch, not separate sounds.
def reed(notes, eighth, amps, wobble=.003, grace=1.12, glide=.012):
    """notes: [(name or '-' for a rest, eighths)]. A bagpipe cannot stop between two equal notes, so a flick of a higher one parts them."""
    f, a, last, at, done = [], [], None, 0.0, 0
    for n, e in notes:
        at += e; L = int(round(at * eighth * SR)) - done; done += L; p = np.full(L, hz(n) if n != "-" else (f[-1][-1] if f else 440.0)); v = np.full(L, 0.0 if n == "-" else 1.0)
        if n == last: p[:int(.045 * SR)] *= grace
        f.append(p); a.append(v); last = n
    f, a = np.concatenate(f), np.concatenate(a); w = int(glide * SR); box = np.ones(w) / w
    f = np.convolve(np.pad(f, w, "edge"), box, "same")[w:-w]; a = np.convolve(np.pad(a, w, "edge"), box, "same")[w:-w]
    x = np.arange(len(f)) / SR; ph = 2 * np.pi * np.cumsum(f * (1 + wobble * np.sin(2 * np.pi * 5.1 * x))) / SR
    return a * sum(k * np.sin((i + 1) * ph + i * i * .7) for i, k in enumerate(amps))
def line(s): return [(q.split(":")[0], float(q.split(":")[1])) for q in s.split()]
# Pastorale for the bagpipes, 12/8, slow: two pipes a third or a sixth apart over a drone on A and E
HI = line("E5:3 C#5:2 D5:1 E5:3 A5:3  F#5:2 E5:1 D5:2 E5:1 C#5:6  D5:2 E5:1 F#5:2 D5:1 E5:3 C#5:3  B4:2 C#5:1 D5:2 B4:1 A4:6  C#5:2 C#5:1 D5:2 E5:1 F#5:3 A5:3  G5:2 F#5:1 E5:2 D5:1 C#5:2 B4:1 A4:3")
LO = line("C#5:3 A4:2 B4:1 C#5:3 E5:3  D5:2 C#5:1 B4:2 C#5:1 A4:6  B4:2 C#5:1 D5:2 B4:1 C#5:3 A4:3  G#4:2 A4:1 B4:2 G#4:1 E4:6  A4:2 A4:1 B4:2 C#5:1 D5:3 F#5:3  E5:2 D5:1 C#5:2 B4:1 A4:2 G#4:1 E4:3")
def around(notes, more):                      # a little of the beginning again, for loop() to lay over the start
    out, left = list(notes), more
    for n, e in notes:
        if left <= 0: break
        out.append((n, min(e, left))); left -= e
    return out
EI = .335; nasal = [.55, .9, 1.0, .8, .75, .5, .42, .30, .24, .16, .12, .08]; hum = [1.0, .7, .6, .45, .35, .25, .16, .10, .07]
y = reed(around(HI, 2), EI, nasal) * .30 + reed(around(LO, 2), EI * 1.0, nasal[:9], .002) * .22; beats = sum(e for n, e in HI) + 2
for n, k in (("A2", .24), ("E3", .15), ("A3", .13)): y = y + (reed([(n, beats)], EI, hum, .0012) * k)[:len(y)] * (1 + .06 * np.sin(2 * np.pi * .9 * np.arange(len(y)) / SR))
save("zampogna", half(loop(np.tanh(y * .9), int(2 * EI * SR))), .5, SR // 2)
# A jig for the squeezebox, 6/8, quick: melody in thirds, bellows that lean on the beat, bass and chord in turn
EI = .158; P1 = "A4:1 C5:1 E5:1 A5:2 G5:1  F5:1 E5:1 D5:1 E5:3  D5:1 E5:1 F5:1 G5:2 E5:1  C5:1 D5:1 B4:1 A4:2 E4:1  "; P2 = "A4:1 C5:1 E5:1 A5:2 B5:1  C6:1 B5:1 A5:1 G5:3  F5:1 A5:1 F5:1 E5:1 C5:1 A4:1  B4:1 C5:1 G#4:1 A4:3  "; P3 = "C5:2 E5:1 G5:2 E5:1  F5:1 G5:1 A5:1 G5:3  E5:2 G5:1 F5:1 E5:1 D5:1  E5:1 D5:1 B4:1 C5:3  D5:1 F5:1 A5:1 F5:2 D5:1  C5:1 E5:1 A5:1 E5:2 C5:1  B4:1 D5:1 F5:1 E5:1 D5:1 B4:1  A4:2 A4:1 A4:3  "
J1 = line(P1 + P2 + P3); under = {"A4": "E4", "B4": "G#4", "C5": "A4", "D5": "B4", "E5": "C5", "F5": "D5", "G5": "E5", "A5": "C5", "B5": "G5", "C6": "E5", "E4": "C4", "G#4": "E4"}; J2 = [(under[n], e) for n, e in J1]
box_ = [1.0, .55, .62, .30, .34, .16, .16, .07, .05]; y = reed(around(J1, 3), EI, box_, .004, 1.0, .006) * .30 + reed(around(J2, 3), EI, box_[:6], .005, 1.0, .006) * .17
x = np.arange(len(y)) / SR; two = np.fmod(x, 3 * EI) / (3 * EI); y = y * (.62 + .38 * np.exp(-two * 2.2)) * np.minimum(1, two * 30 + .35)
bars = "Am Am C Am Am C F E7 C F C G Dm Am E7 Am".split()
for i, ch in enumerate(bars):
    c4 = CH[ch].split()
    for q, (ns, v) in enumerate(((c4[:1], .30), (c4[1:], .11), (c4[1:2], .24), (c4[1:], .11))):
        a0 = (i * 6 + (0, 2, 3, 5)[q]) * EI; d = EI * (1.5 if q % 2 == 0 else .8); s0 = int(a0 * SR)
        for n in ns: p = reed([(n, 1)], d, box_[:7], .003); p = p * np.minimum(1, np.arange(len(p))[::-1] / 900) * np.minimum(1, np.arange(len(p)) / 400) * v; p = p[:max(0, len(y) - s0)]; y[s0:s0 + len(p)] += p
save("organetto", half(loop(np.tanh(y * .8), int(3 * EI * SR))), .5, SR // 2)
