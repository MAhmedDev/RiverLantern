# Working on this game

Read `docs/PLAN.md` (progress, decisions) and `ART.md` (look, colours, what to avoid) before changing anything. This file holds the
rules that do not change from task to task. **When the user corrects something, add the correction here, in one line, with a number if it has one.**

## Always

- Before a commit: `tools/test.sh` says ALL GOOD. Never push unless the user asks.
- Nothing goes straight to `main`: always a branch and a pull request (user).
- Judge the look from the normal match camera first, close-ups second. Show before and after pictures.
- Browser version: look at the title and a match at 1100 x 700 or larger. At 800 x 450 the dark bands on the title hero went unnoticed.
- Browser version: compare title and match with the desktop picture, same moment, by day, dusk and night. One sunny spot hid a brown haze and colours darkened twice.
- Browser version: from Play until the menu is back no key may close the tab, only the mouse. A new shortcut never needs Ctrl, Cmd or Alt there.
- A new shader includes `view/screen.gdshaderinc`: `IN()` around every colour it reads, `OUT_...` at its end. Without it the browser shows it dark and garish.
- Loading screen: the parallax is a slow, steady glide (one way across in 20 s). Nothing in it follows the mouse.
- Report what is still wrong. No praise, no score from whoever built it.
- Several sessions may be open. If someone else is working in this folder, use your own branch and worktree.
- Whatever one rides is entered with one right-click and steered with the usual move click, no rules to read first (user, about the boats). Test clicks with a button held for 0.25 s, as a hand does: the old boat dropped every real click.
- Players know League of Legends: keep its keys and habits, and do not label on the screen what they already know ("Home B", user). Every key is listed under Settings, Controls.
- Keep Nunzia's original red pizza box, cream lid and slice badges visible at match distance.
- Make male and female heroes attractive through expressive faces, flattering clothes and confident movement that suit each hero's age, build, role and city.
- Never stop a player at something they cannot see. Pavement is walked on; only houses, gardens, stalls and water block the way.

## What is ready for you

- Skills in `.claude/skills/`: `check-game` (which test answers what), `take-pictures`, `browser-build`, `balance`, `new-hero`. The user types `/pull-request` when work is to go out.
- Agents in `.claude/agents/`: `tester` lists what is wrong, `picky-player` judges pictures. Neither changes anything.
- Rules for `sim/`, `ai/` and shaders come up by themselves (`.claude/rules/`; without Claude Code, read them there).
- After an edit to a `.gd` file Godot compiles it and says what is wrong (plugin in `.claude/skills/godot/`, usable in any Godot project).
- `AGENTS.md` only sends other agents, such as Codex, to this file. Rules are written here.
- When a tool is added or changes its options, change the skill that names it.

## How a piece of work goes

- One small piece to a high standard first (one hero, one oven, one stretch of street). It spreads to the rest when the user says it is good.
- Stills first: one finished picture from the match camera before anything is animated.
- Look at your own pictures before showing them. Anything that looks like plastic or like a template is redone, not shown.
- Judge as a picky player who has seen the best games of this kind and is looking for a reason to close this one: name what gives it
  away as cheap, then fix that. At most 3 rounds, then the user decides.
- A second version starts from three lists: **push** (what should be stronger), **kill** (what goes), **leave alone** (what must not
  change). If the user gives loose notes, sort them into these lists and show the lists first.
- Old and new side by side, same camera, same moment. Where the old one wins, that part comes back.
- Small, quick previews while working (moving pictures at 480p, only the shots that changed). Full quality only at the end.
- The trailer shows the city, the map and real play, nothing else, under 30 s at 60 pictures a second. No animals or side stories (user: the gull was a distraction).
- Names, jokes and headlines the user has not given: write [TEXT] and ask. Everything visible is our own work or something the user supplied or approved.

## Working with several agents

- One agent, one narrow job (trees only, water only, sound only), each in its own worktree.
- The tester comes first. `tools/stroll.sh <folder> [town]` (about a minute) walks to every corner, looks at every street for flicker by day and
  night, and rides through a match looking for stutter. Its list is the work: builders fix what is on it, nothing else.
- Run it again afterwards. A finding is closed when the list no longer has it, not when somebody says so.
- Speed is its own job, for one or two agents, after the rest is done.

## Which way to make a model

- Could you measure it with a ruler (ovens, houses, stalls, props)? Build it in code.
- Would you have to sculpt it (people, animals)? Reference sheet, then sculpted by script in Blender. No AI model generator (the user, 26 December). No new people in `tools/make_heroes.py`.
- One hero at a time, seen by the user before the next one starts.
- Anything that costs money: ask first, with the price.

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
