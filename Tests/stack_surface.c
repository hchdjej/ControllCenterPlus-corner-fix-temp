#include <assert.h>
#include <stdio.h>
#include <stdint.h>
#include "../Common/StackIdentity.h"
#include "../Common/StackSurface.h"

static void identity(void) {
    const char *mix[]={"OrientationLockModule","com.apple.mediaremote.controlcenter.audio","AppearanceModule"};
    assert(CCPFindRow(mix,"com.apple.control-center.OrientationLockModule",NULL)==0);
    assert(CCPFindRow(mix,"com.apple.mediaremote.controlcenter.audio",NULL)==1);
    assert(CCPFindRow(mix,"com.apple.new.name","AppearanceModule.bundle")==2);
    assert(CCPFindRow(mix,"com.other.OrientationLockModule","OrientationLockModule.bundle")==-1);
    assert(CCPFindRow(mix,"com.apple.mediaremote.controlcenter.audio.test",NULL)==-1);
    assert(!CCPAppleID(NULL) && !CCPAppleID("") && !CCPAppleID("com.apple."));
    assert(!CCPAppleID("com.apple.rec/../test") && !CCPAppleID("com.apple.abc..def"));
    assert(!CCPAppleID("com.apple.id ") && !CCPAppleID("com.apple.id."));
    char buf[270];
    memset(buf,'x',sizeof(buf)); memcpy(buf,"com.apple.",10);buf[269]=0;
    assert(!CCPAppleID(buf)); buf[255]=0;assert(CCPAppleID(buf));
    for (unsigned n=0;n<10000;n++) {
        snprintf(buf,sizeof(buf),"com.apple.test.control-%u",n);
        const char *exact[]={"com.apple.one",buf,"com.apple.three"};
        assert(CCPFindRow(exact,buf,"Unknown.bundle")==1);
        assert(CCPFindRow(exact,"com.apple.one",NULL)==0);
        assert(CCPFindRow(exact,"com.apple.other","Unknown.bundle")==-1);
    }
}
static void sequence(void) {
    // Rows observed in the supplied recording, then swaps, capture and undo.
    enum { LOCK, MUTE, DARK, MUSIC, CAPTURE };
    const int edit[][2]={{1,MUSIC},{1,MUTE},{2,MUSIC},{0,MUSIC},{1,CAPTURE},{1,MUTE},{0,LOCK},{2,DARK}};
    const int expected[][3]={{LOCK,MUSIC,DARK},{LOCK,MUTE,DARK},{LOCK,MUTE,MUSIC},{MUSIC,MUTE,LOCK},
                             {MUSIC,CAPTURE,LOCK},{MUSIC,MUTE,LOCK},{LOCK,MUTE,MUSIC},{LOCK,MUTE,DARK}};
    int current[3]={LOCK,MUTE,DARK};
    unsigned corners[5]={3,0,12,15,15};
    for (int n=0;n<8;n++) {
        int row=edit[n][0], item=edit[n][1],old=-1;
        for(int i=0;i<3;i++) if(current[i]==item) old=i;
        int next[3]={0};
        for(int slot=0;slot<3;slot++) {
            int source=CCPChoiceSource(slot,row,old);
            next[slot]=source<0?item:current[source];
            assert(next[slot]==expected[n][slot]);
        }
        for (int id=0;id<5;id++) {
            int target=-1;
            for(int j=0;j<3;j++) if (next[j]==id) target=j;
            if (CCPKeepRow(true,target)) corners[id]=CCPGroupCornerBits(target);
            else corners[id]=15;
            assert(!CCPKeepRow(false,target));
        }
        memcpy(current,next,sizeof(next));
        assert(corners[current[0]]==3 && corners[current[1]]==0 && corners[current[2]]==12);
        for (unsigned joined=0;joined<8;joined++) for (unsigned live=0;live<8;live++)
            for (int flags=0;flags<8;flags++)
                assert(CCPShowSurface(flags&1,flags&2,joined,live,flags&4)==(flags==3 && joined==7 && live==7));
    }
}
int main(void) {
    identity(); sequence();
    assert(!CCPInsetHighlight(NAN,66,3).width && !CCPInsetHighlight(144,INFINITY,2).width);
    assert(!CCPInsetHighlight(140,300,2).width && !CCPInsetHighlight(160,88,0).width);
    assert(!CCPReusableRow((CCRect){0,0,180,255},(CCRect){0,0,180,85},-1,2));
    unsigned checks=0;
    for(int w=122;w<=232;w++) for(int h=58;h<=104;h++) for(int scale=2;scale<=3;scale++) {
        CCRect full={20,65,w,3*h+1./scale};
        double end=full.y;
        for(int row=0;row<3;row++) {
            CCRect f=CCPStackFrame(w,full.height,row,scale);
            f.x+=full.x;f.y+=full.y;
            assert(CCPReusableRow(full,f,row,scale));
            assert(!CCPReusableRow(full,f,(row+1)%3,scale));
            CCRect pill=CCPInsetHighlight(w,f.height,scale);
            assert(pill.x>=3 && pill.y>=3 && pill.height>44);
            assert(fabs(2*pill.x+pill.width-w)<.0001);
            assert(fabs(2*pill.y+pill.height-f.height)<.0001);
            assert(f.y+pill.y>end);
            end=f.y+pill.y+pill.height;
            f.x+=2;assert(!CCPReusableRow(full,f,row,scale));
            checks++;
        }
    }
    for(int kind=0;kind<=CCModuleConnectivity;kind++) {
        CCSize normal=CCPCompactSize((CCSize){1,2},kind);
        assert((normal.height==1)==(CCIsLevelModule(kind)||kind==CCModuleWide));
        assert(CCPCompactSize((CCSize){SIZE_MAX,2},kind).width==SIZE_MAX);
        assert(CCPCompactSize((CCSize){3,2},kind).height==2);
        assert(CCPCompactSize((CCSize){0,2},kind).width==0);
    }
    printf("PASS 10000 synthetic Apple identifiers, v17 aliases, 8 live edits, %u reusable frames and inset highlights\n",checks);
}
