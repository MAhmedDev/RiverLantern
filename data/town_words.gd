class_name TownWords
## Everything the game says that depends on the city: who the animals and the two bosses are, what drives through the alleys, what boatmen shout.
## Keys that never change (gatto, siren, ...) are what the rules know them by; model is the sculpture that stands there.
const OF := {
	"naples": {
		"vehicles": "scooters", "ads": [
			"LOST: one shoe, by the scooters. Please return the other foot as well.",
			"FOR SALE: umbrella, used once. Reason for sale: it was August.",
			"WANTED: somebody to tell my neighbour that nine is too early for the mandolin.",
			"TO LET: balcony with a view of another balcony. Conversation included.",
			"FOUND: a cat. It has found us, rather. It says it is staying.",
			"LESSONS in speaking with the hands. No talking, please.",
			"SWAP: eleven lemons for one aunt's recipe. The aunt must not know.",
			"NOTICE: the basket is for bread. Will whoever sent up the tortoise please collect it.",
			"APOLOGY: yesterday we printed that pineapple is a topping. The writer has been spoken to.",
			"WANTED: quiet flat above a pizzeria. We know. We are asking anyway."],
		"layout": "A channel down the middle, a bridge for every lane. Open sea in the south.",
		"natale": "Buon Natale! The whole city has dressed up for it", "midnight": "Midnight! Auguri!",
		"tagline": "Two pizzerias. One Naples. Put out their oven before they put out yours.",
		"model": {}, "sign": [0, 1, 2],
		"siren": "Parthenope", "mountain": "The Mountain",
		"siren_up": "Parthenope is singing in the harbour", "mountain_up": "The Mountain has woken up", "song": "Song", "lava": "Lava",
		"hint_siren": ["Parthenope is singing", "She is in the harbour, south of the middle. Win her over with your team and your side stays stronger for the whole match."],
		"hint_mountain": ["The Mountain is awake", "It stands north of the middle. Beat it as a team and your side hits harder for two and a half minutes."],
		"hint_dens": ["Animals in the alleys", "A cat, a gull and a crab live in each corner between the streets, on their own tiled floors. Beat one for gold and experience, most of all if you work the alleys. It comes back after a minute and a half, stronger and worth more. The small map shows their faces."],
		"hint_horn": ["Mind the scooters", "That horn means scooters in three seconds, along the dashed lines. They knock everyone aside. Step off, or dash over them."],
		"hint_washing": ["Behind the washing", "Nobody outside these sheets can see you, unless they walk in too. Good for waiting. They know that as well."],
		"hint_taxi": ["Water taxi", "Right-click the yellow boat by the middle bridge and step in: it takes you to the top or bottom lane three times as fast as walking, and wading is slower still. You can use abilities on board. S jumps off, and a knock throws you into the water."],
		"traffic": ["scooter", "scooter_r", "scooter_y"], "riders": ["riders_family", "riders_boxes", "gatto", "riders_couple", "riders_nonna", "gabbiano", "riders_boxes"], "parked": ["parked", "parked_r", "parked_y"],
		"boatmen": ["Taxi! Water taxi!", "No meter. We are all friends here", "Express! Next stop: trouble", "Mind the volcano"],
		"orders": ["on the upper channel", "in the harbour"],
		"smoke": "Smoke was seen as far as the harbour",
		"news_traffic": ["Scooters win again", "%s met them %s in one evening. The scooters say they sounded the horn.", "%s was knocked aside %s. The white dashed lines, we remind readers, mean something."],
		"news_mountain": ["Mountain sent home", "%s asked it to leave. It left, but the plates went on shaking for a while.", "%s climbed all over it until it lay down again. It may be back."],
		"news_siren": ["Song in the harbour", "%s sang for %s %s. Fishermen report very calm fish.", "%s sang for %s %s. Windows were opened, for once without shouting."]},
	"iquitos": {
		"vehicles": "mototaxis", "ads": [
			"LOST: one sandal, by the mototaxis. It was last seen going north.",
			"FOR SALE: umbrella. Used daily. Reason for sale: it has given up.",
			"TO LET: house on poles, dry until February. After that, bring a boat.",
			"FOUND: a tortoise. It was not lost, it says, only early.",
			"LESSONS in crossing the street. First lesson: do not stop.",
			"SWAP: one outboard motor, loud, for two quiet ones.",
			"NOTICE: the parrot at number nine repeats everything. Kindly gossip elsewhere.",
			"WANTED: hammock for two people who are not speaking.",
			"APOLOGY: yesterday we printed that the boat leaves at eight. It leaves when it is full.",
			"LOST: an island. Large, green, last seen north of the middle. Answers to Grandfather."],
		"layout": "The river splits round an island: whoever fights in the middle has water behind them. Four boats, a lagoon in the south.",
		"natale": "¡Feliz Navidad! The whole river has dressed up for it", "midnight": "Midnight! ¡Feliz año!",
		"tagline": "Two pizzerias on tour. No road leads here, so nobody can leave either.",
		"model": {"gatto": "tigrillo", "gabbiano": "lobo", "granchio": "motelo", "siren": "yacumama", "mountain": "isla"}, "sign": [0, 1, 3],
		"siren": "Yacumama", "mountain": "Grandfather Island",
		"siren_up": "Yacumama has come up in the lagoon", "mountain_up": "The island in the middle has opened an eye", "song": "Blessing", "lava": "Bite",
		"hint_siren": ["Yacumama is up", "The mother of the river lies in the black lagoon, south of the middle. Win her over with your team and your side stays stronger for the whole match."],
		"hint_mountain": ["That is not an island", "It is a caiman with a house on its back, north of the middle. Beat it as a team and your side hits harder for two and a half minutes."],
		"hint_dens": ["Animals in the alleys", "An ocelot, an otter and a tortoise live in each corner between the lanes, on their own tiled floors. Beat one for gold and experience, most of all if you work the alleys. It comes back after a minute and a half, stronger and worth more. The small map shows their faces."],
		"hint_horn": ["Mind the mototaxis", "That horn means mototaxis in three seconds, along the ruts in the clay. They knock everyone aside. Step off, or dash over them."],
		"hint_washing": ["Behind the hammocks", "Nobody outside this row can see you, unless they walk in too. Good for waiting. They know that as well."],
		"hint_taxi": ["Water taxi", "Right-click the yellow boat by a bridge of the island and step in: it takes you to the top or bottom lane three times as fast as walking, and wading is slower still. You can use abilities on board. S jumps off, and a knock throws you into the water."],
		"traffic": ["mototaxi", "mototaxi_r", "mototaxi_y"], "riders": ["aboard_bananas", "aboard_school", "aboard_abuela", "aboard_school", "aboard_bananas"], "parked": ["motopark", "motopark_r", "motopark_y"],
		"boatmen": ["Boat! Across, up, down!", "We leave when it is full. You are full", "The fish here bite back", "Hold the chicken, please"],
		"orders": ["above the island", "on the black lagoon"],
		"smoke": "Smoke was seen as far as the next bend of the river",
		"news_traffic": ["Mototaxis win again", "%s met them %s in one evening. The drivers say they sounded the horn.", "%s was knocked aside %s. The ruts in the clay, we remind readers, were made by something."],
		"news_mountain": ["Island back in its place", "%s asked it to lie down. The family on top slept through all of it.", "%s sent it back to being an island. The postman has been told."],
		"news_siren": ["Seen in the lagoon", "%s took the side of %s %s. Fishermen report very polite fish.", "%s rose for %s %s. Those who waved say she nodded."]},
	"kinshasa": {
		"vehicles": "minibuses", "ads": [
			"LOST: one two-tone shoe, by the minibuses. Its brother is taking it badly.",
			"FOR SALE: place in the minibus queue. Good position. Some history.",
			"WANTED: tailor who can keep a secret and a deadline. One of the two will do.",
			"TO LET: balcony over the rehearsal room. Tenants must like the bass.",
			"FOUND: a goat, with half a poster. We would like to know how the poster ended.",
			"LESSONS in ironing a crease that will hold until Sunday.",
			"SWAP: three neckties for one that goes with everything. Three will not do.",
			"NOTICE: the hippo in the suit is a monument. It cannot recommend you a tailor.",
			"APOLOGY: yesterday we printed that the concert ended at two. It has not ended.",
			"LOST: one steam engine. Heavy, retired, answers to Seven."],
		"layout": "The river runs along the lanes, not across them. The top lane crosses it and goes on along the far bank; boats only go down to the rapids.",
		"natale": "Joyeux Noël! Both banks have dressed up for it", "midnight": "Midnight! Bonne année!",
		"tagline": "Two pizzerias on tour. One river, one boulevard, and music until the ovens go out.",
		"model": {"gatto": "goat", "gabbiano": "shoebill", "granchio": "pangolin", "siren": "mokele", "mountain": "engine"}, "sign": [4, 1, 5],
		"siren": "Mokele", "mountain": "Old Number Seven",
		"siren_up": "Mokele has stopped the river", "mountain_up": "Old Number Seven is under steam", "song": "Blessing", "lava": "Steam",
		"hint_siren": ["Mokele is up", "The one who stops the river stands at the rapids, north of the Boulevard. Win her over with your team and your side stays stronger for the whole match."],
		"hint_mountain": ["Old Number Seven is awake", "The last engine of the old railway has got up, south of the Boulevard. Beat it as a team and your side hits harder for two and a half minutes."],
		"hint_dens": ["Animals in the alleys", "A goat, a shoebill and a pangolin live in each corner between the lanes, on their own tiled floors. Beat one for gold and experience, most of all if you work the alleys. It comes back after a minute and a half, stronger and worth more. The small map shows their faces."],
		"hint_horn": ["Mind the minibuses", "That horn means minibuses in three seconds, along the dashed lines. They knock everyone aside. Step off, or dash over them."],
		"hint_washing": ["Behind the cloth", "Nobody outside this row can see you, unless they walk in too. Good for waiting. They know that as well."],
		"hint_taxi": ["Water taxi", "Right-click the yellow boat by the bridge near your home and step in: the river takes you to the rapids in the middle three times as fast as walking. You can use abilities on board. S jumps off, and a knock throws you into the water."],
		"traffic": ["minibus", "minibus_r", "minibus_y"], "riders": ["busload_market", "busload_band", "busload_mattress"], "parked": ["buspark", "buspark_r", "buspark_y"],
		"boatmen": ["Boat! To the rapids and no further!", "Two more and we leave. I said that an hour ago", "The river is in a hurry, I am not", "Sit. The hippo is only looking"],
		"orders": ["at the rapids", "below the Boulevard steps"],
		"smoke": "Smoke was seen on both banks",
		"news_traffic": ["Minibuses win again", "%s met them %s in one evening. The drivers say there was still room.", "%s was knocked aside %s. The white dashed lines, we remind readers, mean something."],
		"news_mountain": ["Engine back in its shed", "%s let the steam out of it. It left on time, for the first time.", "%s sent it back to the shed. Tickets remain valid."],
		"news_siren": ["River runs again", "%s stood aside for %s %s. Fishermen report very calm fish.", "%s bowed to %s %s. The whole bank bowed back."]},
}

static func say(town: String, key: String) -> Variant:
	return OF[town][key]

## The sculpture for an animal or a boss of the rules.
static func model(town: String, key: String) -> String:
	return OF[town].model.get(key, key)

## The sculptures only other cities use: a match here need not load them.
static func models_elsewhere(town: String) -> Dictionary:
	var out := {}
	for own in [false, true]:
		for t: String in OF:
			if (t == town) == own:
				var w: Dictionary = OF[t]
				for k: String in w.model.values() + w.traffic + w.riders + w.parked + (["gatto", "gabbiano", "granchio", "siren", "mountain"] if w.model.is_empty() else []):
					if own:
						out.erase(k)
					else:
						out[k] = true
	return out
