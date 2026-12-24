#include "../Common/MusicCompact97.h"
#include "../Common/AlbumInk103.h"
#include <assert.h>
#include <stdio.h>
#define check(expr) do { if (!(expr)) {fprintf(stderr,"failure %s w%g h%g gif%g spectrum%d decorated%d knob%g art%g,%g,%g text%g,%g,%g gif%g,%g,%g top%g seek%g\n",#expr,w,h,requested,spectrum,decorated,knob,f.coverX,f.coverY,f.side,f.labelX,f.labelY,f.labelWidth,r.x,r.y,r.side,sp.top,f.seekY);assert(expr);} }while(0)
static unsigned count;
static const CCPMusicValues defaults={.8,0,0,0,0,13,0,0,1,0,44};
static void layout(double w,double h,double requested,int spectrum,int decorated,double knob,CCPMusicValues v,int reference){
    CCPMusicFrames f=CCPMusicFit(w,h,v),header=f;
    CCPMSpectrumSpace sp=CCPMSpectrumFit(&f,w,h,0,spectrum,knob);
    CCPMusicFrames old=f;
    CCPMCornerRect r=CCPMCompact103(&f,header,v,w,h,requested,spectrum,knob,&sp);
    double eps=.00001,half=f.side*.5,line=ceil(1.22*f.font)+1.5;
    int tall=CCPMusicPortrait(w,h);
    check(f.side==header.side);
    check(f.side>0 && f.coverX>=half-eps && f.coverY>=half-eps && f.coverX+half<=w+eps);
    check(f.labelWidth>0 && f.labelX>=0 && f.labelWidth+f.labelX<=w+eps);
    check(f.seekY==old.seekY && f.timeY==old.timeY && f.buttonY==old.buttonY && f.length==old.length);
    check(r.side>=0 && r.side<=requested+eps);
    if (r.side>0) {
        check(fabs(w-r.x-r.side-r.y)<eps);
        check(r.x>=f.coverX+half-eps || r.y>=f.coverY+half-eps || r.y+r.side<=f.coverY-half+eps);
        check(r.x>=f.labelX+f.labelWidth-eps || r.y+r.side<=f.labelY-line+eps);
        check(r.y+r.side<=sp.top+eps);
    }
    if (reference) {
        printf("%.0fx%.0f spectrum=%d %.1f -> %.1f pt at (%.1f, %.1f), GIF %.1f, title %.1f\n",w,h,spectrum,old.side,f.side,f.coverX,f.coverY,r.side,f.labelWidth);
        check(f.side==header.side && r.side>=30 && f.labelWidth>=40);
    }
    if (w>=140 && h>=140 && v.timeY==0 && v.buttonY==0 && v.font==13) {
        check(requested==0 || r.side>0);
        check(f.coverY+half<=sp.top+eps);
        check(tall?f.labelY-line>=f.coverY+half-eps:f.labelX>=f.coverX+half-eps);
    }
    if (decorated) {
        double room=fmin(fmin(f.coverX,w-f.coverX),fmin(f.coverY,f.seekY-f.coverY-6));
        if (spectrum) room=fmin(room,sp.top-f.coverY-1);
        room=fmin(room,tall?f.labelY-f.coverY-ceil(f.font*1.22)-2:f.labelX-f.coverX-2);
        CCPMExclusion ex=CCPMEffectSpace103(f,w,h,false,true,0,spectrum,r,&sp);
        room=ex.r?ex.r:fmax(half,room-1);
        CCPMAlbumInk103 ink=CCPMFitInk103(f.side,room,decorated&1,true,3,1,v.scale>1?2.5:0);
        check(f.side*ink.peak<=room*2+eps);
        check(ink.progressOuter*f.side*ink.peak/64<=room+eps);
        if (decorated&1) check((CCPMTip76(ink.start,1,1,ink.reach)+2.2)*f.side*ink.peak/64<=room+eps);
    }
    count++;
}
int main(void){
    int sizes[][2]={{166,256},{344,166},{263,162},{166,166}};
    for(int i=0;i<4;i++) for(int s=0;s<=1;s++)
        layout(sizes[i][0],sizes[i][1],50,s,0,0,defaults,1);
    for(int width=124;width<=224;width+=4)for(int mode=0;mode<4;mode++){
        CCSize tile=CCPMusicGrid(true,mode);
        double w=width+(tile.width-2)*(width*.5+9),h=width+(tile.height-2)*(width*.5+9);
        for(int d=0;d<4;d++) for(int s=0;s<2;s++)for(int k=0;k<4;k++)
        for(int m=0;m<5;m++) for(int p=0;p<=128;p++){
            CCPMusicValues v=defaults;
            if(p<128) {
                v.scale=p&1?.6:1.8;
                v.artX=p&2?90:-90;v.artY=p&4?90:-90;
                v.textX=p&8?120:-120;v.textY=p&16?120:-120;
                if(p&32){v.timeY=p&64?120:-120;v.buttonY=-120;v.font=30;}
            }
            layout(w,h,(double[]){0,1,35,50,300}[m],s,d,(double[]){0,5,12,25}[k],v,0);
        }
    }
    printf("PASS %u compact layouts with GIF, cover, text and controls\n",count);
}
