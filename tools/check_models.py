"""Checks every model in art/ without starting the game. Reads bytes only and needs nothing but Python.
Usage: python3 tools/check_models.py
Fails if a model is missing or unexpected, if its size does not match its header, or if it holds impossible numbers."""
import array, json, math, os, struct, sys
TOOLS = os.path.dirname(os.path.abspath(__file__))
ART = os.path.join(TOOLS, "..", "art")
# numbers per vertex, in file order: (count, type). Must match the write() functions in the generators and the loaders in view/.
LAYOUT = {
    "heroes": [(3, "f"), (3, "f"), (4, "f"), (2, "f"), (2, "f"), (4, "f"), (4, "i"), (4, "f")],
    "creatures": [(3, "f"), (3, "f"), (4, "f"), (2, "f"), (2, "f"), (4, "f")],
    "landmarks": [(3, "f"), (3, "f"), (4, "f"), (2, "f"), (2, "f")],
}
TEAMS = ("0", "1")
EXPECTED = {
    "heroes": {h + x for h in "gennaro concetta nunzia ciuccio fiammetta pasquale carmela gaetano rosaria pulcinella totonno munaciello assunta mimi sasa signal ngubu pelejo bufeo kapi".split() for x in ("", "_hi")},
    "creatures": {c + t for c in "melee ranged siege tower core".split() for t in TEAMS}
        | {f"{w}-{t}" for t in ("iquitos", "kinshasa") for w in "sweeper signora player musician supporter strillone kid_a kid_b taxi customer".split()}
        | {c + t + x for c in ("melee", "ranged") for t in TEAMS for x in "bc"}
        | {n + x for n in ("mototaxi", "motopark", "minibus", "buspark") for x in ("", "_r", "_y")} | set("goat shoebill pangolin mokele engine busload_market busload_band busload_mattress tigrillo lobo motelo yacumama isla aboard_bananas aboard_abuela aboard_school".split())
        | set("lights lamp_r lamp_a lamp_g zebra glove p_whistle p_wave p_parcel p_paw p_reach p_rose p_heart p_spout p_lick p_tongue p_news p_coat gatto gabbiano granchio siren mountain post lotto sweeper signora panaro player musician zampognaro supporter strillone baker0 baker1 taxi tourist chandelier drum hoof kid_a kid_b parked parked_r parked_y scooter scooter_r scooter_y riders_couple riders_boxes riders_family riders_nonna p_cheese p_ball p_tomato p_calzone p_cutter p_rocket p_shard p_writ p_keys p_card p_note p_lemon p_mozzarella p_anchovies p_clams coatman brick p_box customer piano horn haunt pot".split()),
    "landmarks": {n + t for n in ("boa", "lilies", "hyac", "rocks", "signal") for t in TEAMS} | set("tower robot shoe station bandstand hippo watertower barge ironhouse lupuna lancha maloca juane paiche lookout".split()) | {n + t for n in ("gate", "wall", "boat", "quay", "ruin") for t in TEAMS} | {"lava0", "lava1", "lava2"}
        | set("funicular friggitoria majolica limonata castle campanile lighthouse cornicello presepe albero source kerb".split()),
}

def check(path, layout):
    with open(path, "rb") as f:
        b = f.read()
    size = struct.unpack("<I", b[:4])[0]
    head = json.loads(b[4:4 + size])
    n, m, at = head["verts"], head["tris"], 4 + size
    want = at + n * 4 * sum(c for c, _ in layout) + m * 12
    if n < 3 or m < 1 or len(b) != want:
        return f"size is {len(b)}, header says {want}"
    for i, (count, kind) in enumerate(layout):
        a = array.array(kind, b[at:at + n * count * 4]); at += n * count * 4
        if kind == "f" and not all(map(math.isfinite, a)):
            return "contains a number that is not finite"
        if i == 0 and max(map(abs, a)) > 100:
            return "has a point more than 100 units from its centre"
        if kind == "i" and (min(a) < 0 or max(a) >= len(head["bones"])):
            return "refers to a bone that does not exist"
    a = array.array("i", b[at:])
    if min(a) < 0 or max(a) >= n:
        return "refers to a point that does not exist"

bad = good = 0
for kind, layout in LAYOUT.items():
    folder = os.path.join(ART, kind)
    found = {f[:-4] for f in os.listdir(folder) if f.endswith(".bin")} if os.path.isdir(folder) else set()
    for k in sorted(EXPECTED[kind] | found):
        if k not in found: problem = "missing"
        elif k not in EXPECTED[kind]: problem = "not a model this check knows about"
        else:
            try: problem = check(os.path.join(folder, k + ".bin"), layout)
            except Exception as e: problem = f"cannot be read: {e!r}"
        if problem: bad += 1; print(f"BAD  {kind}/{k}.bin: {problem}")
        else: good += 1
print(f"{good} models good, {bad} bad")
sys.exit(1 if bad else 0)
