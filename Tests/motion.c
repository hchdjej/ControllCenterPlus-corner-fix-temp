#include "../Common/ConnectionInteraction.h"
#include "../Common/SplitGeometry.h"
#include <assert.h>
#include <stdio.h>

static int near(double a,double b){return fabs(a-b)<1e-7;}
static int same(CCRect a,CCRect b){
    return near(a.x,b.x)&&near(a.y,b.y)&&near(a.width,b.width)&&near(a.height,b.height);
}
static int contains(CCRect a,CCRect b){
    return b.x>=a.x-1e-7 && b.y>=a.y-1e-7 &&
           b.x+b.width<=a.x+a.width+1e-7 && b.y+b.height<=a.y+a.height+1e-7;
}
static unsigned paths,frames,reversals;
static void exercise(CCRect start,CCRect glyph,int kind,int hz,int landscape) {
    int pos[]={0,1,3,2,4,5}; // Wi-Fi and Bluetooth switch columns in the reference recording.
    int cols=landscape?3:2;
    CCRect expanded=landscape?(CCRect){132,17,500,320}:(CCRect){36,124,358,465};
    CCRect target={expanded.x+54+(pos[kind]%cols)*166,
                   expanded.y+38+(pos[kind]/cols)*150,60,60};
    double prior=0,open=CCPFlightDuration(0,true),close=CCPFlightDuration(1,false);
    for (int n=0;n<=hz*close+1;n++) {
        double q=CCPFlightProgress(1,false,n/(double)hz,close);
        CCPFlightFrame f=CCPFlightAt(start,glyph,expanded,target,q,false,0);
        assert(contains(f.panel,f.icon));
        assert(f.siblings>=0 && f.siblings<=1);
        if (!n) assert(same(f.panel,expanded) && same(f.icon,target) && f.siblings==0);
        if (n>=hz*close) assert(same(f.panel,start) && same(f.icon,glyph) && f.label==1);
        frames++;
    }
    for(int n=0;n<=hz;n++) {
        double p=CCPFlightProgress(0,true,n/(double)hz,open);
        assert(p>=prior && p<=1 && (n==0 || p>0));
        CCPFlightFrame f=CCPFlightAt(start,glyph,expanded,target,p,true,.075);
        assert(contains(f.panel,f.icon));
        assert(f.siblings>=0 && f.siblings<=1 && f.label>=0 && f.label<=1);
        CCPReveal chosen=CCPRevealAt(f,target,p,true);
        assert(chosen.icon==0);
        assert(chosen.title>=0 && chosen.title<=1);
        if (f.label>0) assert(chosen.title==0);
        if(n==0) {
            assert(same(CCPPressScale(start,start,.075),f.panel)&&same(CCPPressScale(glyph,start,.075),f.icon));
            assert(f.label==1 && f.siblings==1);
        }
        if(p==1) {
            assert(same(expanded,f.panel)&&same(target,f.icon));
            assert(f.label==0 && f.siblings==0);
        }
        double reversed=CCPFlightProgress(p,false,0,CCPFlightDuration(p,false));
        assert(near(p,reversed));
        CCPFlightFrame back=CCPFlightAt(start,glyph,expanded,target,reversed,false,.075);
        assert(same(f.icon,back.icon)&&same(f.panel,back.panel));
        double next=CCPFlightProgress(p,false,1./hz,CCPFlightDuration(p,false));
        assert(next>=0 && (p==0 || next<p));
        double final=CCPFlightProgress(p,false,close,CCPFlightDuration(p,false));
        CCPFlightFrame landed=CCPFlightAt(start,glyph,expanded,target,final,false,CCPRemainingPress(.075,false,1));
        assert(same(start,landed.panel)&&same(glyph,landed.icon));
        assert(final==0);
        assert(CCPFlightProgress(next,true,open,CCPFlightDuration(next,true))==1);
        frames++;
        if(p>0 && p<1) reversals++;
        prior=p;
        if(p==1)break;
    }
    assert(prior==1);
    paths++;
}
static void checkReference(void) {
    assert(near(CCPHoldAmount(0),0) && near(CCPHoldAmount(.2832),.075));
    assert(near(CCPHoldAmount(.50),0) && near(CCPRemainingPress(.075,false,1),0));
    for (int n=0;n<=240;n++) {
        double t=n/240.;
        assert(CCPHoldAmount(t)>=0 && CCPHoldAmount(t)<=.0750001);
        assert(CCPRemainingPress(.075,false,t)>=0 && CCPRemainingPress(.075,false,t)<=.075);
        assert(near(CCPRemainingPress(.075,true,t),.075));
    }
    double in=CCPFlightDuration(0,true),out=CCPFlightDuration(1,false);
    assert(near(in,26./60) && near(out,21./60));
    assert(near(CCPFlightProgress(0,true,9./60,in),.8994926));
    assert(near(CCPFlightProgress(1,false,9./60,out),.1088006));
    assert(near(CCPFlightProgress(0,true,12./60,in),.9833829));
    assert(near(CCPFlightProgress(1,false,12./60,out),.0387528));
    assert(near(CCPFlightProgress(0,true,9.5/60,in),(.8994926+.9367988)*.5));
    assert(near(CCPSample(CCPZoomIn,26,15./26),1.0069212));
    for (int i=0;i<2;i++) {
        CCPExpandedLayout l=CCPInitialLayout(i?(CCRect){0,0,886,410}:(CCRect){0,0,443,960});
        assert(CCPLayoutComplete(l));
        CCPExpandedLayout other=l;
        assert(!CCPLayoutChanged(&l,&other));
        other.panel.x+=.08;
        other.slot[CCPDrop].y-=.10;
        assert(!CCPLayoutChanged(&l,&other));
        other.slot[CCPDrop].y-=.12;
        assert(CCPLayoutChanged(&l,&other));
        other=l;
        other.panel.width+=.5;
        assert(CCPLayoutChanged(&l,&other));
        CCPExpandedLayout bad=l;
        bad.slot[CCPDrop]=(CCRect){0};bad.slot[CCPHotspot]=(CCRect){0};
        assert(!CCPLayoutComplete(bad));
        bad=l;bad.slot[CCPHotspot]=bad.slot[CCPDrop];assert(!CCPLayoutComplete(bad));
        bad=l;bad.slot[CCPWifi].height*=1.7;assert(!CCPLayoutComplete(bad));
        bad=l;bad.slot[CCPData].x=NAN;assert(!CCPLayoutComplete(bad));
        if(!i) assert(l.slot[CCPWifi].x<l.slot[CCPBluetooth].x);
        for (int key=0;key<CCPCount;key++) {
            CCRect start={38+190*(key%2),184+95*(key/2),177,81};
            CCRect icon={start.x+12,start.y+11,58,58};
            int early=0;
            for (int n=0;n<=240;n++) {
                double q=n/240.;
                CCPFlightFrame f=CCPFlightAt(start,icon,l.panel,l.slot[key],q,true,.075);
                assert(contains(f.panel,f.icon));
                for (int k=0;k<CCPCount;k++) {
                    CCPReveal a=CCPRevealAt(f,l.slot[k],q,k==key);
                    assert(a.icon>=0 && a.icon<=1 && a.title>=0 && a.title<=1);
                    if (k==key) assert(!a.icon);
                    if (a.icon>0) {
                        assert(contains(f.panel,l.slot[k]));
                        if (q<.86) early++;
                    }
                    if (q==1 && !i) {
                        assert(near(a.icon,k==key?0:1));
                        assert(near(a.title,1));
                    }
                }
            }
            assert(early);
        }
    }
}
static void checkHandoff(void) {
    // Matched red-channel samples outside / inside the live material at
    // 0.30 s and 1.72 s of IMG_2210. A black replica used to give 18.
    const int samples[][2]={{140,63},{206,100},{139,66},{204,96},{155,73},
        {141,68},{154,73},{177,81},{143,62},{115,52},{96,40},{116,51}};
    double error=0;
    for (unsigned i=0;i<sizeof(samples)/sizeof(samples[0]);i++) {
        double expected=samples[i][1],predict=(1-CCPTransitionTint(false))*samples[i][0];
        error+=fabs(predict-expected);
        assert(fabs(predict-expected)<7);
    }
    assert(error/12.<4 && CCPTransitionTint(true)==1);
    CCRect base={38,184,367,270};
    assert(CCPValidLift(base,(CCRect){44,189,355,261}));
    assert(!CCPValidLift(base,(CCRect){44,189,340,269}));
    assert(!CCPValidLift(base,(CCRect){88,189,367,270}));
    assert(!CCPValidLift(base,(CCRect){0,0,0,0}));
    assert(!CCPValidLift(base,(CCRect){44,NAN,355,261}));
    puts("Material match and press handoff passed");
}
// Sample the submitted keyframes at actual refresh times, including
// fractional phases on each side of the original 60 Hz knots.
static void checkTracks(int recording) {
    CCPExpandedLayout l=CCPInitialLayout((CCRect){0,0,443,960});
    double peak[2]={0};
    int checks=0,back=0;
    for(int k=0;k<CCPCount;k++) {
        CCRect tile={38+190*(k%2),184+95*(k/2),177,81};
        CCRect glyph={tile.x+11,tile.y+11,58,58};
        CCPRevealPlan plan=CCPPlanReveals(tile,glyph,l,k);
        for (int op=0;op<=1;op++) {
            CCPMotionStart start={.from=1-op,.opening=op,.press=op*.075,.lift=op};
            double d=CCPFlightDuration(start.from,op);
            int steps=CCPTrackSteps(op,120,recording);
            double rate=recording?60.:120.;
            assert(steps<=CCPMaxSteps && near(steps/d,rate));
            CCPMotionSample a[CCPMaxSteps+1];
            for(int i=0;i<=steps;i++) {
                a[i]=CCPMotionAt(start,tile,glyph,l,k,&plan,i/(double)steps);
                CCPMotionSample x=a[i];
                assert(near(x.p,CCPFlightProgress(start.from,op,i/rate,d)));
                assert(contains(x.flight.panel,x.flight.icon));
                assert(x.face[k].icon==0 && !(x.flight.label>0 && x.face[k].title>0));
                if (x.p==1) for(int j=0;j<CCPCount;j++) {
                    assert(near(x.face[j].icon,j!=k) && near(x.face[j].title,1));
                }
                if (x.p>0 && x.p<1) {
                    CCPMotionStart rev={x.p,x.press,x.lift,x.flight.siblings,!op,true};
                    CCPMotionSample y=CCPMotionAt(rev,tile,glyph,l,k,&plan,0);
                    assert(same(y.flight.panel,x.flight.panel) && same(y.flight.icon,x.flight.icon));
                    assert(near(x.flight.siblings,y.flight.siblings) && near(x.lift,y.lift));
                    for(int j=0;j<CCPCount;j++) {
                        assert(near(x.face[j].icon,y.face[j].icon));
                        assert(near(x.face[j].title,y.face[j].title));
                    }
                    back++;
                }
            }
            assert(near(a[steps].p,op) && near(a[steps].settle,0));
            for(int hz=60;hz<=120;hz+=30) for(int phase=0;phase<8;phase++) {
                CCPReveal prev[CCPCount];
                memcpy(prev,a[0].face,sizeof(prev));
                for(int frame=0;frame<=ceil(d*hz);frame++) {
                    double t=fmin(d,(frame+phase/8.)/hz),idx=t*rate;
                    int i=(int)fmin(steps-1,idx);
                    double w=idx-i;
                    double p=(1-w)*a[i].p+w*a[i+1].p;
                    assert(near(p,CCPFlightProgress(start.from,op,t,d)));
                    for(int j=0;j<CCPCount;j++) {
                        CCPReveal x=a[i].face[j],y=a[i+1].face[j];
                        CCPReveal r={(1-w)*x.icon+w*y.icon,(1-w)*x.title+w*y.title};
                        double di=(r.icon-prev[j].icon)*(op?1:-1);
                        double dt=(r.title-prev[j].title)*(op?1:-1);
                        assert(di>=-1e-8 && dt>=-1e-8);
                        peak[op]=fmax(peak[op],fmax(di,dt));
                        prev[j]=r;
                        checks++;
                    }
                }
            }
        }
    }
    printf("Tracks (capture %d): %d opacity pairs, %d reversals, max step in %.4f / out %.4f\n",
           recording,checks,back,peak[1],peak[0]);
    assert(peak[1]<.40 && peak[0]<.60);
}
// A crossing in landscape used to brighten a caption, dim it, then
// restore it. Exercise both sides of the caption on non-default grids.
static void checkCrossings(void) {
    const struct {double w,h;int kind;CCRect tile;} cases[]={
        {750,337,CCPDrop,{52,210,131,61}},
        {871,408,CCPDrop,{675,259,127,59}},
        {833,439,CCPData,{21,133,134,63}},
        {390,844,CCPWifi,{310,26,62,62}},
        {428,926,CCPBluetooth,{12,792,72,72}}
    };
    for(unsigned n=0;n<sizeof(cases)/sizeof(cases[0]);n++){
        CCPExpandedLayout l=CCPInitialLayout((CCRect){0,0,cases[n].w,cases[n].h});
        CCRect c=cases[n].tile;
        CCRect g={c.x+c.height*.15,c.y+c.height*.15,c.height*.7,c.height*.7};
        int k=cases[n].kind;
        CCPRevealPlan plan=CCPPlanReveals(c,g,l,k);
        CCPMotionStart start={.opening=true,.press=.075,.lift=1};
        CCPMotionSample last=CCPMotionAt(start,c,g,l,k,&plan,0);
        for(int i=1;i<=CCPMaxSteps;i++) {
            CCPMotionSample x=CCPMotionAt(start,c,g,l,k,&plan,i/(double)CCPMaxSteps);
            assert(contains(x.flight.panel,x.flight.icon));
            for(int j=0;j<CCPCount;j++) {
                assert(x.face[j].title>=last.face[j].title-1e-5);
                assert(x.face[j].icon>=last.face[j].icon-1e-5);
            }
            last=x;
        }
        for(int j=0;j<CCPCount;j++) assert(near(last.face[j].title,1));
        CCPFlightFrame prev=CCPFlightAt(c,g,l.panel,l.slot[k],0,true,.075);
        for(int i=1;i<=10000;i++) {
            CCPFlightFrame x=CCPFlightAt(c,g,l.panel,l.slot[k],i/10000.,true,.075);
            assert(fabs(x.panel.x-prev.panel.x)<.2 && fabs(x.panel.y-prev.panel.y)<.2);
            assert(fabs(x.panel.width-prev.panel.width)<.2 && fabs(x.panel.height-prev.panel.height)<.2);
            prev=x;
        }
    }
    puts("Diagonal crossings, compact cells and continuous panel edges passed");
}
static void checkStatusAndLift(void) {
    // In IMG_2211 the highlighted AirDrop state is stable, but the
    // intermediate native label is stale until just before handoff.
    CCRect frame={105,645,58,15},slot={103,566,62,62};
    const char *pairs[][2]={{"Chỉ Danh bạ","Không nhận"},{"Không nhận","Chỉ Danh bạ"},
        {"Studio Wi-Fi","Đang tìm kiếm"},{"Bật","Tắt"},{"Tắt","Tắt"},{"","Đang tìm kiếm"}};
    for (unsigned i=0;i<sizeof(pairs)/sizeof(*pairs);i++) {
        const char *status=pairs[i][0],*native=pairs[i][1];
        bool match=!strcmp(status,native);
        CCPCaptionFit fit=CCPFitCaption(frame,slot,true,*status!=0,match);
        assert(!strcmp(fit.useLabel?native:status,*status?status:native));
        if (*status && !match) {
            assert(fit.center && fit.frame.width>=frame.width);
            assert(near(fit.frame.x+fit.frame.width*.5,slot.x+slot.width*.5));
            assert(near(fit.frame.y,frame.y));
        } else assert(!fit.center && same(fit.frame,frame));
        assert(CCPFitCaption(frame,slot,false,true,match).useLabel);
    }
    CCRect win={0,0,443,960},base={38,184,367,270};
    for (int hz=60;hz<=120;hz+=30) for (int i=1;i<=8;i++) {
        double s=1-i*.01;
        CCRect down=CCPPressScale(base,base,1-s);
        CCPLiftSample a=CCPChooseLift((CCPLiftSample){0},base,down,win,10);
        assert(near(a.scale,s));
        // Even after iOS has reset the group, the last shown frame wins.
        CCPLiftSample b=CCPChooseLift(a,base,base,win,10+1./hz);
        assert(near(b.scale,s));
        assert(near((base.x-221.5)*s+221.5+b.tx,down.x));
        assert(near((base.y-480)*s+480+b.ty,down.y));
        assert(near(CCPChooseLift(a,base,base,win,10.10).scale,1));
        assert(near(CCPChooseLift(a,base,(CCRect){0},win,9).scale,1));
        down.x+=5;
        assert(near(CCPChooseLift((CCPLiftSample){0},base,down,win,10).scale,1));
    }
    puts("Status mismatch, missing subtitle, press continuity and stale geometry passed");
}
int main(void){
    checkReference();
    checkHandoff();
    checkTracks(0);
    checkTracks(1);
    checkCrossings();
    checkStatusAndLift();
    assert(!CCPFlightRectOK((CCRect){NAN,1,1,1}));
    assert(!CCPFlightRectOK((CCRect){0,1,0,1}));
    assert(CCPFlightProgress(.4,true,0,0)==1 && CCPFlightProgress(.9,false,0,0)==0);
    const char *orders[]={"pcbwah","hawbcp","bhacpw","wpcahb"};
    for (int o=0;o<4;o++) for(int state=0;state<729;state++) {
        assert(CCPOrderOK(orders[o]));
        unsigned bits=0;
        for(int i=0,s=state;i<6;i++,s/=3)bits|=CCPSizeBits(i,s%3-1);
        CCPGrid g=CCPArrange(orders[o],bits);
        double height=CCPPreviewHeight(356,g.rows);
        int scale=2+(state%2);
        CCPCompactLayout layout=CCPResolveLayout(g,356,height,(CCPReference){0},scale);
        CCRect *cells=layout.boxes;
        assert(CCPPressedCell(cells,-1,0)==-1);
        assert(CCPPressedCell(cells,356,height)==-1);
        for(int i=0;i<6;i++){
            if(!g.cell[i].w) { assert(!CCPFlightRectOK(cells[i]));continue; }
            CCRect c=cells[i],icon=CCPIconBox(c.width,c.height,g.cell[i].w==2,scale);
            icon.x+=c.x;icon.y+=c.y;
            assert(CCPPressedCell(cells,c.x+c.width-.01,c.y+c.height*.5)==i);
            assert(CCPPressedCell(cells,icon.x+icon.width*.5,icon.y+icon.height*.5)==i);
            c.x+=37;c.y+=57;icon.x+=37;icon.y+=57;
            for(int hz=60;hz<=120;hz+=30)exercise(c,icon,i,hz,o%2);
        }
    }
    printf("Motion: %u paths, %u frames, %u mid-flight reversals passed\n",paths,frames,reversals);
}
