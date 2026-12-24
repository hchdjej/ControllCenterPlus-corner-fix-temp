#include <assert.h>
#include <stdint.h>
#include <stdio.h>
#include <time.h>
#include "../Common/StackModel.h"
#include "../Common/ModuleIDs.h"

static uint32_t rng=410731;
static uint32_t nextValue(void) {
    rng=rng*1664525u+1013904223u;
    return rng;
}
static void checkOrder(CCPStackOrder order) {
    for (int i=0;i<CCPStackRows;i++) {
        int item=order.item[i];
        assert(item>=0 && item<CCPStackCount);
        assert(CCPStackPosition(order,item)==i);
        assert(CCPStackIndex(CCPStackItems[item].bundle)==item);
    }
}
int main(void) {
    assert(CCMatchModule("com.saoqiang.controllcenter.stack").kind==CCModuleOther);
    assert(CCPStackIndex(NULL)==-1);
    assert(CCPStackFrame(0,100,0,3).width==0);
    assert(CCPStackFrame(180,280,-1,3).height==0);
    assert(CCPStackFrame(NAN,0,2,3).width==0);
    for (int i=0;i<CCPStackCount;i++) {
        CCModuleMatch m=CCMatchModule(CCPStackItems[i].bundle);
        assert(m.kind==CCModuleWide);
        assert(!strcmp(m.key+strlen("ccb2x1_"),!strcmp(CCPStackItems[i].bundle,"HearingAidsModule")?"AudioModule":CCPStackItems[i].bundle));
    }
    int swapped=0;
    for (int pass=0;pass<500;pass++) {
        CCPStackOrder raw={{(int)(nextValue()%21)-3,(int)(nextValue()%21)-3,(int)(nextValue()%21)-3}};
        CCPStackOrder order=CCPStackNormalize(raw);
        checkOrder(order);
        bool master=(pass&1)!=0,enabled=(pass&2)!=0;
        assert(CCPStackEnabled(master,enabled)==(pass%4==3));
        for (int step=0;step<200;step++) {
            int row=nextValue()%3,item=nextValue()%CCPStackCount;
            int src=CCPStackPosition(order,item);
            CCPStackOrder saved=order;
            order=CCPStackChoose(order,row,item);
            checkOrder(order);
            assert(order.item[row]==item);
            if (src>=0 && src!=row) {
                assert(order.item[src]==saved.item[row]);
                swapped++;
            }
            for(int k=0;k<3;k++) if(k!=src && k!=row) assert(order.item[k]==saved.item[k]);
            CCPStackOrder copy=CCPStackChoose(order,5,999);
            assert(!memcmp(order.item,copy.item,sizeof(copy.item)));
            double width=126+nextValue()%146,height=198+nextValue()%210,scale=2+pass%2;
            double edge=0;
            for (int i=0;i<3;i++) {
                CCRect r=CCPStackFrame(width,height,i,scale);
                assert(r.width==width && fabs(r.y-edge)<.0001 && r.height>=44);
                edge+=r.height;
            }
            assert(fabs(edge-height)<.0001);
            // Unrelated module sizes are left as supplied by the system.
            CCSize stock={2,3};
            CCSize normal=CCSizeForTarget(CCModuleOther,stock,1,step%4);
            assert(normal.width==2 && normal.height==3);
        }
    }
    printf("PASS 500 stack scenarios, 100000 edits, %d swaps\n",swapped);
}
