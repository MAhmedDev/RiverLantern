#!/bin/bash
# One in-game screenshot on a virtual display, from this copy of the project.
# tools/shot.sh out.png hero=tamsin auto=1 skip=240 wait=1 seed=3 zoom=22      (options are listed at the top of view/main.gd)
O=$(realpath -m "$1"); shift; cd "$(dirname "$0")/.." || exit 1; L=${O%.png}.log
timeout 110 xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --resolution 1600x900 --audio-driver Dummy -- shot="$O" quit=1 "$@" > "$L" 2>&1
grep -E "SCRIPT ERROR|SHADER ERROR|Parse Error" "$L" | sort | uniq -c | head -8; [ -s "$O" ] && echo "saved $O"
