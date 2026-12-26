#!/bin/bash
# Measures a model and compares it with its reference pictures, without opening a window.
# usage: tools/check_shape.sh <model .bin|.glb|.blend> <output folder> [ref=folder] [budget=triangles] [forward=x|-x|y|-y]
# Exit code: 0 good, 1 something is off (see the BAD lines), 2 the check itself did not run.
[ $# -ge 2 ] || { sed -n '3p' "$0" | cut -c3-; exit 2; }
log=$(mktemp); trap 'rm -f "$log"' EXIT
B=${BLENDER:-$(command -v blender || echo "$(dirname "$0")/../build/blender/blender")}      # tools/get_blender.sh
"$B" -b --factory-startup --python-exit-code 2 --python "$(dirname "$0")/blender/check_shape.py" -- "$@" > "$log" 2>&1
grep -E '^(OK|BAD|INFO)  ' "$log"
grep -q '^INFO  done' "$log" || { echo "The check did not finish:"; tail -15 "$log"; exit 2; }
! grep -q '^BAD  ' "$log"
