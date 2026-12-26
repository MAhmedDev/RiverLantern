---
name: take-pictures
description: Take and judge pictures of RiverRivals from the match camera, old and new side by side. Use for every change one can see (city, models, shaders, effects, interface) before showing it to the user or committing, and when asked how something looks.
---
# Pictures from the match camera

The camera of a match comes first, close-ups second. Look at every picture yourself (Read) before you show it.

## The three cities at once

    tools/look_cities.sh <new folder>                       two places in each city, and sheet.png with all six
    tools/look_cities.sh <new folder> before=<old folder>   the same, plus compare.png: old on the left, new on the right

Take the old pictures before you change anything, or from a second worktree. Seed, second and places are the same every time.
Other places: `spots_naples=lane:40,14,24+alley:50,38,24` (name:x,y,zoom[:dusk 0 to 1]; the map is 160 by 100, 25 is the zoom of a match).

## Other subjects

| Subject | Tool |
|---|---|
| Any single moment | `tools/shot.sh out.png hero=carmela auto=1 skip=240 seed=3` |
| Heroes in game light | `tools/look_heroes.gd -- shot=/path.png keys=a,b [act=run]` |
| Animals and monsters | `tools/look_creatures.gd -- shot=/path.png keys=gatto` |
| Effects and projectiles | `tools/look_fx.gd`, with `--fixed-fps 60` |
| A fight, filmed | `tools/look_scene.gd -- out=/dir act=melee hero=pasquale` |
| Scoreboard, settings, small panels | `tools/look_board.gd` |
| Title and choice of hero | `tools/look_menu.gd` |
| The browser | the `browser-build` skill |

Run them through `tools/screen.sh`. In zsh a variable with several options in it is passed as one word: write the options out.

## Judging

1. Name what gives the picture away as cheap: plastic, template, everything the same size, one stark colour, something that floats, a stop nobody can see.
2. Fix the worst, take the same picture again. At most 3 rounds, then the user decides.
3. For something large, give the sheet to the `picky-player` agent without telling it what you changed.
4. Show old and new side by side and say what is still wrong. No praise.
