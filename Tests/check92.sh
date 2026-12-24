#!/usr/bin/env bash
# Run in the same Linux test environment used for check91.sh.
set -euo pipefail
cd "$(dirname "$0")/.."
export PATH="$(getconf PATH):$PATH" PYTHONDONTWRITEBYTECODE=1
python3 -B Tests/selection92.py
python3 -B Tests/mixed92.py
python3 -B Tests/loader92.py
python3 -B Tests/gallery92.py
python3 -B Tests/video92.py
bash Tests/check91.sh
if [[ $# -ge 2 ]]; then
    python3 -B Tests/verify_overlay.py "$2"
    python3 -B Tests/verify_upgrade92.py "$1" "$2"
fi
if [[ $# -ge 3 ]]; then
    python3 -B Tests/parity92.py "$3"
fi
