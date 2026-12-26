# To look through and veto

Everything on the branch `three-rivers` that was decided without you, 26 December 2026. The reasons are in `docs/PLAN.md`. Nothing is pushed.
If something has to go, name it by its number, for example "4: Grandfather Island out".

Try it on the desktop: `godot --path .`, pick a city at the bottom left. In a browser: `tools/build_web.sh --serve`, then http://localhost:8060 (the build in `build/web` is still the old one).

## 1. Logo

Drawn by us, no font. The same file on the title and the loading screen.

![Title before and after](title.jpg)

## 2. The display during a match

![Before and after](hud.jpg)

## 3. Faces, hands, stances

Thirteen heroes. Ciuccio and Munaciello are the same files to the byte.

![Faces](faces.jpg)
![Stances](stances.jpg)

## 4. Fifteen heroes to come

Drawings, stories and abilities, no models: [docs/cast/README.md](../../docs/cast/README.md). To decide: which of them get built, and how.
Their abilities, four each, in the order Eusebio, Zoraida, Pelejo, Shapi, Bufeo, Aurelia, Lorita, Casimiro, Béa, Kapi, Signal, Dieudonné, Merveille, Tonton, Ngubu:

![Abilities](abilities_to_come.jpg)

## 5. Icons, toppings, items

At levels 4, 8 and 12 a hero chooses a topping for one ability. Items that were only numbers have a rule of their own now.

![Icons before and after](icons.jpg)
![Toppings](toppings.jpg)

## 6. Movement

Strikes before, strikes after, ultimates after. This has to be felt, not seen: press **Practice** beside PLAY, hit somebody, and go through the heroes with the arrows on the left (Carmela and Totonno first).

![Practice](practice.jpg)

![Strikes](strikes.jpg)

Warnings on the ground are drawn in chalk now (left before, right after):

![Chalk](chalk.jpg)

And impacts are a drawn bang instead of a soft ring:

![Impacts](bang.jpg)

Cuts are one swing of a brush instead of a smooth wedge (above before, below after):

![Cuts](swing.jpg)

Shields (cream arcs), a heavier next blow (orange thorns) and dashes (a brush stroke) can be seen, above before, below after:

![Shield, heavier blow, dash](state.jpg)

Names and health bars stay free in a crowd (left before, right after):

![Bars](plates.jpg)

Team timers on small cards, gold no longer on top of the damage (left before, right after):

![Timers](timers.jpg)

Whoever falls sees who and what it was (above before, below after):

![Fallen](fallen.jpg)

Pause menu, "You, friend, foe": colours that colour-blind players can tell apart (right), each picture with how such a player sees it:

![Friend and foe](apart.jpg)

Who felled whom, left before, right after:

![Who felled whom](feed.png)

Lamps and parasols thin out over heroes (left before, right after):

![In the way](in_the_way.jpg)

## 7. Iquitos

The river parts round an island in the middle. Bosses: Yacumama, a river snake, and Grandfather Island, a caiman with a house on his back.

![Iquitos](iquitos.jpg)
![Where Grandfather Island sleeps, before and after](island.jpg)

## 8. Kinshasa

The river runs along the lanes. Bosses: Mokele, who stops the river, and Old Number Seven, a steam engine.

![Kinshasa](kinshasa.jpg)
![The rapids, before and after](rapids.jpg)

## 9. Choosing the city, the view behind the menu, the loading screen

![Choosing](cities.jpg)
![Behind the menu](titles.jpg)
![Loading screen](walls.jpg)

## Please look or listen here first

- **Music and sounds of Iquitos and Kinshasa: nobody has heard them.** They were only measured. To go back: delete `audio/*_iquitos.ogg` and `audio/*_kinshasa.ogg`.
- **People and folklore of two real cities**, made without anybody from there: names, clothes, jokes, Yacumama and Mokele. Somebody who knows Iquitos or Kinshasa should look at them before this is published.
- **Ngubu** (`ngubu.jpg`), the hippo ferry, the first hero sculpted in Blender: his sheet (`review/reference/ngubu/sheet.jpg`), his look, his jokes, and whether being carried in his mouth is fun or annoying (S gets you out).
- **Monsieur Kapi** (`kapi.jpg`), who does not exist: his sheet (`review/reference/kapi/sheet.jpg`), his look, his jokes, the tongue, and whether it is fair that nobody sees him when he stands still in the alleys.
- **Señor Bufeo** (`bufeo.jpg`), who is certainly not a dolphin: his sheet (`review/reference/bufeo/sheet.jpg`), his look, his jokes, the puddle that makes the next ability free, and whether "CHARMED" is the right word over whoever he asks to dance.
- **Pelejo** (`pelejo.jpg`), the sloth who delivers, the first hero from Iquitos: his sheet (`review/reference/pelejo/sheet.jpg`), his look, his jokes, and whether the very long arm is funny or odd.
- **Signal** (`signal.jpg`), the first of the fifteen new heroes who can be played: look, abilities, jokes. His sounds were only measured, nobody has heard them. 57% won in 63 matches between computer players.
- The numbers of the other eleven are guesses. Nobody can play them yet.
- Speed on a real graphics card in the new cities. Here it could only be measured without one.

## Known to be weaker

- Rosaria's closed smile looks a little pursed.
- Mokele is hard to read from straight above.
- Kinshasa's river is slightly browner in the browser than on the desktop, and by night both new cities are a little brighter there (`browser_water.jpg`).
- Picking a new city for the first time in a browser: the loading screen may stand still for a few seconds.
- A real press of Ctrl + W during a match in the browser was never tested, only imitated.
- Flicker by night was measured at only three places in each new city and one in Naples, in small pictures: 0.16% and 0.24% of a picture (median), Naples 0.25%.
