#!/usr/bin/env bash
# Draws the pictures of all abilities, toppings and items anew, about ten seconds. Needs uv, which fetches numpy and opencv.
set -eu
cd "$(dirname "$0")/.."
uv run --quiet --isolated --no-project --with numpy --with opencv-python-headless python -I tools/make_icons.py art
