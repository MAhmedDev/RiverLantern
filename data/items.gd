class_name Items extends RefCounted
## Item shop. "from" lists components whose price is deducted if owned.

const DB := {
	# Parts
	"knife": {"name": "Paring Knife", "cost": 250, "stats": {"ad": 10}},
	"rolling_pin": {"name": "Rolling Pin", "cost": 650, "stats": {"ad": 25}},
	"espresso": {"name": "Espresso Shot", "cost": 300, "stats": {"ap": 20}},
	"moka": {"name": "Moka Pot", "cost": 700, "stats": {"ap": 45}},
	"pan_lid": {"name": "Pan Lid", "cost": 225, "stats": {"armor": 18}},
	"apron": {"name": "Flour Apron", "cost": 300, "stats": {"mr": 24}},
	"tomato": {"name": "Volcano Tomato", "cost": 200, "stats": {"hp": 130}},
	"scooter_gloves": {"name": "Scooter Gloves", "cost": 250, "stats": {"aspd": 0.14}},
	"lemon": {"name": "Sun Lemon", "cost": 225, "stats": {"mana": 220, "mreg": 0.8}},
	"boots": {"name": "Worn Sneakers", "cost": 250, "stats": {"ms": 0.25}},
	# Boots upgrades
	"boots_haste": {"name": "Delivery Sneakers", "cost": 800, "from": ["boots"], "stats": {"ms": 0.45, "haste": 18}, "unique": "doorstep", "desc": "10% faster still when no hero has touched you for 5 seconds."},
	"boots_war": {"name": "Five-a-Side Boots", "cost": 900, "from": ["boots", "scooter_gloves"], "stats": {"ms": 0.45, "aspd": 0.30}, "unique": "kickoff", "desc": "Hitting a hero makes you 8% faster for a second."},
	"boots_guard": {"name": "Kitchen Clogs", "cost": 750, "from": ["boots", "pan_lid"], "stats": {"ms": 0.45, "armor": 26}, "unique": "clogs", "desc": "Attacks of heroes do 8% less to you."},
	"boots_ward": {"name": "Fishing Waders", "cost": 800, "from": ["boots", "apron"], "stats": {"ms": 0.45, "mr": 30}, "unique": "waders", "desc": "Slows on you are 30% weaker."},
	# Attack
	"long_peel": {"name": "The Long Peel", "cost": 2100, "from": ["anchovies", "rolling_pin"], "stats": {"ad": 60, "ls": 0.14, "haste": 10}, "desc": "Every hit feeds you: heals you for part of your attack damage."},
	"mandolin": {"name": "Devil's Mandolin", "cost": 1800, "from": ["cards", "scooter_gloves"], "stats": {"ad": 20, "aspd": 0.32, "crit": 0.22, "ms": 0.15}, "unique": "encore", "desc": "Every third attack rings on: two enemies beside the target take 45% of your attack damage."},
	"pizza_wheel": {"name": "Master Pizza Wheel", "cost": 2200, "from": ["cutter", "knife"], "stats": {"ad": 45, "crit": 0.1, "apen": 0.28, "haste": 5}, "desc": "Cuts to the edge. Ignores 28% of armor."},
	"red_horn": {"name": "The Red Horn", "cost": 2400, "from": ["rolling_pin", "cards"], "stats": {"ad": 60, "crit": 0.25, "aspd": 0.15}, "unique": "critdmg", "desc": "Luck, worn on a chain. Critical strikes deal 30% more damage."},
	"swordfish": {"name": "Frozen Swordfish", "cost": 2100, "from": ["cleaver", "rolling_pin"], "stats": {"ad": 48, "hp": 380, "haste": 15}, "unique": "frozen", "desc": "Frozen solid. Every 6 seconds your next hit on a hero slows them by 30%."},
	"grater": {"name": "Grater of Ruin", "cost": 1800, "from": ["anchovies", "scooter_gloves"], "stats": {"ad": 32, "aspd": 0.30, "ls": 0.08}, "unique": "giant", "desc": "Attacks shave off 4% of the target's current health."},
	# Magic
	"limoncello": {"name": "Limoncello Flask", "cost": 2100, "from": ["score", "moka"], "stats": {"ap": 90, "haste": 20, "mana": 260, "mreg": 0.9}, "unique": "toast", "desc": "A toast to every ultimate: using yours gives back 20% of your mana and 8% of your health."},
	"dream_book": {"name": "Grandmother's Dream Book", "cost": 2050, "from": ["score", "cassata"], "stats": {"ap": 65, "hp": 180, "mana": 500, "mreg": 1.6, "haste": 20}, "unique": "omen", "desc": "It saw this coming. Whenever a hero falls to you or with your help, your ultimate is ready 25% sooner."},
	"chilli_oil": {"name": "Chilli Oil", "cost": 2050, "from": ["pepper", "moka"], "stats": {"ap": 75, "mpen": 0.32}, "desc": "Gets into everything. Ignores 32% of magic resist."},
	"opening_night": {"name": "Opening Night Crown", "cost": 2300, "from": ["moka", "moka"], "stats": {"ap": 115}, "unique": "amp", "desc": "Increases your ability power by 20%."},
	"granita": {"name": "Lemon Granita", "cost": 1950, "from": ["cassata", "moka"], "stats": {"ap": 75, "hp": 330, "haste": 5}, "unique": "chill", "desc": "Brain freeze: your abilities slow heroes by 20% for 1s."},
	"sfogliatella": {"name": "Tray of Sfogliatelle", "cost": 1650, "from": ["score", "espresso"], "stats": {"ap": 48, "haste": 18, "mana": 260, "mreg": 1.8}, "unique": "healpower", "desc": "Nobody says no. Your heals and shields are 20% stronger."},
	# Defense
	"sea_urchin": {"name": "Sea Urchin Plate", "cost": 1650, "from": ["mussels", "pan_lid"], "stats": {"armor": 60, "hp": 330, "haste": 10}, "unique": "thorns", "desc": "Do not touch. Attackers take magic damage."},
	"laundry_cape": {"name": "Sheet off the Line", "cost": 1700, "from": ["umbrella", "tomato"], "stats": {"mr": 60, "hp": 400, "hreg": 2.5}, "unique": "sheet", "desc": "The first ability of a hero that hits you every 20 seconds gets tangled in it and does half its damage."},
	"parmigiana": {"name": "Aubergine Parmigiana", "cost": 1800, "from": ["aubergine", "tomato"], "stats": {"hp": 900, "hreg": 4.0}, "unique": "leftovers", "desc": "There is always some left. Below 40% health you get back 14% of it, once a minute."},
	"drain_cover": {"name": "Street Drain Cover", "cost": 1900, "from": ["mussels", "umbrella"], "stats": {"armor": 45, "mr": 45, "hp": 360, "haste": 10}, "unique": "heavy", "desc": "Hard to move. Slows, stuns and roots on you end 20% sooner."},
	"coffee_tray": {"name": "Coffee Tray", "cost": 1400, "from": ["mussels", "tomato"], "stats": {"hp": 330, "armor": 32, "ms": 0.15, "haste": 15}, "unique": "round", "desc": "Friends near you walk 6% faster. They can smell it."},
	# Half-way: good on their own, and most of the price of something great
	"cleaver": {"name": "Butcher's Cleaver", "cost": 850, "from": ["knife", "tomato"], "stats": {"ad": 18, "hp": 200, "haste": 5}},
	"cards": {"name": "Marked Cards", "cost": 850, "from": ["knife", "scooter_gloves"], "stats": {"ad": 10, "aspd": 0.15, "crit": 0.12}},
	"anchovies": {"name": "Tin of Anchovies", "cost": 800, "from": ["knife", "knife"], "stats": {"ad": 22, "ls": 0.07}},
	"cutter": {"name": "Dough Cutter", "cost": 1050, "from": ["rolling_pin"], "stats": {"ad": 28, "apen": 0.08, "haste": 5}},
	"cassata": {"name": "Slice of Cassata", "cost": 750, "from": ["espresso", "tomato"], "stats": {"ap": 30, "hp": 180}},
	"score": {"name": "Opera Score", "cost": 850, "from": ["espresso", "lemon"], "stats": {"ap": 28, "mana": 260, "mreg": 0.9, "haste": 8}},
	"pepper": {"name": "String of Chillies", "cost": 750, "from": ["espresso"], "stats": {"ap": 30, "mpen": 0.10}},
	"mussels": {"name": "Bucket of Mussels", "cost": 650, "from": ["pan_lid", "tomato"], "stats": {"armor": 28, "hp": 180}},
	"umbrella": {"name": "Beach Umbrella", "cost": 700, "from": ["apron", "tomato"], "stats": {"mr": 34, "hp": 180}},
	"aubergine": {"name": "Big Aubergine", "cost": 750, "from": ["tomato", "tomato"], "stats": {"hp": 420, "hreg": 0.8}},
	# To start with
	"cornetto": {"name": "Yesterday's Cornetto", "cost": 300, "starter": true, "stats": {"hp": 90, "hreg": 1.4, "armor": 4}, "desc": "To start with. Sell it when you need the room."},
	"slingshot": {"name": "School Slingshot", "cost": 300, "starter": true, "stats": {"ad": 7, "hp": 50, "ls": 0.03}, "desc": "To start with. Sell it when you need the room."},
	"thermos": {"name": "Grandad's Thermos", "cost": 300, "starter": true, "stats": {"ap": 12, "hp": 50, "mreg": 0.8}, "desc": "To start with. Sell it when you need the room."},
	# Against healers, and for those who come back
	"garlic": {"name": "Garlic Braid", "cost": 1900, "from": ["cutter", "knife"], "stats": {"ad": 42, "apen": 0.08, "haste": 12}, "unique": "breath", "desc": "Heroes you hurt are healed 35% less for 3 seconds. So is the conversation."},
	"burnt_moka": {"name": "Burnt Moka", "cost": 1800, "from": ["cassata", "espresso"], "stats": {"ap": 62, "hp": 200, "haste": 10}, "unique": "breath", "desc": "Nobody recovers from this coffee: heroes you hurt are healed 35% less for 3 seconds."},
	"second_slice": {"name": "The Second Slice", "cost": 2500, "from": ["cutter", "mussels"], "stats": {"ad": 42, "apen": 0.08, "haste": 5, "armor": 38, "hp": 180}, "unique": "again", "desc": "You were not finished. A blow that would fell you leaves you with a quarter of your health instead, once every 3 minutes."},
	"drum": {"name": "Procession Drum", "cost": 1900, "from": ["mussels", "score"], "stats": {"ap": 28, "hp": 260, "armor": 30, "mana": 260, "mreg": 0.9, "haste": 15}, "unique": "march", "desc": "Your ultimate sets the pace: friends near you walk 15% and hit 20% faster for 4 seconds."},
}

const STAT_LABEL := {
	"ad": "attack damage", "ap": "ability power", "hp": "health", "mana": "mana", "armor": "armor", "mr": "magic resist",
	"aspd": "attack speed", "ms": "move speed", "crit": "critical chance", "ls": "life steal", "haste": "ability haste",
	"apen": "armor penetration", "mpen": "magic penetration", "hreg": "health per second", "mreg": "mana per second"}

## Default build order per play style. Bots reorder the defensive picks to fit the enemy team.
const BUILDS := {
	"tank": ["cornetto", "boots", "sea_urchin", "boots_guard", "laundry_cape", "parmigiana", "drain_cover", "swordfish"],
	"fighter": ["slingshot", "boots", "swordfish", "boots_guard", "grater", "sea_urchin", "laundry_cape", "parmigiana"],
	"assassin": ["slingshot", "boots", "swordfish", "boots_haste", "pizza_wheel", "long_peel", "red_horn", "drain_cover"],
	"mage": ["thermos", "boots", "limoncello", "boots_haste", "chilli_oil", "opening_night", "granita", "dream_book"],
	"marksman": ["slingshot", "boots", "long_peel", "boots_war", "mandolin", "red_horn", "pizza_wheel", "grater"],
	"healer": ["thermos", "boots", "sfogliatella", "boots_haste", "granita", "dream_book", "limoncello", "laundry_cape"],
	"support_tank": ["cornetto", "boots", "coffee_tray", "boots_guard", "drain_cover", "laundry_cape", "sea_urchin", "parmigiana"],
}

## What each of them would really buy: Concetta lives by her grater, Mimi by the mandolin, Rosaria never goes anywhere without a tray.
const OWN := {
	"gennaro": ["cornetto", "boots", "parmigiana", "boots_guard", "sea_urchin", "laundry_cape", "swordfish", "drain_cover"],
	"ciuccio": ["cornetto", "boots", "sea_urchin", "boots_guard", "drain_cover", "granita", "laundry_cape", "parmigiana"],
	"totonno": ["cornetto", "boots", "swordfish", "boots_guard", "sea_urchin", "laundry_cape", "parmigiana", "drain_cover"],
	"concetta": ["slingshot", "boots", "grater", "boots_guard", "swordfish", "sea_urchin", "parmigiana", "laundry_cape"],
	"nunzia": ["slingshot", "boots", "pizza_wheel", "boots_haste", "swordfish", "long_peel", "red_horn", "drain_cover"],
	"munaciello": ["slingshot", "boots", "red_horn", "boots_haste", "pizza_wheel", "swordfish", "long_peel", "laundry_cape"],
	"fiammetta": ["thermos", "boots", "limoncello", "boots_haste", "opening_night", "chilli_oil", "granita", "dream_book"],
	"pasquale": ["thermos", "boots", "chilli_oil", "boots_haste", "limoncello", "opening_night", "dream_book", "granita"],
	"ngubu": ["cornetto", "boots", "coffee_tray", "boots_guard", "drain_cover", "laundry_cape", "parmigiana", "sea_urchin"],
	"pelejo": ["cornetto", "boots", "sea_urchin", "boots_guard", "drain_cover", "parmigiana", "laundry_cape", "granita"],
	"kapi": ["slingshot", "boots", "red_horn", "boots_haste", "pizza_wheel", "sea_urchin", "swordfish", "laundry_cape"],
	"bufeo": ["thermos", "boots", "opening_night", "boots_haste", "limoncello", "dream_book", "chilli_oil", "granita"],
	"signal": ["thermos", "boots", "opening_night", "boots_haste", "limoncello", "chilli_oil", "dream_book", "granita"],
	"assunta": ["thermos", "boots", "dream_book", "boots_haste", "opening_night", "chilli_oil", "limoncello", "granita"],
	"carmela": ["slingshot", "boots", "long_peel", "boots_war", "red_horn", "mandolin", "pizza_wheel", "grater"],
	"gaetano": ["slingshot", "boots", "long_peel", "boots_haste", "pizza_wheel", "red_horn", "swordfish", "mandolin"],
	"mimi": ["slingshot", "boots", "mandolin", "boots_war", "red_horn", "long_peel", "pizza_wheel", "grater"],
	"rosaria": ["thermos", "boots", "sfogliatella", "boots_haste", "coffee_tray", "granita", "dream_book", "limoncello"],
	"sasa": ["thermos", "boots", "granita", "boots_haste", "sfogliatella", "limoncello", "dream_book", "laundry_cape"],
	"pulcinella": ["cornetto", "boots", "drain_cover", "boots_guard", "parmigiana", "laundry_cape", "coffee_tray", "sea_urchin"],
}

static func build_of(u: Unit) -> Array:
	if OWN.has(u.key):
		return OWN[u.key]
	var style: String = Heroes.DB[u.key].style
	return BUILDS["support_tank" if u.role == "support" and style == "tank" else style]

## Whether a hero following this build has a use for the item: it is in the build, or the next thing in it is made of it.
static func wants(u: Unit, id: String, build: Array) -> bool:
	if u.items.has(id):
		return false
	if build.has(id):
		return not DB[id].has("starter")
	var goal := next_of(u, build)
	return goal != "" and DB[goal].get("from", []).has(id)

static func is_part(id: String) -> bool:
	return DB[id].cost < 1100 and not id.begins_with("boots")

## The first thing in a build that is still missing, or "".
static func next_of(u: Unit, build: Array) -> String:
	for id: String in build:
		if u.items.has(id):
			continue
		if DB[id].has("starter") and (not u.items.is_empty() or u.gold_earned > 250.0):
			continue
		if id == "boots" and u.items.any(func(o: String) -> bool: return o.begins_with("boots")):
			continue
		if id.begins_with("boots_") and u.items.any(func(o: String) -> bool: return o.begins_with("boots_")):
			continue
		return id
	return ""

## The things in owned that would go into this item, however deep down its list they are.
static func uses(id: String, owned: Array) -> Array:
	var pool := owned.duplicate()
	return _uses(id, pool)

static func _uses(id: String, pool: Array) -> Array:
	var out := []
	for c: String in DB[id].get("from", []):
		if pool.has(c):
			pool.erase(c)
			out.append(c)
		else:
			out.append_array(_uses(c, pool))
	return out

static func price(id: String, owned: Array) -> int:
	var cost: int = DB[id].cost
	for c: String in uses(id, owned):
		cost -= int(DB[c].cost)
	return cost

## The dearest thing that can be paid now on the way to an item: the item itself or something it is made of; "" if none.
static func step_to(id: String, owned: Array, gold: float) -> String:
	if gold >= price(id, owned):
		return id
	var pool := owned.duplicate()
	var best := ""
	for c: String in DB[id].get("from", []):
		if pool.has(c):
			pool.erase(c)
			continue
		var got := step_to(c, pool, gold)
		for x: String in uses(c, pool):
			pool.erase(x)
		if got != "" and (best == "" or DB[got].cost > DB[best].cost):
			best = got
	return best

## Buys toward an item as far as the money goes. A starting item is sold when its place is needed.
static func get_to(w: World, u: Unit, id: String) -> bool:
	for guard in 8:
		var step := step_to(id, u.items, u.gold)
		if step == "":
			return false
		if u.items.size() - uses(step, u.items).size() >= 6:
			var old := u.items.find_custom(func(o: String) -> bool: return DB[o].has("starter"))
			if old < 0 or not w.sell(u, old):
				return false
		if not w.buy(u, step):
			return false
		if step == id:
			return true
	return false

static func describe(id: String) -> String:
	var parts: Array[String] = []
	for k: String in DB[id].stats:
		var v: float = DB[id].stats[k]
		if k in ["aspd", "crit", "ls", "apen", "mpen"]:
			parts.append("+%d%% %s" % [roundi(v * 100), STAT_LABEL[k]])
		elif k == "ms":
			parts.append("+%d%% %s" % [roundi(v / 3.4 * 100), STAT_LABEL[k]])
		else:
			parts.append("+%s %s" % [str(snappedf(v, 0.1)).trim_suffix(".0"), STAT_LABEL[k]])
	var s := "\n".join(parts)
	if DB[id].has("desc"):
		s += "\n" + DB[id].desc
	return s
