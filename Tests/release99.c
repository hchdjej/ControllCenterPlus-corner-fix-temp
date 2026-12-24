#include "../Common/MusicCorner98.h"
#include "../Common/MusicCorner99.h"
#include "../Prefs/MusicGesture.h"
#include <assert.h>
#include <stdio.h>
#include <string.h>

static unsigned compact, expanded, overflow;
static void validate(CCPMCornerRect slot,double w,double h,int points) {
    assert(slot.side>0 && slot.side<=points);
    double cx=slot.x+slot.side*.5, cy=slot.y+slot.side*.5;
    CCPMCornerRect image=CCPMCornerDraw99(points,slot.x+slot.side,slot.y,slot.side,slot.side);
    assert(image.side==points);
    assert(fabs(image.x+image.side*.5-cx)<1e-7);
    assert(fabs(image.y+image.side*.5-cy)<1e-7);
    assert(cx>0 && cy>0 && cx<w && cy<h);
    if(slot.side==points) {
        assert(fabs(slot.x-image.x)<1e-7 && fabs(slot.y-image.y)<1e-7);
    } else {
        assert(image.x<slot.x+1e-7 && image.y<slot.y+1e-7);
        overflow++;
    }
    // The panel must still contain the visible part of the image.
    assert(fmin(w,image.x+points)>fmax(0,image.x));
    assert(fmin(h,image.y+points)>fmax(0,image.y));
}
static void grid(double w,double h,int decor,int spectrum,double knob,int report) {
    CCPMusicValues v={.8,0,0,0,0,13,0,0,1,0,44};
    CCPMSettingGesture gesture={0};
    CCPMSettingUpdate(&gesture,50,false,0);
    for(int points=1;points<=300;points++) {
        assert(!CCPMSettingUpdate(&gesture,points,true,points).persist);
        assert(CCPMSettingUpdate(&gesture,points,false,points+.1).persist);
        assert(gesture.saved==points);
        CCPMusicFrames f=CCPMusicFit(w,h,v), header=f;
        CCPMSpectrumSpace space=CCPMSpectrumFit(&f,w,h,false,spectrum,knob);
        CCPMCornerRect reserved=CCPMCompact103(&f,header,v,w,h,gesture.saved,spectrum,knob,&space);
        CCPMCornerRect slot=CCPMCornerFit98(&f,space,reserved,w,h);
        CCPMEffectSpace103(f,w,h,false,decor&1,(decor&2)?.22:0,spectrum,slot,&space);
        assert(f.side==header.side);
        assert(!slot.side || slot.y+slot.side<=space.top+1e-6);
        validate(slot,w,h,points);
        if(report && (points==1 || points==50 || points==100 || points==300))
            printf("%.0fx%.0f 98 guide %.2f, GIF %d pt, anchor %.2f %.2f\n",w,h,slot.side,points,
                slot.x+.5*slot.side,slot.y+.5*slot.side);
        CCPMCornerRect manual=CCPMScreen95(430,932,points,139,40);
        assert(manual.side==points && fabs(manual.x-(430-points)*139./150.)<1e-7);
        assert(fabs(manual.y-(932-points)*.4)<1e-7);
        compact++;
    }
}
int main(void) {
    int dims[][2]={{344,166},{263,162},{166,166},{166,256}};
    for(int i=0;i<4;i++) grid(dims[i][0],dims[i][1],3,1,0,1);
    for (int width=124;width<=224;width+=4) for(int mode=0;mode<4;mode++) {
        CCSize tile=CCPMusicGrid(true,mode);
        double w=width+(tile.width-2)*(width*.5+9),h=width+(tile.height-2)*(width*.5+9);
        for(int decor=0;decor<4;decor++) for(int spectrum=0;spectrum<=1;spectrum++)
            for(int k=0;k<3;k++) grid(w,h,decor,spectrum,(double[]){0,12,25}[k],0);
    }
    for(int w=240;w<=420;w+=10) for(int h=244;h<=364;h+=10) {
        CCPMExpanded sheet=CCPMExpandFit(w,h);
        assert(sheet.music.side>0 && sheet.routeY>29);
        for(int p=1;p<=300;p++) {
            double edge=fmin(p,sheet.routeY-29);
            validate((CCPMCornerRect){w-7-edge,7,edge},w,h,p);
            expanded++;
        }
    }
    assert(CCPMCornerDraw99(100,180,10,0,50).side==0);
    assert(CCPMCornerDraw99(NAN,180,10,30,30).side==0);
    assert(CCPMCornerDraw99(1,NAN,10,30,30).side==0);
    assert(CCPMCornerDraw99(0,180,10,30,30).side==0);
    assert(CCPMCornerDraw99(350,180,10,30,30).side==300);
    printf("PASS %u compact, %u expanded, %u larger than reserved slot. Exact 1..300 pt and 98 anchors.\n",compact,expanded,overflow);
}
