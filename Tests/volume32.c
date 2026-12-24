#include "../Common/VolumeVisual.h"
#include <assert.h>
#include <stdint.h>
#include <stdio.h>

static uint32_t seed=0x323203u;
static uint32_t random32(void) {
    seed^=seed<<13;seed^=seed>>17;seed^=seed<<5;
    return seed;
}
static void inside(CCRect r,double w,double h) {
    assert(r.x>=-1e-8 && r.y>=-1e-8 && r.width>=0 && r.height>=0);
    assert(r.x+r.width<=w+1e-8 && r.y+r.height<=h+1e-8);
}
static double channel(CCVolumePicture art,double back,double poster,double frame) {
    double input=art.poster?poster:frame;
    return (1-art.shade)*(input*art.opacity + back*(1-art.opacity));
}
int main(void) {
    for(unsigned bits=0;bits<16;bits++) {
        bool wide=bits&1,ordered=bits&2,measured=bits&4,manual=bits&8;
        CCVolumePlane p=CCVVolumePlane(wide,ordered,measured,manual);
        assert((p==CCVFront)==(measured && (manual || (!wide&&!ordered))));
        assert((p==CCVWide)==(wide && !manual));
        assert((p==CCVNative)==(!wide && ordered && !manual));
        if(p==CCVUnderlay) assert(!measured);
        assert(CCVVolumeOriginal(wide,ordered,measured,manual)==(bits==1));
        CCVolumePicture q=CCVVolumePicture(wide,ordered);
        assert(q.poster==(!wide || !ordered));
        assert(q.opacity==1 && q.shade>=0 && q.shade<=.1);
    }
    assert(!CCVVolumeMeter(100,0,3,1,0,0).valid);
    assert(!CCVVolumeMeter(100,200,3,NAN,0,0).valid);
    for(unsigned f=0;f<=4;f++) {
        assert(!CCVVolumeLive(true,true,f));
        assert(CCVVolumeLive(true,false,f));
        assert(CCVVolumeLive(false,false,f)==(f>=2));
    }
    unsigned long long checked=0,noGhost=0,changes=0;
    for(unsigned j=0;j<2000000;j++) {
        unsigned flags=random32();bool wide=flags&1,expanded=flags&2;
        double scale=1+(random32()%3),shortSide=44+random32()%105;
        double longSide=shortSide+30+random32()%214;
        double w=wide?longSide:shortSide,h=wide?shortSide:longSide;
        double value=(double)((int)(random32()%12001)-1000)/10000;
        if(j%16==0) value=0;
        if(j%16==1) value=1;
        double expected=CCSliderClamp(value,0,1);
        CCVolumeMeter m=CCVVolumeMeter(w,h,scale,value,wide,expanded);
        assert(m.valid && m.alpha==(expanded?.22:.34));
        inside(m.fill,w,h);
        double actual=wide?m.fill.width:m.fill.height;
        assert(fabs(actual-expected*longSide)<=.5/scale+1.e-7);
        if(wide) assert(!m.fill.x && !m.fill.y && m.fill.height==h);
        else assert(!m.fill.x && fabs(m.fill.y+m.fill.height-h)<1.e-8 && m.fill.width==w);
        if(expected==0 || expected==1) assert(actual==expected*longSide);
        checked++;
        double frame=(random32()%256)/255.;
        CCVolumePicture a=CCVVolumePicture(true,true);
        double p=channel(a,0.,1.,frame),q=channel(a,1.,0.,frame);
        assert(p==q && p==channel(a,0.,0.,frame));
        noGhost++;
        // Binding and detaching, switching clips, failed / retried display
        // and a layout change during playback.
        bool active=false,live=false;
        for(int step=0;step<8;step++) {
            switch(step) {
                case 0: case 5: active=true;live=false;break;
                case 1: live=CCVVolumeLive(false,false,1);break;
                case 2: live=CCVVolumeLive(false,false,2);break;
                case 4: case 7: active=false;live=false;break;
                case 6: live=CCVVolumeLive(true,false,1);break;
            }
            CCVolumePicture picture=CCVVolumePicture(active,live);
            assert(picture.poster==(step!=2 && step!=3 && step!=6));
            changes++;
        }
    }
    printf("PASS %llu volume levels (horizontal, vertical, compact, expanded), 1x/2x/3x, endpoints, uniform tint and clipping\n",checked);
    printf("PASS %llu independent background/poster color changes and %llu poster lifecycle states (C model)\n",noGhost,changes);
}
