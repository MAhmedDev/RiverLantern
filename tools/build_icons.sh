#!/usr/bin/env bash
# Draws, models and renders the item and ability pictures: art/items.png and art/abilities.png, eight to a row. Needs Blender and uv; about three minutes.
#   tools/build_icons.sh [work folder]
set -eu
cd "$(dirname "$0")"; W=${1:-$(mktemp -d)}; PX=192
PY="uv run --quiet --no-project --with numpy --with pillow --with scipy python"
$PY icon_shapes.py "$W"
for p in 0 1; do blender -b --factory-startup -P icon_render.py -- "$W" $PX "$W/tints.json" $p 2 > "$W/render_$p.log" 2>&1 & done; wait
$PY - "$W" $PX <<'P'
import sys, glob; from PIL import Image
lift = [round(255 * (i / 255) ** .84) for i in range(256)] * 3      # they are looked at small
for name in ("items", "abilities"):
    fs = sorted(glob.glob(f"{sys.argv[1]}/{name}_*.png")); n = int(sys.argv[2]); sheet = Image.new("RGB", (8 * n, -(-len(fs) // 8) * n))
    for i, f in enumerate(fs): sheet.paste(Image.open(f).convert("RGB").point(lift), (i % 8 * n, i // 8 * n))
    sheet.save(f"../art/{name}.png", optimize=True); print(name, len(fs))
P
