#include "../Common/AlbumInk103.h"
#include "../Common/MusicCorner98.h"
#include "../Common/MusicBars.h"
#include <assert.h>
#include <stdio.h>

#define CHECK(c) do {if(!(c)){fprintf(stderr,"FAIL %s at %g x %g, side=%g original=%g knob=%g spectrum=%d scale=%g\n",#c,w,h,f.side,original.side,knob,spectrum,v.scale);assert(c);}}while(0)
static unsigned compactCount,sheetCount,inkCount;
static const double eps=1e-6;
static void grid(double w,double h,bool expanded,double knob,bool spectrum,double size,double requested) {
    CCPMusicValues v={size,0,0,0,0,13,0,0,1,0,44};
    CCPMExpansion target={.target=expanded};
    CCPMExpanded sheet;
    CCPMusicFrames original=CCPMVisibleFrames(&target,w,h,v,&sheet),f=original;
    CHECK(f.side>0);
    CCPMSpectrumSpace space=CCPMSpectrumFit(&f,w,h,expanded,spectrum,knob);
    CCPMCornerRect corner={0};
    if (expanded) {
        CCPMSheetAlbum103(&f,original,spectrum,knob,&space);
        ++sheetCount;
    } else {
        corner=CCPMCompact103(&f,original,v,w,h,requested,spectrum,knob,&space);
        corner=CCPMCornerFit98(&f,space,corner,w,h);
        ++compactCount;
    }
    CHECK(f.side==original.side);
    double half=f.side*.5;
    CHECK(f.coverX>=half-eps && f.coverX+half<=w+eps && f.coverY>=half-eps);
    CHECK(f.coverY+half<=f.seekY-knob*.5+eps);
    CHECK(f.labelWidth>0 && f.labelX>=0 && f.labelX+f.labelWidth<=w+eps);
    bool tall=!expanded && CCPMusicPortrait(w,h);
    CHECK(tall?f.coverY+half<=f.labelY-ceil(1.22*f.font)-1.5+eps:f.coverX+half<=f.labelX+eps);
    for(unsigned type=0;type<3;type++) {
        CCPMSpectrumSpace sp=space;
        CCPMExclusion ex=CCPMEffectSpace103(f,w,h,expanded,type==2,type?.4:0,spectrum,corner,&sp);
        if (spectrum) {
            CHECK(sp.height>=2 && sp.height<=32);
            CHECK(sp.top+sp.height<=f.seekY-knob*.5+eps);
            CHECK(f.labelY+ceil(1.22*f.font)+1.5<=sp.top+eps);
            CHECK(corner.y+corner.side<=sp.top+eps || !corner.side);
            if (!ex.r) CHECK(f.coverY+half<=sp.top+eps);
            else {
                CHECK(ex.r>=half && ex.x==f.coverX && ex.y==f.coverY);
                CHECK(ex.y+ex.r<=ex.base-2+eps && ex.x+ex.r<=f.labelX+eps);
                CHECK(CCPMAlbumColumn76(ex,ex.x,sp.height,expanded?f.side:0)>=2);
            }
        } else CHECK(!sp.height && !ex.r);
        if (expanded) {
            double edge=fmax(16,22*f.side/76.);
            double y=CCPMBadgeTop103(f,edge,sp,ex);
            CHECK(y>=0 && y+edge<=(ex.r?ex.base-2:sp.top)+eps);
            CCPMExpanded e=sheet;
            if (spectrum || knob>0) CCPMSpectrumSheet(&e,f,sp);
            CHECK(e.seekHit>0 && e.routeY>=22 && e.music.side==original.side);
        }
    }
}

static void effects(void) {
    const double sizes[]={12,32.6,44,51.2,76,79.2,105};
    for(unsigned i=0;i<sizeof(sizes)/sizeof(*sizes);i++)
    for(int room=0;room<=64;room++) for(int bits=0;bits<8;bits++)
    for(int width=0;width<=10;width++) for(int strength=3;strength<=25;strength++) {
        double side=sizes[i],margin=side*.5+room*.5,unit=side/64;
        double weight=width?width:.05,drive=strength*.1;
        bool ring=bits&1,progress=bits&2,zoom=bits&4;
        CCPMAlbumInk103 ink=CCPMFitInk103(side,margin,ring,progress,weight,drive,zoom?drive:0);
        assert(ink.peak>=1 && ink.peak<=1.22 && (zoom || ink.peak==1));
        assert(ink.peak*side*.5<=margin+eps);
        if (ring) {
            assert(ink.start>0 && ink.reach>0 && ink.reach<=1);
            double end=CCPMTip76(ink.start,1,drive,ink.reach);
            assert(end>CCPMTip76(ink.start,0,drive,ink.reach));
            assert((end+2.2)*unit*ink.peak<=margin+eps);
            if (progress) assert(ink.start-ink.progressOuter>=3-eps);
        }
        if (progress) {
            assert(ink.progressOuter>weight);
            assert(ink.progressOuter*unit*ink.peak<=margin+eps);
        } else assert(!ink.progressOuter);
        ++inkCount;
    }
}
static void extremeOffsets(void) {
    unsigned count=0;
    for(int width=124;width<=224;width+=2) for(int mode=0;mode<4;mode++) {
        CCSize g=CCPMusicGrid(true,mode);
        double w=width+(g.width-2)*(width*.5+9),h=width+(g.height-2)*(width*.5+9);
        for(int n=0;n<16;n++) for(int time=-120;time<=120;time+=10) {
            CCPMusicValues v={1.8,0,0,0,0,n&1?30:10,n&2?120:0,time,n&4?1.5:.5,n&8?-120:120,44};
            CCPMusicFrames original=CCPMusicFit(w,h,v);
            double knob=25;
            for(int spectrum=0;spectrum<2;spectrum++) {
                CCPMusicFrames f=original;
                CCPMSpectrumSpace sp=CCPMSpectrumFit(&f,w,h,false,spectrum,knob);
                CCPMCompact103(&f,original,v,w,h,50,spectrum,knob,&sp);
                CHECK(f.side==original.side);
                CHECK(f.coverY+f.side*.5<=sp.top+eps);
                CHECK(f.labelY+ceil(f.font*1.22)+1.5<=sp.top+eps);
                CHECK(!spectrum || sp.height>=1);
                ++count;
            }
        }
    }
    printf("PASS %u maximum thumb and control offset cases\n",count);
}
int main(void) {
    extremeOffsets();
    for(int width=124;width<=224;width++) for(int mode=0;mode<4;mode++) {
        CCSize g=CCPMusicGrid(true,mode);
        double w=width+(g.width-2)*(width*.5+9),h=width+(g.height-2)*(width*.5+9);
        for(int k=0;k<=25;k++) for(int s=0;s<2;s++)
        for(int v=0;v<3;v++) for(int gif=0;gif<=2;gif++)
            grid(w,h,false,k,s,(double[]){.6,.8,1.8}[v],gif*50);
    }
    for(int w=218;w<=438;w+=5) for(int h=225;h<=450;h+=5)
        for(int k=0;k<=25;k++) for(int s=0;s<2;s++) grid(w,h,true,k,s,.8,0);
    effects();
    printf("PASS 103: %u compact and %u expanded layouts with original cover dimensions, %u ink limits\n",compactCount,sheetCount,inkCount);
}
