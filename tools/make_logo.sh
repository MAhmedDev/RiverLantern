#!/usr/bin/env bash
# Draws the logo (art/logo.webp) and the window icon (art/icon.png) anew, a few seconds. Needs uv, which fetches numpy and opencv.
set -eu
cd "$(dirname "$0")/.."
uv run --quiet --isolated --no-project --with numpy --with opencv-python-headless python -I tools/make_logo.py art/logo.webp art/icon.png
