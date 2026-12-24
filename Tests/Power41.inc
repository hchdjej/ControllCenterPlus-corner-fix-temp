// An alternate module may derive its command from an internal bit that
// does not follow the button or the inherited controller getter.
static int serviceEnabled,serviceAccepted,offRequests,eventActions;
static id expectedEvent;
static BOOL stuck,chainLegacy,delayedEvent,forceOn;
static int otherTaps;
extern void *_Block_copy(const void *);
extern void _Block_release(const void *);
static void (^savedCompletion)(BOOL,NSError *);
static BOOL deferReply;
static void replyLater(BOOL ok) {
    assert(savedCompletion);
    savedCompletion(ok,nil);_Block_release(savedCompletion);savedCompletion=NULL;
}
@interface _PMLowPowerMode : NSObject <CCPModeService>
@end
@implementation _PMLowPowerMode
+(id)sharedInstance {return serviceEnabled?[self new]:nil;}
-(void)setPowerMode:(long long)mode fromSource:(NSString *)source
     withCompletion:(void (^)(BOOL, NSError *))completion {
    assert(mode==0 && !strcmp(source.UTF8String,"ControlCenter"));
    assert(sequence.pending && !sequence.desired && !sequence.requested);
    offRequests++;
    if(deferReply){assert(!savedCompletion);savedCompletion=_Block_copy(completion);return;}
    if(serviceAccepted) {mockSaving=NO;notifyValue=0;}
    completion(serviceAccepted,nil);
}
@end
static void withEvent(UIViewController *vc,SEL cmd,id sender,id event) {
    assert(event==expectedEvent && sender==vc.viewIfLoaded);
    eventActions++;
    if(chainLegacy) {powerTap(vc,sel_registerName("buttonTapped:"),sender);return;}
    if(delayedEvent) {delayed(vc,cmd,sender);return;}
    if(forceOn) {mockSaving=YES;return;}
    if(!stuck) mockSaving=![vc isSelected];
}
// iOS 16 style event-only controllers. Never call the hook function
// directly here: dispatch the selector through the installed method.
@interface CCUILowPowerModuleViewController (NativeEvent)
-(void)buttonTapped:(id)sender forEvent:(id)event;
@end
@implementation CCUILowPowerModuleViewController (NativeEvent)
-(void)buttonTapped:(id)sender forEvent:(id)event {withEvent(self,_cmd,sender,event);}
@end
@interface CCUIToggleViewController (NativeEvent)
-(void)buttonTapped:(id)sender forEvent:(id)event;
@end
@implementation CCUIToggleViewController (NativeEvent)
-(void)buttonTapped:(id)sender forEvent:(id)event {
    if([item isKindOfClass:CCUILowPowerModule.class])withEvent(self,_cmd,sender,event);
    else {assert(event==expectedEvent);otherTaps++;}
}
@end
@interface WrongABI:NSObject
-(void)buttonTapped:(id)sender forEvent:(int)event;
@end
@implementation WrongABI
-(void)buttonTapped:(id)sender forEvent:(int)event {abort();}
@end
static void fireEvent(CCUIButtonModuleViewController *vc) {
    [(CCUILowPowerModuleViewController *)vc buttonTapped:vc->native forEvent:expectedEvent];
}
// Four spaced taps with the UI reset to OFF before each event. Used
// before and after installation, with exactly the same simulated controller.
static void spacedReplay(CCUIButtonModuleViewController *vc,int expectedOff) {
    mockSaving=YES;
    int off=0;
    for(int j=0;j<4;j++) {
        vc.selected=vc->native.selected=NO;
        double t=mockTime;
        fireEvent(vc);
        advanceClock(t+2.5);
        off+=!mockSaving;
        assert(!sequence.pending && !count);
    }
    assert(off==expectedOff && mockSaving);
    printf("PASS spaced replay, stale UI, OFF after %d/4 taps, final ON\n",off);
}
static void eventSuite(void) {
    CCPResetPowerSync();modeToken=1;serviceEnabled=serviceAccepted=YES;
    powerTapOriginal=NULL;
    expectedEvent=[NSObject new];
    CCUIButtonModuleViewController *vc=make(CCUILowPowerModuleViewController.class);
    // One-argument-only registration misses the two-argument method.
    assert(!HOOK("CCUILowPowerModuleViewController","buttonTapped:",'v',powerTap));
    spacedReplay(vc,0);
    IMP invalid=NULL;
    assert(!CCHook("WrongABI",NO,"buttonTapped:forEvent:",'v',(IMP)powerEvent,&invalid));
    installPowerHooks();installPowerHooks();
    assert(!powerTapOriginal && powerEventOriginal && toggleEventOriginal && installedHooks==2);
    spacedReplay(vc,2);
    assert(!offRequests);
    forceOn=YES;spacedReplay(vc,2);forceOn=NO;
    assert(offRequests==2);
    puts("PASS same controller: 4x ON without event hook; OFF/ON/OFF/ON after hook, including forced native ON");
    eventActions=offRequests=0;
    CCUIToggleViewController *alternate=(id)make(CCUIToggleViewController.class);
    alternate->item=[CCUILowPowerModule new];
    CCUIToggleViewController *unrelated=(id)make(CCUIToggleViewController.class);
    unrelated->item=[NSObject new];
    puts("PASS installed two event hooks with one-argument selector absent; incompatible event ABI rejected");
    int cases=0;
    for(int kind=0;kind<2;kind++)for(int movie=0;movie<2;movie++)
    for(int capture=0;capture<2;capture++)for(int expanded=0;expanded<2;expanded++){
        CCUIButtonModuleViewController *tile=kind?alternate:vc;
        UIView *root=[UIView new];[root add:tile->native];
        CCVTileTint *tint=[CCVTileTint new];CALayer *video=[CALayer layer];video.superlayer=root.layer;
        for(int start=0;start<2;start++)for(int fault=0;fault<2;fault++){
            mockSaving=start;CCPResetPowerSync();
            for(int j=0;j<100;j++){
                BOOL before=mockSaving;
                assert(before==(start^(j&1)));
                tile.selected=tile->native.selected=!before;
                stuck=fault && before;
                int prior=offRequests,priorEvents=eventActions,priorOther=otherTaps;
                double begin=mockTime;
                render(tint,root,tile->native,video,movie,capture,expanded);
                fireEvent(tile);fireEvent(unrelated);
                assert(eventActions==priorEvents+1 && otherTaps==priorOther+1);
                assert(offRequests==prior);
                advanceClock(begin+.499);
                assert(offRequests==prior);
                advanceClock(begin+.501);
                assert(offRequests==prior+stuck);
                assert(mockSaving==!before && tile.selected==mockSaving && tile->native.selected==mockSaving);
                powerObserved();powerObserved();
                advanceClock(begin+2.5);
                assert(!count && !sequence.pending && offRequests==prior+stuck);
                render(tint,root,tile->native,video,movie,capture,expanded);
                cases++;
            }
        }
        [tint clear];
    }
    printf("PASS %d spaced event taps, %d stuck ON recoveries, %d unrelated taps, both controllers, movie/capture/expanded ON+OFF\n",cases,offRequests,otherTaps);
    // Stale NO reported in the process. Only an explicit ON counts.
    for(int k=0;k<5;k++) {
        CCPResetPowerSync();mockSaving=NO;mockStatus=k==4;
        uint64_t values[]={0,1,255,7,1};notifyValue=values[k];
        stuck=YES;int prior=offRequests;fireEvent(vc);
        BOOL actual=k==1 || k==2;
        assert(sequence.requested==!actual && CCPPowerDisplayOn()==actual);
        drain();
        assert(offRequests==prior+actual && !CCPPowerDisplayOn());
    }
    mockStatus=0;notifyValue=0;
    puts("PASS stale process reading, invalid and unavailable notification states");
    for(int k=0;k<13;k++){
        CCPResetPowerSync();mockSaving=YES;stuck=YES;int prior=offRequests;
        CCUIButtonModuleViewController *tile=k==8?alternate:vc;
        fireEvent(tile);assert(sequence.pending);
        double start=mockTime;
        advanceClock(start+.4);
        switch(k){
            case 0:powerDisappear(vc,NULL,YES);break;
            case 1:powerAppear(make(CCUILowPowerModuleViewController.class),NULL,YES);break;
            case 2:enabled=NO;break;
            case 3:mockTime+=2.;break;
            case 4:vc->native.window=nil;break;
            case 5:CCPResetPowerSync();break;
            case 6:fireEvent(vc);break;
            case 7:mockSaving=NO;break;
            case 8:alternate->item=unrelated->item;break;
            case 9:vc->native.hidden=YES;break;
            case 10:serviceEnabled=NO;break;
            case 11:serviceAccepted=NO;break;
            case 12:vc->native=[CCUIButtonModuleView new];break;
        }
        drain();
        assert(!sequence.pending && !count && offRequests==prior+(k==11));
        assert(mockSaving==(k!=7));
        vc->native.window=vc->native;vc->native.hidden=NO;
        alternate->item=[CCUILowPowerModule new];
        enabled=serviceEnabled=serviceAccepted=YES;
    }
    puts("PASS 13 cancellation, re-use, refusal, deadline and missing-service cases; no repeated OFF");
    // The XPC reply may come before the status changes, after the tile has
    // gone away, or after a new tap. A successful reply alone is not OFF.
    deferReply=YES;stuck=YES;
    for(int k=0;k<6;k++){
        CCPResetPowerSync();mockSaving=YES;int prior=offRequests;
        double start=mockTime;fireEvent(vc);advanceClock(start+.51);
        assert(offRequests==prior+1 && sequence.pending && savedCompletion);
        if(k==0) {replyLater(YES);assert(sequence.pending);mockSaving=NO;}
        if(k==1) {mockSaving=NO;powerObserved();assert(!sequence.pending);replyLater(YES);}
        if(k==2) {replyLater(NO);assert(sequence.pending);}
        if(k==3) {CCPResetPowerSync();replyLater(YES);assert(!owner);}
        if(k==4) {
            mockSaving=NO;powerObserved();fireEvent(vc);
            uint64_t newer=revision;
            replyLater(YES);
            assert(revision==newer && sequence.pending && sequence.requested);
        }
        if(k==5) {
            // A second tap during the recovery asks to return to ON.
            fireEvent(vc);assert(sequence.desired);mockSaving=NO;stuck=NO;
            expectedEvent=nil;replyLater(YES);assert(mockSaving);
            expectedEvent=[NSObject new];stuck=YES;
        }
        drain();assert(!sequence.pending && offRequests==prior+1 && !savedCompletion);
        assert(mockSaving==(k==2 || k==3 || k==5));
    }
    deferReply=NO;
    puts("PASS asynchronous completion before/after confirmation, refusal, cancellation, supersession and reversal");
    // Check the latest observed state before OFF. The UI must not send a
    // second command when iOS commits at the edge of the recovery window.
    int races=0;
    for(int ms=1;ms<=499;ms++){
        CCPResetPowerSync();mockSaving=YES;int prior=offRequests;
        double start=mockTime;fireEvent(vc);
        advanceClock(start+.001*ms);mockSaving=NO;
        if(ms%2)powerObserved();
        drain();assert(!sequence.pending && !mockSaving && !vc.selected && offRequests==prior);races++;
    }
    printf("PASS %d native OFF confirmations at 1..499 ms, zero fallback commands\n",races);
    // A chained legacy selector is part of one event. The second, queued
    // event may not reuse the first event object when acknowledgement arrives.
    CCPResetPowerSync();powerTapOriginal=tap;accept=YES;useController=YES;
    chainLegacy=YES;mockSaving=YES;int prior=actions;
    fireEvent(vc);assert(actions==prior+1 && !mockSaving && !sequence.pending);chainLegacy=NO;
    delayedEvent=YES;mockSaving=NO;delayCalls=0;inFlight=-1;
    fireEvent(vc);fireEvent(vc);assert(delayCalls==1);
    expectedEvent=nil;ack(1);assert(delayCalls==2 && inFlight==0);
    ack(1);drain();assert(!mockSaving && !count && !sequence.pending);
    puts("PASS nested selector, rapid event pair and original event lifetime");
}
