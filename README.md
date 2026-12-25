# RiverLantern

A single-player, offline 5v5 lane battle for Linux, inspired by the genre League of Legends made famous. The heroes, map, art, sound and rules text are original. Nine bots play with and against you under your rules: same gold, same damage, same fog of war.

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
| Ctrl + Q W E R | Learn an ability |
| D / F | Blink / Mend |
| B / P / Tab | Recall / shop / scoreboard |
| G, or Alt + left click | Call your team to a place |
| Space / Y | Centre on your hero / lock or free the camera |
| Mouse wheel | Zoom |
| Esc | Pause, settings, leave |

Graphics (Low, High, Ultra) is on the title screen and in the pause menu. High is the default.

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
| `view/` | Everything seen and heard |
| `art/`, `audio/` | Generated files. Rebuild them with the scripts below |
| `tools/` | Generators, tests and measurements |
| `review/` | The improvement log: scores, pictures and what changed each round |

## Generators (Python, no engine needed)

    UV="uv run --with numpy --with scipy --with scikit-image --with fast-simplification --with pillow python"
    $UV tools/make_heroes.py [key ...]       # ten heroes: match model and close-up model
    $UV tools/make_creatures.py [key ...]    # minions, monsters, bosses, towers, lanterns, projectiles
    $UV tools/preview.py out.png full|face key [key ...]    # look at a sculpt without the engine

Textures and sound: `tools/make_textures.py`, `tools/make_audio.py`.

## Checking a change

    tools/review.sh <round-name> <output-dir>

Runs the error check, 33 control tests, 8 bot matches and 8 screenshots in about 45 seconds, and adds a row to `review/history.csv`. `tools/frame_profile.gd` measures graphics cost; run it on its own, since anything else using the graphics card skews it.

Skill and fairness: `tools/reaction_table.gd` lists how long every ability leaves to dodge it, `tools/skill_test.gd` measures what each kind of skill is worth in mirrored duels, and `tools/hands_report.gd` shows how well bots aim, step and combine at each difficulty.
