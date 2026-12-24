"""Recount source choices on the same seeds as pairs80.c. The original run
includes full geometry. This optional breakdown omits rendering and validates
the source totals against the original log passed as its first argument."""
from pathlib import Path
import os,re,subprocess as sp,sys,tempfile
tests=Path(__file__).resolve().parent
os.environ['PATH']=os.defpath+':'+os.environ['PATH']
src=(tests/'pairs80.c').read_text()
# Use the actual input scheduling and source counters from the full run.
# Perform the choice on every tick even across changes of mode.
a=src.index('    const Sample *s=sample+id;')
b=src.index('static Trial runTrial80(',a)
src=src[:a]+'}\n'+src[b:]
src=src.replace('static Trial runTrial80(U seed,bool full) {','static void runTrial80(U seed,Trial *bins) {')
a=src.index('        unsigned geometry=')
b=src.index('static void merge80(',a)
src=src[:a]+r"""
        unsigned idx=rec?(big?(hot?3:2):1):0;
        Trial *partsum=bins+idx;
        partsum->n++;partsum->unavailable+=!latest;
        partsum->alternatives+=!!x+!!y+!!z>1;
        for(unsigned m=0;m<2;m++) {
            Channel c=chosen(src[m],a,b,l);
            display80(&v[m],partsum->version+m,m,src[m],c,t,latest,newest,0,big,cap,NULL,false,j);
        }
    }
    assert(q.n==Rounds);
}
"""+src[b:]
seed=next(line for line in src.splitlines() if 'U seed=UINT64_C' in line)
src=src[:src.index('int main(int argc')]+r"""
int main(void){
    Trial all[4]={0};prepare80();
    #pragma omp parallel
    {
        Trial local[4]={0};
        #pragma omp for schedule(static)
        for(unsigned i=0;i<SessionCount;i++){
""" + seed + r"""
            runTrial80(seed,local);
        }
        #pragma omp critical
        for(unsigned k=0;k<4;k++)merge80(all+k,local+k);
    }
    const char *names[]={"normal","recording_compact","recording_expanded_cool","recording_expanded_hot","recording_expanded_all","all"};
    Trial wide={0},total={0};
    for(unsigned k=0;k<4;k++) {
        if(k>=2)merge80(&wide,all+k);
        merge80(&total,all+k);
    }
    for(unsigned k=0;k<6;k++){
        Trial t=k<4?all[k]:k==4?wide:total;
        for(unsigned m=0;m<2;m++){
            Result r=t.version[m];
            assert(!r.wrong && !r.late && r.noInput==t.unavailable);
            printf("%s v%u n=%"PRIu64" concurrent_options=%"PRIu64" unavailable=%"PRIu64" missing_or_false=%"PRIu64" expired=%"PRIu64" held_while_fresher=%"PRIu64" behind_64ms=%"PRIu64" source_switches=%"PRIu64"\n",
             names[k],79+m,t.n,t.alternatives,r.noInput,r.wrong,r.late,r.held,r.stale,r.switches);
        }
    }
}
"""
with tempfile.TemporaryDirectory() as d:
    exe=Path(d)/'breakdown'
    sp.run(['gcc','-std=c11','-O3','-march=native','-fopenmp','-I'+str(tests),'-x','c','-','-lm','-o',exe],input=src,text=True,check=True)
    out=sp.check_output([exe],text=True,env={**os.environ,'OMP_NUM_THREADS':os.getenv('OMP_NUM_THREADS','8')})
print(out,end='')
def fields(line):
    return {k:int(v) for k,v in re.findall(r'(\w+)=(\d+)',line)}
if len(sys.argv)>1:
    main=Path(sys.argv[1]).read_text().splitlines()
    base=fields(next(x for x in main if x.startswith('pairs=')))
    assert base['pairs']==base['active']==base['full_geometry']==2_000_000_000
    for rev in ['v79','v80']:
        choices=fields(next(x for x in main if x.startswith(rev+' unavailable=')))
        full=fields(next(x for x in out.splitlines() if x.startswith('all '+rev)))
        assert full['n']==base['pairs'] and all(full[k]==v for k,v in choices.items())
        wide=fields(next(x for x in out.splitlines() if x.startswith('recording_expanded_all '+rev)))
        assert wide['n']==base['recording_expanded']
    print('PASS identical source totals and recording + expanded count against the full 2B log.')
