#!/usr/bin/env bash
# Optional Linux demonstration. No preview files are installed on iOS.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
src="$(cd "$here/../.." && pwd)"
dest="${1:-$PWD/ControllCenterPlus-1.2.6-48-Vien-Sang.mp4}"
if [[ "$dest" != /* ]]; then dest="$PWD/$dest"; fi
export CCP_FONT_DIR="${CCP_FONT_DIR:-/usr/share/fonts/truetype/artifacts/inter}"
for face in Inter_400Regular.ttf Inter_700Bold.ttf; do
    test -f "$CCP_FONT_DIR/$face" || { echo "Set CCP_FONT_DIR to the Inter directory containing $face" >&2; exit 1; }
done
export CCP_FONT_DIR="$(cd "$CCP_FONT_DIR" && pwd)"
export NODE_PATH="$(node -p "require.resolve.paths('sharp').join(':')")${NODE_PATH:+:$NODE_PATH}"
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
ln -s "$src" "$work/edition"
mkdir "$work/movie"
cp "$here"/{render.cpp,plates.py,music.py,movie.sh,mux.sh} "$work/movie/"
cd "$work/movie"
python3 plates.py
g++ -std=c++17 -O3 -march=native -fopenmp render.cpp -o render
OPENBLAS_NUM_THREADS=1 python3 music.py
bash movie.sh
bash mux.sh "$dest"
