# Working on this game

Read `docs/PLAN.md` (progress, decisions) and `ART.md` (look, colours, what to avoid) before changing anything. This file holds the
rules that do not change from task to task. **When the user corrects something, add the correction here, in one line, with a number if it has one.**

## Always

- Before a commit: `tools/test.sh` says ALL GOOD. Never push unless the user asks.
- Judge the look from the normal match camera first, close-ups second. Show before and after pictures.
- Report what is still wrong. No praise, no score from whoever built it.
- Several sessions may be open. If someone else is working in this folder, use your own branch and worktree.

## Which way to make a model

- Could you measure it with a ruler (ovens, houses, stalls, props)? Build it in code.
- Would you have to sculpt it (people, animals)? Reference sheet, then a generator, then Blender. No new people in `tools/make_heroes.py`.
- One hero at a time, seen by the user before the next one starts.
- Generators can cost money: ask first, with the price.

## Reference pictures

- One file per view: `front.png`, `side.png`, `back.png`, in `review/reference/<hero>/`.
- Flat views without perspective, same scale, nothing cropped, no shadows, A-pose, empty hands. In `side.png` the hero faces right.
- Background: one flat colour the hero does not wear. Not white: aprons and toques disappear into it.
- What the hero holds gets its own pictures and its own model.
- The user approves the pictures before a model is made from them.

## Models

- Game axes: +X forward, +Y up, +Z the character's right. One unit is a metre, soles at height 0.
- Bones: the names in `tools/sculpt_lib.py` (`BONES`). The game's animations depend on them.
- Separate parts for head, body, arms and loose clothes. Clothes on the body get no weight from arm bones; hands follow only hand bones.
- Blender runs without a window, one script per step, so every step can be repeated:
  `blender -b --factory-startup --python-exit-code 1 --python script.py -- arguments`

## Checking a model

    tools/check_shape.sh <model .bin|.glb|.blend> <output folder> [ref=review/reference/<hero>] [budget=<triangles>] [forward=-y]

- It prints numbers and writes `sheet.png`: reference, model, and where they differ.
- Fix the worst number, run it again. At most 3 rounds, then show the user.
- Someone who did not build the model compares the sheet with the reference and names at most 5 problems, each with a number.
- Made for characters. Buildings with foundations below the street or large flat triangles give false BAD lines about height and gaps.
- Take away balls, trays and other loose things first: they shift the figure sideways and spoil the comparison.
- Good numbers mean the outline is right. They say nothing about charm: the user decides that.
