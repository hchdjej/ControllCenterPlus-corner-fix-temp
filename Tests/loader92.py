"""Exercise the release loader, separating worker execution from UI delivery.
Real cache budget and grouping logic, simulated disk, no UIKit required.
"""
from loader89 import src,code,loop,run
base=code[:code.index('static void deliverGIF')]
base=base.replace('BOOL stop,spare; }', '''BOOL stop,spare; id held; }
@property(assign) id result;
@property(assign) BOOL cancelled;
-(void)cancel;''')
cancel=src[src.index('- (void)cancel {'):src.index('@end',src.index('- (void)cancel {'))]
base=base.replace('-(BOOL)cancelled{return stop;}','@synthesize result=held,cancelled=stop;\n'+cancel)
base=base.replace('static int trace89[20],n,gifPressure;','static int gifPressure;')
base=base.replace('static CCPModuleRead *later;', '')
deliver=src[src.index('static void deliverGIF('):src.index('static _Atomic(bool) gifPressure;')]
deliver=deliver.replace('dispatch_async(dispatch_get_main_queue(),^{','''pending[nPending++]=jobs;
}
static void onMain(NSArray *jobs) {''').replace('    });','').replace('job.done(value);','received[cnt++]=value;')
driver=r'''
static NSArray *pending[32];
static CCPModuleFrames *received[32];
static NSString *keys[32];
static int cnt,nPending,reads,mode[32],pressureInRead;
static CCPModuleRead *cancelInRead;
static NSUInteger costs[32],sizes[32];
static NSString *special;
static size_t payload=16u<<20;
''' + deliver + r'''
@implementation CCPModuleFrames
+(id)readToken:(NSString*)key compact:(BOOL)c limit:(NSUInteger)limit {
  assert(reads<32);
  keys[reads]=key;mode[reads]=c;costs[reads]=limit;
  NSUInteger size=key==special?payload/2:payload;
  if (c && size>limit) size=limit; // simulate a fitted, valid atlas
  sizes[reads++]=size;
  if(cancelInRead) [cancelInRead cancel];
  if(pressureInRead) gifPressure=YES;
  if(size>limit) return nil;
  CCPModuleFrames *asset=[self new];asset->_storageBytes=size;
  return asset;
}
+(id)visible114:(NSString*)key share:(NSUInteger)room {
 return [self readToken:key compact:room<payload limit:room];
}
+(void)run:(NSArray*)batch{
''' + loop + r'''
}
@end
static NSArray *batch;
static void reset(void){
 cache=[NSMutableDictionary dictionary];
 cnt=nPending=reads=pressureInRead=gifPressure=0;
 batch=[NSArray array];cancelInRead=nil;special=nil;
}
static CCPModuleRead *add(NSString *key,BOOL standby){
 CCPModuleRead *r=[CCPModuleRead new];
 r->key=key;r->spare=standby;
 [batch addObject:r];
 return r;
}
static CCPModuleFrames *held(NSString *key,size_t bytes,BOOL standby){
 CCPModuleFrames *asset=[CCPModuleFrames new];
 asset->_storageBytes=bytes;asset->_speculative=standby;
 [cache setObject:asset forKey:key];
 return asset;
}
static void deliver(void) {
 for(int i=0;i<nPending;i++)onMain(pending[i]);
}
int main(void) {
 for(int spacious=0;spacious<2;spacious++) {
    size_t max=CCGIFLiveBudget(spacious);
    assert(max==((spacious?112u:72u)<<20));
    for(size_t n=0;n<=max+1048576;n+=4096) {
      size_t room=CCGIFSpareRoom(n,spacious);
      assert(room==(n+CCGIFMaxBytes<max?max-n-CCGIFMaxBytes:0));
      assert(CCGIFPreferCompact(n,spacious)==(n>=max));
    }
    assert(!CCGIFSpareRoom(SIZE_MAX,spacious));
    // Payload model only. File mapping length is not resident memory.
    CCPMArtHeader h=CCGIFSharpInput(64,512,spacious);
    size_t full=CCGIFLength(h),small=CCGIFLength(CCGIFCompactPlan(h));
    for(unsigned visible=2;visible<=8;visible+=6) {
      size_t used=0;
      for(unsigned i=0;i<visible;i++) used+=CCGIFPreferCompact(used,spacious)?small:full;
      size_t old=used,now=used;
      for(unsigned i=0;i<2;i++) {
        old+=CCGIFPreferCompact(old,spacious)?small:full;
        if(CCGIFSpareRoom(now,spacious)>=full)now+=full;
      }
      if(visible==2) assert(now==old && now==4*full);
      else assert(old-now==2*small && now==used);
      printf("Mode %d, %u visible + two standby, 64 frames, 512 px. Payload MiB %.2f -> %.2f.\n",
             spacious,visible,old/1048576.,now/1048576.);
    }
 }
 NSString *a=@"a",*b=@"b",*c=@"c",*d=@"d";
 reset();
 CCPModuleRead *r=add(a,YES),*s=add(b,YES),*t=add(c,NO),*u=add(b,NO);
 [CCPModuleFrames run:batch];
 // A visible subscriber promotes the entire group. One read per unique token.
 assert(reads==3&&keys[0]==b&&keys[1]==c&&keys[2]==a);
 assert(s.result && s.result==u.result && t.result && r.result);
 assert(costs[0]==CCGIFMaxBytes && costs[2]==CCGIFSpareRoom(payload*2,true));
 assert(((CCPModuleFrames*)r.result)->_speculative);
 assert(!((CCPModuleFrames*)s.result)->_speculative);
 [t cancel];[s cancel];
 assert(!s.result && !t.result && u.result && r.result);
 deliver();
 assert(cnt==2 && received[0] && received[1] && !r.result && !u.result);
 reset();
 held(d,80u<<20,NO);
 r=add(a,YES);s=add(b,YES);special=b;
 [CCPModuleFrames run:batch];
 assert(reads==2 && !r.result && s.result && !mode[0] && !mode[1]);
 assert(costs[0]<payload && costs[0]>=payload/2);
 deliver();assert(cnt==2 && !received[0] && received[1]);
 reset();
 held(d,100u<<20,NO);
 add(a,YES);
 [CCPModuleFrames run:batch];deliver();
 assert(!reads && cnt==1 && !received[0]);
 reset();
 held(d,100u<<20,NO);held(a,16u<<20,YES);
 add(c,NO);
 [CCPModuleFrames run:batch];deliver();
 assert(reads==1 && mode[0] && costs[0]==(12u<<20) && cnt==1 && received[0]);
 reset();
 held(d,100u<<20,NO);
 CCPModuleFrames *prior=held(a,16u<<20,YES);
 add(a,NO);add(c,NO);
 [CCPModuleFrames run:batch];deliver();
 assert(reads==1 && mode[0] && cnt==2 && received[0]==prior && !prior->_speculative);
 reset();
 gifPressure=1;add(a,YES);add(c,NO);
 [CCPModuleFrames run:batch];deliver();
 assert(reads==1 && keys[0]==c && mode[0] && cnt==2 && received[0] && !received[1]);
 reset();
 pressureInRead=1;add(a,YES);
 [CCPModuleFrames run:batch];deliver();
 assert(reads==1 && cnt==1 && !received[0] && !cache.count);
 reset();
 cancelInRead=add(a,NO);
 [CCPModuleFrames run:batch];deliver();
 assert(reads==1 && !cnt && !cache.count && !cancelInRead.result);
 reset();
 r=add(a,NO);
 [CCPModuleFrames run:batch];
 assert(r.result && nPending==1);
 [r cancel];
 assert(!r.result);
 deliver();assert(!cnt);
 puts("PASS GIF reserve budget, visible priority, no standby downgrade, coalesced reads, pressure and cancellation before UI delivery.");
}
'''
run(base+driver)
