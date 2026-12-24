#include <stdio.h>
#include <assert.h>
#include "../Common/Spectrum106.h"
#include "../Common/Pulse105.h"
int main(void) {
    double widths[]={166,263,344,166,350},heights[]={166,162,166,256,345};
    unsigned cases=0;
    for(int i=0;i<5;i++) for(int knob=0;knob<=25;knob++) {
        double w=widths[i],h=heights[i];
        bool sheet=i==4;
        CCBand106 baseline={0};
        for(int dx=-120;dx<=120;dx+=20) for(int dy=-120;dy<=120;dy+=20)
        for(int l=10;l<=30;l++){
            CCPMusicValues v={.8,0,0,0,0,13,dx,dy,l*.05,0,44};
            CCPMusicValues neutral=CCNeutral106(v);
            CCPMusicFrames f=sheet?CCPMExpandFit(w,h).music:CCPMusicFit(w,h,neutral),orig=f;
            CCPMSpectrumSpace s=CCPMSpectrumFit(&f,w,h,sheet,true,knob);
            if(sheet) CCPMSheetAlbum103(&f,orig,true,knob,&s);
            else CCPMCompact103(&f,orig,neutral,w,h,0,true,knob,&s);
            CCPMExclusion ex=CCPMEffectSpace103(f,w,h,sheet,true,.2,true,(CCPMCornerRect){0},&s);
            if(!sheet)CCHeadroom106(&f,s,w,h);
            CCBand106 b=CCBandFit106(f,s,(CCPMCornerRect){0},ex,w,h,sheet,.2);
            if(!baseline.width) baseline=b;
            assert(b.x==baseline.x && b.width==baseline.width && b.top==baseline.top && b.height==baseline.height);
            assert(b.height>=10 && b.width>=60 && b.x+b.width*.5<=w && b.x>=b.width*.5);
            CCPMusicFrames rail=sheet?f:CCRail106(f,v,w,knob,b.top+b.height);
            assert(rail.seekY>=b.top+b.height && rail.seekX>=rail.length*.5 && rail.seekX+rail.length*.5<=w);
            if(!sheet && l==10) assert(rail.length<f.length);
            cases++;
        }
    }
    // Horizontal module with round art, a right-hand GIF and a thumb.
    for(int gif=35;gif<=56;gif++) {
        CCPMusicValues v={1,0,0,0,0,13,0,0,1,0,44};
        CCPMusicFrames f=CCPMusicFit(255,164,v),orig=f;
        CCPMSpectrumSpace s=CCPMSpectrumFit(&f,255,164,false,true,12);
        CCPMCornerRect r=CCPMCompact103(&f,orig,v,255,164,gif,true,12,&s);
        r=CCPMCornerFit98(&f,s,r,255,164);
        CCPMExclusion ex=CCPMEffectSpace103(f,255,164,false,true,.2,true,r,&s);
        double cap=32;
        unsigned n=CCPMSpectrumCount(f.length);
        for(unsigned j=0;j<n;j++)
            cap=fmin(cap,CCPMAlbumColumn76(ex,f.seekX-(n-1)*3.+6*j,s.height,0));
        CCHeadroom106(&f,s,255,164);
        CCBand106 b=CCBandFit106(f,s,r,ex,255,164,false,.2);
        assert(b.height>=22 && b.width>90);
        assert(b.x+b.width*.5<=r.x || b.top>=r.y+r.side);
        assert(b.x-b.width*.5>=ex.x+ex.r);
        if(gif==47)printf("255 x 164 model: old %.2f pt, new %.2f pt high\n",cap*s.height/32,b.height);
    }
    CCPulse105 p={0}; double v[4]={.035,0,0,0};
    CCBeat105(&p,v,4,1./60); assert(p.kick>.6);
    for(int i=0;i<120;i++) CCBeat105(&p,v,4,1./60);
    assert(p.serial==1 && p.kick<.001);
    printf("PASS 106: %u independent rail configurations and weak transient decay\n",cases);
}
