#!/bin/bash
# One in-game screenshot on a virtual display, from this copy of the project.
# RES=1600x900 for a full-size one (slow without a graphics card, the title then needs T=300 seconds)
# tools/shot.sh out.png hero=carmela auto=1 skip=240 wait=1 seed=3 zoom=22      (options are listed at the top of view/main.gd)
O=$(realpath -m "$1"); shift; rm -f "$O"; cd "$(dirname "$0")/.." || exit 1; L=${O%.png}.log
timeout "${T:-110}" tools/screen.sh godot --path . --resolution "${RES:-960x540}" --audio-driver Dummy -- shot="$O" quit=1 "$@" > "$L" 2>&1
grep -E "SCRIPT ERROR|SHADER ERROR|Parse Error" "$L" | sort | uniq -c | head -8; [ -s "$O" ] && echo "saved $O"
