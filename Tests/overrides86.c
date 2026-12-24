#include "../Common/ModuleGIFBudget.h"
#include "../Common/ModuleGIFTargets.h"
#include <stdlib.h>
#include <assert.h>
#include <stdio.h>
static void checkAtlas(unsigned n,bool spacious) {
    CCPMArtHeader h=CCGIFSharpInput(n,1024,spacious),small=CCGIFCompactPlan(h);
    unsigned edge=CCGIFSheetEdge(h);
    if (edge<1400) {assert(!small.side);return;}
    assert(small.side<h.side && small.count==h.count && CCGIFSheetEdge(small)<=1152);
    size_t length=CCGIFLength(h),outSize=CCGIFLength(small),buflen=4*h.side*h.side;
    uint8_t *data=calloc(1,length),*out=calloc(1,outSize),*buf=malloc(buflen);
    assert(data && out && buf);
    memcpy(data,&h,sizeof(h));
    size_t base=sizeof(h)+4*n;
    for(unsigned i=0;i<n;i++){
        memset(buf,i%255,buflen);
        uint32_t ms=10+i;
        memcpy(data+sizeof(h)+4*i,&ms,4);
        assert(CCGIFWriteCell(h,i,buf,buflen,data+base,length-base));
    }
    assert(!CCGIFCompactCopy(data,length-1,out,outSize,buf,buflen));
    assert(!CCGIFCompactCopy(data,length,out,outSize-1,buf,buflen));
    assert(!CCGIFCompactCopy(data,length,out,outSize,buf,8));
    assert(CCGIFCompactCopy(data,length,out,outSize,buf,buflen));
    assert(!memcmp(out,&small,sizeof(small)) && !memcmp(out+sizeof(h),data+sizeof(h),4*n));
    unsigned dst=CCGIFSheetEdge(small);
    for(unsigned i=0;i<n;i++){
        CCGIFCell cell=CCGIFCellAt(CCGIFColumns(n),small.side,i);
        for(unsigned y=cell.y-1;y<=cell.y+small.side;y++)
            for(unsigned x=cell.x-1;x<=cell.x+small.side;x++)
                for(unsigned c=0;c<4;c++)
                    assert(out[base+4*(y*dst+x)+c]==i%255);
    }
    free(data);free(out);free(buf);
}
int main(void) {
    unsigned active=0;
    const int known[]={0,1,2,3,4,5,8,10,11,12,13,14,15,16,17,20,22,31,36,37,38,39,41,42,44,47,48};
    for(int i=0;i<CCGIFCount;i++) {
        bool expected=false;
        for(unsigned j=0;j<sizeof(known)/sizeof(known[0]);j++) if(known[j]==i) expected=true;
        assert(CCGIFStateful(i)==expected);
        active+=expected;
        for(int m=0;m<8;m++) {
            int mode=CCGIFMode(i,m&1,m&2,m&4);
            assert(mode==(expected?((m&1)?((m&2)?1:0):((m&4)?2:0)):0));
        }
    }
    assert(active==27 && CCGIFKnown==51);
    assert(!CCGIFCompactPlan(CCGIFHDInput(100,512)).side && !CCGIFCompactPlan(CCGIFInput(512)).side);
    for (int large=0;large<2;large++) {
        size_t threshold=(large?112u:72u)*1024*1024;
        assert(!CCGIFPreferCompact(threshold-1,large) && CCGIFPreferCompact(threshold,large));
        for(int n=2;n<=2000;n++) {
            CCPMArtHeader h=CCGIFSharpInput(n,1024,large),small=CCGIFCompactPlan(h);
            if(small.side) assert(CCGIFValid(small,CCGIFLength(small)) && CCGIFLength(small)<CCGIFLength(h));
        }
        const unsigned samples[]={2,16,30,60,120,240,512,2000};
        for(unsigned i=0;i<sizeof(samples)/sizeof(samples[0]);i++)checkAtlas(samples[i],large);
    }
    puts("PASS 512 combinations of default and state GIFs, 3998 atlas budgets. Preserved timing and guard pixels.");
}
