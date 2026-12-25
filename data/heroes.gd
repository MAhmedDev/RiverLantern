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

const ROLES := ["steps", "alleys", "mid", "carry", "support"]
const ROLE_NAMES := {"steps": "The Hundred Steps", "alleys": "The Alleys", "mid": "Spaccanapoli", "carry": "The Seafront - Carry", "support": "The Seafront - Support"}
const ROLE_LANE := {"steps": 0, "mid": 1, "carry": 2, "support": 2, "alleys": -1}

const DB := {
	"gennaro": {
		"name": "Gennaro", "title": "the Walking Oven", "role": "steps", "style": "tank",
		"blurb": "Forty years a pizzaiolo. The day they told him his oven was too old to keep, he strapped it on his back and walked out with it.",
		"color": Color(0.94, 0.45, 0.18), "accent": Color(0.93, 0.90, 0.84),
		"hp": [660, 104], "mana": [300, 40], "ad": [66, 3.6], "armor": [36, 4.6], "mr": [32, 1.9], "aspd": [0.66, 0.022],
		"ms": 3.4, "range": 1.7, "hreg": 1.7, "mreg": 1.6,
		"passive": {"id": "laststand", "name": "Still Warm", "desc": "Dropping below 35% health bakes a fresh crust around him: a shield worth 22% of maximum health. 70s cooldown."},
		"abilities": [
			{"name": "Peel Slap", "kind": "cone", "desc": "Swing the long peel in a wide arc and slow everyone it slaps.", "range": 4.2, "angle": 80, "cast": 0.25, "cd": [7, -0.6], "mana": [35, 3], "dmg": [75, 42], "ad": 0.8, "type": "phys", "slow": [0.25, 1.5]},
			{"name": "Calzone", "kind": "buff", "desc": "Fold the crust shut: gain a shield and pick up speed.", "cast": 0.0, "cd": [14, -1.0], "mana": [50, 0], "shield": [80, 45], "shield_hp": 0.07, "haste": [0.18, 2.5], "dur": 3.5},
			{"name": "Hot Tray, Coming Through", "kind": "dash", "desc": "Charge ahead shouting. The first enemy hero struck is stunned.", "range": 6.5, "speed": 15, "width": 1.0, "cd": [15, -1.0], "mana": [60, 0], "dmg": [60, 35], "ad": 0.5, "type": "phys", "stun": 1.0, "stop": true},
			{"name": "Four Hundred Degrees", "kind": "zone", "desc": "Open the oven door. The ground around him burns and slows enemies.", "self": true, "follow": true, "range": 0, "radius": 5.0, "dur": 5.0, "cast": 0.25, "cd": [110, -15], "mana": [100, 0], "dps": [66, 40], "ap": 0.15, "ad": 0.25, "type": "magic", "slow": [0.35, 0.6]},
		]},
	"concetta": {
		"name": "Nonna Concetta", "title": "the Big Cheese", "role": "steps", "style": "fighter",
		"blurb": "She has raised five children, eleven grandchildren and one provolone the size of a cartwheel. She worries you are not eating.",
		"color": Color(0.92, 0.76, 0.36), "accent": Color(0.45, 0.22, 0.34),
		"hp": [630, 98], "mana": [290, 38], "ad": [65, 3.7], "armor": [33, 4.2], "mr": [32, 1.8], "aspd": [0.68, 0.028],
		"ms": 3.4, "range": 1.8, "hreg": 1.6, "mreg": 1.6,
		"passive": {"id": "third_hit", "name": "Have You Eaten?", "desc": "Every third attack is a second helping: bonus damage equal to 4% of the target's maximum health."},
		"abilities": [
			{"name": "Rolling Provolone", "kind": "line", "desc": "Bowl a whole cheese down the street. It flattens and slows everything in a line.", "range": 9, "width": 0.9, "speed": 13, "pierce": true, "cast": 0.25, "cd": [9, -0.7], "mana": [45, 3], "dmg": [70, 40], "ad": 0.75, "type": "phys", "slow": [0.3, 1.5]},
			{"name": "Out of My Kitchen", "kind": "nova", "desc": "Swing the rolling pin in a full circle and heal for each hero hit.", "radius": 3.4, "cast": 0.3, "cd": [9, -0.8], "mana": [45, 3], "dmg": [60, 35], "ad": 0.8, "type": "phys", "heal_per": [40, 20]},
			{"name": "I Was in This Queue", "kind": "dash", "desc": "Shove forward with both elbows, damaging enemies and knocking them aside.", "push": [1.4, 0.3], "range": 5, "speed": 14, "width": 1.0, "cd": [14, -1.2], "mana": [45, 0], "dmg": [50, 30], "ad": 0.5, "type": "phys"},
			{"name": "The Good Cheese", "kind": "line", "desc": "Release the one she was saving for Christmas. It stuns every enemy it rolls over.", "range": 17, "width": 1.7, "speed": 14, "pierce": true, "cast": 0.5, "cd": [110, -15], "mana": [100, 0], "dmg": [180, 110], "ad": 0.9, "type": "phys", "stun": 1.25},
		]},
	"nunzia": {
		"name": "Nunzia", "title": "No Brakes", "role": "alleys", "style": "assassin",
		"blurb": "Delivers across the city in nine minutes. The record is nine because that is when the scooter was stolen, by her.",
		"color": Color(0.20, 0.78, 0.72), "accent": Color(0.96, 0.36, 0.22),
		"hp": [600, 92], "mana": [280, 38], "ad": [66, 3.7], "armor": [31, 4.0], "mr": [31, 1.6], "aspd": [0.70, 0.030],
		"ms": 3.5, "range": 1.7, "hreg": 1.6, "mreg": 1.7,
		"passive": {"id": "execute", "name": "Last Slice", "desc": "Deals 14% more damage to targets below 45% health. Scooters never hit her: they give her a tow instead."},
		"abilities": [
			{"name": "Loose Cutter", "kind": "line", "desc": "Throw a spinning pizza cutter that slows the first enemy hit.", "range": 8.5, "width": 0.6, "speed": 20, "cast": 0.2, "cd": [8, -0.7], "mana": [35, 2], "dmg": [75, 38], "ad": 0.8, "type": "phys", "slow": [0.3, 1.75]},
			{"name": "Wrong Way Down", "kind": "buff", "desc": "A one-way street is a suggestion. Move faster, and your next attack hits much harder.", "cast": 0.0, "cd": [11, -0.9], "mana": [35, 0], "haste": [0.32, 3.0], "empower": [55, 32], "empower_ad": 0.5, "dur": 4.0},
			{"name": "Wheelie", "kind": "dash", "desc": "Rev the scooter forward and clip whoever is standing there.", "range": 5.8, "speed": 19, "width": 1.1, "cd": [12, -1.1], "mana": [45, 0], "dmg": [65, 35], "ad": 0.6, "type": "phys"},
			{"name": "Rush Hour", "kind": "nova", "desc": "Spin the scooter on the spot, cutting everything around you and slowing it.", "radius": 4.2, "cast": 0.15, "cd": [90, -12], "mana": [100, 0], "dmg": [190, 115], "ad": 1.2, "type": "phys", "slow": [0.4, 1.5]},
		]},
	"ciuccio": {
		"name": "Ciuccio", "title": "the Stubborn", "role": "alleys", "style": "tank",
		"blurb": "Nobody has ever made this donkey do anything. He has joined your side, which is not the same as listening to you.",
		"color": Color(0.62, 0.56, 0.50), "accent": Color(0.95, 0.80, 0.25),
		"hp": [670, 104], "mana": [290, 40], "ad": [63, 3.3], "armor": [35, 4.4], "mr": [32, 1.9], "aspd": [0.67, 0.024],
		"ms": 3.45, "range": 1.8, "hreg": 1.8, "mreg": 1.7,
		"passive": {"id": "regen", "name": "Siesta", "desc": "After 5s out of combat, regenerate 2% of maximum health per second."},
		"abilities": [
			{"name": "Two Back Hooves", "kind": "cone", "desc": "Kick a wide arc. Physics does the rest.", "range": 3.8, "angle": 120, "cast": 0.2, "cd": [6, -0.45], "mana": [30, 2], "dmg": [74, 38], "ad": 0.7, "type": "magic"},
			{"name": "Thick Skin", "kind": "buff", "desc": "Lay the ears back: absorb damage and restore health.", "cast": 0.0, "cd": [14, -1.0], "mana": [45, 0], "shield": [74, 42], "shield_hp": 0.07, "heal": [40, 25], "dur": 4.0},
			{"name": "Downhill, With Lemons", "kind": "dash", "desc": "Gallop ahead, stunning the first enemy hero in the way.", "range": 7.5, "speed": 14, "width": 1.0, "cd": [16, -1.1], "mana": [55, 0], "dmg": [55, 35], "ad": 0.4, "type": "magic", "stun": 0.9, "stop": true},
			{"name": "Not Moving", "kind": "blast", "desc": "Sit down. The stubbornness spreads, holding every enemy in the area.", "range": 9, "radius": 3.6, "delay": 0.65, "cast": 0.25, "cd": [110, -15], "mana": [100, 0], "dmg": [160, 100], "ad": 0.6, "type": "magic", "root": 1.6},
		]},
	"fiammetta": {
		"name": "Fiammetta", "title": "the High Note", "role": "mid", "style": "mage",
		"blurb": "Three opera houses have asked her to stop. One of them still had windows at the time.",
		"color": Color(0.86, 0.16, 0.30), "accent": Color(0.98, 0.80, 0.42),
		"hp": [560, 86], "mana": [420, 45], "ad": [52, 2.8], "armor": [24, 4.0], "mr": [30, 1.3], "aspd": [0.63, 0.016],
		"ms": 3.35, "range": 5.4, "hreg": 1.2, "mreg": 2.6,
		"passive": {"id": "combo", "name": "Encore", "desc": "Hitting a hero with an ability makes your next ability on them within 4s deal 15% more damage."},
		"abilities": [
			{"name": "High C", "kind": "line", "desc": "A single note, sharp enough to cut. Hits the first enemy in line.", "range": 10.5, "width": 0.65, "speed": 21, "cast": 0.25, "cd": [6.5, -0.6], "mana": [50, 5], "dmg": [82, 46], "ap": 0.78, "type": "magic"},
			{"name": "Crescendo", "kind": "blast", "desc": "Glass hums, then bursts. Damages and slows enemies in the area.", "range": 9.5, "radius": 2.4, "delay": 0.75, "cast": 0.2, "cd": [10, -0.9], "mana": [65, 5], "dmg": [78, 47], "ap": 0.72, "type": "magic", "slow": [0.35, 1.5]},
			{"name": "Exit, Stage Left", "kind": "dash", "desc": "Sweep out of the scene.", "range": 4.8, "speed": 24, "width": 0.0, "cd": [19, -1.8], "mana": [70, 0]},
			{"name": "Bring Down the House", "kind": "blast", "desc": "Drop the grand chandelier on a wide area.", "range": 12, "radius": 4.0, "delay": 0.9, "cast": 0.3, "cd": [95, -13], "mana": [100, 0], "dmg": [220, 125], "ap": 0.95, "type": "magic", "slow": [0.4, 1.5]},
		]},
	"pasquale": {
		"name": "Pasquale", "title": "the Advocate", "role": "mid", "style": "mage",
		"blurb": "He has never lost a case, because none of them has ever finished.",
		"color": Color(0.36, 0.36, 0.62), "accent": Color(0.98, 0.84, 0.40),
		"hp": [570, 88], "mana": [410, 44], "ad": [53, 2.8], "armor": [25, 4.0], "mr": [30, 1.3], "aspd": [0.64, 0.018],
		"ms": 3.35, "range": 5.3, "hreg": 1.2, "mreg": 2.6,
		"passive": {"id": "spellblade", "name": "As I Was Saying", "desc": "After casting an ability, your next attack deals bonus magic damage equal to 20 + 35% ability power."},
		"abilities": [
			{"name": "Strongly Worded Letter", "kind": "line", "desc": "Serve papers that pass through every enemy in line.", "range": 9.5, "width": 0.8, "speed": 16, "pierce": true, "cast": 0.25, "cd": [6.5, -0.55], "mana": [50, 5], "dmg": [65, 40], "ap": 0.62, "type": "magic"},
			{"name": "Objection!", "kind": "blast", "desc": "Slam a stamp down on a spot after a moment. Stuns.", "range": 9, "radius": 1.9, "delay": 0.8, "cast": 0.2, "cd": [14, -1.1], "mana": [70, 5], "dmg": [70, 42], "ap": 0.6, "type": "magic", "stun": 0.9},
			{"name": "Red Tape", "kind": "line", "desc": "Bind the first enemy hit in place.", "range": 9, "width": 0.65, "speed": 17, "cast": 0.25, "cd": [14, -1.1], "mana": [60, 0], "dmg": [55, 35], "ap": 0.5, "type": "magic", "root": 1.0},
			{"name": "Closing Argument", "kind": "line", "desc": "A speech so long it crosses the whole city.", "range": 34, "width": 1.3, "speed": 30, "pierce": true, "cast": 0.6, "cd": [100, -14], "mana": [100, 0], "dmg": [240, 125], "ap": 0.9, "type": "magic"},
		]},
	"carmela": {
		"name": "Carmela", "title": "the Long Shot", "role": "carry", "style": "marksman",
		"blurb": "Learned to shoot between two parked cars. The cars have since moved.",
		"color": Color(0.98, 0.82, 0.20), "accent": Color(0.12, 0.46, 0.32),
		"hp": [570, 88], "mana": [300, 38], "ad": [60, 3.2], "armor": [25, 4.1], "mr": [29, 1.2], "aspd": [0.68, 0.032],
		"ms": 3.35, "range": 5.9, "hreg": 1.2, "mreg": 1.6,
		"passive": {"id": "longshot", "name": "From the Next Street", "desc": "Attacks deal up to 15% more damage the farther away the target is."},
		"abilities": [
			{"name": "Through the Legs", "kind": "line", "desc": "A low, hard shot that goes through everything in its path.", "range": 11.5, "width": 0.65, "speed": 23, "pierce": true, "cast": 0.3, "cd": [9, -0.6], "mana": [50, 5], "dmg": [55, 40], "ad": 1.1, "type": "phys"},
			{"name": "Keepy-Uppies", "kind": "buff", "desc": "Find your rhythm for a burst of attack speed.", "cast": 0.0, "cd": [15, -1.0], "mana": [40, 0], "aspd": [0.35, 0.10], "dur": 5.0},
			{"name": "Step-Over", "kind": "dash", "desc": "Skip a short distance out of a tackle.", "range": 4.2, "speed": 18, "width": 0.0, "cd": [17, -1.5], "mana": [50, 0]},
			{"name": "Seven-a-Side", "kind": "line", "desc": "Volley seven balls at once in a fan.", "range": 11, "width": 0.6, "speed": 22, "pierce": true, "count": 7, "spread": 46, "cast": 0.4, "cd": [95, -13], "mana": [100, 0], "dmg": [170, 100], "ad": 1.1, "type": "phys", "slow": [0.3, 1.5]},
		]},
	"gaetano": {
		"name": "Gaetano", "title": "the Midnight Fisherman", "role": "carry", "style": "marksman",
		"blurb": "On New Year's Eve the whole gulf lights up. In Gaetano's boat it is always New Year's Eve.",
		"color": Color(0.98, 0.76, 0.16), "accent": Color(0.16, 0.36, 0.62),
		"hp": [620, 97], "mana": [310, 38], "ad": [64, 3.5], "armor": [26, 4.1], "mr": [29, 1.2], "aspd": [0.66, 0.030],
		"ms": 3.35, "range": 5.85, "hreg": 1.2, "mreg": 1.6,
		"passive": {"id": "burn", "name": "Loud Fuse", "desc": "Attacks set heroes alight for 22 + 18% attack damage over 3s."},
		"abilities": [
			{"name": "Crate of Bangers", "kind": "blast", "desc": "Lob a crate of fireworks that goes off on landing.", "range": 8.5, "radius": 2.1, "delay": 0.55, "cast": 0.2, "cd": [8, -0.6], "mana": [50, 5], "dmg": [70, 40], "ad": 0.9, "type": "phys"},
			{"name": "Hook, Line", "kind": "line", "desc": "Cast a hooked line that badly slows the first enemy hit.", "range": 9.5, "width": 0.65, "speed": 20, "cast": 0.25, "cd": [13, -1.0], "mana": [45, 0], "dmg": [50, 30], "ad": 0.6, "type": "phys", "slow": [0.5, 1.75]},
			{"name": "Wet Deck", "kind": "buff", "desc": "Slide around with extra speed and faster attacks.", "cast": 0.0, "cd": [16, -1.2], "mana": [45, 0], "haste": [0.25, 2.5], "aspd": [0.25, 0.08], "dur": 4.0},
			{"name": "Midnight on the Gulf", "kind": "blast", "desc": "Launch the big one a very long way.", "range": 18, "radius": 3.4, "delay": 1.0, "cast": 0.35, "cd": [95, -13], "mana": [100, 0], "dmg": [220, 120], "ad": 1.2, "type": "phys", "slow": [0.4, 1.5]},
		]},
	"rosaria": {
		"name": "Rosaria", "title": "the Barista", "role": "support", "style": "healer",
		"blurb": "She knows how you take it. She knew before you did.",
		"color": Color(0.72, 0.42, 0.24), "accent": Color(0.98, 0.92, 0.80),
		"hp": [575, 89], "mana": [400, 48], "ad": [50, 2.6], "armor": [26, 4.1], "mr": [31, 1.4], "aspd": [0.64, 0.018],
		"ms": 3.35, "range": 5.4, "hreg": 1.3, "mreg": 3.0,
		"passive": {"id": "kindle", "name": "Caffeinated", "desc": "Allies you heal or shield move 15% faster for 2s. Coffee bars you stand near brew twice as fast."},
		"abilities": [
			{"name": "Hot Splash", "kind": "line", "desc": "Fling a scalding shot that slows the first enemy hit.", "range": 9.5, "width": 0.65, "speed": 18, "cast": 0.25, "cd": [8, -0.6], "mana": [45, 4], "dmg": [70, 38], "ap": 0.55, "type": "magic", "slow": [0.35, 1.75]},
			{"name": "One Sugar, Stirred", "kind": "ally", "desc": "Heal an allied hero.", "range": 8, "cast": 0.15, "cd": [10, -0.6], "mana": [65, 6], "heal": [78, 37], "ap": 0.45},
			{"name": "Extra Foam", "kind": "ally", "desc": "Shield an allied hero in a thick layer of foam.", "range": 8, "cast": 0.0, "cd": [11, -0.8], "mana": [55, 4], "shield": [76, 41], "ap": 0.45, "dur": 2.5},
			{"name": "This Round's on the House", "kind": "nova", "desc": "Coffee for everyone: heal nearby allies, push enemies back and slow them.", "push": [2.4, 0.4], "radius": 7.0, "cast": 0.25, "cd": [120, -16], "mana": [100, 0], "dmg": [120, 70], "ap": 0.5, "type": "magic", "slow": [0.45, 2.0], "ally_heal": [160, 100]},
		]},
	"pulcinella": {
		"name": "Pulcinella", "title": "the Hungry Clown", "role": "support", "style": "tank",
		"blurb": "Four hundred years on the stage and still nobody has paid him. He laughs about it. He laughs about most things.",
		"color": Color(0.94, 0.93, 0.90), "accent": Color(0.80, 0.16, 0.18),
		"hp": [640, 100], "mana": [320, 42], "ad": [58, 3.0], "armor": [36, 4.5], "mr": [32, 1.8], "aspd": [0.62, 0.020],
		"ms": 3.4, "range": 1.8, "hreg": 1.7, "mreg": 2.0,
		"passive": {"id": "aura", "name": "Good Company", "desc": "Nearby allied heroes gain 12 armor and 12 magic resist."},
		"abilities": [
			{"name": "Flying Ladle", "kind": "line", "desc": "Hurl the soup ladle, stunning the first enemy hit.", "range": 9, "width": 0.75, "speed": 17, "cast": 0.3, "cd": [15, -1.1], "mana": [60, 3], "dmg": [70, 38], "ap": 0.5, "type": "magic", "stun": 1.1},
			{"name": "Laugh It Off", "kind": "ally", "desc": "Shield an allied hero with a very bad joke.", "range": 7.5, "cast": 0.0, "cd": [13, -0.9], "mana": [55, 3], "shield": [70, 37], "shield_hp": 0.04, "ap": 0.3, "dur": 3.0},
			{"name": "Tarantella", "kind": "nova", "desc": "Dance. Enemies around you cannot keep up and are slowed.", "radius": 4.0, "cast": 0.2, "cd": [10, -0.7], "mana": [45, 3], "dmg": [60, 34], "ap": 0.4, "type": "magic", "slow": [0.4, 1.5]},
			{"name": "Curtain Call", "kind": "nova", "desc": "Beat the big drum once. Every enemy nearby is stunned.", "radius": 5.2, "delay": 0.45, "cast": 0.2, "cd": [120, -16], "mana": [100, 0], "dmg": [150, 100], "ap": 0.6, "type": "magic", "stun": 1.35},
		]},
	"totonno": {
		"name": "Totonno", "title": "the Removal Man", "role": "steps", "style": "tank",
		"blurb": "It is only one piano. It has only ever been one piano. The address was wrong, so he is still carrying it.",
		"color": Color(0.24, 0.44, 0.74), "accent": Color(0.93, 0.74, 0.36),
		"hp": [665, 104], "mana": [290, 39], "ad": [66, 3.5], "armor": [35, 4.5], "mr": [32, 1.9], "aspd": [0.65, 0.022],
		"ms": 3.4, "range": 1.8, "hreg": 1.7, "mreg": 1.6,
		"passive": {"id": "sturdy", "name": "Fourth Floor, No Lift", "desc": "He has carried worse. Slows, stuns and holds on him last 35% less, and he is thrown only half as far."},
		"abilities": [
			{"name": "Rolled Carpet", "kind": "cone", "desc": "Swing the carpet, dust and all. Slows everyone it reaches.", "range": 4.1, "angle": 95, "cast": 0.25, "cd": [7, -0.6], "mana": [35, 3], "dmg": [75, 40], "ad": 0.8, "type": "phys", "slow": [0.25, 1.5]},
			{"name": "Mind Your Fingers", "kind": "buff", "desc": "Turn round and hide behind the furniture: gain a shield, and hit harder with the next blow.", "cast": 0.0, "cd": [14, -1.0], "mana": [50, 0], "shield": [75, 42], "shield_hp": 0.06, "empower": [40, 25], "empower_ad": 0.4, "dur": 4.0},
			{"name": "Coming Down!", "kind": "dash", "desc": "Run down the stairs without being able to see them. Knocks enemies aside.", "push": [1.8, 0.35], "range": 6.2, "speed": 14, "width": 1.1, "cd": [14, -1.0], "mana": [55, 0], "dmg": [60, 34], "ad": 0.5, "type": "phys"},
			{"name": "The Piano", "kind": "blast", "desc": "He lets go. Everyone under the piano is hurt and stunned.", "range": 9, "radius": 3.6, "delay": 0.95, "cast": 0.3, "cd": [110, -15], "mana": [100, 0], "dmg": [190, 115], "ad": 0.8, "type": "phys", "stun": 1.2},
		]},
	"munaciello": {
		"name": "Munaciello", "title": "the House Spirit", "role": "alleys", "style": "assassin",
		"blurb": "The little monk who lives in your walls. If he likes you he leaves coins. If he does not, that was him with your keys.",
		"color": Color(0.58, 0.40, 0.26), "accent": Color(1.0, 0.82, 0.32),
		"hp": [610, 93], "mana": [290, 39], "ad": [65, 3.6], "armor": [31, 4.0], "mr": [32, 1.7], "aspd": [0.69, 0.029],
		"ms": 3.5, "range": 1.7, "hreg": 1.6, "mreg": 1.8,
		"passive": {"id": "pickpocket", "name": "Loose Change", "desc": "Every attack that lands on a hero finds 6 gold in their pocket."},
		"abilities": [
			{"name": "So That Is Where They Were", "kind": "line", "desc": "Throw a heavy bunch of keys that slows the first enemy hit.", "range": 8.5, "width": 0.6, "speed": 19, "cast": 0.2, "cd": [8, -0.7], "mana": [35, 2], "dmg": [75, 38], "ad": 0.8, "type": "phys", "slow": [0.3, 1.75]},
			{"name": "Only the Wind", "kind": "buff", "desc": "Nobody was there. Move faster, and the next attack hits much harder.", "cast": 0.0, "cd": [11, -0.9], "mana": [35, 0], "haste": [0.30, 3.0], "empower": [55, 32], "empower_ad": 0.5, "dur": 4.0},
			{"name": "Through the Wall", "kind": "dash", "desc": "Leap ahead, tripping whoever is in the way.", "range": 5.8, "speed": 19, "width": 1.1, "cd": [12, -1.1], "mana": [45, 0], "dmg": [65, 35], "ad": 0.6, "type": "phys"},
			{"name": "This House Is Haunted", "kind": "zone", "desc": "Chairs, pans and plates fly round him, battering and slowing enemies.", "self": true, "follow": true, "range": 0, "radius": 4.0, "dur": 4.0, "cast": 0.2, "cd": [95, -13], "mana": [100, 0], "dps": [78, 46], "ad": 0.42, "type": "phys", "slow": [0.30, 0.6]},
		]},
	"assunta": {
		"name": "Zia Assunta", "title": "the Evil Eye", "role": "mid", "style": "mage",
		"blurb": "She is nobody's aunt in particular. She can lift a curse for ten coins, and she remembers who did not pay.",
		"color": Color(0.62, 0.20, 0.56), "accent": Color(0.94, 0.16, 0.12),
		"hp": [565, 87], "mana": [415, 45], "ad": [52, 2.8], "armor": [25, 4.0], "mr": [30, 1.3], "aspd": [0.63, 0.017],
		"ms": 3.35, "range": 5.3, "hreg": 1.2, "mreg": 2.6,
		"passive": {"id": "jinx", "name": "I See It Clearly", "desc": "Heroes hit by her abilities are jinxed: they deal 12% less damage for 3s."},
		"abilities": [
			{"name": "The Cards Say", "kind": "line", "desc": "Deal three cards in a fan. None of them is good news.", "range": 9.5, "width": 0.6, "speed": 18, "count": 3, "spread": 26, "cast": 0.25, "cd": [6.5, -0.55], "mana": [50, 5], "dmg": [81, 46], "ap": 0.74, "type": "magic"},
			{"name": "Spilled Salt", "kind": "blast", "desc": "Salt lands, then bad luck does. Damages and slows enemies in the area.", "range": 9, "radius": 2.3, "delay": 0.7, "cast": 0.2, "cd": [10, -0.9], "mana": [65, 5], "dmg": [72, 44], "ap": 0.65, "type": "magic", "slow": [0.35, 1.5]},
			{"name": "Not in My House", "kind": "nova", "desc": "Make the horns with both hands. Enemies nearby are thrown back.", "push": [2.6, 0.4], "radius": 3.4, "cast": 0.15, "cd": [15, -1.2], "mana": [60, 0], "dmg": [55, 35], "ap": 0.45, "type": "magic"},
			{"name": "The Big Horn", "kind": "blast", "desc": "A coral horn the size of a rowing boat comes down, point first, and pins enemies in place.", "range": 11, "radius": 3.4, "delay": 0.85, "cast": 0.3, "cd": [100, -14], "mana": [100, 0], "dmg": [215, 120], "ap": 0.9, "type": "magic", "root": 1.1},
		]},
	"mimi": {
		"name": "Mimi", "title": "the Serenade", "role": "carry", "style": "marksman",
		"blurb": "Has sung under every balcony in the city. Has been hit by a flowerpot from most of them.",
		"color": Color(0.46, 0.70, 0.90), "accent": Color(0.98, 0.62, 0.28),
		"hp": [580, 90], "mana": [310, 38], "ad": [59, 3.1], "armor": [25, 4.1], "mr": [29, 1.2], "aspd": [0.68, 0.031],
		"ms": 3.35, "range": 5.85, "hreg": 1.2, "mreg": 1.6,
		"passive": {"id": "tempo", "name": "And Again, Faster", "desc": "Each attack makes the next ones 4% quicker, up to 5 times. Stop for 3s and the tune is lost."},
		"abilities": [
			{"name": "Broken String", "kind": "line", "desc": "A string snaps and goes through everything in its path.", "range": 11, "width": 0.65, "speed": 23, "pierce": true, "cast": 0.3, "cd": [9, -0.6], "mana": [50, 5], "dmg": [60, 40], "ad": 1.05, "type": "phys"},
			{"name": "Flowerpot", "kind": "blast", "desc": "Sing badly on purpose. Somebody upstairs drops a flowerpot, which slows.", "range": 8.5, "radius": 1.9, "delay": 0.6, "cast": 0.2, "cd": [11, -0.8], "mana": [45, 4], "dmg": [60, 36], "ad": 0.7, "type": "phys", "slow": [0.40, 1.5]},
			{"name": "Exit by the Window", "kind": "dash", "desc": "Hop away before the husband gets home.", "range": 4.4, "speed": 18, "width": 0.0, "cd": [17, -1.5], "mana": [50, 0]},
			{"name": "The High Balcony", "kind": "line", "desc": "One note, held far too long. It rolls down the street and draws everyone it touches closer.", "push": [-2.4, 0.35], "range": 18, "width": 1.5, "speed": 19, "pierce": true, "cast": 0.45, "cd": [95, -13], "mana": [100, 0], "dmg": [205, 115], "ad": 1.15, "type": "phys", "slow": [0.4, 1.5]},
		]},
	"sasa": {
		"name": "Sasa", "title": "the Lemonade Man", "role": "support", "style": "healer",
		"blurb": "His lemons are as big as your head. He will not say what he waters them with, and he will not stop smiling about it.",
		"color": Color(0.98, 0.84, 0.16), "accent": Color(0.18, 0.66, 0.74),
		"hp": [585, 90], "mana": [390, 47], "ad": [50, 2.6], "armor": [27, 4.1], "mr": [31, 1.4], "aspd": [0.64, 0.018],
		"ms": 3.35, "range": 5.2, "hreg": 1.3, "mreg": 2.9,
		"passive": {"id": "refresh", "name": "That Wakes You Up", "desc": "Allies he heals or shields shake off every slow at once."},
		"abilities": [
			{"name": "Squirt in the Eye", "kind": "line", "desc": "Squeeze hard. Slows the first enemy hit.", "range": 9.5, "width": 0.65, "speed": 19, "cast": 0.25, "cd": [8, -0.6], "mana": [45, 4], "dmg": [70, 38], "ap": 0.55, "type": "magic", "slow": [0.35, 1.75]},
			{"name": "Ice and a Slice", "kind": "ally", "desc": "Hand an allied hero a cold glass: heals, and leaves a little shield.", "range": 8, "cast": 0.15, "cd": [10, -0.6], "mana": [65, 5], "heal": [62, 30], "shield": [34, 18], "ap": 0.36, "dur": 2.5},
			{"name": "Mind the Peel", "kind": "blast", "desc": "Drop a slippery peel. Whoever steps on it sits down.", "range": 8.5, "radius": 1.8, "delay": 0.75, "cast": 0.2, "cd": [15, -1.1], "mana": [60, 3], "dmg": [60, 34], "ap": 0.45, "type": "magic", "stun": 1.0},
			{"name": "Lemon of the Year", "kind": "blast", "desc": "The prize one. Hurts and slows the enemies it lands on, and the juice heals allies.", "range": 11, "radius": 4.2, "delay": 0.8, "cast": 0.3, "cd": [115, -16], "mana": [100, 0], "dmg": [140, 85], "ap": 0.6, "type": "magic", "slow": [0.45, 1.75], "ally_heal": [150, 95]},
		]},
}

const BLINK := {"name": "Shortcut", "kind": "blink", "desc": "There is a door here if you know the family. Instantly appear a short distance away.", "range": 4.2, "cd": [240, 0], "mana": [0, 0]}
const MEND := {"name": "Emergency Espresso", "kind": "mend", "desc": "One for you, one for the most wounded ally nearby: heal both and move faster briefly.", "range": 8.0, "cd": [200, 0], "mana": [0, 0]}

static func val(a: Variant, rank: int) -> float:
	if a is Array:
		return a[0] + a[1] * maxi(0, rank - 1)
	return float(a)

static func ability(hero: String, slot: int) -> Dictionary:
	if slot == 4:
		return BLINK
	if slot == 5:
		return MEND
	return DB[hero].abilities[slot]

## Two heroes for one place in the match, one for each side, drawn with the match's own dice. `want` are chosen first.
static func pair(role: String, rng: RandomNumberGenerator, want: Array = []) -> Array:
	var left := for_role(role)
	var two := []
	while two.size() < 2:
		var first := left.filter(func(k: String) -> bool: return want.has(k))
		var from: Array = first if not first.is_empty() else left
		var k: String = from[rng.randi() % from.size()]
		two.append(k)
		left.erase(k)
	if rng.randf() < 0.5:
		two.reverse()
	return two

static func for_role(role: String) -> Array:
	return DB.keys().filter(func(k: String) -> bool: return DB[k].role == role)
