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

# ---------------------------------------------------------------- Ngubu: a belly, a wooden pole, three tyres and a great deal of water
def belly(f=70, d=.4): return mix((0, thump(f, d, .10) * 1.2), (0, sweep(f * 2.1, f * 1.2, d * .7, .07) * .4), (0, noise(.06, 120, 900, .02) * .4))
def wood(f=310, d=.16): return mix((0, iron(f, d, .0009, .03, 7) * .7), (0, noise(.02, 900, 4200, .005) * .5))
def rubber(f=120, d=.34): x = t(d); return np.sin(2 * np.pi * np.cumsum(f * (1 + .9 * np.exp(-x / .035) + .10 * np.sin(2 * np.pi * 13 * x))) / SR) * np.exp(-x / .10) * np.minimum(1, x / .002)
def voice(d, f0, f1, mouth):
    """A very large throat: a rough low tone through a mouth that opens and shuts (0 to 1 along the way)"""
    x = t(d); f = np.interp(x / d, np.linspace(0, 1, len(f0)), f0) if f1 is None else np.linspace(f0, f1, len(x)); p = np.cumsum(f * (1 + .035 * np.sin(2 * np.pi * 27 * x) + .01 * lp(S.rng.standard_normal(len(x)), 40) * 20)) / SR; y = 2 * (p % 1) - 1 + .4 * np.sin(np.pi * p * 2 * .5); m = np.interp(x / d, np.linspace(0, 1, len(mouth)), mouth)
    return unit(bp(y, 130, 420) * (.5 + .5 * m) + bp(y, 500, 1100) * m * .8 + bp(y, 1500, 2600) * m * .18) * np.minimum(1, x / .05) * np.minimum(1, (d - x) / .04)
def bubble(f=320, d=.09): x = t(d); return np.sin(2 * np.pi * np.cumsum(f * (1 + 1.1 * (x / d) ** 2)) / SR) * np.sin(np.pi * x / d) ** .7
def splash(d=.7, k=.18): return mix((0, noise(d, 500, 7500, k) * .8), (0, noise(d, 120, 900, k * .8) * .7), *[(u(.05, d * .6), bubble(u(380, 900), u(.03, .07)) * u(.10, .28)) for _ in range(9)])
def poke(k): return lambda: mix((0, noise(.12, 500, 2600, .035) * .45), (.02, sweep(420 * k, 210 * k, .10, .04) * .25), (.05, wood(330 * k) * .5))
def bonk(k): return lambda: mix((0, wood(260 * k, .2) * .9), (.002, thump(105 * k, .2, .05)), (.01, rubber(150 * k, .16) * .3))
def yawn(): return mix((0, voice(.40, 92, 148, [.1, .7, 1, 1]) * .8), (.385, thump(84, .22, .05) * 1.3), (.385, wood(190, .14) * .8), (.39, noise(.05, 300, 2600, .012) * .6))
def swallow(): return mix((0, voice(.16, 120, 90, [.6, 1, .2]) * .4), (.10, sweep(300, 88, .16, .09) * .9), (.12, bubble(210, .13) * .5), (.24, thump(66, .26, .07)), (.27, bubble(150, .10) * .35))
def spit(): return mix((0, noise(.07, 700, 4200, .018) * .7), (0, sweep(130, 420, .11, .06) * .8), (.03, bubble(520, .08) * .5), (.05, splash(.32, .07) * .35))
def charge(): return mix((0, voice(.24, 105, 80, [.8, .5, .2]) * .5), (0, noise(.36, 200, 1500, .16) * .4), (.05, belly(62, .3) * .5))
def bounce(): return mix((0, belly(78, .34)), (.004, rubber(118, .36) * .9), (.11, rubber(150, .22) * .35))
def flood(): d = 1.05; x = t(d); w = (x / d) ** 1.6; return mix((0, noise(d, 90, 700)[:len(x)] * w * .8), (0, noise(d, 500, 5200)[:len(x)] * w ** 2 * .6), (.02, voice(.6, 74, 110, [.3, .9, 1, .6]) * .55), (.45, thump(48, .5, .16) * 1.1))
def crash(): return mix((0, thump(50, .6, .15) * 1.4), (0, splash(1.0, .26)), (.05, noise(.8, 60, 380, .22) * .6))

# ---------------------------------------------------------------- Pelejo: cardboard, string, leaves, three claws, and all the time in the world
def card(f=170, d=.16): return mix((0, noise(d, 260, 2100, d * .28) * .9), (0, thump(f, d, .035) * .8), (.006, noise(.03, 1800, 5200, .008) * .35))
def leaves(d=.5, k=.2, n=16): return mix((0, noise(d, 2600, 9000, k) * .16), *[(u(0, d * .8), noise(u(.02, .06), u(1800, 3200), u(5200, 9500), .014) * u(.25, .7)) for _ in range(n)])
def twine(d=.22, f=240): x = t(d); return np.sin(2 * np.pi * np.cumsum(f * (1 + .5 * x / d + .05 * np.sin(2 * np.pi * 31 * x))) / SR) * np.sin(np.pi * x / d) ** 1.4 * (.6 + .4 * np.sign(np.sin(2 * np.pi * 44 * x)))
def tick(f=1500): return mix((0, iron(f, .05, .0006, .008, 5) * .8), (0, noise(.006, 2500, 8000, .002) * .5))
def lob(k): return lambda: mix((0, noise(.18, 350, 1900, .07) * .45), (.0, twine(.12, 210 * k) * .16), (.03, sweep(260 * k, 380 * k, .10, .05) * .12))
def parcel(k): return lambda: mix((0, card(165 * k, .17)), (.004, thump(92 * k, .18, .05) * .8), (.035, tick(1250 * k) * .22))
def reach(): d = .46; x = t(d); return mix((0, noise(d, 300, 2400)[:len(x)] * np.sin(np.pi * x / d) ** 2 * .5), (0, twine(d, 130) * .38), (.05, sweep(110, 250, .34, .2) * .35))
def signed(): return mix((0, card(210, .10) * .7), (0, noise(.05, 900, 5200, .012) * .8), (.03, twine(.20, 330)[::-1] * .35), (.05, sweep(420, 130, .22, .1) * .5), (.24, noise(.10, 2600, 7000, .04) * .4))
def moss(): return mix((0, leaves(.55, .22, 20)), (.04, voice(.42, 96, 78, [.2, .5, .15]) * .30), (.10, thump(70, .22, .06) * .5))
def fragile(): return mix((0, card(150, .14) * .9), *[(.30 + q, tick(f) * g) for q, f, g in ((0, 1300, .5), (.20, 1300, .55), (.37, 1360, .6), (.51, 1420, .7), (.62, 1500, .8), (.71, 1580, .9), (.78, 1680, 1.0))])
def opened(): return mix((0, card(120, .26) * 1.3), (0, thump(74, .3, .08)), (.01, sweep(620, 190, .13, .05) * .5), *[(u(.03, .30), noise(u(.02, .05), 900, 5200, .014) * u(.2, .5)) for _ in range(9)])
def climb(): return mix((.0, twine(.5, 95) * .30), (.10, voice(.40, 84, 118, [.1, .6, .3]) * .34), (.42, leaves(.62, .25, 26) * 1.2), (.50, sweep(150, 520, .30, .16) * .32))
def landed(): return mix((0, thump(46, .55, .15) * 1.5), (0, belly(60, .4) * .8), (.01, card(100, .3) * .7), (.05, leaves(.8, .3, 30)), (.10, tick(1100) * .3))

# ---------------------------------------------------------------- Señor Bufeo: silk, three steps on a wet floor, a click that is not from the shoes
def silk(d=.16, k=1.0): x = t(d); return noise(d, 1400 * k, 5200 * k)[:len(x)] * np.sin(np.pi * x / d) ** 2 * .5
def click(n=5, f=2600, gap=.030): return mix((0, np.zeros(8)), *[(i * gap * (1 - .06 * i), noise(.010, f * .8, f * 2.6, .0025) * (.9 - .1 * i)) for i in range(n)])
def pluck(f, d=.5): x = t(d); return (np.sin(2 * np.pi * f * x) + .45 * np.sin(4 * np.pi * f * x) * np.exp(-x / .10) + .2 * np.sin(6 * np.pi * f * x) * np.exp(-x / .05)) * np.exp(-x / (.38 * d)) * np.minimum(1, x / .003) * .5
def petal(k): return lambda: mix((0, silk(.15, k) * .9), (.03, sweep(900 * k, 1500 * k, .09, .04) * .16))
def drip(k): return lambda: mix((0, splash(.22, .05) * .55), (0, thump(120 * k, .12, .03) * .7), (.012, bubble(560 * k, .07) * .55))
def rose(): return mix((0, silk(.24, .9)), (.02, pluck(587, .34) * .5), (.09, pluck(880, .40) * .42))
def thorn(): return mix((0, noise(.05, 1500, 6500, .010) * .7), (0, thump(140, .12, .03) * .7), (.02, bubble(700, .06) * .4))
def hat(): return mix((0, silk(.20, .8) * .8), (.10, bubble(260, .12) * .7), (.20, bubble(340, .10) * .6), (.28, bubble(470, .08) * .6), (.05, click(4) * .22))
def fountain(): return mix((0, sweep(180, 760, .20, .12) * .5), (0, splash(.8, .20)), (.0, thump(80, .24, .06)), (.03, noise(.45, 1800, 8000, .16) * .35))
def invite(): return mix((0, pluck(440, .5) * .7), (.13, pluck(554, .5) * .7), (.26, pluck(659, .7) * .75), (.02, silk(.3, .7) * .5))
def charmed(): return mix((0, pluck(880, .5) * .6), (.07, pluck(1108, .5) * .5), (.14, pluck(1318, .6) * .5), (.02, click(6, 2900, .034) * .3))
def five(): d = .62; x = t(d); w = (x / d) ** 1.5; return mix((0, noise(d, 90, 700)[:len(x)] * w * .8), (0, noise(d, 500, 5200)[:len(x)] * w ** 2 * .55), (0, click(9, 2400, .040) * .35), (.05, pluck(220, .5) * .4))
def collected(): return mix((0, thump(48, .6, .15) * 1.4), (0, splash(1.1, .28)), (.05, noise(.8, 60, 380, .22) * .6), (.45, bubble(180, .16) * .6), (.62, bubble(240, .12) * .45), (.86, click(6, 2700, .036) * .28))

# ---------------------------------------------------------------- Monsieur Kapi: newsprint, rubber soles, hooves after all
def paper(d=.18, k=1.0, n=7, seed=3): g = np.random.default_rng(seed); return mix((0, noise(d, 1800 * k, 7500 * k, d * .5) * .35), *[(float(g.uniform(0, d * .8)), noise(.016, 2200 * k, 9000, .004) * float(g.uniform(.4, .9))) for _ in range(n)])
def swat(k): return lambda: mix((0, sweep(300 * k, 900 * k, .10, .05) * .12), (0, noise(.12, 500 * k, 2600 * k, .05) * .5), (.02, paper(.08, k, 3) * .4))
def smack(k): return lambda: mix((0, noise(.05, 700 * k, 5200, .009)), (0, thump(170 * k, .09, .02) * .7), (.01, paper(.10, k, 4, 5) * .5))
def hooves(): return mix((0, noise(.14, 250, 1500, .06) * .5), (.05, thump(210, .05, .012) * .5), (.11, thump(180, .05, .012) * .6), (.20, sweep(200, 700, .09, .05) * .3))
def kicked(): return mix((0, thump(62, .34, .08) * 1.4), (0, thump(240, .06, .012) * .9), (0, noise(.09, 500, 3600, .016) * .8), (.05, paper(.14, .8, 5, 9) * .3))
def lick(): return mix((0, sweep(240, 980, .20, .12) * .45), (0, noise(.22, 700, 3200, .10) * .4), (.03, bubble(380, .10) * .5), (.12, bubble(620, .08) * .4))
def stuck(): return mix((0, splash(.14, .03) * .7), (0, thump(130, .12, .03) * .8), (.03, bubble(300, .10) * .7), (.12, sweep(900, 260, .22, .12) * .35))
def unfold(): return mix((0, paper(.34, .9, 16, 7)), (.10, noise(.05, 900, 5200, .012) * .7), (.24, noise(.05, 1100, 6000, .010) * .8))
def rumour(): return mix((0, paper(.12, 1.1, 4, 2) * .7))
def coat_off(): d = .40; x = t(d); return mix((0, noise(d, 220, 2400)[:len(x)] * np.sin(np.pi * x / d) ** 2 * .9), (.02, click(4, 1500, .05) * .6), (.10, sweep(260, 90, .3, .16) * .3))
def dizzy(): d = .9; x = t(d); w = np.sin(2 * np.pi * (330 + 60 * np.sin(2 * np.pi * 5.5 * x)) * x) * np.exp(-x / .34) * .32; return mix((0, thump(70, .4, .10) * 1.2), (0, noise(.3, 300, 2600, .08) * .7), (.02, w), (.09, w * .6), (.10, pluck(392, .6) * .35), (.22, pluck(370, .6) * .3))

ALL = {f"atk_kapi_{i + 1}": swat(k) for i, k in enumerate((1.0, .92, 1.09))} | {f"hit_kapi_{i + 1}": smack(k) for i, k in enumerate((1.0, .90, 1.10))} | {
    "kapi_q": hooves, "kapi_q_hit": kicked, "kapi_w": lick, "kapi_w_hit": stuck, "kapi_e": unfold, "kapi_e_hit": rumour, "kapi_r": coat_off, "kapi_r_hit": dizzy} | {f"atk_bufeo_{i + 1}": petal(k) for i, k in enumerate((1.0, .93, 1.08))} | {f"hit_bufeo_{i + 1}": drip(k) for i, k in enumerate((1.0, .90, 1.11))} | {
    "bufeo_q": rose, "bufeo_q_hit": thorn, "bufeo_w": hat, "bufeo_w_hit": fountain, "bufeo_e": invite, "bufeo_e_hit": charmed, "bufeo_r": five, "bufeo_r_hit": collected} | {f"atk_pelejo_{i + 1}": lob(k) for i, k in enumerate((1.0, .93, 1.08))} | {f"hit_pelejo_{i + 1}": parcel(k) for i, k in enumerate((1.0, .91, 1.10))} | {
    "pelejo_q": reach, "pelejo_q_hit": signed, "pelejo_w": moss, "pelejo_e": fragile, "pelejo_e_hit": opened, "pelejo_r": climb, "pelejo_r_hit": landed} | {f"atk_ngubu_{i + 1}": poke(k) for i, k in enumerate((1.0, .93, 1.08))} | {f"hit_ngubu_{i + 1}": bonk(k) for i, k in enumerate((1.0, .92, 1.09))} | {
    "ngubu_q": yawn, "ngubu_w": swallow, "ngubu_w_hit": spit, "ngubu_e": charge, "ngubu_e_hit": bounce, "ngubu_r": flood, "ngubu_r_hit": crash} | {f"atk_signal_{i + 1}": shot(k) for i, k in enumerate((1.0, .94, 1.07))} | {f"hit_signal_{i + 1}": struck(k) for i, k in enumerate((1.0, .92, 1.08))} | {
    "signal_q": whistle, "signal_w": crossing, "signal_e_hit": pulled_over, "signal_r": all_red, "signal_r_hit": stop}

if __name__ == "__main__":
    for n in sys.argv[1:] or ALL:
        S.seed(n); y = S.finish(S.room(ALL[n](), .5, .12), n)
        if len(y) > SR: sf.write(f"{OUT}/{n}.ogg", np.clip(y, -1, 1), SR, format="OGG", subtype="VORBIS")
        else: S.write(f"{OUT}/{n}", y, ogg=False)
        print("%-14s %.2f s  peak %.2f  %.1f LUFS" % (n, len(y) / SR, np.abs(y).max(), S.loudness(y)), flush=True)
