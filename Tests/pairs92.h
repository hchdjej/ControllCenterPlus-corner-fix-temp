// Force an intervening layout after every single callback. The visible
// pair and transforms must remain coherent regardless of delivery order.
int main(void){
    init92();
    int i=10; CCGIFMask bit=CCGIFBit(i);
    shown=true;enabled=badgeWanted=badgeAttached=bit;
    onVariants=offVariants=badgeOn=badgeOff=bit;
    configureBoth();assert(n==2);
    complete(1,false);assert(!ready && !badgeReady && !published);
    complete(0,false);assert(ready==bit && badgeReady==bit && published==1);
    int swaps=0;
    for(int k=0;k<40000;k++){
        int *l=frames[i],*r=badgeFrames[i];
        double x=offsetX[i],y=badgeLayout[i].y;
        activeSlots^=bit;
        int m=(activeSlots&bit)?1:2;
        configureBoth();assert(n==2);
        int first=(k>>1)&1;
        complete(first,false);assert(n==1);
        assert(frames[i]==l && badgeFrames[i]==r && x==offsetX[i] && y==badgeLayout[i].y);
        options[24*i+4*m+1].value=50+k%300;
        options[24*i+4*(m+3)+3].value=(k%117)-58;
        configureBoth();assert(n==1);
        if(k%3==0){
            complete(0,true);assert(n==1 && queue[0].timer);
            assert(frames[i]==l && badgeFrames[i]==r);
            complete(0,false);assert(n==1 && !queue[0].timer);
        }
        complete(0,false);
        assert(!n && frames[i]==&identifiers[i][m] && badgeFrames[i]==&identifiers[i][m+3]);
        assert(scales[i]==50+k%300 && badgeLayout[i].y==(k%117)-58);
        swaps++;
    }
    // Two failures per side. Publish stock for failed assets, with no spinning.
    activeSlots^=bit;configureBoth();assert(n==2);
    complete(0,true);complete(0,true);assert(n==2);
    complete(0,false);complete(0,false);assert(n==2);
    complete(1,true);complete(0,true);
    assert(!ready && !badgeReady && !n);
    for(int k=0;k<1000;k++)configureBoth();
    assert(!n);
    clean92();shown=true;configureBoth();drain();assert(ready==bit && badgeReady==bit);
    // Change state and come back before the next coalesced configuration.
    activeSlots^=bit;configureBoth();assert(n==2);
    activeSlots^=bit;complete(0,false);activeSlots^=bit;configureBoth();
    drain();validate92();assert(!selections[i].waiting && ready==bit && badgeReady==bit);
    // Cancel a delayed retry, then close while a real result is pending.
    activeSlots^=bit;configureBoth();complete(1,true);clean92();
    // Right returns to stock while left is loading, then vice versa.
    shown=true;activeSlots=0;configureBoth();drain();activeSlots=bit;
    options[24*i+16].key=nil;configureBoth();assert(n==1 && badgeFrames[i]);
    drain();assert(ready==bit && !badgeReady);
    activeSlots=0;options[24*i+8].key=nil;configureBoth();assert(n==1 && frames[i]);
    drain();assert(!ready && badgeReady==bit);clean92();
    // One unreadable file must never hide its healthy peer or re-use the
    // previous state's image. Retry each side independently and at most once.
    init92();
    for(int broken=0;broken<2;broken++){
        shown=true;activeSlots=0;configureBoth();drain();
        activeSlots=bit;configureBoth();
        unsigned prior=retried;
        while(n){int j=queue[0].side;complete(0,j==broken);}
        assert(retried==prior+1);
        assert(frames[i]==(broken==0?nil:&identifiers[i][1]));
        assert(badgeFrames[i]==(broken==1?nil:&identifiers[i][4]));
        for(int k=0;k<500;k++)configureBoth();
        assert(!n);
        activeSlots=0;configureBoth();drain();activeSlots=bit;configureBoth();drain();
        assert(frames[i] && badgeFrames[i]);
        clean92();
    }
    // Disabling everything while still open cancels pending events in one sweep.
    shown=true;activeSlots=0;configureBoth();assert(n==2);
    complete(0,false);configured=false;configureBoth();drain();
    assert(!ready && !badgeReady && !selections[i].waiting);
    configured=true;
    // All 64 slots including independently configured defaults and empty overrides.
    init92();
    for(int k=0;k<60000;k++){
        uint64_t x=rnd92();
        shown=(x%19)!=0;
        if(k%9==0) enabled=rnd92();
        if(k%7==0) attachedButtons=rnd92();
        if(k%11==0) badgeWanted=rnd92();
        if(k%3==0) badgeAttached=rnd92();
        if(k%13==0)onVariants=rnd92();
        if(k%17==0)offVariants=rnd92();
        if(k%5==0)badgeOn=rnd92();
        if(k%11==0)badgeOff=rnd92();
        activeSlots=rnd92();
        configureBoth();
        while(n>150)complete(rnd92()%n,rnd92()%11==0);
        if(n)complete(rnd92()%n,rnd92()%11==0);
        validate92();
    }
    clean92();
    printf("PASS %d alternating two-sided transitions, 60000 mixed configurations, %u retries, %u stale callbacks rejected. Stock, resize, rapid reversal and close verified.\n",swaps,retried,stale);
}
