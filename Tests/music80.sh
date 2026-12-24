#!/usr/bin/env bash
# On Linux the optional first argument is a separate, unmodified 79 tree.
# The 2B paired run is a separate command, bash Tests/pairs80.sh.
set -euo pipefail
cd "$(dirname "$0")/.."
bash Tests/music79.sh "$@"
python3 -B Tests/producers80.py "$@"
export PATH="$(getconf PATH):$PATH"
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
for t in cadenceSweep80 timing80 visible80 surface80 benchRing80; do
    cc -std=c11 -O3 -march=native -Wall -Wextra -Werror "Tests/$t.c" -lm -o "$tmp/$t"
    "$tmp/$t"
done
