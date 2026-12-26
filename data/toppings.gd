class_name Toppings extends RefCounted
## At levels 4, 8 and 12 a hero chooses one of three toppings for one of their abilities, for the rest of the match. What is on offer is different
## every match, so the same hero can be played in many ways. The rules read them in World (_top_cast, _top_hit) and Unit.ability.
const AT := [4, 8, 12]
const DB := {
	"chilli": {"name": "Chilli", "color": Color(0.93, 0.22, 0.12), "desc": "Burns every hero it hits for 3 seconds."},
	"mozzarella": {"name": "Mozzarella", "color": Color(0.96, 0.93, 0.84), "desc": "Sticks and pulls strings: heroes it hits are slowed by 25% for 1.2 seconds."},
	"anchovy": {"name": "Anchovies", "color": Color(0.42, 0.62, 0.78), "desc": "Heals you for 20% of the damage it does to heroes, and 8% of the rest."},
	"garlic": {"name": "Garlic", "color": Color(0.90, 0.84, 0.95), "desc": "Nobody can concentrate near it: heroes it hits deal 12% less damage for 3 seconds."},
	"oil": {"name": "Olive Oil", "color": Color(0.80, 0.72, 0.16), "desc": "Using it makes you 25% faster for 1.5 seconds."},
	"crust": {"name": "Thick Crust", "color": Color(0.86, 0.58, 0.26), "desc": "Using it gives you a shield for 2.5 seconds."},
	"basil": {"name": "Fresh Basil", "color": Color(0.24, 0.68, 0.26), "desc": "Ready again 18% sooner."},
	"truffle": {"name": "Truffle", "color": Color(0.56, 0.40, 0.30), "desc": "Goes a long way: 15% more range, and it covers more ground."},
	"seconds": {"name": "Second Helping", "color": Color(0.98, 0.52, 0.18), "desc": "Goes off once more a moment later, with 40% of its strength."},
}

## Whether a topping makes sense on an ability.
static func fits(id: String, a: Dictionary) -> bool:
	var hits: bool = a.has("dmg") or a.has("dps")
	match id:
		"chilli", "anchovy": return hits
		"garlic": return hits and a.kind != "dash"
		"mozzarella": return hits and not (a.has("slow") or a.has("stun") or a.has("root"))
		"oil": return a.kind != "dash" and not a.has("haste")
		"crust": return not a.has("shield")
		"truffle": return a.has("range") or a.has("radius")
		"seconds": return a.kind in ["blast", "nova"] and (a.has("dmg") or a.has("ally_heal"))
	return true

## Three different toppings, each for an ability it suits. The ultimate joins in once it is learned.
static func offers(u: Unit, luck: RandomNumberGenerator) -> Array:
	var all := []
	for id: String in DB:
		for slot in 4:
			if (slot < 3 or u.ranks[3] > 0) and not u.toppings[slot].has(id) and u.toppings[slot].size() < 2 and fits(id, Heroes.ability(u.key, slot)):
				all.append([id, slot])
	var out := []
	while out.size() < 3 and not all.is_empty():
		var one: Array = all[luck.randi() % all.size()]
		out.append(one)
		var fresh := all.filter(func(x: Array) -> bool: return x[0] != one[0] and (x[1] != one[1] or out.size() > 1))      # not all three for the same key
		all = fresh if not fresh.is_empty() else all.filter(func(x: Array) -> bool: return x[0] != one[0])
	return out

## An ability with its toppings on: what can be said in its numbers.
static func change(a: Dictionary, on: Array) -> Dictionary:
	var b := a.duplicate(true)
	if on.has("basil"):
		b.cd = [a.cd[0] * 0.82, a.cd[1] * 0.82] if a.cd is Array else a.cd * 0.82
	if on.has("truffle"):
		for k: Array in [["range", 1.15], ["radius", 1.15], ["width", 1.25]]:
			if a.has(k[0]):
				b[k[0]] = a[k[0]] * k[1]
	return b

## What a computer player takes: things that hurt for those who hurt, things that protect for those who stand in front.
const LIKES := {
	"tank": {"crust": 5, "garlic": 5, "mozzarella": 4, "seconds": 4, "basil": 3}, "fighter": {"anchovy": 5, "crust": 4, "chilli": 4, "mozzarella": 4, "oil": 3, "basil": 3},
	"assassin": {"chilli": 5, "oil": 5, "anchovy": 4, "basil": 3, "truffle": 3}, "mage": {"seconds": 5, "chilli": 5, "truffle": 4, "mozzarella": 4, "basil": 3},
	"marksman": {"chilli": 4, "oil": 4, "truffle": 4, "anchovy": 4, "basil": 3}, "healer": {"truffle": 4, "seconds": 5, "garlic": 4, "crust": 4, "basil": 4}}

static func best(u: Unit) -> int:
	var likes: Dictionary = LIKES[Heroes.DB[u.key].style]
	var top := 0
	var most := -1.0
	for i in u.offered.size():
		var o: Array = u.offered[i]
		var v: float = likes.get(o[0], 1) + 0.2 * u.ranks[o[1]] + (0.5 if o[1] == 3 else 0.0) + (u.id * 7 + u.level + i * 5) % 6 * 0.4          # not everybody with the same taste
		if v > most:
			most = v
			top = i
	return top
