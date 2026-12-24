# Improvement log

Each round runs `tools/review.sh`, looks at the pictures, fixes the worst problems, and runs again. Scores are in `history.csv`. Match results are the same in every round because only the presentation changed, not the rules or the bots.

Graphics times are per frame on a GTX 980 Ti, "High" preset unless noted. They are the card's own working time; the frame rate on a real screen has not been measured.

| Round | Worst problems seen | What changed |
|---|---|---|
| 0 | Characters, minions and towers were plain shapes | Starting point (`round0.jpg`) |
| 1 | As above | Sculpted heroes, minions, monsters, towers and projectiles; new hero animation; new ability effects (`round1.jpg`) |
| 2 | Crowded fights cost 16 ms, over half of it leaf shadows; team state hard to read | Lighter tree crowns for shadows only; graphics presets; title scene; ally panel, tower aim line and range ring, regeneration numbers, boss clocks |
| 3 | Autumn trees burned out to cream; water looked like static; damage numbers piled up; a friendly area looked hostile when watching bots | Leaf colour, water, merged damage numbers, team-coloured areas; placeholder models removed; `play.sh` |
| 4 | Trees hid heroes; the shop covered the opening camera move | Leaves thin out in front of heroes; camera fly-in, with the shop opening after it; README |
| 5 | Graphics could only be changed on the title screen | Graphics button in the pause menu, with a control test (`round5.jpg`) |
| 6 | At full size: ground as loud as the heroes, river ending in a straight line, oversized cobbles with black gaps, streaky tree crowns, overlapping health bars, smeared tower bricks | Quieter walked ground, wandering river banks, finer cobbles, denser crowns, stacked health bars, area effects that follow the ground, narrow ally strip, larger heroes, towers and Great Lanterns re-carved. Renamed RiverLantern |

Tried and removed in round 6: bots finishing minions with area abilities. It looked right, but lost to the old bots 5 to 7 and collected no more minions. The real limit is pacing: most minions are missed because the bot has just finished another one.

## Speed

| Scene | Before round 2 | After round 4 |
|---|---|---|
| Lane, 1600x900 | 11.9 ms | 8.4 to 9.3 ms |
| Crowded fight, 1600x900 | 16.0 ms | 9.8 ms |
| Crowded fight, 1920x1080 | 17.6 ms | 11.7 to 12.4 ms |
| Crowded fight, 1920x1080, Ultra | not measured | 20.6 ms |

## Still weak

- Heroes standing close together are still hard to tell apart.
- Laners collect only a quarter to 40% of the minions, because minions kill each other faster than a hero can attack.
- Nobody has played a full match by hand yet. Balance and feel are only checked by bots and scripted input.
