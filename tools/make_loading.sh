#!/usr/bin/env bash
# Makes the pictures of the loading screen (view/loading_screen.gd) anew, about eight minutes. Needed when a hero or the look of the city changes.
#   tools/make_loading.sh [heroes|places|extras]          without a word: everything.   tools/make_loading.sh heroes rosaria     only this one
# Our own heroes and streets are photographed in the game, then printed as posters by tools/make_loading.py (needs uv, which fetches numpy, pillow and opencv).
set -u
cd "$(dirname "$0")/.."
what=${1:-all}; raw=$(mktemp -d); trap 'rm -rf "$raw"' EXIT
shot() { tools/screen.sh godot --path . --resolution 64x64 --audio-driver Dummy -s "$@" 2>&1 | grep -E 'SCRIPT ERROR|posed|seen'; }
mkdir "$raw/p"
if [ "$what" = all ] || [ "$what" = heroes ]; then
	n=0; for l in ${2:-carmela,fiammetta,gennaro,pulcinella,concetta assunta,totonno,nunzia,mimi,sasa munaciello,gaetano,rosaria,pasquale,ciuccio}; do n=$((n + 1)); mkdir "$raw/$n"; shot tools/make_loading.gd -- out="$raw/$n" only=$l & done; wait
	python3 -I -c "import glob, json, sys; d = {}; [d.update(json.load(open(f))) for f in glob.glob(sys.argv[1] + '/?/heads.json')]; json.dump(d, open(sys.argv[1] + '/p/heads.json', 'w'))" "$raw"
	mv "$raw"/?/*.png "$raw/p/"
fi
if [ "$what" = all ] || [ "$what" = places ]; then
	for l in wheel,ovens,street,moka,alley steps,seafront,corner,market; do shot tools/make_loading_places.gd -- hero=carmela auto=1 natale=0 quality=1 seed=3 out="$raw/p" only=$l & done; wait
fi
uv run --quiet --isolated --no-project --with numpy --with pillow --with opencv-python-headless python -I tools/make_loading.py "$raw/p" art/loading "$what" && du -sh art/loading
