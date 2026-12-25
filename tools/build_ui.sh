#!/usr/bin/env bash
# Models and renders the frames, tiles and buttons of the interface into art/ui/. Needs Blender and uv; about a minute.
#   tools/build_ui.sh [work folder [part ...]]
set -eu
cd "$(dirname "$0")"; W=${1:-$(mktemp -d)}; shift || true; PY="uv run --quiet --no-project --with numpy --with pillow --with scipy python"
$PY ui_shapes.py "$W" "$@"; blender -b --factory-startup -P ui_render.py -- "$W" > "$W/render.log" 2>&1; mkdir -p ../art/ui
$PY - "$W" <<'P'
import sys, glob, os; import numpy as np; from PIL import Image; from scipy.ndimage import gaussian_filter
for f in sorted(glob.glob(sys.argv[1] + "/*.png")):      # a soft shadow below and to the right
    a = np.asarray(Image.open(f).convert("RGBA")).astype(float) / 255; n = os.path.basename(f); s = np.zeros_like(a[..., 3]) if n[:-4] in ("tube", "slot", "ring", "awning") else np.clip(gaussian_filter(np.roll(a[..., 3], (5, 2), (0, 1)), 5) * .6, 0, 1); al = a[..., 3] + s * (1 - a[..., 3])
    if n == "awning.png": w = 26 * 2 * 2; x = (6 + 26 * 4) * 2; a, al = a[:, x:x + w], al[:, x:x + w]
    rgb = a[..., :3] * (a[..., 3:] / np.maximum(al, 1e-4)[..., None]); Image.fromarray((np.dstack([np.clip(rgb, 0, 1), np.clip(al, 0, 1)]) * 255).round().astype("uint8")).save("../art/ui/" + n, optimize=True); print(n, al.shape)
P
