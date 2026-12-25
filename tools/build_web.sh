#!/bin/bash
# Makes the version that runs in a browser, in build/web/, and says how much a player has to download.
#   tools/build_web.sh             build it
#   tools/build_web.sh --serve     build it, then serve it on this computer only: http://localhost:8060
#   tools/build_web.sh --serve-only
# Options go in the address, like after -- on the command line: http://localhost:8060/?bench=1 measures the frame rate.
# Needs Godot's export templates for exactly this version: Editor > Manage Export Templates. Only web_nothreads_release.zip is used.
cd "$(dirname "$0")/.." || exit 1
serve() { echo "Open http://localhost:8060 in a browser, or http://localhost:8060/?bench=1 to measure, or http://localhost:8060/loading for the loading screen alone. If it hangs: http://localhost:8060/diag.html, then look in build/web_diag.log. Ctrl+C stops."; exec python3 -I tools/serve_web.py build/web 8060; }
[ "$1" = --serve-only ] && serve
V=$(godot --version | grep -oE '^[0-9.]+\.[a-z]+[0-9]*'); T=${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates/$V
if [ ! -f "$T/web_nothreads_release.zip" ]; then
  echo "Godot's web template for $V is not installed: Editor > Manage Export Templates."; echo "Expected: $T/web_nothreads_release.zip"; exit 2
fi
[ -e art/heroes/gennaro.bin ] || { echo "The 3D models are not built yet. Run tools/build_models.sh first."; exit 1; }
for f in view/*.gdshader; do      # many browsers let a shader read 16 textures, and Godot needs up to 4 of them
  n=$(awk '/^#if CURRENT_RENDERER == RENDERER_COMPAT/{on=1} /^#else/{if(on)off=1} /^#endif/{on=off=0} !off&&/^(global )?uniform sampler/{n++} END{print n+0}' "$f")
  [ "$n" -le 12 ] || { echo "$f reads $n textures; a browser may refuse more than 12"; exit 1; }
done
OUT=${WEB_OUT:-build/web}      # WEB_OUT=build/web_try leaves the build that is being served alone
case $OUT in build/web|build/web_*) ;; *) echo "WEB_OUT has to be build/web_something"; exit 1;; esac
[ "$OUT" != build/web_project ] || exit 1
rm -rf "${OUT:?}"; mkdir -p "$OUT" build/web_project && touch build/.gdignore; W=$PWD/$OUT
[ -d .godot/imported ] || godot --headless --path . --import > build/import.log 2>&1
python3 tools/web_project.py build/web_project || exit 1
godot --headless --path build/web_project --import > build/import.log 2>&1
godot --headless --path build/web_project --export-release Web "$W/index.html" > build/web.log 2>&1
godot --headless --path build/web_project --export-pack WebLater "$W/later.pck" >> build/web.log 2>&1
[ -s "$W/index.wasm" ] && [ -s "$W/index.pck" ] && [ -s "$W/later.pck" ] || { echo "Export failed:"; grep -E 'ERROR|error' build/web.log | head; exit 1; }
if grep -E 'SCRIPT ERROR|SHADER ERROR|Parse Error' build/web.log; then exit 1; fi
cp tools/web_head.js "$W/" && sed -i '0,/<head>/s//<head><script src="web_head.js"><\/script>/' "$W/index.html" && grep -q web_head.js "$W/index.html" || { echo "the page script could not be put into the page"; exit 1; }
for f in index.wasm index.pck index.js later.pck; do echo "$f $(stat -c %s "$W/$f") $(gzip -6 -c "$W/$f" | wc -c)"; done |
  awk '{printf "%-11s %6.1f MB, %5.1f MB compressed\n", $1, $2/1e6, $3/1e6; if ($1 != "later.pck") s += $3} END{printf "before the title appears: %.1f MB compressed\n", s/1e6}'
[ "$1" = --serve ] && serve
exit 0
