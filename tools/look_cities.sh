#!/usr/bin/env bash
# Pictures of the three cities from the match camera, always the same moment and places, to compare before and after a change. Under a minute.
# usage: tools/look_cities.sh <new folder> [before=<older folder>] [quality=2] [spots_naples=name:x,y,zoom+...] [spots_iquitos=...] [spots_kinshasa=...]
set -u
[ $# -ge 1 ] || { sed -n '3p' "$0" | cut -c3-; exit 2; }
mkdir -p "$1"; out=$(cd "$1" && pwd) || exit 2; shift
[ -z "$(ls -A "$out")" ] || { echo "$out is not empty: old pictures would be taken for new ones. Choose another folder."; exit 2; }
spots_naples=mid:80,50,25+lane:40,14,24; spots_iquitos=mid:60,50,25+yard:44,36,24; spots_kinshasa=mid:57,55,25+yard:46,44,24
before=; quality=2
for a in "$@"; do case $a in before=*|quality=[0-2]|spots_naples=*|spots_iquitos=*|spots_kinshasa=*) printf -v "${a%%=*}" '%s' "${a#*=}" ;; *) echo "unknown: $a"; exit 2 ;; esac; done
[ -z "$before" ] || before=$(cd "$before" && pwd) || exit 2
cd "$(dirname "$0")/.." || exit 1
for t in naples iquitos kinshasa; do
	s=spots_$t; mkdir -p "$out/$t"
	# the player's own settings stay out of it
	XDG_DATA_HOME=$out/.user/$t timeout 115 tools/screen.sh "${GODOT:-godot}" --path . --resolution 1600x900 --audio-driver Dummy -s tools/look_map.gd -- \
		watch=1 seed=3 skip=20 freeze=1 hud=0 town=$t quality="$quality" out="$out/$t" spots="${!s}" > "$out/$t.log" 2>&1 &
done
wait
grep -hE 'SCRIPT ERROR|SHADER ERROR|Parse Error' "$out"/*.log | sort | uniq -c
uv run --quiet --no-project --with pillow python - "$out" "$before" "$spots_naples" "$spots_iquitos" "$spots_kinshasa" <<'PY'
import os, sys
from PIL import Image
out, before = sys.argv[1:3]
towns = ("naples", "iquitos", "kinshasa")
names = [f"{t}/{s.split(':')[0]}.png" for t, spots in zip(towns, sys.argv[3:]) for s in spots.split("+")]
missing = [n for n in names if not os.path.exists(f"{out}/{n}")]       # its place in the sheet stays black
def sheet(files, to):
    im = Image.new("RGB", (1600, 450 * ((len(files) + 1) // 2)))
    for i, f in enumerate(files):
        if os.path.exists(f): im.paste(Image.open(f).convert("RGB").resize((800, 450), Image.LANCZOS), (i % 2 * 800, i // 2 * 450))
    im.save(to); print("saved", to)
sheet([f"{out}/{n}" for n in names], out + "/sheet.png")
if before: sheet([f"{d}/{n}" for n in names for d in (before, out)], out + "/compare.png")
if missing: sys.exit("MISSING: %s, see the logs in %s" % (", ".join(missing), out))
PY
