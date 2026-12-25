class_name Lines
## What heroes say over their heads. Only for show: the rules never see these. Kept short, so they are read in passing.
## kill: beat a hero   coffee: drank a cup   bonk: met a scooter   ult: used their fourth ability   back: returned after falling   oven: helped put out an oven   lotto: drew the number
const SAY := {
	"gennaro": {"kill": ["Ninety seconds. Done.", "Well baked!", "Next order!"], "coffee": ["Now I am awake.", "Ah. That is coffee."], "bonk": ["My dough!"], "ult": ["Mind the heat!", "Door open!"], "back": ["The dough has rested. So have I."], "lotto": ["That was my shoe size!"], "oven": ["Mine is still warm."]},
	"concetta": {"kill": ["Sit down before you fall down.", "I told your mother.", "You did not finish your plate."], "coffee": ["Small, but good.", "I make it better."], "bonk": ["I know your grandmother!"], "ult": ["Not the good one... yes, the good one."], "back": ["Who left the gas on?"], "lotto": ["I dreamt it on Tuesday."], "oven": ["Cold! In this house!"]},
	"nunzia": {"kill": ["Delivered!", "No tip?", "Sign here."], "coffee": ["To go!", "Nine minutes, eight now."], "bonk": ["Hey, that is my cousin!"], "ult": ["Beep beep beep!"], "back": ["Traffic."], "lotto": ["Winner, winner!"], "oven": ["Order cancelled."]},
	"ciuccio": {"kill": ["Hee-haw.", "...", "(chews)"], "coffee": ["(slurps)"], "bonk": ["(does not move)"], "ult": ["No.", "(sits)"], "back": ["(sighs)"], "lotto": ["(knew it)"], "oven": ["(smells pizza)"]},
	"fiammetta": {"kill": ["Exit!", "Hold your applause.", "And... curtain."], "coffee": ["For the voice.", "No sugar. I am sweet."], "bonk": ["My dress!"], "ult": ["Mind the chandelier!"], "back": ["An encore? For you, yes."], "lotto": ["Naturally. I bow."], "oven": ["Lights out. My favourite part."]},
	"pasquale": {"kill": ["Case closed.", "No further questions.", "You will hear from me."], "coffee": ["I will expense this."], "bonk": ["I have witnesses!", "I will sue!"], "ult": ["In conclusion..."], "back": ["I appeal."], "lotto": ["I demand a recount. No? Good."], "oven": ["Permit revoked."]},
	"carmela": {"kill": ["Goal!", "Top corner!", "From there? From there!"], "coffee": ["Half time."], "bonk": ["Foul! Foul!"], "ult": ["All of them!"], "back": ["Extra time."], "lotto": ["Lucky bounce!"], "oven": ["Away win!"]},
	"gaetano": {"kill": ["Caught one!", "Happy New Year!", "Too small. Throw it back."], "coffee": ["Warms the bones."], "bonk": ["Not even at sea!"], "ult": ["Ten, nine... ah, now!"], "back": ["The tide came in."], "lotto": ["The sea told me."], "oven": ["What a bang!"]},
	"rosaria": {"kill": ["Closed!", "That was decaf.", "One for the road."], "coffee": ["I would have used more.", "Not bad. Not mine."], "bonk": ["I just mopped here!"], "ult": ["On the house!"], "back": ["We are open again."], "lotto": ["Drinks are still not free."], "oven": ["Kitchen is closed."]},
	"pulcinella": {"kill": ["Ha! Any food on you?", "And they said comedy is dead.", "Bow!"], "coffee": ["Is there a biscuit?"], "bonk": ["Again! Again!"], "ult": ["Boom!"], "back": ["I was only acting."], "lotto": ["What can I eat with it?"], "oven": ["Any left over?"]},
	"totonno": {"kill": ["Signed for!", "Left it with the neighbour.", "Careful, that was heavy."], "coffee": ["One minute. Union rules."], "bonk": ["Mind the piano!"], "ult": ["Look out below!", "Whoops!"], "back": ["Which floor was it?"], "lotto": ["Now I can hire somebody."], "oven": ["I can move that for you."]},
	"munaciello": {"kill": ["Boo.", "Check your pockets.", "It was the cat."], "coffee": ["(the cup is empty)"], "bonk": ["Ghosts have knees too!"], "ult": ["Whooo...", "Mind the plates!"], "back": ["You never got rid of me."], "lotto": ["I told you the number in a dream."], "oven": ["Now it is a cold house."]},
	"assunta": {"kill": ["I did say.", "It was in the cards.", "Ten coins, please."], "coffee": ["I read the bottom of this one."], "bonk": ["That one I did not see."], "ult": ["Touch red!", "Horns!"], "back": ["I knew I would be back."], "lotto": ["Of course I knew."], "oven": ["I saw smoke. Then I did not."]},
	"mimi": {"kill": ["That one was for you!", "No encore?", "And the last note."], "coffee": ["For the throat."], "bonk": ["Not the mandolin!"], "ult": ["This one is slow!", "Oooooh..."], "back": ["Second verse."], "lotto": ["I will write a song about it."], "oven": ["A sad song. A short one."]},
	"sasa": {"kill": ["Squeezed!", "Sour?", "Fresh today!"], "coffee": ["Try it with lemon. No?"], "bonk": ["My lemons!"], "ult": ["First prize!", "Look at the size of it!"], "back": ["Ice is still cold."], "lotto": ["Lemonade for everyone. Paid."], "oven": ["Now, something cold?"]},
}

## The lottery's numbers: what they stand for, and what the side that wins one gets.
const NUMBERS := {
	22: ["the madman", "quick hands and quicker feet for 30 seconds"],
	46: ["the money", "75 gold for everybody"],
	52: ["the mother", "a hot meal: health and mana for all"],
	90: ["the fear", "the other side's kitchen hands shake for a minute"]}

static func pick(key: String, about: String) -> String:
	var l: Array = SAY.get(key, {}).get(about, [])
	return l[randi() % l.size()] if l.size() > 0 else ""
