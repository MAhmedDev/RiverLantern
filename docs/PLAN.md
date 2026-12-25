# Plan and progress

Autonomous work on branch `squeeze-limit`. This file is the source of truth between sessions.

## Rules

- Push only to `squeeze-limit`. Commit after each tested piece of work.
- Before a commit: `tools/test.sh` says ALL GOOD (about a minute).
- Unclear choice: pick the sensible option, write it under Decisions, move on.
- Stuck after about three attempts: write it under Parked, take the next task.
- Never delete work that is not mine, install system software, or touch `main`.
- Stop when the 5-hour session limit reaches 95%.
- Theme: affectionate comedy about Naples. No organised crime, no real people, no real brands or clubs.

## Steps

- [x] 1. Major bugs and performance
- [ ] 2. Naples: map, characters, items, monsters, gameplay, sound, interface
- [ ] 3. Major bugs and performance again
- [ ] 4. Own ideas; better and better models

## Decisions

- Two rival pizzerias. Each Great Lantern becomes a wood-fired oven: put out theirs before they put out yours.
- Heroes keep their place in the roster (role and style), so bots and balance carry over; names, looks, words and some abilities change.
- The repository keeps its name; the title in the game changes.

## Parked

## Log

- Step 1. Fixed: the King's +15% power lasted until the next level or purchase instead of two minutes; heroes nudged off their
  path could cut through wall corners. Faster: panels drawn 30 times a second with health bars split into `view/overlay.gd`,
  minimap fog as one texture (frame cost of the game's own code 7.4 to 6.0 ms in a team fight). Added `tools/test.sh`.
