"""Second half: blender -b --factory-startup -P tools/icon_render.py -- <folder from icon_shapes.py> <pixels> <tints.json> [part of parts]
Builds each icon as a small still life, lit like a shop window, and renders it with Cycles."""
import bpy, sys, glob, json, os, colorsys, math
import numpy as np
A = sys.argv[sys.argv.index("--") + 1:]; SRC, PX = A[0], int(A[1]); TINT = json.load(open(A[2])); PART, OF = (int(A[3]), int(A[4])) if len(A) > 4 else (0, 1)
bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; sc.render.engine = "CYCLES"
pr = bpy.context.preferences.addons["cycles"].preferences
try:
    pr.compute_device_type = "OPTIX" if False else "CUDA"; pr.get_devices(); [setattr(d, "use", d.type == "CUDA") for d in pr.devices]; sc.cycles.device = "GPU"
except Exception as e: print("processor only:", e)
sc.cycles.samples = 96; sc.cycles.use_denoising = True; sc.cycles.max_bounces = 6; sc.render.resolution_x = sc.render.resolution_y = PX; sc.view_settings.view_transform = "Khronos PBR Neutral"; sc.view_settings.exposure = .12
lin = lambda c: tuple(((np.asarray(c, float) + .055) / 1.055) ** 2.4)
def image(name, a):
    h, w = a.shape[:2]; im = bpy.data.images.new(name, w, h, alpha=True); im.pixels.foreach_set(np.dstack([a[..., :3], a[..., 3] if a.shape[2] > 3 else np.ones((h, w))])[::-1].astype("f4").ravel()); return im
BAKED = ("sfogliatella", "cornetto")      # crust is the colour of gold, but it is not metal
KEY = ""
def mat(c, tex=None, back=False):
    m = bpy.data.materials.new("m"); m.use_nodes = True; T = m.node_tree; N, K = T.nodes, T.links; P = next(n for n in N if n.type == "BSDF_PRINCIPLED"); I = P.inputs
    hue, sat, val = colorsys.rgb_to_hsv(*c)
    tc = N.new("ShaderNodeTexCoord"); steel = sat < .16 and .3 < val < .86 and c[2] >= c[0]; gold = .09 < hue < .125 and .60 < sat < .80 and val > .84 and not any(k in KEY for k in BAKED); wood = .04 < hue < .12 and .45 < sat < .85 and val < .90 and not gold; pale = sat < .20 and val >= .86
    grain = N.new("ShaderNodeTexNoise"); mp = N.new("ShaderNodeMapping"); K.new(tc.outputs["Object"], mp.inputs[0]); K.new(mp.outputs[0], grain.inputs["Vector"]); grain.inputs["Detail"].default_value = 6
    if wood: mp.inputs["Rotation"].default_value = (0, 0, -.785); mp.inputs["Scale"].default_value = (3, 26, 6)
    elif steel: mp.inputs["Rotation"].default_value = (0, 0, .6); mp.inputs["Scale"].default_value = (2, 60, 4)
    else: mp.inputs["Scale"].default_value = (9, 9, 9)
    if gold and tex is None: c = (1.0, .70, .30)
    if tex is not None: base = N.new("ShaderNodeTexImage"); base.image = tex; src = base.outputs["Color"]; K.new(tc.outputs["UV"], base.inputs[0])
    else: base = N.new("ShaderNodeRGB"); base.outputs[0].default_value = (*[v * .82 for v in lin(c)], 1); src = base.outputs[0]
    h = N.new("ShaderNodeHueSaturation"); K.new(src, h.inputs["Color"]); h.inputs["Saturation"].default_value = .92; r = N.new("ShaderNodeMapRange"); K.new(grain.outputs[0], r.inputs[0]); a = .55 if wood else (.22 if steel or pale else .38); r.inputs[1].default_value = .3; r.inputs[2].default_value = .7; r.inputs[3].default_value = 1 - a; r.inputs[4].default_value = 1 + a * .6
    K.new(r.outputs[0], h.inputs["Value"]); K.new(h.outputs[0], I["Base Color"]); bu = N.new("ShaderNodeBump"); bu.inputs["Strength"].default_value = .50 if wood else (.14 if steel else .28); bu.inputs["Distance"].default_value = .02; K.new(grain.outputs[0], bu.inputs["Height"]); K.new(bu.outputs[0], I["Normal"])
    I["Metallic"].default_value = 1.0 if steel or gold else 0.0; I["Roughness"].default_value = .30 if steel or gold else (.55 if wood else (.58 if pale else .42))
    if not (steel or gold or wood): I["Subsurface Weight"].default_value = .10; I["Subsurface Scale"].default_value = .08; I["Coat Weight"].default_value = .10; I["Coat Roughness"].default_value = .30
    if back: I["Metallic"].default_value = 0; I["Roughness"].default_value = .62; I["Coat Weight"].default_value = 0; I["Subsurface Weight"].default_value = 0
    return m
def backdrop(c):
    """Dark and smoky, with a breath of colour behind the thing itself, so that the thing is what you see"""
    m = bpy.data.materials.new("back"); m.use_nodes = True; T = m.node_tree; N, K = T.nodes, T.links; I = next(n for n in N if n.type == "BSDF_PRINCIPLED").inputs; tc = N.new("ShaderNodeTexCoord"); ln = N.new("ShaderNodeVectorMath"); ln.operation = "LENGTH"; cr = N.new("ShaderNodeValToRGB"); K.new(tc.outputs["Object"], ln.inputs[0]); sm = N.new("ShaderNodeTexNoise"); sm.inputs["Scale"].default_value = 1.6; sm.inputs["Detail"].default_value = 8; K.new(tc.outputs["Object"], sm.inputs["Vector"]); ad = N.new("ShaderNodeMath"); ad.operation = "MULTIPLY_ADD"; K.new(sm.outputs[0], ad.inputs[0]); ad.inputs[1].default_value = .7; K.new(ln.outputs["Value"], ad.inputs[2]); sb = N.new("ShaderNodeMath"); sb.operation = "SUBTRACT"; K.new(ad.outputs[0], sb.inputs[0]); sb.inputs[1].default_value = .35; K.new(sb.outputs[0], cr.inputs[0])
    e = cr.color_ramp.elements; e[0].position = .10; e[0].color = (*[v * .42 + .012 for v in lin(c)], 1); e[1].position = 1.0; e[1].color = (.002, .003, .007, 1); k = cr.color_ramp.elements.new(.58); k.color = (*[v * .12 + w for v, w in zip(lin(c), (.003, .005, .012))], 1)
    K.new(cr.outputs[0], I["Base Color"]); K.new(cr.outputs[0], I["Emission Color"]); I["Emission Strength"].default_value = .75; I["Roughness"].default_value = .9; I["Specular IOR Level"].default_value = 0; return m
def body(d, z, g, off):
    """Points outside the shape but next to it are pulled onto its edge, so that the outline is smooth"""
    n = d.shape[0]; q = np.linspace(-1, 1, n); X, Y = np.meshgrid(q, q[::-1]); ins = d < 0; near = ins.copy()
    for a in (np.roll(ins, 1, 0), np.roll(ins, -1, 0), np.roll(ins, 1, 1), np.roll(ins, -1, 1), np.roll(np.roll(ins, 1, 0), 1, 1), np.roll(np.roll(ins, 1, 0), -1, 1), np.roll(np.roll(ins, -1, 0), 1, 1), np.roll(np.roll(ins, -1, 0), -1, 1)): near |= a
    k = np.where(ins, 0, np.clip(d, 0, .03)); X = X - g[..., 0] * k; Y = Y - g[..., 1] * k; Z = np.where(ins, z, off); idx = np.full((n, n), -1); idx[near] = np.arange(near.sum()); m = near.sum()
    a, b, c, e = idx[:-1, :-1], idx[1:, :-1], idx[1:, 1:], idx[:-1, 1:]; ok = (a >= 0) & (b >= 0) & (c >= 0) & (e >= 0) & (ins[:-1, :-1] | ins[1:, :-1] | ins[1:, 1:] | ins[:-1, 1:]); F = np.stack([a[ok], b[ok], c[ok], e[ok]], 1)
    top = np.stack([X[near], Y[near], Z[near]], 1); low = top.copy(); low[:, 2] = off - np.maximum(0, Z[near] - off) * .5; V = np.r_[top, low]; return V, np.r_[F, F[:, ::-1] + m]
def add(V, F, m):
    me = bpy.data.meshes.new("b"); me.from_pydata(V.tolist(), [], F.tolist()); me.polygons.foreach_set("use_smooth", np.ones(len(F), bool)); uv = me.uv_layers.new(); li = np.empty(len(me.loops), int); me.loops.foreach_get("vertex_index", li); uv.data.foreach_set("uv", (V[li, :2] * .5 + .5).astype("f4").ravel()); me.materials.append(m); o = bpy.data.objects.new("b", me); sc.collection.objects.link(o); return o
def light(loc, size, power, c, look=(0, 0, .1)):
    L = bpy.data.lights.new("l", "AREA"); L.size = size; L.energy = power; L.color = c; o = bpy.data.objects.new("l", L); o.location = loc; o.rotation_euler = (__import__("mathutils").Vector(look) - o.location).to_track_quat("-Z", "Y").to_euler(); sc.collection.objects.link(o)
W = bpy.data.worlds.new("w"); sc.world = W; W.use_nodes = True; T = W.node_tree; bg = next(n for n in T.nodes if n.type == "BACKGROUND"); gr = T.nodes.new("ShaderNodeTexGradient"); tc = T.nodes.new("ShaderNodeTexCoord"); mp = T.nodes.new("ShaderNodeMapping"); mp.inputs["Rotation"].default_value = (0, 0, .9); cr = T.nodes.new("ShaderNodeValToRGB")
T.links.new(tc.outputs["Generated"], mp.inputs[0]); T.links.new(mp.outputs[0], gr.inputs[0]); T.links.new(gr.outputs[0], cr.inputs[0]); T.links.new(cr.outputs[0], bg.inputs[0]); cr.color_ramp.elements[0].color = (.20, .30, .52, 1); cr.color_ramp.elements[1].color = (1, .86, .68, 1); bg.inputs[1].default_value = .24
light((-1.5, 1.9, 2.7), .7, 165, (1, .88, .70), (-.05, .05, .1)); light((2.6, -1.5, 1.1), 1.2, 62, (.35, .60, 1)); light((1.8, 2.6, .55), .6, 105, (1, .70, .38))
cam = bpy.data.cameras.new("c"); co = bpy.data.objects.new("c", cam); sc.collection.objects.link(co); sc.camera = co; cam.lens = 85; tilt = math.radians(14); co.location = (0, -math.sin(tilt) * 5.5, math.cos(tilt) * 5.5 + .12); co.rotation_euler = (tilt, 0, 0); cam.sensor_width = 85 * 1.86 / 5.5
keep = set(bpy.data.objects)
for n, f in enumerate(sorted(glob.glob(SRC + "/*.npz"))):
    if n % OF != PART: continue
    D = np.load(f); key = os.path.basename(f)[:-4]; KEY = str(D["name"]); tint = TINT.get(key, [.30, .22, .18])
    for i in range(int(D["n"])):
        t = D[f"t{i}"]; V, F = body(D[f"d{i}"], D[f"z{i}"], D[f"g{i}"], float(D[f"o{i}"])); add(V, F, mat(tuple(D[f"c{i}"]), image("t", t) if t.size else None))
    q = 4.0; add(np.array([[-q, -q, -.16], [q, -q, -.16], [q, q, -.16], [-q, q, -.16]]), np.array([[0, 1, 2, 3]]), backdrop(tint))
    g = D["glow"]
    if g[..., 3].max() > .05:
        m = bpy.data.materials.new("g"); m.use_nodes = True; T = m.node_tree; T.nodes.clear(); im = T.nodes.new("ShaderNodeTexImage"); im.image = image("g", g); em = T.nodes.new("ShaderNodeEmission"); em.inputs[1].default_value = 1.6; tr = T.nodes.new("ShaderNodeBsdfTransparent"); mx = T.nodes.new("ShaderNodeMixShader"); ot = T.nodes.new("ShaderNodeOutputMaterial")
        T.links.new(im.outputs[0], em.inputs[0]); T.links.new(im.outputs[1], mx.inputs[0]); T.links.new(tr.outputs[0], mx.inputs[1]); T.links.new(em.outputs[0], mx.inputs[2]); T.links.new(mx.outputs[0], ot.inputs[0]); add(np.array([[-1, -1, .02], [1, -1, .02], [1, 1, .02], [-1, 1, .02]], float), np.array([[0, 1, 2, 3]]), m)
    sc.render.filepath = f"{SRC}/{key}.png"; bpy.ops.render.render(write_still=True)
    for o in set(bpy.data.objects) - keep: bpy.data.objects.remove(o)
    bpy.data.orphans_purge(do_recursive=True)
