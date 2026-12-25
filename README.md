# RiverLantern

A single-player, offline 5v5 lane battle for Linux, inspired by the genre League of Legends made famous. The heroes, map, art, sound and rules text are original. Nine bots play with and against you under your rules: same gold, same damage, same fog of war.

## Set up

The 3D models are not kept in git. Build them once after cloning, and again whenever a generator changes:

    tools/build_models.sh

This needs [uv](https://docs.astral.sh/uv/) and Python 3. It fetches fixed versions of its packages, builds 64 `.bin` files into `art/`, and checks them. Without the models the game does not work.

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

    tools/build_models.sh                          # every model, then the check
    tools/build_models.sh heroes [key ...]         # ten heroes: match model and close-up model
    tools/build_models.sh creatures [key ...]      # minions, monsters, bosses, towers, lanterns, projectiles
    tools/build_models.sh landmarks [key ...]      # heroes' homes, gates, walls, river and boss scenery
    python3 tools/check_models.py                  # only the check: nothing missing, sizes and numbers make sense

The `.bin` files are plain data: a short JSON header, then lists of points, normals, colours and triangles. A new model must also be added to the list in `tools/check_models.py`.

To look at heroes and creatures without the engine:

    uv run --no-project --with numpy --with pillow python tools/preview.py out.png full|face key [key ...]

Textures and sound: `tools/make_textures.py`, `tools/make_audio.py`.

## Checking a change

This also needs `xvfb` and `xauth` (on Ubuntu: `sudo apt install xvfb xauth`). Build the models first.

Without a graphics card (WSL, for example) the game is drawn on the processor, at several seconds per frame. Import and bot matches still work normally, but the control test and screenshots in `tools/review.sh` can run out of time. For a single picture, use the smallest settings:

    xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --resolution 640x360 --audio-driver Dummy -- shot=/tmp/out.png quality=0 quit=1 hero=tamsin auto=1 skip=240 wait=1 seed=3

    tools/review.sh <round-name> <output-dir>

Runs the error check, 21 control tests, 8 bot matches and 8 screenshots in about 45 seconds, and adds a row to `review/history.csv`. `tools/frame_profile.gd` measures graphics cost; run it on its own, since anything else using the graphics card skews it.
