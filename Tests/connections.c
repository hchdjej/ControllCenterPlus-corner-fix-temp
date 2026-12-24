#include "../Common/SplitGeometry.h"
#include "../Common/Options.h"
#include "../Common/ModuleIDs.h"
#include <assert.h>
#include <stdio.h>
#include <stdint.h>

static unsigned arrangements, geometries, swaps, stayed;
static void testBoxes(CCPGrid grid,double w,double h,double requested,double scale) {
    CCRect boxes[CCPCount];
    for(int k=0;k<CCPCount;k++){
        CCRect b=CCPAlignedBox(grid,k,w,h,requested,scale);
        if (requested>0) b=CCPPreviewBFrame(grid,k,b);
        double x=b.x,y=b.y;
        double right=x+b.width,bottom=y+b.height;
        assert(right>x && bottom>y && x>=0 && y>=0);
        assert(right<=w+.5001/scale && bottom<=h+.5001/scale);
        for(int j=0;j<k;j++){
            CCRect a=boxes[j];
            assert(a.x+a.width<=x+.0001 || a.y+a.height<=y+.0001 ||
                   right<=a.x+.0001 || bottom<=a.y+.0001);
        }
        boxes[k]=(CCRect){x,y,right-x,bottom-y};
    }
    geometries++;
}
static void swap(char *a,char *b){char c=*a;*a=*b;*b=c;}
static void run(char *s,int at) {
    if (at<CCPCount) {
        for(int i=at;i<CCPCount;i++){
            swap(&s[at],&s[i]); run(s,at+1); swap(&s[at],&s[i]);
        }
        return;
    }
    assert(CCPOrderOK(s));
    for (unsigned mask=0;mask<64;mask++) {
        CCPGrid g=CCPArrange(s,mask);unsigned occupied=0,units=0;
        assert(g.columns==4);
        for(int k=0;k<CCPCount;k++){
            CCPCell c=g.cell[k];
            assert(c.w==1+((mask>>k)&1) && c.x+c.w<=4 && c.y<g.rows);
            unsigned bits=((1u<<c.w)-1)<<(4*c.y+c.x);
            assert(!(occupied&bits));occupied|=bits;units+=c.w;
        }
        assert(g.rows==(int)(units+3)/4);
        for(int i=0;i<CCPCount;i++)for(int j=0;j<CCPCount;j++){
            if(i==j) continue;
            const char *keys=CCP_DEFAULT_ORDER;
            int a=(int)(strchr(keys,s[i])-keys),b=(int)(strchr(keys,s[j])-keys);
            char next[CCPCount+1];
            CCPDropOrder(s,mask,a,b,next);
            assert(CCPOrderOK(next));
            CCPGrid moved=CCPArrange(next,mask);
            if(!CCPDistance(g.cell[a],moved.cell[a]))stayed++;
            assert(moved.rows==g.rows && moved.cell[a].w==g.cell[a].w && moved.cell[b].w==g.cell[b].w);
            if(g.cell[a].w==g.cell[b].w){
                assert(moved.cell[a].x==g.cell[b].x && moved.cell[a].y==g.cell[b].y);
                assert(moved.cell[b].x==g.cell[a].x && moved.cell[b].y==g.cell[a].y);
            }
            swaps++;
        }
        const double phones[]={320,375,390,393,414,428,430,768,1024};
        for(size_t i=0;i<sizeof phones/sizeof *phones;i++){
            double screen=phones[i],preview=screen-60;
            double w=fmin(screen-56,525),gap=round(w*14./334.);
            double u=(w-3*gap)/4,h=g.rows*(u+gap)-gap;
            assert(fabs(CCPGap(w,h,g.rows)-gap)<.0001);
            testBoxes(g,w,h,0,3);testBoxes(g,h,w,0,2);
            testBoxes(g,preview,CCPPreviewHeight(preview,g.rows),CCPPreviewGap(preview),i%2?2:3);
        }
        arrangements++;
    }
}
int main(void){
    assert(!CCPOrderOK(NULL) && !CCPOrderOK("") && !CCPOrderOK("pcbwax") && !CCPOrderOK("pcbwpp"));
    assert(!CCPOrderOK("pcbwahh") && !CCPOrderOK("p") && !CCPOrderOK("??????"));
    assert(CCKeyIsOption("ccbConnectivitySplitOrder") && CCKeyIsOption("ccbConnectivitySplitEnabled"));
    assert(CCMatchModule("com.apple.control-center.ConnectivityModule").kind==CCModuleConnectivity);
    CCPGrid standard=CCPArrange(NULL,63);
    for(int k=0;k<6;k++)assert(standard.cell[k].x==(k%2)*2 && standard.cell[k].y==k/2);
    CCPGrid mix=CCPArrange("wcpbah",15);
    assert(mix.cell[CCPWifi].x==0 && mix.cell[CCPWifi].y==0 && mix.cell[CCPData].x==2);
    assert(mix.cell[CCPDrop].y==2 && mix.cell[CCPHotspot].x==1);
    assert(!CCPBox(mix,-1,330,247,0).width && !CCPBox(mix,6,330,247,0).width);
    assert(!CCPBox(mix,0,NAN,247,0).width && !CCPBox(mix,0,300,0,0).height);
    char order[]=CCP_DEFAULT_ORDER;run(order,0);
    printf("%u stayed in place\n",stayed);
    assert(!stayed && arrangements==46080 && swaps==1382400);
    printf("%u arrangements, %u swaps, %u geometries passed\n",arrangements,swaps,geometries);
}

