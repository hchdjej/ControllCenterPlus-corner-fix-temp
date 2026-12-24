// Deterministic lifecycle model. Every index selects an independent input
// stream. UIKit, the compositor and OS gesture delivery are not simulated.
#include "../Common/ConnectionLifecycle.h"
#include <inttypes.h>
#include <stdio.h>
#include <stdlib.h>
#include <assert.h>
#include <errno.h>

typedef struct {
    bool gate,opening,complete,artwork,split,reduced;
    unsigned serial,begins;
} Model;

static uint64_t mix(uint64_t x) {
    x+=UINT64_C(0x9e3779b97f4a7c15);
    x=(x^(x>>30))*UINT64_C(0xbf58476d1ce4e5b9);
    x=(x^(x>>27))*UINT64_C(0x94d049bb133111eb);
    return x^(x>>31);
}
static uint64_t parse(const char *s) {
    errno=0;
    char *end;
    uint64_t n=strtoull(s,&end,10);
    if (errno || *s=='-' || end==s || *end) exit(2);
    return n;
}
static CCPTransitionAction signalTo(Model *m,bool same,bool expand,bool completion,bool compact) {
    CCPTransitionAction a=CCPConnectionEvent(m->gate,same,m->opening,m->complete,expand,completion,compact);
    switch (a) {
        case CCPTransitionBegin:
            m->gate=true;m->opening=expand;m->complete=false;m->serial++;m->begins++;
            m->artwork=m->split && !m->reduced;
            break;
        case CCPTransitionOpened: m->complete=true; break;
        case CCPTransitionClosed: m->opening=false;m->complete=true;break;
        case CCPTransitionVerifyClose: break;
        case CCPTransitionIgnore: break;
    }
    return a;
}
static void deadline(Model *m,unsigned ticket,bool visible,bool systemOpen) {
    CCPExpiry a=CCPConnectionExpiry(m->gate && m->serial==ticket,visible,m->opening,systemOpen);
    if (a==CCPLeaveAlone) return;
    m->artwork=false;
    if (a==CCPReleaseTransition) {
        m->gate=false;m->opening=false;m->complete=false;
    }
}
// Pixel estimates from the supplied 944x2048 screenshot, normalized by 2.
// Wi-Fi is on the left in row 2. The identity order differs from the UI.
static void screenshot(CCPExpandedLayout *layout) {
    *layout=(CCPExpandedLayout){.panel={40.5,260.5,391,504.5}};
    int identity[]={CCPPlane,CCPData,CCPWifi,CCPBluetooth,CCPDrop,CCPHotspot};
    for (int j=0;j<6;j++)
        layout->slot[identity[j]]=(CCRect){109.75+186.5*(j%2),313.25+145.5*(j/2),66,66};
    assert(CCPFitExpandedGrid(layout));
    for (int j=0;j<6;j++) {
        CCRect r=layout->slot[j];
        assert(CCPPressedCell(layout->slot,r.x+33,r.y+33)==j);
    }
}
#define CHECK(expr) do { if (!(expr)) {fprintf(stderr,"case %"PRIu64" line %d: %s\n",i,__LINE__,#expr); return 1;} } while (0)
int main(int argc,char **argv) {
    if (argc!=3) return 2;
    uint64_t first=parse(argv[1]),n=parse(argv[2]);
    if (!n || first>UINT64_MAX-n) return 2;
    CCPExpandedLayout photo;
    screenshot(&photo);
    uint64_t done=0,split=0,grouped=0,lost=0,rev=0,sleep=0,stale=0,checksum=0;
    for (uint64_t i=first;i<first+n;i++) {
        uint64_t a=mix(i),b=mix(a);
        Model m={.split=i&1,.reduced=(a>>22)&1};
        if (m.split) split++;else grouped++;
        int selected=(int)((a>>24)%6);
        int mode=(int)((a>>16)%6);
        bool interrupted=(a>>31)&1,reverse=(b>>60)&1,omitEnd=(b>>59)&1;
        bool missingTick=(b>>55)&1,loseWindow=(b>>54)&1;
        bool landscape=(a>>45)&1;
        int repeats=1+((a>>8)&7);
        CCPExpandedLayout layout=landscape?CCPInitialLayout((CCRect){0,0,844,390}):photo;
        CCRect hit=layout.slot[selected];
        double x=hit.x+hit.width*(.20+.60*((b>>32)&65535)/65536.);
        double y=hit.y+hit.height*(.20+.60*(b&65535)/65536.);
        CHECK(CCPPressedCell(layout.slot,x,y)==selected);
        if (m.split) {
            unsigned widths=(a>>3)&63,hidden=((a>>12)&63)&~(1u<<selected);
            CCPGrid g=CCPArrange(CCP_DEFAULT_ORDER,widths|(hidden<<6));
            CHECK(g.cell[selected].w>0 && g.columns==4 && g.rows>=1 && g.rows<=3);
        } else {
            CCSize g=CCConnectivityButtonGrid(mode,6);
            CHECK(g.width && g.height && g.width*g.height<=6);
        }
        CHECK(signalTo(&m,false,false,true,true)==CCPTransitionIgnore);
        CHECK(signalTo(&m,false,false,false,true)==CCPTransitionIgnore);
        CHECK(signalTo(&m,false,true,false,true)==CCPTransitionBegin);
        unsigned open=m.serial;
        for (int j=0;j<repeats;j++) {
            CHECK(signalTo(&m,true,true,false,false)==CCPTransitionIgnore);
            CHECK(!CCPCompactAllowed(true,m.gate,(a>>(32+j))&1,(b>>(16+j))&1));
        }
        CHECK(m.begins==1 && m.artwork==(m.split && !m.reduced));
        CHECK(signalTo(&m,false,false,true,true)==CCPTransitionIgnore);
        CHECK(signalTo(&m,true,false,true,false)==CCPTransitionVerifyClose);
        if (!omitEnd) {
            CHECK(signalTo(&m,true,true,true,false)==CCPTransitionOpened);
            CHECK(signalTo(&m,true,true,true,false)==CCPTransitionIgnore);
        } else lost++;
        if (!missingTick) m.artwork=false;
        bool moving=(a>>62)&1;
        if (CCPHandOffOnTouch(m.opening,m.complete || !interrupted,!m.complete && moving,true,true))
            m.artwork=false;
        if (!omitEnd) CHECK(!m.artwork);
        if (loseWindow) {
            deadline(&m,open,false,true);sleep++;
            CHECK(!m.gate && !m.artwork);
            CHECK(signalTo(&m,false,true,false,false)==CCPTransitionBegin);
            bool previous=m.artwork;
            deadline(&m,open,false,false);
            CHECK(m.gate && m.opening && previous==m.artwork);
            stale++;
        }
        if (!interrupted) {
            deadline(&m,m.serial,true,true);
            CHECK(!m.artwork && m.gate && m.opening);
            CHECK(!CCPCompactAllowed(true,false,true,false));
        }
        unsigned previous=m.serial;
        if (interrupted && (b&(1ULL<<39))) {
            CHECK(signalTo(&m,true,false,true,true)==CCPTransitionClosed);
        } else {
            CHECK(signalTo(&m,true,false,false,false)==CCPTransitionBegin);
            CHECK(signalTo(&m,true,false,false,false)==CCPTransitionIgnore);
            deadline(&m,previous,true,false);
            CHECK(m.gate && !m.opening);
            stale++;
        }
        if (reverse) {
            unsigned close=m.serial;
            CHECK(signalTo(&m,true,true,false,false)==CCPTransitionBegin);
            deadline(&m,close,false,false);
            CHECK(m.opening && m.gate);
            CHECK(signalTo(&m,true,false,true,false)==CCPTransitionVerifyClose);
            CHECK(signalTo(&m,true,false,false,false)==CCPTransitionBegin);
            stale++;rev++;
        }
        if (!m.complete && !(a&(1ULL<<53))) {
            CHECK(signalTo(&m,true,false,true,true)==CCPTransitionClosed);
            CHECK(signalTo(&m,true,false,true,true)==CCPTransitionIgnore);
        }
        unsigned ready=(a>>37)%12,wait=0;
        if (missingTick) {
            deadline(&m,m.serial,true,false);
        } else {
            m.artwork=false;
            while (CCPReturnStep(m.gate,true,m.opening,false,wait>=ready,false,6-wait)==CCPWaitForLayout) {
                ++wait;CHECK(wait<=6);
            }
            CHECK(wait==(ready>6?6:ready));
            CHECK(CCPReturnStep(m.gate,true,m.opening,false,wait>=ready,false,6-wait)==CCPReleaseGate);
            m.gate=false;
        }
        CHECK(!m.gate && !m.artwork);
        CHECK(CCPCompactAllowed(true,m.gate,false,false));
        CHECK(!CCPCompactAllowed(true,m.gate,false,true));
        CHECK(!CCPCompactAllowed(false,false,false,false));
        for (int j=0;j<repeats;j++)
            CHECK(signalTo(&m,false,false,true,true)==CCPTransitionIgnore);
        checksum^=mix(i^((uint64_t)m.begins<<57)^((uint64_t)selected<<48)^
                      ((uint64_t)mode<<37)^((uint64_t)(x*1000)<<19)^((uint64_t)(y*10)<<4)^wait);
        done++;
    }
    printf("%"PRIu64" %"PRIu64" %"PRIu64" %"PRIu64" %"PRIu64" %"PRIu64" %"PRIu64" %"PRIu64" %016"PRIx64"\n",
        first,done,split,grouped,lost,rev,sleep,stale,checksum);
}
