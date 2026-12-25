class_name Lines
## What heroes say over their heads. Only for show: the rules never see these. Kept short, so they are read in passing.
## kill: beat a hero   coffee: drank a cup   bonk: met a scooter   ult: used their fourth ability   back: returned after falling   oven: helped put out an oven
const SAY := {
	"gennaro": {"kill": ["Ninety seconds. Done.", "Well baked!", "Next order!"], "coffee": ["Now I am awake.", "Ah. That is coffee."], "bonk": ["My dough!"], "ult": ["Mind the heat!", "Door open!"], "back": ["The dough has rested. So have I."], "oven": ["Mine is still warm."]},
	"concetta": {"kill": ["Sit down before you fall down.", "I told your mother.", "You did not finish your plate."], "coffee": ["Small, but good.", "I make it better."], "bonk": ["I know your grandmother!"], "ult": ["Not the good one... yes, the good one."], "back": ["Who left the gas on?"], "oven": ["Cold! In this house!"]},
	"nunzia": {"kill": ["Delivered!", "No tip?", "Sign here."], "coffee": ["To go!", "Nine minutes, eight now."], "bonk": ["Hey, that is my cousin!"], "ult": ["Beep beep beep!"], "back": ["Traffic."], "oven": ["Order cancelled."]},
	"ciuccio": {"kill": ["Hee-haw.", "...", "(chews)"], "coffee": ["(slurps)"], "bonk": ["(does not move)"], "ult": ["No.", "(sits)"], "back": ["(sighs)"], "oven": ["(smells pizza)"]},
	"fiammetta": {"kill": ["Exit!", "Hold your applause.", "And... curtain."], "coffee": ["For the voice.", "No sugar. I am sweet."], "bonk": ["My dress!"], "ult": ["Mind the chandelier!"], "back": ["An encore? For you, yes."], "oven": ["Lights out. My favourite part."]},
	"pasquale": {"kill": ["Case closed.", "No further questions.", "You will hear from me."], "coffee": ["I will expense this."], "bonk": ["I have witnesses!", "I will sue!"], "ult": ["In conclusion..."], "back": ["I appeal."], "oven": ["Permit revoked."]},
	"carmela": {"kill": ["Goal!", "Top corner!", "From there? From there!"], "coffee": ["Half time."], "bonk": ["Foul! Foul!"], "ult": ["All of them!"], "back": ["Extra time."], "oven": ["Away win!"]},
	"gaetano": {"kill": ["Caught one!", "Happy New Year!", "Too small. Throw it back."], "coffee": ["Warms the bones."], "bonk": ["Not even at sea!"], "ult": ["Ten, nine... ah, now!"], "back": ["The tide came in."], "oven": ["What a bang!"]},
	"rosaria": {"kill": ["Closed!", "That was decaf.", "One for the road."], "coffee": ["I would have used more.", "Not bad. Not mine."], "bonk": ["I just mopped here!"], "ult": ["On the house!"], "back": ["We are open again."], "oven": ["Kitchen is closed."]},
	"pulcinella": {"kill": ["Ha! Any food on you?", "And they said comedy is dead.", "Bow!"], "coffee": ["Is there a biscuit?"], "bonk": ["Again! Again!"], "ult": ["Boom!"], "back": ["I was only acting."], "oven": ["Any left over?"]},
}

static func pick(key: String, about: String) -> String:
	var l: Array = SAY.get(key, {}).get(about, [])
	return l[randi() % l.size()] if l.size() > 0 else ""
