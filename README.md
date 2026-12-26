# RiverRivals

A single-player, offline 5v5 lane battle for Linux, inspired by the genre League of Legends made famous. Two pizzerias share one Naples, and neither thinks there is room. Put out the other side's Great Oven before they put out yours. The heroes, map, art, sound and rules text are original. Fifteen heroes, three for each place in the team, from a pizzaiolo with his oven on his back to a removal man who has not yet found the right address. Nine bots play with and against you under your rules: same gold, same damage, same fog of war.

(The game was called RiverLantern and then Spaccaforno before.)

## Set up

The 3D models are not kept in git. Build them once after cloning, and again whenever a generator changes:

    tools/get_blender.sh          # once, for the heroes sculpted in Blender
    tools/build_models.sh

This needs [uv](https://docs.astral.sh/uv/) and Python 3. It fetches fixed versions of its packages, refuses any whose hash is not in `tools/build_models.txt`, builds 130 `.bin` files into `art/`, and checks them. Without the models the game does not work.

## Play

    ./play.sh

Needs Godot 4.7 or newer on the PATH and a Vulkan graphics card. The first start takes a little longer while textures are imported.

| Input | Action |
|---|---|
| Right click | Move, or attack what you click |
| A, then left click | Attack-move |
| X | Attack-move straight to the pointer |
| S | Stop |
| Q W E R | Abilities |
| Ctrl + Q W E R | Learn an ability (in a browser Shift does it too: Ctrl + W closes tabs) |
| D / F | Shortcut (a short jump) / Espresso, or the Slipper against animals if you play the alleys |
| B / P / Tab | Go home / shop / scoreboard |
| Z | Take back the last thing you bought or sold, until you leave home |
| T | Buy from the man with the coat, or throw his brick |
| G, or Alt + left click | Call your team to a place |
| Enter | Ask your team: group, take the big monster, push, defend, fall back |
| 1 2 3 4 | Speak with your hands: what do you want, perfect, against bad luck, come here. While topping cards lie on the table, 1 to 3 choose one |
| Space / Y | Centre on your hero / lock or free the camera |
| Mouse wheel | Zoom |
| Esc | Pause, settings, leave |
| F11, or Alt + Enter | Fullscreen |

From 8 December to 6 January the city is dressed for Christmas: comets and garlands, trees hung with small pizzas, and bagpipers on the corners. Add `-- natale=1` to see it on any other day, `-- natale=0` to do without.

On 31 December and 1 January it is dark early and people let off rockets from the roofs. Ten minutes into the match it strikes midnight. Add `-- capodanno=1` to see it on any other day, `-- capodanno=0` to do without, `-- capodanno=60` for midnight at second 60.

Graphics (Low, High, Ultra) is on the title screen and in the pause menu. High is the default.

## Play in a browser

    tools/build_web.sh --serve

Then open http://localhost:8060, or http://localhost:8060/?bench=1 to measure the frame rate in each graphics preset. This needs Godot's export templates for exactly your version (Editor > Manage Export Templates). It is the single-player game: nothing is sent anywhere, and the page is served to your own computer only.

A browser draws with WebGL 2, so there is no lit haze, no ambient occlusion and no edge smoothing on Low and High, and sounds do without echo and the muffled effect of being dead. Rules that keep it working: no shader may read more than 12 textures (the build checks this), and at most 256 objects on the map may have shader settings of their own, so whatever never moves is made with `Creatures.spawn(key, true)`. `tools/web_project.py` makes the lighter copy of the project that is exported.

Between Play and the match stands a wall of printed pictures (`view/loading_screen.gd`) until the graphics card is ready. http://localhost:8060/loading shows only that, over and over, with another hero in the middle each time (`/loading?pick=mimi` keeps one); on the computer it is `./play.sh -- loading=1`. Its pictures are our own heroes and streets, photographed in the game and printed by `tools/make_loading.sh`; run it again when a hero or the city looks different (`tools/make_loading.sh heroes rosaria` for one of them).

From Play until the menu is back, no key closes the tab by mistake (`view/tab_guard.gd`). A page may not refuse Ctrl + W, Ctrl + T or Ctrl + N in an ordinary window, so the game fills the screen, where Chrome and Edge hand it those keys (this needs https or localhost). Holding Esc or pressing F11 leads out, and then, as in Firefox and Safari, the browser asks before it closes; only a click on its own buttons closes at once. Shift + Q W E R learns abilities there as well as Ctrl.

If it hangs or stutters: http://localhost:8060/diag.html?cold=1 is the same game with a log in `build/web_diag.log` of every shader, freeze and message. `cold=1` makes the browser translate all shaders anew, as for somebody who plays for the first time. `tools/web_head.js` goes into the page: it answers questions the engine would otherwise ask the graphics card in every frame, skips the shaders the engine never draws with, and has the others translated in the background while the title is on the screen. New shaders for the match belong in the lists in `view/warmup.gd`. The Play button counts up while shaders are still being prepared. `view/tour.gd` draws the whole city once in a hidden picture while the card with the teams is up, so that nothing is new to the graphics card when the camera gets there.

## What is different here

- **Three lanes, three streets.** The Hundred Steps in the north, Spaccanapoli through the old town, the Seafront in the south. Alleys and piazzas in between, and a harbour channel down the middle.
- **Coffee bars.** Stand at one for two seconds to open it for your side. It shows you the streets around it and brews up to three cups. Walk up hurt or tired and you drink one: some health and mana, and quick feet for three seconds. One each every 12 seconds. Whoever drinks leaves a paid one behind for 15 gold, as is the custom: the next other person to drink there, friend or rival, gets a better coffee, and the payer gets 35 gold in thanks. A golden ring marks it. Rosaria makes them brew twice as fast.
- **Scooters.** Every 50 seconds a horn sounds and arrows run along the white dashed lines. Three seconds later scooters cross all three lanes there and leave by the end of the quay. They knock aside anyone in the way, both sides alike, but never finish anyone off. Jump over them with a dash. They give Nunzia a tow.
- **'O panaro.** Every 70 seconds a grandmother on each half of the city lets a basket down from her balcony. Whoever stands under it first, from either side, gets some health, some mana and 30 gold. After 45 seconds she pulls it up again. A small basket on the map shows where.
- **The lottery.** Every two and a half minutes, from 3:30, a crier calls a number and one of the three bridges. Hold the ring by the table for 2.5
  seconds with no rival in it and your side wins what the number means in the dream book: 22 the madman (speed and quick hands), 46 the money
  (75 gold each), 52 the mother (health and mana for all), 90 the fear (the other side's kitchen hands do little harm for a minute).
- **Deliveries.** Every two and a half minutes, from 4:45, a man in a rowing boat on the channel orders a pizza. Pass your own Great Oven while he waits and
  you carry a hot one. The first side to bring it to him gets a tip (110 gold for whoever ran, 30 for the others). Fall on the way and whoever beat you eats it.
- **Water taxis.** Two yellow boats wait at the middle bridge, one for the northern half of the channel and one for the southern. Right-click one to get in. From then on your usual move clicks steer it: on the water it goes where you click, and a click on land takes you to the best bank, lets you out and walks you on. It is more than twice as fast as walking, slower for a second after you are hit, and a knock throws you into the water. Abilities and blows work on board.
- **Washing lines.** Stand among the sheets and nobody outside them sees you, unless they come very close.
- **Parthenope** sings in the harbour from minute 5; winning her over makes your side stronger for good. **The Mountain** wakes at minute 13; beat it and your side hits harder for two and a half minutes.
- **Tomorrow's paper.** When an oven has gone cold, *The Evening Crust* prints a front page about your match: a headline, a photograph, three short stories and how the evening went.
- **The evening passes.** A match starts in late sun and ends by lamplight. In about half of all matches a summer shower comes through and leaves the streets shining for a while. It is only for the eye.

## Getting better at it

- **Attack, then step.** Hold still until your weapon bar turns white and full, then move. Moving before that loses the attack. Moving within 0.2 s after it gives a short burst of speed.
- **Press early.** A key pressed up to 0.3 s before it can work is remembered. Orders given during a cast or a dash start when it ends.
- **Cast on the move.** An ability started during a dash winds up while you travel. Blink works in the middle of a cast and carries it along.
- **Watch the ground and the lamps.** Stuns, roots and ultimates mark the ground before they come out. The four lamps under an enemy's health bar go dark when you have seen that ability used.
- **Learn your hero's combination.** Point at your portrait to read it.

## How it is put together

| Folder | What it holds |
|---|---|
| `sim/` | The rules. Fixed 30 steps a second, no graphics, repeatable from a seed |
| `ai/` | The bots: fight prediction, team strategy, individual play. They give the same commands a player can |
| `data/` | Heroes, items, title and team names (`data/game.gd` is the one place to rename the game, plus `project.godot`) |
| `view/` | Everything seen and heard. `view/city.gd` builds the houses |
| `art/`, `audio/` | Generated files. Rebuild them with the scripts below |
| `tools/` | Generators, tests and measurements |
| `docs/PLAN.md` | What is being worked on, and what was decided |
| `review/` | The improvement log: scores, pictures and what changed each round |

`ART.md` says what the game should look like and why.

## Generators (Python, no engine needed)

    tools/build_models.sh                          # every model, then the check
    tools/build_models.sh heroes [key ...]         # fifteen heroes: match model and close-up model
    tools/build_models.sh robot                    # the sixteenth: Signal
    tools/get_blender.sh                           # Blender into build/blender, once: 400 MB, nothing is installed on the system
    tools/build_models.sh sculpted                 # those made in Blender: Ngubu, Pelejo, Señor Bufeo, Monsieur Kapi (tools/blender/)
    tools/build_models.sh creatures [key ...]      # kitchen hands, animals, bosses, ovens, coffee bar, lottery table, scooter, things thrown
    tools/build_models.sh landmarks [key ...]      # eleven corners of the city, gates, walls, bridges, boss scenery
    python3 tools/check_models.py                  # only the check: nothing missing, sizes and numbers make sense

The `.bin` files are plain data: a short JSON header, then lists of points, normals, colours and triangles. A new model must also be added to the list in `tools/check_models.py`.

To look at any model without the engine:

    uv run --no-project --with numpy --with pillow python tools/preview.py out.png full|face key [key ...]

Textures and sound: `tools/make_textures.py`, `tools/make_icons.sh` (abilities, items and toppings), `tools/make_skins.sh` (panels, buttons and frames of the interface), `tools/make_font.sh` (our own letters), `tools/make_logo.sh` (logo and window icon), `tools/make_signs.py` (hand signs and stat signs), `tools/make_chalk.py` (drawings and covers on the streets), `tools/make_audio.py`.

Music, hero sounds and city ambience were generated with OpenAI's Sound tool from our own written descriptions, then cleaned, balanced and cut into takes by `tools/pack_clips.py`. A few small sounds (steps, cloth, cups, the corner musicians) are synthesised. Iquitos and Kinshasa have music, background and street musicians of their own, composed for the game and synthesised by `tools/make_city_audio.py` (a file called `<name>_<town>` takes the place of `<name>` there). `tools/sound_test.gd` reports what is heard in a stretch of a match. Signal's sounds are synthesised by `tools/make_hero_audio.py`, without samples.

## Checking a change

This also needs `xvfb` and `xauth` (on Ubuntu: `sudo apt install xvfb xauth`). Build the models first.

    tools/test.sh [output-dir]
    tools/test_quick.sh [output-dir]     # the part that needs no models and no screen; GitHub runs it for every pull request

Runs the error check, 39 control tests, five bot matches, a drawing test and a check that the same seed always gives the same match, all at once, in about a minute. It works without a graphics card.

For pictures:

    tools/shot.sh out.png hero=carmela auto=1 skip=240 wait=1 seed=3 quality=1

Without a graphics card (WSL, for example) the game is drawn on the processor, at several seconds per frame, so pictures are 960x540 unless `RES` says otherwise. `tools/look_map.gd` takes many pictures of the map in one run.

    tools/review.sh <round-name> <output-dir>

Runs the error check, the control tests, staged rule checks, a repeatability check, 8 bot matches and 8 screenshots, and adds a row to `review/history.csv`. It needs a graphics card.

| Measurement or test | What it tells you |
|---|---|
| `tools/frame_profile.gd` | Graphics time per frame. Run it on its own: anything else using the graphics card skews it |
| `tools/cpu_profile.gd` | Processor time per frame, by part, and the slowest frames with their cause |
| `tools/load_time.gd` | Launch to title screen, and Play to match |
| `tools/soak.gd` | Match after match: impossible states, script errors, memory growth |
| `tools/motion_test.gd` | Evenness of motion at any frame rate |
| `tools/reaction_table.gd` | How long every ability leaves to dodge it, and which break the fairness rules |
| `tools/skill_test.gd` | What each kind of skill is worth, in mirrored duels between scripted players |
| `tools/hands_report.gd` | How well bots aim, step and combine at each difficulty |
| `tools/settings_test.gd` | Display settings: applied, saved and read back |

The usage is at the top of each file.

## Making a build

    tools/export.sh

Makes `build/RiverRivals-linux.tar.gz`, which runs without Godot. It needs Godot's export templates for the same version.

## Licence

MIT, see [LICENSE](LICENSE). Music, sounds and some of the pictures were generated from our own descriptions. The headline font is Noto Serif, under the SIL Open Font License (`art/fonts/OFL.txt`). Builds also carry the notices of Godot Engine and its libraries.
