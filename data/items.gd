class_name Items extends RefCounted
## Item shop. "from" lists components whose price is deducted if owned.

const DB := {
	# Components
	"knife": {"name": "Paring Knife", "cost": 350, "stats": {"ad": 10}},
	"rolling_pin": {"name": "Rolling Pin", "cost": 900, "stats": {"ad": 25}},
	"espresso": {"name": "Espresso Shot", "cost": 400, "stats": {"ap": 20}},
	"moka": {"name": "Moka Pot", "cost": 1000, "stats": {"ap": 45}},
	"pan_lid": {"name": "Pan Lid", "cost": 300, "stats": {"armor": 18}},
	"apron": {"name": "Flour Apron", "cost": 400, "stats": {"mr": 24}},
	"tomato": {"name": "Volcano Tomato", "cost": 400, "stats": {"hp": 150}},
	"scooter_gloves": {"name": "Scooter Gloves", "cost": 350, "stats": {"aspd": 0.14}},
	"lemon": {"name": "Sun Lemon", "cost": 350, "stats": {"mana": 220, "mreg": 0.8}},
	"boots": {"name": "Worn Sneakers", "cost": 300, "stats": {"ms": 0.25}},
	# Boots upgrades
	"boots_haste": {"name": "Delivery Sneakers", "cost": 950, "from": ["boots"], "stats": {"ms": 0.45, "haste": 15}},
	"boots_war": {"name": "Five-a-Side Boots", "cost": 1050, "from": ["boots", "scooter_gloves"], "stats": {"ms": 0.45, "aspd": 0.32}},
	"boots_guard": {"name": "Kitchen Clogs", "cost": 1050, "from": ["boots", "pan_lid"], "stats": {"ms": 0.45, "armor": 25}},
	"boots_ward": {"name": "Fishing Waders", "cost": 1050, "from": ["boots", "apron"], "stats": {"ms": 0.45, "mr": 28}},
	# Attack
	"long_peel": {"name": "The Long Peel", "cost": 2900, "from": ["rolling_pin", "knife"], "stats": {"ad": 55, "ls": 0.13}, "desc": "Every hit feeds you: heals you for part of your attack damage."},
	"mandolin": {"name": "Devil's Mandolin", "cost": 2700, "from": ["scooter_gloves", "knife"], "stats": {"aspd": 0.38, "crit": 0.25, "ms": 0.12}},
	"pizza_wheel": {"name": "Master Pizza Wheel", "cost": 2900, "from": ["rolling_pin", "knife"], "stats": {"ad": 40, "crit": 0.2, "apen": 0.30}, "desc": "Cuts to the edge. Ignores 30% of armor."},
	"red_horn": {"name": "The Red Horn", "cost": 3200, "from": ["rolling_pin", "rolling_pin"], "stats": {"ad": 65, "crit": 0.25}, "unique": "critdmg", "desc": "Luck, worn on a chain. Critical strikes deal 40% more damage."},
	"swordfish": {"name": "Frozen Swordfish", "cost": 2900, "from": ["rolling_pin", "tomato"], "stats": {"ad": 40, "hp": 350, "haste": 15}},
	"grater": {"name": "Grater of Ruin", "cost": 2700, "from": ["scooter_gloves", "rolling_pin"], "stats": {"ad": 30, "aspd": 0.25, "ls": 0.06}, "unique": "giant", "desc": "Attacks shave off 4% of the target's current health."},
	# Magic
	"limoncello": {"name": "Limoncello Flask", "cost": 2900, "from": ["moka", "espresso"], "stats": {"ap": 85, "haste": 15}},
	"dream_book": {"name": "Grandmother's Dream Book", "cost": 2700, "from": ["moka", "lemon"], "stats": {"ap": 70, "mana": 500, "mreg": 1.5, "haste": 20}},
	"chilli_oil": {"name": "Chilli Oil", "cost": 2700, "from": ["moka", "espresso"], "stats": {"ap": 65, "mpen": 0.35}, "desc": "Gets into everything. Ignores 35% of magic resist."},
	"opening_night": {"name": "Opening Night Crown", "cost": 3400, "from": ["moka", "moka"], "stats": {"ap": 120}, "unique": "amp", "desc": "Increases your ability power by 20%."},
	"granita": {"name": "Lemon Granita", "cost": 2600, "from": ["moka", "tomato"], "stats": {"ap": 60, "hp": 300}, "unique": "chill", "desc": "Brain freeze: your abilities slow heroes by 20% for 1s."},
	"sfogliatella": {"name": "Tray of Sfogliatelle", "cost": 2200, "from": ["espresso", "lemon"], "stats": {"ap": 40, "haste": 15, "mreg": 1.6}, "unique": "healpower", "desc": "Nobody says no. Your heals and shields are 20% stronger."},
	# Defense
	"sea_urchin": {"name": "Sea Urchin Plate", "cost": 2700, "from": ["pan_lid", "tomato"], "stats": {"armor": 55, "hp": 300}, "unique": "thorns", "desc": "Do not touch. Attackers take magic damage."},
	"laundry_cape": {"name": "Sheet off the Line", "cost": 2700, "from": ["apron", "tomato"], "stats": {"mr": 55, "hp": 350, "hreg": 2.5}},
	"parmigiana": {"name": "Aubergine Parmigiana", "cost": 2900, "from": ["tomato", "tomato"], "stats": {"hp": 750, "hreg": 3.0}},
	"drain_cover": {"name": "Street Drain Cover", "cost": 2800, "from": ["pan_lid", "apron"], "stats": {"armor": 40, "mr": 40, "haste": 15}},
	"coffee_tray": {"name": "Coffee Tray", "cost": 2100, "from": ["tomato", "pan_lid"], "stats": {"hp": 280, "armor": 30, "ms": 0.15, "haste": 15}},
}

const STAT_LABEL := {
	"ad": "attack damage", "ap": "ability power", "hp": "health", "mana": "mana", "armor": "armor", "mr": "magic resist",
	"aspd": "attack speed", "ms": "move speed", "crit": "critical chance", "ls": "life steal", "haste": "ability haste",
	"apen": "armor penetration", "mpen": "magic penetration", "hreg": "health per second", "mreg": "mana per second"}

## Default build order per play style. Bots reorder the defensive picks to fit the enemy team.
const BUILDS := {
	"tank": ["boots_guard", "sea_urchin", "laundry_cape", "parmigiana", "drain_cover", "swordfish"],
	"fighter": ["boots_guard", "swordfish", "grater", "sea_urchin", "laundry_cape", "parmigiana"],
	"assassin": ["boots_haste", "swordfish", "long_peel", "pizza_wheel", "red_horn", "drain_cover"],
	"mage": ["boots_haste", "dream_book", "limoncello", "opening_night", "chilli_oil", "granita"],
	"marksman": ["boots_war", "long_peel", "mandolin", "red_horn", "pizza_wheel", "grater"],
	"healer": ["boots_haste", "sfogliatella", "granita", "dream_book", "limoncello", "laundry_cape"],
	"support_tank": ["boots_guard", "coffee_tray", "drain_cover", "laundry_cape", "sea_urchin", "parmigiana"],
}

static func price(id: String, owned: Array) -> int:
	var cost: int = DB[id].cost
	var pool := owned.duplicate()
	for c: String in DB[id].get("from", []):
		if pool.has(c):
			pool.erase(c)
			cost -= int(DB[c].cost)
	return cost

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
