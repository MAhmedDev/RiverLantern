#!/bin/bash
# Starts the game. Extra arguments go to Godot, for example: ./play.sh --fullscreen
cd "$(dirname "$0")" || exit 1
[ -d .godot/imported ] || { echo "First start: preparing textures. This takes about a quarter of a minute."; godot --headless --path . --import > /dev/null 2>&1; }
exec godot --path . "$@"
