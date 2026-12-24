#!/usr/bin/env bash
# bash Tests/stack_stress.sh 1000000000 8
set -euo pipefail
cd "$(dirname "$0")/.."
count="${1:-100000}"
jobs="${2:-1}"
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
PATH="$(getconf PATH):$PATH" "${CC_FOR_BUILD:-cc}" -std=c11 -Wall -Wextra -Werror -O3 -ffp-contract=off Tests/stack_stress.c -lm -o "$tmp/stress"
python3 - "$tmp/stress" "$count" "$jobs" <<'PY'
from concurrent.futures import ThreadPoolExecutor
import subprocess, sys
exe=sys.argv[1]
count,jobs=map(int,sys.argv[2:])
if not 1<=jobs<=min(count,64) or count>=2**63:
    raise SystemExit("Expected a positive count and 1..64 workers, at most one worker per case")
def shard(i):
    lo,hi=count*i//jobs,count*(i+1)//jobs
    row=subprocess.check_output([exe,str(lo),str(hi-lo)],text=True).split()
    start,done,grouped,off,missing,slow=map(int,row[:6])
    if start!=lo or done!=hi-lo: raise RuntimeError("Incomplete shard")
    return start,done,grouped,off,missing,slow,int(row[6],16)
total=r=l=w=c=checksum=0
with ThreadPoolExecutor(max_workers=jobs) as pool:
    for start,n,grouped,off,missing,slow,signature in pool.map(shard,range(jobs)):
        if start!=total: raise RuntimeError("Unexpected case index")
        total+=n
        r+=grouped
        l+=off
        w+=missing
        c+=slow
        checksum^=signature
        print(f"PASS [{start}, {total})  {signature:016x}",flush=True)
if total!=count or r+l+w!=count or c!=count//2: raise RuntimeError("Missing cases")
print(f"PASS cases={total} grouped={r} off={l} fallback={w} sim_60hz={c} sim_120hz={total-c} checksum={checksum:016x}")
PY
