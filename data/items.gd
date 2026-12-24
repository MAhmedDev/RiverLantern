class_name Items extends RefCounted
## Item shop. "from" lists components whose price is deducted if owned.

const DB := {
	# Components
	"whetstone": {"name": "Whetstone", "cost": 350, "stats": {"ad": 10}},
	"iron_bill": {"name": "Iron Billhook", "cost": 900, "stats": {"ad": 25}},
	"amber": {"name": "Amber Bead", "cost": 400, "stats": {"ap": 20}},
	"storm_jar": {"name": "Storm Jar", "cost": 1000, "stats": {"ap": 45}},
	"buckler": {"name": "Oak Buckler", "cost": 300, "stats": {"armor": 18}},
	"cloak": {"name": "Wool Cloak", "cost": 400, "stats": {"mr": 24}},
	"red_root": {"name": "Red Root", "cost": 400, "stats": {"hp": 150}},
	"gloves": {"name": "Quick Gloves", "cost": 350, "stats": {"aspd": 0.14}},
	"pearl": {"name": "River Pearl", "cost": 350, "stats": {"mana": 220, "mreg": 0.8}},
	"boots": {"name": "Road Boots", "cost": 300, "stats": {"ms": 0.25}},
	# Boots upgrades
	"boots_haste": {"name": "Courier's Boots", "cost": 950, "from": ["boots"], "stats": {"ms": 0.45, "haste": 15}},
	"boots_war": {"name": "Hobnail Boots", "cost": 1050, "from": ["boots", "gloves"], "stats": {"ms": 0.45, "aspd": 0.32}},
	"boots_guard": {"name": "Shinplate Boots", "cost": 1050, "from": ["boots", "buckler"], "stats": {"ms": 0.45, "armor": 25}},
	"boots_ward": {"name": "Felted Boots", "cost": 1050, "from": ["boots", "cloak"], "stats": {"ms": 0.45, "mr": 28}},
	# Attack
	"harrow": {"name": "Harrow Blade", "cost": 2900, "from": ["iron_bill", "whetstone"], "stats": {"ad": 55, "ls": 0.13}, "desc": "Heals you for part of your attack damage."},
	"gale": {"name": "Galestring", "cost": 2700, "from": ["gloves", "whetstone"], "stats": {"aspd": 0.38, "crit": 0.25, "ms": 0.12}},
	"sunder": {"name": "Sunderpike", "cost": 2900, "from": ["iron_bill", "whetstone"], "stats": {"ad": 40, "crit": 0.2, "apen": 0.30}, "desc": "Ignores 30% of armor."},
	"verdict": {"name": "The Verdict", "cost": 3200, "from": ["iron_bill", "iron_bill"], "stats": {"ad": 65, "crit": 0.25}, "unique": "critdmg", "desc": "Critical strikes deal 40% more damage."},
	"reaver": {"name": "Marsh Reaver", "cost": 2900, "from": ["iron_bill", "red_root"], "stats": {"ad": 40, "hp": 350, "haste": 15}},
	"wolfjaw": {"name": "Wolfjaw", "cost": 2700, "from": ["gloves", "iron_bill"], "stats": {"ad": 30, "aspd": 0.25, "ls": 0.06}, "unique": "giant", "desc": "Attacks deal 4% of the target's current health."},
	# Magic
	"lens": {"name": "Burning Lens", "cost": 2900, "from": ["storm_jar", "amber"], "stats": {"ap": 85, "haste": 15}},
	"tome": {"name": "Tidal Almanac", "cost": 2700, "from": ["storm_jar", "pearl"], "stats": {"ap": 70, "mana": 500, "mreg": 1.5, "haste": 20}},
	"needle": {"name": "Hollow Needle", "cost": 2700, "from": ["storm_jar", "amber"], "stats": {"ap": 65, "mpen": 0.35}, "desc": "Ignores 35% of magic resist."},
	"crown": {"name": "Glass Crown", "cost": 3400, "from": ["storm_jar", "storm_jar"], "stats": {"ap": 120}, "unique": "amp", "desc": "Increases your ability power by 20%."},
	"frostbell": {"name": "Frostbell", "cost": 2600, "from": ["storm_jar", "red_root"], "stats": {"ap": 60, "hp": 300}, "unique": "chill", "desc": "Your abilities slow heroes by 20% for 1s."},
	"censer": {"name": "Pilgrim's Censer", "cost": 2200, "from": ["amber", "pearl"], "stats": {"ap": 40, "haste": 15, "mreg": 1.6}, "unique": "healpower", "desc": "Your heals and shields are 20% stronger."},
	# Defense
	"bulwark": {"name": "Briar Bulwark", "cost": 2700, "from": ["buckler", "red_root"], "stats": {"armor": 55, "hp": 300}, "unique": "thorns", "desc": "Attackers take magic damage."},
	"mantle": {"name": "Stormproof Mantle", "cost": 2700, "from": ["cloak", "red_root"], "stats": {"mr": 55, "hp": 350, "hreg": 2.5}},
	"heartwood": {"name": "Heartwood", "cost": 2900, "from": ["red_root", "red_root"], "stats": {"hp": 750, "hreg": 3.0}},
	"twinplate": {"name": "Twin Plate", "cost": 2800, "from": ["buckler", "cloak"], "stats": {"armor": 40, "mr": 40, "haste": 15}},
	"beacon": {"name": "Wayfarer's Beacon", "cost": 2100, "from": ["red_root", "buckler"], "stats": {"hp": 280, "armor": 30, "ms": 0.15, "haste": 15}},
}

const STAT_LABEL := {
	"ad": "attack damage", "ap": "ability power", "hp": "health", "mana": "mana", "armor": "armor", "mr": "magic resist",
	"aspd": "attack speed", "ms": "move speed", "crit": "critical chance", "ls": "life steal", "haste": "ability haste",
	"apen": "armor penetration", "mpen": "magic penetration", "hreg": "health per second", "mreg": "mana per second"}

## Default build order per play style. Bots reorder the defensive picks to fit the enemy team.
const BUILDS := {
	"tank": ["boots_guard", "bulwark", "mantle", "heartwood", "twinplate", "reaver"],
	"fighter": ["boots_guard", "reaver", "wolfjaw", "bulwark", "mantle", "heartwood"],
	"assassin": ["boots_haste", "reaver", "harrow", "sunder", "verdict", "twinplate"],
	"mage": ["boots_haste", "tome", "lens", "crown", "needle", "frostbell"],
	"marksman": ["boots_war", "harrow", "gale", "verdict", "sunder", "wolfjaw"],
	"healer": ["boots_haste", "censer", "frostbell", "tome", "lens", "mantle"],
	"support_tank": ["boots_guard", "beacon", "twinplate", "mantle", "bulwark", "heartwood"],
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
