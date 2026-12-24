"""Compare releases on disjoint policy case IDs. No timing or energy estimate."""
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor
import tempfile,sys,os,subprocess
total=int(sys.argv[1]) if len(sys.argv)>1 else 100000
jobs=int(sys.argv[2]) if len(sys.argv)>2 else 1
assert 4<=total<2**61 and total%4==0 and 1<=jobs<=min(total,64)
os.chdir(Path(__file__).resolve().parents[1])
os.environ['PATH']=os.defpath+':'+os.environ['PATH']
labels='normal recorded grouped split unconfirmed54 unconfirmed55 early_fit55 rebuild54 rebuild55 cancelled flick flick_lit54 flick_lit55 closing_lit54 closing_lit55 recorded_closing_lit54 recorded_closing_lit55'.split()
with tempfile.TemporaryDirectory() as folder:
    exe=Path(folder)/'paired'
    subprocess.run([os.getenv('CC_FOR_BUILD','cc'),'-std=c11','-O3','-Wall','-Wextra','-Werror','-ffp-contract=off','Tests/paired55.c','-lm','-o',exe],check=True)
    def pair(k):
        a=total*k//jobs;b=total*(k+1)//jobs
        out=subprocess.check_output([exe,str(a),str(b-a)],text=True).split()
        values=list(map(int,out[:-1]))
        assert values[:2]==[a,b-a] and len(values)==len(labels)+2
        return (*values,int(out[-1],16))
    counts=[0]*len(labels);crc=0;done=0
    with ThreadPoolExecutor(jobs) as pool:
        for a,n,*row,checksum in pool.map(pair,range(jobs)):
            assert done==a
            done+=n;crc^=checksum
            counts=[x+y for x,y in zip(counts,row,strict=True)]
            print(f'PASS [{a}, {done}) {checksum:016x}',flush=True)
    assert done==total and counts[:4]==[total//2]*4 and counts[9]+counts[10]==total
    assert all(not counts[k] for k in (5,12,14,16))
    print('Model targets. Before and after columns use identical synthetic input.')
    for tag,value in zip(labels,counts):print(tag,value)
    print(f'PASS pairs={done} checksum={crc:016x}')
