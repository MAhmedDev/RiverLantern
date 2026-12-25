#!/bin/bash
# Builds the 3D models in art/ from the Python scripts, then checks them. They are not kept in git, so run this once after cloning.
# usage: tools/build_models.sh                         everything
#        tools/build_models.sh heroes carmela pulcinella       only these (heroes, creatures or landmarks, then names)
cd "$(dirname "$0")/.." || exit 1
command -v uv > /dev/null || { echo "uv is needed: https://docs.astral.sh/uv/"; exit 1; }
# exact versions, so everyone builds with the same code
PY=(uv run --no-project --python 3.12 --with numpy==2.5.5 --with scipy==1.18.1 --with scikit-image==0.26.0 --with fast-simplification==0.2.0 python)
export OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1      # the generators already use several processes
make() { local kind=$1; shift; "${PY[@]}" "tools/make_$kind.py" "$@" || { echo "FAILED: $kind"; return 1; }; }
if [ $# -gt 0 ]; then
  case $1 in heroes|creatures|landmarks) make "$@" || exit 1 ;; *) echo "unknown group '$1': use heroes, creatures or landmarks"; exit 1 ;; esac
else
  "${PY[@]}" -c "" || exit 1                         # fetch the packages once, before starting two builds
  make heroes & H=$!                                 # 2 processes, next to 5 and then 6
  make creatures && make landmarks; REST=$?
  wait $H && [ $REST = 0 ] || exit 1
fi
python3 tools/check_models.py
