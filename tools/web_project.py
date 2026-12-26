"""Makes the lighter copy of the project that tools/build_web.sh exports. Needs nothing but Python; the project itself is not touched.
Usage: python3 tools/web_project.py <folder>
- models: 16-bit numbers instead of 32-bit ones (Sculpts.floats reads both), and none of the fine models for close-ups
- textures: bump and roughness maps at half the size, and without the four that nothing in a browser reads
- LATER: sounds, the large prints of the loading screen and what only the other two cities need, which go into a second pack, which the game fetches while the title is already on the screen
Files that have not changed are left alone, so that Godot does not import them again."""
import array, fnmatch, json, os, re, shutil, struct, sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
OUT = os.path.abspath(sys.argv[1])
FOLDERS = ("ai", "art", "audio", "data", "sim", "view")
LATER = ["audio/music_*.ogg", "audio/amb_*.ogg", "audio/rain.ogg", "audio/zampogna.*", "audio/organetto.*", "audio/*_iquitos.ogg", "audio/*_kinshasa.ogg", "art/loading/big/*", "art/loading/iq_*", "art/loading/ki_*"]
# models only Iquitos and Kinshasa need: a match there waits for the second pack (Main.arrived)
LATER += ["art/creatures/%s.bin" % n for n in "*-iquitos *-kinshasa tigrillo lobo motelo yacumama isla aboard_* mototaxi* motopark* goat shoebill pangolin mokele engine minibus* buspark* busload_*".split()]
LATER += ["art/landmarks/%s.bin" % n for n in "boa? lilies? hyac? rocks? signal? tower robot shoe station bandstand hippo watertower barge ironhouse lupuna lancha maloca juane paiche lookout".split()]
FIRST = ["audio/music_menu.ogg", "audio/amb_waves.ogg", "audio/amb_sea.ogg"]          # these two and the piece play behind the title
SMALL = ["art/*_normal.png", "art/*_orm.png"]
LEFT_OUT = ["art/heroes/*_hi.bin", "art/rock_orm.png*", "art/cloth_albedo.png*", "art/cloth_orm.png*", "art/metal_albedo.png*", "audio/voice/*", "audio/originals/*"]
# numbers per vertex as in tools/check_models.py, and how finely each is kept: 1/1024 of a metre for places, 1/255 for colours. None: whole numbers.
LAYOUT = {
    "heroes": [(3, 1024), (3, 64), (4, 255), (2, 255), (2, 64), (4, 512), (4, None), (4, 255)],
    "creatures": [(3, 1024), (3, 64), (4, 255), (2, 255), (2, 64), (4, 512)],
    "landmarks": [(3, 1024), (3, 64), (4, 255), (2, 255), (2, 64)]}

def matches(path, patterns):
    return any(fnmatch.fnmatch(path, p) for p in patterns)

def half(data, layout):
    size = struct.unpack("<I", data[:4])[0]
    head = json.loads(data[4:4 + size]); at = 4 + size; n = head["verts"]; head["half"] = True
    text = json.dumps(head, separators=(",", ":")).encode(); out = [struct.pack("<I", len(text)), text]
    for count, step in layout:
        part = data[at:at + n * count * 4]; at += len(part)
        if step:
            a = array.array("f", part); part = struct.pack("<%de" % len(a), *[round(x * step) / step for x in a])
        out.append(part)
    return b"".join(out) + data[at:]

def put(path, data):
    to = os.path.join(OUT, path)
    if os.path.exists(to):
        with open(to, "rb") as f:
            if f.read() == data: return
    os.makedirs(os.path.dirname(to), exist_ok=True)
    with open(to, "wb") as f: f.write(data)

wanted = set(); later = []
for folder in FOLDERS:
    for base, _, files in os.walk(os.path.join(ROOT, folder)):
        for name in files:
            path = os.path.relpath(os.path.join(base, name), ROOT).replace(os.sep, "/")
            if matches(path, LEFT_OUT): continue
            wanted.add(path); src = os.path.join(ROOT, path); to = os.path.join(OUT, path)
            if matches(path, LATER) and not matches(path, FIRST) and not path.endswith(".import"): later.append(path)
            if name.endswith(".bin"):
                if os.path.exists(to) and os.path.getmtime(to) > max(os.path.getmtime(src), os.path.getmtime(__file__)): continue
                with open(src, "rb") as f: put(path, half(f.read(), LAYOUT[path.split("/")[1]]))
                os.utime(to)
                continue
            with open(src, "rb") as f: data = f.read()
            if name.endswith(".png.import") and matches(path[:-7], SMALL):
                data = re.sub(rb"process/size_limit=\d+", b"process/size_limit=512", data)
            if name.endswith(".import") and os.path.exists(to):          # other settings than last time: what was made with those has to go
                with open(to, "rb") as f: before = f.read()
                if before != data:
                    for made in re.findall(rb'res://(\.godot/imported/[^"]+)', before):
                        if os.path.exists(os.path.join(OUT, made.decode())): os.remove(os.path.join(OUT, made.decode()))
            put(path, data)
for folder in FOLDERS:                                    # what has gone from the project goes here too
    for base, _, files in os.walk(os.path.join(OUT, folder)):
        for name in files:
            path = os.path.relpath(os.path.join(base, name), OUT).replace(os.sep, "/")
            if path not in wanted: os.remove(os.path.join(OUT, path))
with open(os.path.join(ROOT, "project.godot"), "rb") as f: put("project.godot", f.read())
if not os.path.isdir(os.path.join(OUT, ".godot")) and os.path.isdir(os.path.join(ROOT, ".godot")):
    shutil.copytree(os.path.join(ROOT, ".godot"), os.path.join(OUT, ".godot"))       # most textures are the same: no need to import them twice

with open(os.path.join(ROOT, "export_presets.cfg")) as f: presets = f.read()
web = presets[presets.index("[preset.1]"):]
names = "PackedStringArray(" + ", ".join('"res://%s"' % p for p in sorted(later) if not p.endswith(".bin")) + ")"
first = re.sub(r'exclude_filter="([^"]*)"', lambda m: 'exclude_filter="%s, %s"' % (m[1], ", ".join(later)), web).replace("preset.1", "preset.0")
second = web.replace('name="Web"', 'name="WebLater"').replace('export_filter="all_resources"', 'export_filter="resources"\nexport_files=' + names).replace('include_filter="*.bin, data/*.json"', 'include_filter="%s"' % ", ".join(p for p in later if p.endswith(".bin")))
put("export_presets.cfg", (first + "\n" + second).encode())
