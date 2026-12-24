#include "../Common/MusicCorner98.h"
#include <assert.h>
#include <stdio.h>

static unsigned layouts;
static void check(double w,double h,int spectrum,int decor,int variant,double requested,int sample) {
    CCPMusicValues v={.8,0,0,0,0,13,0,0,1,0,44};
    if (variant>=0) {
        v.scale=variant&1?1.8:.6;
        v.artX=variant&2?90:-90;
        v.artY=variant&4?90:-90;
        v.textX=variant&8?120:-120;
        v.textY=variant&16?120:-120;
        if (variant&32){v.font=30;v.timeY=variant&64?120:-120;v.buttonY=-120;}
    }
    double knob=variant<0?0:variant%26;
    CCPMusicFrames f=CCPMusicFit(w,h,v),header=f;
    CCPMSpectrumSpace space=CCPMSpectrumFit(&f,w,h,0,spectrum,knob);
    CCPMCornerRect old=CCPMCompact103(&f,header,v,w,h,requested,spectrum,knob,&space);
    CCPMusicFrames prior=f;
    CCPMCornerRect r=CCPMCornerFit98(&f,space,old,w,h);
    CCPMEffectSpace103(f,w,h,false,decor&1,(decor&2)?.22:0,spectrum,r,&space);
    assert(f.side==header.side);
    assert(!r.side || r.y+r.side<=space.top+1e-6);
    assert(f.seekX==prior.seekX && f.seekY==prior.seekY && f.length==prior.length);
    assert(f.timeY==prior.timeY && f.buttonY==prior.buttonY && f.buttonSide==prior.buttonSide && f.step==prior.step);
    assert(f.coverX==prior.coverX && f.coverY==prior.coverY && f.side==prior.side);
    assert(f.labelX==prior.labelX && f.labelY==prior.labelY && f.labelWidth>0);
    assert(f.labelWidth>=fmin(32,prior.labelWidth)-.00001);
    assert(r.side==old.side && r.side<=requested && r.side>=0);
    if (r.side>0) {
        double e=1e-5,half=f.side/2,line=ceil(f.font*1.22)+1.5;
        assert(r.x>=0 && r.y>=0 && r.x+r.side<=w+e && r.y+r.side<=space.top+e);
        assert(r.x>=f.coverX+half-e || r.y>=f.coverY+half-e || r.y+r.side<=f.coverY-half+e);
        assert(r.x>=f.labelX+f.labelWidth-e || r.y+r.side<=f.labelY-line+e);
    } else assert(f.labelWidth==prior.labelWidth);
    if (sample) {
        double u=(r.x+r.side*.5)/w,y=(r.y+r.side*.5)/h;
        printf("grid %g x %g, requested %g, spectrum %d, GIF side %.1f, center %.1f%% / %.1f%%, title %.1f\n",
               w,h,requested,spectrum,r.side,100*u,100*y,f.labelWidth);
        assert(r.side>=30 && u>=.68 && u<=.89 && y>=.10 && y<=.35);
    }
    layouts++;
}
int main(void){
    int formats[][2]={{344,166},{263,162},{166,166},{166,256}};
    for(int i=0;i<4;i++) for(int s=0;s<2;s++) for(int d=50;d<=100;d+=50)
        check(formats[i][0],formats[i][1],s,3,-1,d,1);
    for(int width=124;width<=224;width+=4) for(int mode=0;mode<4;mode++){
        CCSize tile=CCPMusicGrid(true,mode);
        double w=width+(tile.width-2)*(width*.5+9),h=width+(tile.height-2)*(width*.5+9);
        for(int d=0;d<4;d++) for(int s=0;s<2;s++) for(int v=-1;v<128;v++)
            for(int j=0;j<6;j++) check(w,h,s,d,v,(double[]){0,1,35,50,100,300}[j],0);
    }
    for (int i=0;i<64;i++) {
        bool local=i&1,opening=i&2,shown=i&4,member=i&8,parked=i&16,visible=i&32;
        bool early=CCPMStageCorner98(local,opening,shown,member,parked,visible);
        if (!shown || !member) assert(!early);
        if (shown && member && opening) assert(early);
        if (!opening && !local) assert(!early);
        for(int mask=0;mask<16;mask++){
            bool ok=CCPMCornerCanMount95(visible||early,parked&&!early,mask&1,mask&2,mask&4,mask&8);
            if (mask!=8) assert(!ok);
            else if (opening && shown && member) assert(ok);
        }
    }
    printf("PASS %u pinned layouts and 1024 mount decisions\n",layouts);
}
