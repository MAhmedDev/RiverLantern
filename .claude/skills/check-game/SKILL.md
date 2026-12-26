---
name: check-game
description: Choose and run the right test or measurement for RiverRivals. Use before every commit, after any change to code in sim, ai, data, view or tools, and when somebody reports a bug, a stutter, a stuck hero, overlapping text or a control that does not answer.
---
# Checking the game

`tools/test.sh <log folder>` is the gate: about a minute, ends in ALL GOOD or says what is wrong. Give it a log folder, so that the reason is still there afterwards.
A fresh worktree has no models: copy `art/{heroes,creatures,landmarks}/*.bin` and `.godot` from the main checkout, or run `tools/build_models.sh`.

Set `XDG_DATA_HOME=<temporary folder>` for every run that opens the game, so that the player's own settings and records stay as they are.

## First reproduce, then fix

1. Find the seed, hero, city and second at which it goes wrong. A seed always plays out the same, as long as the rules have not changed.
2. Add a small staged situation to `tools/rules_test.gd` that fails now.
3. Fix it, see it pass, then run the whole suite.

## Which tool answers which question

G = `godot --headless --path . -s`, V = `tools/screen.sh godot --path . --resolution 1600x900 --audio-driver Dummy -s`. Options come after `--`; they stand at the top of each file.

| Question | Run |
|---|---|
| Does every script still compile? (2 s) | `G tools/compile_test.gd` |
| Does one rule do what it says? | `G tools/rules_test.gd` |
| Does every key and click work? | `V tools/play_test.gd -- hero=carmela seed=3 enemy=normal quality=0` |
| Do whole matches end, without impossible states? | `G tools/soak.gd -- n=1 seed=5 town=iquitos` |
| Does a seed repeat exactly? | `G tools/same_match.gd -- seed=1 n=1 minutes=5` |
| Can every place be reached? | `G tools/stroll.gd -- part=walk town=kinshasa` |
| Is a city's layout sound, both halves alike? | `G tools/town_test.gd` |
| Do surfaces flicker? | `G tools/overlap_test.gd -- town=naples`, then `tools/stroll.sh <folder> <town>` |
| Does text overlap or leave its panel? | `G tools/look_text.gd -- shape=1600x1200` |
| Do units overlap, jitter or stick? | `G tools/physics_match.gd` |
| What does a frame cost, where does it hitch? | `tools/frame_profile.gd`, `tools/cpu_profile.gd`, `tools/draw_count.gd` |
| Where does loading time go? | `V tools/load_time.gd -- parts=1` |

Matches are independent: run several seeds side by side, at most as many as there are processor cores less four.

## Reporting

Say which commands ran and what they printed. A test that failed once and passed on the second try is reported as that, with the cause, not as passed.
Passing tests say nothing about looks: for anything visible go on with the `take-pictures` skill.
