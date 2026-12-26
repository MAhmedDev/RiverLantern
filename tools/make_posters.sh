#!/usr/bin/env bash
# The picture of each city for the choice before a match (art/towns/*.webp), taken with the camera of the match; about a minute and a half.   tools/make_posters.sh
set -eu
cd "$(dirname "$0")/.."
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT; mkdir -p art/towns
# the same spot twice, the second one counts: a boss needs a moment to arrive
shot() { tools/screen.sh godot --path . --resolution 900x1160 --audio-driver Dummy -s tools/look_map.gd -- watch=1 natale=0 seed=3 quality=1 hud=0 town="$1" out="$T/$1" spots="$1:$2+$1:$2" "${@:3}" > "$T/$1.log" 2>&1 || { cat "$T/$1.log"; exit 1; }; }
mkdir "$T/naples" "$T/iquitos" "$T/kinshasa"
shot naples 80,49,24 skip=5 freeze=1 & shot iquitos 80,35.5,20 skip=9 beasts=1 & shot kinshasa 80,70.8,17 skip=9 beasts=1 & wait
uv run --quiet --isolated --no-project --with numpy --with opencv-python-headless python -I - "$T" <<'P'
import sys, cv2
for t in ("naples", "iquitos", "kinshasa"):
    cv2.imwrite(f"art/towns/{t}.webp", cv2.resize(cv2.imread(f"{sys.argv[1]}/{t}/{t}.png"), (480, 619), interpolation=cv2.INTER_AREA), [cv2.IMWRITE_WEBP_QUALITY, 84])
P
