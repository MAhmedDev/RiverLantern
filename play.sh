#!/bin/bash
# Starts the game. Extra arguments go to Godot, for example: ./play.sh --fullscreen
cd "$(dirname "$0")" || exit 1
if [ ! -e art/heroes/gennaro.bin ]; then
  echo "The 3D models are not built yet. Run tools/build_models.sh first (see README.md)."; exit 1
fi
if [ ! -e art/creatures/coatman.bin ]; then      # the newest model: an update may bring some that were not there before
  echo "There are new 3D models to build. Run tools/build_models.sh creatures, then start again."; exit 1
fi
# Sounds, textures and new scripts have to be imported once, and again after they change
stamp=.godot/imported/.done
if [ ! -e "$stamp" ] || [ -n "$(find art audio view sim ai data project.godot -newer "$stamp" -not -name '*.bin' -not -name '*.uid' -print -quit)" ]; then
  echo "Importing..."
  godot --headless --path . --import > /dev/null 2>&1 && mkdir -p .godot/imported && touch "$stamp"
fi
exec godot --path . "$@"
