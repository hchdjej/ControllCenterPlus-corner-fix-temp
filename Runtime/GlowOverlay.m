#import "ModuleGlow.h"
#import "GlowSync111.h"
#import "VideoBackdrop.h"


// Observe the controller that drives the system animation. Neither the
// transition object nor its completion block is retained or modified.
static __weak UIViewController *driver;
static G57Motion motion;
static G58Pull pull;
typedef void (*CCPPullMethod)(UIViewController *,SEL,CGPoint,CGPoint,CGPoint);
static CCPPullMethod pullBeginOriginal,pullMoveOriginal,pullCancelOriginal;
static uint64_t generation,sampleSerial;
static id token;
static SEL progressSEL,interactiveSEL,uuidSEL,activeSEL;
static Class stateClass;
static BOOL hasEnd;
static void (*stateOriginal)(UIViewController *,SEL,id,id);
static id (*startInOriginal)(UIViewController *,SEL,BOOL,BOOL);
static id (*startOutOriginal)(UIViewController *,SEL,BOOL,BOOL);
static void (*finishOriginal)(UIViewController *,SEL,id);
static void (*finishSuccessOriginal)(UIViewController *,SEL,id,BOOL);

// A ramp can reach zero with the panel still visible. Keep a separate
// record of actual endpoints for the glow only. Direction changes do
// not invalidate a visible presentation. A late destination cannot undo
// a return to rest without new motion or a verified appearance.
static double fraction122=-1;
static BOOL zero122;
BOOL CCPGlowBlocked122(UIViewController *owner) {
    return owner && driver==owner && (motion.phase==G57Sealed || zero122 ||
        (G58Entry(motion) && pull.retracted));
}
BOOL CCPGlowTracksOpen121(UIViewController *owner) {
    return owner && driver==owner && G58Entry(motion) && !CCPGlowBlocked122(owner);
}
BOOL CCPGlowTracksClose122(UIViewController *owner) {
    return owner && driver==owner && motion.phase==G57Leaving && !zero122;
}

static void resetDriver(UIViewController *owner,G57Motion next) {
    BOOL hold=next.phase==G57Leaving && CCPGlowBlocked122(owner);
    ++generation;token=nil;driver=owner;motion=next;pull=(G58Pull){0};
    fraction122=-1;zero122=hold;
    CCPGlowSetCeiling(owner,motion.limit,NO);
}
static void reveal(UIViewController *owner) {
    ++generation;token=nil;pull=(G58Pull){0};motion=(G57Motion){G57Idle,1,false,false};
    fraction122=1;zero122=NO;
    CCVSystemReturn116(owner);
    CCPMusicProgress95(owner,1);
    CCPGlowSetCeiling(owner,1,YES);
}
void CCPGlowPrepareDriver(UIViewController *owner) {
    if (!NSThread.isMainThread || !owner) return;
    if (driver==owner && motion.phase==G57Entering) return;
    // On controllers with no transition-state selector, leave the legacy
    // opacity path free to react before viewDidAppear.
    resetDriver(owner,(G57Motion){G57Waiting,stateOriginal?0.:1.,false,false});
}
void CCPGlowDriverAppeared(UIViewController *owner,BOOL cancelledClose) {
    if (!owner || driver!=owner || !NSThread.isMainThread) return;
    BOOL fullDriver=hasEnd && startInOriginal && startOutOriginal;
    if (cancelledClose || (motion.phase==G57Waiting && !pull.finger) ||
        (!fullDriver && G58Entry(motion))) reveal(owner);
}
void CCPGlowForgetDriver(UIViewController *owner) {
    if (!owner || driver!=owner || !NSThread.isMainThread) return;
    ++generation;token=nil;driver=nil;pull=(G58Pull){0};motion=(G57Motion){0};
}
static BOOL activeOwner(UIViewController *owner) {
    return owner && driver==owner && owner.viewIfLoaded.window && !owner.viewIfLoaded.window.hidden &&
           (!activeSEL || ((BOOL(*)(id,SEL))objc_msgSend)(owner,activeSEL));
}
static id currentID(UIViewController *owner) {
    return uuidSEL ? ((id(*)(id,SEL))objc_msgSend)(owner,uuidSEL) : nil;
}
BOOL CCPOverlayBusy116(UIViewController *owner) {
    return owner && driver==owner && currentID(owner)!=nil;
}
// A cancelled drag can be completed without a second viewDidAppear.
// Only attempt recovery for an explicit return-to-full target, never
// after a dismissed target. There is no idle timer or polling.
static uint64_t recoveryTicket;
static void checkReturn(UIViewController *owner) {
    if (recoveryTicket==generation || !activeSEL || !uuidSEL) return;
    uint64_t stamp=generation,serial=sampleSerial;recoveryTicket=stamp;
    __weak UIViewController *weakOwner=owner;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,650*NSEC_PER_MSEC),dispatch_get_main_queue(),^{
        UIViewController *live=weakOwner;
        if (stamp!=generation || serial!=sampleSerial ||
            CCPGlowBlocked122(live) || !activeOwner(live)) return;
        if (!currentID(live) && !live.transitionCoordinator) reveal(live);
    });
}
static void state(UIViewController *owner,SEL cmd,id state,id completion) {
    if (NSThread.isMainThread && driver==owner && [state isKindOfClass:stateClass]) {
        double p=((double(*)(id,SEL))objc_msgSend)(state,progressSEL);
        BOOL interactive=((BOOL(*)(id,SEL))objc_msgSend)(state,interactiveSEL);
        if (isfinite(p) && p>=0 && p<=1 && (interactive || p<.999)) {
            ++sampleSerial;recoveryTicket=0;
        }
        if (interactive) CCPMusicProgress95(owner,p);
        G57Motion before=motion;
        BOOL blocked=CCPGlowBlocked122(owner);
        motion=G111Read(before,&pull,p,interactive);
        // Idle -> Leaving can be inferred from a single resting sample.
        // It is not proof of a dismissal. The panel requires its own arm.
        if (before.phase==G57Leaving)
            CCVSystemExit116(owner,p,interactive);
        if (motion.phase==G57Sealed && before.phase!=G57Sealed) ++generation;
        // Test raw fractions, not the clamped ramp. Only a new value
        // or a phase change merits another pass through the module list.
        BOOL changed=NO;
        if (before.phase!=G57Sealed && isfinite(p) && p>=0 && p<=1) {
            if (p<=.001 && (before.moved || before.phase==G57Leaving ||
                (fraction122>.001 && G58Entry(before)))) zero122=YES;
            if (p>.001 && p<.999 && !pull.retracted) zero122=NO;
            changed=p!=fraction122;
            fraction122=p;
        }
        if (motion.limit!=before.limit || before.phase!=motion.phase ||
            blocked!=CCPGlowBlocked122(owner) ||
            (changed && (G58Entry(motion) || motion.phase==G57Leaving))) {
            if (G58Entry(motion)) CCPGlowSetEntry(owner,motion.limit);
            else CCPGlowSetCeiling(owner,motion.limit,NO);
        }
        if (!interactive && p>=.999 && p<=1 && motion.phase!=G57Sealed &&
            motion.phase!=G57Idle && motion.limit<1 && !zero122) checkReturn(owner);
    }
    stateOriginal(owner,cmd,state,completion);
}
static id beginTransition(UIViewController *owner,SEL cmd,BOOL animated,BOOL interactive,BOOL entering) {
    id (*original)(UIViewController *,SEL,BOOL,BOOL)=entering?startInOriginal:startOutOriginal;
    if (!NSThread.isMainThread || (!entering && owner!=driver))
        return original(owner,cmd,animated,interactive);
    // Install the limit before UIKit can take a snapshot or call back
    // synchronously. Keep the original return value, including nil.
    G57Motion next=G57Begin(entering,interactive && (entering || stateOriginal!=NULL));
    if (entering && !stateOriginal) next.limit=1;
    // Duplicate dismissal notifications cannot unseal a confirmed close.
    // A fresh opening or an explicit cancellation can still restore it.
    if (!entering && motion.phase==G57Sealed) next=motion;
    else if (!entering) next.limit=fmin(motion.limit,next.limit);
    // The external gesture can precede the internal begin on the same
    // controller. Rotate the ticket without discarding its current pull.
    if (entering && driver==owner && G58Entry(motion) && pull.finger) {
        ++generation;token=nil;motion.phase=G57Entering;
        motion.interactive=true;
    } else resetDriver(owner,next);
    uint64_t stamp=generation;
    // A committed dismissal can skip the progress setter completely.
    // Start the wallpaper clock before UIKit begins its longer teardown.
    if (!entering) CCVSystemBegin116(owner,interactive);
    else CCVSystemReturn116(owner);
    id result=original(owner,cmd,animated,interactive);
    if (stamp==generation && driver==owner) {
        token=result ?: currentID(owner);
        if (!entering && next.interactive && !motion.moved && motion.limit>0) {
            // A gesture can bypass all progress callbacks. One short
            // check, cancelled by real motion or a new owner. A duplicate
            // of the original fully visible pose is not motion.
            __weak UIViewController *weakOwner=owner;
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW,34*NSEC_PER_MSEC),dispatch_get_main_queue(),^{
                UIViewController *live=weakOwner;
                if (live && driver==live && generation==stamp && !motion.moved &&
                    motion.phase==G57Leaving) {
                    motion.limit=0;CCPGlowSetCeiling(live,0,NO);
                }
            });
        }
        if (entering && !animated && !interactive && activeOwner(owner)) reveal(owner);
    }
    return result;
}
// These are the existing presentation callbacks, not dismissal recognizers.
// Let the original perform its work (including synchronous begin/appearance)
// first. An old move can never create a new presentation or unseal a close.
static void observePull(UIViewController *owner,CGPoint translation,BOOL began) {
    if (!NSThread.isMainThread || driver!=owner || !G58Entry(motion)) return;
    if (began) pull.finger=true;
    if (!pull.finger || !isfinite(translation.y)) return;
    BOOL down=translation.y>0;
    if (pull.descending==down) return;
    pull.descending=down;
    fraction122=-1;zero122=!down;
    pull.retracted=!down;
    pull.reversing=!down;
    pull.extreme=0;
    if (!down) motion.moved=true;
    if (down && motion.phase==G57Waiting) motion=G57Begin(true,true);
    // A drag can precede the first fraction or follow a synchronous
    // fraction from the original callback. Never force a full reveal.
    if (!down) motion.limit=0;
    if (stateOriginal) CCPGlowSetEntry(owner,motion.limit);
    else CCPGlowLegacyPull111(owner,down);
}
static void pullBegin(UIViewController *owner,SEL cmd,CGPoint location,CGPoint delta,CGPoint velocity) {
    pullBeginOriginal(owner,cmd,location,delta,velocity);
    observePull(owner,delta,YES);
}
static void pullMove(UIViewController *owner,SEL cmd,CGPoint location,CGPoint delta,CGPoint velocity) {
    if (!NSThread.isMainThread || driver!=owner || !G58Entry(motion) ||
        (!pull.finger && !motion.interactive && motion.phase!=G57Waiting)) {
        pullMoveOriginal(owner,cmd,location,delta,velocity);
        return;
    }
    uint64_t stamp=generation;
    pullMoveOriginal(owner,cmd,location,delta,velocity);
    if (stamp==generation) observePull(owner,delta,!pull.finger);
}
static void pullCancel(UIViewController *owner,SEL cmd,CGPoint location,CGPoint delta,CGPoint velocity) {
    if (NSThread.isMainThread && driver==owner && G58Entry(motion) && pull.finger)
        resetDriver(owner,(G57Motion){G57Sealed,0,false,false});
    pullCancelOriginal(owner,cmd,location,delta,velocity);
}
static id startIn(UIViewController *owner,SEL cmd,BOOL animated,BOOL interactive) {
    return beginTransition(owner,cmd,animated,interactive,YES);
}
static id startOut(UIViewController *owner,SEL cmd,BOOL animated,BOOL interactive) {
    return beginTransition(owner,cmd,animated,interactive,NO);
}
static void finishTransition(UIViewController *owner,SEL cmd,id uuid,BOOL ok,BOOL explicitResult) {
    BOOL ours=NSThread.isMainThread && driver==owner;
    uint64_t stamp=ours?generation:0;
    id current=ours?(currentID(owner) ?: token):nil;
    BOOL match=ours && (current ? [current isEqual:uuid] : (!uuidSEL && !token && !uuid));
    if (explicitResult) finishSuccessOriginal(owner,cmd,uuid,ok);
    else finishOriginal(owner,cmd,uuid);
    if (!ours) return;
    if (!ok && generation==stamp && driver==owner && match && !G58Entry(motion))
        CCVSystemReturn116(owner);
    if (motion.phase==G57Sealed) return;
    // A failed presentation can arrive without a separate gesture cancel.
    // Do not let its already-visible glow outlive the rejected presentation.
    if (!ok) {
        if (generation==stamp && driver==owner && match && G58Entry(motion))
            resetDriver(owner,(G57Motion){G57Sealed,0,false,false});
        return;
    }
    if (!G57CanFinish(generation,stamp,driver==owner,match,ok)) return;
    if (activeOwner(owner)) reveal(owner);
    else if (motion.phase==G57Entering) checkReturn(owner);
}
static void finish(UIViewController *owner,SEL cmd,id uuid) {
    finishTransition(owner,cmd,uuid,YES,NO);
}
static void finishSuccess(UIViewController *owner,SEL cmd,id uuid,BOOL ok) {
    finishTransition(owner,cmd,uuid,ok,YES);
}
static SEL getter(Class c,const char *name,const char *types) {
    if (!c) return NULL;
    SEL sel=sel_registerName(name);
    Method m=class_getInstanceMethod(c,sel);
    char result[32]={0};
    if (!m || method_getNumberOfArguments(m)!=2) return NULL;
    method_getReturnType(m,result,sizeof(result));
    return result[0] && strchr(types,result[0])?sel:NULL;
}
void CCPGlowInstallDriver(const char *name) {
    if (stateOriginal && hasEnd && startInOriginal && startOutOriginal && pullBeginOriginal && pullMoveOriginal && pullCancelOriginal) return;
    Class cls=objc_lookUpClass(name);
    if (!cls || strcmp(name,"CCUIModularControlCenterOverlayViewController")) return;
    uuidSEL=getter(cls,"currentTransitionUUID","@");
    activeSEL=getter(cls,"isActive","Bc");
    if (!hasEnd) hasEnd=HOOK(name,"_endPresentationWithUUID:",'v',finish) ||
        HOOK(name,"_endPresentationWithUUID:success:",'v',finishSuccess);
    if (hasEnd) {
        HOOK(name,"_beginPresentationAnimated:interactive:",'@',startIn);
        if (startInOriginal) HOOK(name,"_beginDismissalAnimated:interactive:",'@',startOut);
    }
    // A compatible system gesture can supply the entry on its own.
    // UIKit appearance callbacks still close it on a partial controller.
    if (!pullMoveOriginal) {
        HOOK(name,"cancelPresentationWithLocation:translation:velocity:",'v',pullCancel);
        if (pullCancelOriginal) HOOK(name,"beginPresentationWithLocation:translation:velocity:",'v',pullBegin);
        if (pullBeginOriginal) HOOK(name,"updatePresentationWithLocation:translation:velocity:",'v',pullMove);
    }
    if (!stateOriginal && startInOriginal && startOutOriginal) {
        stateClass=objc_lookUpClass("CCUIOverlayTransitionState");
        progressSEL=getter(stateClass,"clampedPresentationProgress","d");
        interactiveSEL=getter(stateClass,"isInteractive","Bc");
        if (progressSEL && interactiveSEL && hasEnd) {
            // The spelling of the completion selector differs across builds.
            if (!HOOK(name,"_updatePresentationForTransitionState:withCompletionHander:",'v',state))
                HOOK(name,"_updatePresentationForTransitionState:withCompletionHandler:",'v',state);
        }
    }
}
