// Deterministic replay. Exercise the shipping C helpers, not a device trace.
#include "../Common/VideoMotion.h"
#include "../Common/StackSurface.h"
#include "../Common/StackSeam.h"
#include "../Common/VideoTargets.h"
#include <assert.h>
#include <stdio.h>
#include <string.h>
static double curve(int mode,double p,int opening) {
    if(mode==0) return CCVProgress(p);
    if(mode==1) return CCVPanelCurve(p,opening);
    return opening?CCVEnvelope(p,0,.25):CCVEnvelope(p,.24,.76);
}
static void checkModules(void) {
    const char *names[]={"com.apple.control-center.Volume","com.apple.control-center.Display",
        "com.apple.mediaremote.controlcenter.audio","com.apple.control-center.DisplayModule"};
    for(int k=0;k<4;k++) {
        CCModuleKind kind=CCMatchModule(names[k]).kind;
        assert(CCIsLevelModule(kind));
        assert(CCVModule(names[k])==(k%2?2:3));
        CCPGroupPlan plan=CCPEmptyGroup();
        CCPSelectRow(&plan,0,0,CCPCompactSize((CCSize){1,2},kind));
        for(int i=1;i<3;i++) CCPSelectRow(&plan,i,i,(CCSize){1,1});
        assert(CCPCompleteGroup(&plan,1,0,3));
    }
    assert(CCMatchModule("thirdparty.Display").kind==CCModuleOther);
}
int main(int argc,char **argv){
    if(argc>1 && !strcmp(argv[1],"curve")) {
        for(int i=0;i<=1000;i++)
            printf("%.8f %.8f\n",CCVPanelCurve(i*.001,true),CCVPanelCurve(i*.001,false));
        return 0;
    }
    checkModules();
    int cancelled=0,hot=0,normal=0,power=0,capture=0,reduced=0,checks=0;
    double half[3]={0},loss[3]={0},jump[3]={0};int tails[3]={0};
    for(int n=0;n<200;n++) {
        int fps=(int[]){30,60,120,60}[n%4];
        int frames=4+(int)lround(fps*(.12+((n*31)%67)/100.));
        int type=n/40,rev=(n%5)==0 || (n%5)==2;
        CCVEnvironment env={true,type==1,type==2,type==3,type==4};
        if(type==0)normal++;else if(type==1)capture++;else if(type==2)power++;else if(type==3)hot++;else reduced++;
        CCVTransition flow={0};
        CCVMoveTo(&flow,CCVOpening);
        assert(CCVLeadingMovie(flow,env,0,true,0)==(type<3));
        CCVMoveTo(&flow,CCVPresented);
        uint64_t start=flow.generation;
        if(type<3) {
            assert(CCVNextPlayer(&flow,env,100,0)==CCVStart);
            assert(CCVNextPlayer(&flow,env,110,0)==CCVSchedule);
        }
        CCVMoveTo(&flow,CCVClosing);
        assert(!CCVConsumeWake(&flow,start));
        uint64_t ticket=flow.generation;
        if(rev){
            cancelled++;
            double minimum=(n%39)*.01,last=1;
            for(int k=0;k<=frames*2;k++) {
                double progress=minimum+(1.-minimum)*fabs(1.-(double)k/frames);
                double alpha=type==4?progress:CCVPanelCurve(progress,false);
                assert(k>frames?alpha>=last-1e-8:alpha<=last+1e-8);
                last=alpha;
            }
            assert(last>.999 && CCVRestorePanel(flow.phase,CCVPresented));
            assert(CCVCompletionPhase(flow,ticket,true)==CCVPresented);
            CCVMoveTo(&flow,CCVPresented);
            assert(CCVCompletionPhase(flow,ticket,false)==CCVPresented);
            assert(CCVMayRecover((CCVFadeHistory){0},.35,true,false,false,false,1.));
            CCVMoveTo(&flow,CCVClosing);
        }
        CCVMoveTo(&flow,CCVHidden);
        assert(!CCVCanLayout(flow) && !CCVCurrentWork(flow,ticket) && !flow.wakePending);
        assert(!CCVConsumeWake(&flow,start));
        assert(CCVCompletionPhase(flow,ticket,true)==CCVHidden);
        CCVFadeHistory hist={1.,0.,true};
        assert(CCVPanelSignal(&hist,flow.phase,1.,.9,false,false)==0.);
        for(int i=0;i<15;i++) {
            assert(CCVAllowsSlot(i,true,0)==(i==0));
            assert(CCVAllowsSlot(i,true,n%15)==(i==0 || i==n%15));
            assert(CCVAllowsSlot(i,false,0));
        }
        double scale=2+n%2;
        CCPSeamRect a={5,10,168,72.1},b={5,82.1+.05+(n%70)*.1,168,72};
        CCPSeamRect gap=CCPJoinGap(a,b,scale),strip=CCPPixelBridge(gap,scale);
        assert(strip.h>0 && strip.y<=gap.y+1e-9 && strip.y+strip.h>=b.y-1e-9);
        if(type==4)continue; // Motion disabled: use the native scalar.
        for(int mode=0;mode<3;mode++) {
            double prior=0.;int shown=0;
            for(int i=0;i<=frames;i++){
                double p=(double)i/frames;
                double a1=curve(mode,p,1),a2=curve(mode,p,0);
                if(a1>=.5 && !shown){half[mode]+=1000.*i/fps;shown=1;}
                jump[mode]=fmax(jump[mode],a1-prior);
                prior=a1;
                // Assume the controls finish fading at 4..12 percent remaining.
                if(p<=(4+n%9)*.01 && a2>.001) tails[mode]++;
                if(p>=.40 && p<=.80) loss[mode]+=1-a2;
                assert(a1>=0 && a1<=1 && a2>=0 && a2<=1);
                if(mode==1 && p<=.12)assert(a2==0.);
                if(mode==1)checks++;
            }
        }
    }
    printf("PASS 200 simulated sequences: normal=%d capture=%d lowPower=%d hot=%d reduced=%d. %d interrupted then closed. %d motion samples. 4 alias regressions and 200 seam bridges passed.\n",normal,capture,power,hot,reduced,cancelled,checks);
    for(int m=0;m<3;m++)
        printf("%s: mean time to 50%% %.2f ms, max opening step %.3f, late samples %d, mid-close opacity loss sum %.1f\n",
            (const char*[]){"linear","balanced","fast"}[m],half[m]/160.,jump[m],tails[m],loss[m]);
    assert(tails[1]==0 && half[1]<half[0] && jump[1]<jump[2] && loss[1]<loss[2]);
}
