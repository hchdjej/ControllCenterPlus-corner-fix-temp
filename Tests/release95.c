#include "../Common/CornerGIF.h"
#include "../Common/CCPMContinuity.h"
#include "../Common/MusicBars.h"
#include "../Common/CCPMAlbumLayout76.h"
#include <assert.h>
#include <stdio.h>

static void placements(void) {
    for(int k=0;k<10000;k++){
        bool held=false;
        for(int i=0;i<=100;i++) {
            held=CCPMHoldCorner95(held,1-i*.01);
            if(i>=4)assert(held);
        }
        assert(CCPMHoldCorner95(held,NAN) && CCPMHoldCorner95(held,-1));
        for(int i=0;i<=100;i++) {
            held=CCPMHoldCorner95(held,i*.01);
            assert(held==(i<100));
        }
    }
    puts("PASS 10000 interactive closes and returns");
    for (int i=0;i<64;i++)
        assert(CCPMCornerCanMount95(i&1,i&2,i&4,i&8,i&16,i&32)==(i==33));
    int screens[][2]={{320,568},{390,844},{430,932},{1024,1366}};
    for(int k=0;k<8;k++){
        double w=screens[k/2][k%2], h=screens[k/2][1-k%2];
        for(int side=1;side<=300;side++) {
            double last=-1;
            for(int x=0;x<=150;x++) {
                CCPMCornerRect r=CCPMScreen95(w,h,side,x,0);
                assert(r.y==0 && r.x>last && r.x+side<=w);
                if(x==150) assert(r.x==w-side);
                if(x==0) assert(r.x==0);
                last=r.x;
            }
            assert(CCPMScreen95(w,h,side,220,120).y==h-side);
        }
    }
    puts("PASS 64 host states and 362400 horizontal GIF positions");
}

static void albums(void) {
    int dims[][2]={{263,162},{256,166},{343,166},{166,166},{169,256},{390,450}};
    CCPMusicValues v={.8,0,0,0,0,13,0,0,1,0,44};
    unsigned n=0;
    for(int i=0;i<6;i++)for(int spectrum=0;spectrum<=1;spectrum++)for(int ring=0;ring<=1;ring++){
        double w=dims[i][0],h=dims[i][1];
        bool expanded=i==5;
        CCPMusicFrames f=expanded?CCPMExpandFit(w,h).music:CCPMusicFit(w,h,v),orig=f;
        CCPMSpectrumSpace space=CCPMSpectrumFit(&f,w,h,expanded,spectrum,12);
        double seek=f.seekY;
        CCPMExclusion ex=CCPMFrameAlbum95(&f,orig,w,h,expanded,spectrum,ring,true,12,&space);
        assert(f.seekY==seek && f.labelX==orig.labelX && f.buttonY==orig.buttonY);
        double near=fmin(fmin(f.coverX,w-f.coverX),fmin(f.coverY,f.seekY-f.coverY-6));
        if(spectrum) near=fmin(near,space.top-f.coverY-1);
        double label=!expanded&&CCPMusicPortrait(w,h)?f.labelY-f.coverY-ceil(f.font*1.22)-2:f.labelX-f.coverX-2;
        double room=ex.r>0?ex.r:fmax(f.side*.5,fmin(near,label)-1);
        assert(room<=label+1 && room<=f.coverX && room<=f.coverY && f.coverY+room<=f.seekY-5);
        for(int flags=0;flags<=3;flags++)for(unsigned mode=1;mode<MBModeCount;mode++) {
            bool zoom=flags&1,progress=flags&2;
            double reach=0,peak=zoom?1.22:ring?1.:1.056;
            double size=ring?CCPMRingDisc76(f.side,room,progress,3,1,peak,&reach):
                MBDisc(f.side,CCPMDiscSide(f.side,room,0,progress,3,1,zoom),room,mode,zoom);
            double unit=size*peak/(2*MBRadius(mode));
            assert(size>0 && size*peak<=room*2+1.e-6);
            if (!ring && !flags && mode==MBGalaxy) {
                printf("%.0fx%.0f spectrum=%d configured=%.2f cover=%.2f canvas=%.2f pt\n",w,h,spectrum,orig.side,size,room*2);
                if (i<3) assert(fabs(size-orig.side)<.001);
            }
            MBContour c=MBContourFit(mode,(room-1)/unit);
            assert(MBWeight95(c,mode)>0 && MBWeight95(c,mode)<=1.08);
            for(int k=0;k<360;k++) {
                double a=k*MBTau/360,rad=MBRange(mode);
                double x=rad*cos(a),y=rad*sin(a);
                MBProject95(c,&x,&y);
                assert(hypot(x,y)*unit<=room-1+1e-6);
                assert(fabs(x*sin(a)-y*cos(a))<1e-6);
                n++;
            }
        }
    }
    printf("PASS %u radial samples, 8 styles in 6 layouts including 3x2 and expanded\n",n);
}
int main(void){ placements(); albums(); }
