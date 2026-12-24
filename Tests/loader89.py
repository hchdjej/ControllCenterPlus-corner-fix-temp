"""Run the v89 worker loop with GNU Objective-C doubles, without UIKit or disk I/O."""
from pathlib import Path
import tempfile,os,subprocess as sp
src=Path('Common/ModuleGIF.m').read_text()
loop=src[src.index('                NSMutableDictionary<'):src.index('\n            }\n        });',src.index('                NSMutableDictionary<'))]
loop=loop.replace('@autoreleasepool','').replace('groups[job.token]=[NSMutableArray array];','[groups setObject:[NSMutableArray array] forKey:job.token];').replace('groups[job.token]','[groups objectForKey:job.token]').replace('groups[key]','[groups objectForKey:key]').replace('NSProcessInfo.processInfo.physicalMemory','(6ULL<<30)')
mock=Path('Tests/Tint35/mocks.h').read_text().split('#define NSArray NSMutableArray')[0]
code=r"""
#include "src/Common/ModuleGIFBudget.h"
#define NSArray NSMutableArray
@interface NSMutableDictionary<K,V>:NSObject { id keys[16],values[16]; }
@end
@implementation NSMutableDictionary
+(id)dictionary{return [self new];}
-(void)setObject:(id)v forKey:(id)k{for(int i=0;i<16;i++)if(keys[i]==k||!keys[i]){keys[i]=k;values[i]=v;return;}abort();}
-(id)objectForKey:(id)k{for(int i=0;i<16;i++)if(keys[i]==k)return values[i];return nil;}
-(void)removeObjectForKey:(id)k{[self setObject:nil forKey:k];}
-(NSUInteger)count{NSUInteger n=0;for(int i=0;i<16;i++)n+=!!values[i];return n;}
-(NSArray*)objectEnumerator{NSArray *a=[NSArray array];for(int i=0;i<16;i++)if(values[i])[a addObject:values[i]];return a;}
@end
@interface CCPModuleRead:NSObject{ @public NSString *key; BOOL stop,spare; }
@end
@implementation CCPModuleRead
-(NSString*)token{return key;}
-(BOOL)cancelled{return stop;}
-(BOOL)standby{return spare;}
@end
static int trace89[20],n,gifPressure;
static NSMutableDictionary *cache;
static CCPModuleRead *later;
@interface CCPModuleFrames:NSObject{ @public NSUInteger _storageBytes; _Atomic(bool) _speculative; }
@end
static void deliverGIF(NSArray *jobs,CCPModuleFrames *asset){
 trace89[n++]=asset?100+jobs.count:0;
}
@implementation CCPModuleFrames
+(id)readToken:(NSString*)key compact:(BOOL)c limit:(NSUInteger)limit{
 trace89[n++]=c?1:2;
 later->stop=YES;
 return c?nil:[self new];
}
+(id)visible114:(NSString*)key share:(NSUInteger)room {
 if (room<CCGIFMaxBytes) {
    id small=[self readToken:key compact:YES limit:room];
    if (small) return small;
 }
 return [self readToken:key compact:NO limit:CCGIFMaxBytes];
}
+(void)run:(NSArray*)batch{
"""
end=r"""
}
@end
int main(){
 for(gifPressure=0;gifPressure<=1;gifPressure++){
  n=0;cache=[NSMutableDictionary dictionary];
  NSString *cold=@"cold",*hot=@"hot",*skip=@"skip";
  [cache setObject:[CCPModuleFrames new] forKey:hot];
  NSArray *batch=[NSArray array];
  NSString *keys[]={cold,hot,cold,skip};
  for(int i=0;i<4;i++){later=[CCPModuleRead new];later->key=keys[i];[batch addObject:later];}
  [CCPModuleFrames run:batch];
  assert(n==3+gifPressure && trace89[0]==101 && trace89[n-2]==2 && trace89[n-1]==102);
  if(gifPressure)assert(trace89[1]==1);
 }
 puts("PASS live hit before disk, shared delivery, late cancellation, pressure fallback");
}
"""
def run(body):
 with tempfile.TemporaryDirectory() as d:
  root=Path(d)
  (root/'src').symlink_to(Path.cwd())
  f=root/'worker.m'
  f.write_text(mock+body)
  inc=os.getenv('OBJC_INCLUDE') or sp.check_output(['gcc','-print-file-name=include'],text=True).strip()
  lib=os.getenv('OBJC_LIB') or sp.check_output(['gcc','-print-file-name=libobjc.so'],text=True).strip()
  sp.run(['clang','--ld-path=/usr/bin/ld','-fobjc-runtime=gcc','-fconstant-string-class=NSString','-I'+inc,str(f),lib,'-lm','-Wl,-rpath,'+str(Path(lib).parent),'-o',str(root/'test')],check=True)
  sp.run([root/'test'],check=True)
if __name__=='__main__':
 run(code+loop+end)
