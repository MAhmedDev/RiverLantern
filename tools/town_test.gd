extends SceneTree
## Checks every city's layout: each place can be reached and stood on, boats stay on water, ovens leave the road open, both halves are alike.
## godot --headless --path . -s tools/town_test.gd [-- town=iquitos pic=out.png]
## Prints PASS or FAIL per city, and the ways to walk in seconds. pic= draws the plan, 8 pixels to the metre.
var bad: Array[String] = []

func _init() -> void:
	var o := {"town": "", "pic": ""}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			o[kv[0]] = kv[1]
	for town: String in Towns.ORDER:
		if o.town and o.town != town:
			continue
		bad.clear()
		check(town)
		if o.pic:
			picture(town, o.pic)
		for b in bad:
			print("     ", b)
		print("%s %s: the layout%s" % ["FAIL" if bad else "PASS", town, " has %d faults" % bad.size() if bad else ""])
	quit()

func stand(m: GameMap, what: String, p: Vector2, r := 0.6) -> void:
	if not m.walkable(p) or m.room(p) < r:
		bad.append("%s at %s: no room (%.1f)" % [what, p, m.room(p)])

func check(town: String) -> void:
	var m := GameMap.new(town)
	var w := World.new(1, m)
	# all in one piece, and the halves alike
	var seen := {m.cell(m.fountain[0]): true}
	var todo: Array[int] = [m.cell(m.fountain[0])]
	while todo:
		var i: int = todo.pop_back()
		for o: int in [1, -1, GameMap.W, -GameMap.W]:
			if m.walk[i + o] == 1 and not seen.has(i + o):
				seen[i + o] = true
				todo.append(i + o)
	var open := 0
	for i in m.walk.size():
		open += m.walk[i]
		@warning_ignore("integer_division")
		var j := i / GameMap.W * GameMap.W + GameMap.W - 1 - i % GameMap.W
		if m.walk[i] != m.walk[j] or m.deep[i] != m.deep[j] or (m.reeds[i] > 0) != (m.reeds[j] > 0):
			bad.append("the halves differ at %s" % GameMap._middle(i))
			break
	if open != seen.size():
		bad.append("%d cells cannot be reached" % (open - seen.size()))
	for l in 3:
		for i in m.lanes[l].size() - 1:
			if not m.walk_line(m.lanes[l][i], m.lanes[l][i + 1]):
				bad.append("lane %d is blocked after %s" % [l, m.lanes[l][i]])
	for s in w.structures:
		stand(m, "%s %s" % [s.key, s.name], s.pos)
	for i in m.camps_west.size():
		stand(m, "camp %d" % i, m.camps_west[i], 2.5)
	stand(m, "siren", m.siren_pit, 4.0)
	stand(m, "mountain", m.mountain_pit, 4.0)
	for p: Vector2 in m.cafes: stand(m, "cafe", p, 1.85)
	for p: Vector2 in m.lotto_spots: stand(m, "lottery", p, 2.5)
	for p: Vector2 in m.order_spots:
		stand(m, "order", p, 0.8)
		if m.water[m.cell(p + Vector2(0, -2.9))] == 0:
			bad.append("the boat of the order at %s lies on land" % p)
	for p: Vector2 in m.coat_spots: stand(m, "coat", p, 0.25)
	for i in m.reeds_west.size():
		var n := 0
		for c in m.reeds: n += int(c == m.reeds_mid.size() + 1 + i * 2)
		if n < 4: bad.append("hiding place %s covers only %d cells" % [m.reeds_west[i], n])
	for i in m.reeds_mid.size():
		var n := 0
		for c in m.reeds: n += int(c == i + 1)
		if n < 10: bad.append("hiding place %s covers only %d cells" % [m.reeds_mid[i], n])
	for l in m.taxi_ways.size():
		for p in m.taxi_ways[l].get_baked_points():
			if m.water[m.cell(p)] == 0 and m.deep[m.cell(p)] == 0 and p.distance_to(m.taxi_ways[l].sample_baked(0.0)) > 1.5:
				bad.append("boat %d runs aground at %s" % [l, p])
				break
		var home := m.taxi_ways[l].sample_baked(0.0)
		if m.settle(home).distance_to(home) > World.TAXI_R - 0.4: bad.append("boat %d cannot be reached" % l)
		for to: Vector2 in m.lotto_spots + [m.siren_pit, m.mountain_pit, m.fountain[0], m.fountain[1]]:
			if m.sail(l, home, to).way.is_empty(): bad.append("boat %d finds no way towards %s" % [l, to])
	for p in m.shortcuts[0].get_baked_points():
		if p.y > 14.0 and p.y < 84.0 and not m.walkable(p):
			bad.append("traffic hits a wall at %s" % p)
			break
	for pair: Array in m.basket_houses:
		for side in 2:
			var p: Vector2 = pair[side] + Vector2(0, 1.45)
			if m.settle(p).distance_to(p) > World.BASKET_R - 0.4: bad.append("basket at %s hangs out of reach" % pair[side])
	# how long the ways are, at the usual speed
	var from := m.fountain[0]
	var line := "%-9s lanes %s m, open ground %d, water %d | seconds from the fountain:" % [town, m.lane_len, open, m.deep.count(1)]
	for t: Array in [["top", m.lotto_spots[0]], ["mid", m.lotto_spots[1]], ["bottom", m.lotto_spots[2]], ["siren", m.siren_pit], ["mountain", m.mountain_pit]]:
		line += " %s %.0f" % [t[0], m.toil(from, m.find_path(0, from, t[1])) / 3.4]
	line += " | mid to top %.0f, to bottom %.0f" % [m.toil(m.lotto_spots[1], m.find_path(0, m.lotto_spots[1], m.lotto_spots[0])) / 3.4, m.toil(m.lotto_spots[1], m.find_path(0, m.lotto_spots[1], m.lotto_spots[2])) / 3.4]
	print(line)
	w.dispose()

func picture(town: String, to: String) -> void:
	const K := 8
	var m := GameMap.new(town)
	var w := World.new(1, m)
	var img := Image.create_empty(GameMap.W * K, GameMap.H * K, false, Image.FORMAT_RGB8)
	for y in GameMap.H * K:
		for x in GameMap.W * K:
			var p := Vector2(x + 0.5, y + 0.5) / K
			var i := m.cell(p)
			var c := Color(0.16, 0.17, 0.16)
			if m.walk[i]:
				c = Color(0.62, 0.52, 0.40) if m.road[i] else Color(0.45, 0.44, 0.36)
				if m.water[i]: c = Color(0.28, 0.52, 0.60)
				if m.deep[i]: c = Color(0.16, 0.38, 0.55)
				if m.reeds[i]: c = c.lerp(Color(0.2, 0.8, 0.2), 0.5)
			elif m.water[i]: c = Color(0.10, 0.20, 0.30)
			img.set_pixel(x, y, c)
	var dot := func(p: Vector2, r: float, c: Color) -> void:
		for y in range(int((p.y - r) * K), int((p.y + r) * K)):
			for x in range(int((p.x - r) * K), int((p.x + r) * K)):
				if x >= 0 and y >= 0 and x < GameMap.W * K and y < GameMap.H * K and Vector2(x, y).distance_to(p * K) < r * K:
					img.set_pixel(x, y, c)
	for l in m.taxi_ways:
		for p in l.get_baked_points(): dot.call(p, 0.2, Color.YELLOW)
	for l in m.shortcuts:
		for p in l.get_baked_points(): dot.call(p, 0.15, Color(1, 0.4, 0.8))
	for l in m.lanes:
		for i in 200: dot.call(m.lane_point(m.lanes.find(l), i * 0.9), 0.12, Color.WHITE)
	for s in w.structures: dot.call(s.pos, s.radius, Color(0.2, 0.6, 1.0) if s.team == 0 else Color(1.0, 0.35, 0.2))
	for c in w.camps: dot.call(c.pos, 1.8 if c.side == 2 else 1.0, Color(0.8, 0.3, 0.9))
	for p: Vector2 in m.cafes: dot.call(p, 0.9, Color(0.4, 0.2, 0.1))
	for p: Vector2 in m.lotto_spots: dot.call(p, 0.6, Color.GOLD)
	for p: Vector2 in m.order_spots: dot.call(p, 0.6, Color.ORANGE)
	for p: Vector2 in m.coat_spots: dot.call(p, 0.6, Color.BLACK)
	img.save_png(to.replace("%", town))
	w.dispose()
