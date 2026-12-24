// Deterministic host simulation, no UIKit or screen capture. Every case has
// a distinct 64-bit index. Sharding does not change its inputs or checksum.
#include "../Common/StackIdentity.h"
#include "../Common/StackSurface.h"
#include "../Common/StackSync.h"
#include "../Common/StackHealth.h"
#include <inttypes.h>
#include <stdio.h>
#include <stdlib.h>
#include <errno.h>

static uint64_t mix(uint64_t n) {
    n+=UINT64_C(0x9e3779b97f4a7c15);
    n=(n^(n>>30))*UINT64_C(0xbf58476d1ce4e5b9);
    n=(n^(n>>27))*UINT64_C(0x94d049bb133111eb);
    return n^(n>>31);
}
static uint64_t number(const char *s) {
    char *end=NULL;
    errno=0;
    unsigned long long n=strtoull(s,&end,10);
    if (errno || *s=='-' || end==s || *end) exit(2);
    return n;
}
#define REQUIRE(ok) do { if (!(ok)) { \
    fprintf(stderr,"Failure at case %" PRIu64 " line %d: %s\n",idx,__LINE__,#ok); return 1; \
} } while (0)
int main(int argc,char **argv) {
    if (argc!=3) return 2;
    uint64_t first=number(argv[1]),count=number(argv[2]);
    if (!count || first>UINT64_MAX-count) return 2;
    uint64_t signature=0,joined=0,off=0,skipped=0,slow=0;
    for(uint64_t idx=first;idx<first+count;idx++) {
        // Identical pairs of inputs sampled on 60 and 120 Hz clocks.
        // No actual video encoder or UIKit runtime is exercised.
        uint64_t a=mix(idx>>1),b=mix(a);
        unsigned hz=idx&1?60:120;
        slow+=hz==60;
        bool master=(a&7)!=0,toggle=(a&8)!=0,connection=a&16;
        bool enabled=CCPStackEnabled(master,toggle);
        REQUIRE(enabled==(master&&toggle));
        // Replace or swap a live member. Preserve the identity and corner
        // policy of unaffected siblings independently of redraw order.
        int target=(a>>23)%3, previous=(int)((b>>27)%4)-1;
        int source[3]={0}; unsigned seen=0;
        for(int j=0;j<3;j++) {
            source[j]=CCPChoiceSource(j,target,previous);
            int identity=source[j]<0?(previous<0?3:previous):source[j];
            REQUIRE(identity>=0 && identity<4 && !(seen&(1u<<identity)));
            seen|=1u<<identity;
            if (j!=target && j!=previous) REQUIRE(identity==j);
            if (previous==j && j!=target) REQUIRE(identity==target);
            if (j==target) REQUIRE(source[j]==-1);
            REQUIRE(CCPKeepRow(enabled,j)==enabled);
        }
        REQUIRE(!CCPKeepRow(enabled,-1));
        bool expanded=(b>>32)&1;
        unsigned loaded=(b>>39)&7;
        REQUIRE(CCPShowSurface(enabled,true,7,loaded,expanded)==(enabled && loaded==7 && !expanded));
        unsigned kind=(b>>45)%5;
        CCSize compact=CCPCompactSize((CCSize){1,2},(CCModuleKind)kind);
        REQUIRE((compact.height==1)==(kind==CCModuleWide || kind==CCModuleVolume || kind==CCModuleBrightness));
        signature^=mix(idx+((uint64_t)seen<<47)+((uint64_t)compact.height<<42));
        CCPStackSync s={idx,true,false,0};
        uint64_t token=CCPStackRequest(&s,enabled);
        unsigned frame=(unsigned)((b>>10)%90);
        if (frame*1000<hz*150u) {
            CCPStackRequest(&s,!enabled);
            CCPStackRequest(&s,enabled);
            REQUIRE(!CCPStackCurrent(s,token,enabled));
        }
        REQUIRE(CCPStackCurrent(s,s.generation,enabled));
        // Pull down during a pending edit. Do not re-enter the updater.
        bool busy=(b>>25)&1;
        uint64_t scheduled=s.generation;
        REQUIRE(CCPStackOnPresentation(&s,busy)==!busy);
        REQUIRE(CCPStackCurrent(s,scheduled,enabled)==busy);
        REQUIRE(CCPStackCurrent(s,s.generation,enabled));
        // Delay closing a control past zero to four attempts. The UI
        // may be normal (120 Hz) or sampling at the slower 60 Hz clock.
        uint64_t beforeClose=s.generation;
        unsigned dt=frame*1000/hz;
        unsigned attempts=(dt>=1)+(dt>=150)+(dt>=450)+(dt>=1050);
        for (unsigned k=0;k<attempts;k++) {
            unsigned delay=CCPStackRetryDelay(&s);
            REQUIRE(delay==(k<3?(150u<<k):0));
        }
        REQUIRE(CCPStackOnReady(&s)==(attempts>0));
        REQUIRE(CCPStackCurrent(s,beforeClose,enabled)==(attempts==0));
        REQUIRE(CCPStackCurrent(s,s.generation,enabled));
        REQUIRE(s.attempts==attempts);
        bool restored=(b>>17)&1,haveRows=(b>>18)&1;
        REQUIRE(CCPStackNeedsApply(enabled,haveRows,restored)==!(enabled&&!haveRows&&restored));
        s.pending=false;
        REQUIRE(!CCPStackOnReady(&s));
        unsigned mask=(a&32)?7u:(a>>6)&7u;
        bool bad=((a>>9)&7)==0,duplicate=((a>>12)&7)==0;
        size_t n=5+(b%27);
        size_t slots[3]={1,2+(a>>19)%(n-3),n-1};
        CCPGroupPlan plan=CCPEmptyGroup();
        for (int j=0;j<3;j++) if(mask&(1u<<j))
            CCPSelectRow(&plan,j,slots[j],(CCSize){1+((a>>(16+j))&1),1+(bad&&j==1)});
        if(duplicate && (mask&1)) CCPSelectRow(&plan,0,0,(CCSize){1,1});
        bool ready=CCPCompleteGroup(&plan,enabled,connection,n);
        REQUIRE(ready==(enabled&&mask==7&&!bad&&!duplicate));
        if (!enabled) off++;
        else if(!ready) {
            skipped++;
            if(mask!=7) REQUIRE(CCPStackResult(true,false,mask)>=CCPRowOneMissing);
        } else {
            REQUIRE(plan.insertion==(size_t)connection);
            size_t pos=(b>>21)%n;
            REQUIRE(CCPIsMember(plan,pos)==(pos==1 || pos==slots[1] || pos==n-1));
            size_t x=(a>>36)%6,y=(a>>40)%23;
            CCPGridRect block={{x,y},{2,3}};
            CCPGridRect near={{x+((a>>48)%4),y+((b>>49)%5)},{1,1}};
            bool blocked=near.origin.x<x+2 && near.origin.y<y+3;
            REQUIRE(CCPGroupFits(block)&&CCPGroupOverlap(block,near)==blocked);
            if(blocked) skipped++;
            else {
                double height=50+(b>>8)%49,gap=(b>>20)%24,scale=2+((b>>28)&1);
                CCRect whole={(double)x*5,(double)y*7,2*height+gap,height*3+2*gap};
                double end=whole.y;
                for (int j=0;j<3;j++) {
                    CCPGridRect cell=CCPRowRect(block,j);
                    REQUIRE(cell.origin.x==x && cell.origin.y==y+(size_t)j && cell.size.width==2 && cell.size.height==1);
                    CCRect old={whole.x,whole.y+(height+gap)*j,whole.width,height};
                    if (j==1) {
                        CCRect moved=old; moved.x+=5;
                        REQUIRE(!CCPCanJoinRow(whole,moved,j,scale));
                    }
                    CCRect row=CCPJoinRow(whole,old,j,scale);
                    REQUIRE(fabs(end-row.y)<1e-6&&row.x==whole.x&&row.width==whole.width&&row.height>=44);
                    REQUIRE(CCPReusableRow(whole,row,j,scale));
                    REQUIRE(!CCPReusableRow(whole,row,(j+1)%3,scale));
                    CCRect highlight=CCPInsetHighlight(row.width,row.height,scale);
                    REQUIRE(highlight.x>0 && highlight.y>0 && highlight.height>0 && highlight.width>highlight.height);
                    REQUIRE(fabs(highlight.x*2+highlight.width-row.width)<1e-6);
                    REQUIRE(fabs(highlight.y*2+highlight.height-row.height)<1e-6);
                    signature^=mix((idx<<12)+((uint64_t)llround(highlight.height*scale)<<2)+j);
                    end=row.y+row.height;
                    REQUIRE(CCPGroupCornerBits(j)==(j==0?3u:j==1?0u:12u));
                    signature^=mix(idx+((uint64_t)llround(end*scale)<<38));
                }
                REQUIRE(fabs(end-whole.y-whole.height)<1e-6);
                joined++;
            }
        }
        signature^=mix(idx+((uint64_t)plan.mask<<56)+s.generation+((uint64_t)ready<<52));
    }
    if (joined+off+skipped!=count) return 1;
    printf("%" PRIu64 " %" PRIu64 " %" PRIu64 " %" PRIu64 " %" PRIu64 " %" PRIu64 " %016" PRIx64 "\n",
           first,count,joined,off,skipped,slow,signature);
    return 0;
}
