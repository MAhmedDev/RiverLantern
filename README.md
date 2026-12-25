# RiverLantern

A single-player, offline 5v5 lane battle for Linux, inspired by the genre League of Legends made famous. The heroes, map, art, sound and rules text are original. Nine bots play with and against you under your rules: same gold, same damage, same fog of war.

## Play

    ./play.sh

Needs Godot 4.7 or newer on the PATH and a Vulkan graphics card. The first start takes a little longer while textures are imported.

| Input | Action |
|---|---|
| Right click | Move, or attack what you click |
| A, then left click | Attack-move |
| S | Stop |
| Q W E R | Abilities |
| Ctrl + Q W E R | Learn an ability |
| D / F | Blink / Mend |
| B / P / Tab | Recall / shop / scoreboard |
| G, or Alt + left click | Call your team to a place |
| Space / Y | Centre on your hero / lock or free the camera |
| Mouse wheel | Zoom |
| Esc | Pause, settings, leave |
| F11, or Alt + Enter | Fullscreen |

Graphics (Low, High, Ultra) is on the title screen and in the pause menu. High is the default.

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

Runs the error check, 21 control tests, staged rule checks, a repeatability check, 8 bot matches and 8 screenshots in about a minute, and adds a row to `review/history.csv`.

| Measurement or test | What it tells you |
|---|---|
| `tools/frame_profile.gd` | Graphics time per frame. Run it on its own: anything else using the graphics card skews it |
| `tools/cpu_profile.gd` | Processor time per frame, by part, and the slowest frames with their cause |
| `tools/load_time.gd` | Launch to title screen, and Play to match |
| `tools/soak.gd` | Match after match: impossible states, script errors, memory growth |
| `tools/motion_test.gd` | Evenness of motion at any frame rate |
| `tools/settings_test.gd` | Display settings: applied, saved and read back |

The usage is at the top of each file.

## Making a build

    tools/export.sh

Makes `build/RiverLantern-linux.tar.gz`, which runs without Godot. It needs Godot's export templates for the same version.
