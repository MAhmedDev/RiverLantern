#!/usr/bin/env bash
# Draws the panels, buttons and frames of the interface (art/ui) anew, a few seconds. Needs uv, which fetches numpy and opencv.
set -eu
cd "$(dirname "$0")/.."
uv run --quiet --isolated --no-project --with numpy --with opencv-python-headless python -I tools/make_skins.py art/ui
