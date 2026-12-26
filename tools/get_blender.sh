#!/bin/bash
# Fetches Blender into build/blender (400 MB to load, not kept in git, nothing installed on the system). Works in WSL too: it runs without a window.
# Only needed for the models made in tools/blender/. A Blender of your own does as well: BLENDER=/path/to/blender tools/build_models.sh sculpted
cd "$(dirname "$0")/.." || exit 1
V=5.2.6; SUM=cb46b4a3f2cb033e4a1813d024ca5b184bd8738194e5aca8e6d313cd8a4cde4e
[ -x build/blender/blender ] && { echo "already there: build/blender"; exit 0; }
T=$(mktemp -d) || exit 1; trap 'rm -rf "$T"' EXIT
curl -fL --progress-bar -o "$T/b.tar.xz" "https://download.blender.org/release/Blender${V%.*}/blender-$V-linux-x64.tar.xz" || { echo "FAILED: could not be loaded"; exit 1; }
echo "$SUM  $T/b.tar.xz" | sha256sum -c --quiet || { echo "FAILED: not the file it should be, thrown away"; exit 1; }
mkdir -p build/blender && tar -xJf "$T/b.tar.xz" -C build/blender --strip-components=1 && build/blender/blender -b --version | head -1
