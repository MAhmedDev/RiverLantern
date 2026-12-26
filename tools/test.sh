#!/usr/bin/env bash
# Everything worth checking before a commit, run side by side: about a minute.
#   tools/test.sh [folder for the logs]
# Checks that the project imports, that every control works, that whole matches finish without script errors or impossible
# states, that five players pressing everything at random break nothing, that the drawing code survives
# matches, that no two surfaces of the city lie in one plane and flicker, that every place in every city can be reached and a hero really walks there without getting stuck, that no text on any page covers another or leaves its panel on three shapes of screen, and that one seed always plays out the same way.
set -u
cd "$(dirname "$0")/.."
out=${1:-$(mktemp -d)}; mkdir -p "$out"
G=${GODOT:-godot}
$G --headless --path . --import > "$out/import.log" 2>&1
if grep -qE 'SCRIPT ERROR|Parse Error|Failed to load' "$out/import.log"; then grep -E -A3 'SCRIPT ERROR|Parse Error|Failed to load' "$out/import.log" | head -40; echo "IMPORT FAILED"; exit 1; fi
tools/screen.sh timeout 200 $G --path . --resolution 1600x900 --audio-driver Dummy -s tools/play_test.gd -- hero="${HERO:-carmela}" seed=3 enemy=normal quality=0 > "$out/controls.log" 2>&1 &
for s in 1 5 9 13; do timeout 200 $G --headless --path . -s tools/soak.gd -- n=1 seed=$s quick=$((s == 13)) > "$out/match_$s.log" 2>&1 & done
timeout 200 $G --headless --path . -s tools/soak.gd -- n=1 seed=${WILD:-1} quick=1 wild=1 > "$out/wild.log" 2>&1 &
timeout 200 $G --headless --path . -s tools/soak.gd -- view=1 seed=2 speed=8 secs=20 > "$out/view.log" 2>&1 &
timeout 200 $G --headless --path . -s tools/look_text.gd > "$out/text.log" 2>&1 &
for shape in 2100x900 1600x1200; do timeout 200 $G --headless --path . -s tools/look_text.gd -- shape=$shape > "$out/text_$shape.log" 2>&1 & done          # ultrawide and 4:3
timeout 200 $G --headless --path . -s tools/compile_test.gd > "$out/compile.log" 2>&1 &
timeout 200 $G --headless --path . -s tools/rules_test.gd > "$out/rules.log" 2>&1 &
timeout 200 $G --headless --path . -s tools/yard_test.gd > "$out/yard.log" 2>&1 &
for t in naples iquitos kinshasa; do timeout 200 $G --headless --path . -s tools/overlap_test.gd -- town=$t > "$out/overlap_$t.log" 2>&1 & done
timeout 200 $G --headless --path . -s tools/town_test.gd > "$out/towns.log" 2>&1 &
for t in naples iquitos kinshasa; do timeout 200 $G --headless --path . -s tools/stroll.gd -- part=walk town=$t > "$out/walk_$t.log" 2>&1 & done
for t in iquitos kinshasa; do timeout 200 $G --headless --path . -s tools/soak.gd -- n=1 seed=3 town=$t > "$out/match_$t.log" 2>&1 & done
timeout 200 $G --headless --path . -s tools/power_table.gd > "$out/power.log" 2>&1 &
timeout 200 $G --headless --path . -s tools/same_match.gd -- seed=1 n=1 minutes=5 > "$out/same.log" 2>&1 &
wait
echo "took $SECONDS s"
bad=0
grep -hE '^FAIL' "$out/controls.log" && bad=1
echo "controls: $(grep -c '^PASS' "$out/controls.log") pass, $(grep -c '^FAIL' "$out/controls.log") fail"
[ "$(grep -c '^PASS' "$out/controls.log")" -ge "${CONTROLS:-44}" ] || { bad=1; echo "some control checks did not run"; }
grep -hE '^(MATCH|PROBLEM)' "$out"/match_*.log "$out/wild.log" "$out/view.log"
grep -hP '^PROBLEM (?!none)' "$out"/match_*.log "$out/wild.log" "$out/view.log" > /dev/null && bad=1
[ "$(cat "$out"/match_*.log | grep -c '^MATCH')" = 6 ] || { bad=1; echo "a match did not finish"; }
grep -q '^MATCH' "$out/wild.log" || { bad=1; echo "the match with random players did not finish"; }
grep -hE 'SAME|DIFF' "$out/same.log" | tail -1; grep -q 'SAME' "$out/same.log" || bad=1
for f in "$out"/text.log "$out"/text_2100x900.log "$out"/text_1600x1200.log; do grep -h '^TEXT' "$f"; grep -q '^TEXT good' "$f" || { bad=1; echo "texts overlap or stick out: $f"; }; done
grep -h '^FAIL' "$out/rules.log" && bad=1; echo "rules: $(grep -c '^PASS' "$out/rules.log") pass"; [ "$(grep -c '^PASS' "$out/rules.log")" -ge 40 ] || bad=1
grep -hE '^(PASS|FAIL)' "$out/compile.log"; grep -q '^PASS' "$out/compile.log" || bad=1
grep -hE '^(yard|FAIL)' "$out/yard.log"; grep -q '^yard: PASS' "$out/yard.log" || bad=1
for t in naples iquitos kinshasa; do grep -hE '^(PASS|FAIL)' "$out/overlap_$t.log" | sed "s/^/$t: /"; grep -q '^PASS' "$out/overlap_$t.log" || bad=1; done
grep -hE '^(PASS|FAIL|     )' "$out/towns.log"; [ "$(grep -c '^PASS' "$out/towns.log")" = 3 ] || bad=1
for t in naples iquitos kinshasa; do grep -hE '^(STROLL|DONE)' "$out/walk_$t.log" | sed "s/^/$t: /"; grep -q '^DONE' "$out/walk_$t.log" && ! grep -q '^STROLL' "$out/walk_$t.log" || { bad=1; echo "somebody got stuck on the way through $t"; }; done
grep -h '^BAD' "$out/power.log" && { bad=1; echo "a price or an upgrade in the shop makes no sense"; }; grep -q 'thermos' "$out/power.log" || bad=1
if grep -lE 'SCRIPT ERROR|SHADER ERROR|Parse Error' "$out"/*.log; then grep -hE -A4 'SCRIPT ERROR|SHADER ERROR|Parse Error' "$out"/*.log | sort | uniq -c | sort -rn | head -20; bad=1; fi
[ $bad = 0 ] && echo "ALL GOOD" || echo "SOMETHING IS WRONG, logs in $out"
exit $bad
