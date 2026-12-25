extends SceneTree
## Plays short matches without a screen and prints the front page each of them would get.
## godot --headless --path . -s tools/look_paper.gd -- [seed=1] [n=2] [quick=0: full-length matches]
const Sim := preload("res://tools/sim_match.gd")

func _init() -> void:
	var o := {"seed": 1, "n": 2, "quick": 1}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			o[kv[0]] = int(kv[1])
	var map := GameMap.new()
	for i: int in o.n:
		var w: World = Sim.setup(map, int(o.seed) + i, ["hard", "hard"])
		if o.quick:
			w.hurry()
		var paper := Gazette.new()
		while w.winner < 0 and w.t < 2700.0:
			w.step()
			paper.listen(w)
			w.events.clear()
		var p := paper.write(w)
		print("\n== seed %d, %s, %d looks at the purses\n%s\n%s\n%s\n(%s)" % [int(o.seed) + i, Gazette.clock(w.t), paper.purse.size(), p.head, p.sub, p.lead, p.caption])
		for s: Array in p.stories:
			print("* %s: %s" % s)
		print("- ", p.ad)
		w.dispose()
	quit()
