#!/usr/bin/env bash
# Sends a walker and a camera through the whole city and lists what is wrong, worst first. The builders fix what is on the list.
# usage: tools/stroll.sh <output folder> [naples|iquitos|kinshasa]       findings go to <folder>/findings.txt, pictures of each place to <folder>/day and /night
set -u
town=${2:-naples}; [ $# = 1 ] || [ $# = 2 ] || { sed -n '3p' "$0" | cut -c3-; exit 2; }
mkdir -p "$1/day" "$1/night"; out=$(cd "$1" && pwd); cd "$(dirname "$0")/.."
G=${GODOT:-godot}
$G --headless --path . --import > "$out/import.log" 2>&1
walk() { timeout 170 $G --headless --path . -s tools/stroll.gd -- part=walk team=$1 town=$town > "$out/walk$1.log" 2>&1; }
view() { local log=$1; shift; timeout 170 tools/screen.sh $G --path . --resolution 1600x900 --audio-driver Dummy -s tools/stroll.gd -- watch=1 seed=3 skip=150 quality=2 town=$town "$@" > "$out/$log.log" 2>&1; }
look() { view "$1" part=look hour=$2 out="$out/$1" && uv run --quiet --no-project --with numpy python tools/stroll_flicker.py "$out/$1" > "$out/flicker_$1.log" 2>&1; }
walk 0 & walk 1 & look day 0 & look night 1 & view ride part=ride &
wait
rm -f "$out"/{day,night}/*.raw
for f in "$out"/{walk0,walk1,flicker_day,flicker_night,ride}.log; do sed -n "s/^STROLL /$(basename "$f" .log) /p" "$f"; done | sort -k2,2 -k4,4gr > "$out/findings.txt"
grep -h '^DONE' "$out"/*.log
bad=0; for f in walk0 walk1 day night flicker_day flicker_night ride; do grep -q '^DONE' "$out/$f.log" 2> /dev/null || { echo "did not finish: $f, see $out/$f.log"; bad=1; }; done
grep -hE -A2 'SCRIPT ERROR|Parse Error' "$out"/*.log | sort | uniq -c | sort -rn | head
echo "$(wc -l < "$out/findings.txt") findings in $out/findings.txt, by kind:"; cut -d' ' -f1,2 "$out/findings.txt" | sort | uniq -c
[ $bad = 0 ] && [ ! -s "$out/findings.txt" ]
