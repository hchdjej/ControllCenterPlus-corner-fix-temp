"""v88 right-side lifecycle assertions against the shared v92 scheduler."""
from selection92 import run
run(r'''
int main(void) {
    init92();
    CCGIFMask allowed=0;
    for(int i=0;i<64;i++)if(CCGIFHasRight(i))allowed|=CCGIFBit(i);
    shown=true;
    badgeAttached=badgeWanted=badgeOn=badgeOff=CCGIFBit(13);
    configureBoth();activeSlots=badgeOn;configureBoth();assert(n==2);
    options[24*13+17].value=137;configureBoth();
    complete(1,false);complete(0,false);
    assert(badgeFrames[13]==&identifiers[13][4] && badgeLayout[13].scale==137);
    badgeOn=0;configureBoth();complete(0,false);assert(badgeFrames[13]==&identifiers[13][3]);
    badgeAttached=0;configureBoth();assert(!badgeReady && !n);
    for(int t=0;t<240000;t++){
        uint64_t x=rnd92();
        if(x%7==0)badgeWanted=rnd92()&allowed;
        if(x%11==0)badgeAttached=rnd92()&allowed;
        if(x%3==0)activeSlots=rnd92();
        if(x%13==0)badgeOn=rnd92();
        if(x%17==0)badgeOff=rnd92();
        if(x%37==0)shown=!shown;
        int i=x%64;
        options[24*i+14].value=(int)(x%201)-100;
        if(x%5==0)options[24*i+12].key=x&1?&identifiers[i][3]:nil;
        configureBoth();
        validate92();
        for(int k=0;k<3 && n && (n>100 || (x&2));k++)complete(rnd92()%n,rnd92()%33==0);
    }
    clean92();
    assert(stale>0 && failed>0 && accepted>0);
    printf("PASS 240000 right-side updates, %u stale loads ignored, %u errors handled, %u delivered. No GIF retained on close.\n",stale,failed,accepted);
}
''')
