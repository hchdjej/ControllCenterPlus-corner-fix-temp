#!/usr/bin/env python3
"""Shard the independent Connectivity case indices and verify complete coverage."""
import sys,subprocess,os,tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
total=int(sys.argv[1]) if len(sys.argv)>1 else 100000
jobs=int(sys.argv[2]) if len(sys.argv)>2 else 1
assert 1<=jobs<=min(total,64) and total<2**62
os.chdir(Path(__file__).resolve().parents[1])
os.environ["PATH"]=os.defpath+os.pathsep+os.environ["PATH"]
with tempfile.TemporaryDirectory() as d:
    exe=Path(d)/'connections'
    subprocess.run([os.getenv('CC_FOR_BUILD','cc'),'-O3','-ffp-contract=off','-std=c11','-Wall','-Wextra','-Werror','Tests/connection54.c','-lm','-o',exe],check=True)
    def shard(i):
        a,b=total*i//jobs,total*(i+1)//jobs
        out=subprocess.check_output([exe,str(a),str(b-a)],text=True).split()
        assert (int(out[0]),int(out[1]))==(a,b-a) and len(out)==9
        return list(map(int,out[:-1])),int(out[-1],16)
    counters=[0]*7
    crc=0
    with ThreadPoolExecutor(jobs) as pool:
        for (start,*values),digest in pool.map(shard,range(jobs)):
            assert start==counters[0]
            counters=[x+y for x,y in zip(counters,values)]
            crc^=digest
            print(f'PASS [{start}, {counters[0]}) {digest:016x}',flush=True)
    assert counters[0]==total and counters[1]==total//2 and counters[2]==total-total//2
    print('PASS',*['%s=%d'%v for v in zip('cases split grouped missing_open_completion reversals window_loss stale_deadlines'.split(),counters)],f'checksum={crc:016x}')
