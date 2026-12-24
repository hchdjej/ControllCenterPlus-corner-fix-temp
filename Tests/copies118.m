// Linux stubs exercise the production hand-off functions, not AVFoundation.
#include "Tint35/mocks.h"
#include "src/Common/ConnectionVideo119.h"
#include "src/Common/VideoSplit113.h"
@interface NSString (Check)
-(BOOL)isEqual:(id)obj;
@end
@implementation NSString (Check)
-(BOOL)isEqual:(id)obj{return self==obj;}
@end
@interface CALayer (Mock118)
@property(nonatomic,assign) id contents,contentsGravity;
-(void)removeAllAnimations;
@end
@implementation CALayer (Mock118)
-(void)setContents:(id)x {assert(x);}
-(void)setContentsGravity:(id)x {}
-(id)contents{return nil;}
-(id)contentsGravity{return nil;}
-(void)removeAllAnimations{}
@end
@interface UIColor (Mock118)
+(UIColor *)blackColor;
@end
@implementation UIColor (Mock118)
+(UIColor *)blackColor{return [self new];}
@end
@interface NSThread:NSObject
+(BOOL)isMainThread;
@end
@implementation NSThread
+(BOOL)isMainThread{return YES;}
@end
typedef id CMSampleBufferRef,CGImageRef;
#define CGImageGetWidth(img) 1080
#define CGImageGetHeight(img) 1920
#define kCAGravityResizeAspectFill nil
#define AVLayerVideoGravityResizeAspectFill nil
enum { AVQueuedSampleBufferRenderingStatusFailed=2 };
@interface AVSampleBufferDisplayLayer:CALayer {
 BOOL ready,failed,sleep; id gravity; int state;
 @public id last; int frames;
}
+(AVSampleBufferDisplayLayer *)layer;
@property BOOL readyForMoreMediaData,requiresFlushToResumeDecoding,preventsDisplaySleepDuringVideoPlayback;
@property int status;
@property(assign) id videoGravity;
-(void)flush;
-(void)enqueueSampleBuffer:(id)x;
@end
@implementation AVSampleBufferDisplayLayer
@synthesize readyForMoreMediaData=ready,requiresFlushToResumeDecoding=failed,preventsDisplaySleepDuringVideoPlayback=sleep,videoGravity=gravity,status=state;
+(AVSampleBufferDisplayLayer *)layer {AVSampleBufferDisplayLayer *l=[self new];l.readyForMoreMediaData=YES;return l;}
-(void)flush {failed=NO;state=0;}
-(void)enqueueSampleBuffer:(id)x {assert(x && !failed && ready);last=x;frames++;}
@end
@interface CCVStream:NSObject {id prev,source;CCVMask mask;}
@property(assign) id connectionSample118,asset;
@property CCVMask sinks;
@end
@implementation CCVStream
@synthesize connectionSample118=prev,sinks=mask,asset=source;
@end
@interface CCVClip:NSObject {id image,url,source,frame,owner;BOOL bad;CGSize size;}
@property(assign) id thumbnail,movieURL,asset,landingFrame119,landingAsset119;
@property CGSize videoSize119;
@property BOOL failed;
@end
@implementation CCVClip
@synthesize thumbnail=image,movieURL=url,failed=bad;
@synthesize asset=source,landingFrame119=frame,landingAsset119=owner,videoSize119=size;
@end
static unsigned retained;
static void keepLanding119(void){retained++;}
static BOOL holdable119(id sample){return sample!=nil;}
static CGSize frameSize119(id sample){return sample?(CGSize){512,256}:(CGSize){0};}
static BOOL splitLayout118,splitVideo112,remoteVolume,memoryPressure,configured;
static CCVTransition flow;
static UIView *root;
static NSString *choice[CCVCount];
static CCVClip *clip;
static CCVStream *shared,*part;
static CCVClip *clipFor(NSString *key){return clip;}
static CCVStream *streamFor(NSString *key){return key==choice[1]?shared:part;}
#include "copies.inc"
int main(void){
    root=[UIView new];
    UIView *other=[UIView new],*panel=[UIView new],*peer=[UIView new];
    panel.window=peer.window=root.window;
    shared=[CCVStream new];part=[CCVStream new];
    shared.sinks=CCVBit(1);part.sinks=CCVBit(CCVSplit112);
    choice[1]=@"group";choice[CCVSplit112]=@"radio";
    clip=[CCVClip new];clip.thumbnail=@"poster";clip.movieURL=@"clip";clip.asset=@"track";
    shared.asset=part.asset=clip.asset;
    flow.phase=CCVPresented;configured=YES;
    CCVBeginConnection118(panel);
    assert(!CCVConnectionCopy118(panel,panel,-1));
    splitLayout118=YES;
    for(int run=0;run<300;run++){
        splitVideo112=run%2;
        id a=[NSObject new],b=[NSObject new],next=[NSObject new];
        deliverConnection118(shared,a);deliverConnection118(part,b);
        assert(CCVBeginConnection118(panel)==splitVideo112);
        assert(!CCVConnectionCopy118(panel,other,0));
        assert(CCVConnectionCopy118(panel,panel,-1));
        assert(CCVConnectionCopy118(panel,peer,0));
        CCVConnectionCopy *first=[connectionCopies118 at:0],*second=[connectionCopies118 at:1];
        assert(first.display->last==a && second.display->last==(splitVideo112?b:a));
        first.display.readyForMoreMediaData=NO;
        deliverConnection118(shared,next);
        assert(first.display->last==a && second.display->last==(splitVideo112?b:next));
        first.display.readyForMoreMediaData=YES;
        first.display.requiresFlushToResumeDecoding=YES;
        deliverConnection118(shared,next);
        assert(first.display->last==next && !first.display.requiresFlushToResumeDecoding);
        CCVEndConnection118(other);
        assert(connectionCopies118.count==2);
        CCVEndConnection118(panel);
        assert(!connectionCopies118 && !panel.layer->children && !peer.layer->children);
        deliverConnection118(shared,a);assert(first.display->last==next);
    }
    assert(retained>0);
    splitVideo112=YES;
    id saved=clip.landingFrame119;
    assert(saved);
    part.connectionSample118=nil;
    CCVStream *reader=part;part=nil;
    CCVBeginConnection118(panel);
    CALayer *back=CCVConnectionCopy118(panel,peer,0);
    CCVConnectionCopy *returning=connectionCopies118.lastObject;
    assert(returning.display->last==saved && back.bounds.size.width==512 && back.bounds.size.height==256);
    CCVEndConnection118(panel);
    clip.asset=@"other clip";
    CCVBeginConnection118(panel);
    back=CCVConnectionCopy118(panel,peer,0);
    returning=connectionCopies118.lastObject;
    assert(!returning.display->last && back.bounds.size.width==1080 && back.bounds.size.height==1920);
    CCVEndConnection118(panel);
    clip.movieURL=nil;
    CCVBeginConnection118(panel);
    back=CCVConnectionCopy118(panel,peer,0);
    assert(fabs(back.opacity-.84)<1e-6);
    CCVEndConnection118(panel);
    clip.movieURL=@"clip";part=reader;
    clip.videoSize119=(CGSize){256,256};
    CCVBeginConnection118(panel);
    back=CCVConnectionCopy118(panel,peer,0);
    assert(back.bounds.size.width==256 && back.bounds.size.height==256);
    CCVEndConnection118(panel);
    memoryPressure=YES;deliverConnection118(shared,@"stop");
    CCVBeginConnection118(panel);
    assert(CCVConnectionCopy118(panel,panel,-1) && !shared.connectionSample118);
    CCVConnectionCopy *only=connectionCopies118.lastObject;
    assert(!only.display);
    CCVEndConnection118(nil);
    puts("PASS 118: 300 media hand-offs, shared and separate frames, wrong window, busy renderer, pressure and interruption");
}
