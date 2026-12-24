// Included inside main by opening121.py. Test the production callbacks at
// simulated display ticks. "writes" counts target checks, not GPU draws.
#define CONFIRM122() do { \
    reveal(o);CCPGlowPresent(o); \
} while (0)
#define DRAG122() do { \
    resetDriver(o,G57Begin(false,true));interactiveClose=YES; \
    CCPGlowWillClose111(o);assert(closing111 && clock111); \
} while (0)
{
    const int version=BASE121?121:122;
    single.layer.mask=[CALayer layer];wide.layer.mask=[CALayer layer];split.layer.mask=[CALayer layer];
    for (int r=60;r<=120;r+=30) {
        const double dt=1./r;
        // A change of direction alone must not attenuate an opaque icon.
        start(YES);
        printf("v%d %d Hz, fixed icon, .40 -> .35 -> .42:",version,r);
        for(int j=0;j<3;j++) {
            progress(((double[]){.40,.35,.42})[j],YES);tick(dt);
            printf(" %.6f",single.alpha);
            if (!BASE121) lit();
        }
        puts("");
        CCPGlowDismiss();

        // Vary the glyph continuously, keep the other two children opaque.
        // All three inherit any outer opacity and scale from their parents.
        start(YES);progress(.15,YES);progress(1,NO);CONFIRM122();lit();
        assert(!activeLinks);DRAG122();
        int premature=0,excess=0,mismatch=0,otherMismatch=0;
        for(int i=100;i>=0;i--) {
            double p=i/100.;
            glyph.layer.opacity=(float)p;
            progress(p,YES);tick(dt);
            double output=single.alpha;
            if(p>0 && output==0) premature++;
            if(output>glyph.layer.opacity+1e-6) excess++;
            if(fabs(output-glyph.layer.opacity)>1e-6) mismatch++;
            if(i && (wide.alpha!=1 || split.alpha!=1)) otherMismatch++;
            if(r==120 && (i==40 || i==35 || i==26 || i==15 || i==0))
                printf("v%d close p=%.2f glyph=%.4f glow=%.6f wide=%.6f\n",
                       version,p,glyph.layer.opacity,output,wide.alpha);
        }
        printf("v%d %d Hz, close: early off %d/100, excessive %d, glyph mismatches %d, other positions affected %d\n",
               version,r,premature,excess,mismatch,otherMismatch);
        assert(!excess);dark();
        if (!BASE121) {
            assert(!premature && !mismatch && !otherMismatch);
            // The real zero must survive a stale endpoint and edge recovery.
            glyph.layer.opacity=1;
            progress(1,NO);CCPGlowEdge(o,0,NO);CCPGlowRecoverEdge(o);tick(dt);dark();
        }
        CCPGlowClosing(o);dark();assert(!clock111);
        CCPGlowDismiss();assert(!panel && !mounted && !clock111 && !watching);
        glyph.layer.opacity=1;

        // No overlay callback. An extrapolated edge cap of zero can coexist
        // with a visible control. A rejected flick restores the open panel.
        start(YES);CONFIRM122();
        for(int j=0;j<5;j++) {
            double dy=((double[]){0,-80,-100,-150,-166})[j];
            CCPGlowEdge(o,CCGEdge55(dy,1000),NO);tick(dt);
            if (r==120)printf("v%d upward travel %.2f%%: glow %.6f\n",version,-dy/10.,single.alpha);
            if (!BASE121) lit();
        }
        CCPGlowEdge(o,1,YES);lit();CCPGlowDismiss();

        // The first visible tick is the first display slot at or after
        // 450 ms. No other input or layout callbacks arrive during the wait.
        glyph.layer.opacity=0;start(YES);progress(1,NO);
        int n=0,firstTick=-1,expected=(45*r+99)/100;
        for(int i=1;i<=r;i++) {
            if(i==expected)glyph.layer.opacity=1;
            if(clock111)n++;
            tick(dt);
            if(single.alpha>0 && firstTick<0)firstTick=i;
            if(!BASE121)lit();
        }
        printf("v%d %d Hz, late icon: first visible tick %d, glow %d, active ticks %d/%d\n",
               version,r,expected,firstTick,n,r);
        if(!BASE121)assert(firstTick==expected && !activeLinks);
        CCPGlowDismiss();

        // Replay a single destination, two types of duplicate input at
        // 10 Hz, then a genuine 0.5 s ramp with one callback per frame.
        const char *cases[]={"single-endpoint","repeat-endpoint","repeat-15%","ramp-0.5s"};
        for(int k=0;k<4;k++) {
            start(YES);int ticks=0;writes=0;
            for(int j=0;j<5*r;j++) {
                if(k==0 && j==0)progress(1,NO);
                if(k==1 && j%(r/10)==0)progress(1,NO);
                if(k==2 && j%(r/10)==0)progress(.15,YES);
                if(k==3) {
                    if(j<r/2)progress((j+1.)/(r/2),YES);
                    if(j==r/2)CONFIRM122();
                }
                if(clock111)ticks++;
                tick(dt);
                if(!BASE121)lit();
            }
            printf("v%d %d Hz %s: ticks %d/%d, checks on 3 hosts %d (%.1f per host), active end %d\n",
                   version,r,cases[k],ticks,5*r,writes,writes/3.,activeLinks);
            if(!BASE121) {
                assert(!activeLinks && ticks>0 && ticks*10<7*r);
                if(k==3)assert(writes<=3*(r/2+6));
            }
            if(k==3) {
                writes=0;for(int i=0;i<60*r;i++)tick(dt);
                assert(!writes && !clock111);
            }
            CCPGlowClosing(o);CCPGlowDismiss();assert(!activeLinks);
        }
        writes=0;for(int i=0;i<60*r;i++)tick(dt);
        assert(!writes && !clock111 && !mounted);
        printf("v%d %d Hz, 60s settled and 60s dismissed: zero sampler checks\n",version,r);

#if !BASE121
        // Repeated dismissal events cannot clear an actual zero.
        start(YES);CONFIRM122();DRAG122();
        progress(.3,YES);tick(dt);lit();progress(0,YES);dark();
        resetDriver(o,G57Begin(false,true));progress(1,NO);tick(dt);dark();
        progress(.2,YES);tick(dt);lit();CCPGlowDismiss();

        // Real native / grid zero followed by a committed then cancelled
        // close. Only a verified return may clear the zero latch.
        for(int k=0;k<2;k++) {
            start(YES);CONFIRM122();DRAG122();
            for(int i=0;i<4;i++) {
                double v=((double[]){.95,.35,.09,0})[i];
                if(k)CCPGlowGridVisibility(o,v);else CCPGlowProgress(o,v);
                tick(dt);if(v>0)lit();else dark();
            }
            CCPGlowClosing(o);dark();assert(!activeLinks);
            reveal(o);dark();CCPGlowPresent(o);tick(dt);lit();assert(!activeLinks);
            CCPGlowDismiss();
        }
        // A long upward movement continues beyond the edge ramp's zero.
        start(YES);CONFIRM122();CCPGlowEdgeMotion122(o,-195,1000);tick(dt);lit();
        tick(.4);assert(!clock111);
        CCPGlowEdgeMotion122(o,-195,1000);assert(!clock111);
        glyph.layer.opacity=.375;
        CCPGlowEdgeMotion122(o,-218,1000);tick(dt);lit();
        glyph.layer.opacity=1;CCPGlowEdge(o,1,YES);tick(dt);lit();CCPGlowDismiss();

        // The overlay can report its final pose while a child is still
        // fading in. A permanently absent child must not turn on at timeout.
        for(int delayed=0;delayed<2;delayed++) {
            glyph.layer.opacity=0;start(YES);progress(1,NO);tick(dt);lit();
            CONFIRM122();assert(clock111);
            for(int i=1;i<=r;i++) {
                if(delayed && i==expected)glyph.layer.opacity=1;
                tick(dt);lit();
            }
            assert(!clock111);CCPGlowDismiss();
        }
        glyph.layer.opacity=1;
        // Reach zero on a mounted host, then run a real registration
        // without a new motion event. Never light the blocked clip.
        start(YES);progress(.5,YES);tick(dt);lit();
        progress(0,YES);dark();
        NSHashTable *registration=[NSMutableArray array];
        registerHost(registration,single,YES,NO,YES);
        assert(registration.count==1 && !single.alpha && !clock111);
        CCPGlowDismiss();
        printf("v122 %d Hz: duplicate close, cancellation, native/grid zero, long swipe, settle and rebind OK\n",r);

        // Commit can precede the last rendered frame. Only already lit
        // hosts may fade, independently. A late increase cannot relight.
        start(YES);CONFIRM122();DRAG122();
        glyph.layer.opacity=.75;content.layer.opacity=0;
        progress(.4,YES);tick(dt);lit();
        CCPGlowClosing(o);assert(clock111);lit();
        glyph.layer.opacity=.25;content.layer.opacity=1;tick(dt);
        assert(single.alpha==.25 && !wide.alpha && split.alpha==1);
        glyph.layer.opacity=1;tick(dt);
        assert(single.alpha==.25 && !wide.alpha);
        glyph.layer.opacity=0;tick(dt);assert(!single.alpha);
        glyph.layer.opacity=1;tick(dt);assert(!single.alpha);
        tick(.41);dark();assert(!activeLinks);
        progress(1,NO);tick(dt);dark();CCPGlowDismiss();

        // An actual terminal sample takes priority over the time bound.
        start(YES);CONFIRM122();DRAG122();progress(.2,YES);tick(dt);lit();
        CCPGlowClosing(o);progress(0,NO);dark();assert(!clock111);
        CCPGlowDismiss();
#endif
    }
    for(int i=0;i<1200;i++) {
        start(YES);progress(.15,YES);tick(1./120);lit();
        CONFIRM122();DRAG122();
        progress(.5,YES);tick(1./120);
        if(i%2) {CONFIRM122();lit();assert(!clock111);}
        CADisplayLink *stale=clock111;
        CCPGlowClosing(o);CCPGlowDismiss();writes=0;
        if(stale)[CCPGlowSampler111 sample:stale];
        tick(.35);assert(!writes && !mounted && !clock111 && !activeLinks);
    }
    assert(maxLinks==1);
    printf("v%d 1200 cycles, 600 cancellations, max simultaneous sampler clocks %d\n",version,maxLinks);
    interactiveClose=NO;writes=refreshes=0;
    single.layer.mask=wide.layer.mask=split.layer.mask=nil;
}
#undef CONFIRM122
#undef DRAG122
