#include "../MusicPlus/CCPMLyricPolicy.h"
#include "../MusicPlus/FMArtworkMath.h"
#include "../Common/CornerGIF.h"
#include <assert.h>
#include <stdio.h>
#include <string.h>
#ifdef WITH_R6
#include "FMMetadata.h"
#include "FMRenderPolicy.h"
#endif
static void mark(const char *word,unsigned expected) {
    uint32_t ms=0;
    size_t n=strlen(word);
    for(size_t j=0;j<n;j++) assert(!CCPMReadMark(word,j,&ms));
    assert(CCPMReadMark(word,n,&ms)==n && ms==expected);
}
int main(void){
    mark("[0:0]",0);mark("[00:05.4]",5400);mark("[01:11:02]",71020);
    mark("[00:12.003]",12003);mark("[9999:59.999]",599999999);
    uint32_t temp=0;
    const char *bad[]={"[00:60]","[00:00.0000]","[]","[title]","[1:2.]","[99999:01]","[0:000]","[2:-2]","[x:y]"};
    for(unsigned j=0;j<sizeof(bad)/sizeof(*bad);j++) assert(!CCPMReadMark(bad[j],strlen(bad[j]),&temp));
    uint32_t times[]={500,4500,11000};
    assert(CCPMLyricIndex(times,3,.399,100)==SIZE_MAX);
    assert(CCPMLyricIndex(times,3,.4,100)==0);
    assert(CCPMLyricIndex(times,3,4.4,100)==1);
    assert(CCPMLyricIndex(times,3,10.9,100)==2);
    assert(CCPMLyricIndex(times,3,11.,-100)==1);
    assert(CCPMLyricIndex(times,3,NAN,0)==SIZE_MAX);
    unsigned matches=0;
    double stamps[]={-1,0,69.999,70,70.001,99.9,100,101.99,102,102.001,INFINITY,NAN};
    for (unsigned f=0;f<64;f++) for(unsigned j=0;j<sizeof(stamps)/sizeof(*stamps);j++) {
        CCPMBridgeMatch m={f&1,f&2,f&4,f&8,f&16,f&32};
        double t=stamps[j];
        bool got=CCPMBridgeAccepts(m,t,100);
        assert(got==((f&3)==3 && ((f&4)?(f&8)!=0:(f&48)==48) && (t<=0 || (t>=70 && t<=102))));
#ifdef WITH_R6
        FMBridgeMatch ref={f&1,f&2,f&4,f&8,f&16,f&32};
        assert(got==FMBridgeAccepts(ref,t,100));
#endif
        matches++;
    }
    for(unsigned f=0;f<32;f++){
        CCPMInfoState d=CCPMInfoDisplay(f&1,f&2,f&4,f&8,f&16);
        assert(d.lyric==((f&11)==11));
        assert(d.swap==((f&5)==5 && (d.lyric || (f&16))));
    }
    unsigned travels=0;
    for(int scale=1;scale<=3;scale++) for (int w=35;w<=400;w++) for(int m=0;m<5000;m+=5) {
        double travel=CCPMMarqueeTravel(m,w,scale);
        assert(travel>=0 && (w+travel)*scale<=4096.0001);
        assert((travel>0)==(m>w));
#ifdef WITH_R6
        if(m>w) assert(travel==FMMarqueeTravel(m,w,scale));
#endif
        travels++;
    }
    uint32_t grid[8192];
    for(unsigned i=0;i<8192;i++) grid[i]=i*71+91;
    uint32_t rng=12345678;
    for(unsigned i=0;i<1000000;i++){
        rng=1664525*rng+1013904223;
        int pos=rng%650000,offset=(int)(rng%801)-400;
        int stamp=pos+offset;
        size_t expected=stamp<91?SIZE_MAX:(size_t)((stamp-91)/71);
        if(expected!=SIZE_MAX && expected>8191) expected=8191;
        assert(CCPMLyricIndex(grid,8192,pos/1000.,offset)==expected);
    }
    for(unsigned i=0;i<32768;i++){
        double r=(i&31)/31.,g=((i>>5)&31)/31.,b=(i>>10)/31.;
        double mix=CCPMTextLift(r,g,b),y=.2126*r+.7152*g+.0722*b;
        assert(mix>=0 && mix<=.68 && y+(1-y)*mix>=.68-1.e-8);
        if(y>=.68) assert(mix==0);
    }
    uint8_t rgba[24*24][4]={{0}};
    for(int i=0;i<18*18;i++){rgba[i][0]=220;rgba[i][1]=50;rgba[i][2]=30;rgba[i][3]=255;}
    FMWeightedRGB red=FMArtworkSum(rgba,FMTextTint);
    assert(red.weight>0 && red.r>red.g && red.g>red.b);
    assert(CCPMPreferSmall(1) && CCPMPreferSmall(50) && !CCPMPreferSmall(51) && !CCPMPreferSmall(300));
    assert(CCPMCornerLength((CCPMArtHeader){CCPMCornerMagic,150,28})==2520124);
    uint32_t ms[120];for(int i=0;i<120;i++) ms[i]=40;
    CCPMCornerPlan p;
    assert(CCPMPlanCorner(ms,28,300,&p) && p.header.side==300);
    assert(CCPMPlanCorner(ms,7,1024,&p) && p.header.side==900);
    assert(CCPMPlanCorner(ms,120,1024,&p) && p.header.side==228);
    assert(CCPMCornerLength((CCPMArtHeader){CCPMCornerMagic,273,28})==8347372);
    printf("PASS %u bridge states, 32 text states, %u marquee cases, 1000000 seeks, 32768 tints, GIF resolution, v71 cache\n",matches,travels);
#ifdef WITH_R6
    puts("PASS against supplied FlexMusic R6 C predicates for bridge and overflowing text");
#endif
}
