extends SceneTree
## Lists every solid-looking thing of the scenery that stands where a hero can walk, between shin and shoulder height.
## Washing on the lines (a place to hide) and the low walls of the bridges (stepped over) are meant to be there and left out.
## A city can be named at the end: -- iquitos. Needs a screen: tools/screen.sh godot --path . --resolution 320x180 --audio-driver Dummy -s tools/look_props.gd
var hit := {}
var sc: Node
var map: GameMap
func _initialize() -> void:
	var main: Node = load("res://view/main.tscn").instantiate()
	main.opts = {"seed": "4", "auto": "1", "town": (OS.get_cmdline_user_args() + PackedStringArray(["naples"]))[0]}
	root.add_child(main)
	for i in 3: await process_frame
	if main.menu != null or main.match_view == null: main.start(true)
	for i in 5: await process_frame
	sc = main.match_view.scenery
	map = main.match_view.world.map
	var seen := 0
	for n in sc.find_children("*", "GeometryInstance3D", true, false):
		var name_ := "%s/%s" % [n.get_parent().name, n.name]
		if n is MeshInstance3D and n.mesh:
			seen += 1
			_mesh(n.mesh, [n.global_transform], name_)
		elif n is MultiMeshInstance3D and n.multimesh and n.multimesh.mesh:
			seen += 1
			var ts := []
			for i in n.multimesh.instance_count: ts.append(n.global_transform * n.multimesh.get_instance_transform(i))
			_mesh(n.multimesh.mesh, ts, name_)
	# groups of neighbouring cells
	var left := hit.duplicate()
	var out := []
	while not left.is_empty():
		var q := [left.keys()[0]]
		var who := {}
		var cells := []
		left.erase(q[0])
		while not q.is_empty():
			var c: Vector2i = q.pop_back()
			cells.append(c)
			for k in hit[c]: who[k] = who.get(k, 0) + 1
			for dx in range(-2, 3):
				for dy in range(-2, 3):
					var d := c + Vector2i(dx, dy)
					if left.has(d):
						left.erase(d); q.append(d)
		var mid := Vector2.ZERO
		for c: Vector2i in cells: mid += (Vector2(c) + Vector2(0.5, 0.5)) * 0.25 / cells.size()
		out.append([cells.size(), mid, who])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	print("PROPS meshes ", seen, " spots ", out.size())
	out = out.filter(func(o: Array) -> bool: return o[0] >= 6)      # a leaf or a twig over the edge does not matter
	print("PROPS good" if out.is_empty() else "PROPS %d in the way" % out.size())
	for o in out: print("PROPS ", o[0], " cells at ", o[1].snappedf(0.1), " room ", snappedf(map.room(o[1]), 0.1), " ", o[2])
	quit()
func _mesh(m: Mesh, ts: Array, who: String) -> void:
	for s in m.get_surface_count():
		var a := m.surface_get_arrays(s)
		if a.is_empty() or a[0] == null: print("PROPS no data ", who); continue
		var v: PackedVector3Array = a[0]
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
		for t: Transform3D in ts:
			var w := t * v
			for i in range(0, ix.size() - 2, 3):
				var p := w[ix[i]]; var q := w[ix[i + 1]]; var r := w[ix[i + 2]]
				var hi := maxf(p.y, maxf(q.y, r.y)); var lo := minf(p.y, minf(q.y, r.y))
				if hi < 0.3 or lo > 2.0: continue
				var n := clampi(ceili(maxf(p.distance_to(q), maxf(q.distance_to(r), r.distance_to(p))) / 0.25), 1, 40)
				for j in n + 1:
					for k in n + 1 - j:
						var x := (p * j + q * k + r * (n - j - k)) / n
						var c := Vector2(x.x, x.z)
						if c.x < 1 or c.y < 1 or c.x > 159 or c.y > 99 or map.room(c) < 0.45: continue
						var h: float = x.y - sc.height_at(c)
						if h < 0.45 or h > 1.4: continue
						if map.reed_at(c) > 0 or _meant(c): continue
						var g := Vector2i(c / 0.25)
						if not hit.has(g): hit[g] = {}
						hit[g][who] = 1

func _meant(c: Vector2) -> bool:
	for b: Array in map.bridges:
		var q: Vector2 = c - b[0]
		if absf(q.dot(b[1].orthogonal())) < 6.2 and absf(absf(q.dot(b[1])) - 3.0) < 0.6: return true
	for d: Vector2 in [Vector2(0.8, 0), Vector2(-0.8, 0), Vector2(0, 0.8), Vector2(0, -0.8)]:
		if map.reed_at(c + d) > 0: return true          # the ends of the washing lines
	return false
