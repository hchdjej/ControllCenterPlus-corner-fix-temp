// GNU Objective-C harness for video_master43.py. Simulate the settings store,
// the two app processes and the serial cache queue with in-memory objects.
#include "src/Tests/Tint35/mocks.h"
#include "src/Common/VideoTransition.h"
#include "src/Common/VideoPlan.h"
typedef long NSInteger;
#define CCMaster @"ccbMasterEnabled"
#define CCVolumePreferTile @"ccbVideoVolumePreferTile"
static NSNumber *flags[2];
static NSString *keys[CCVCount], *assets[CCVCount];
static NSString *CCVKey(int i,BOOL toggle){assert(toggle);return keys[i];}
@interface NSString (Asset)
-(BOOL)isEqual:(id)value;
@end
@implementation NSString (Asset)
-(BOOL)isEqual:(id)value{return self==value;}
@end
@interface NSDictionary:NSObject {
 @public int master,video,prefer;
 unsigned selected,available;
}
-(NSNumber *)objectForKey:(NSString *)key;
@end
@implementation NSDictionary
-(NSNumber *)objectForKey:(NSString *)key{
 for(int i=0;i<CCVCount;i++)if(key==keys[i])return flags[(selected>>i)&1];
 if(!strcmp(key.UTF8String,"ccbMasterEnabled"))return flags[master];
 if(!strcmp(key.UTF8String,"ccbVideoMasterEnabled"))return video<0?nil:flags[video];
 if(!strcmp(key.UTF8String,"ccbVideoVolumePreferTile"))return flags[prefer];
 abort();
}
@end
static NSString *CCVSelection(NSDictionary *p,int i){
 assert(p);return ((p->available>>i)&1)?assets[i]:nil;
}
@interface NSMutableSet:NSObject { unsigned items; }
+(id)set;
-(NSUInteger)count;
-(void)addObject:(id)item;
-(void)removeAllObjects;
-(BOOL)containsObject:(id)item;
-(void)removeObject:(id)item;
@end
static unsigned bitFor(id item){
 for(int i=0;i<CCVCount;i++)if(assets[i]==item)return 1u<<i;
 abort();
}
@implementation NSMutableSet
+(id)set{static id set;if(!set)set=[self new];[set removeAllObjects];return set;}
-(NSUInteger)count{return __builtin_popcount(items);}
-(void)addObject:(id)item{items|=bitFor(item);}
-(void)removeAllObjects{items=0;}
-(BOOL)containsObject:(id)item{return !!(items&bitFor(item));}
-(void)removeObject:(id)item{items&=~bitFor(item);}
@end
static unsigned cancellations,clears,grants;
@interface Export:NSObject
-(void)cancelExport;
@end
@implementation Export
-(void)cancelExport{cancellations++;}
@end
static Export *activeExport;
static NSMutableSet *waiting,*volumeTracks,*clips,*contents,*identifiers;
static NSString *working,*choice[CCVCount];
static BOOL cancelRequested,remoteVolume,preferVolumeTile,configured,hasModules;
static int expandedSlot,pullStart;
static uint16_t sourceBit[CCVCount];
static id levelSliders[2],moduleContents[CCVCount],expandedOwner,expandedContent,orientationButton;
static CCVTransition flow={.phase=CCVPresented};
static struct {BOOL held;} volumeExit;
typedef int CCPanelStatus;
static CCPanelStatus health;
enum {CCVNoResult};
static void slotResult(int i,int c){}
static void beginPanel(void){}
static void CCPanelWrite(int h){}
static void CCVRecognitionRefresh(void){}
static void releaseVolumeExit(BOOL returning){}
static void resetVolumeRoute(void){}
static void invalidateFocus(void){}
static void installVolumeBridge(void){grants=1;}
static void publishVolume(unsigned state){grants=state;}
static void finishHidden(void){}
static void clearAll(void){clears++;}
#include "master.inc"
static void check(NSDictionary *p,unsigned expected){
 uint64_t epoch=atomic_load(&mediaEpoch);
 unsigned before=clears;
 BOOL live=configured;
 configure(p);
 assert(!!configured==!!expected);
 assert(!!hasModules==!!(expected&~1u));
 if(live && !expected)assert(clears==before+1);
 assert(atomic_load(&mediaEpoch)==epoch+(clears-before));
 if(expected)assert(clears==before);
 if(!expected)assert(!grants);
 for(int i=0;i<CCVCount;i++){
    if((expected>>i)&1){
        assert(choice[i]==assets[i]);
        assert(sourceBit[i]==(1u<<__builtin_ctz(bitFor(assets[i])&expected)));
    }else assert(!choice[i] && !sourceBit[i]);
 }
}
int main(void){
 for(int i=0;i<2;i++) flags[i]=[NSNumber numberWithFloat:i];
 for(int i=0;i<CCVCount;i++){keys[i]=[NSString new];assets[i]=[NSString new];}
 waiting=[NSMutableSet new];activeExport=[Export new];
 NSDictionary *p=[NSDictionary new];unsigned all=(1u<<CCVCount)-1;
 p->master=1;p->prefer=1;p->selected=p->available=all;
 for(int service=0;service<=1;service++){
    remoteVolume=service;
    p->video=-1;check(p,0);check(nil,0);
    for(unsigned mask=0;mask<=all;mask++){
        p->selected=mask;unsigned want=service?(mask&8):mask;
        p->video=1;check(p,want);assert(preferVolumeTile==!service);
        p->video=0;check(p,0);assert(!preferVolumeTile);
        p->video=1;check(p,want);
        p->master=0;check(p,0);p->master=1;
        assert(p->selected==mask && p->available==all && p->prefer==1);
    }
    p->available=all^9;check(p,service?0:all^9);p->available=all;check(nil,0);
 }
 puts("PASS all 32768 slot masks in both process models, OFF/ON, root OFF, missing master and unavailable assets");
 remoteVolume=NO;p->video=1;
 assets[3]=assets[0];check(p,all);assert(sourceBit[3]==1);
 prepareTiles(p);assert(waiting.count==14);
 working=assets[3];prepareTiles(p);assert(!cancelRequested && waiting.count==13);
 p->video=0;check(p,0);prepareTiles(p);prepareTiles(p);
 assert(cancelRequested && cancellations==1 && waiting.count==0);
 p->video=1;prepareTiles(p);assert(waiting.count==14 && [waiting containsObject:working]);
 working=nil;cancelRequested=NO;p->master=0;prepareTiles(p);assert(waiting.count==0);
 p->master=1;check(p,all);prepareTiles(p);assert(waiting.count==14);
 puts("PASS shared background/volume, cancel once, empty queue when disabled, retry after rapid re-enable");
}
