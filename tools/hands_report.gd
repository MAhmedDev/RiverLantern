extends SceneTree
## How well bots use their hands in a whole match, by difficulty.
## godot --headless --path . -s tools/hands_report.gd -- [seed=1] [n=2] [dawn=hard] [dusk=normal] [w0={}] [w1={}]
##
##   landed   share of shots and areas aimed at a hero that hit a hero
##   broken   share of swings at heroes that were lost by moving or casting too early
##   steps    quicksteps per swing at a hero
##   tricks   combinations that came off, per minute, whole team
const Match := preload("res://tools/sim_match.gd")

func _init() -> void:
	var o := {"seed": "1", "n": "2", "dawn": "hard", "dusk": "normal", "w0": "{}", "w1": "{}"}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			o[kv[0]] = kv[1]
	var map := GameMap.new()
	var levels := [o.dawn, o.dusk]
	var sum := [{}, {}]
	var minutes := 0.0
	for i in int(o.n):
		var w := Match.setup(map, int(o.seed) + i, levels, [JSON.parse_string(o.w0), JSON.parse_string(o.w1)])
		var aimed: Dictionary = {}          # hero and slot -> when it was thrown at a hero
		while w.winner < 0 and w.t < 2700.0:
			w.step()
			for e in w.events:
				_count(w, e, sum, aimed)
			w.events.clear()
		minutes += w.t / 60.0
		w.dispose()
	for team in 2:
		var s: Dictionary = sum[team]
		var n := func(k: String) -> float: return float(s.get(k, 0))
		print("HANDS %-7s landed %.2f of %d   broken %.3f of %d swings   steps %.2f per swing   tricks %.2f a minute" % [levels[team], n.call("hit") / maxf(1.0, n.call("aimed")), n.call("aimed"), n.call("broke") / maxf(1.0, n.call("swing")), n.call("swing"), n.call("step") / maxf(1.0, n.call("swing")), n.call("trick") / minutes])
	quit()

func _count(w: World, e: Dictionary, sum: Array, aimed: Dictionary) -> void:
	if not e.get("u") or e.u.kind != Unit.Kind.HERO:
		return
	var s: Dictionary = sum[e.u.team]
	var add := func(k: String) -> void: s[k] = int(s.get(k, 0)) + 1
	match e.t:
		"cast":
			if e.slot < 4 and e.u.ability(e.slot).kind in ["line", "blast"]:
				for h in w.enemies_of(e.u.team, e.aim, 2.5):
					add.call("aimed")
					aimed[[e.u.id, e.slot]] = w.t
					break
		"dmg":
			var k := [e.u.id, e.slot]
			if e.v.kind == Unit.Kind.HERO and aimed.has(k):
				if w.t - float(aimed[k]) < 3.0:
					add.call("hit")
				aimed.erase(k)
		"attack":
			if e.v.kind == Unit.Kind.HERO:
				add.call("swing")
				s["last%d" % e.u.id] = w.t
		"broke":
			if w.t - float(s.get("last%d" % e.u.id, -9.0)) < 0.4:
				add.call("broke")
		"step":
			if w.t - float(s.get("last%d" % e.u.id, -9.0)) < 0.7:
				add.call("step")
		"trick", "refract":
			add.call("trick")
