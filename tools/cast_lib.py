"""Parts of the figures drawn in tools/make_cast.py: eyes, hands, limbs. Units as in icon_lib: a hundredth of the picture's width, y down."""
from icon_lib import *
import icon_lib as L
def pts(*q): return np.array(q, float)
def smooth(*q, closed=True):
    """A round outline through the given points."""
    p = np.array(q, float); n = len(p); out = []
    for i in range(n if closed else n - 1):
        a, b, c, d = (p[(i + k) % n] if closed else p[min(max(i + k, 0), n - 1)] for k in (-1, 0, 1, 2)); t = np.linspace(0, 1, 13)[:-1, None]
        out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - 3 * c + d - a) * t ** 3))
    return np.vstack(out + ([] if closed else [p[-1:]]))
def limb(*q, w=(6, 6, 6)): return tape(smooth(*q, closed=False), *w)
def eye(s, x, y, r, look=(0, 0), lid=.0, tilt=0, iris="4a2a18", white="ffffff", low=.0, tall=1.12, ink=1.0):
    """lid: how far the upper lid is down, low: how far the lower one is up, tilt: the lid's slant in degrees (to the right down is positive)."""
    m = s.put(oval(x, y, r, r * tall), white, ink=ink, fat=r * .7, shine=0, drop=False); s.flat(oval(x + look[0] * r * .42, y + look[1] * r * .42, r * .62, r * .70), iris, 1, m); s.flat(oval(x + look[0] * r * .46, y + look[1] * r * .46, r * .36, r * .42), "0d0a14", 1, m); s.flat(oval(x + look[0] * r * .42 - r * .24, y + look[1] * r * .42 - r * .28, r * .20), "ffffff", 1, m)
    return m
def lids(s, m, x, y, r, c, lid=0, low=0, tilt=0, ink=1.0):
    if lid: s.flat(turn(box(x - 2 * r, y - 3 * r, x + 2 * r, y - r * 1.12 + 2.24 * r * lid, 0), tilt, (x, y)), c, 1, m); s.flat(turn(tape(pts((x - 1.25 * r, y - r * 1.12 + 2.24 * r * lid), (x + 1.25 * r, y - r * 1.12 + 2.24 * r * lid)), ink * 1.3), tilt, (x, y)), INK, 1, grow(np.asarray(m), .3))
    if low: s.flat(box(x - 2 * r, y + r * 1.12 - 2.24 * r * low, x + 2 * r, y + 3 * r, 0), c, 1, m); s.flat(tape(pts((x - 1.2 * r, y + r * 1.12 - 2.24 * r * low), (x + 1.2 * r, y + r * 1.12 - 2.24 * r * low)), ink), INK, 1, m)
def finger(s, *q, w=3.4, c="f0b07c", ink=1.2): s.put(limb(*q, w=(w, w, w * .86)), c, ink=ink, fat=w * .5, shine=.2, drop=False)
def fist(s, x, y, r, c, deg=0, thumb=1, ink=1.4):
    """A closed hand, knuckles to the right before it is turned; thumb: on which side."""
    q = lambda p: turn(p, deg, (0, 0), r, (x, y)); s.put(q(smooth((-1.0, -.6), (.2, -.95), (.95, -.7), (1.05, .1), (.85, .75), (-.1, .9), (-.95, .6))), c, ink=ink, fat=r * .7, shine=.2)
    [s.flat(q(tape(pts((.35, k), (1.0, k + .03)), .13)), INK, .7) for k in (-.32, .04, .40)]; s.put(q(limb((-.45, -.55 * thumb), (.15, -.75 * thumb), (.62, -.35 * thumb), w=(.52, .52, .46))), c, ink=ink * .8, fat=r * .25, shine=.2, drop=False)
def open_hand(s, x, y, r, c, deg=0, flip=1, spread=1.0, ink=1.4):
    """An open hand, fingers to the right before it is turned."""
    q = lambda *p: turn(np.array(p, float) * [1, flip], deg, (0, 0), r, (x, y)); a = [limb(*q((-.1, -.35 + .28 * i), (.75, (-.52 + .38 * i) * spread), (1.38 - .12 * abs(i - 1.2), (-.66 + .48 * i) * spread)), w=(r * .36, r * .34, r * .26)) for i in range(4)]
    s.put(a + [turn(smooth((-.8, -.5), (0, -.72), (.6, -.55), (.7, .5), (0, .75), (-.8, .5)) * [1, flip], deg, (0, 0), r, (x, y)), limb(*q((-.4, .35), (.1, 1.0), (.55, 1.25)), w=(r * .40, r * .38, r * .28))], c, ink=ink, fat=r * .28, shine=.2)
def folds(s, m, c, *ds, w=1.1, a=.55): [s.flat(tape(d, w * .3, w, w * .3), c, a, m) for d in ds]
def ground(s, y, wide, c="0a0d1c", x=50): s.mix(G(fill(oval(x, y, wide, wide * .16)), 1.6) * .55, c)
def leaf(s, x, y, l, deg, c="3fb04a"):
    q = lambda p: turn(p * l, deg, (0, 0), 1, (x, y)); s.put(q(path("M 0 0 C .25 -.36 .75 -.32 1 0 C .72 .26 .25 .30 0 0")), c, fat=l * .16, low="1c7a3c", ink=1.2); s.flat(turn(tape(np.array([[.08, 0], [.88, 0]]) * l, .8, .6, .2), deg, (0, 0), 1, (x, y)), "c8f08a", .8)
