extends SceneTree
## Runs bot-vs-bot matches without graphics.
## godot --headless --path . -s tools/sim_match.gd -- [seed=1] [n=1] [dawn=hard] [dusk=hard] [max=45] [verbose=1] [town=iquitos] [with=signal: this hero plays in every match]

static var wanted := ""

func _init() -> void:
	var o := {"seed": "1", "n": "1", "dawn": "hard", "dusk": "hard", "max": "45", "verbose": "0", "w0": "", "w1": "", "quick": "0", "food": "1", "town": "naples"}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			o[kv[0]] = kv[1]
	wanted = o.get("with", "")
	var map := GameMap.new(o.town)
	for i in int(o.n):
		var r := play(map, int(o.seed) + i, [o.dawn, o.dusk], float(o.max) * 60.0, int(o.verbose), [_w(o.w0), _w(o.w1)], o.quick == "1", o.food == "1")
		print("RESULT ", JSON.stringify(r))
	quit()

func _w(s: String) -> Dictionary:
	return JSON.parse_string(s) if s != "" else {}

static func setup(map: GameMap, seed_value: int, levels: Array, weights := [{}, {}]) -> World:
	var world := World.new(seed_value, map)
	for team in 2:
		world.brains.append(TeamBrain.new(world, team, weights[team]))
	for role: String in Heroes.ROLES:
		var two := Heroes.pair(role, world.rng, [wanted])
		for team in 2:
			var u := world.add_hero(two[team], team)
			world.brains[team].add_bot(u, levels[team])
	return world

static func play(map: GameMap, seed_value: int, levels: Array, max_t: float, verbose: int, weights := [{}, {}], quick := false, food := true) -> Dictionary:
	var world := setup(map, seed_value, levels, weights)
	if quick:
		world.hurry()
	var t0 := Time.get_ticks_msec()
	var modes := {}
	var by_hero := {}
	var log_at := 60.0
	var casts := 0
	var stat := {"siren": [0, 0], "mountain": [0, 0], "cafe": [0, 0], "tower_deaths": 0, "recalls": 0, "coffee": 0, "bonk": 0, "lotto": [0, 0], "numbers": {}, "lotto_gone": 0, "order": [0, 0], "order_box": 0, "order_lost": 0, "order_gone": 0, "food": {}, "food_lost": 0, "pizza": [0, 0], "coat": [0, 0], "coat_n": 0, "coat_brick": 0, "brick": 0, "coat_role": {}}
	while world.winner < 0 and world.t < max_t:
		world.step()
		if not food:                       # food=0: to compare with matches without ingredients
			world.food.clear()
			for h in world.heroes:
				if not h.bag.is_empty():
					h.bag.clear()
					world.recalc(h)
		for e in world.events:
			match e.t:
				"cast": casts += 1
				"objective": stat[e.key][e.team] += 1
				"cafe": stat.cafe[e.team] += 1
				"lotto_gone": stat.lotto_gone += 1
				"order_done": stat.order[e.team] += 1
				"order_box", "order_lost", "order_gone": stat[e.t] += 1
				"lotto_won":
					stat.lotto[e.team] += 1
					stat.numbers[str(e.n)] = int(stat.numbers.get(str(e.n), 0)) + 1
				"recalled": stat.recalls += 1
				"food": stat.food[e.u.role] = int(stat.food.get(e.u.role, 0)) + 1
				"food_lost": stat.food_lost += e.n
				"pizza": stat.pizza[e.team] += 1
				"coat": stat.coat_n += 1
				"brick": stat.brick += 1
				"coat_sold":
					stat.coat[e.u.team] += 1
					stat.coat_brick += int(e.trick)
					stat.coat_role[e.u.role] = int(stat.coat_role.get(e.u.role, 0)) + 1
				"coffee": stat.coffee += 1
				"bonk": stat.bonk += 1 if e.u.kind == Unit.Kind.HERO else 0
				"kill":
					if e.by and e.by.kind == Unit.Kind.TOWER:
						stat.tower_deaths += 1
					if verbose > 0:
						print("%5.1fm  %s killed %s (+%d)" % [world.t / 60.0, e.u.name if e.u else (e.by.key if e.by else "?"), e.v.name, e.assists.size()])
				"tower":
					if verbose > 0:
						print("%5.1fm  -- %s lost %s lane %d" % [world.t / 60.0, Game.TEAM[e.v.team], e.v.name, e.v.lane])
				"say":
					if verbose > 1:
						print("%5.1fm  [%s] %s: %s" % [world.t / 60.0, Game.TEAM[e.team], e.u.name if e.u else "", e.text])
		world.events.clear()
		if world.tick % 30 == 0:
			for b in world.brains:
				for bot: Bot in b.bots:
					if bot.me.alive:
						var k: String = bot.mode if bot.mode != "job" else "job:" + bot.job.type
						modes[k] = int(modes.get(k, 0)) + 1
						if not by_hero.has(bot.me.key):
							by_hero[bot.me.key] = {}
						by_hero[bot.me.key][k] = int(by_hero[bot.me.key].get(k, 0)) + 1
		if verbose > 0 and world.t >= log_at:
			log_at += 120.0
			var line := "%5.1fm  " % (world.t / 60.0)
			for h in world.heroes:
				line += "%s L%d %d/%d/%d cs%d g%d | " % [h.key, h.level, h.kills, h.deaths, h.assists, h.cs, h.gold_earned]
			print(line)
	if verbose > 0:
		for k: String in by_hero:
			print("MODES ", k, " ", by_hero[k])
	var secs := (Time.get_ticks_msec() - t0) / 1000.0
	var total := 0
	for k: String in modes:
		total += modes[k]
	for k: String in modes:
		modes[k] = snappedf(100.0 * modes[k] / maxf(1, total), 0.1)
	var heroes := {}
	for h in world.heroes:
		heroes[h.key] = {"team": h.team, "lvl": h.level, "k": h.kills, "d": h.deaths, "a": h.assists, "cs": h.cs, "gold": int(h.gold_earned), "dmg": int(h.dmg_heroes)}
	var res := {"seed": seed_value, "winner": world.winner, "minutes": snappedf(world.t / 60.0, 0.1), "kills": world.team_kills, "towers_lost": world.towers_down, "stat": stat, "casts": casts, "modes": modes, "secs": snappedf(secs, 0.1), "ms_per_tick": snappedf(secs * 1000.0 / world.tick, 0.01), "heroes": heroes}
	world.dispose()
	return res
