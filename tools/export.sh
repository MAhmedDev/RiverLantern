#!/bin/bash
# Makes a Linux build that runs without Godot, checks it and packs it for sharing.
#   tools/export.sh            build/RiverRivals/ and build/RiverRivals-linux.tar.gz
#   tools/export.sh --pack     only the game data (build/RiverRivals.pck), which needs no export templates; run it with
#                              godot --main-pack build/RiverRivals.pck
# The full build needs Godot's export templates for exactly this version: Editor > Manage Export Templates, or put
# linux_release.x86_64 from the official .tpz file into the folder named in the message below.
cd "$(dirname "$0")/.." || exit 1
here=$PWD
V=$(godot --version | grep -oE '^[0-9.]+\.[a-z]+[0-9]*'); T=${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates/$V
mkdir -p build && touch build/.gdignore
godot --headless --path . --import > build/import.log 2>&1

# starts the build on a virtual screen (the portraits need one to be drawn on), plays a few seconds of a match and looks for anything missing
check() {
  local d; d=$(mktemp -d); (cd "$d" && timeout 120 "$here/tools/screen.sh" "$@" --audio-driver Dummy --resolution 960x540 -- hero=carmela auto=1 seed=3 skip=30 wait=3 quit=1 shot="$d/seen.png") > build/check.log 2>&1; local c=$?; [ -s "$d/seen.png" ] || c=3; rm -f "$d/seen.png"; rmdir "$d"
  if [ $c -ne 0 ] || grep -qE 'SCRIPT ERROR|Cannot open file|Failed loading|No such file|Parse Error' build/check.log; then echo "The build does not run properly (exit $c):"; grep -E 'ERROR|Cannot|Failed' build/check.log | sort | uniq -c | head; return 1; fi
  echo "Check passed: a match starts and runs from a folder with no project in it."; }

if [ "$1" = --pack ]; then
  godot --headless --path . --export-pack Linux build/RiverRivals.pck > build/export.log 2>&1 || { tail -5 build/export.log; exit 1; }
  ls -lh build/RiverRivals.pck | awk '{print $5, $9}'; check godot --main-pack "$PWD/build/RiverRivals.pck"; exit $?
fi
if [ ! -f "$T/linux_release.x86_64" ]; then
  echo "Export templates for Godot $V are not installed, so the full build cannot be made."; echo "Expected: $T/linux_release.x86_64"; exit 2
fi
rm -rf build/RiverRivals build/RiverRivals-linux.tar.gz; mkdir -p build/RiverRivals
godot --headless --path . --export-release Linux build/RiverRivals/RiverRivals.x86_64 > build/export.log 2>&1
[ -s build/RiverRivals/RiverRivals.x86_64 ] && [ -s build/RiverRivals/RiverRivals.pck ] || { echo "Export failed:"; grep -E 'ERROR|error' build/export.log | head; exit 1; }
godot --headless --path . -s tools/licences.gd > /dev/null 2>&1 && mv build/LICENCES.txt build/RiverRivals/
check "$PWD/build/RiverRivals/RiverRivals.x86_64" || exit 1
tar czf build/RiverRivals-linux.tar.gz -C build RiverRivals && ls -lh build/RiverRivals build/RiverRivals-linux.tar.gz | awk 'NF>5{print $5, $9}'
