#include <stdio.h>
#include <assert.h>
#include "../Common/StackPlacement.h"
#include "../Common/StackHealth.h"

static void replay(CCPStackOrder selected, bool firstConnections) {
    // The first column represents a native view identity. The known Apple
    // buttons occur once each, mixed with unrelated controls in the same list.
    CCPGroupPlan plan=CCPEmptyGroup();
    size_t n=CCPStackCount+3;
    for (int i=0;i<CCPStackCount;i++) {
        int id=CCPStackMatch(CCMatchModule(CCPStackItems[i].bundle));
        assert(id==i);
        int key=CCPStackPosition(selected,id);
        CCPSelectRow(&plan,key,1+i,(CCSize){1+(i%2),1});
    }
    assert(!CCPCompleteGroup(&plan,false,firstConnections,n));
    assert(CCPCompleteGroup(&plan,true,firstConnections,n));
    assert(plan.insertion==firstConnections);
    unsigned seen[CCPStackCount+3]={0};
    int prior=-1;
    for (size_t i=0;i<n;i++) {
        if(CCPIsMember(plan,i)) continue;
        assert((int)i>prior);
        prior=(int)i;
        seen[i]++;
    }
    CCPGridRect block={{0,2},{2,3}};
    for (int r=0;r<3;r++) {
        assert(plan.slot[r]==(size_t)selected.item[r]+1);
        seen[plan.slot[r]]++;
        CCPGridRect cell=CCPRowRect(block,r);
        assert(cell.origin.x==0 && cell.origin.y==2+(size_t)r && cell.size.width==2 && cell.size.height==1);
    }
    for (size_t i=0;i<n;i++) assert(seen[i]==1);
    assert(!CCPCompleteGroup(&plan,false,firstConnections,n));
}
int main(void) {
    assert(CCPGridRectEncoding("{CCUILayoutRect={CCUILayoutPoint=QQ}{CCUILayoutSize=QQ}}"));
    assert(CCPGridRectEncoding("{CCUILayoutRect=\"origin\"{CCUILayoutPoint=\"x\"Q\"y\"Q}\"size\"{CCUILayoutSize=\"width\"Q\"height\"Q}}"));
    assert(!CCPGridRectEncoding("{CGRect={CGPoint=dd}{CGSize=dd}}"));
    assert(!CCPGridRectEncoding("{CCUILayoutRect={CCUILayoutPoint=II}{CCUILayoutSize=II}}"));
    assert(!CCPGridRectEncoding("{CCUILayoutRect={CCUILayoutPoint=QQ}{CCUILayoutSize=QQ}"));
    assert(!CCPGridRectEncoding(NULL));
    assert(CCPStackMatch(CCMatchModule("com.apple.control-center.LowPowerMode"))==0);
    assert(CCPStackMatch(CCMatchModule("com.apple.control-center.DarkModeModule"))==2);
    assert(CCPStackMatch(CCMatchModule("MuteModule.bundle"))==6);
    assert(CCPStackMatch(CCMatchModule("com.apple.replaykit.controlcenter.screencapture"))==CCPStackIndex("ReplayKitModule"));
    assert(CCPStackMatch(CCMatchModule("ConnectivityModule"))==-1);
    for (unsigned flags=0;flags<8;flags++) {
        CCPGroupPlan p=CCPEmptyGroup();
        for (int r=0;r<3;r++) if (flags&(1<<r)) CCPSelectRow(&p,r,1+r,(CCSize){2,1});
        assert(CCPCompleteGroup(&p,true,true,4)==(flags==7));
        assert((CCPStackResult(true,false,flags)==CCPPanelReady)==(flags==7));
        if(flags==7) {
            CCPSelectRow(&p,0,4,(CCSize){2,1});
            assert(!CCPCompleteGroup(&p,true,true,5));
        }
    }
    assert(CCPStackResult(true,true,7)==CCPGridOnly);
    assert(CCPStackResult(false,false,7)==CCPPanelMissing);
    assert(CCPStackResult(true,false,5)==CCPRowTwoMissing);
    assert(!CCPGroupFits((CCPGridRect){{0,0},{3,2}}));
    assert(CCPGroupOverlap((CCPGridRect){{0,0},{2,3}},(CCPGridRect){{SIZE_MAX,1},{1,1}}));
    assert(CCPGroupOverlap((CCPGridRect){{0,0},{2,3}},(CCPGridRect){{4,0},{0,0}}));
    assert(!CCPCanJoinRow((CCRect){0,0,170,260},(CCRect){0,4,170,78},0,3));
    assert(!CCPCanJoinRow((CCRect){0,0,170,260},(CCRect){0,0,170,78},0,NAN));
    assert(!CCPCanJoinRow((CCRect){0,0,170,260},(CCRect){0,0,100,78},0,3));
    assert(!CCPCanJoinRow((CCRect){0,0,170,260},(CCRect){0,0,170,78},-1,3));
    replay((CCPStackOrder){{2,0,6}},true);
    unsigned count=0;
    for(int a=0;a<CCPStackCount;a++) for(int b=0;b<CCPStackCount;b++) for(int c=0;c<CCPStackCount;c++) {
        if (a==b||b==c||a==c) continue;
        CCPStackOrder pick={{a,b,c}};
        replay(pick,true); replay(pick,false); count++;
    }
    printf("PASS %u distinct row orders, 2 positions, missing/duplicate/unsupported controls, native ID and frame checks\n",count);
}
