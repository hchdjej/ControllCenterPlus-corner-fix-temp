// Use the actual begin/release and park handling. The transport here
// is a local variable instead of Darwin notify; there is no real iOS IPC.
@interface CCVSurface:NSObject {UIView *owner,*layer;CCPVolumeFace *front;}
@property(assign) UIView *host,*base;
@property(assign) CCPVolumeFace *volumeFace;
@end
@implementation CCVSurface
@synthesize host=owner,base=layer,volumeFace=front;
@end
static CCVSurface *surfaces[CCVCount];
static CCVTransition flow;
static CCVVolumeDismiss volumeExit;
static BOOL remoteVolume,nativeSheet,busy,allowTile,retryTile;
static int expandedSlot,scheduled;
static unsigned lastPublished,peerState;
static uint64_t routeTicket;
static id choice[CCVCount];
static UIView *root,*levelSliders[2],*heldVolume;
static void publishVolume(unsigned value){lastPublished=value;}
static void schedule(void){++scheduled;}
static void finishHidden(void){flow.phase=CCVHidden;}
#include "bridgeProduction.inc"
static void bridge38(void) {
    UIView *track=[UIView new],*bright=[UIView new];
    CCPVolumeFace *f=[[CCPVolumeFace alloc] initWithFrame:CGRectMake(0,0,154,70)];
    [track add:f];f->_amount=[CALayer new];f->_track=track;f->simulatedLevel=.51;
    hasCA=hasDIY=NO;theme=[NSObject new];[f updateLevel];
    levelSliders[0]=bright;levelSliders[1]=track;
    flow.phase=CCVPresented;choice[3]=@"selected";
    CCVSurface *surface=[CCVSurface new];
    surface.host=track;surface.base=track;surface.volumeFace=f;
    for(int remote=0;remote<=2;remote++) for(int back=0;back<2;back++) {
        surfaces[3]=remote?nil:surface;
        remoteVolume=NO;lastPublished=remote;
        beginVolumeExit();beginVolumeExit();
        assert(volumeExit.held && !heldForTest(bright) && heldForTest(track));
        assert(lastPublished==(remote?CCVRemoteParked:0));
        CCVVolumeDismiss owner=volumeExit;
        if(remote){
            volumeExit=(CCVVolumeDismiss){0};heldVolume=nil;
            remoteVolume=YES;peerState=lastPublished;root=track;surfaces[3]=surface;
            processPark();processPark();
            assert(volumeExit.held && heldForTest(track) && !heldForTest(bright));
        }
        assert(f->_holdPresentation);
        f->simulatedLevel=.45;[f updateLevel];assert(f->_lastLevel==.51);
        f->simulatedLevel=.51;
        releaseVolumeExit(back);assert(!volumeExit.held && !f->_holdPresentation);
        if(remote){
            remoteVolume=NO;surfaces[3]=nil;volumeExit=owner;
            releaseVolumeExit(back);
        }
        assert(!volumeExit.held && lastPublished==(back?remote:0));
    }
    surfaces[3]=surface;
    nativeSheet=YES;beginVolumeExit();assert(!volumeExit.held);nativeSheet=NO;
    choice[3]=nil;beginVolumeExit();assert(!volumeExit.held);
    puts("PASS local, remote poster and remote movie park, cancellation, close, duplicate signals, brightness isolation and expanded exclusion");
}
