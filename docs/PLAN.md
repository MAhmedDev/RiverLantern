# Plan and progress

Autonomous work, now on branch `three-rivers` (before: `squeeze-limit`, `web`). This file is the source of truth between sessions.

## Rules

- Commit to the local `three-rivers` branch after each tested piece of work. No pushing (see below).
- Before a commit: `tools/test.sh` says ALL GOOD (about a minute).
- Unclear choice: pick the sensible option, write it under Decisions, move on.
- Stuck after about three attempts: write it under Parked, take the next task.
- Never delete work that is not mine, install system software, or touch `main`.
- Pause when the 5-hour session limit reaches 90%: commit what is finished. Carry on after it resets, as long as the
  weekly limit is below 90%. `.claude/usage.json` holds both; if `session_resets` is in the past, the session limit has reset.
- Commands run in a sandbox: no `/mnt`, stage files by name (never `git add -A`).
- **Never `git push`.** The user asked for local commits only (25 December 2026). This replaces any earlier note or prompt that allows it.
- Theme: affectionate comedy about Naples. No organised crime, no real people, no real brands or clubs.

## Steps

- [x] 1. Major bugs and performance
- [x] 2. Naples: map, characters, items, monsters, gameplay, sound, interface
- [x] 3. Major bugs and performance again
- [ ] 4. Own ideas; better and better models

## Three rivers (from 26 December 2026, branch `three-rivers`)

The user's list, worked through on its own in a loop. They let me decide looks, names, stories and jokes; every choice is logged here, they veto afterwards. Local commits only, no push. Pause at 90% of the session limit.

- [x] 1. A much better logo, the same on the title and the loading screen
- [x] 2. HUD: more modern, better (first round; icons follow with 4)
- [x] 3. Every hero unique in face, hands and pose, no needless open arms. **Ciuccio and Munaciello stay exactly as they are** (look, poses, movements)
- [x] 3b. Fifteen more heroes, **designs only** (drawing and abilities, `docs/cast/`), no models: the user decides later how they are built. Hero selection modern, easy to move through, ready for 30
- [ ] 3c. **Build the fifteen** (user, 26 December, after the designs: "carry on with ... extra chars build"). One at a time. **Signal, the traffic robot, is done and can be played**: the only one of them a ruler can measure, so it may be built in code (CLAUDE.md, "Which way to make a model"). **Ngubu, the hippo, is done and can be played too**, the first one sculpted in Blender. **Pelejo, the sloth, is done and can be played as well**, the first from Iquitos. **So is Señor Bufeo, the dolphin in a white suit.** The user on 26 December: no AI model generator, Blender yes, and "no more prompting me because you are now autonomous": so the reference sheets are now judged here, logged below, and the user vetoes afterwards. The way for the other eleven, all people and animals: sheet (`tools/make_reference.py`), sculpture (`tools/blender/<hero>.py` with `clay.py`), `tools/check_shape.sh`, rules, pictures, matches.
- [x] 4. Skills, items, progression reworked; ability icons modern and better
- [x] 5. Movement that feels like steering a character: quick to answer, crisp, with weight
- [x] 6. Iquitos (Peru), a map with its own lanes, river and shortcuts (`town=iquitos` until the map can be chosen in the menu)
- [x] 7. Kinshasa (DRC, on the Congo River), the same (`town=kinshasa`)
- [x] 8. Heroes belong to a city, everybody can play everywhere; the map is chosen before the match
- [ ] 9. Own ideas

**For the user, to look through and veto: `review/three/README.md`.**

Choices made on the way:

- The third city is Kinshasa: a river city like Naples' bay and Iquitos, which suits the title.
- **Logo** (`tools/make_logo.sh`): RIVER stands in water, RIVALS glows like an oven, a river winds between them, a green and a red steamer head for each other. The letters are drawn by us, no font. One file for title and loading screen, and an R for the window icon. The old sentence under the title is gone.
- **Our own typeface** (`tools/make_font.sh`, `art/rivals.ttf`) for names, headings and numbers, in the logo's manner; running text stays in the plain font. The newspaper keeps its old-fashioned letters (`Ui.press`).
- **Interface** (`tools/make_skins.sh`): dark blue, ink edges and a raised lip as in the logo, instead of enamel, brass and painted tiles. The Blender tools for the old parts are gone (in the history before this).
- **Choice of heroes**: one column for each place in the team with room for six, so 30 fit. Arrows, mouse wheel and arrow keys walk through them, Enter plays. How the match is played is one row of keys below. Places have names that fit any city (`Heroes.TRADES`): Top, Alleys, Middle, Carry, Support.
- **Thirteen heroes of their own** (Ciuccio and Munaciello untouched: their model files are the same to the byte): every face has its own bones now (width, length, chin, cheeks, six kinds of nose, eyelids, crooked mouths, one brow up), see `face()` in `tools/sculpt_lib.py`. Totonno wears a grey chin beard instead of a third black moustache, Sasà has curls, freckles and big ears instead of a moustache, Pasquale a goatee; Carmela, Nunzia and Rosaria no longer share the two strands beside the face.
- Free hands say something (`HANDS` in `sculpt_lib.py`, `RigStyle.IDLE` for where they are): Gennaro's fist on his hip, Concetta's wagging finger, Totonno's thumb up, Pulcinella's pinched fingers, Assunta's horns pointing at the ground against bad luck, Sasà calling out to customers, Pasquale's hand behind his back, Carmela both hands on her hips. Nobody stands with open arms any more.
- **Movement** (`review/three/strikes.jpg`: strikes before, strikes after, ultimates after). A hero faces a new direction in 69 ms instead of 106, turned right round in 95 instead of 149 (`tools/look_feel.gd`). Blows keep drawing back until a twelfth of a second before they land, then snap, run past a little and are over a third of a second later; before, everyone stood frozen in the follow-through for half a second. The body gathers and stretches with each blow and leans harder into a run. The rules did not change: when a hit lands is the same as before.
- Totonno, Assunta, Sasà, Gaetano and Mimi have strikes of their own instead of borrowed ones, and 13 heroes have 43 casting movements of their own (`RigStyle.MOVES`) instead of ten shared ones.
- **Toppings** (`data/toppings.gd`): at levels 4, 8 and 12 a hero chooses one of three toppings for one ability, for the rest of the match (Chilli burns, Mozzarella slows, Anchovies heal, Garlic weakens, Olive Oil makes quick, Thick Crust shields, Fresh Basil is ready sooner, Truffle reaches further, Second Helping goes off once more). The offer differs every match, from its own dice, so a seed's match stays as it was up to there. Three cards above the abilities, keys 1 to 3 or a click; while no choice is open 1 to 4 are hands again. The scoreboard shows everybody's. Computer players choose by style, each with a slightly different taste.
- **Items with an idea of their own**: those that were only numbers have a rule now (Frozen Swordfish freezes, the Street Drain Cover is heavy, the Sheet off the Line swallows one ability, and so on), and there are four new ones: Garlic Braid and Burnt Moka weaken healing (nothing did before), The Second Slice survives one death every three minutes, the Procession Drum quickens a team. New items go to the end of `Items.DB`: the order is the order of the pictures.
- **Pictures** (`tools/make_icons.sh`, 15 s, no Blender): 63 abilities, 48 items and 9 toppings drawn anew, bold shapes with an ink edge on a glowing ground in the hero's colours; for items the ground says what they are for (red attack, violet magic, blue protection, green health, teal walking). Before and after: `review/three/icons.jpg`. The Blender tools for the old ones are gone; hands and number signs moved to `tools/make_signs.py`.
- **Fifteen heroes to come** (`docs/cast/README.md`, drawings by `tools/make_cast.sh`): eight from Iquitos (the keeper of the iron house, a boat racer with her motor, a sloth courier, a forest trickster, the dolphin in a white suit, the weather lady with her cloud, the market parrot, the captain who sleepwalks), seven from Kinshasa (a street wrestler, an okapi nobody believes in, the traffic robot, a dandy of three colours, ten thousand bottle caps, a double bass made from a door, the hippo ferry). Three for every place in the team; seven are animals, spirits or machines, because Ciuccio and Munaciello are the user's favourites. No real people, no sacred objects. Nothing is built or balanced: the numbers are first guesses.
- **Why there are pizzerias in Iquitos and Kinshasa:** Margherita and Marinara took their quarrel on tour. The two sides, their ovens, their kitchen hands and the coffee bars are the same everywhere;
  the city round them, its animals, its bosses, its traffic and what people say are its own. The rules are the same too: only positions differ (`data/towns.gd`), names and models are in `data/town_words.gd`.
- **Three layouts, not three paint jobs.** Naples: one channel straight across the lanes. Iquitos: the river parts round an island in the middle, meets again in a black lagoon; four ferries; whoever fights in the middle has
  water behind them. Kinshasa: the river runs along the lanes, the top lane crosses it near home and goes on along the far bank; rapids in the middle. The grid stays 160 x 100 and mirrored, so both sides have the same way to everything.
- **Iquitos, the look:** red clay and grass instead of stone; the Malecon with cement tiles, the Island with river stones and a board walk, the Long Pier all boards. Houses on poles with porch, ladder and hammock, merchants' houses with
  glazed tiles, floating houses. Landmarks are our own takes: an iron house from a catalogue, a kapok tree with a swing, a round palm-leaf hall, a juane you can eat in, a fountain with a paiche, a lookout, the night boat.
  Animals: ocelot, giant otter, tortoise with a potted plant (they keep the colours and the ingredients of cat, gull and crab). Bosses: Yacumama, a river snake with a family living on her third coil; Grandfather Island, a caiman that was
  taken for an island until somebody lit a cooking fire on it. Mototaxis instead of scooters. Yacumama is folklore, treated with respect: she nods, she is won over, not killed.
- **Kinshasa, the look:** swept red earth, low painted houses with a second colour up to the knee and rusty roofs, concrete of the sixties with screens against the sun along the Boulevard, printed cotton in the hiding places, mango and
  flame trees, yellow cans, parasols, loudspeakers. The Far Bank has six-sided pavers, the Boulevard is mended asphalt, the Old Railway still has its rails, level with the ground. Landmarks are cousins, not copies: a tower of four concrete
  petals with a restaurant that never opened, a traffic robot in sunglasses, a monument to a two-tone shoe, a hippo in a checked suit (for the love of dressing well), a bandstand, a station, a water tower, a river barge.
  Animals: goat, shoebill, pangolin on its hind legs. Bosses: Mokele, the one who stops the river, with two fishermen stranded on her back; Old Number Seven, a retired steam engine that got up, asleep on its turntable. Minibuses with everybody on top.
  Eight matches: 17 to 24 minutes, wins 4 to 4, a boss in most of them. The minibus passengers first had white dots for smiles, which looked like a caricature; changed at once.
- **Señor Bufeo, the nineteenth hero** (`review/three/bufeo.jpg`), from Iquitos, middle and mage: `tools/blender/bufeo.py`, 88 to 92% the same outline as his sheet. The story of the river dolphin who comes to the dance as a gentleman in a hat is told on the Amazon; here it is only about good manners and a wet floor, never about anybody's daughter.
  New rules, all in `tools/rules_test.gd`: every ability leaves a puddle under his shoes for 4 seconds; while he stands in one, or in the river, abilities cost nothing and hit 12% harder. So he is strong where he stays, and everybody can see where that is. Whoever takes his hand walks 1.8 m towards him ("CHARMED"). "Five in the Morning" is a wave all round, and for a second the river has him: out of sight and reach, back in the same place.
  Decided here: the rose goes through everybody, not only the first; his hat is a part of its own and really lifts; one hand holds it while he stands; the puddle is drawn by the shader of the ground marks, so nothing new has to be prepared in the middle of a fight. 12 of the first 21 matches won (57%), numbers left as they were designed. Sounds only measured, nobody has listened.
- **Pelejo, the eighteenth hero** (`review/three/pelejo.jpg`), from Iquitos, alleys and tank: `tools/blender/pelejo.py`, 91 to 93% the same outline as his sheet after three rounds. New for everybody after him: `COAT`, a kind of surface for fur in `view/hero.gdshader` (short strands that run downhill; the direction is stored on the model), and `lock()` in his script for tufts.
  Decided here: the parcel hangs from the right hand and swings, the left claws hook behind the strap; the clock on his box has stopped at four on the sheet and at eight on the model, nobody will ask. The arm of "Sign Here" is a real arm that grows out of his elbow (`view/long_arm.gd`).
  New rules, all in `tools/rules_test.gd`: slows and the river do nothing to him; unseen by enemies he walks 20% faster; "Straight From the Branch" takes him out of sight and reach for a second and puts him down where he strikes, always on open ground. "Sign Here" pulls up to 7 m instead of 4, but never past him.
  Computer players use the ultimate to strike and, below a third of their health, to get away. First 5 of 21 matches won: half the damage of Ciuccio, the other tank in the alleys. His numbers were raised, and the way from climbing to landing shortened from 1.8 to 1.4 seconds: then 10 of 21 (48%), left alone. Sounds only measured, nobody has listened.
- **Ngubu, the seventeenth hero** (`review/three/ngubu.jpg`), from Kinshasa, support and tank: `tools/blender/ngubu.py`, measured off his sheet, 93 to 94% the same outline from all three sides after three rounds. Blender 5.2.6 comes from `tools/get_blender.sh` into `build/blender`, nothing is installed; one model takes 8 seconds.
  Decided here: greyer than drawn (lilac looked like a toy), the bird a third larger than on the sheet (nobody saw it from the match camera), a jaw of its own: when he yawns the head goes back, because below the jaw is the belly.
  New rules, all in `tools/rules_test.gd`: friends within 6 m of him wade 15% faster instead of 25% slower; "Step Inside" takes a friend out of sight, reach and action for up to 2 s and puts them down with a shield. A player gets out sooner with S. If he falls, his guest is free.
  Computer players use it for a friend below half health and walk away with them. The drawing of the ultimate had him come up from below; in the game he stays where he is and only the wave runs. 25 of 42 matches won (59%, within chance), numbers left alone. Sounds only measured, nobody has listened.
- **Signal, the sixteenth hero** (`review/three/signal.jpg`), from Kinshasa, for the middle, built in code: `tools/make_robot.py` (two water tanks, a front door on the back, a traffic light, a solar panel, one glove that stops and one that points).
  Made 10% larger and lighter than drawn, because he looked thin and dark next to the others from the match camera. What he puts up (`tools/make_creatures.py`: lights, lamp_*, zebra, glove, p_whistle) is lit and moved by `view/showpiece.gd`.
  Two new rules, both in `tools/rules_test.gd`: mana by the light of day or of a coffee bar (`World._sunshine`; the sun is down after 700 s, on New Year's Eve from the start), and a field that stops every foe once and hurries friends along (`ally_haste`).
  Everybody Stop now warns for 0.45 s like Pulcinella's drum, so that it can be answered. Balance: 36 of 63 matches won (57%, within chance), numbers left alone. `tools/sim_match.gd` has `with=<hero>`.
  The mana bar says what is charging him ("Sun x2", "Lamp x3") and counts it in. Tried in Chrome in practice: crossing, big red light, no shader errors.
  Heroes in `data/heroes.gd` may have a `city`; without one they are from Naples. Sounds: `tools/make_hero_audio.py`, only measured, nobody has listened.
- **Choosing the city** (`review/three/cities.jpg`): three pictures under the heroes, taken in the game with the match camera (`tools/make_posters.sh`), and "Surprise me", which draws a new city for every match. Pointing at one tells its lanes, its river and
  its bosses. The heroes hang under a tab for their city. Today's fifteen are from Naples and play everywhere; the fifteen drawings hang under Iquitos and Kinshasa, marked "Still to come", with all they will be able to do. They cannot be played.
  Their words moved to `data/cast.json`, since the game reads them now. The city that is picked is built while the title is up; whoever presses Play before it is ready sees the loading screen, on the desktop too. The title itself stays in Naples.
- **People and paper of each city:** the neighbours, the boatmen and the customer in the rowing boat have faces and clothes of their own in Iquitos and Kinshasa (`LOCAL` in `tools/make_creatures.py`: same trades, same movements, other people). The bagpipers
  stay in Naples at Christmas. The Evening Crust has the city in its date line and ten small ads for each. Nobody chalks a volcano outside Naples. In a foreign city three of our team say what they think of it when the match starts (`Lines.AWAY`).
- **Loading screen:** hangs streets of the city that was picked, five each for Iquitos and Kinshasa, printed in their own colours. `/loading` alone tours all three. In a browser these pictures come with the second pack; until they are there, Naples hangs.
- A boss on an island has only one way in: computer players waited for each other on the wrong bank and never took it. Now each map works out where a side gathers (`GameMap.gather`). Eight matches: one boss each, 17 to 22 minutes, wins 4 to 4.
- **Sound of each city** (`tools/make_city_audio.py`, no samples, no paid generator): Iquitos has a river cumbia in E minor (wet electric guitar, scraper, hand drums), a slow evening piece for cane flute, birds and insects by day, frogs by night, small waves instead
  of surf, parrots instead of gulls. Kinshasa has a rumba in G whose fast part begins halfway, thumb pianos in 12/8 for the evening, somebody's radio in the street, a dance some streets away at night. The squeezebox on the corner plays the city's tune. Boss, last stand,
  victory and defeat sound the same everywhere. Checked by measuring only (in tune within 2 cents, loops without a seam, as loud as the pieces for Naples): **nobody has listened yet**. To go back, delete `audio/*_iquitos.ogg` and `audio/*_kinshasa.ogg`.
- **Behind the menu stands the city that is picked** (`TitleScene`, `review/three/titles.jpg`, pictures with `tools/look_title.gd`): Naples as before, Iquitos a landing of boards with the night boat, floating houses and the forest on the far bank, Kinshasa a roof with
  cement tiles, loudspeakers, the tower that never opened and the lights of the other bank. A short fade between them; "Surprise me" shows Naples, so as not to give the draw away. The umbrella pines on the Naples terrace were nearly white, because single trees never got their colour; now green.
- **Balance over all three cities, 222 matches** (seeds 101-129, 201-218, 301-336, 401-449): every hero 43 to 56%, sides 112 to 110, 15 to 27 minutes, 20 on average. Halfway Iquitos looked unfair (18 to 36), 49 more matches there came out 29 to 20 the other way: chance. Nothing changed.
- **Balance again, two numbers changed.** 237 matches after the fix for stuck heroes: Pulcinella won 63%, Ciuccio 37%, confirmed on fresh seeds (Totonno and Sasà looked weak too, that was chance). Ciuccio cleared the alleys too slowly: animals listen to a donkey now, he deals 25% more
  to them than others in the alleys. Pulcinella's Good Company gives 9 instead of 12, the ladle hits a little softer and comes half a second later. The same 141 matches (seeds 800-846, each city) afterwards: every hero 44 to 56%, sides 69 to 72, 15 to 28 minutes.
- **Sixty ability pictures for the fifteen heroes to come** (`tools/icon_cast.py`, `art/cast/abilities.webp`), in the manner of the others; the choice of heroes showed only the letters Q W E R before. Four each in the order of `data/cast.json` (`review/three/abilities_to_come.jpg`).
- **Warnings in chalk** (own idea): circles and strips of abilities about to land looked like glowing speedometers. Now somebody draws them on the paving, as in the hopscotch next to them: `view/chalk.gdshaderinc`, used by `disc.gdshader` (style 1, and the rim of burning fields) and `tell.gdshader`. Sizes, colours and times are the same. The flat oval under every shot became a soft patch of light. `review/three/chalk.jpg`: left before, right after.
- **Impacts are a drawn bang** (`disc.gdshader` style 4): the soft ring of light became a hard edge with ragged strokes towards the middle. Same size and duration. `review/three/bang.jpg`: left before, right after (the pillars of light on the left were level-ups that practice set off by the dozen; now one).
- **Cuts are one swing of a brush** (`disc.gdshader` style 3; Gennaro, Totonno, Ciuccio Q): bristles along the swing, a hard front and the reach drawn round the outside, instead of a smooth see-through wedge. Same size and duration. `review/three/swing.jpg`: above before, below after.
- **Who has what up shows on the ground**, for friend and foe (`disc.gdshader` style 7, `UnitView._has_up`): cream arcs round the hero = a shield, shorter as it is used up; orange thorns pointing outwards = the next blow is heavier. Before, a buff was only a pose. Using one now also gives a small bang and a few scraps at the feet. A hint ("Rings round their feet") explains it once, when the first rival nearby has one up.
- **A dash leaves a brush stroke** (`brush.gdshader`, `Fx.brush`) on the ground it really covered, in the hero's colour, dry after 0.7 s. `review/three/state.jpg`: above before, below after.
- **Bars stay readable in a crowd**: figures over a hero rise only to just below the bar, words ("Running swing", "SMACK!") stand to the right of the hero, and stacked bars leave room for the ability lights. `review/three/plates.jpg`: left before, right after.
- **What runs out for a team stands on small cards** under the score (Pizza, Lava, Quick hands, Hands afraid), edged in the team's colour, blinking for the last 5 seconds; gold rises under the damage figure instead of through it. `review/three/timers.jpg`: left before, right after.
- **A card for whoever has fallen** (`Hud._fallen`): who felled you, the four things that hurt most in the last 12 seconds (abilities, blows, oven, animal, street; a small face = somebody else's), a ring counting down, and a button to the shop. Point at a picture for its name. `review/three/fallen.jpg`: above before, below after.
- **Friend and foe for colour-blind players** (pause menu, "You, friend, foe"; `Game.apart`, `Game.you/friend/foe`): yellow, blue and dark red instead of green, blue and red. Calculated, not guessed: with the usual colours your own bar and a rival's are 19 apart for the commonest colour blindness, with these at least 46 for every kind. The usual colours stay the default. `review/three/apart.jpg`: top left usual, top right the new ones, below each as a colour-blind player sees it; last row Kinshasa. On Kinshasa's clay the foe's ring stays faint for them; the bar over the head is clear.
- **Colon and exclamation mark redrawn** in our typeface: the lower dot was nearly twice as tall as the upper one, so "Graphics: High" read as "Graphics; High". `review/three/colon.jpg`: above before, below after.
- **First volley of a match, desktop**: shots and effects are shown to the graphics card once while the card with the teams is up (`view/tour.gd`, 37 ms), as the browser version already did; the new brush stroke is on both lists. Same ride through Naples: shaders built during the fight 10 before, 2 after; worst frame of the game's own work 23 ms before, 18 ms after. Still open: those last 2, and frames of 12-15 ms without any shader. Measured on the opening stretch only (about 30 frames with the software renderer), never on a real graphics card.
- **News beside the open shop** ran over the faces in the list of who felled whom (seen in Chrome at 1600 x 900): with the shop open that list starts a row lower. `tools/look_text.gd` now has this page and counts the faces in the list; without the fix it reports it, before it could not see it.
- **The face of whoever fell**, in the list at the top right, was so dark that it looked empty at a glance: brighter, still dimmer than the winner's. `review/three/feed.png`: left before, right after. Looked at in Chrome as well: timer cards, fallen card, pause page, new colours and letters, without shader errors. Not yet in Chrome: the hint "Rings round their feet".
- **"Low" and "Ultra" slower than "High" in the browser** (user, RTX 3060 Ti: High 160 and more, the other two under 60). Cause: every frame Low stretches the finished depth picture and Ultra takes it out of a multisampled one, both with the stencil in it. Chrome on Windows cannot do that on the card; it fetches the picture into main memory, waits, converts it point by point and sends it back (read in ANGLE's source, `Blit11.cpp`). High copies like to like, which stays on the card. `tools/web_head.js` part 1b leaves the stencil out of those copies, nobody reads it there. Counted per frame before and after in Chrome: no such copy left. **Not yet measured on the user's card**: `?bench=1` against `?bench=1&stencil=1` (the old way).
- **Practice** (own idea; the button beside PLAY, `yard=1` on the command line). `sim/yard.gd`: three rivals who stand still and get up again, a friend with half their health, no kitchen hands, traffic or lottery, ovens that cannot fall. The panel on the left changes heroes on the spot, sets the level (1, 6, 11, 18), and turns on: waiting for abilities, rivals who hit back, kitchen hands. It counts what the last exchange was worth. The shop is open anywhere, with all the gold. `tools/yard_test.gd` lets all fifteen use everything on every level in all three cities.
- Browser: the page now also recognises the shadow shaders of things drawn in swarms (the engine writes a space there). 12 variants that could not be translated and 24 that nobody used are gone. Checked in Chrome: practice, changing heroes, level 18.
- **Nothing hangs in front of a hero any more, and nothing gives a hidden one away.** Strings of lamps and parasols thin out over heroes the way the washing did (`City.overhead`, `view/city.gdshader`, `view/halo.gdshader`). The washing also thinned over enemies the player could not see, which gave them away: now only for those in view (`Scenery.follow`). `review/three/in_the_way.jpg`.
- Bug since the new cities: the number over the lottery table was missing, and every frame with the table on the screen wrote an error. `tools/look_text.gd` now moves the camera to each such place.
- **Grandfather Island has a bed.** The bare floor he slept on is dried mud in plates now, with his own damp print in it: belly, snout, feet and a dragged tail, seen whole once he is gone (`review/three/island.jpg`, `view/terrain.gdshader`).
  Palm roofs in Iquitos are weathered instead of bright yellow. "Hit by 4 minibuses" instead of "met 4 of the minibuses"; traffic, not scooters, spares Nunzia.
- **Muddy water in the browser** was some 27 of 255 steps too bright (glow and light were each turned into screen colours, then added). `OUT_BOTH` in `view/screen.gdshaderinc` corrects it for Iquitos (within 3 steps by day) and Kinshasa (slightly browner than on
  the desktop). By night both cities are 10 to 20 steps brighter in the browser, land included. Naples is unchanged (`review/three/browser_water.jpg`: left desktop, right browser).
- **Kinshasa's rapids** were one regular washboard of white stripes. Now short crests, heaped up as if behind rocks, with dark water between (`review/three/rapids.jpg`, `view/water.gdshader`).
- **Stutter and flicker in the new cities.** Riding through a match costs per frame about what it does in Naples (worst single frames 20 ms Iquitos, 26 Kinshasa, 23 Naples, on a machine without a graphics card).
  Flicker by day at five places each: 0.27% of the picture in Iquitos, 0.23% in Kinshasa (two places in Naples: 0.34%). By night, and at the other 40 places, not measured: too slow here.
- **Nobody gets stuck beside a tower any more.** A walk to some 440 places in each city (`tools/stroll.sh <folder> [town]`, new for the other two) found heroes standing still for good in the narrow gap between a tower and a house: 5 places in Kinshasa, 2 in Iquitos.
  Routes go round the open side now (`World._open_side`). 2,620 walks, none fails; the walk is part of `tools/test.sh`.
- **Browser version checked in Chrome** with menu, city choice, loading screen and a match in Kinshasa: works, looks like the desktop. The new pictures had been unpacked to 4 MB each; that is mended, and what only the other two cities need comes with the second pack:
  47.7 MB before the title, 45 MB while it is up. If that second pack never comes, every match is in Naples.
- `tools/look_menu.gd keep=<folder>` shows the title in 4 s, `tools/look_wall.gd` the loading screen. Before and after pictures of this branch: `review/three/`.

## Decisions

- Two rival pizzerias. Each Great Lantern becomes a wood-fired oven: put out theirs before they put out yours.
- Heroes keep their place in the roster (role and style), so bots and balance carry over; names, looks, words and some abilities change.
- The repository keeps its name for now; the title in the game changes.

- Title: RiverRivals, chosen by the user on 25 December 2026: easy to say, and it suits other cities later (it was SPACCAFORNO before). Teams: Margherita (green) and Marinara (red-orange), colours that stay
  apart for colour-blind players. The six lanterns become coffee bars, the bosses Parthenope and The Mountain.

## Parked

## Log

- Step 1. Fixed: the King's +15% power lasted until the next level or purchase instead of two minutes; heroes nudged off their
  path could cut through wall corners. Faster: panels drawn 30 times a second with health bars split into `view/overlay.gd`,
  minimap fog as one texture (frame cost of the game's own code 7.4 to 6.0 ms in a team fight). Added `tools/test.sh`.
- Step 2, part 1. New cast of ten, kitchen hands, street animals, Parthenope, The Mountain, oven towers, Great Ovens, coffee bars,
  scooter, projectiles, names, texts, sounds and a 6/8 tune. Carmela kicks a real ball, Nunzia dashes on a scooter.
  `tools/screen.sh` gives a virtual screen inside the sandbox. Next: map and landmarks, coffee and scooter mechanics, title, README, ART.
- Step 2, part 2. The map is a city: `view/city.gd` fills blocked ground with houses, terraces, domes, stalls and lamps (about 800
  buildings in 2 seconds, one mesh per 20 x 20 patch), eleven new landmarks, pizza signs over both yards, the bay with fishing boats,
  lamplight at night as one small texture instead of real lights. Coffee bars brew cups to drink; scooters cross the map every
  50 seconds (`World._update_traffic`). Title screen: a terrace over the bay with Vesuvius. README and ART rewritten; unused forest
  code and textures removed. Next: step 3.
- Step 3. Fixed: the coffee sound's import file named a target that could never exist, so it was silent; `play.sh` imported only once
  ever, so anything new stayed missing after an update (it now looks for changes, and says so if the models are not built).
  Low graphics: small things on the houses no longer cast shadows. Measured: 2.9 ms of the game's own code per frame in a team fight,
  one frame in 1200 above 8.3 ms; 150-390 thousand triangles in view. `tools/look_map.gd` now prints that.
- Step 4. Bosses resculpted and facing the viewer. Each hero's abilities throw up bits of their own trade (`Fx.SCRAPS`), heroes say
  a few words now and then (`data/lines.gd`, looks only), fireworks when an oven falls, and at the end the camera goes to the last oven
  for five seconds before the board. New tools: `look_creatures.gd`, `look_party.gd` (always pass `skip=`: without it the match is
  played live, about a second a frame here).
- Step 4, continued. New faces for all ten heroes, hints shown once each (`view/hints.gd`), pigeons that fly up from whoever walks
  through them (`view/pigeons.gd`, only for units the player can see), and a painted picture for each of the 31 items and 42
  abilities (`tools/make_icons.py`) instead of a few shared symbols. Balance from 72 bot matches: Concetta's healing down a little,
  Gennaro's damage and Gaetano's health and reach up a little.
- Step 4, the lottery (`World._update_lotto`, `view/lottery.gd`): a call every 150 seconds on one of the three bridges, four prizes, a sculpted
  table, bots that go and fight for it (about 7 draws in 8 are won, shared evenly). The little lamp boats have fishermen and painted hulls,
  moored boats moved out of the scooters' way. Balance: every role has two heroes, so win rates are duels. After the second round the
  marksmen stand at 52-48 and the supports at 54-46; Concetta still beat Gennaro 2 to 1, so her third hit went from 5% to 4% and his
  last crust from 18% to 22%.
- Step 4, neighbours (`view/neighbours.gd`): card players at every second cafe table, and on the corners people sweeping, playing the squeezebox
  or waving a flag, on pavements no hero can reach. They cheer when somebody falls, an oven goes out or a number is drawn, only where the
  player can see it. Tables made larger to fit them. `play.sh` says when an update brought models that are not built yet.
- Step 4, the shop shows large pictures, the main stats, what an item is made of and one "good buy now" in the usual order. The final board gives
  three small prizes (most coffee, most scooters met and so on, `Hud._prizes`).
- Step 4, strings of coloured bulbs across the lanes (`City._festoons`), between the ovens, thin enough not to hide anybody; they glow after dark.
- Step 4, two quiet sound beds (`Sfx.surround`): the sea near the quay and the channel, and the street (voices without words, cups, a far-off
  scooter), which thins out at night. They follow the sound volume, not the music's. Checked by level and loop only: nobody has listened to them yet.
- Step 4, the fourth abilities are staged (`view/showpiece.gd`): a chandelier, a rocket and one enormous hoof come down, a bass drum is struck,
  Nunzia spins on the scooter, Gennaro's floor burns. Each prop lands exactly when its warning circle is full. No camera shake, on purpose.
- Step 4, five new heroes, one for each place in the team, so a match draws two of three (`Heroes.pair`): Totonno the removal man (his piano falls),
  the Munaciello (Naples' house spirit: picks pockets, throws the kitchen about), Zia Assunta (cards, salt and a very big red horn), Mimi (mandolin,
  flowerpots) and Sasa (lemonade). Each has its own passive in `sim/world.gd`: sturdy, pickpocket, jinx, tempo, refresh. `roster=a,b` picks who plays in tests.
- Balance after round 3 of 72 matches: Ciuccio and Fiammetta slightly up, Nunzia and Pasquale slightly down.
- Step 4, the stall (`view/stall.gd`): from the menu the camera swings to a crib maker's stall like those in San Gregorio Armeno, with a figure of every
  hero in bare clay. Winning a match with a hero paints theirs; wins are kept in the settings file (`won`, `played`). `stall=a,b` shows it in tests.
- Step 4, an opening board (`Hud._tonight`): who plays whom, one row for each place in the team, while the camera comes down. A click or key skips it.
- Step 4, a short match (`World.hurry`, "Quick bite" in the menu): 1.6 times the money and experience, weaker ovens, bosses and lottery sooner;
  10 to 15 minutes in seven bot matches, against 18 to 29 for a full one. `short=1` in the game's test options, `quick=1` in `sim_match.gd` and `soak.gd`.
- Step 4, the streets closer up: shop fronts painted as open counters, panelled doors or daubed shutters with a name board above (`city.gdshader`), market stalls
  with poles, a cloth and sloping crates, and `view/paving.gd`: chalk drawings, manhole covers and gutters in one mesh, from `tools/make_chalk.py`.
- Step 4, models: Mimì plays the mandolin (`Rig._play`: it hangs on the chest, both hands are put on it, a shot is one hard strum) instead of aiming it, and
  has a right hand again: a hand buried in a prop vanishes in the sculpt, so the mandolin is sculpted beside it. Carmela's shorts are slimmer.
- Step 4, the end of a match: winners jump and wave to the camera, losers look at the ground (`party` in `UnitView` and `Rig`; `act=cheer|sulk` in `look_motion.gd`),
  the camera takes in the winners as well as the oven, and `until=win` in the game's test options goes straight there. An oven that is put out leaves a ruin with
  cooling embers and smoke (`view/ruins.gd`, sculpts `ruin0`, `ruin1`). Low, because people may walk through it.
- Balance over 120 matches with the fifteen: only the carries were off, the rest 44% to 57%. Mimi 64% (attack damage 60 to 59, tempo 4% to 3%), Gaetano 39% (a little health and damage, stronger burn).
- Step 4, ground: The Mountain stands on a round island in the channel (the rules never look at water depth), and the channel has a quay: a raised kerb and a
  straight wall instead of a sloping bank. `hour=0..1` in the game's test options shows any time of day.
- Step 4, the seafront and the night: a lido of striped parasols and sunbeds along the bay (`City._lido`), and street lamps, corner lamps and coloured bulbs that
  visibly glow after dark (`City.glows`, `halo.gdshader`: one draw call, no cost by day).
- Step 4, printed cloth: stripes, flowers, lemons, moons and stars are drawn by `hero.gdshader` from a number per vertex (`paint` in `make_heroes.py`), so they are sharp
  instead of as coarse as the mesh. Long skirts follow the knee further, so that legs no longer come through (Zia Assunta, Munaciello).
- Step 4, a proper crew: kitchen hands come in three faces per job (`CREW` and `face` in `make_creatures.py`, picked by `Creatures.hand`): the usual cook, a zia
  in a headscarf, a nonno with glasses; the usual thrower, a girl with bunches, a bearded beanpole. All creature models are read when a match is built.
  Balance over 72 matches (seeds 501-572): Gaetano 52%, Mimì 48%, Carmela 50%; Munaciello 37% after 49% in the 120 before, so left alone and watched.
- Step 4, deliveries (`World._update_order`, `view/delivery.gd`, sculpts `customer` and `p_box`): somebody in a boat on the channel orders a pizza halfway between
  two draws of the lottery. Bots run too (`_order_worth`). In 12 matches (seeds 901-912): 60 of 93 orders delivered, 17 boxes eaten by the other side.
- The sides of the three bridges stand 0.2 further in: a strip of water showed between them and the paving.
- Leftovers after a shown match, measured headless: none for opening and leaving one; 8 to 13 small objects per four minutes of play once caches are filled, and
  no nodes or resources. Too little to matter; not chased further.
- Step 4, hair: `hero.gdshader` and `creature.gdshader` draw strands on everything of kind HAIR (straight down, parting at the crown); front locks and sideburns
  are flat (`flat=` in `make_heroes.py`) instead of round, and the donkey's coat is matt.
- Step 4, cloth: soft folds on everything of kind CLOTH in `hero.gdshader`, made of a few warped waves (noise looked like bark), and whites no longer burn out.
- Step 4, water: the channel and the bay read their noise and ripples blurred (`textureLod`), which took away the scratches; the western sky is rosy at dusk, not brown.
- Balance over 144 matches (seeds 501-572 and 601-672, the second half with deliveries): 41 to 61%; sides delivered 196 and 181 pizzas. Pasquale won 60% in both halves:
  letter 68+41 → 65+40 (0.64 → 0.62), stun 1.0 → 0.9 s. Zia Assunta 42%: cards 78+44 → 81+46 (0.72 → 0.74). To be checked with the next run.
- Step 4, a summer shower in about half of the matches (`view/weather.gd`, `rain.gdshader`, global shader value `rained`, sound `rain`): 50 seconds of rain and grey
  light, then two minutes of wet streets with puddles. Decided by the match's seed, never seen by the rules. Test option `rain=20` (seconds since it began).
  Running `make_audio.py` also changes `sea.wav` and `street.wav` slightly; those two were put back.
- Step 4, clothes that lie on the body: new `Sculpt.sheet` in `tools/sculpt_lib.py` moves the body's own surface out a little and cuts it to an outline. Used for the
  bibs and straps of Gennaro, Totonno and Sasà and Rosaria's shirt front, which were lumps before. Gennaro has slimmer rolled sleeves (`arms(upper=False)` leaves out
  an arm nobody sees), Carmela a fitted football shirt, Pulcinella a belt clear of the smock. Sailor's stripes run square to the sleeve instead of in rings at the shoulder.
- Step 4, bushes with leaves: every potted lemon tree and pot plant has a dark heart and small pointed leaves (`_bush` in `view/city.gd`; a generator of their own, so
  the streets stay as they were); window boxes get nine leaves each. Lichen on the roofs is read blurred and stains whole tiles, no more diagonal scratches.
- Step 3 again, loading: `_quad` and `_turned` in `view/city.gd` write to the mesh in one go. Same meshes (compared number by number, differences below 0.000002),
  the city builds in 1.7 s instead of 3.4 s, a match starts in about 2.7 s instead of 4.4 s (measured with other work running).
- Balance over 216 matches (seeds 501-572, 601-672, 701-772; 144 with deliveries): 42 to 61%. Pasquale beat both other mages 61% of the time and less damage changed nothing, so it is
  his two holds: root 1.3 → 1.0 s. Mimì 42%: each quick attack in a row gives 4% instead of 3%. Zia Assunta 42%: jinxed heroes deal 12% less instead of 10%. To be checked with seeds 801-872.
- Step 4, umbrellas: when it rains the neighbours put them up one after another and fold them when it stops (`_umbrellas`, `_shelter` in `view/neighbours.gd`, `umbrella.gdshader`; one mesh, drawn only while it rains).
- Step 4, townspeople and gull: the sweeper has glasses, earrings and lips, the supporter shouts (`lips` in `tools/make_creatures.py`; `mous=None` in `cook` leaves the shared mouth out), the gull's wing is two
  layers of long feathers. The townspeople's models had not been rebuilt since mouths were moved: after changing `cook` or `face`, rebuild all creatures (40 s with `JOBS=5`).
- Step 3 again, robustness: `tools/soak.gd wild=1` lets five players press everything at random (off the map, at friends, while dead, shopping in between); one such match is now part of `tools/test.sh`. Thirteen matches,
  87 of 90 hero and key combinations cast, nothing impossible and no script errors.
- Step 4: the bell tower has a real clock on every side (twenty past seven), the quay's pots have lobsters in them.
- Step 3 again, pages: `tools/look_text.gd` opens every page (menu, stall, match, shop, scores, pause, end) for every hero and reports texts that cover each other or leave their panel or the screen; part of `tools/test.sh`.
  It finds the two faults known so far when they are put back. Fixed: "Go home to buy" lay over the shop's title. The call about rain only comes while the shower begins.
- Balance, two batches with the same rules (seeds 801-872 and 901-972, 144 matches): every hero between 45 and 56%, sides 70 to 74. Mimì had 64% in the first batch and 44% in the second: one batch of 72 is not
  enough to judge a hero (about 7 points either way), so changes from now on only after two. No further changes.
- Top bar: songs beside the ovens, everything that runs out (lava, quick hands, fear) under the panel from the middle outwards. `look_text.gd` now also shows a page with everything on.
- Looked at 24 creature and prop models close up (carts, ovens, scooter, crab, things thrown): nothing to redo.
- Paid coffee (caffè sospeso): whoever drinks leaves one behind for 15 gold; the next other person to drink there, friend or rival, gets a coffee 1.6 times as good and the payer gets 35 gold. It outlives the bar's
  change of sides. In two matches about 27 were drunk in each, 4 in 10 by a rival. A golden saucer marks it, at shut bars too. Balance batch with it: seeds 1001-1072.
- News for the whole city (lottery, ovens, bosses) now waits its turn under the top bar instead of lying over the fight in big letters; short words to the player ("Not ready") have their own place above the
  abilities and no longer wipe the news out. The shop does not suggest Worn Sneakers to somebody who wears better ones.
- Coffee bars are solid (`World.bars`, bodies like the ovens): heroes used to stand inside the model, about 130 seconds all told in one match, now none. Coffees per minute over 7 and 8 matches: 1.6 before,
  1.4 after, within the usual spread. `tools/soak.gd` now reports heroes inside a bar or an oven.
- Things in the way: `tools/look_props.gd` lists scenery that stands where heroes walk. Clean apart from what is meant (washing, bridge walls). Feet now go up and over the bridge walls instead of through them; the
  lottery table stood in the wall and people stood in the table: moved onto the bridge (`World.LOTTO_TABLE`) and solid while it is up, for kitchen hands too.
- Feet look a little ahead, so they are up before the bridge wall instead of in it (at most 0.03 deep, measured while walking).
- Balance with the paid coffee, bars not yet solid (seeds 1001-1072): sides 38 to 34; heroes 34% (Sasà) to 62% (Pasquale). Second batch with solid bars and table: seeds 1101-1172. Judge both together.
- 'O panaro (`World.baskets`, `view/panaro.gd`, models `signora` and `panaro`): four pairs of balconies that lie alike on both halves; first to come takes the basket. Over 12 bot matches about 13 were taken in each,
  81 in the west and 76 in the east, a quarter by a rival. No trees are planted in front of these houses. If the city's plan changes, `BASKET_HOUSES` must be found anew (`City.fronts`).
- Speed after today's additions, against this morning's version (d9e2b10): 0.9 ms a step of the rules in both, 3.1 to 3.3 ms of script a frame in both, no frame above 9 ms. `tools/cpu_profile.gd` also runs with --headless.
- Balance over 288 matches (seeds 801-972, 1001-1172; the later half with paid coffee and partly solid bars): every hero 44 to 56%, sides 145 to 143. Nothing changed. Baskets are not in these figures.
- Hands: keys 1 to 4 (`MatchView.gesture`, `Lines.HANDS`, `art/hands.png` from `tools/make_signs.py`). Those standing near may answer, and bots use them after a kill, a scooter, a coffee. Only for show. The horns
  point down on purpose: that is against bad luck, up would be an insult.
- Faces: `face(grin=0..1)` in `tools/sculpt_lib.py` gives a laughing mouth with teeth and raised cheeks; nine heroes use it, the lawyer, Concetta, Gaetano and Fiammetta keep theirs shut on purpose. `Sculpt.touch` finds a point on
  the finished skin and `Sculpt.mask` lays a stiff film over it: Nunzia's freckles, Carmela's match-day stripes, Rosaria's beauty mark, and Pulcinella's half mask, which now fits the face and leaves both eyes and the mouth free.
- Front-line minions carry a tray with their own side's pizza instead of a grey pot lid (`pizza()` in `tools/make_creatures.py`): mozzarella and basil for Margherita, garlic and oregano for Marinara. About 100 triangles more
  each. Very flat shapes there must be flattened balls: a `lathe` that is nearly flat falls apart. The tray leans back so the pizza shows from the camera; held upright only its edge did.
- Quay: the blue puddle that was meant to be a fishing net is now a heap with a visible mesh and floats, next to a bucket whose octopus is leaving (`quay(0)` in `tools/make_landmarks.py`, two on the map, 13,000 triangles each).
- Balance with baskets, 72 matches (seeds 1201-1272): sides 36 to 36, median 22.6 minutes. With the four batches before it, 360 matches: every hero 45 to 56%, sides 181 to 179. Rosaria 65% and Assunta 38% in this batch
  alone, but 52% and 46% over all five, so no hero was changed.
- Hair: `Sculpt.lock` (strands lying round each other along a curve; many turns make a ringlet) and `Sculpt.plait` (three real strands) in `tools/sculpt_lib.py`. Carmela, Rosaria, Nunzia, Fiammetta, Zia Assunta, Mimi and
  Concetta use them instead of cones and strings of balls. Triangle counts did not change, they are fixed per hero.
- Texts: the honours on the end page ran out of their cards (seven of the ten could). `Ui.txt_fit` shrinks a line to its place, `Ui.card` draws a small box the text check knows about, and `tools/look_text.gd` now also
  measures buttons and tries every honour with the longest name. The top bar says "3 put out" instead of "3 ovens", and the score in the corner has a dark plate.
- Natale: `City.natale()` is true from 8 December to 6 January (options natale=1 and natale=0). Garlands turn gold, red and green, the far pole of each carries a lit comet (`City._comet`), up to eleven cypresses become dressed firs
  (landmark `albero`, spread over the city and kept off the quay pieces), and the accordion players are bagpipers (creature `zampognaro`). For the eye only; the dice that place everything else are not touched.
- Triangles, counted with the new `tools/draw_count.gd` (no graphics card needed; seven places, mean): picture 399,000 to 336,000, shadows 1,116,000 to 621,000. Ovens and landmarks cast their shadow from a plain stand-in
  (`Sculpts.shade`, made in parallel by `cast_shades`), match heroes have detail levels (`Sculpts.lods`), and every flock of pigeons is its own object, so those out of sight are not drawn. Side by side the pictures look
  the same. The count is taken in a tiny window, where heroes simplify sooner than on a full screen. Price: the first match of a session loads 0.45 s longer. Christmas costs 4% more triangles and no draw calls.
- `tools/look_text.gd` waits for the menu instead of leaving a match that does not exist.
- Whole figures next to each other: Mimì was the plainest. Now a stage coat with satin lapels and collar, turned-up cuffs, gold buttons, notes embroidered on the tails, a ruffled shirt front and piped trousers.
  `Sculpt.touch` takes a `reach`, so details can be laid on coats as well as faces. Next plainest: Carmela's shirt and Rosaria's blouse.
- Carmela wears the 17, the unlucky number in Naples (front and back, stripes on the shoulders and shorts, and a line about it when she puts someone out). Rosaria has a proper waistcoat with satin edges, a striped
  bar towel over one shoulder and a coffee cup sewn on the apron. `Sculpt.skin` and `touch` take several bones at once, and a ray that misses now says which one. A recipe runs in half a second without building it.
- Step 3 again. Processor: 3 ms a frame on average, never over 9 ms (two matches, without drawing). Memory: seven matches started and left in a row, not one object more. Screens: the text check knows other shapes
  (`shape=2100x900`) and `tools/test.sh` now also tries ultrawide and 4:3. Found: on tall screens (16:10, 4:3) the hint on the stall lay over other names. It now has a fixed place under the panel, and the name lights up.
- The corner musicians can be heard: a slow pastorale on the bagpipes at Christmas, a jig on the squeezebox the rest of the year (`tools/make_audio.py`, both our own tunes, loops of 24 and 15 s). Only within about
  14 m of the middle of the picture; the music steps back meanwhile; each plays 45 s and rests 45 s. Checked by measurement only (every note in tune, even level, clean loop); nobody has listened yet.
- Capodanno (31 December and 1 January, `view/botti.gd`): dusk from the start and night after seven minutes, rockets from roofs and pavements now and then, and from everywhere for 22 s when it strikes midnight at 10:00.
  For the eye and ear only. Fewer rockets when the picture is full of effects; it never rains that night. All fireworks, the winner's too, now burst into streaks in their own colour instead of pale dots.
- Gennaro's apron: a slice of pizza sewn on the bib, white piping, and two floury handprints where he wipes his hands. The same slice (`badge` in `tools/make_heroes.py`) is the sign on both sides of Nunzia's box.
  `BIG=2 tools/preview.py` draws models at twice the size.
- Colours: the tone curve (AgX) fades bright colours towards white, so reds came out salmon by day and pink at night. `deep()` in `hero.gdshader` and `creature.gdshader` makes strong colours darker and purer before
  they are lit; white, grey, skin and stone are left alone. The curve itself stays, because the whole city is balanced on it. Tall boots got a calf of their own (`Sculpt.boots`): the trousers used to come through at a deep knee bend.
- Title screen: it now keeps the calendar like the city does (`City.natale()`, `City.capodanno()`). At Christmas a dressed tree, a piper, coloured bulbs and snow on the volcano; on New Year's Eve night falls over
  the terrace and rockets go up behind the rooftops. `natale=0/1` and `capodanno=0/1` work there too. `tools/test.sh` checks its two extra screen shapes side by side: 97 s -> 80 s with the same checks.
- Trattoria tables: ladder-back chairs with straw seats, a checked cloth in the colour of the pizzeria whose half it stands in, pizza, flask and glass; crates are slatted and heaped with fruit. The city's paint, cloth and
  washing go through `deep()` too, and yellow, straw and wood are left out of it in all three shaders (they turned to mustard). When a prop is rebuilt it must roll `rng` exactly as often as before, or everything after it moves:
  compare `city.tables`, `city.corners` and `city.rng.state` with an older copy.
- Fire: `flame()` in `make_creatures.py` sculpts seven S-bent tongues with air between them (small flames stay a drop), the builder writes `fires` (place and height) into the model's header, `view/creatures.gd` puts the height
  into CUSTOM0.w, and `creature.gdshader` sways the tongues, tears off the tips and colours them from yellow at the foot to deep orange at the tip out of the flame's own colour. A sculpt can have several fires: give each its
  own limb with channel 7 (the Great Oven's four torches use the arms and legs). Rebuild the creatures after pulling this.
- Match start: 2.4 s -> 0.7 s for the first, 1.6 s -> 0.16 s for every later one (headless, this computer). The ground and the city come out the same every time, so they are kept (`City.of`, `Scenery._kept`; one city for
  Christmas, one for the rest of the year) and built on another core while the title is up (`City.begin_early`, `City.settle` waits for it). `_lay()` may only touch numbers, never meshes, textures or the tree; `_put()` makes those.
  Models are read as whole arrays. Creatures no longer carry their resting position (it is `VERTEX`), and their fires go to the shader as a short list.
- Roofs and barrels: lapped ridge tiles, chimneys with a brick crown and two clay pots, aerials and skylights, a cat asleep here and there, barrels with staves and hoops. Chosen from the place (`luck`), never from `rng`.
- The signora with the basket: hair in curlers, gold glasses, rosy cheeks, a smile, a flowered apron. `cook(kind=1)` lifts the brows; without it everybody looks stern from the match camera.
- Every match ends in tomorrow's paper, The Evening Crust (`view/gazette.gd`): a headline and stories written from what really happened, a photograph of the oven going cold (taken behind a flash, without the panels), and whose purses were fuller through the evening. The scores are one click behind it. It only listens, so the match and its replays are unchanged. `tools/look_paper.gd` prints front pages without a screen; `until=fall` in the picture options puts an oven out at once, so an ending can be seen in a minute. On this computer keep `wait` short with it: the wait counts game time, and a frame takes about a second.
- The scooters have real riders, sculpted sitting on them (`sit()` and `Moved` in `tools/make_creatures.py`): a couple, a courier with nine pizzas, a family of three with a melon, a nonna with her shopping; the cat and the gull still drive as well. Three paints. Rebuild the creatures after pulling this (`tools/build_models.sh creatures`), or a match stops at the first horn.
- Bug and performance round: three long matches, two with random input and nine shown ones without a problem; 3.7 ms per frame on average, worst 9.2; memory settles after the third match (then about 0.15 MB each). `tools/soak.gd` has `rounds=`. Its matches use different bot levels by their place in the run, so the same seed ends differently at another place; that is not a leak.
- About a hundred scooters are parked along the kerbs (`City._park`): wherever the pavement is empty and one really fits between kerb, wall, stalls and tables. The place decides, so the layout and the dice are as before. A light model of their own (1,600 triangles, lamps off, `parked*`); cost: 362k triangles on average (was 348k) and 722k in the shadows (was 663k).
- Children play football in ten places (`kid_a`, `kid_b`, `City._pitches`, `Neighbours._play`): along the ground, a chip, or showing off. They cheer like the other neighbours and do not stop for rain. Games and parked scooters are placed last and know about every post, tree and pot; about eighty scooters are left.
- The ovens' fire was peach-coloured at the usual distance: the tone curve bleaches what is bright, and the flames reflected the sky. Now darker and redder colours, no reflections (`SPECULAR = 0`), and a soft glow in the air round each fire (`UnitView._glow`, the street lamps' shader without its bright middle). Goes for the Mountain and the title as well.
- Sasà and Mimì are written with their accents.
- Bug: a bot at home shopped only when one of its thoughts fell on every fifth step, so 17 of 60 easy bots (6 normal, 5 hard) walked off with all their gold at the start, and the same could happen at every return. That brake is for the dead, who ask at every step; now 0 of 240. `tools/play_test.gd` checks it. Matches from a seed differ from before because of this.
- The three tomato throwers have silhouettes of their own: Spilungone tall in a tall hat, Ninnella short and round in a headscarf. Two new neighbours: a seller of The Evening Crust and a sunburnt tourist with a camera.
- Balance after the shopping fix, short matches: 90 fresh ones 40 to 50 for Marinara (chance does that one time in three), but a first batch of 19 was 4 to 15. Another 90 are being played before this is called even.
- `paint()` in `tools/sculpt_lib.py` colours a surface wherever a rule says so. The alley cat has real tabby stripes with it, ringed legs, cheeks and a ruff; the supporter has a striped shirt, a bobble hat, war paint, a horn and a flag worth carrying.
- 7 of the 20 people on the corners stood where a house or a tree hid them from the camera. `Neighbours._seen` keeps them to places in view; when the corners run out they take empty pavement.
- Balance after the shopping fix, all 194 short matches: Marinara 110, Margherita 84 (chance does that about one time in sixteen). Not settled. The 360 matches before the fix were even (181 to 179). Next step: a few hundred more, and if the lean stays, look for what differs between the sides.
- 25 December 2026: the user asked to finish up. The loop and its backup are switched off; carry on only when asked.
- **Alleys as a jungle** (the user's wish: a use for the space between the lanes). Each animal sits on its own tiled floor with its sign, comes back stronger every time, pays those who work the alleys more, and they carry Nonna's Slipper to finish it.
- **Ingredients and the team pizza.** Cat: mozzarella (health). Gull: anchovies (damage). Crab: clams (pace, haste). In the bag they give half; three by your own Great Oven bake for 5 s and feed the whole team for 100 s. Whoever falls drops them, and anybody may pick them up for 25 s. 79 matches: 20.4 min on average, about 4.6 pizzas a team, wins 33-46 (Margherita-Marinara). With the 194 earlier matches above that is 117-156, which chance does about one time in fifty: Marinara probably has a small advantage that is older than the ingredients. To do: find it. `tools/sim_match.gd food=0` plays without them.
- **The man with the coat.** From 2:45 and every 160 s, for 50 s, in one of four places in the alleys, west and east in turn. One thing for 30% less than the shop, to whoever comes first; T buys. One time in four it is a brick: he keeps 60 gold, and T throws it (130 before armour, 1.25 s stun). He sells what most heroes on both sides want and can pay for. 20 matches: 19.9 min on average, wins 10-10, 46 sales in 138 visits by computer players. He is all hat and coat on purpose: no code-built faces. His lines are plain for now: [TEXT] is the user's to give. Next: fruit to pick.
- **After the user's first long match (2026-12-25).** An eye beside your own bar says whether the other side sees you; enemies fade out of the fog. Bots never aimed at anybody they could not see (0 of 4438 attacks). From home everybody walks 75% faster until the first blow (a trip home took 45 s). Going home bakes a pizza on the ground, and one lands at home. Undo (Z) until you leave home. Enter opens a list of orders for the team, G calls them; they answer, and refuse what would lose. Ciuccio: less damage and healing (as a tank he hurt as much as a mage). Bots now sometimes turn and bet on a fight when hurt and hunted, and put a corner between themselves and a chaser if it is nearly on the way home: 13 of 20 matches won against bots that do not bet, but with more deaths.
- **Pavement is walked on (user, 2026-12-25).** The first metre beside every street, where houses never stand, is open to feet and eyes (`GameMap.walk`); the city is still laid out along `GameMap.street`. Behind it something always shows why one stops: house, stall, tree or a garden behind a low wall. 22 matches: 19.1 minutes, 11 wins each.
- **One look (2026-12-25).** An emblem (a pizza split by the river) on the title and as the icon; the name in both sides' colours; the headline font ships with the game. One name for one thing: go home, Parthenope and the Mountain, and the streets by name. The scoreboard has the awning of the shop and the pause menu.
- **Loading page (2026-12-25), replaced.** PLAY froze the picture for up to 10 seconds. The merged version shows the wall of pictures instead, which the browser needs anyway.
- **Fire and film (2026-12-25).** The ovens' flames were solid shapes and looked like cut paper. The game now leaves those shapes out of ovens and towers and draws a volume of moving noise in their place (`view/fire.gdshader`, `Creatures.burn`); café posts, the Mountain and the title's post still have the old kind. `tools/film.gd` films the trailer inside the game, 240 pictures a second blended to 60 (without that blur 60 a second looked stuttery to the user). The user wants: the city and the map, then real play, under 30 s, nothing else.
- **Loading screen** (the user's wish: a wall of boxes with parallax between Play and the match, in the browser). Three layers per box glide past each other slowly and steadily, never with the mouse (the user's correction), the picked hero climbs out of the big frame, a Margherita fills up slice by slice. On the computer Play still starts at once; `wall=1` shows it there. The wall uses plain pictures only, no shader of its own, and lets go of them when the match starts. Hero portraits wait for their shaders while it is up. Rosaria is drawn in a new, cleaner way ("good for now", the user, 26 December 2026): `DRAWN` in `tools/make_loading.gd` says who is. The others and calmer streets follow only when the user says so. Known: her coffee pot covers the face in the box beside her, her hands have hardly any finger lines, two small violet patches on cheek and chin.
- **No key closes the tab during a match** (the user's wish), see `view/tab_guard.gd` and the README. Tested with sent keys in a windowless Chrome; a real Ctrl + W in Chrome, Edge, Firefox and Safari still has to be tried by hand.
- **Scoreboard, settings, smaller panels (user, 2026-12-26).** The scoreboard (Tab) shows both sides face to face, one row for each place in the team, with ovens, bosses and kills on top and what ending a run pays (`Hud._board`, pictures with `tools/look_board.gd`). The panels at the edges can be 70 to 100% (`Ui.shrink`, 80% unless changed); pages one opens to read keep their size. One settings page for title and match (`view/settings_page.gd`) instead of the list in the pause menu. "Home B" is gone from the dock.
- **You steer the boats (user, 2026-12-26).** They ran a fixed route, and a right-click with a normal finger never got in at all: the held button turned "get in" into "walk there" one frame later. Now a boat is free on its half of the channel (`GameMap.afloat`, `sail`); every order to move steers it, a point on land takes it to the bank from where that point is reached soonest, and the hero walks on. A card says how, near a boat and on the first three rides. Bots use the same orders (20 to 38 rides a match in 8 matches) and also fight Parthenope and the Mountain from the boat. Open: nobody has judged by hand whether 8 m/s is too good for running away.
- **Stuck after a knock (2026-12-26).** Somebody knocked behind a corner walked against the wall until the next click (3 of 240 walks with a knock). Now the way is looked for again after a quarter of a second (0 of 240, `rules_test.gd _knocked`).
- **Both versions are one (user, 2026-12-26).** The three cities, browser version, logo and title came from `three-rivers`; walkable pavement, steered boats, the ovens' fire, orders to the team, undo and the trailer tool from `main`; now all of it works in every city. The emblem and the pizza loading page went. In Iquitos and Kinshasa large things (stalls, canoes, tables) moved off the pavement into the yards behind it (`City.spread`), with gardens behind planks or low walls (`City.bed`). 8 bot matches each: Naples 18.8 minutes, Iquitos 19.9, Kinshasa 19.0; 13 of 24 won by the eastern side.
