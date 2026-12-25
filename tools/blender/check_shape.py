"""Measures a model and compares its outline with reference pictures. Run it through tools/check_shape.sh.

ref=folder    holds front.png, side.png, back.png (any of them). See-through background, or one flat colour the hero does not wear.
budget=n      the most triangles allowed
forward=-y    which way the model looks in Blender. A .glb usually looks along -y, our own .bin files along x.

The pictures it writes are named like reference pictures, so the output of one run can be the reference of the next."""
import json, math, os, struct, sys
import bpy
import numpy as np
from mathutils import Matrix, Vector

SIZE = 768                  # pixels, square
FILL = .9                   # share of the picture the model's height takes up
MIN_OVERLAP = .85           # outline shared with the reference
MAX_WIDTH_ERROR = .04       # difference in width at any height, as a share of the whole height
MAX_GAP = .005              # metres between a loose piece and the rest
# from which side the camera looks, once the model looks along +x (Blender axes)
VIEWS = {"front": Vector((1, 0, 0)), "side": Vector((0, -1, 0)), "back": Vector((-1, 0, 0))}
TURN = {"x": 0, "-y": 90, "-x": 180, "y": -90}
# numbers per point before the triangles, in 4-byte values: heroes, creatures, landmarks (see write() in the generators)
HERO, CREATURE, LANDMARK = 26, 18, 14


def say(good, text):
    print({True: "OK", False: "BAD", None: "INFO"}[None if good is None else bool(good)] + "  " + text, flush=True)


def load_bin(path):
    data = open(path, "rb").read()
    size = struct.unpack("<I", data[:4])[0]
    head = json.loads(data[4:4 + size])
    n, m, at = head["verts"], head["tris"], 4 + size
    if (len(data) - at - m * 12) // (4 * n) not in (HERO, CREATURE, LANDMARK):
        sys.exit(f"{path}: not a model layout this check knows")
    points = np.frombuffer(data, "<f4", n * 3, at).reshape(-1, 3)
    colours = np.frombuffer(data, "<f4", n * 4, at + n * 24).reshape(-1, 4).copy()
    colours[:, 3] = 1                                    # the fourth number is baked shade, not see-through
    tris = np.frombuffer(data, "<i4", m * 3, len(data) - m * 12).reshape(-1, 3)
    mesh = bpy.data.meshes.new("model")
    mesh.from_pydata(np.stack([points[:, 0], -points[:, 2], points[:, 1]], 1).tolist(), [], tris[:, ::-1].tolist())
    mesh.color_attributes.new("colour", "FLOAT_COLOR", "POINT").data.foreach_set("color", colours.ravel())
    bpy.context.scene.collection.objects.link(bpy.data.objects.new("model", mesh))


def load(path):
    kind = os.path.splitext(path)[1].lower()
    if kind == ".blend":
        bpy.ops.wm.open_mainfile(filepath=path)
        return "TEXTURE"
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if kind == ".bin":
        load_bin(path)
        return "VERTEX"
    if kind in (".glb", ".gltf"):
        bpy.ops.import_scene.gltf(filepath=path)
        return "TEXTURE"
    sys.exit(f"{path}: use a .bin, .glb or .blend file")


def whole_mesh(turn):
    """Every visible mesh as one, in world space, with modifiers and pose applied. Returns points and triangles."""
    points, tris, start, deps = [], [], 0, bpy.context.evaluated_depsgraph_get()
    for ob in bpy.context.scene.objects:
        if ob.type != "MESH" or ob.hide_render:
            continue
        ev = ob.evaluated_get(deps)
        mesh = ev.to_mesh()
        mesh.calc_loop_triangles()
        p = np.empty(len(mesh.vertices) * 3, np.float32)
        t = np.empty(len(mesh.loop_triangles) * 3, np.int32)
        mesh.vertices.foreach_get("co", p)
        mesh.loop_triangles.foreach_get("vertices", t)
        m = np.array(turn @ ob.matrix_world)
        points.append(p.reshape(-1, 3) @ m[:3, :3].T + m[:3, 3])
        tris.append(t.reshape(-1, 3) + start)
        start += len(mesh.vertices)
        ev.to_mesh_clear()
    if not start:
        sys.exit("no visible mesh in this file")
    return np.concatenate(points), np.concatenate(tris)


def pieces(points, tris):
    """Number of the connected piece each point belongs to. Points in the same place count as one."""
    _, same = np.unique(np.round(points, 5), axis=0, return_inverse=True)
    same = same.ravel()
    edges = same[np.concatenate([tris[:, :2], tris[:, 1:]])]
    label = np.arange(same.max() + 1)
    while True:
        low = np.minimum(label[edges[:, 0]], label[edges[:, 1]])
        new = label.copy()
        np.minimum.at(new, label[edges[:, 0]], low)
        np.minimum.at(new, label[edges[:, 1]], low)
        new = new[new]
        if (new == label).all():
            return label[same]
        label = new


def check_pieces(points, tris):
    label = pieces(points, tris)
    used = np.unique(tris)
    names, counts = np.unique(label[used], return_counts=True)
    say(None, f"{len(names)} separate pieces, the largest has {counts.max() / len(used):.0%} of the points")
    if len(names) == 1:
        return
    floating = []
    edge = np.median(np.linalg.norm(points[tris[:, 0]] - points[tris[:, 1]], axis=1))
    for name in names[np.argsort(counts)][:-1]:                 # every piece but the largest
        own = used[label[used] == name]
        rest = points[used[label[used] != name]]
        near = min(np.square(rest - points[i]).sum(1).min() for i in own[::max(1, len(own) // 30)]) ** .5
        # distances run from point to point, so half a triangle between two touching surfaces is normal
        if near > MAX_GAP + edge:
            floating.append((near, points[own].mean(0)))
    floating.sort(key=lambda f: -f[0])
    for gap, c in floating[:5]:
        say(False, f"a piece floats about {gap * 1000:.0f} mm from the rest, at height {c[2]:.2f} m")
    if not floating:
        say(True, "no floating pieces")


def studio(colour):
    s = bpy.context.scene
    s.render.engine = "BLENDER_WORKBENCH"
    s.render.resolution_x = s.render.resolution_y = SIZE
    s.render.resolution_percentage = 100
    s.render.film_transparent = True
    s.render.image_settings.file_format = "PNG"
    s.render.image_settings.color_mode = "RGBA"
    s.view_settings.view_transform = "Standard"
    s.display.shading.light = "STUDIO"
    s.display.shading.color_type = colour
    cam = bpy.data.objects.new("check camera", bpy.data.cameras.new("check camera"))
    cam.data.type = "ORTHO"
    s.collection.objects.link(cam)
    s.camera = cam
    return cam


def picture(path):
    """Pixels, top row first."""
    im = bpy.data.images.load(os.path.abspath(path))
    w, h = im.size
    px = np.empty(w * h * 4, np.float32)
    im.pixels.foreach_get(px)
    bpy.data.images.remove(im)
    return px.reshape(h, w, 4)[::-1]


def cut_out(px):
    """The figure alone, scaled so that every figure has the same height and stands in the middle. Returns colours and outline."""
    if px[..., 3].min() < .5:
        mask = px[..., 3] > .5
    else:
        edge = np.concatenate([px[0, :, :3], px[-1, :, :3], px[:, 0, :3], px[:, -1, :3]])
        mask = np.abs(px[..., :3] - np.median(edge, 0)).max(2) > .08
    # rows and columns with a stray pixel or two do not count
    rows, cols = (np.nonzero(mask.sum(a) > 2)[0] for a in (1, 0))
    if len(rows) < 20 or len(cols) < 5:
        return None
    if rows[0] == 0 or rows[-1] == len(mask) - 1 or cols[0] == 0 or cols[-1] == mask.shape[1] - 1:
        say(False, "a figure touches the edge of its picture, so it may be cropped")
    tall = round(SIZE * FILL)
    step = (rows[-1] - rows[0] + 1) / tall
    y = rows[0] + (np.arange(SIZE) - (SIZE - tall) // 2 + .5) * step
    x = (cols[0] + cols[-1] + 1) / 2 + (np.arange(SIZE) - SIZE / 2 + .5) * step
    yi, xi = np.floor(y).astype(int), np.floor(x).astype(int)
    inside = ((yi >= 0) & (yi < len(mask)))[:, None] & ((xi >= 0) & (xi < mask.shape[1]))[None]
    grid = np.ix_(yi.clip(0, len(mask) - 1), xi.clip(0, mask.shape[1] - 1))
    return px[grid][..., :3], mask[grid] & inside


def overlap(a, b):
    return (a & b).sum() / max(1, (a | b).sum())


def widths(mask):
    """Width of the outline at 20 heights from the sole up, as a share of the height."""
    tall = round(SIZE * FILL)
    bottom = (SIZE - tall) // 2 + tall
    out = []
    for i in range(20):
        band = mask[round(bottom - tall * (i + 1) / 20):round(bottom - tall * i / 20)]
        cols = np.nonzero(band.any(0))[0]
        out.append((cols[-1] - cols[0] + 1) / tall if len(cols) else 0)
    return np.array(out)


def compare(name, ref, own):
    (rc, rm), (oc, om) = ref, own
    share = overlap(rm, om)
    say(share >= MIN_OVERLAP, f"{name}: outline {share:.0%} the same (at least {MIN_OVERLAP:.0%})")
    diff = widths(om) - widths(rm)
    worst = [i for i in np.argsort(-np.abs(diff)) if abs(diff[i]) > MAX_WIDTH_ERROR][:3]
    for i in worst:
        say(False, f"{name}: at {i * 5}-{i * 5 + 5}% of the height the model is {abs(diff[i]):.0%} of its height too {'wide' if diff[i] > 0 else 'narrow'}")
    if not worst:
        say(True, f"{name}: widths match")
    dark = [float((c[m].mean(1) < .25).mean()) for c, m in (ref, own)]
    say(None, f"{name}: dark share {dark[1]:.0%}, reference {dark[0]:.0%}")
    paper = np.full((SIZE, SIZE, 3), .93, np.float32)
    mark = paper.copy()
    mark[rm & om] = .72
    mark[rm & ~om] = (.85, .25, .15)                             # missing from the model
    mark[om & ~rm] = (.15, .40, .85)                             # too much
    return np.concatenate([np.where(rm[..., None], rc, paper), np.where(om[..., None], oc, paper), mark], 1)


def save(path, px):
    h, w, _ = px.shape
    im = bpy.data.images.new("sheet", w, h)
    im.pixels.foreach_set(np.concatenate([px, np.ones((h, w, 1), np.float32)], 2)[::-1].astype(np.float32).ravel())
    im.filepath_raw = os.path.abspath(path)
    im.file_format = "PNG"
    im.save()


def main():
    args = sys.argv[sys.argv.index("--") + 1:]
    model, out, options = args[0], args[1], dict(a.split("=", 1) for a in args[2:])
    unknown = set(options) - {"ref", "budget", "forward"}
    if unknown:
        sys.exit(f"unknown option: {', '.join(unknown)}")
    forward = options.get("forward", "x" if model.endswith(".bin") else "-y")
    turn = Matrix.Rotation(math.radians(TURN[forward]), 4, "Z")
    os.makedirs(out, exist_ok=True)
    colour = load(os.path.abspath(model))
    points, tris = whole_mesh(turn)
    used = points[np.unique(tris)]
    low, high = used.min(0), used.max(0)
    tall = high[2] - low[2]
    say(None, f"height {tall:.2f} m, width {high[1] - low[1]:.2f} m, depth {high[0] - low[0]:.2f} m")
    say(abs(low[2]) < .02, f"lowest point at {low[2] * 100:.1f} cm (0, give or take 2)")
    if "budget" in options:
        say(len(tris) <= int(options["budget"]), f"{len(tris)} triangles (at most {options['budget']})")
    else:
        say(None, f"{len(tris)} triangles")
    check_pieces(points, tris)

    cam = studio(colour)
    middle = turn.inverted() @ Vector((low + high) / 2)
    cam.data.ortho_scale = max(tall / FILL, max(high[:2] - low[:2]) * 1.05)
    cam.data.clip_end = 1000
    own = {}
    for name, side in VIEWS.items():
        d = turn.inverted() @ side
        cam.location = middle + d * 50
        cam.rotation_euler = d.to_track_quat("Z", "Y").to_euler()
        bpy.context.scene.render.filepath = os.path.abspath(f"{out}/{name}.png")
        bpy.ops.render.render(write_still=True)
        own[name] = cut_out(picture(f"{out}/{name}.png"))

    if "ref" in options:
        ref = {}
        for name in VIEWS:
            path = f"{options['ref']}/{name}.png"
            if os.path.exists(path):
                ref[name] = cut_out(picture(path))
                if ref[name] is None:
                    sys.exit(f"{path}: no figure found, is the background one flat colour?")
        if not ref:
            sys.exit(f"{options['ref']}: no front.png, side.png or back.png")
        save(f"{out}/sheet.png", np.concatenate([compare(n, r, own[n]) for n, r in ref.items()]))
        if "front" in ref and "side" in ref:
            right = overlap(ref["front"][1], own["front"][1]) + overlap(ref["side"][1], own["side"][1])
            swapped = overlap(ref["front"][1], own["side"][1]) + overlap(ref["side"][1], own["front"][1])
            say(right >= swapped, "the model looks the right way" if right >= swapped else "front and side seem swapped: check forward= or the picture names")
    say(None, "done")


main()
