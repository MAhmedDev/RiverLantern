class_name Lines
## What heroes say over their heads. Only for show: the rules never see these. Kept short, so they are read in passing.
## kill: beat a hero   coffee: drank a cup   paid: drank one that somebody had paid for   bonk: met a scooter   ult: used their fourth ability   back: returned after falling   oven: helped put out an oven   lotto: drew the number   order: delivered the pizza
const SAY := {
	"gennaro": {"kill": ["Ninety seconds. Done.", "Well baked!", "Next order!"], "coffee": ["Now I am awake.", "Ah. That is coffee."], "paid": ["Somebody still has manners."], "bonk": ["My dough!"], "ult": ["Mind the heat!", "Door open!"], "back": ["The dough has rested. So have I."], "lotto": ["That was my shoe size!"], "oven": ["Mine is still warm."], "order": ["Ninety seconds. As promised."]},
	"concetta": {"kill": ["Sit down before you fall down.", "I told your mother.", "You did not finish your plate."], "coffee": ["Small, but good.", "I make it better."], "paid": ["Who paid? I will feed them."], "bonk": ["I know your grandmother!"], "ult": ["Not the good one... yes, the good one."], "back": ["Who left the gas on?"], "lotto": ["I dreamt it on Tuesday."], "oven": ["Cold! In this house!"], "order": ["Eat! You are skin and bones."]},
	"nunzia": {"kill": ["Delivered!", "No tip?", "Sign here."], "coffee": ["To go!", "Nine minutes, eight now."], "paid": ["Paid already? Best stop today."], "bonk": ["Hey, that is my cousin!"], "ult": ["Beep beep beep!"], "back": ["Traffic."], "lotto": ["Winner, winner!"], "oven": ["Order cancelled."], "order": ["Six minutes. New record.", "Sign here. And here."]},
	"ciuccio": {"kill": ["Hee-haw.", "...", "(chews)"], "coffee": ["(slurps)"], "paid": ["(bows, a little)"], "bonk": ["(does not move)"], "ult": ["No.", "(sits)"], "back": ["(sighs)"], "lotto": ["(knew it)"], "oven": ["(smells pizza)"], "order": ["(only ate one slice)"]},
	"fiammetta": {"kill": ["Exit!", "Hold your applause.", "And... curtain."], "coffee": ["For the voice.", "No sugar. I am sweet."], "paid": ["From an admirer, surely."], "bonk": ["My dress!"], "ult": ["Mind the chandelier!"], "back": ["An encore? For you, yes."], "lotto": ["Naturally. I bow."], "oven": ["Lights out. My favourite part."], "order": ["Dinner, and a show."]},
	"pasquale": {"kill": ["Case closed.", "No further questions.", "You will hear from me."], "coffee": ["I will expense this."], "paid": ["A gift. I have it in writing."], "bonk": ["I have witnesses!", "I will sue!"], "ult": ["In conclusion..."], "back": ["I appeal."], "lotto": ["I demand a recount. No? Good."], "oven": ["Permit revoked."], "order": ["The receipt, in triplicate."]},
	"carmela": {"kill": ["Goal!", "Top corner!", "From there? From there!", "Seventeen! Unlucky for you!"], "coffee": ["Half time."], "paid": ["What an assist!"], "bonk": ["Foul! Foul!"], "ult": ["All of them!"], "back": ["Extra time."], "lotto": ["Lucky bounce!"], "oven": ["Away win!"], "order": ["What a cross!"]},
	"gaetano": {"kill": ["Caught one!", "Happy New Year!", "Too small. Throw it back."], "coffee": ["Warms the bones."], "paid": ["The sea gives back."], "bonk": ["Not even at sea!"], "ult": ["Ten, nine... ah, now!"], "back": ["The tide came in."], "lotto": ["The sea told me."], "oven": ["What a bang!"], "order": ["Still warm, captain."]},
	"rosaria": {"kill": ["Closed!", "That was decaf.", "One for the road."], "coffee": ["I would have used more.", "Not bad. Not mine."], "paid": ["That is how it is done."], "bonk": ["I just mopped here!"], "ult": ["On the house!"], "back": ["We are open again."], "lotto": ["Drinks are still not free."], "oven": ["Kitchen is closed."], "order": ["No coffee? Your loss."]},
	"pulcinella": {"kill": ["Ha! Any food on you?", "And they said comedy is dead.", "Bow!"], "coffee": ["Is there a biscuit?"], "paid": ["Free? My favourite kind!"], "bonk": ["Again! Again!"], "ult": ["Boom!"], "back": ["I was only acting."], "lotto": ["What can I eat with it?"], "oven": ["Any left over?"], "order": ["There WERE eight slices."]},
	"totonno": {"kill": ["Signed for!", "Left it with the neighbour.", "Careful, that was heavy."], "coffee": ["One minute. Union rules."], "paid": ["To whoever paid: thank you."], "bonk": ["Mind the piano!"], "ult": ["Look out below!", "Whoops!"], "back": ["Which floor was it?"], "lotto": ["Now I can hire somebody."], "oven": ["I can move that for you."], "order": ["Finally, something light."]},
	"munaciello": {"kill": ["Boo.", "Check your pockets.", "It was the cat."], "coffee": ["(the cup is empty)"], "paid": ["For once I did not steal it."], "bonk": ["Ghosts have knees too!"], "ult": ["Whooo...", "Mind the plates!"], "back": ["You never got rid of me."], "lotto": ["I told you the number in a dream."], "oven": ["Now it is a cold house."], "order": ["Who, me? I just found it."]},
	"assunta": {"kill": ["I did say.", "It was in the cards.", "Ten coins, please."], "coffee": ["I read the bottom of this one."], "paid": ["I saw a stranger in the cup."], "bonk": ["That one I did not see."], "ult": ["Touch red!", "Horns!"], "back": ["I knew I would be back."], "lotto": ["Of course I knew."], "oven": ["I saw smoke. Then I did not."], "order": ["I knew you would be hungry."]},
	"mimi": {"kill": ["That one was for you!", "No encore?", "And the last note."], "coffee": ["For the throat."], "paid": ["A song for whoever paid!"], "bonk": ["Not the mandolin!"], "ult": ["This one is slow!", "Oooooh..."], "back": ["Second verse."], "lotto": ["I will write a song about it."], "oven": ["A sad song. A short one."], "order": ["With a song, it costs extra."]},
	"sasa": {"kill": ["Squeezed!", "Sour?", "Fresh today!"], "coffee": ["Try it with lemon. No?"], "paid": ["I owe somebody a lemonade."], "bonk": ["My lemons!"], "ult": ["First prize!", "Look at the size of it!"], "back": ["Ice is still cold."], "lotto": ["Lemonade for everyone. Paid."], "oven": ["Now, something cold?"], "order": ["Squeeze of lemon on it?"]},
	"ngubu": {"kill": ["No ticket.", "Last stop.", "The river takes everybody. I only help."], "coffee": ["Small cup. Large hippo.", "One for the bird."], "paid": ["Somebody paid the fare."], "bonk": ["Mind the paint.", "That is what the tyres are for."], "ult": ["High water!", "Everybody off!"], "back": ["The ferry is running again.", "Late. As announced."], "lotto": ["The bird picked that one."], "oven": ["Out. Damp, I think."], "order": ["Crossed the river with it. Still warm."]},
	"signal": {"kill": ["Licence and papers.", "You did not see the light.", "Please move along."], "coffee": ["Charging. Thank you.", "Not for drinking. For the lamp."], "paid": ["Somebody paid for my electricity."], "bonk": ["Report filed.", "No indicator. Noted."], "ult": ["EVERYBODY STOP.", "Red means red!"], "back": ["Restarted.", "Lights on. Good morning."], "lotto": ["Lucky number. I have three lights."], "oven": ["This junction is closed."], "order": ["Delivered. All lights green."]},
}

## The first thing somebody says in a city that is not theirs: Iquitos, Kinshasa.
const AWAY := {
	"gennaro": ["Thirty-four degrees. The oven feels at home.", "Good charcoal here. Very good charcoal."], "concetta": ["Who hung this hammock? I will show you a knot.", "Look at those pressed trousers. Look, and learn."],
	"nunzia": ["Three wheels? That is cheating.", "Twenty-two people in one minibus. Respect."], "ciuccio": ["(looks at the river) No.", "(has met the goat) (they are friends)"],
	"fiammetta": ["An iron house! What acoustics!", "Finally, a city that dresses for me."], "pasquale": ["No road out? My client cannot be served here.", "The traffic robot has a stronger case than any of us."],
	"carmela": ["Barefoot, on clay? Now we play.", "They play on that pitch until dark. So do I."], "gaetano": ["That is no fish. That is a taxi.", "And I thought the sea was wide."],
	"rosaria": ["Coffee grows here? Next door? Nobody told me!", "Strong coffee, loud music. I may stay."], "pulcinella": ["That island just blinked at me!", "A hippo in a suit. At last, competition."],
	"totonno": ["Everything goes up the bank by hand. My kind of town.", "I moved a piano once. They moved an engine."], "munaciello": ["Houses on poles. Nowhere to hide under.", "New city, new pockets."],
	"assunta": ["The cards came out damp. A good sign.", "Two rivers in the cards. I see only one. Hm."], "ngubu": ["Brown water. Finally, a proper river.", "Too many boats. Not one ferry."], "signal": ["Not one light in the whole city. I am needed.", "The cars here also ignore everybody. I waved."], "mimi": ["The frogs are in tune. I am not.", "They have guitars here. Real ones. Help."],
	"sasa": ["What do you call this fruit? And this one? And this one?", "Ice! Lemons! ...Is anybody else already selling this?"]}

## The four hands on keys 1 to 4 (art/hands.png), and what somebody standing by answers: their own side, the other side.
const HANDS := ["What do you want?!", "Perfect!", "Bad luck, stay away!", "Come here!"]
const ANSWERS := [[0, 0], [1, 0], [2, 2], [1, 0]]

## The lottery's numbers: what they stand for, and what the side that wins one gets.
const NUMBERS := {
	22: ["the madman", "quick hands and quicker feet for 30 seconds"],
	46: ["the money", "gold for everybody"],
	52: ["the mother", "a hot meal: health and mana for all"],
	90: ["the fear", "the other side's kitchen hands shake for a minute"]}

static func pick(key: String, about: String) -> String:
	var l: Array = SAY.get(key, {}).get(about, [])
	return l[randi() % l.size()] if l.size() > 0 else ""
