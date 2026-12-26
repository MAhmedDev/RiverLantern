#!/usr/bin/env bash
# Draws the fifteen heroes to come (docs/cast/*.jpg, art/cast/*.webp) and writes docs/cast/README.md from data/cast.json; about a minute.   tools/make_cast.sh [key ...]
set -eu
cd "$(dirname "$0")/.."
mkdir -p art/cast
uv run --quiet --isolated --no-project --with numpy --with opencv-python-headless python -I tools/make_cast.py docs/cast full "$@"
