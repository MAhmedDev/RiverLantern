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

Textures: `tools/make_textures.py`.

## Sound

Every built-in sound is calculated, not recorded:

    UV="uv run --with numpy --with scipy python"
    $UV tools/make_audio.py [name ...]       # effects and ambience (the physics is in tools/sound_lib.py)
    $UV tools/make_music.py [name ...]       # music, in layers the game fades in and out

To replace a sound, put a file with the same name in `audio/clips/`, for example `osk_r_hit.wav`, or `hit_osk_1.wav`, `hit_osk_2.wav` for several takes. Speech goes in `audio/voice/`, for example `osk_ult_1.wav`. The game works without either folder, and `audio/voice/` is not part of the repository. Then run `$UV tools/pack_clips.py`, which cuts silence and evens out the loudness. The names and rules are at the top of `view/sfx.gd`.

Measuring: `tools/audio_report.py` (loudness, late starts, likeness between heroes, spectrograms), `tools/sound_test.gd` (the rules), `tools/record_sound.gd` (records a match).

## Checking a change

    tools/review.sh <round-name> <output-dir>

Runs the error check, 21 control tests, 8 bot matches and 8 screenshots in about 45 seconds, and adds a row to `review/history.csv`. `tools/frame_profile.gd` measures graphics cost; run it on its own, since anything else using the graphics card skews it.
