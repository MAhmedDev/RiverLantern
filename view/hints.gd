class_name Hints extends RefCounted
## Explains each peculiar thing about the city once, at the moment it first matters. Looks at the match, changes nothing in it.
## What has been read is remembered in the player's settings ("seen"); the pause menu can turn hints off or start them again.
const TEXT := {
	"start": ["Two pizzerias, one city", "Put out their ovens from the outside in, then the Great Oven. Kitchen hands walk each street: go with them and let them take the heat."],
	"eye": ["Can they see you?", "The eye beside your health tells you. Open and red: the other side sees you, and will come for you. Closed: you are hidden. Houses and washing hide you."],
	"fresh": ["Rested", "Fresh from home you walk much faster, until the first blow. Go home early rather than late."],
	"team": ["Talk to your team", "Enter opens a list: group with me, take Parthenope or the Mountain, push, defend, fall back. G calls them to a spot. They answer."],
	"points": ["Learn something", "You have an ability point. Ctrl and Q, W, E or R spends it."],
	"tower": ["Hot ovens", "An oven burns kitchen hands first. Walk up without them, or hit an enemy hero beside it, and it burns you."],
	"gold": ["Money in your apron", "You can afford something good. B takes you home when nobody is near; P opens the shop."],
	"cafe": ["Coffee bar", "Stand by it for two seconds and it opens for your side. It shows you the streets around it and brews coffee."],
	"cup": ["A cup is waiting", "Hurt or tired? Walk up to your coffee bar and drink: some health, some mana and quick feet."],
	"paid": ["One for a stranger", "You left a paid coffee at the bar for 15 gold. Whoever drinks there next gets a better one, friend or rival, and you get 35 gold in thanks."],
	"taxi": ["Water taxi", "Right-click the yellow boat by the middle bridge and step in: it takes you to the Hundred Steps or the Seafront three times as fast as walking, and wading is slower still. You can use abilities on board. S jumps off, and a knock throws you into the water."],
	"basket": ["A basket on a rope", "A grandmother has let something warm down from her balcony. Stand under it: health, mana and a little gold for whoever comes first. There is one on their half too."],
	"hands": ["Speak with your hands", "Keys 1 to 4: what do you want, perfect, against bad luck, come here. It changes nothing, and it matters a great deal. Somebody may answer."],
	"horn": ["Mind the scooters", "That horn means scooters in three seconds, along the dashed lines. They knock everyone aside. Step off, or dash over them."],
	"lotto": ["Numbers are being called", "Win the draw by standing at the table, on the bridge that is marked, with no rival beside you. Every number means something."],
	"order": ["Somebody is hungry", "Pass your own Great Oven (B takes you home) and you carry a hot pizza. Bring it to the boat before they do. Fall, and they eat it."],
	"washing": ["Behind the washing", "Nobody outside these sheets can see you, unless they walk in too. Good for waiting. They know that as well."],
	"dens": ["Animals in the alleys", "A cat, a gull and a crab live in each corner between the streets, on their own tiled floors. Beat one for gold and experience, most of all if you work the alleys. It comes back after a minute and a half, stronger and worth more. The small map shows their faces."],
	"food": ["Stolen goods", "The animals took food from the kitchens. It helps you while you carry it. Three pieces brought to your Great Oven (B takes you home) make a pizza that strengthens the whole team. If you fall, you drop them."],
	"coat": ["The man with the coat", "He sells one thing for 30% less than the shop, wherever you are, to whoever comes first. Stand in front of him and press T. He is on the small map while he is here, and he is not always honest."],
	"siren": ["Parthenope is singing", "She is in the harbour, south of the middle. Win her over with your team and your side stays stronger for the whole match."],
	"mountain": ["The Mountain is awake", "It stands north of the middle. Beat it as a team and your side hits harder for two and a half minutes."]}
const SHOW := 9.0

var game: MatchView
var now := ""
var age := 0.0
var _next := 0.0

func on() -> bool:
	return game.me != null and game.me.is_player and game.settings.get("hints", true) and game.hud.result < 0

func seen() -> Array:
	if not game.settings.get("seen") is Array:
		game.settings["seen"] = []
	return game.settings.seen

func tell(id: String) -> void:
	if now == "" and on() and not seen().has(id):
		now = id
		age = 0.0
		seen().append(id)

func tick(dt: float) -> void:
	if now != "":
		age += dt
		if age > SHOW:
			now = ""
			_next = 4.0                       # a breath between two hints
		return
	_next -= dt
	if _next > 0.0 or not on() or not game.me.alive or game.hud.modal():
		return
	_next = 0.5
	var w := game.world
	var u := game.me
	if w.t > 4.0: tell("start")
	if w.t > 100.0 and w.t - u.last_combat > 5.0: tell("hands")
	if w.t > 30.0 and u.points > 0: tell("points")
	if w.t > 40.0 and not w.sees(1 - u.team, u) and u.pos.distance_to(GameMap.FOUNTAIN[u.team]) > 25.0: tell("eye")
	if w.t > 150.0: tell("team")
	if w.t > 60.0 and w.t < u.fresh_until and w.in_fountain(u): tell("fresh")
	if w.map.reed_at(u.pos) > 0: tell("washing")
	for s in w.structures:
		if s.alive and s.team != u.team and s.pos.distance_to(u.pos) < 12.0: tell("tower")
	for d in game.dens.list:
		if w.t > World.CAMP_FIRST and u.pos.distance_to(d.at) < 22.0: tell("dens")
	for c in w.cafes:
		var d: float = u.pos.distance_to(c.pos)
		if c.team != u.team and d < 9.0: tell("cafe")
		if c.team == u.team and c.cups > 0 and d < 18.0 and (u.hp_frac() < 0.7 or u.mana < u.max_mana * 0.35): tell("cup")
	if w.t > World.TAXI_FIRST and u.pos.distance_to(Vector2(80, 50)) < 9.0: tell("taxi")
	for m in w.monsters:
		if m.alive and (m.key == "siren" or m.key == "mountain"): tell(m.key)
	if u.gold >= 1100.0 and not w.can_shop(u): tell("gold")
