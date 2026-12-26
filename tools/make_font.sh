#!/usr/bin/env bash
# Draws our own typeface (art/rivals.ttf) anew, a few seconds. Needs uv, which fetches shapely and fonttools.
set -eu
cd "$(dirname "$0")/.."
uv run --quiet --isolated --no-project --with shapely --with fonttools python -I tools/make_font.py art/rivals.ttf
