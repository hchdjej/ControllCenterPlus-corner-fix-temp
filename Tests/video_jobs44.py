"""Compile the worker-side guards around poster, asset and tile loads.
Hold work until after the cache is cleared, count calls into mock decoders.
Pass another source root to compare an older release. No iPhone I/O.
"""
import os,sys,subprocess,tempfile
from pathlib import Path
root=Path(sys.argv[1] if len(sys.argv)>1 else Path(__file__).resolve().parents[1])
s=(root/'Runtime/VideoBackdrop.m').read_text()
def between(start,end,block=s):
    i=block.index(start)+len(start)
    return block[i:block.index(end,i)]
# Use the actual preflight and poster code, substituting a plain C URL and
# decoder. File metadata and publishing on the main queue are outside this test.
prepare=between('    dispatch_block_t load=^{','    if (large) dispatch_async(panelQueue,load);')
poster=between('@autoreleasepool {','NSURL *url=CCVURL(',prepare).replace('NSURL *','int ').replace('@"','"')
large=between('            if (large && thumb) {','                if (full) dispatch_async',prepare)
asset=between('dispatch_get_global_queue(QOS_CLASS_USER_INITIATED,0):mediaQueue,^{','AVURLAsset *asset=')
tile=between('dispatch_async(mediaQueue,^{','NSURL *file=CCVTileURL(CCVDirectory(key))',s[s.index('static void reloadTiles(void) {'):])
legacy='static void discardClips(void)' not in s
if legacy:
    assert 'clearAll();[clips removeAllObjects]' in s
    reset='static uint64_t mediaEpoch; static void discardClips(void){}'
else:
    reset=between('static NSMutableDictionary<NSString *,CCVClip *> *clips;','static void prepareAsset(').replace('[clips removeAllObjects];','')
    assert 'clearAll();discardClips();' in s
    assert s.count('uint64_t epoch=atomic_load(&mediaEpoch);')==3
prefix=r"""
#include <stdint.h>
#include <stdio.h>
#include <stdbool.h>
#include <stdatomic.h>
#include <assert.h>
typedef int id;
#define nil 0
#define CCVURL(dir,name) (1)
#define posterEdge 768
static int calls, metadata, proxies;
static bool interrupt;
"""
code=prefix+reset+"""
static int CCVDecodeImage(int url,int edge) {
    calls++;
    if (interrupt && edge==360) discardClips();
    return 1;
}
static void runPoster(uint64_t epoch,bool large,bool full) {
"""+poster+" if (large && thumb) {"+large+"""(void)full;}
}
static void runAsset(uint64_t epoch) {"""+asset+""" metadata++; }
static void runTile(uint64_t epoch) {"""+tile+""" proxies++; }
"""+r"""
int main(void) {
    uint64_t old=atomic_load(&mediaEpoch);
    discardClips();
    for(int i=0;i<15;i++)runPoster(old,i==0,i==3);
    for(int i=0;i<4;i++)runAsset(old);
    for(int i=0;i<14;i++)runTile(old);
    printf("Stale jobs reaching mock I/O: image=%d metadata=%d proxy=%d\n",calls,metadata,proxies);
    int stale=calls+metadata+proxies;
    calls=metadata=proxies=0;
    interrupt=true; runPoster(atomic_load(&mediaEpoch),true,false); interrupt=false;
    printf("Stop during thumbnail: decode calls including the in-flight one=%d\n",calls);
    int mid=calls;
    calls=0;
    for(unsigned j=0;j<10000;j++){
        uint64_t current=atomic_load(&mediaEpoch);
        runPoster(current,true,false);runAsset(current);runTile(current);
        old=current;discardClips();
        if(!LEGACY){runPoster(old,true,false);runAsset(old);runTile(old);}
    }
    assert(calls==20000 && metadata==10000 && proxies==10000);
    if(LEGACY)assert(stale==34 && mid==2);
    else assert(stale==0 && mid==1);
    puts("PASS 10000 valid loading cycles. Mock I/O counts, not on-device measurements.");
}
"""
with tempfile.TemporaryDirectory() as t:
    binary=Path(t)/'jobs'
    subprocess.run([os.environ.get('CC_FOR_BUILD','cc'),'-std=c11','-O1','-fsanitize=address,undefined',
        '-fno-sanitize-recover=all','-no-pie','-DLEGACY='+str(int(legacy)),'-xc','-','-o',str(binary)],
        check=True,input=code,text=True,env={**os.environ,'PATH':os.defpath+':'+os.environ['PATH']})
    subprocess.run([binary],check=True,env={**os.environ,'ASAN_OPTIONS':'detect_leaks=0'})
