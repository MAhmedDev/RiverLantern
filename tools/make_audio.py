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
def save(name, y, vol=.8):
    y = y / max(1e-6, np.abs(y).max()) * vol
    fade = min(len(y), 400); y[-fade:] *= np.linspace(1, 0, fade)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((y * 32767).astype("<i2").tobytes())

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
save("lantern", mix((0, noise(.2, .05, .1, .5) * .4), (.06, bell(880, .9, .35))), .5)
save("boss", mix((0, sweep(60, 44, 2.0, 1.0)), (0, bell(110, 2.0, 1.0) * .6)), .9)
save("recall", mix(*[(i * .5, tone(f, 1.4, .2, .6)) for i, f in enumerate((262, 330, 392))]), .3)
save("click", tone(740, .06, .001, .015), .3)
save("buy", mix((0, noise(.08, .015, .1, .5) * .6), (.05, bell(1318, .4, .12))), .45)
save("horn", mix((0, tone(147, 1.4, .08, .7, (1, .6, .4, .25))), (0, tone(220, 1.4, .1, .7, (1, .5, .3)))), .6)
save("win", mix(*[(i * .18, bell(f, 2.0, .8)) for i, f in enumerate((392, 494, 587, 784, 988))]), .7)
save("lose", mix(*[(i * .3, bell(f, 2.0, .8)) for i, f in enumerate((330, 294, 247, 196))]), .7)

# Background music: a slow original progression in D dorian with a wandering bell line. Loops cleanly.
beat, chords = 60 / 66, [(146.8, 220, 261.6, 329.6), (130.8, 196, 246.9, 329.6), (174.6, 220, 261.6, 392), (98, 196, 246.9, 293.7),
                         (146.8, 220, 293.7, 349.2), (110, 196, 261.6, 329.6), (174.6, 261.6, 329.6, 440), (130.8, 196, 293.7, 329.6)]
bar = beat * 4; total = int(SR * bar * len(chords)); music = np.zeros(total + SR * 6)
scale = [587.3, 659.3, 698.5, 784, 880, 987.8, 1046.5]
note = 3
for i, ch in enumerate(chords):
    x = t(bar + 2.0); sw = np.minimum(1, x / 1.6) * np.minimum(1, (bar + 2.0 - x) / 2.0); s = int(i * bar * SR)
    for j, f in enumerate(ch):
        for det in (.998, 1.002):
            music[s:s + len(x)] += (np.sin(2 * np.pi * f * det * x) + .25 * np.sin(4 * np.pi * f * det * x)) * sw * (.09 if j else .15)
    for b in (0, 1.5, 2, 3):
        if rng.random() < .75:
            note = int(np.clip(note + rng.integers(-2, 3), 0, 6)); y = bell(scale[note] * (.5 if rng.random() < .4 else 1), 2.5, .9) * .07
            o = s + int(b * beat * SR); music[o:o + len(y)] += y
music[:SR * 6] += music[total:total + SR * 6]
save("music", music[:total], .5)
print("wrote", len(os.listdir(OUT)), "files")
