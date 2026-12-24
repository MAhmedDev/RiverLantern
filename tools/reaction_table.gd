extends SceneTree
## Lists how much time every ability leaves to get out of its way.
## godot --headless --path . -s tools/reaction_table.gd -- [speed=3.6]
##
## "walk" is the slowest reaction that still dodges on foot, for a target standing exactly where the shot was aimed.
## "dash" is the same with a dash or Blink. A person reacts in about 0.25 s. The rules:
##   - a dangerous ability (stun, root, or an ultimate made to kill) thrown from range can be walked out of
##   - one that starts at the caster's own feet costs getting close, so leaving time for a dash is enough
##   - nothing allows more than 0.60 s on foot, which would be free to dodge
##   - a straight shot thrown from 7 units leaves 0 to 0.15 s to spare after a 0.25 s reaction ("at 7"): tight but fair

func _init() -> void:
	var ms := 3.6
	for a in OS.get_cmdline_user_args():
		if a.begins_with("speed="):
			ms = float(a.substr(6))
	var bad := 0
	print("%-9s %-17s %-6s %5s %6s %6s %6s %6s %6s %6s  %s" % ["hero", "ability", "kind", "dist", "tell", "travel", "clear", "walk", "dash", "at 7", "note"])
	for key: String in Heroes.DB:
		for slot in 4:
			var a := Heroes.ability(key, slot)
			var r := row(a, ms)
			if r.is_empty():
				continue
			var danger: bool = a.has("stun") or a.has("root") or (slot == 3 and a.has("dmg") and a.dmg[0] >= 150)
			var close: bool = a.kind in ["nova", "cone"]
			var note := "danger" if danger else ("answer by keeping away" if close or a.kind == "dash" else "")
			if r.walk > 0.60:
				note += "  TOO EASY TO DODGE"
			elif danger and (r.dash if close else r.walk) < 0.245:
				note += "  TOO HARD TO DODGE"
			var seven: float = a.get("cast", 0.0) + 7.0 / a.speed - (a.width + 0.55) / 3.6 - 0.25 if a.kind == "line" else 0.0
			if seven < -0.005 or seven > 0.155:
				note += "  TOO FAR FROM THE AGREED WINDOW"
			bad += 1 if note.contains("TOO") else 0
			print("%-9s %-17s %-6s %5.1f %6.2f %6.2f %6.2f %6.2f %6.2f %6s  %s" % [key, a.name, a.kind, r.dist, r.tell, r.travel, r.clear, r.walk, r.dash, "%.2f" % seven if a.kind == "line" else "", note])
	print("OUTSIDE LIMITS ", bad)
	quit()

## dist: typical distance. tell: warning before anything moves. travel: flight time. clear: ground to cover, in units.
static func row(a: Dictionary, ms: float) -> Dictionary:
	const BODY := 0.55
	var tell: float = a.get("cast", 0.0) + a.get("delay", 0.0)
	var dist := 0.0
	var travel := 0.0
	var clear := 0.0
	match a.kind:
		"line":
			dist = minf(a.range * 0.7, 8.0)
			travel = (dist - BODY - a.width * 0.5) / a.speed
			clear = a.width + BODY
		"blast":
			dist = minf(a.range * 0.7, 8.0)
			clear = a.radius + BODY
		"nova":
			dist = a.radius * 0.6
			clear = a.radius + BODY - dist
		"cone":
			dist = a.range * 0.7
			clear = a.range + BODY - dist
		"dash":
			if a.get("width", 0.0) <= 0.0:
				return {}
			dist = a.range * 0.7
			travel = (dist - BODY - a.width * 0.5) / a.speed
			clear = a.width + BODY
		_:
			return {}
	return {"dist": dist, "tell": tell, "travel": travel, "clear": clear, "walk": tell + travel - clear / ms, "dash": tell + travel - clear / 18.0}
