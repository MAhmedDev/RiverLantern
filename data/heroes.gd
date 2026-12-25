class_name Heroes extends RefCounted
## Hero roster. Values written as [a, b] mean "a at rank 1, plus b per extra rank".
##
## Ability kinds:
##   line  - projectile along a direction (pierce, count+spread for fans)
##   blast - circle on the ground after a delay
##   nova  - circle around the caster
##   cone  - wedge in front of the caster
##   dash  - move in a direction, optionally hitting things on the way
##   buff  - empowers the caster
##   ally  - heals or shields a friendly hero
##   zone  - lingering area
## on-hit effects: slow [amount, seconds], stun seconds, root seconds, push [distance, seconds] (negative pulls)
##
## Skill details (each hero has one thing a practised player does that a beginner does not; "trick" says it in words):
##   reset     - readies the weapon at once: attack, ability, attack
##   from_dash - damage multiplier when the wind-up was started during a dash
##   tip       - [share of range, multiplier] for targets in the outer part of a cone
##   core      - [share of radius, multiplier] for targets in the middle of a blast
##   prism     - slot of the area whose centre splits this shot
##   grinds    - hitting a hero counts toward the every-third-attack bonus
##   extend    - seconds added to a stun that is already running
##   catch     - a shield that soaks a hero's hit in its first moments dazzles the attacker
##   anytime   - may be used in the middle of another cast

const ROLES := ["ridge", "jungle", "mid", "carry", "support"]
const ROLE_NAMES := {"ridge": "Ridge Road", "jungle": "Jungle", "mid": "Causeway", "carry": "Marsh Walk - Carry", "support": "Marsh Walk - Support"}
const ROLE_LANE := {"ridge": 0, "mid": 1, "carry": 2, "support": 2, "jungle": -1}

const DB := {
	"brannoc": {
		"name": "Brannoc", "title": "the Kilnguard", "role": "ridge", "style": "tank",
		"blurb": "A knight who sealed himself inside a walking furnace. Slow to anger, impossible to cool.",
		"color": Color(0.93, 0.42, 0.16), "accent": Color(0.32, 0.30, 0.34),
		"hp": [660, 104], "mana": [300, 40], "ad": [63, 3.4], "armor": [36, 4.6], "mr": [32, 1.9], "aspd": [0.66, 0.022],
		"ms": 3.4, "range": 1.7, "hreg": 1.7, "mreg": 1.6,
		"trick": "Press Slag Swing during Kiln Charge. It lands as you arrive and hits 40% harder.",
		"passive": {"id": "laststand", "name": "Banked Heat", "desc": "Dropping below 35% health grants a shield worth 18% of maximum health. 70s cooldown."},
		"abilities": [
			{"name": "Slag Swing", "kind": "cone", "desc": "Sweep molten slag in front of you, slowing everything hit. Started during Kiln Charge, it hits 40% harder.", "from_dash": 1.4, "range": 4.2, "angle": 80, "cast": 0.25, "cd": [7, -0.6], "mana": [35, 3], "dmg": [80, 43], "ad": 0.7, "type": "phys", "slow": [0.25, 1.5]},
			{"name": "Stoke", "kind": "buff", "desc": "Harden your shell with a shield and pick up speed.", "cast": 0.0, "cd": [14, -1.0], "mana": [50, 0], "shield": [80, 45], "shield_hp": 0.07, "haste": [0.18, 2.5], "dur": 3.5},
			{"name": "Kiln Charge", "kind": "dash", "desc": "Lower your shoulder, then charge. The first enemy hero struck is stunned.", "range": 7.0, "speed": 15, "width": 0.7, "cast": 0.35, "cd": [15, -1.0], "mana": [60, 0], "dmg": [60, 35], "ad": 0.5, "type": "phys", "stun": 1.0, "stop": true},
			{"name": "Meltdown", "kind": "zone", "desc": "Vent the furnace. The ground around you burns and slows enemies.", "self": true, "follow": true, "range": 0, "radius": 5.0, "dur": 5.0, "cast": 0.25, "cd": [110, -15], "mana": [100, 0], "dps": [60, 35], "ap": 0.15, "ad": 0.25, "type": "magic", "slow": [0.35, 0.6]},
		]},
	"ondra": {
		"name": "Ondra", "title": "the Millstone", "role": "ridge", "style": "fighter",
		"blurb": "The miller's daughter carries the mill now. She has opinions about who deserves flour.",
		"color": Color(0.80, 0.74, 0.60), "accent": Color(0.45, 0.28, 0.18),
		"hp": [630, 98], "mana": [290, 38], "ad": [67, 3.8], "armor": [33, 4.2], "mr": [32, 1.8], "aspd": [0.68, 0.028],
		"ms": 3.4, "range": 1.8, "hreg": 1.6, "mreg": 1.6,
		"trick": "Attack, Full Turn, attack. Full Turn readies your weapon and counts toward Grind Down.",
		"passive": {"id": "third_hit", "name": "Grind Down", "desc": "Every third attack deals bonus damage equal to 5% of the target's maximum health."},
		"abilities": [
			{"name": "Rolling Stone", "kind": "line", "desc": "Bowl a grindstone that tears through everything in a line.", "range": 9, "width": 0.9, "speed": 13, "pierce": true, "cast": 0.25, "cd": [9, -0.7], "mana": [45, 3], "dmg": [75, 42], "ad": 0.75, "type": "phys", "slow": [0.3, 1.5]},
			{"name": "Full Turn", "kind": "nova", "desc": "Swing the millstone in a full circle and heal for each hero hit. Readies your weapon, and counts as a hit for Grind Down.", "reset": true, "grinds": true, "radius": 3.4, "cast": 0.3, "cd": [9, -0.8], "mana": [45, 3], "dmg": [60, 35], "ad": 0.8, "type": "phys", "heal_per": [45, 25]},
			{"name": "Shoulder Through", "kind": "dash", "desc": "Barge forward, damaging enemies and knocking them aside.", "push": [1.4, 0.3], "range": 5, "speed": 14, "width": 1.0, "cd": [14, -1.2], "mana": [45, 0], "dmg": [50, 30], "ad": 0.5, "type": "phys"},
			{"name": "Runaway Wheel", "kind": "line", "desc": "Release the great wheel. It stuns every enemy it rolls over.", "range": 17, "width": 1.7, "speed": 14, "pierce": true, "cast": 0.5, "cd": [110, -15], "mana": [100, 0], "dmg": [180, 110], "ad": 0.9, "type": "phys", "stun": 1.25},
		]},
	"kessa": {
		"name": "Kessa", "title": "the Thornrunner", "role": "jungle", "style": "assassin",
		"blurb": "She grew up faster than the briars did. The briars have never forgiven her.",
		"color": Color(0.38, 0.72, 0.30), "accent": Color(0.55, 0.16, 0.30),
		"hp": [600, 92], "mana": [280, 38], "ad": [66, 3.7], "armor": [31, 4.0], "mr": [31, 1.6], "aspd": [0.70, 0.030],
		"ms": 3.5, "range": 1.7, "hreg": 1.6, "mreg": 1.7,
		"trick": "Attack, Undergrowth, attack. Undergrowth readies your weapon at once.",
		"passive": {"id": "execute", "name": "Finish the Hunt", "desc": "Deals 14% more damage to targets below 45% health."},
		"abilities": [
			{"name": "Bramble Dart", "kind": "line", "desc": "Throw a barbed dart that slows the first enemy hit.", "range": 8.5, "width": 0.5, "speed": 15.5, "cast": 0.2, "cd": [8, -0.7], "mana": [35, 2], "dmg": [85, 42], "ad": 0.85, "type": "phys", "slow": [0.3, 1.75]},
			{"name": "Undergrowth", "kind": "buff", "desc": "Slip through the brush: your weapon is ready at once, your next attack hits much harder, and you move faster.", "reset": true, "cast": 0.0, "cd": [11, -0.9], "mana": [35, 0], "haste": [0.32, 3.0], "empower": [55, 32], "empower_ad": 0.5, "dur": 4.0},
			{"name": "Pounce", "kind": "dash", "desc": "Leap forward and slash whatever you land on.", "range": 5.8, "speed": 19, "width": 1.1, "cd": [12, -1.1], "mana": [45, 0], "dmg": [65, 35], "ad": 0.6, "type": "phys"},
			{"name": "Hundred Thorns", "kind": "nova", "desc": "Burst into a storm of thorns around you.", "radius": 4.2, "cast": 0.4, "cd": [90, -12], "mana": [100, 0], "dmg": [200, 120], "ad": 1.25, "type": "phys", "slow": [0.4, 1.5]},
		]},
	"hobb": {
		"name": "Hobb", "title": "the Hollow Stag", "role": "jungle", "style": "tank",
		"blurb": "Something moved into the old stag after the winter. It is polite, and very strong.",
		"color": Color(0.46, 0.36, 0.26), "accent": Color(0.45, 0.85, 0.72),
		"hp": [670, 104], "mana": [290, 40], "ad": [63, 3.3], "armor": [35, 4.4], "mr": [32, 1.9], "aspd": [0.67, 0.024],
		"ms": 3.45, "range": 1.8, "hreg": 1.8, "mreg": 1.7,
		"trick": "Fight from the edge of your reach: the tips of Antler Sweep hit 40% harder.",
		"passive": {"id": "regen", "name": "Deep Roots", "desc": "After 5s out of combat, regenerate 2% of maximum health per second."},
		"abilities": [
			{"name": "Antler Sweep", "kind": "cone", "desc": "Rake a wide arc with spectral antlers. The tips hit 40% harder.", "tip": [0.58, 1.4], "range": 3.8, "angle": 120, "cast": 0.2, "cd": [6, -0.45], "mana": [30, 2], "dmg": [70, 36], "ad": 0.7, "type": "magic"},
			{"name": "Moss Hide", "kind": "buff", "desc": "Grow a thick hide that absorbs damage and restores health.", "cast": 0.0, "cd": [14, -1.0], "mana": [45, 0], "shield": [70, 40], "shield_hp": 0.06, "heal": [40, 25], "dur": 4.0},
			{"name": "Stampede", "kind": "dash", "desc": "Rear up, then gallop ahead, stunning the first enemy hero in the way.", "range": 7.5, "speed": 14, "width": 0.7, "cast": 0.3, "cd": [16, -1.1], "mana": [55, 0], "dmg": [55, 35], "ad": 0.4, "type": "magic", "stun": 0.9, "stop": true},
			{"name": "Root Court", "kind": "blast", "desc": "Call roots out of the ground, holding every enemy in the area.", "range": 9, "radius": 3.0, "delay": 1.0, "cast": 0.25, "cd": [110, -15], "mana": [100, 0], "dmg": [170, 105], "ad": 0.6, "type": "magic", "root": 1.9},
		]},
	"iveth": {
		"name": "Iveth", "title": "the Glasswright", "role": "mid", "style": "mage",
		"blurb": "Every window in the capital was hers. When the city fell she asked for them back.",
		"color": Color(0.42, 0.78, 0.95), "accent": Color(0.93, 0.70, 0.95),
		"hp": [560, 86], "mana": [420, 45], "ad": [52, 2.8], "armor": [24, 4.0], "mr": [30, 1.3], "aspd": [0.63, 0.016],
		"ms": 3.35, "range": 5.4, "hreg": 1.2, "mreg": 2.6,
		"trick": "Send Shard Lance through the heart of a growing Prism Bloom. It splits in three, stronger and longer.",
		"passive": {"id": "combo", "name": "Refraction", "desc": "Hitting a hero with an ability makes your next ability on them within 4s deal 15% more damage."},
		"abilities": [
			{"name": "Shard Lance", "kind": "line", "desc": "Fire a spear of glass at the first enemy hit. Passing through the heart of a growing Prism Bloom splits it in three, each 25% stronger.", "prism": 1, "range": 10.5, "width": 0.5, "speed": 16, "cast": 0.25, "cd": [6.5, -0.6], "mana": [50, 5], "dmg": [100, 55], "ap": 0.85, "type": "magic"},
			{"name": "Prism Bloom", "kind": "blast", "desc": "Grow a crystal that bursts after a moment, slowing enemies.", "range": 9.5, "radius": 2.4, "delay": 0.75, "cast": 0.2, "cd": [10, -0.9], "mana": [65, 5], "dmg": [75, 45], "ap": 0.7, "type": "magic", "slow": [0.35, 1.5]},
			{"name": "Mirror Step", "kind": "dash", "desc": "Step through a pane of glass.", "range": 4.8, "speed": 24, "width": 0.0, "cd": [19, -1.8], "mana": [70, 0]},
			{"name": "Shatterfall", "kind": "blast", "desc": "Drop a cathedral window on a wide area.", "range": 12, "radius": 3.6, "delay": 1.1, "cast": 0.3, "cd": [95, -13], "mana": [100, 0], "dmg": [240, 135], "ap": 1.0, "type": "magic", "slow": [0.5, 1.5]},
		]},
	"quill": {
		"name": "Quill", "title": "the Storm Clerk", "role": "mid", "style": "mage",
		"blurb": "Weather is only paperwork that nobody has filed correctly.",
		"color": Color(0.35, 0.38, 0.78), "accent": Color(0.98, 0.88, 0.35),
		"hp": [570, 88], "mana": [410, 44], "ad": [53, 2.8], "armor": [25, 4.0], "mr": [30, 1.3], "aspd": [0.64, 0.018],
		"ms": 3.35, "range": 5.3, "hreg": 1.2, "mreg": 2.6,
		"trick": "Attack between spells. Each ability readies your weapon and charges the next hit.",
		"passive": {"id": "spellblade", "name": "Duly Noted", "desc": "Casting an ability readies your weapon, and your next attack deals bonus magic damage equal to 25 + 5 per level + 35% ability power."},
		"abilities": [
			{"name": "Static Memo", "kind": "line", "desc": "Send a crackling memo that passes through every enemy.", "range": 9.5, "width": 0.65, "speed": 14.5, "pierce": true, "cast": 0.25, "cd": [6.5, -0.55], "mana": [50, 5], "dmg": [80, 48], "ap": 0.7, "type": "magic"},
			{"name": "Filed Thunder", "kind": "blast", "desc": "File a thunderbolt for delivery at a location. Stuns.", "range": 9, "radius": 1.9, "delay": 0.8, "cast": 0.2, "cd": [14, -1.1], "mana": [70, 5], "dmg": [70, 42], "ap": 0.6, "type": "magic", "stun": 1.0},
			{"name": "Red Tape", "kind": "line", "desc": "Bind the first enemy hit in place.", "range": 9, "width": 0.55, "speed": 15.5, "cast": 0.25, "cd": [14, -1.1], "mana": [60, 0], "dmg": [55, 35], "ap": 0.5, "type": "magic", "root": 1.3},
			{"name": "Final Notice", "kind": "line", "desc": "An enormous bolt that crosses the battlefield.", "range": 34, "width": 1.3, "speed": 30, "pierce": true, "cast": 0.6, "cd": [100, -14], "mana": [100, 0], "dmg": [240, 125], "ap": 0.9, "type": "magic"},
		]},
	"tamsin": {
		"name": "Tamsin Reed", "title": "the Longshot", "role": "carry", "style": "marksman",
		"blurb": "She has missed exactly once and will tell you about the wind that day.",
		"color": Color(0.80, 0.30, 0.34), "accent": Color(0.90, 0.80, 0.55),
		"hp": [580, 90], "mana": [300, 38], "ad": [60, 3.2], "armor": [25, 4.1], "mr": [29, 1.2], "aspd": [0.68, 0.032],
		"ms": 3.35, "range": 5.9, "hreg": 1.2, "mreg": 1.6,
		"trick": "Attack, Backstep, attack. Backstep readies your weapon at once.",
		"passive": {"id": "longshot", "name": "Steady Hand", "desc": "Attacks deal up to 15% more damage the farther away the target is."},
		"abilities": [
			{"name": "Broadhead", "kind": "line", "desc": "A heavy bolt that pierces everything in its path.", "range": 11.5, "width": 0.5, "speed": 18, "pierce": true, "cast": 0.3, "cd": [8.5, -0.6], "mana": [50, 5], "dmg": [75, 48], "ad": 1.2, "type": "phys"},
			{"name": "Quick Crank", "kind": "buff", "desc": "Wind the crossbow for a burst of attack speed.", "cast": 0.0, "cd": [15, -1.0], "mana": [40, 0], "aspd": [0.35, 0.10], "dur": 5.0},
			{"name": "Backstep", "kind": "dash", "desc": "Hop a short distance and ready your weapon at once. Your next attack hits harder.", "reset": true, "empower": [20, 18], "empower_ad": 0.35, "dur": 3.0, "range": 4.2, "speed": 18, "width": 0.0, "cd": [17, -1.5], "mana": [50, 0]},
			{"name": "Bolt Storm", "kind": "line", "desc": "Loose a fan of seven piercing bolts.", "range": 11, "width": 0.6, "speed": 22, "pierce": true, "count": 7, "spread": 46, "cast": 0.4, "cd": [95, -13], "mana": [100, 0], "dmg": [170, 100], "ad": 1.1, "type": "phys", "slow": [0.3, 1.5]},
		]},
	"fenwick": {
		"name": "Fenwick", "title": "the Powder Fisher", "role": "carry", "style": "marksman",
		"blurb": "Why wait for a bite when you have forty pounds of black powder and a boat you never liked?",
		"color": Color(0.20, 0.52, 0.56), "accent": Color(0.96, 0.62, 0.22),
		"hp": [590, 91], "mana": [310, 38], "ad": [61, 3.3], "armor": [26, 4.1], "mr": [29, 1.2], "aspd": [0.66, 0.030],
		"ms": 3.35, "range": 5.6, "hreg": 1.2, "mreg": 1.6,
		"trick": "Slow them with Barbed Line, then drop the keg on their head. The middle of a blast hits 40% harder.",
		"passive": {"id": "burn", "name": "Powder Burn", "desc": "Attacks set heroes alight for 18 + 15% attack damage over 3s."},
		"abilities": [
			{"name": "Keg Toss", "kind": "blast", "desc": "Lob a keg that explodes on landing. A direct hit deals 40% more.", "core": [0.45, 1.4], "range": 8.5, "radius": 2.1, "delay": 0.55, "cast": 0.2, "cd": [8, -0.6], "mana": [50, 5], "dmg": [80, 45], "ad": 0.9, "type": "phys"},
			{"name": "Barbed Line", "kind": "line", "desc": "Cast a hooked line that badly slows the first enemy hit.", "range": 9.5, "width": 0.5, "speed": 16, "cast": 0.25, "cd": [13, -1.0], "mana": [45, 0], "dmg": [65, 36], "ad": 0.6, "type": "phys", "slow": [0.5, 1.75]},
			{"name": "Slick Deck", "kind": "buff", "desc": "Slide around the battlefield with extra speed and faster attacks.", "cast": 0.0, "cd": [16, -1.2], "mana": [45, 0], "haste": [0.25, 2.5], "aspd": [0.25, 0.08], "dur": 4.0},
			{"name": "Depth Charge", "kind": "blast", "desc": "Launch the big one a very long way. A direct hit deals 40% more.", "core": [0.45, 1.4], "range": 18, "radius": 3.4, "delay": 1.0, "cast": 0.35, "cd": [95, -13], "mana": [100, 0], "dmg": [220, 120], "ad": 1.2, "type": "phys", "slow": [0.4, 1.5]},
		]},
	"maren": {
		"name": "Maren", "title": "the Lamplighter", "role": "support", "style": "healer",
		"blurb": "Someone has to go out in the dark and light them all again. She hums while she does it.",
		"color": Color(0.98, 0.82, 0.42), "accent": Color(0.30, 0.34, 0.52),
		"hp": [560, 86], "mana": [400, 48], "ad": [50, 2.6], "armor": [26, 4.1], "mr": [31, 1.4], "aspd": [0.64, 0.018],
		"ms": 3.35, "range": 5.4, "hreg": 1.3, "mreg": 3.0,
		"trick": "Raise Hooded Lamp just before a hit lands. It dazzles the attacker and is ready again sooner.",
		"passive": {"id": "kindle", "name": "Kindled", "desc": "Allies you heal or shield move 15% faster for 2s."},
		"abilities": [
			{"name": "Flicker", "kind": "line", "desc": "Throw a spark that slows the first enemy hit.", "range": 9.5, "width": 0.5, "speed": 16, "cast": 0.25, "cd": [8, -0.6], "mana": [45, 4], "dmg": [85, 45], "ap": 0.6, "type": "magic", "slow": [0.35, 1.75]},
			{"name": "Warm Glow", "kind": "ally", "desc": "Heal an allied hero.", "range": 8, "cast": 0.15, "cd": [10, -0.6], "mana": [65, 6], "heal": [70, 34], "ap": 0.45},
			{"name": "Hooded Lamp", "kind": "ally", "desc": "Shield an allied hero. If it stops a hero's hit within 0.4s, the attacker is dazzled and half the cooldown returns.", "catch": true, "range": 8, "cast": 0.0, "cd": [11, -0.8], "mana": [55, 4], "shield": [70, 38], "ap": 0.45, "dur": 2.5},
			{"name": "Daybreak", "kind": "nova", "desc": "Flare brightly: heal nearby allies, push enemies back and slow them.", "push": [2.4, 0.4], "radius": 7.0, "cast": 0.25, "cd": [120, -16], "mana": [100, 0], "dmg": [120, 70], "ap": 0.5, "type": "magic", "slow": [0.45, 2.0], "ally_heal": [160, 100]},
		]},
	"osk": {
		"name": "Osk", "title": "the Bellringer", "role": "support", "style": "tank",
		"blurb": "The bell tolls for whoever is standing closest to Osk.",
		"color": Color(0.72, 0.55, 0.24), "accent": Color(0.26, 0.34, 0.40),
		"hp": [640, 100], "mana": [320, 42], "ad": [58, 3.0], "armor": [36, 4.5], "mr": [32, 1.8], "aspd": [0.62, 0.020],
		"ms": 3.4, "range": 1.8, "hreg": 1.7, "mreg": 2.0,
		"trick": "Stun with Clapper Throw, then Toll before it wears off. Toll makes the stun last longer.",
		"passive": {"id": "aura", "name": "Resonance", "desc": "Nearby allied heroes gain 12 armor and 12 magic resist."},
		"abilities": [
			{"name": "Clapper Throw", "kind": "line", "desc": "Hurl the bell's clapper, stunning the first enemy hit.", "range": 9, "width": 0.6, "speed": 17, "cast": 0.3, "cd": [15, -1.1], "mana": [60, 3], "dmg": [80, 42], "ap": 0.5, "type": "magic", "stun": 1.1},
			{"name": "Bronze Vow", "kind": "ally", "desc": "Shield an allied hero with ringing bronze.", "range": 7.5, "cast": 0.0, "cd": [13, -0.9], "mana": [55, 3], "shield": [75, 40], "shield_hp": 0.04, "ap": 0.3, "dur": 3.0},
			{"name": "Toll", "kind": "nova", "desc": "Strike the bell. Enemies around you are slowed, and any that are stunned take 40% more and stay stunned 0.6s longer.", "extend": 0.6, "radius": 4.0, "cast": 0.2, "cd": [10, -0.7], "mana": [45, 3], "dmg": [60, 34], "ap": 0.4, "type": "magic", "slow": [0.4, 1.5]},
			{"name": "Last Bell", "kind": "nova", "desc": "One deafening note stuns every enemy nearby.", "radius": 5.2, "delay": 0.45, "cast": 0.2, "cd": [120, -16], "mana": [100, 0], "dmg": [150, 100], "ap": 0.6, "type": "magic", "stun": 1.5},
		]},
}

const BLINK := {"name": "Blink", "kind": "blink", "desc": "Instantly appear a short distance away. Works in the middle of a cast.", "anytime": true, "range": 4.2, "cd": [240, 0], "mana": [0, 0]}
const MEND := {"name": "Mend", "kind": "mend", "desc": "Heal yourself and the most wounded ally nearby, and move faster briefly.", "range": 8.0, "cd": [200, 0], "mana": [0, 0]}

static func val(a: Variant, rank: int) -> float:
	if a is Array:
		return a[0] + a[1] * maxi(0, rank - 1)
	return float(a)

## Bonus damage of Quill's passive.
static func duly_noted(level: int, ap: float) -> float:
	return 25.0 + 5.0 * level + 0.35 * ap

static func ability(hero: String, slot: int) -> Dictionary:
	if slot == 4:
		return BLINK
	if slot == 5:
		return MEND
	return DB[hero].abilities[slot]

static func for_role(role: String) -> Array:
	return DB.keys().filter(func(k: String) -> bool: return DB[k].role == role)
