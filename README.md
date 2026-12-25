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
| F11, or Alt + Enter | Fullscreen |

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

Runs the error check, 33 control tests, staged rule checks, a repeatability check, 8 bot matches and 8 screenshots in about a minute, and adds a row to `review/history.csv`.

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

Makes `build/RiverLantern-linux.tar.gz`, which runs without Godot. It needs Godot's export templates for the same version.
