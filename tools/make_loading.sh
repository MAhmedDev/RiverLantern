#!/usr/bin/env bash
# Makes the pictures of the loading screen (view/loading_screen.gd) anew, about a quarter of an hour. Needed when a hero or the look of the city changes.
#   tools/make_loading.sh [heroes|places|extras]          without a word: everything.   tools/make_loading.sh heroes rosaria   or   places kinshasa:ki_shoe   only this one
# RAW=<folder> keeps the photographs there; with SHOOT=0 as well they are only printed again, in other colours.
# Our own heroes and streets are photographed in the game, then printed as posters by tools/make_loading.py (needs uv, which fetches numpy, pillow and opencv).
set -u
cd "$(dirname "$0")/.."
what=${1:-all}; raw=${RAW:-$(mktemp -d)}; [ -n "${RAW:-}" ] || trap 'rm -rf "$raw"' EXIT
shot() { tools/screen.sh godot --path . --resolution 64x64 --audio-driver Dummy -s "$@" 2>&1 | grep -E 'SCRIPT ERROR|posed|seen'; }
mkdir -p "$raw/p"
if [ "$what" = all ] || [ "$what" = heroes ]; then
	n=0; for l in ${2:-carmela,fiammetta,gennaro,pulcinella,concetta assunta,totonno,nunzia,mimi,sasa munaciello,gaetano,rosaria,pasquale,ciuccio signal,ngubu,pelejo,bufeo,kapi}; do n=$((n + 1)); mkdir "$raw/$n"; shot tools/make_loading.gd -- out="$raw/$n" only=$l & done; wait
	python3 -I -c "import glob, json, sys; d = {}; [d.update(json.load(open(f))) for f in glob.glob(sys.argv[1] + '/?/heads.json')]; json.dump(d, open(sys.argv[1] + '/p/heads.json', 'w'))" "$raw"
	mv "$raw"/?/*.png "$raw/p/"
fi
if [ "$what" = all ] || [ "$what" = places ]; then
	[ "${SHOOT:-1}" = 0 ] || for l in ${2:-naples:wheel,ovens,street,moka,alley naples:steps,seafront,corner,market iquitos:iq_malecon,iq_iron,iq_island,iq_pier,iq_hut kinshasa:ki_tower,ki_shoe,ki_station,ki_stage,ki_hippo}; do
		shot tools/make_loading_places.gd -- hero=carmela auto=1 natale=0 quality=1 seed=3 town=${l%%:*} out="$raw/p" only=${l#*:} & done; wait
fi
uv run --quiet --isolated --no-project --with numpy --with pillow --with opencv-python-headless python -I tools/make_loading.py "$raw/p" art/loading "$what" && du -sh art/loading
