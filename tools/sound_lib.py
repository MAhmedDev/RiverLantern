"""The physics behind the sounds: struck solids, moving air, fire, water, powder, strings and electricity. Also loudness.
Solids are sums of damped vibrations. What tells wood from bronze is how the frequencies are spaced and how fast each one dies:
a mode at f Hz with loss factor eta fades with time constant 1 / (pi * f * eta). Lengths are seconds, frequencies Hz."""
import os, wave, zlib, subprocess
import numpy as np
from scipy.signal import butter, sosfilt, lfilter, stft, istft, fftconvolve
from scipy.ndimage import maximum_filter1d, uniform_filter1d

SR = 44100
rng = np.random.default_rng(1)

def seed(name):      # every file has its own random stream, so changing one sound leaves the others as they were
    global rng
    rng = np.random.default_rng(zlib.crc32(name.encode()))
def u(a, b, n=None): return rng.uniform(a, b, n)
def t(d): return np.arange(int(SR * d)) / SR
def mix(*parts):
    """mix((start, sound), ...) -> one sound"""
    n = max(int(o * SR) + len(p) for o, p in parts); y = np.zeros(n)
    for o, p in parts: i = int(o * SR); y[i:i + len(p)] += p
    return y
def unit(y): return y / max(1e-9, np.abs(y).max())
def fade(d, a=.002, k=.1): x = t(d); return np.minimum(1, x / max(a, 1e-5)) * np.exp(-x / k)
def swell(d, peak=.7, up=1.6, down=1.2): x = np.linspace(0, 1, int(SR * d)); return np.where(x < peak, (x / peak) ** up, np.maximum(0, (1 - x) / (1 - peak)) ** down)
def lp(y, f, o=2): return sosfilt(butter(o, min(f, SR * .49), "low", fs=SR, output="sos"), y)
def hp(y, f, o=2): return sosfilt(butter(o, f, "high", fs=SR, output="sos"), y)
def bp(y, lo, hi, o=2): return sosfilt(butter(o, [lo, min(hi, SR * .49)], "band", fs=SR, output="sos"), y)
def drive(y, k): return np.tanh(unit(y) * k) / np.tanh(k)
def sweep(f0, f1, d, k, bend=1.0): x = np.linspace(0, 1, int(SR * d)) ** bend; f = f0 * (f1 / f0) ** x; return np.sin(2 * np.pi * np.cumsum(f) / SR) * fade(d, .0015, k)

# ---------------------------------------------------------------- struck solids
def ring(f, a, d, eta, T=.0006, jitter=.01, twin=0.0):
    """Modes at f with loudness a. T is how long the striker stays in contact: a soft one stays longer and leaves the high modes out."""
    f = np.asarray(f, float) * (1 + rng.normal(0, jitter, len(f))); a = np.asarray(a, float); ok = f < 19000; f, a = f[ok], a[ok]; x = t(d)
    z = 2 * f * T; hit = np.where(np.abs(z - 1) < .03, .785, np.abs(np.cos(np.pi * z / 2) / (1 - z ** 2 + 1e-9)))
    y = np.zeros(len(x))
    for fi, ai in zip(f, a * hit):
        e = np.exp(-x * np.pi * fi * eta); y += ai * e * np.sin(2 * np.pi * fi * x + u(0, 6.28))
        if twin: y += .7 * ai * e * np.sin(2 * np.pi * fi * (1 + twin) * x + u(0, 6.28))
    y[:12] *= np.linspace(0, 1, 12); return y
def wood(f, d=.25, T=.0011, eta=.024): return ring(f * np.array([1, 1.62, 2.76, 3.7, 5.4, 7.1, 8.9]), [1, .45, .7, .3, .4, .2, .2], d, eta, T, .03)
def hollow(f, d=.35, T=.0016, eta=.014):
    """A hollow trunk: the shell, and the air inside it"""
    n = rng.standard_normal(int(SR * d)) * fade(d, .003, d * .3); return unit(wood(f * 1.9, d, T, .02)) * .7 + unit(bp(n, f * .93, f * 1.07)) * .6 + ring([f, f * 2.02], [1, .35], d, eta, T) * .8
def iron(f, d=.5, T=.0004, eta=.005, n=24): k = np.cumsum(np.r_[0, u(.35, 1.05, n - 1)]); return ring(f * (1 + k), (1 + k) ** -.55, d, eta, T, .01, .002)
def bronze(f, d=1.5, T=.0008, eta=.0009): return ring(f * np.array([.5, 1, 1.19, 1.5, 2, 2.51, 2.66, 3.01, 4.17, 5.43, 6.79, 8.2]), [.7, 1, .75, .35, .9, .3, .3, .45, .35, .25, .16, .1], d, eta, T, .002, .0013)
def glass(f, d=.3, T=.00008, eta=.0016): return ring(f * np.array([1, 2.32, 4.25, 6.63]), [1, .7, .45, .25], d, eta, T, .03)
def stone(f, d=.3, T=.0012, eta=.026, n=16): k = np.cumsum(np.r_[0, u(.25, .9, n - 1)]); return ring(f * (1 + k), (1 + k) ** -.6, d, eta, T, .02)
def thump(f=95, d=.22, k=.06, drop=.45):
    """The weight of a blow. Overtones carry it on small speakers that cannot play the low note itself."""
    drop = max(drop, .55); y = sweep(f, f * drop, d, k * .85, .6); return .25 * np.tanh(2.5 * y) + .32 * sweep(f * 2.03, f * 2 * drop, d, k * .7, .6) + .19 * sweep(f * 3.1, f * 3 * drop, d, k * .45, .6)

# ---------------------------------------------------------------- air
def noise(d, lo, hi, k=None, a=.002): y = bp(rng.standard_normal(int(SR * d) + 400), lo, hi)[400:]; return unit(y) * (fade(d, a, k) if k else 1)
def moving(d, track, width):
    """Noise whose pitch centre follows track(0..1) in Hz; width in octaves"""
    n = int(SR * d); f, tt, Z = stft(rng.standard_normal(n + 2048), SR, nperseg=1024, noverlap=768); c = track(np.clip(tt / d, 0, 1))
    Z *= np.exp(-.5 * (np.log2(np.maximum(f, 20)[:, None] / c[None, :]) / width) ** 2) * np.sqrt(300 / np.maximum(c, 60))[None, :]
    return unit(istft(Z, SR, nperseg=1024, noverlap=768)[1][:n])
def whoosh(d, f=(250, 1300), peak=.55, width=.65, power=2.4, tight=.26):
    """Something swung: pitch and loudness both follow its speed"""
    v = lambda x: np.exp(-((x - peak) / np.where(x < peak, tight, tight * .75)) ** 2); x = np.linspace(0, 1, int(SR * d))
    return moving(d, lambda q: f[0] + (f[1] - f[0]) * v(q), width) * v(x) ** power
def flight(d, f=2400, width=.25, wobble=25, depth=.35, body=.5):
    """Something small and fast going past"""
    x = np.linspace(0, 1, int(SR * d)); y = moving(d, lambda q: f * (1.12 - .24 * q), width) + body * moving(d, lambda q: f * .35 * (1.1 - .2 * q), .8); return unit(y) * (1 - depth + depth * np.sin(2 * np.pi * wobble * x * d + u(0, 6))) * np.minimum(1, x * 18) * np.minimum(1, (1 - x) * 5)
def scatter(n, d, make, front=2.0, fall=.55, a=0.0): return mix(*[(a + d * q ** front, make() * u(.35, 1) * (1 - q) ** fall) for q in np.sort(u(0, 1, n))], (0, np.zeros(10)))
def ticks(d, rate, lo, hi, k=.002, heavy=1.7):
    """Many tiny snaps at random moments, a few much louder than the rest"""
    n = int(SR * d); y = np.zeros(n); rate = rate if callable(rate) else (lambda x, r=rate: np.full_like(x, r)); on = rng.random(n) < rate(np.linspace(0, 1, n)) / SR
    y[on] = np.minimum(rng.pareto(heavy, on.sum()) + .2, 9) * rng.choice([-1, 1], on.sum()); return sum(fftconvolve(y * (rng.integers(0, 3, n) == i), noise(.02, lo * u(.7, 1.3), hi, k * u(.6, 1.6), .0002))[:n] for i in range(3))
def fire(d, roar=1.0, crack=30, pitch=1.0):
    n = int(SR * d); slow = lp(rng.standard_normal(n + SR), 7, 1)[SR:]; slow = 1 + .55 * slow / (np.abs(slow).max() + 1e-9)
    return unit(noise(d, 60 * pitch, 420 * pitch) + .5 * noise(d, 300 * pitch, 1500 * pitch)) * slow * roar + unit(ticks(d, crack, 900, 7000)) * .5 * min(1, crack / 20)
def flare(d=.5, peak=.25, f=(120, 700)): return unit(moving(d, lambda q: f[0] + (f[1] - f[0]) * np.exp(-((q - peak) / .3) ** 2), 1.0)) * swell(d, peak, 1.2, 1.8)
def powder(size=1.0, d=1.0):
    """A shock, burning gas that darkens as it spreads, and the ground answering"""
    w = .0011 * size; x = t(d); shock = (1 - x / w) * np.exp(-1.4 * x / w); c = 5200 / size ** .6
    gas = moving(d, lambda q: 90 / size ** .4 + c * np.exp(-q * d * 16 / size ** .7), 1.5) * fade(d, .0012, .11 * size ** .75); return drive(shock * 1.2 + gas * 1.5 + thump(120 / size ** .45, d, .11 * size ** .7, .3) * 1.1, 2.4)

# ---------------------------------------------------------------- water, strings, rope, paper, sparks
def bubble(mm): f = 3000 / mm; d = min(.25, 5 / (.13 * f + .0072 * f ** 1.5) * 1.6); x = t(d); return np.sin(2 * np.pi * f * (x + u(.5, 5) * x * x)) * np.exp(-x * (.13 * f + .0072 * f ** 1.5) * .8) * mm ** .7 * .12
def bubbles(n, d, mm=(1.2, 6), front=1.0): return scatter(n, d, lambda: bubble(u(*mm)), front, .3)
def splash(size=1.0, d=.5): return mix((0, noise(d, 500 / size, 7000 / size ** .5, .05 * size ** .7, .004) * .8), (0, unit(bubbles(int(30 * size), d * .8, (1.2, 5 * size), 1.6)) * .8), (0, thump(170 / size ** .6, d, .035 * size) * .5))
def string(f, d=.4, damp=.45, g=.985, bright=.5):
    """A plucked string: a delay line that loses its high notes first"""
    n = int(SR * d); N = int(SR / f); x = np.zeros(n); x[:N] = lp(rng.standard_normal(N), 9000 * bright + 300); a = np.zeros(N + 2); a[0] = 1; a[N] = -g * (1 - damp); a[N + 1] = -g * damp; return unit(lfilter([1], a, x))
def creak(d, rate, body, rough=.35):
    """Wood or rope sticking and slipping: small knocks at a changing rate, heard through the body"""
    n = int(SR * d); y = np.zeros(n); x = 0.0
    while x < d: y[min(n - 1, int(x * SR))] = u(.4, 1); q = x / d; x += 1 / max(4, (rate(q) if callable(rate) else rate) * (1 + rng.normal(0, rough)))
    return unit(fftconvolve(y, body)[:n])
def paper(d, flap=22, k=None): x = t(d); w = np.abs(np.sin(np.pi * flap * (x + .012 * np.sin(2 * np.pi * 3.1 * x + u(0, 6))) + u(0, 3))) ** 1.6; return unit(noise(d, 1400, 9500) * w + .7 * unit(ticks(d, 260, 2000, 11000, .001)) * w) * (fade(d, .003, k) if k else 1)
def sparks(d, rate=900, hum=110): x = t(d); return unit(ticks(d, rate, 1500, 12000, .0008, 1.3)) * (.35 + .65 * (np.sin(2 * np.pi * hum * x + 2 * np.sin(2 * np.pi * 7 * x)) > .2)) + .35 * lp(hp(np.sign(np.sin(2 * np.pi * hum * x + np.cumsum(rng.standard_normal(len(x))) * .02)), 300), 5000)
def chain(n, d, f=1900): return scatter(n, d, lambda: iron(f * u(.8, 1.5), .12, .0002, .006, 8), 1.0, .2)
def voice(d, f, formants, rough=.03, breath=.15):
    """A throat: pulses at f(0..1) through a few resonances. For beasts only."""
    q = np.linspace(0, 1, int(SR * d)); j = lp(rng.standard_normal(len(q) + 4000), 30)[4000:]; f0 = (f(q) if callable(f) else np.full_like(q, f)) * (1 + rough * j / (np.abs(j).max() + 1e-9) * 3); ph = np.cumsum(f0) / SR
    src = np.maximum(0, np.sin(2 * np.pi * ph)) ** 3 + .4 * (np.mod(ph, 1) < .08) + breath * rng.standard_normal(len(q)) * (np.sin(2 * np.pi * ph) > 0); src -= src.mean()
    return unit(sum(a * unit(bp(src, c * .86, c * 1.16, 1)) for c, a in formants))
def horn(f, d, a=.2, bright=5.0):
    x = t(d); e = np.minimum(1, x / a) ** 1.3 * np.minimum(1, (d - x) / (d * .45)) ** 1.2; vib = 1 + .003 * np.sin(2 * np.pi * 4.6 * x) * np.minimum(1, x); ph = 2 * np.pi * np.cumsum(f * vib * (1 - .012 * np.exp(-x / .06))) / SR
    return sum(np.sin(h * ph + h) * h ** -.6 * np.exp(-(h - 1) / (bright * e + .4)) for h in range(1, 15)) * e
def room(y, sec=.6, wet=.18, dark=3500, pre=.012):
    """Open air between stone walls: soft, dark, short"""
    n = int(SR * sec * 1.4); tail = lp(rng.standard_normal(n), dark) * np.exp(-np.arange(n) / SR / (sec / 5)); tail /= np.sqrt((tail ** 2).sum()); out = np.zeros(len(y) + n + int(pre * SR)); out[:len(y)] = y; w = fftconvolve(y, tail); i = int(pre * SR); out[i:i + len(w)] += w * wet * 1.6; return out

# ---------------------------------------------------------------- loudness and files
def _shelf():      # the two filters of ITU-R BS.1770, worked out for our sample rate
    A = 10 ** (4 / 40); w = 2 * np.pi * 1500 / SR; al = np.sin(w) / np.sqrt(2); c = np.cos(w); r = 2 * np.sqrt(A) * al
    b = [A * ((A + 1) + (A - 1) * c + r), -2 * A * ((A - 1) + (A + 1) * c), A * ((A + 1) + (A - 1) * c - r)]; a = [(A + 1) - (A - 1) * c + r, 2 * ((A - 1) - (A + 1) * c), (A + 1) - (A - 1) * c - r]
    w = 2 * np.pi * 38 / SR; al = np.sin(w); c = np.cos(w); return [(np.array(b) / a[0], np.array(a) / a[0]), (np.array([(1 + c) / 2, -(1 + c), (1 + c) / 2]) / (1 + al), np.array([1 + al, -2 * c, 1 - al]) / (1 + al))]
_K = _shelf()
def loudness(y, window=.4):
    """Loudest moment in LUFS (window .4 s), or the average of the whole sound (window None, silences left out)"""
    y = np.atleast_2d(y.T if y.ndim == 2 and y.shape[0] > y.shape[1] else y); p = 0
    for ch in y:
        for b, a in _K: ch = lfilter(b, a, ch)
        p = p + ch ** 2
    n = int(SR * (window or .4)); p = np.r_[p, np.zeros(max(0, n - len(p)))]; c = np.cumsum(np.r_[0, p]); m = (c[n:] - c[:-n]) / n
    if window: return -.691 + 10 * np.log10(m.max() + 1e-12)
    m = m[::n // 4]; m = m[m > 1e-7]; m = m[m > m.mean() * .1] if len(m) else np.array([1e-12]); return -.691 + 10 * np.log10(m.mean())

LEVELS = [      # name begins with (or contains, with *): loudness of the file. Longest match counts. Generated clips are set to the same numbers.
    ("step_", -35), ("mat_", -29), ("minion_", -32), ("minion_cannon", -26), ("minion_die", -31), ("wave", -30), ("atk_", -25), ("hit_", -22), ("hit_crit", -20), ("last_hit", -22),
    ("cast_", -23), ("burst", -19), ("*_q", -22), ("*_w", -22), ("*_e", -22), ("*_p", -19), ("*_r", -18), ("*_q_fly", -26), ("*_w_fly", -25), ("*_e_fly", -26), ("*_r_fly", -18), ("*_q_hit", -19), ("*_w_hit", -18), ("*_e_hit", -18), ("*_r_hit", -13),
    ("quill_r_fly", -13), ("tamsin_r_fly", -14), ("tamsin_q_fly", -19), ("ondra_r_hit", -16), ("quill_r_hit", -17), ("tamsin_r_hit", -19), ("brannoc_r_fly", -19), ("blink", -21), ("mend", -22), ("heal", -25), ("shield_break", -23), ("stun", -21), ("root", -22),
    ("tower_shot", -20), ("tower_hit", -19), ("tower_fall", -13), ("core_hurt", -19), ("core_fall", -12), ("lantern_lit", -20), ("lantern_out", -25), ("recall", -26), ("recall_done", -21), ("respawn", -21), ("level", -17), ("kill", -16), ("kill_ally", -20), ("kill_enemy", -20), ("death", -15),
    ("danger_", -18), ("danger_near", -20), ("danger_low", -17), ("ping", -21), ("*_atk", -21), ("*_die", -20), ("*_spawn", -15), ("mire_atk", -17), ("king_atk", -16), ("mire_die", -15), ("king_die", -15),
    ("click", -30), ("shop_", -27), ("buy", -24), ("sell", -25), ("learn", -23), ("denied", -28), ("ready", -23), ("hero_pick", -20), ("match_start", -16), ("amb_", -33)]
BEDS = {"amb_dusk": -31, "amb_river": -29, "amb_ridge": -31, "amb_marsh": -30, "music_calm": -21, "music_menu": -20, "music_tension": -20, "music_fight": -17, "music_boss": -16, "music_victory": -16, "music_defeat": -19,
        "stem_calm": -21, "stem_lead": -23, "stem_tension": -23, "stem_fight": -18, "stem_boss": -18}
def level(name):
    """(target LUFS, whether it is the average rather than the loudest moment)"""
    if name in BEDS: return BEDS[name], True
    best, out = 0, -21
    for k, v in LEVELS:
        if (name.endswith(k[1:]) if k[0] == "*" else name.startswith(k)) and len(k) > best: best, out = len(k), v
    return out, False
def finish(y, name, take=""):
    """Trim, set the loudness, keep peaks under -1 dB"""
    deep = 30 if name.endswith("_r_hit") or name.split("_")[0] in ("tower", "core", "mire", "king", "death", "stem", "music") else 46      # only the biggest moments may use the lowest notes
    y = hp(y, deep) if y.ndim == 1 else np.stack([hp(c, deep) for c in y]); mono = np.abs(y if y.ndim == 1 else y.max(0)); on = np.nonzero(mono > mono.max() * .004)[0]; goal, avg = level(name)
    y = y[..., max(0, on[0] - 20):on[-1] + 200] if not avg else y
    if not avg: n = min(y.shape[-1] // 3, int(.03 * SR)); y = y * np.r_[np.ones(y.shape[-1] - n), np.linspace(1, 0, n) ** 1.5]
    top = 10 ** ((-1.2 if y.shape[-1] < SR else -2.2) / 20)      # Ogg overshoots a little
    for _ in range(4):      # a limiter lowers the loudness a little, so measure again
        y = y * 10 ** ((goal - loudness(y, None if avg else .4)) / 20); over = np.abs(y).max() / top
        if over <= 1: break
        env = np.maximum(1, np.abs(y if y.ndim == 1 else np.abs(y).max(0)) / top); from_ = int(.0015 * SR)
        y = y / uniform_filter1d(maximum_filter1d(env, from_ * 2 + 1), from_); y = np.clip(y, -top, top)
    return y
def write(path, y, ogg=None):
    """16-bit WAV for short sounds; Ogg Vorbis for anything over a second"""
    if ogg is None: ogg = y.shape[-1] > SR
    for e in (".wav", ".ogg"):
        if os.path.exists(path + e): os.remove(path + e)
    pcm = np.clip(np.round((y if y.ndim == 1 else y.T.reshape(-1)) * 32767), -32768, 32767).astype("<i2").tobytes(); ch = 1 if y.ndim == 1 else y.shape[0]
    if ogg: subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "s16le", "-ar", str(SR), "-ac", str(ch), "-i", "-", "-c:a", "libvorbis", "-q:a", "5" if y.shape[-1] < SR * 8 else "3", "-map_metadata", "-1", "-fflags", "+bitexact", "-flags", "+bitexact", path + ".ogg"], input=pcm, check=True); return path + ".ogg"
    with wave.open(path + ".wav", "wb") as w: w.setnchannels(ch); w.setsampwidth(2); w.setframerate(SR); w.writeframes(pcm)
    return path + ".wav"
def read(path):
    """Any audio file as floats: (samples,) or (2, samples)"""
    if path.endswith(".wav"):
        try:
            with wave.open(path) as w:
                if (w.getsampwidth(), w.getframerate()) == (2, SR) and w.getnchannels() < 3: y = np.frombuffer(w.readframes(w.getnframes()), "<i2") / 32768.0; return y if w.getnchannels() == 1 else y.reshape(-1, 2).T
        except wave.Error: pass      # 24-bit or float files go through ffmpeg
    ch = int(subprocess.run(["ffprobe", "-v", "error", "-select_streams", "a:0", "-show_entries", "stream=channels", "-of", "csv=p=0", path], capture_output=True, text=True, check=True).stdout.strip().split(",")[0]); ch = min(ch, 2)
    raw = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", path, "-f", "f32le", "-ac", str(ch), "-ar", str(SR), "-"], capture_output=True, check=True).stdout; y = np.frombuffer(raw, "<f4").astype(float); return y if ch == 1 else y.reshape(-1, 2).T
