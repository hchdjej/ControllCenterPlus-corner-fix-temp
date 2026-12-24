#include "subject.inc"
#include "src/Common/VideoPlan.h"
static void render(CCVTileTint *tint,UIView *root, UIControl *button, CALayer *video, int movie, int recording,int expanded) {
   CCVEnvironment env={true,recording,mockSaving,false,false};
   CCVRequest r={.ready=0x7fff,.movie=movie?0x7fff:0x7eff,.compact=0x7ff0,.settled=true};
   for(int j=0;j<CCVCount;j++) r.sources[j]=CCVBit(j);
   CCVPlan plan=CCVAllocate(env,&r);
   assert(!!(plan.live&CCVBit(8))==movie);
   assert(plan.full<=4);
   unsigned rate=CCVDeliveryRate(env,8,expanded,plan.total);
   assert(rate==(mockSaving?(expanded?18:12):expanded?(recording?20:30):(recording?12:15)));
   int was=actions;
   if(movie) {
     [tint applyTo:root video:video slot:8 expanded:expanded];
     assert(mockSaving ? video->children==1 : video->children<=1);
     assert(fabs(video->leaf.opacity-(mockSaving?(expanded?.22:.34):0))<.00001);
   }else{
      [tint clear];assert(!video->children);
   }
   [button fire];assert(was==actions && !button->listener && !events);
}
// The adapter uses the actual PowerSync methods, production tint and
// allocation code. A delayed mock only commits a change on "ack".
static int inFlight=-1,delayCalls;
static void delayed(UIViewController *vc,SEL cmd,id sender){
   assert(inFlight<0 && sender==vc.viewIfLoaded);
   BOOL observed=useController?[vc isSelected]:[sender selected];
   assert(observed==mockSaving);
   inFlight=!observed;delayCalls++;actions++;
}
static void ack(int notify) {
   assert(inFlight>=0);
   mockSaving=inFlight;inFlight=-1;
   if (notify) { powerObserved();powerObserved(); }
}
static void advanceClock(double to) {
    while(count) {
        int next=0;
        for(int i=1;i<count;i++) if(pending[i].due<pending[next].due) next=i;
        Pending p=pending[next];
        if (p.due>to)break;
        pending[next]=pending[--count];
        mockTime=fmax(mockTime,p.due);
        checkDue(p.ticket,p.step);
    }
    mockTime=to;
}
static void rapidSuite(void) {
   powerTapOriginal=delayed;
   CCUIButtonModuleViewController *vc=make(CCUILowPowerModuleViewController.class);
   UIView *root=[UIView new];[root add:vc->native];
   UIView *plate=[UIView new];[vc->native add:plate];vc->native.highlightedBackgroundView=plate;
   CCVTileTint *tint=[CCVTileTint new];CALayer *video=[CALayer layer];video.superlayer=root.layer;
   for(int movie=0;movie<2;movie++) for(int rec=0;rec<2;rec++) {
     int bursts=0,taps=0,doubles=0;
     for(int start=0;start<2;start++) for(int n=1;n<=16;n++)
     for(int mode=0;mode<6;mode++) for(int src=0;src<2;src++)
     for(int exp=0;exp<2;exp++) {
        useController=src;mockSaving=start;delayCalls=0;
        powerAppear(vc,NULL,NO);
        for(int t=0;t<n;t++){
           mockTime+=.007;
           vc->native.selected=vc.selected=!mockSaving;
           vc->native.accessibilityTraits=mockSaving?0:UIAccessibilityTraitSelected;
           BOOL recording=mode==5?(rec^(t&1)):rec;
           render(tint,root,vc->native,video,movie,recording,exp);
           powerTap(vc,NULL,vc->native);
           taps++;
           assert(delayCalls<=t+1);
           if(mode==0 || mode==1) assert(delayCalls==1);
           if(mode==2 || mode==3) { if(inFlight>=0 && (t&1))ack(mode==2); }
           if(mode==4 && inFlight>=0) ack(1);
           if(mode==5) powerObserved(); // repeated notice, no acknowledgement
        }
        for(int pass=0;pass<64 && (count || inFlight>=0);pass++) {
           if(inFlight>=0)ack(mode!=1);
           if((mode==1 || mode==3) && count) {
               // Missing notification. Run one watchdog check at a time.
               Pending p=pending[--count];mockTime=fmax(mockTime,p.due);checkDue(p.ticket,p.step);
           }
        }
        drain();
        if(inFlight!=-1 || sequence.pending) fprintf(stderr,"mode=%d n=%d start=%d inFlight=%d pending=%d count=%d calls=%d\n",mode,n,start,inFlight,sequence.pending,count,delayCalls);
        assert(inFlight==-1 && !sequence.pending);
        assert(mockSaving==(start^(n&1)));
        assert(vc->native.selected==mockSaving && vc.selected==mockSaving);
        if(mode<=1 || mode==5) assert(delayCalls==((n&1)?1:2));
        render(tint,root,vc->native,video,movie,rec,exp);
        if(n==2)doubles++;
        powerDisappear(vc,NULL,NO);bursts++;
     }
     printf("PASS movie=%d initialCapture=%d bursts=%d taps=%d double=%d, both initial states, odd/even, 1..16, delayed/omitted/duplicate notices, capture flip\n",movie,rec,bursts,taps,doubles);
   }
   [tint clear];
   // Acknowledgement without a notification, after the 1-second probe.
   const unsigned lags[]={1,17,58,61,120,220,510,999,1010,1450,1790};
   int tests=0;
   for(int mv=0;mv<2;mv++) for(int rec=0;rec<2;rec++)
   for(int start=0;start<2;start++) for(int note=0;note<2;note++)
   for(unsigned k=0;k<sizeof(lags)/sizeof(*lags);k++){
      mockSaving=start;powerAppear(vc,NULL,NO);delayCalls=0;
      double origin=mockTime;
      render(tint,root,vc->native,video,mv,rec,NO);
      powerTap(vc,NULL,vc->native);
      advanceClock(origin+.0005);
      vc->native.selected=vc.selected=!mockSaving;
      render(tint,root,vc->native,video,mv,rec,NO);
      powerTap(vc,NULL,vc->native);
      advanceClock(origin+lags[k]/1000.);ack(note);
      render(tint,root,vc->native,video,mv,rec,NO);
      advanceClock(origin+1.85);
      assert(inFlight==start && delayCalls==2);
      ack(note);advanceClock(origin+4.0);
      assert(!sequence.pending && !count && mockSaving==start && vc->native.selected==start);
      render(tint,root,vc->native,video,mv,rec,NO);
      powerDisappear(vc,NULL,NO);tests++;
   }
   [tint clear];
   printf("PASS %d clocked double taps, 1..1790 ms readback lag with and without notification\n",tests);
   for(int k=0;k<6;k++){
      mockSaving=NO;powerAppear(vc,NULL,YES);delayCalls=0;
      powerTap(vc,NULL,vc->native);powerTap(vc,NULL,vc->native);
      assert(delayCalls==1 && inFlight==1 && count==1);
      if(k==0)powerDisappear(vc,NULL,YES);
      if(k==1)powerAppear(make(CCUILowPowerModuleViewController.class),NULL,YES);
      if(k==2)enabled=NO;
      if(k==3)mockTime+=2.;
      if(k==4)vc->native.window=nil;
      if(k==5)CCPResetPowerSync();
      ack(1);drain();assert(delayCalls==1 && !sequence.pending);
      vc->native.window=vc->native;enabled=YES;
   }
   mockSaving=NO;powerAppear(vc,NULL,NO);delayCalls=0;
   for(int i=0;i<10000;i++)powerTap(vc,NULL,vc->native);
   assert(count==1 && delayCalls==1);
   inFlight=-1;drain();assert(!sequence.pending && !count && delayCalls==1 && !vc->native.selected);
   powerTap(vc,NULL,vc->native);ack(1);drain();assert(delayCalls==2 && mockSaving);
   puts("PASS stale callback invalidation, disappearance, replacement, disabled, expiration, detached, explicit cancellation, 10000 queued taps on refusal with only one outstanding check and fresh tap recovery");
}
