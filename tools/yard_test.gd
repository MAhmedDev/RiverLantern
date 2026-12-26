extends SceneTree
## Practice: every hero steps in, in every city, uses everything on every level, and nobody is left stuck or wounded.
var bad := 0
func _init() -> void:
	for town: String in Towns.DB:
		var w := World.new(3, GameMap.new(town))
		for team in 2:
			w.brains.append(TeamBrain.new(w, team))
		var side := Towns.DB.keys().find(town) % 2       # one of the cities from the east
		var y := Yard.new(w, "carmela", side)
		for key: String in Heroes.DB:
			if key != y.me.key:
				y.swap(key)
			for n: int in Yard.LEVELS:
				y.raise(n)
				_ok(y.me.level == n and y.me.points == 0, "%s %s: level %d, %d points left" % [town, key, y.me.level, y.me.points])
				y.fierce = n == 11
				var cast := 0
				for i in 30 * 6:
					w.events.clear()
					if i % 12 == 0:
						var slot := (i / 12) % 4
						if w.cmd_cast(y.me, slot, y.rivals[0].pos, y.rivals[0]):
							cast += 1
					elif i % 12 == 6:
						w.cmd_attack(y.me, y.rivals[0])
					w.step()
				_ok(cast >= (3 if n == 1 else 6), "%s %s: only %d casts at level %d" % [town, key, cast, n])
				_ok(y.dealt > 0.0 or n < 6, "%s %s: no damage counted at level %d" % [town, key, n])
		y.fierce = false
		w.cmd_move(y.me, w.map.fountain[side])
		for i in 30 * 12:
			w.step()
		for u: Unit in y.rivals:
			_ok(u.alive and u.hp >= u.max_hp - 0.5 and u.pos.distance_to(y.spots[u.id]) < 0.8, "%s: %s is not back in place, %.1f m, %d of %d" % [town, u.key, u.pos.distance_to(y.spots[u.id]), u.hp, u.max_hp])
		_ok(w.winner < 0 and w.towers_down == [0, 0] and w.heroes.size() == 5, "%s: ovens %s, %d heroes" % [town, w.towers_down, w.heroes.size()])
		y.march(true)
		for i in 30 * 3:
			w.step()
		_ok(w.minions.size() > 0, town + ": nobody marches")
		y.march(false)
		for i in 30:
			w.step()
		_ok(w.minions.is_empty(), town + ": somebody still marches")
		w.dispose()
	print("yard: ", "PASS" if bad == 0 else "%d FAILED" % bad)
	quit(int(bad > 0))
func _ok(yes: bool, what: String) -> void:
	if not yes:
		bad += 1
		print("FAIL ", what)
