"""Extract the release code into a GNU-runtime harness. Replace the property
synthesis and dictionary lookup syntax that require Apple's modern ABI."""
from pathlib import Path
s=Path("src/Runtime/VideoBackdrop.m").read_text()
s=s[s.index("@interface CCVConnectionCopy"):s.index("static NSMutableArray<CCVSurface *> *moreActivities")]
s=s.replace('@interface CCVConnectionCopy : NSObject','@interface CCVConnectionCopy : NSObject { CALayer *a; AVSampleBufferDisplayLayer *b; NSString *c; int d; }')
s=s.replace('@implementation CCVConnectionCopy','@implementation CCVConnectionCopy\n@synthesize base=a,display=b,key=c,slot=d;')
s=s.replace('nonatomic,strong','nonatomic,assign').replace('nonatomic,copy','nonatomic,assign').replace('__weak ','').replace('__bridge ','')
s=s.replace('clips[key]','clipFor(key)').replace('streams[key]','streamFor(key)').replace('streams[copy.key]','streamFor(copy.key)')
Path('copies.inc').write_text(s)
