"""Our own typeface for names, headings and numbers, in the manner of the logo: heavy, upright, round at the corners. Small letters are small capitals.
Every letter is a few pen strokes of one width; shapely joins them.   tools/make_font.sh"""
import sys
from shapely.geometry import LineString, LinearRing, box, Polygon
from shapely.ops import unary_union
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.feaLib.builder import addOpenTypeFeaturesFromString
OUT = sys.argv[1]; EM, CAP = 1000, 730
# width, then strokes in a box from 0,0 to 1,1 of pen middles; a third number rounds that corner; z closes
G = {
 "A": (.80, ["0,0 .5,1 1,0", ".2,.24 .8,.24"]), "B": (.68, ["0,0 0,1 .93,1,.24 .93,.52,.24 0,.52", "0,.52 1,.52,.25 1,0,.25 0,0"]), "C": (.67, ["1,.70 1,1,.32 0,1,.32 0,0,.32 1,0,.32 1,.30"]),
 "D": (.71, ["0,0 0,1 1,1,.38 1,0,.38 z"]), "E": (.58, ["1,1 0,1 0,0 1,0", "0,.5 .84,.5"]), "F": (.56, ["1,1 0,1 0,0", "0,.47 .84,.47"]), "G": (.71, ["1,.73 1,1,.32 0,1,.32 0,0,.32 1,0,.32 1,.47 .56,.47"]),
 "H": (.71, ["0,0 0,1", "1,0 1,1", "0,.5 1,.5"]), "I": (.205, ["0,0 0,1"]), "J": (.56, ["1,1 1,0,.30 0,0,.30 0,.30"]), "K": (.73, ["0,0 0,1", "1,1 .06,.38", ".36,.60 1,0"]), "L": (.55, ["0,1 0,0 1,0"]),
 "M": (.90, ["0,0 0,1", "1,0 1,1", "0,1.05 .5,.22 1,1.05"]), "N": (.75, ["0,0 0,1", "1,0 1,1", "0,1.02 1,-.02"]), "O": (.76, ["0,0,.38 0,1,.38 1,1,.38 1,0,.38 z"]), "P": (.65, ["0,0 0,1 1,1,.28 1,.40,.28 0,.40"]),
 "Q": (.76, ["0,0,.38 0,1,.38 1,1,.38 1,0,.38 z", ".56,.30 1.06,-.08"]), "R": (.70, ["0,0 0,1 .97,1,.28 .97,.42,.28 0,.42", ".44,.44 1.02,0"]), "S": (.63, [".98,1 0,1,.27 0,.51,.27 1,.51,.27 1,0,.27 .02,0"]),
 "T": (.66, ["0,1 1,1", ".5,1 .5,0"]), "U": (.71, ["0,1 0,0,.36 1,0,.36 1,1"]), "V": (.78, ["0,1 .5,0 1,1"]), "W": (1.10, ["0,1 .25,0 .5,.86 .75,0 1,1"]), "X": (.76, ["0,1 1,0", "0,0 1,1"]), "Y": (.76, ["0,1 .5,.44 1,1", ".5,.46 .5,0"]), "Z": (.64, ["0,1 1,1 0,0 1,0"]),
 "zero": (.66, ["0,0,.34 0,1,.34 1,1,.34 1,0,.34 z"]), "one": (.40, ["-.1,.74 1,1.06", "1,1 1,0"]), "two": (.64, ["0,.72 0,1,.28 1,1,.28 1,.54,.20 0,0 1,0"]), "three": (.64, ["0,1 .97,1,.24 .97,.52,.24 .3,.52", ".3,.52 1,.52,.25 1,0,.25 0,0"]),
 "four": (.70, [".74,0 .74,1", ".72,.93 0,.27 1,.27"]), "five": (.64, ["1,1 0,1 0,.58 1,.58,.28 1,0,.28 0,0"]), "six": (.65, [".95,1 0,1,.32 0,0,.30 1,0,.30 1,.56,.28 0,.56"]), "seven": (.62, ["0,1 1,1 .30,-.02"]),
 "eight": (.66, [".04,.53,.24 .04,1,.24 .96,1,.24 .96,.53,.24 z", "0,.53,.26 1,.53,.26 1,0,.26 0,0,.26 z"]), "nine": (.65, [".05,0 1,0,.32 1,1,.30 0,1,.30 0,.44,.28 1,.44"]),
 "period": (.205, [".0,.0 .0,.06"]), "colon": (.205, ["0,0 0,.10", "0,.45 0,.68"]), "exclam": (.205, ["0,0 0,.10", "0,.40 0,1"]), "question": (.60, ["0,.74 0,1,.28 1,1,.28 1,.52,.2 .5,.40 .5,.30", ".5,0 .5,.02"]), "hyphen": (.44, ["0,.42 1,.42"]), "plus": (.60, ["0,.45 1,.45", ".5,.12 .5,.78"]),
 "slash": (.52, ["0,0 1,1"]), "parenleft": (.40, ["1,1.06 0,.94,.3 0,.06,.3 1,-.06"]), "parenright": (.40, ["0,1.06 1,.94,.3 1,.06,.3 0,-.06"]), "percent": (.98, [".05,0 .95,1"])}
COMMA = Polygon([(0, .205), (.205, .205), (.205, .03), (.10, -.17), (-.03, -.17), (.0, 0)]); QUOTE = Polygon([(0, 1), (.19, 1), (.15, .66), (.04, .66)])
def corner(p, q, r, rad):
    """A quarter turn at q instead of a corner."""
    import math; a = (p[0] - q[0], p[1] - q[1]); b = (r[0] - q[0], r[1] - q[1]); la, lb = math.hypot(*a), math.hypot(*b); d = min(rad, la * .47 if la < 2.1 * rad else rad, lb * .47 if lb < 2.1 * rad else rad); k = .5523
    s = (q[0] + a[0] / la * d, q[1] + a[1] / la * d); e = (q[0] + b[0] / lb * d, q[1] + b[1] / lb * d); c1 = (s[0] - a[0] / la * d * k, s[1] - a[1] / la * d * k); c2 = (e[0] - b[0] / lb * d * k, e[1] - b[1] / lb * d * k)
    return [tuple((1 - t) ** 3 * s[i] + 3 * (1 - t) ** 2 * t * c1[i] + 3 * (1 - t) * t * t * c2[i] + t ** 3 * e[i] for i in (0, 1)) for t in [n / 12 for n in range(13)]]
def draw(name, H, w):
    W, strokes = G[name]; W = max(W * (H * .5 + .5) if H < 1 else W, w); parts = []
    for s in strokes:
        t = s.split(); shut = t[-1] == "z"; t = t[:-1] if shut else t; raw = [tuple(float(v) for v in q.split(",")) for q in t]
        P = [(w / 2 + q[0] * (W - w), w / 2 + q[1] * (H - w)) for q in raw]; R = [q[2] * (H * .6 + .4) if len(q) > 2 else 0 for q in raw]
        if not shut:          # ends that reach an edge run on to it
            for i, j in ((0, 1), (-1, -2)):
                dx, dy = P[i][0] - P[j][0], P[i][1] - P[j][1]; n = (dx * dx + dy * dy) ** .5
                e = w / 2 if abs(dy) < 1e-6 and raw[i][0] in (0, 1) else (w * 1.2 if abs(dy) > 1e-6 and (raw[i][1] >= .98 or raw[i][1] <= .02) else 0); P[i] = (P[i][0] + dx / n * e, P[i][1] + dy / n * e)
        n = len(P); path = []
        for i in range(n): path += corner(P[i - 1], P[i], P[(i + 1) % n], R[i]) if R[i] > 0 else [P[i]]
        parts.append((LinearRing(path) if shut else LineString(path)).buffer(w / 2, cap_style=2, join_style=2, mitre_limit=4 if not shut else 6))
    clip = box(0 if name in ("M", "N", "one", "four", "colon") else -.2, 0, W + (0 if name in ("M", "N", "one", "four", "K") else .2), H) if name not in ("parenleft", "parenright", "Q") else box(-1, -.3, W + 1, H + .3); return unary_union(parts).intersection(clip), W
PCT = lambda H, w: unary_union([draw("percent", H, w * .75)[0]] + [LinearRing(corner((x, y + .4), (x, y), (x + .4, y), .12) + corner((x, y), (x + .22, y), (x + .22, y + .4), .11) + corner((x + .22, y), (x + .22, y + .3), (x, y + .3), .11) + corner((x + .22, y + .3), (x, y + .3), (x, y), .11)).buffer(.065) for x, y in ((.08, H - .38), (.68, .08))])
glyphs, adv, cmap = {}, {}, {}
def add(name, shape, wide, code, side=.045):
    pen = TTGlyphPen(None); shape = shape.simplify(.0012); shape = shape.buffer(0)
    for poly in (shape.geoms if hasattr(shape, "geoms") else [shape]):
        for k, ring in enumerate([poly.exterior] + list(poly.interiors)):
            pts = list(ring.coords)[:-1]; pts = pts if ring.is_ccw == (k > 0) else pts[::-1]; pen.moveTo((round((pts[0][0] + side) * CAP), round(pts[0][1] * CAP))); [pen.lineTo((round((x + side) * CAP), round(y * CAP))) for x, y in pts[1:]]; pen.closePath()
    glyphs[name] = pen.glyph(); adv[name] = (round((wide + side * 2) * CAP), 0); cmap[code] = name
WGT, SW, SH = .205, .182, .80
marks = {"grave": lambda c, h, w: LineString([(c - .13, h + .27), (c + .07, h + .10)]).buffer(w * .36, cap_style=2), "acute": lambda c, h, w: LineString([(c + .13, h + .27), (c - .07, h + .10)]).buffer(w * .36, cap_style=2), "circumflex": lambda c, h, w: LineString([(c - .18, h + .09), (c, h + .24), (c + .18, h + .09)]).buffer(w * .32, cap_style=2, join_style=2),
 "tilde": lambda c, h, w: LineString([(c - .20, h + .12), (c - .09, h + .21), (c + .09, h + .13), (c + .20, h + .22)]).buffer(w * .32, cap_style=2, join_style=1), "dieresis": lambda c, h, w: unary_union([box(c - .19, h + .09, c - .04, h + .23), box(c + .04, h + .09, c + .19, h + .23)])}
ACC = {"A": "ÀÁÂ", "E": "ÈÉÊË", "I": "ÌÍÎÏ", "O": "ÒÓÔÖ", "U": "ÙÚÛÜ", "N": "Ñ"}; WHICH = {"À": "grave", "Á": "acute", "Â": "circumflex", "È": "grave", "É": "acute", "Ê": "circumflex", "Ë": "dieresis", "Ì": "grave", "Í": "acute", "Î": "circumflex", "Ï": "dieresis", "Ò": "grave", "Ó": "acute", "Ô": "circumflex", "Ö": "dieresis", "Ù": "grave", "Ú": "acute", "Û": "circumflex", "Ü": "dieresis", "Ñ": "tilde"}
for c in "ABCDEFGHIJKLMNOPQRSTUVWXYZ":
    for low in (0, 1):
        H, w = (SH, SW) if low else (1, WGT); s, W = draw(c, H, w); n = c.lower() + "sc" if low else c; add(n, s, W, ord(c.lower() if low else c))
        for a in ACC.get(c, ""): add(WHICH[a] + n, unary_union([s, marks[WHICH[a]](W / 2, H, w)]), W, ord(a.lower() if low else a))
for i, n in enumerate("zero one two three four five six seven eight nine".split()): s, W = draw(n, 1, WGT); from shapely.affinity import translate; add(n, translate(s, (.67 - W) / 2), .67, 48 + i, .035)
for n, ch in (("period", "."), ("colon", ":"), ("exclam", "!"), ("question", "?"), ("hyphen", "-"), ("plus", "+"), ("slash", "/"), ("parenleft", "("), ("parenright", ")")): s, W = draw(n, 1, WGT if n not in ("hyphen", "plus") else .17); add(n, s, W, ord(ch), .085 if n in ("colon", "exclam") else .045)
add("percent", PCT(1, WGT), .98, ord("%")); add("comma", COMMA, .205, ord(",")); add("quotesingle", QUOTE, .19, ord("'")); add("quoteright", QUOTE, .19, 0x2019)
glyphs[".notdef"] = TTGlyphPen(None).glyph(); adv[".notdef"] = (400, 0); glyphs["space"] = TTGlyphPen(None).glyph(); adv["space"] = (210, 0); cmap[32] = "space"; cmap[0xA0] = "space"
order = [".notdef", "space"] + [g for g in glyphs if g not in (".notdef", "space")]; fb = FontBuilder(EM, isTTF=True); fb.setupGlyphOrder(order); fb.setupCharacterMap(cmap); fb.setupGlyf(glyphs)
fb.setupHorizontalMetrics({g: (adv[g][0], glyphs[g].xMin if hasattr(glyphs[g], "xMin") and glyphs[g].numberOfContours else 0) for g in order}); fb.setupHorizontalHeader(ascent=950, descent=-240); fb.setupNameTable({"familyName": "RiverRivals", "styleName": "Bold"}); fb.setupOS2(sTypoAscender=950, sTypoDescender=-240, usWinAscent=1000, usWinDescent=260, usWeightClass=800); fb.setupPost()
pairs = {"AV": -80, "VA": -80, "AT": -75, "TA": -75, "AY": -80, "YA": -80, "LT": -90, "LV": -80, "LY": -85, "PA": -75, "FA": -60, "AW": -50, "WA": -50, "RV": -25, "RT": -20, "TO": -15, "OA": -25, "AO": -25, "RY": -25, "KO": -25, "LO": -20, "DA": -25, "VO": -25, "OV": -25, "TE": 0}
names = lambda c, low: c.lower() + "sc" if low else c
fea = "feature kern {\n" + "".join(f"pos {names(p[0], a)} {names(p[1], b)} {round(v * (.85 if a or b else 1))};\n" for p, v in pairs.items() if v for a, b in ((0, 0), (0, 1), (1, 1))) + "} kern;"
addOpenTypeFeaturesFromString(fb.font, fea); fb.save(OUT); print(OUT, len(order), "glyphs")
