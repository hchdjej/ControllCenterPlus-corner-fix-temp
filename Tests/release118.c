#include "../Common/ConnectionInteraction.h"
#include "../Common/ConnectionVideo118.h"
#include <assert.h>
#include <stdio.h>

static unsigned checks;
static const double widths[]={1080,640,1080,2048,300};
static const double heights[]={1920,640,608,582,1066};
static CCVFit118 fit(CCRect r,CCRect start,CCRect group,double p,int source,bool shared){
    double w=widths[source],h=heights[source],x=r.x+r.width*.5,y=r.y+r.height*.5;
    double gx=x+group.x+.5*group.width-start.x-.5*start.width;
    double gy=y+group.y+.5*group.height-start.y-.5*start.height;
    CCVFit118 v=CCVConnectionFit118(w,h,x,y,r.width,r.height,gx,gy,group.width,group.height,p,shared);
    assert(isfinite(v.x+v.y+v.scale) && v.scale>0);
    assert(fabs(v.x-x)+r.width*.5 <= w*v.scale*.5+1e-6);
    assert(fabs(v.y-y)+r.height*.5 <= h*v.scale*.5+1e-6);
    if (!shared || p>=1) {
        assert(fabs(v.x-x)<1e-7 && fabs(v.y-y)<1e-7);
        assert(fabs(v.scale-fmax(r.width/w,r.height/h))<1e-7);
    }
    checks++;
    return v;
}
static void layout(int k,int count,int cols,bool wide,bool landscape){
    double w=wide?173:78, h=79;
    CCRect group={39,167,(w+19)*cols-19,98*((count+cols-1)/cols)-19};
    CCRect tile={39+(w+19)*(k%cols),167+98*(k/cols),w,h};
    CCRect icon={tile.x+10,tile.y+10,58,58};
    CCPExpandedLayout end=CCPInitialLayout(landscape?(CCRect){0,0,960,443}:(CCRect){0,0,443,960});
    CCPRevealPlan plan=CCPPlanReveals(tile,icon,end,k);
    for(int src=0;src<5;src++){
        CCVFit118 v=fit(tile,tile,group,0,src,true);
        assert(fabs(v.x-group.x-group.width*.5)<1e-6);
        assert(fabs(v.y-group.y-group.height*.5)<1e-6);
        assert(fabs(v.scale-fmax(group.width/widths[src],group.height/heights[src]))<1e-6);
    }
    for(int hz=60;hz<=120;hz+=60) for(int op=0;op<2;op++){
        CCPMotionStart initial={.from=1-op,.opening=op,.press=op*.075,.lift=op};
        int steps=CCPTrackSteps(op,hz,false);
        for(int n=0;n<=steps;n++){
            CCPMotionSample a=CCPMotionAt(initial,tile,icon,end,k,&plan,n/(double)steps);
            double mix=CCVConnectionMix118(a.p);
            assert(mix>=0 && mix<=1);
            for(int src=0;src<5;src++) for(int mode=0;mode<2;mode++){
                CCVFit118 v=fit(a.flight.panel,tile,group,a.p,src,mode);
                CCPMotionStart reverse={.from=a.p,.opening=!op,.press=a.press,.lift=a.lift,.reversed=true};
                CCPMotionSample b=CCPMotionAt(reverse,tile,icon,end,k,&plan,0);
                CCVFit118 other=fit(b.flight.panel,tile,group,b.p,src,mode);
                assert(fabs(other.scale-v.scale)<1e-6);
                assert(fabs(other.x-v.x)<1e-5 && fabs(other.y-v.y)<1e-5);
                assert(fabs(CCVConnectionMix118(b.p)-mix)<1e-6);
            }
        }
    }
}
int main(void){
    assert(CCVConnectionMix118(0)==0 && CCVConnectionMix118(1)==1);
    assert(CCVConnectionSource118(false,-1)<0 && CCVConnectionSource118(true,6)<0);
    assert(!CCVConnectionFit118(0,30,1,1,2,2,2,2,2,2,0,true).scale);
    for(int count=1;count<=CCPCount;count++) for(int k=0;k<count;k++){
        assert(CCVConnectionSource118(false,k)==1);
        assert(CCVConnectionSource118(true,k)==CCVSplit112+k);
        for(int wide=0;wide<2;wide++) for(int cols=1;cols<=count && cols<=(wide?2:4);cols++)
            for(int landscape=0;landscape<2;landscape++) layout(k,count,cols,wide,landscape);
    }
    printf("PASS 118: %u crop and reversal checks, shared/individual, 1..6 tiles, 5 aspect ratios, 60/120 Hz\n",checks);
}
