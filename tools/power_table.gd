extends SceneTree
## What a hero can do to a soft and to a tough opponent of the same level, with the money people have by then: the share of the
## victim's health one round of everything takes (abilities plus the attacks that fit into 4 seconds), and how many seconds of plain attacks
## a kill takes. Also checks the shop: what each step of an item costs and what its numbers are worth.
## godot --headless --path . -s tools/power_table.gd [-- gold=1.0]        Exit code: shop rules broken.
const STAGES := [[1, 500], [4, 1300], [6, 2300], [9, 4000], [11, 5800], [13, 7600], [16, 10500]]
const WORTH := {"ad": 26.0, "ap": 16.0, "hp": 1.65, "armor": 12.5, "mr": 12.5, "aspd": 1750.0, "ms": 1000.0, "crit": 3000.0, "ls": 3300.0, "haste": 22.0, "apen": 3000.0, "mpen": 3000.0, "hreg": 90.0, "mreg": 100.0, "mana": 0.65}

func shop(u: Unit, w: World, gold: float) -> void:
	u.items.clear()
	u.gold = gold
	u.alive = false                       # may shop anywhere
	u.gold_earned = 0.0
	for guard in 12:
		var id := Items.next_of(u, Items.build_of(u))
		if id == "" or not Items.get_to(w, u, id):
			break
	u.alive = true

func ready_hero(key: String, team: int, level: int, gold: float, w: World) -> Unit:
	var u := w.add_hero(key, team)
	u.level = level
	var ult := 0 if level < 6 else (1 if level < 11 else (2 if level < 16 else 3))
	var left := level - ult
	var want := [0, 0, 0]
	for i in left:                          # one of each first, then Q, then E, then W
		if i < 3:
			want[i] = 1
			continue
		for s: int in [0, 2, 1]:
			if want[s] < 5:
				want[s] += 1
				break
	u.ranks.assign([want[0], want[1], want[2], ult])
	w.recalc(u)
	shop(u, w, gold)
	w.recalc(u)
	u.hp = u.max_hp
	return u

func hits(u: Unit, v: Unit, w: World, secs: float, extra_aspd := 0.0) -> float:
	var n := 1.0 + floorf(secs * minf(2.5, u.aspd * (1.0 + extra_aspd)))
	var one := u.ad * (1.0 + u.crit * (1.05 if u.has_unique("critdmg") else 0.75)) * w.mitigation(u, v, "phys")
	if u.has_unique("giant"):
		one += v.max_hp * 0.6 * 0.04 * w.mitigation(u, v, "phys")
	if u.passive() == "third_hit":
		one += v.max_hp * 0.04 / 3.0
	if u.passive() == "longshot":
		one *= 1.12
	if u.passive() == "burn":
		one += (22.0 + 0.18 * u.ad) * 0.35 * w.mitigation(u, v, "magic")
	return n * one

func round_of(u: Unit, v: Unit, w: World) -> float:
	var sum := 0.0
	var quick := 0.0
	for s in 4:
		if u.rank(s) == 0:
			continue
		var a := u.ability(s)
		var m := w.mitigation(u, v, a.get("type", "phys"))
		if a.has("dmg"):
			sum += w._ability_power(u, s, "dmg") * m
		if a.has("dps"):
			sum += w._ability_power(u, s, "dps") * float(a.dur) * 0.7 * m
		if a.has("empower"):
			sum += (Heroes.val(a.empower, u.rank(s)) + u.ad * float(a.get("empower_ad", 0.0))) * w.mitigation(u, v, "phys")
		if a.has("aspd"):
			quick = Heroes.val(a.aspd, u.rank(s))
		if u.passive() == "spellblade":
			sum += Heroes.duly_noted(u.level, u.ap) * w.mitigation(u, v, "magic")
	var style: String = Heroes.DB[u.key].style
	return sum + hits(u, v, w, {"marksman": 4.0, "assassin": 2.5, "fighter": 3.0, "tank": 2.5}.get(style, 1.0), quick)

func _init() -> void:
	var k := 1.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("gold="):
			k = float(a.trim_prefix("gold="))
	print("share of health one round takes: soft / tough opponent; seconds of plain attacks to kill the soft one")
	var head := "%-12s" % "level"
	for st: Array in STAGES:
		head += "%16s" % ("%d (%dg)" % [st[0], st[1] * k])
	print(head)
	var mean := {}
	for key: String in Heroes.DB:
		var row := "%-12s" % key
		for st: Array in STAGES:
			var w := World.new(1)
			var gold: float = st[1] * k
			var u := ready_hero(key, 0, st[0], gold, w)
			if Heroes.DB[key].role == "support":
				w.recalc(u)
			var soft := ready_hero("carmela", 1, st[0], gold, w)
			var tough := ready_hero("gennaro", 1, st[0], gold, w)
			var a := round_of(u, soft, w) / soft.max_hp
			var b := round_of(u, tough, w) / tough.max_hp
			var secs := soft.max_hp / (hits(u, soft, w, 10.0) / 10.0)
			row += "%16s" % ("%3d/%3d%% %4.1fs" % [a * 100, b * 100, secs])
			var g: String = Heroes.DB[key].style
			mean[[g, st[0]]] = mean.get([g, st[0]], []) + [a]
			w.dispose()
		print(row)
	for g: String in ["tank", "fighter", "assassin", "mage", "marksman", "healer"]:
		var row := "%-12s" % g
		for st: Array in STAGES:
			var l: Array = mean[[g, st[0]]]
			row += "%16s" % ("%d%%" % (100.0 * l.reduce(func(x: float, y: float) -> float: return x + y) / l.size()))
		print(row)
	quit(_shop_rules())

func _shop_rules() -> int:
	var bad := 0
	for id: String in Items.DB:
		var it: Dictionary = Items.DB[id]
		var worth := 0.0
		for s: String in it.stats:
			worth += WORTH[s] * float(it.stats[s])
		var parts := 0
		var lost := ""
		var sum := {}
		for c: String in it.get("from", []):
			parts += int(Items.DB[c].cost)
			for s: String in Items.DB[c].stats:
				sum[s] = float(sum.get(s, 0.0)) + float(Items.DB[c].stats[s])
		for s: String in sum:
			if sum[s] > float(it.stats.get(s, 0.0)) + 0.001:
				lost += " loses %s" % s
		var step: int = it.cost - parts
		var wrong: bool = lost != "" or (it.has("from") and (step < 100 or step > 950)) or worth / it.cost < (0.75 if it.has("unique") else 0.9) or worth / it.cost > 1.3
		bad += 1 if wrong else 0
		print("%s %-14s %5d  last step %4d  worth %3d%% %s%s" % ["BAD " if wrong else "    ", id, it.cost, step, 100.0 * worth / it.cost, "+ " + it.unique if it.has("unique") else "", lost])
	return bad
