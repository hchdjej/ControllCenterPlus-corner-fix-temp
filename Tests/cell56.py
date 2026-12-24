"""Compare releases on disjoint policy case IDs. No timing or energy estimate."""
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor
import tempfile,sys,os,subprocess
total=int(sys.argv[1]) if len(sys.argv)>1 else 100000
jobs=int(sys.argv[2]) if len(sys.argv)>2 else 1
assert 4<=total<2**61 and total%4==0 and 1<=jobs<=min(total,64)
os.chdir(Path(__file__).resolve().parents[1])
os.environ['PATH']=os.defpath+':'+os.environ['PATH']
labels='normal recorded centered displaced lost_leaf55 lost_leaf56 false_accept56 noise_rebuild55 noise_rebuild56 true_resize56 lone_endpoints early_lit55 early_lit56 zoom edge_zero closing'.split()
with tempfile.TemporaryDirectory() as folder:
    exe=Path(folder)/'paired'
    subprocess.run([os.getenv('CC_FOR_BUILD','cc'),'-std=c11','-O3','-Wall','-Wextra','-Werror','-ffp-contract=off','Tests/cell56.c','-lm','-o',exe],check=True)
    subprocess.run([exe],check=True)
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
    assert done==total==counts[15] and counts[:2]==[total//2]*2 and counts[2]+counts[3]==total
    assert all(counts[k]==0 for k in (5,6,8,12)) and counts[10]==counts[11]
    if total>=100000:assert 0<counts[14]<counts[0]+counts[1]-counts[13]
    print('C input pairs, no UIKit or frame rate measurement.')
    for tag,value in zip(labels,counts):print(tag,value)
    print(f'PASS pairs={done} checksum={crc:016x}')
