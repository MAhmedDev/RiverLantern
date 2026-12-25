extends SceneTree
## Shows what each laner was doing whenever an enemy minion died in their lane, to find lost farm.
## godot --headless --path . -s tools/farm_report.gd -- seed=1 level=hard minutes=10
func _init() -> void:
	var o := {"seed": "1", "level": "hard", "minutes": "10"}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		o[kv[0]] = kv[1]
	var runner := load("res://tools/sim_match.gd")
	var w: World = runner.setup(GameMap.new(), int(o.seed), [o.level, o.level])
	var tally := {}
	var total := {}
	var swings := {}
	var pending := []
	var spent := {}
	var wasted := {}
	var deaths := {}
	while w.t < float(o.minutes) * 60.0 and w.winner < 0:
		w.step()
		for e in w.events:
			if e.t == "attack" and e.u.kind == Unit.Kind.HERO and e.u.role in ["steps", "mid", "carry"]:
				for b: Bot in w.brains[e.u.team].bots:
					if b.me == e.u:
						spent[e.u.id] = [b.why + (" minion" if e.v.kind == Unit.Kind.MINION else " hero" if e.v.kind == Unit.Kind.HERO else " other"), w.t]
						pending.append([w.t + 0.9, b.me.key, b.why + (" (minion)" if e.v.kind == Unit.Kind.MINION else " (hero)" if e.v.kind == Unit.Kind.HERO else " (other)"), e.v, b.me.cs])
		while not pending.is_empty() and w.t >= pending[0][0]:
			var q: Array = pending.pop_front()
			var tag: String = q[2] + (": target died" if not q[3].alive else ": survived with %s" % ("under 1 hit" if q[3].hp < 70 else "more"))
			swings[tag] = int(swings.get(tag, 0)) + 1
		var gold_by := {}
		for e in w.events:
			if e.t == "gold":
				gold_by[e.pos] = e.u
		for e in w.events:
			if e.t != "die" or e.v.kind != Unit.Kind.MINION:
				continue
			for b: Bot in w.brains[1 - e.v.team].bots:
				if b.role == "alleys" or b.role == "support" or Heroes.ROLE_LANE[b.role] != e.v.lane:
					continue
				var k := ""
				var d := b.me.pos.distance_to(e.v.pos)
				if gold_by.get(e.v.pos) == b.me: k = "GOT IT"
				elif gold_by.has(e.v.pos): k = "ally took it"
				elif not b.me.alive: k = "dead"
				elif w.in_fountain(b.me) or b.mode == "recall": k = "recalling"
				elif d > 14.0: k = "away:" + b.mode
				elif b.mode != "job": k = "near:" + b.mode
				elif d > w.attack_reach(b.me, e.v) + 1.5: k = "near, out of range"
				elif b.me.atk_ready > w.t + 0.1: k = "near, weapon on cooldown"
				if k == "near, weapon on cooldown":      # what was that swing spent on?
					var tag: String = "%s ago %.1f" % [spent.get(b.me.id, ["?", 0.0])[0], snappedf(w.t - float(spent.get(b.me.id, ["?", w.t])[1]), 0.4)]
					wasted[tag.get_slice(" ago", 0)] = int(wasted.get(tag.get_slice(" ago", 0), 0)) + 1
					var others := 0
					for t0: float in deaths.get(e.v.lane, []):
						if w.t - t0 < 1.0:
							others += 1
					wasted["(another died within 1s)" if others > 0 else "(died alone)"] = int(wasted.get("(another died within 1s)" if others > 0 else "(died alone)", 0)) + 1
				else: k = "near, mistimed"
				if not tally.has(b.me.key):
					tally[b.me.key] = {}
				tally[b.me.key][k] = int(tally[b.me.key].get(k, 0)) + 1
				total[b.me.key] = int(total.get(b.me.key, 0)) + 1
			deaths[e.v.lane] = deaths.get(e.v.lane, []).filter(func(q: float) -> bool: return w.t - q < 1.5) + [w.t]
		w.events.clear()
	for h: String in tally:
		var parts := []
		var keys: Array = tally[h].keys()
		keys.sort_custom(func(a: String, b: String) -> bool: return tally[h][a] > tally[h][b])
		for k: String in keys:
			parts.append("%s %d%%" % [k, roundi(100.0 * tally[h][k] / total[h])])
		print("%-8s of %3d: %s" % [h, total[h], ", ".join(parts)])
	print("WASTED ", JSON.stringify(wasted))
	var sk: Array = swings.keys()
	sk.sort_custom(func(a: String, b: String) -> bool: return swings[a] > swings[b])
	for k: String in sk:
		print("SWING %4d  %s" % [swings[k], k])
	w.dispose()
	quit()
