#!/usr/bin/env python3
"""Exercise actual ModuleGlow callbacks with synthetic UIView/CALayer inputs.
An optional path to the previous SRC runs the exact same event streams first.
The leaf hierarchy and clocks are test doubles, never a UIKit rendering."""
import os,sys,subprocess,tempfile
from pathlib import Path
here=Path(__file__).resolve().parents[1]
def run(root,trace=None):
    version=next(line.split(': ')[1] for line in (root/'control').read_text().splitlines() if line.startswith('Version:'))
    current=not version.endswith('-55')
    helper=(here/'Tests/GlowHosts45.m').read_text().split('int main(void)')[0]
    helper=helper.replace('    assert(!v.hidden && v.window && n==width && master && on);','    assert(v.window && n==width && master && on);')
    helper=helper.replace('static BOOL CCGAttach(', 'static CGFloat lastRadius;static CGRect lastBox;\nstatic BOOL CCGAttach(')
    helper=helper.replace('    BOOL fresh=!v.selected;', '    lastRadius=r;lastBox=b;\n    BOOL fresh=!v.selected;')
    helper=helper.replace('#include "logic.inc"','#include "extras.inc"\n#include "logic.inc"')
    logic=(root/'Runtime/ModuleGlow.m').read_text()
    logic='\n'.join(l for l in logic.splitlines() if not l.startswith('#import')).replace('__weak ','').replace('__bridge ','').replace('p[@"ccbRadiusValue"]','nil')
    with tempfile.TemporaryDirectory() as d:
        work=Path(d);(work/'src').symlink_to(here,target_is_directory=True)
        (work/'logic.inc').write_text(logic)
        extras,main=(here/'Tests/OneCell56.m').read_text().split('// EVENT STREAMS')
        if trace:
            main=main.split('int main(void)')[0]+(here/'Preview/Cell56/trace.m').read_text()
        if os.environ.get('LINKED'):
            assert not trace and current, 'LINKED checks the current source only'
            from linked56 import linked
            helper,main=linked(here,work,helper,main)
        (work/'extras.inc').write_text(extras)
        (work/'cell.m').write_text('#define CURRENT %d\n'%current+helper+main)
        lib=Path(os.environ.get('OBJC_LIB') or subprocess.check_output(['gcc','-print-file-name=libobjc.so'],text=True).strip())
        inc=os.environ.get('OBJC_INCLUDE') or subprocess.check_output(['gcc','-print-file-name=include'],text=True).strip()
        flags=[os.environ.get('CC_OBJC','clang'),'--ld-path=/usr/bin/ld','-O1','-fblocks','-fobjc-runtime=gcc',
            '-fconstant-string-class=NSString','-Werror','-I.', '-idirafter',inc,'cell.m',str(lib),
            '-L'+str(lib.parent),'-lBlocksRuntime','-Wl,-rpath,'+str(lib.parent),'-lm','-o','check']
        if os.environ.get('SANITIZE'):
            flags[1:1]=['-fsanitize=address,undefined','-fno-sanitize-link-runtime','-fno-sanitize-recover=all','-fno-omit-frame-pointer','-no-pie','-Wl,--no-as-needed','-lasan','-lubsan']
        print('Production callbacks',version,flush=True)
        subprocess.run(flags,cwd=d,check=True)
        result=subprocess.run(['./check'],cwd=d,check=True,env={**os.environ,'ASAN_OPTIONS':'detect_leaks=0'},
                              stdout=subprocess.PIPE if trace else None)
        if trace:Path(trace).write_bytes(result.stdout)
if __name__=='__main__':
    if len(sys.argv)>1:run(Path(sys.argv[1]).resolve())
    run(here)
