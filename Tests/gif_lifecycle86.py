"""v86 left-side lifecycle assertions against the shared v92 two-side scheduler."""
from selection92 import run
run(r'''
int main(void) {
    init92();
    assert(CCGIFBit(-1)==0 && CCGIFBit(64)==0 && CCGIFBit(63)==(UINT64_C(1)<<63));
    assert(CCGIFTarget("com.apple.control-center.Appearance")==13);
    assert(CCGIFTarget("com.apple.control-center.CellularData")<0);
    assert(CCGIFTarget("com.apple.control-center.Connectivity")==-2);
    assert(CCGIFTarget("com.apple.accessibility.controlcenter.text.size")==32);
    assert(CCGIFTarget("com.apple.mediaremote.controlcenter.nowplaying")==18);
    assert(CCGIFTarget("com.apple.control-center.FlashlightModule")==8);
    assert(CCGIFTarget("com.apple.control-center.QRCode")==9);
    assert(CCGIFTarget("CameraModule.bundle")==24);
    assert(CCGIFTarget("com.apple.control-center.QuickNoteModule")==27);
    assert(CCGIFTarget("com.fake.CameraModule")==-1);
    shown=true;enabled=UINT64_MAX;
    configureBoth();assert(n==64);drain();assert(ready==UINT64_MAX);
    onVariants=offVariants=CCGIFBit(13);
    options[24*13+5].value=170;options[24*13+9].value=40;
    configureBoth();assert(n==1);
    activeSlots=CCGIFBit(13);configureBoth();assert(n==2);
    assert(scales[13]==100);
    complete(1,false);complete(0,false);assert(frames[13]==&identifiers[13][1] && scales[13]==170);
    activeSlots=0;configureBoth();drain();assert(frames[13]==&identifiers[13][2]);
    offVariants=0;configureBoth();drain();assert(frames[13]==&identifiers[13][0]);
    options[24*13].key=nil;configureBoth();drain();assert(!frames[13]);
    clean92();
    bool master=true;
    CCGIFMask mask=UINT64_MAX;
    for(int mode=0;mode<2;mode++){
        remote=mode;
        for(int j=0;j<200000;j++){
            int slot=rnd92()%64;
            uint64_t r=rnd92();
            if(r%13==0)master=!master;
            if(r%5==0)shown=!shown;
            if(r%3==0)mask=rnd92();
            enabled=master?mask:0;
            if(r%7==0)attachedButtons=rnd92();
            if(r%2==0)activeSlots^=CCGIFBit(slot);
            if(r%11==0)onVariants=rnd92();
            if(r%17==0)offVariants=rnd92();
            options[24*slot+1].value=(r>>7)%500;
            options[24*slot+2].value=(int)((r>>10)%255)-128;
            configureBoth();
            for(int x=0;x<3 && n && (n>100 || (r&4));x++) complete(rnd92()%n,rnd92()%17==1);
            validate92();
        }
        clean92();
    }
    assert(stale && failed && accepted && refreshed==UINT64_MAX && cancelled);
    printf("PASS 400000 simulated updates, %u stale replies ignored, %u load failures, %u deliveries, 64 slots and volume-only process.\n",stale,failed,accepted);
}
''')
