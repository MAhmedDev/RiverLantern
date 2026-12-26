extends SceneTree
## Looks for surfaces of the city that lie in the same plane, on top of each other, in different colours: the graphics card cannot decide
## which one is in front, and they flicker as the camera moves. Usage: godot --headless --path . -s tools/overlap_test.gd [-- list=20] [town=iquitos]
const NEAR := 0.004          # closer together than this (metres) is the same plane
const SEEN := 0.01           # square metres of overlap that are worth a word
const MOST := 5.0            # all of them together: a few slivers where two houses happen to meet
const PATCH := 0.25          # and the largest

func _init() -> void:
	var list := 12
	var town := "naples"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("list="):
			list = int(a.substr(5))
		if a.begins_with("town="):
			town = a.substr(5)
	var s := Scenery.new()
	s.map = GameMap.new(town)
	s.places = Landmarks.new()
	s.places.plan(s.map)
	s._sculpt()
	var c := Dress.city(town)
	c._lay(s)
	var cells := {}              # plane and place -> triangles there
	var many := 0
	var found := []
	var total := 0.0
	for key: Vector3i in c.bufs:
		var b: City.Buf = c.bufs[key]
		for i in range(0, b.i.size(), 3):
			var k := b.i[i]
			var kind := int(b.a[k * 4]) % City.OVERHEAD
			if kind == City.LEAF:
				continue
			var p0 := b.v[k]
			var p1 := b.v[b.i[i + 1]]
			var p2 := b.v[b.i[i + 2]]
			var x := (p1 - p0).cross(p2 - p0)
			if x.length() < SEEN:
				continue
			many += 1
			var n := b.n[k]
			if n.y < -0.5:
				continue                     # undersides: the camera looks down
			var side := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
			var up := side.cross(n)
			var d := n.dot(p0)
			var flat := PackedVector2Array([Vector2(side.dot(p0), up.dot(p0)), Vector2(side.dot(p1), up.dot(p1)), Vector2(side.dot(p2), up.dot(p2))])
			var box := Rect2(flat[0], Vector2.ZERO).expand(flat[1]).expand(flat[2])
			var me := [flat, box, d, b.c[k], kind, (p0 + p1 + p2) / 3.0, n]
			var dir := Vector3i((n * 50.0).round())
			var met := {}
			for gx in range(floori(box.position.x / 2.0), floori(box.end.x / 2.0) + 1):
				for gy in range(floori(box.position.y / 2.0), floori(box.end.y / 2.0) + 1):
					for gd in range(floori((d - NEAR) / 0.05), floori((d + NEAR) / 0.05) + 1):
						var at := [dir, gx, gy, gd]
						if not cells.has(at):
							cells[at] = []
						for o: Array in cells[at]:
							if absf(o[2] - d) > NEAR or met.has(o[5]) or not box.intersects(o[1]):
								continue
							met[o[5]] = true
							var differ: float = absf(o[3].r - me[3].r) + absf(o[3].g - me[3].g) + absf(o[3].b - me[3].b)
							if differ < 0.06 and o[4] == kind and (kind == City.PLAIN or kind == City.STEEL):
								continue
							var area := 0.0
							for piece in Geometry2D.intersect_polygons(flat, o[0]):
								for j in range(1, piece.size() - 1):
									area += absf((piece[j] - piece[0]).cross(piece[j + 1] - piece[0])) * 0.5
							if area > SEEN:
								total += area
								found.append([area, me[5], o[4], kind, n, absf(o[2] - d)])
						cells[at].append(me)
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var kinds := {}
	for f: Array in found:
		var name_ := "%d + %d, facing %s" % [f[2], f[3], "up" if f[4].y > 0.9 else ("sideways" if absf(f[4].y) < 0.1 else "aslant")]
		kinds[name_] = [kinds.get(name_, [0, 0.0])[0] + 1, kinds.get(name_, [0, 0.0])[1] + f[0]]
	for f in found.slice(0, list):
		print("OVERLAP %.2f m2 at %.1f,%.1f height %.2f, kinds %d and %d, %.1f mm apart, facing %s" % [f[0], f[1].x, f[1].z, f[1].y, f[2], f[3], f[5] * 1000.0, f[4].snappedf(0.01)])
	for k: String in kinds:
		print("KIND ", k, ": ", kinds[k][0], " places, %.1f m2" % kinds[k][1])
	var good: bool = many > (200000 if town == "naples" else 50000) and total < MOST and (found.is_empty() or found[0][0] < PATCH)
	print("%s  no surfaces fight in %d triangles: %d overlaps, %.1f m2" % ["PASS" if good else "FAIL", many, found.size(), total])
	s.places.free()
	s.free()
	quit(0 if good else 1)
