---
name: balance
description: Change and measure the strength of heroes, abilities, items, monsters, boats or bots in RiverRivals. Use whenever a number in data/ or sim/ changes, a hero feels too strong or too weak, matches get too long or short, or bots play badly.
---
# Balance

Numbers are decided by many matches, never by one.

1. **Measure first.** Write down the old result with the same seeds you will use afterwards.
2. **Change one thing.**
3. **Measure again, same seeds.** Report both, with the number of matches.

G = `godot --headless --path . -s`

| Question | Run |
|---|---|
| Does this hero win too often? | `G tools/sim_match.gd -- n=20 seed=1 with=pelejo` |
| How long is a match, does one side win more? | `G tools/soak.gd -- n=1 seed=21 town=naples`, seeds 21 to 28 in each city, side by side |
| Can somebody be killed in one round? Do shop prices make sense? | `G tools/power_table.gd` |
| Is there time to step aside? | `G tools/reaction_table.gd` |
| What is a skill worth between equal players? | `G tools/skill_test.gd` |
| Where do bots lose gold? | `G tools/farm_report.gd` |

## What to aim for

- About 20 minutes a match (26 December 2026, 8 matches each: Naples 18.8, Iquitos 19.9, Kinshasa 19.0; the longest was 30.2).
- Neither side wins clearly more often in any city.
- A new hero wins roughly half. With 20 matches anything from 7 to 13 wins can be luck: do not tune to it, play more.

Every new rule gets a staged check in `tools/rules_test.gd`. Write what was measured and decided into `docs/PLAN.md`.
Bots play differently from people: say so, and name what only a person can judge.
