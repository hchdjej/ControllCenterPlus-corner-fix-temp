#include "../Common/ModuleGIFReuse119.h"
#include "../Common/ModuleGIFBudget.h"
#include "../Common/ModuleGIFPlayback.h"
#include <assert.h>
#include <stdio.h>

static void hosts(void) {
    // Exercise high-index dynamic slots and every pair of low-index masks.
    for (int i=CCGIFFlashlight;i<CCGIFCount;i++) {
        CCGIFMask flag=CCGIFBit(i);
        assert(CCGIFKnownHosts119(flag,flag,true));
        assert(!CCGIFKnownHosts119(flag,~flag,true));
        assert(!CCGIFKnownHosts119(flag,flag,false));
    }
    for (unsigned i=0;i<256;i++) for (unsigned j=0;j<256;j++) {
        CCGIFMask wanted=(CCGIFMask)i<<CCGIFFlashlight;
        CCGIFMask known=(CCGIFMask)j<<CCGIFFlashlight;
        assert(CCGIFKnownHosts119(wanted,known,true)==(i && !(i&~j)));
        assert(!CCGIFKnownHosts119(wanted,known,false));
    }
}

static void parked(void) {
    assert(CCGIFRecentMS119>0 && CCGIFRecentMS119<=1000);
    assert(CCGIFRecentCount119==4);
    for (int large=0;large<2;large++) {
        size_t max=(large?8u:4u)<<20;
        for (size_t used=0;used<max;used+=4096) {
            assert(CCGIFCanPark119(used,3,max-used,large));
            assert(!CCGIFCanPark119(used,3,max-used+1,large));
            assert(!CCGIFCanPark119(used,4,1,large));
            assert(!CCGIFCanPark119(used,0,0,large));
            assert(!CCGIFCanPark119(used,0,SIZE_MAX,large));
        }
        assert(!CCGIFCanPark119(max,0,1,large));
        assert(!CCGIFCanPark119(SIZE_MAX,0,1,large));
        // Count eligible handoffs for the same physical image. A change
        // in slot count, pressure, or available quality must never allow
        // a previously reduced atlas to replace a higher quality one.
        for (int n=2;n<=2000;n++) {
            CCPMArtHeader h=CCGIFSharpInput(n,512,large);
            size_t length=CCGIFLength(h);
            for (int count=1;count<=64;count++) {
                size_t share=CCGIFShare114(0,count,large,false);
                CCPMArtHeader fit=CCGIFFit114(h,share);
                size_t grant=fit.side?share:0;
                size_t bytes=fit.side?CCGIFLength(fit):length;
                assert(bytes && bytes<=share);
                assert(CCGIFReuse119(bytes,grant,share,false));
                assert(!CCGIFReuse119(bytes,grant,share,true));
                assert(!CCGIFReuse119(bytes,grant,bytes-1,false));
                assert(CCGIFReuse119(bytes,grant,share+1,false)==!grant);
                if (grant) assert(!CCGIFReuse119(bytes,grant,share-1,false));
            }
        }
    }
}

int main(void) {
    hosts();parked();
    assert(CCGIFPreferredHz(10,120)==120 && CCGIFPreferredHz(10,60)==60);
    puts("PASS 119 GIF: host coverage, four-item 4/8 MiB handoff, pressure, quality and 60/120 Hz");
}
