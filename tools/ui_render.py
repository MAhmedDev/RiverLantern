"""blender -b --factory-startup -P tools/ui_render.py -- <folder from ui_shapes.py> : one picture per part, seen straight from above, lit from the upper left"""
import bpy, sys, glob, math
import numpy as np
SRC = sys.argv[sys.argv.index("--") + 1]; U = 100.0
bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; sc.render.engine = "CYCLES"
try: pr = bpy.context.preferences.addons["cycles"].preferences; pr.compute_device_type = "CUDA"; pr.get_devices(); [setattr(d, "use", d.type == "CUDA") for d in pr.devices]; sc.cycles.device = "GPU"
except Exception as e: print("processor only:", e)
sc.cycles.samples = 96; sc.cycles.use_denoising = True; sc.cycles.max_bounces = 5; sc.render.film_transparent = True; sc.render.image_settings.color_mode = "RGBA"; sc.view_settings.view_transform = "Khronos PBR Neutral"; sc.view_settings.exposure = .1
lin = lambda c: tuple(((np.asarray(c, float) + .055) / 1.055) ** 2.4)
#        metal rough coat noise-amount bump scale
KIND = {"wood": (0, .42, .35, .42, .35, (1.2, 14, 4)), "brass": (1, .26, 0, .10, .10, (4, 4, 4)), "tile": (0, .16, .7, .07, .10, (3, 3, 3)), "enamel": (0, .22, .8, .14, .10, (3, 3, 3)), "paint": (0, .9, 0, .12, .06, (5, 5, 5)), "marble": (0, .22, .5, .06, .05, (3, 3, 3)), "stone": (0, .75, 0, .28, .5, (7, 7, 7)), "cloth": (0, .8, 0, .10, .25, (30, 30, 30))}
def mat(kind, c, tex):
    me, ro, co, am, bu, sca = KIND[kind]; m = bpy.data.materials.new(kind); m.use_nodes = True; T = m.node_tree; N, K = T.nodes, T.links; I = next(n for n in N if n.type == "BSDF_PRINCIPLED").inputs; tc = N.new("ShaderNodeTexCoord"); mp = N.new("ShaderNodeMapping"); mp.inputs["Scale"].default_value = sca; g = N.new("ShaderNodeTexNoise"); g.inputs["Detail"].default_value = 7; K.new(tc.outputs["Object"], mp.inputs[0]); K.new(mp.outputs[0], g.inputs["Vector"])
    if tex is not None: b = N.new("ShaderNodeTexImage"); b.image = tex; K.new(tc.outputs["UV"], b.inputs[0]); src = b.outputs[0]
    else: b = N.new("ShaderNodeRGB"); b.outputs[0].default_value = (*lin(c), 1); src = b.outputs[0]
    h = N.new("ShaderNodeHueSaturation"); r = N.new("ShaderNodeMapRange"); r.inputs[1].default_value = .3; r.inputs[2].default_value = .7; r.inputs[3].default_value = 1 - am; r.inputs[4].default_value = 1 + am * .7; K.new(g.outputs[0], r.inputs[0]); K.new(r.outputs[0], h.inputs["Value"]); K.new(src, h.inputs["Color"]); K.new(h.outputs[0], I["Base Color"])
    B = N.new("ShaderNodeBump"); B.inputs["Strength"].default_value = bu; B.inputs["Distance"].default_value = .015; K.new(g.outputs[0], B.inputs["Height"]); K.new(B.outputs[0], I["Normal"]); I["Metallic"].default_value = me; I["Roughness"].default_value = ro; I["Coat Weight"].default_value = co; I["Coat Roughness"].default_value = .1; I["Specular IOR Level"].default_value = 0 if kind == "paint" else .5; return m
def add(d, z, g, off, m):
    H, W = d.shape; Y, X = np.mgrid[0:H, 0:W].astype("f4"); ins = d < 0; near = ins.copy()
    for a, b in ((0, 1), (0, -1), (1, 0), (-1, 0), (1, 1), (1, -1), (-1, 1), (-1, -1)): near |= np.roll(ins, (a, b), (0, 1))
    k = np.where(ins, 0, np.clip(d, 0, 1.5)) * 2; X = X - g[..., 0] * k; Y = Y - g[..., 1] * k; Z = np.where(ins, z, off); idx = np.full((H, W), -1); n = int(near.sum()); idx[near] = np.arange(n); q = 2 * U
    a, b, c, e = idx[1:, :-1], idx[1:, 1:], idx[:-1, 1:], idx[:-1, :-1]; ok = (a >= 0) & (b >= 0) & (c >= 0) & (e >= 0) & (ins[1:, :-1] | ins[1:, 1:] | ins[:-1, 1:] | ins[:-1, :-1]); F = np.stack([a[ok], b[ok], c[ok], e[ok]], 1).astype("i4")
    V = np.stack([(X[near] - W / 2 + .5) / q, -(Y[near] - H / 2 + .5) / q, Z[near] / U], 1).astype("f4"); me = bpy.data.meshes.new("b"); me.vertices.add(n); me.vertices.foreach_set("co", V.ravel()); me.loops.add(F.size); me.loops.foreach_set("vertex_index", F.ravel()); me.polygons.add(len(F)); me.polygons.foreach_set("loop_start", np.arange(0, F.size, 4, dtype="i4")); me.update(calc_edges=True); me.polygons.foreach_set("use_smooth", np.ones(len(F), bool))
    uv = me.uv_layers.new(); P = np.stack([(X[near] + .5) / W, 1 - (Y[near] + .5) / H], 1).astype("f4"); uv.data.foreach_set("uv", P[F.ravel()].ravel()); me.materials.append(m); me.validate(); o = bpy.data.objects.new("b", me); sc.collection.objects.link(o)
def sun(rot, power, c, ang): L = bpy.data.lights.new("s", "SUN"); L.energy = power; L.color = c; L.angle = math.radians(ang); o = bpy.data.objects.new("s", L); o.rotation_euler = tuple(math.radians(a) for a in rot); sc.collection.objects.link(o)
sun((-38, -34, 0), 3.0, (1, .91, .78), 14); sun((50, 40, 0), .7, (.55, .70, 1), 30)
W = bpy.data.worlds.new("w"); sc.world = W; W.use_nodes = True; T = W.node_tree; bg = next(n for n in T.nodes if n.type == "BACKGROUND"); gr = T.nodes.new("ShaderNodeTexGradient"); tc = T.nodes.new("ShaderNodeTexCoord"); mp = T.nodes.new("ShaderNodeMapping"); mp.inputs["Rotation"].default_value = (0, 0, .8); cr = T.nodes.new("ShaderNodeValToRGB"); T.links.new(tc.outputs["Generated"], mp.inputs[0]); T.links.new(mp.outputs[0], gr.inputs[0]); T.links.new(gr.outputs[0], cr.inputs[0]); T.links.new(cr.outputs[0], bg.inputs[0])
cr.color_ramp.elements[0].color = (1, .78, .50, 1); cr.color_ramp.elements[1].color = (.05, .09, .18, 1); bg.inputs[1].default_value = .8
cam = bpy.data.cameras.new("c"); cam.type = "ORTHO"; co = bpy.data.objects.new("c", cam); co.location = (0, 0, 5); sc.collection.objects.link(co); sc.camera = co; keep = set(bpy.data.objects)
for f in sorted(glob.glob(SRC + "/*.npz")):
    D = np.load(f); H, W_ = D["d0"].shape
    for i in range(int(D["n"])):
        t = D[f"t{i}"]; im = None
        if t.size: im = bpy.data.images.new("t", W_, H, float_buffer=False); im.pixels.foreach_set(np.dstack([t, np.ones((H, W_), "f4")])[::-1].astype("f4").ravel()); im.pack()
        add(D[f"d{i}"], D[f"z{i}"], D[f"g{i}"], float(D[f"o{i}"]), mat(str(D[f"k{i}"]), tuple(D[f"c{i}"]), im))
    sc.render.resolution_x, sc.render.resolution_y = W_, H; cam.ortho_scale = max(W_, H) / 2 / U; sc.render.filepath = f[:-4] + ".png"; bpy.ops.render.render(write_still=True)
    for o in set(bpy.data.objects) - keep: bpy.data.objects.remove(o)
    bpy.data.orphans_purge(do_recursive=True)
