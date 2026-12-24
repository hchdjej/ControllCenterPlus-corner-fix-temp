#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
python3 - "$tmp" <<'PY'
from pathlib import Path
import sys
s=Path('Runtime/ModuleBackground.m').read_text()
parts=[('static void restore(', 'void CCPRestoreModuleBackgrounds'),('void CCPPrepareVideoHost93','static BOOL dark('),('static void clearPlate','static BOOL material')]
code=''.join(s[s.index(a):s.index(b)] for a,b in parts)
Path(sys.argv[1],'plates93.inc').write_text(code.replace('layer.opacity','layer.value').replace('@(layer.value)','box(layer.value)'))
PY
inc="${OBJC_INCLUDE:-$(gcc -print-file-name=include)}"
lib="${OBJC_LIB:-$(gcc -print-file-name=libobjc.so)}"
"${CC_OBJC:-clang}" --ld-path=/usr/bin/ld -std=gnu11 -O2 -fobjc-runtime=gcc -Werror -I"$inc" -I"$tmp" Tests/plates93.m -o "$tmp/test" "$lib" -Wl,-rpath,"$(dirname "$lib")" -lm
"$tmp/test"
