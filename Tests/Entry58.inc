// Shared event sequences for the 57/58 driver. No synthetic timeouts
// fire until expire() is called. The visible outer control and inner
// decoration are kept separate, just as they are in the real hierarchy.
static int pullEvents;
static void touch58(UIViewController *who,int action,double y) {
#if ENTRY58
    CGPoint l={11,22},delta={0,y},v={0,350};
    CCPPullMethod method=action==0?pullBegin:action==1?pullMove:pullCancel;
    method(who,NULL,l,delta,v);
    assert(++pullEvents==forwardedPull);
#endif
}
static double alpha58(void) {
    assert(count==7 && !depth);
    double a=-1;
    for(int j=0;j<7;j++) {
        CCPInnerGlow *x=leaves[j].owner;
        assert(x && x.crop.superlayer==leaves[j].layer && leaves[j].layer->children==1);
        double b=x.crop.hidden?0:x.crop.opacity;
        assert(isfinite(b) && b>=0 && b<=1 && (j==0 || a==b));
        a=b;
    }
    return a;
}
static void open58(BOOL delayed) {
    alive=YES;
    begin57(YES,YES);
    CCPGlowPrepareDriver(o);
    CCPGlowOpening(o,YES,0);
#if ENTRY58
    if (!delayed) {
        int old=unitCalls;
        CCPGlowFirstLayout(other);
        assert(old==unitCalls);
        CCPGlowFirstLayout(o);
        assert(unitCalls==old+1 && count==7);
        CCPGlowFirstLayout(o);
        flush();
        assert(unitCalls==old+1);
    }
#endif
    flush();
}
static int traceEntry58(const char *path);
#if ENTRY58
static int edge58Checks,edge58Fails;
static void verify58(BOOL bright,int line) {
    edge58Checks++;
    double a=alpha58();
    if(a!=(bright?1.:0.)){
        if(edge58Fails<16)fprintf(stderr,"Check %d expects %d, got %.4f\n",line,bright,a);
        ++edge58Fails;
    }
}
#define CHECK58(lit) verify58(lit,__LINE__)
static void gestureOnly58(void) {
    // An OS build can expose the gesture but lack compatible private
    // begin/end selectors. Keep the existing gesture path independent.
    startInOriginal=startOutOriginal=NULL;stateOriginal=NULL;
    finishOriginal=NULL;finishSuccessOriginal=NULL;hasEnd=NO;
    pullCancelOriginal=pullMoveOriginal=pullBeginOriginal=NULL;
    gestureOnly=YES;
    CCPGlowInstallDriver("CCUIModularControlCenterOverlayViewController");
    assert(!hasEnd && !stateOriginal && !startInOriginal && !startOutOriginal);
    assert(pullBeginOriginal && pullMoveOriginal && pullCancelOriginal);
    for(int i=0;i<35;i++) {
        style=i%7;width=1+i/7;
        alive=YES;will57();CHECK58(NO);
        touch58(o,1,3);CHECK58(YES);touch58(o,2,0);CHECK58(NO);
        did57(NO);CHECK58(NO);hide57();
        alive=YES;will57();touch58(o,0,1);CHECK58(YES);did57(NO);CHECK58(YES);
        CCPGlowClosing(o);CHECK58(NO);hide57();
    }
    gestureOnly=NO;
    CCPGlowInstallDriver("CCUIModularControlCenterOverlayViewController");
    assert(hasEnd && stateOriginal && startInOriginal && startOutOriginal);
}
static void mixed58(void) {
    // Each fresh pull has seven small controls plus five larger surfaces,
    // three slices of one group and, on alternate trials, six split buttons.
    for(int k=0;k<5;k++) {
        UIView *tile=make(CCUIContentModuleContainerView.class,grid,k<2?3:2,k<2?2:1);
        make(CCUIContentModuleContentContainerView.class,tile,k<2?3:2,k<2?2:1);
    }
    for(int k=0;k<3;k++) {
        group[k]=make(CCUIContentModuleContainerView.class,grid,2,1);
        group[k].layer.bounds=CGRectMake(0,0,172,88);
    }
    splitTile=make(CCUIContentModuleContainerView.class,grid,4,2);
    parts=[NSArray array];
    for(int k=0;k<6;k++){
        UIView *v=make(CCPConnectionTile.class,splitTile,1+k%2,1);v.accessibilityTraits=k;
        [parts addObject:v];
    }
    int lit=0,off=0,rounds=0,stops=0;
    for(style=0;style<7;style++)for(width=1;width<=5;width++)
    for(int rec=0;rec<2;rec++)for(int split=0;split<2;split++){
        splitTile.hidden=!split;int expected=split?21:15;
        alive=YES;begin57(YES,YES);CCPGlowPrepareDriver(o);CCPGlowOpening(o,YES,0);
        touch58(o,0,.25);CCPGlowFirstLayout(o);flush();
        assert(count==expected && mounted.count==expected);
        for(UIView *v in mounted) {
            CCPInnerGlow *x=v.owner;
            assert(x && x.crop.opacity==1 && !x.crop.hidden && !x.hasFade);lit++;
        }
        int base=builds, writes=alphaWrites, reads=unitCalls;
        for(int f=1;f<=120;f++) {
            readState(f/120.,YES);touch58(o,1,f*2.);
            if(f==15)CCPGlowCapture(rec);
            if(f==51)CCPGlowCapture(!rec);
            if(f==70)CCPGlowThermal(YES);
            if(f==100)CCPGlowThermal(NO);
        }
        assert(reads==unitCalls && builds==base && writes==alphaWrites);
        if(split) {did57(NO);finish57();begin57(NO,YES);readState(.21,YES);}
        else touch58(o,2,0);
        for(UIView *v in mounted){
            CCPInnerGlow *x=v.owner;
            assert(x && !x.crop.opacity && x.crop.hidden && !x.hasFade);off++;
        }
        hide57();rounds++;
        // Runtime disabled. No active observers or layers during the swipe.
        on=NO;alive=YES;begin57(YES,YES);will57();touch58(o,0,42);
        for(int f=0;f<120;f++) {
            touch58(o,1,43+f);readState(.7,YES);CCPGlowFirstLayout(o);
            assert(!watching && !count && !listening && !job);stops++;
        }
        hide57();on=YES;
    }
    printf("PASS %d mixed grids, %d immediately bright mounts, %d immediate hides, no extra scans or opacity writes during 120-step pulls, %d inactive samples.\n",rounds,lit,off,stops);
}

static void edge58(void) {
    for(int sample=0;sample<35;sample++){
        style=sample/5;width=1+sample%5;
        // The first real translation arrives before any matching end or
        // appearance callback. A delayed target may follow the cancellation.
        open58(NO);touch58(o,0,3);CHECK58(YES);
        touch58(other,2,0);CHECK58(YES);
        touch58(o,1,0);CHECK58(NO);readState(1,YES);CHECK58(NO);
        touch58(o,1,9);CHECK58(YES);
        touch58(o,2,0);CHECK58(NO);readState(.93,YES);readState(1,NO);
        finish57();did57(NO);CHECK58(NO);hide57();
        // A fast swipe can jump from the first fractional sample to a
        // clamped endpoint, even on builds without gesture methods.
        open58(NO);readState(.08,YES);readState(1,YES);CHECK58(YES);
        readState(0,YES);CHECK58(NO);readState(1,YES);CHECK58(NO);
        readState(.62,YES);CHECK58(YES);hide57();
        // A fast pull with one 1 and one 0, then a very late end.
        open58(NO);touch58(o,0,18);readState(1,YES);CHECK58(YES);
        readState(0,NO);CHECK58(NO);finish57();CHECK58(NO);hide57();
        // User starts pulling up without an explicit start-out event.
        open58(NO);touch58(o,0,1);readState(.44,YES);readState(.91,YES);
        readState(.90,YES);CHECK58(YES);readState(.22,YES);CHECK58(NO);
        readState(.12,YES);CHECK58(NO);readState(.61,YES);CHECK58(YES);
        touch58(o,2,0);CHECK58(NO);hide57();
        // Native gesture already started when the controller registers.
        open58(NO);touch58(o,1,8);CHECK58(YES);touch58(o,2,0);CHECK58(NO);
        touch58(o,1,99);CHECK58(NO);hide57();
        // An early begin and a nested presentation on the same controller.
        alive=YES;will57();touch58(o,0,7);CHECK58(YES);
        begin57(YES,YES);CHECK58(YES);readState(.03,YES);CHECK58(YES);
        touch58(o,1,0);CHECK58(NO);touch58(o,2,0);hide57();
        // A queued mount should start at full strength and never fade in
        // twice. A layout re-entry or a stray gesture after close is inert.
        alive=YES;begin57(YES,YES);touch58(o,0,20);will57();CHECK58(YES);
        CCPGlowSheet(o,YES);CHECK58(NO);CCPGlowSheet(o,NO);CHECK58(YES);
        CCPGlowClosing(o);touch58(o,1,30);CHECK58(NO);hide57();
        touch58(o,1,90);touch58(o,2,0);assert(!count && !job && !listening);
        // Failure without a cancel, and an unrelated completion.
        open58(YES);touch58(o,0,36);CHECK58(YES);
        finishSuccessOriginal=endedOK;
        finishSuccess(other,NULL,[NSObject new],NO);CHECK58(YES);
        finishSuccess(o,NULL,identifier,NO);CHECK58(NO);
        touch58(o,1,55);CHECK58(NO);expire();hide57();
        // No optional state selector. Legacy progress can drive the gate.
        stateOriginal=NULL;
        open58(YES);CHECK58(NO);CCPGlowProgress(o,.95);CHECK58(YES);
        CCPGlowClosing(o);CHECK58(NO);hide57();
        open58(YES);touch58(o,0,10);CHECK58(YES);
        begin57(NO,YES);CHECK58(NO);hide57();stateOriginal=forwarded;
        // Repeated noninteractive targets do not overwrite the previous close.
        open58(YES);touch58(o,0,42);did57(NO);CHECK58(YES);
        begin57(NO,NO);readState(0,NO);CHECK58(NO);touch58(o,1,99);
        readState(1,NO);expire();CHECK58(NO);hide57();
    }
    gestureOnly58();
    printf("Entry interruption checks %d/%d, forwarded gesture callbacks %d/%d.\n",edge58Checks-edge58Fails,edge58Checks,forwardedPull,pullEvents);
    fflush(stdout);assert(!edge58Fails && !later && !job && !count && !depth);
}
#endif

static int testEntry58(void) {
    const double pts[]={
#include "src/Tests/times58.inc"
    };
    assert(sizeof(pts)/sizeof(double)==806);
    int starts=0,late=0,holds=0,missing=0,closed=0,ghosts=0,rebuilds=0,pulses=0,duplicateWrites=0;
    for(style=0;style<7;style++)for(width=1;width<=5;width++)
    for(int rec=0;rec<2;rec++) {
        int previous=-1,built=0,base=0;
        BOOL complete=NO,closing=NO,drag=NO;
        for(int i=0;i<806;i++){
            double time=pts[i];int cycle=(int)floor(time/1.7);
            double t=time-cycle*1.7;
            if(cycle!=previous) {
                if(previous!=-1){CCPGlowClosing(o);hide57();}
                previous=cycle;complete=closing=drag=NO;
                open58(cycle%2);CCPGlowCapture(rec);
                if(cycle%2)did57(NO);
                touch58(o,0,0);assert(!alpha58());built=builds;
            }
            pulses++;
            if(t<.035)continue;
            if(t<1.22) {
                double p=fmin(1.,(t-.035)/.26);
                if(cycle%4==0)readState(p,YES);     // appearance arrives late
                if(cycle%4==1)readState(1,YES);     // only a clamped endpoint
                if(cycle%4==2)readState(.45,YES);   // paused partial progress
                // Cycle 3 never sends a progress callback.
                touch58(o,1,1.+p*192);
                if(!drag){drag=YES;starts++;late+=alpha58()<.999;base=alphaWrites;}
                if(i%12==1)CCPGlowCapture(!rec);
                if(i%12==4)CCPGlowCapture(rec);
                if(i%101==2)CCPGlowThermal(YES);
                if(i%101==12)CCPGlowThermal(NO);
                if(i%13==2){CCPGlowLayout();CCPGlowLayout();flush();}
                if(i%7==6)CCPGlowGridVisibility(o,0);
                if(i%19==5)CCPGlowProgress(o,0);
                holds++;missing+=alpha58()<.999;
            }else{
                if(!complete){
                    duplicateWrites+=alphaWrites-base;
                    complete=YES;readState(1,NO);did57(NO);finish57();
                    assert(alpha58()==1);
                }
                if(t>=1.32){
                    if(!closing){closing=YES;begin57(NO,YES);}
                    double p=fmax(0.,1.-(t-1.32)/.15);
                    readState(p,YES);
                    if(p==0)readState(0,NO);
                    if(p<.30){
                        touch58(o,1,122);CCPGlowProgress(o,1);CCPGlowGridVisibility(o,1);
                        closed++;ghosts+=alpha58()>0;
                    }
                }
            }
            rebuilds+=builds!=built;
        }
        CCPGlowClosing(o);hide57();CCPGlowThermal(NO);
    }
    printf("806 timestamps x 70 variants: %d samples. Late on first pull %d/%d, dim or dark during drag %d/%d, lit during close %d/%d, extra rebuilds %d, opacity writes after initial pull %d.\n",pulses,late,starts,missing,holds,ghosts,closed,rebuilds,duplicateWrites);
    fflush(stdout);
    assert(!ghosts && !rebuilds && calls==received && !count && !depth && !later);
#if ENTRY58
    assert(!late && !missing && !duplicateWrites && pulses==56420);
    edge58();mixed58();
#endif
    return 0;
}
#include "src/Preview/Pull58/trace.inc"
