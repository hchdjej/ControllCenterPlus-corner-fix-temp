#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
export PATH="$(getconf PATH):$PATH"
cc -std=c11 -O2 -Wall -Wextra -Werror -ITests/IPC64 Tests/IPC64/relay.c -o "$tmp/check" -lm
timeout 40s "$tmp/check"
cc -std=c11 -O2 -Wall -Wextra -Werror -ITests/IPC64 Tests/IPC64/recovery67.c -o "$tmp/recover" -lm
timeout 40s "$tmp/recover"
cc -std=c11 -O2 -Wall -Wextra -Werror -ITests/IPC64 -IAudio Tests/IPC64/sender69.c -o "$tmp/sender" -lm
"$tmp/sender"
