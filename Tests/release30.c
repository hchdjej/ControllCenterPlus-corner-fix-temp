#define _POSIX_C_SOURCE 200809L
#include <assert.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <fcntl.h>
#include <unistd.h>
#include "../Common/ThemeReload.h"
#include "../Common/PanelHealth.h"
#include "../Common/VideoMotion.h"

static CCDIYStamp stamp(const char *path) {
    struct stat st;
    assert(!lstat(path,&st) && S_ISREG(st.st_mode));
    return CCDIYFileStamp(&st);
}
static void fixture(void) {
    char dir[]="/tmp/ccplus-test-XXXXXX",a[128],b[128];
    assert(mkdtemp(dir));
    snprintf(a,sizeof a,"%s/icon.png",dir);
    snprintf(b,sizeof b,"%s/temp.png",dir);
    int fd=open(a,O_WRONLY|O_CREAT|O_EXCL,0600);
    assert(fd>=0 && write(fd,"abcd",4)==4);
    struct timespec when[2]={{1700000000,0},{1700000000,1}};
    assert(!futimens(fd,when));
    CCDIYStamp first=stamp(a);
    assert(pwrite(fd,"1234",4,0)==4);
    when[1].tv_nsec=500000001;
    assert(!futimens(fd,when) && !close(fd));
    CCDIYStamp second=stamp(a);
    assert(second.size==first.size && second.ino==first.ino);
    assert(memcmp(&first,&second,sizeof first));
    fd=open(b,O_WRONLY|O_CREAT|O_EXCL,0600);
    assert(fd>=0 && write(fd,"efgh",4)==4 && !futimens(fd,when) && !close(fd));
    assert(!rename(b,a));
    CCDIYStamp third=stamp(a);
    assert(second.size==third.size && second.mtime==third.mtime && second.mnano==third.mnano);
    assert(second.ino!=third.ino && memcmp(&second,&third,sizeof third));
    assert(!unlink(a) && access(a,F_OK)!=0 && !rmdir(dir));
    puts("PASS file stamps: in-place equal length edit, atomic replacement with same mtime, deletion");
}
static void theme(void) {
    for (int k=0;k<32;k++) {
        bool ok=k&1,current=k&2,same=k&4,modified=k&8,confirmed=k&16;
        CCDIYAction action=CCDIYResolve(ok,current,same,modified,confirmed);
        if (!ok || !current) assert(action==CCDIYIgnore);
        else if (!modified || !same) assert(action==CCDIYBaseline);
        else if (confirmed) assert(action==CCDIYApply);
        else assert(action==CCDIYCheckAgain);
        bool repeat=CCDIYReloadImage(ok,current,same,modified,confirmed);
        if (!current) assert(!repeat);
        else if (same) assert(repeat);
        else assert(repeat==(ok && modified && confirmed));
    }
    puts("PASS 32 theme scan cases and 32 image refresh policies");
}
static void status(void) {
    for (int i=0;i<=CCPanelMissingMovie;i++) for (int j=0;j<2;j++) {
        CCPanelStatus v={(CCPanelState)i,0,j};
        for (unsigned t=0;t<=60000;t+=13) {
            v.ms=t;
            CCPanelStatus w=CCPanelDecode(CCPanelEncode(v));
            assert(w.ms==t && w.removed==v.removed && w.state==v.state);
        }
    }
    assert(CCPanelDecode(UINT64_MAX).state==CCPanelUnknown);
    assert(CCPanelMilliseconds(NAN)==0 && CCPanelMilliseconds(99)==60000 &&
           CCPanelMilliseconds(.0786)==79);
    assert(CCPanelCondition(false,0,0,0,0,0,0,0)==CCPanelPreparing);
    assert(CCPanelCondition(true,0,0,1,0,0,0,0)==CCPanelFile);
    assert(CCPanelCondition(true,1,0,1,0,0,0,0)==CCPanelMissingMovie);
    assert(CCPanelCondition(true,1,0,0,0,0,0,0)==CCPanelStatic);
    assert(CCPanelCondition(true,1,1,1,1,0,0,0)==CCPanelFailed);
    assert(CCPanelCondition(true,1,1,1,0,1,1,0)==CCPanelReduced);
    assert(CCPanelCondition(true,1,1,1,0,0,1,0)==CCPanelHot);
    assert(CCPanelCondition(true,1,1,1,0,0,0,0)==CCPanelPoster);
    assert(CCPanelCondition(true,1,1,1,0,0,0,1)==CCPanelMovie);
    puts("PASS panel states, timing, teardown flag and status encoding");
}
static void panel(void) {
    unsigned reversals=0,stale=0;
    for (int k=0;k<200;k++) {
        CCVTransition f={0};
        assert(CCVMoveTo(&f,CCVOpening));
        uint64_t first=f.generation;
        assert(!CCVAcceptProgress(f.phase,false,0,NAN,true,0,0));
        double prev=0;
        int n=5+(k*13)%101;
        for (int j=0;j<=n;j++) {
            double p=(double)j/n,a=CCVPanelCurve(p,true);
            assert(a>=prev && CCVAcceptProgress(f.phase,j>0,prev,p,true,prev,a));
            prev=a;
        }
        assert(CCVMoveTo(&f,CCVPresented));
        assert(!CCVWindowLost(f,first,true,false,false));
        assert(!CCVWindowLost(f,f.generation,false,false,false));
        assert(!CCVWindowLost(f,f.generation,true,true,false));
        assert(!CCVWindowLost(f,f.generation,true,false,true));
        assert(CCVWindowLost(f,f.generation,true,false,false));
        assert(CCVMoveTo(&f,CCVClosing));
        uint64_t exit=f.generation;
        double last=1.,alpha=1.;
        for (int j=n-1;j>=0;j--) {
            double p=(double)j/n,next=CCVPanelCurve(p,false);
            assert(CCVAcceptProgress(f.phase,j<n-1,last,p,k%2,alpha,next));
            assert(next<=alpha);
            last=p;alpha=next;
        }
        assert(alpha==0);
        assert(!CCVAcceptProgress(f.phase,true,0,1,true,0,1));
        assert(!CCVAcceptProgress(f.phase,true,0,1,false,0,1));
        stale++;
        if (k%2) {
            reversals++;
            assert(CCVAcceptProgress(f.phase,true,last,.19,true,0,CCVPanelCurve(.19,false)));
            assert(CCVConfirmPanel(f.phase,CCVCompletionPhase(f,exit,true),true,.19,false));
            assert(CCVMoveTo(&f,CCVPresented));
            assert(CCVConfirmPanel(f.phase,f.phase,true,.14,false));
            assert(CCVConfirmPanel(f.phase,f.phase,false,1,true));
            assert(!CCVConfirmPanel(f.phase,f.phase,false,1,false));
            assert(CCVMoveTo(&f,CCVClosing));
        }
        assert(CCVMoveTo(&f,CCVHidden));
        assert(!CCVWindowLost(f,f.generation,true,false,false));
        assert(!CCVAcceptProgress(f.phase,true,0,1,true,0,1));
        assert(CCVCompletionPhase(f,exit,true)==CCVHidden);
        assert(CCVMoveTo(&f,CCVOpening));
        assert(!CCVWindowLost(f,exit,true,false,false));
        assert(!CCVCurrentWork(f,first));
    }
    printf("PASS 200 panel sequences: %u reversed, %u abrupt end resets blocked, stale window notifications rejected\n",reversals,stale);
}
int main(void) {fixture();theme();status();panel();}
