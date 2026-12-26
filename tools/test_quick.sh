#!/usr/bin/env bash
# The checks that need neither the 3D models nor a screen: about a minute on four cores. GitHub runs them for every pull request.
# They do not replace tools/test.sh, which also checks the controls, the drawing, the texts and flickering surfaces.
#   tools/test_quick.sh [folder for the logs]
set -u
cd "$(dirname "$0")/.." || exit 1
out=${1:-$(mktemp -d)}; mkdir -p "$out"; bad=0
G=${GODOT:-godot}
$G --headless --path . --import > "$out/import.log" 2>&1 || { tail -20 "$out/import.log"; echo "IMPORT FAILED"; exit 1; }
run() { local log=$1; shift; timeout 300 "$G" --headless --path . -s "$@" > "$out/$log.log" 2>&1 & }
run compile tools/compile_test.gd
run rules tools/rules_test.gd
run towns tools/town_test.gd
run yard tools/yard_test.gd
run power tools/power_table.gd
run same tools/same_match.gd -- seed=1 n=1 minutes=5
run wild tools/soak.gd -- n=1 seed=1 quick=1 wild=1
for t in naples iquitos kinshasa; do
	run "match_$t" tools/soak.gd -- n=1 seed=3 quick=1 town=$t
	run "walk_$t" tools/stroll.gd -- part=walk town=$t
done
wait
# want <what> <log> <how often> <pattern>: the line that says a check came to its end and was happy
want() { local n; n=$(grep -cE "$4" "$out/$2.log"); if [ "$n" -ge "$3" ]; then echo "good   $1"; else echo "WRONG  $1"; grep -E '^(FAIL|PROBLEM|STROLL|BAD)|DIFF' "$out/$2.log" | head -10; tail -5 "$out/$2.log"; bad=1; fi; }
want "every script compiles" compile 1 '^PASS'
want "the rules of the match" rules 40 '^PASS'
want "the layout of the cities" towns 3 '^PASS'
want "the yards" yard 1 '^yard: PASS'
want "prices in the shop" power 1 'thermos'
want "one seed plays out the same" same 1 'SAME'
want "five players who press anything" wild 1 '^PROBLEM none'
for t in naples iquitos kinshasa; do
	want "a match in $t" "match_$t" 1 '^PROBLEM none'
	want "every place in $t can be reached" "walk_$t" 1 '^DONE'
done
if grep -HE '^(FAIL|BAD|STROLL)|SCRIPT ERROR|SHADER ERROR|Parse Error|DIFF' "$out"/*.log | sort | uniq -c | sort -rn | head -20 | grep .; then bad=1; fi
echo "took $SECONDS s"
[ $bad = 0 ] && echo "QUICK CHECKS GOOD" || echo "SOMETHING IS WRONG, logs in $out"
exit $bad
