#!/bin/bash
# Builds the 3D models in art/ from the Python scripts, then checks them. They are not kept in git, so run this once after cloning.
# usage: tools/build_models.sh                         everything
#        tools/build_models.sh heroes carmela pulcinella       only these (heroes, robot, sculpted, creatures or landmarks, then names)
cd "$(dirname "$0")/.." || exit 1
command -v uv > /dev/null || { echo "uv is needed: https://docs.astral.sh/uv/"; exit 1; }
# exact versions with their hashes, in an environment of their own, so everyone builds with the same code and nothing else gets in.
# Not "uv run --with": that installs a package whose hash is wrong without a word, and lets in the packages of the Python it starts from.
VENV=$(mktemp -d) || exit 1; trap 'rm -rf "$VENV"' EXIT
uv venv --quiet --python 3.12 "$VENV/venv" && uv pip sync --quiet --require-hashes --only-binary :all: --python "$VENV/venv/bin/python" tools/build_models.txt ||
  { echo "FAILED: the packages in tools/build_models.txt could not be installed"; exit 1; }
PY=("$VENV/venv/bin/python" -E)                       # -E: no PYTHONPATH from outside
export OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1      # the generators already use several processes
# Made in Blender, one script for each hero in tools/blender/.
sculpted() {
  local b; b=${BLENDER:-$(command -v blender || echo build/blender/blender)}
  command -v "$b" > /dev/null || { echo "FAILED: sculpted. Blender is missing: tools/get_blender.sh fetches it"; return 1; }
  mkdir -p art/heroes; local n
  [ $# -gt 0 ] || set -- ngubu pelejo bufeo kapi
  for n in "$@"; do "$b" -b --factory-startup --python-exit-code 1 --python "tools/blender/$n.py" -- art/heroes 2>&1 | grep -A9 "^built\|Error\|Traceback" | grep -v "^Blender\|^$"; [ "${PIPESTATUS[0]}" = 0 ] || { echo "FAILED: $n"; return 1; }; done
}
make() { local kind=$1; shift; "${PY[@]}" "tools/make_$kind.py" "$@" || { echo "FAILED: $kind"; return 1; }; }
if [ $# -gt 0 ]; then
  case $1 in sculpted) shift; sculpted "$@" || exit 1 ;; heroes|robot|creatures|landmarks) make "$@" || exit 1 ;; *) echo "unknown group '$1': use heroes, robot, sculpted, creatures or landmarks"; exit 1 ;; esac
else
  (make heroes && make robot && sculpted) & H=$!                                 # 2 processes, next to 5 and then 6
  make creatures && make landmarks; REST=$?
  wait $H && [ $REST = 0 ] || exit 1
fi
python3 tools/check_models.py
