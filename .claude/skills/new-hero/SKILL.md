---
name: new-hero
description: Add a playable hero to RiverRivals from approved design to finished hero, with every file that has to be touched. Use when asked to build, finish or continue a hero, or to replace the model of an existing one.
argument-hint: "[hero key]"
---
# A new hero: $ARGUMENTS

One hero at a time. Stop where it says **user** and wait for a yes. Pelejo is the example: `git show 582f51d --stat`.

1. **Design.** `data/cast.json` holds the heroes to come. A name, joke or line the user has not given is written [TEXT] and asked for. No real people or brands, no organised crime.
2. **Reference pictures** in `review/reference/<key>/` (rules in `CLAUDE.md`, "Reference pictures"; drawn by `tools/make_reference.py`). **user**
3. **Model.** Sculpted by a script of its own, `tools/blender/<key>.py`, with the helpers in `tools/blender/clay.py`; add the key to `sculpted` in `tools/build_models.sh`. Only what a ruler can measure is built in code. Bone names from `BONES` in `tools/sculpt_lib.py`.
   Check with `tools/check_shape.sh art/heroes/<key>.bin <folder> ref=review/reference/<key>`, at most 3 rounds.
4. **Still picture** from the match camera beside two finished heroes, then movement. **user**
5. **Rules.** Numbers and words in `data/heroes.gd`, suggested items in `data/items.gd`, lines in `data/lines.gd`; new behaviour in `sim/world.gd` and `sim/unit.gd`, each with a check in `tools/rules_test.gd`.
6. **Bots** know when to use each ability: `ai/bot.gd`.
7. **What one sees and hears.** Movement in `view/rig_style.gd` and `view/rig.gd`, effects in `view/match_view.gd` and `view/fx.gd`, sounds in `tools/make_hero_audio.py`, icons with `tools/make_icons.sh`.
8. **Loading screen.** `tools/make_loading.sh heroes <key>`. Take the hero out of `data/cast.json`, then `tools/make_cast.sh`.
9. **Browser.** The `browser-build` skill: is the hero there, in all three cities, with the right colours?
10. **Measure** with the `balance` skill: 20 matches `with=<key>`, power table, reaction table.
11. `check-game`, then a note in `docs/PLAN.md` and the number of heroes in `README.md`.

Report at every stop what is still wrong. Say plainly if nobody has listened to the sounds.
