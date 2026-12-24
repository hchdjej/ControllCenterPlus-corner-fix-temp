"""Replay the same seven opaque hosts under two release versions.
The analogue of IMG_2331 uses synthetic overlay signals and frame times.
No UIKit, GPU or device-performance inference. Pass a v56 source as argv[1].
"""
from pathlib import Path
import os,sys,subprocess,tempfile
from linked56 import linked
here=Path(__file__).resolve().parents[1]
def stripped(file):
    return '\n'.join(l for l in file.read_text().splitlines() if not l.startswith('#import')).replace('__weak ','').replace('__bridge ','').replace('p[@"ccbRadiusValue"]','nil')
def run(root):
    entry=(root/'Common/GlowEntry58.h').exists()
    new=(root/'Runtime/GlowOverlay.m').exists()
    ver=next(x[9:] for x in (root/'control').read_text().splitlines() if x.startswith('Version: '))
    print('Replaying',ver,flush=True)
    with tempfile.TemporaryDirectory() as tmp:
        stage=Path(tmp);(stage/'src').symlink_to(here)
        helper=(here/'Tests/GlowHosts45.m').read_text().split('int main(void)')[0]
        helper=helper.replace('static BOOL CCGAttach(', 'static CGFloat lastRadius;\nstatic BOOL CCGAttach(')
        helper=helper.replace('+ (instancetype)weakObjectsHashTable {return', '+ (instancetype)weakObjectsHashTable {tables++;return')
        helper=helper.replace('#include "logic.inc"',(here/'Tests/OneCell56.m').read_text().split('// EVENT STREAMS')[0]+'\n#include "logic.inc"')
        helper,_=linked(root,stage,helper,'')
        (stage/'logic.inc').write_text(stripped(root/'Runtime/ModuleGlow.m'))
        clip=stage/'clip.inc'
        clip.write_text(clip.read_text().replace('layer.opacity=(float)target;', 'alphaWrites++;layer.opacity=(float)target;').replace('old.crop.frame=b;', 'frameWrites++;old.crop.frame=b;'))
        driver=''
        if new:
            # GNU runtime uses lookup, unlike objc_msgSend on the device.
            driver=stripped(root/'Runtime/GlowOverlay.m')
            for obj,key in [('owner','activeSEL'),('owner','uuidSEL'),('state','progressSEL'),('state','interactiveSEL')]:
                driver=driver.replace('objc_msgSend)('+obj+','+key+')','objc_msg_lookup('+obj+','+key+'))('+obj+','+key+')')
            assert 'objc_msgSend' not in driver
        (stage/'driver.inc').write_text(driver)
        (stage/'replay.m').write_text('#define NEW %d\n#define ENTRY58 %d\nstatic int tables,frameWrites,alphaWrites;\n'%(new,entry)+helper+(here/'Tests/Overlay57.inc').read_text())
        lib=Path(os.environ.get('OBJC_LIB') or subprocess.check_output(['gcc','-print-file-name=libobjc.so'],text=True).strip())
        inc=os.environ.get('OBJC_INCLUDE') or subprocess.check_output(['gcc','-print-file-name=include'],text=True).strip()
        flags=[os.environ.get('CC_OBJC','clang'),'--ld-path=/usr/bin/ld','-O1','-fblocks','-fobjc-runtime=gcc','-fconstant-string-class=NSString','-Werror','-I.', '-idirafter',inc,'replay.m',str(lib),'-L'+str(lib.parent),'-lBlocksRuntime','-Wl,-rpath,'+str(lib.parent),'-lm','-o','replay']
        if os.getenv('SANITIZE'):
            flags[1:1]=['-fsanitize=address,undefined','-fno-sanitize-link-runtime','-fno-sanitize-recover=all','-fno-omit-frame-pointer','-no-pie','-Wl,--no-as-needed','-lasan','-lubsan']
        subprocess.run(flags,cwd=stage,check=True)
        env={**os.environ,'ASAN_OPTIONS':'detect_leaks=0'}
        if os.getenv('TRACE57_DIR'):
            env['TRACE57_PATH']=str(Path(os.environ['TRACE57_DIR']).resolve()/('trace'+ver.split('-')[-1]+'.csv'))
        if os.getenv('TRACE58_DIR'):
            env['TRACE58_PATH']=str(Path(os.environ['TRACE58_DIR']).resolve()/('trace'+ver.split('-')[-1]+'.csv'))
        subprocess.run(['./replay'],cwd=stage,check=True,env=env)
if __name__=='__main__':
    if len(sys.argv)>1: run(Path(sys.argv[1]).resolve())
    run(here)
