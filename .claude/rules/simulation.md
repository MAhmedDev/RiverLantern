---
paths:
  - "sim/**/*.gd"
  - "ai/**/*.gd"
---
# Rules of the match (`sim/`, `ai/`)

- One seed always plays out the same. Chance comes from `world.rng`, another generator seeded from it, or a bot's own `rng`; never from `randf()`, the clock or what is drawn. `tools/same_match.gd` checks it.
- `sim/` knows nothing of `view/`. It tells what happened with `emit({...})`; the picture and the sound react to that.
- Player and bots act only through the same functions (`cmd_...`, `cast`, `buy`).
- Places come from the city (`world.map.fountain`, `.core`, `.cafes`, `.lane_names`, data in `data/towns.gd`), its words from `TownWords.say(town, key)`. No fixed coordinates or Naples names: there are three cities.
- Both halves of a city are alike. Only the western one is written down.
- `map.walk` is where one can stand, `map.street` is the same without the pavement; the city is laid out along `street`.
- A new rule gets a staged check in `tools/rules_test.gd`.
