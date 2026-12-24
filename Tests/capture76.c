#include "../Audio/CCPMMeasured.h"
#include "../Common/CCPMAlbumLayout76.h"
#include "../Common/MusicBars.h"
#include <stdio.h>
#include <assert.h>
#include <stdlib.h>

static void audio(void) {
    float zero[72]={0},values[72]={0};
    CCPMMeasured current={0};
    FMEnvelope old={0};FMProfile packet;
    unsigned acceptedBefore=0,accepted=0;
    for(unsigned j=0;j<18000;j++){
        uint64_t ms=10000+j*1000/30;
        double t=ms*.001;
        memset(values,0,sizeof values);values[j%72]=.1f;
        // A silent FFT from one view may precede a real system waveform.
        if (!FMDeferForPower(old.lastUpdate,t,true))
            FMAnalyze(&old,zero,72,48000,true,t,ms,&packet);
        if (!FMDeferForPower(old.lastUpdate,t+.001,true) &&
            FMAnalyze(&old,values,72,0,false,t+.001,ms+1,&packet))acceptedBefore++;
        CCPMMeasure(&current,zero,72,48000,true,true,t,ms,&packet);
        if (CCPMMeasure(&current,values,72,0,false,true,t+.001,ms+1,&packet))accepted++;
    }
    assert(accepted==18000 && !acceptedBefore);
    printf("PASS silent FFT then live waveform at +1 ms, 30 Hz. Recognized live inputs v75=%u v76=%u / 18000.\n",acceptedBefore,accepted);
    CCPMMeasured m={0};
    assert(CCPMMeasure(&m,values,72,48000,true,true,4.,4000,&packet));
    assert(!CCPMMeasure(&m,values,72,0,false,true,4.11,4110,&packet));
    assert(CCPMMeasure(&m,values,72,0,false,true,4.13,4130,&packet));
    CCPMLocalProfile local={0};
    assert(CCPMLocalAccept(&local,values,72,1000,true));
    for(unsigned i=1001;i<10000;i++){
        assert(!CCPMLocalAccept(&local,values,72,i,true));
        assert(CCPMLocalCurrent(&local,i)==(i<=1120));
    }
    assert(!CCPMLocalAccept(&local,zero,72,10000,true));
    assert(!CCPMLocalCurrent(&local,10000));
    for(unsigned i=0;i<72;i++)assert(!local.ring[i]);
    for(unsigned n=1;n<=96;n++){
        double columns[96]={0};
        CCPMLocalColumns(&local,columns,n);
        for(unsigned i=0;i<n;i++)assert(!columns[i]);
    }
    puts("PASS 8999 repeated reads do not renew a frozen sample. Silence, FFT priority, expiry and 1-96 columns.");
}
static void layouts(void) {
    unsigned protected=0,enlarged=0,measure=0,expanded=0;
    for(unsigned i=0;i<500000;i++){
        bool big=i&1,ring=i&2,spec=i&4;
        double w=(big?240:120)+floor(MBUnit(i)*200),h=(big?255:130)+floor(MBUnit(i+101)*165);
        double knob=i%43==42?0.:5.+.5*(i%41);
        CCPMusicValues v={.8,0,0,0,0,13,0,0,1,0,44};
        if(i%3){
            v.scale=.6+1.2*MBUnit(i+52);
            v.artX=180*MBUnit(i+23)-90;v.artY=180*MBUnit(i+51)-90;
            v.textX=180*MBUnit(i+203)-90;v.textY=180*MBUnit(i+502)-90;
            v.timeY=100*MBUnit(i+888)-50;
            v.font=9+MBUnit(i+89)*9;v.length=.6+1.4*MBUnit(i+5);
        }
        CCPMExpanded sh={0}; CCPMExpansion state={.target=big};
        CCPMusicFrames f=CCPMVisibleFrames(&state,w,h,v,&sh),orig=f;
        CCPMSpectrumSpace s=CCPMSpectrumFit(&f,w,h,big,spec,knob);
        CCPMExclusion ex=CCPMFitRing(&f,orig,w,h,big,ring&&spec,knob,&s);
        CCPMusicFrames old=f;
        ex=CCPMAlbumLayout76(&f,orig,w,h,big,spec,ring,knob,s,ex);
        assert(f.side+1e-6>=old.side && f.seekY==old.seekY && f.labelX==old.labelX && f.buttonY==old.buttonY);
        if (f.side>old.side+.001) {
            enlarged++;
            assert(f.coverX>=f.side*.5 && f.coverY>=f.side*.5);
            assert(f.coverX+f.side*.5<=w);
            if (big || !CCPMusicPortrait(w,h)) assert(f.coverX+f.side*.5<=f.labelX+.001);
            else assert(f.coverY+f.side*.5<=f.labelY-ceil(f.font*1.22)-1.5+.001);
            if(!ex.r && spec)assert(f.coverY+f.side*.5<=s.top+.001);
            if(big)assert(f.coverX+f.side*.5+fmax(16.,22*f.side/76.)*.41<=f.labelX+.001);
        }
        if (!ex.r)continue;
        protected++;expanded+=big;
        assert(ex.y>=ex.r && ex.x>=ex.r && ex.x+ex.r<=f.labelX-.99);
        assert(ex.y+ex.r<=ex.base-4.+.001);
        unsigned count=CCPMSpectrumCount(f.length);
        for(unsigned c=0;c<count;++c) {
            double x=f.seekX-(count-1)*3.+c*6.;
            double cap=CCPMAlbumColumn76(ex,x,s.height,big?f.side:0);
            assert(cap>=2 && cap<=32);
            double y=ex.base-cap*s.height/32;
            double dx=fmax(0.,fabs(x-ex.x)-1.5);
            if (dx<=ex.r) assert(y+.0001>=ex.y+sqrt(ex.r*ex.r-dx*dx));
            if (big) {
                double b=fmax(16.,22*f.side/76.),left=ex.x+f.side*.5-.59*b;
                if (x+1.5>=left && x-1.5<=left+b)assert(y>=ex.y+f.side*.5+.41*b-.001);
            }
            measure++;
        }
        double width=.05+MBUnit(i+127)*9.95,strength=.3+2.2*MBUnit(i+732);
        double zoom=1+.22*MBUnit(i+615),reach;
        double diameter=CCPMRingDisc76(f.side,ex.r,(i&8)!=0,width,strength,zoom,&reach);
        double start=FMAlbumGeometry((i&8)!=0,width).start;
        double tip=CCPMTip76(start,1.,strength,reach);
        assert((tip+2.2)*diameter/64*zoom<=ex.r+.0001);
        assert(CCPMTip76(start,.1,strength,reach)<tip && diameter>0 && diameter<=f.side);
    }
    printf("PASS 500000 album layouts, %u enlarged frame bounds, %u ring exclusions (%u expanded), %u column/badge checks.\n",enlarged,protected,expanded,measure);
}
int main(void){audio();layouts();}
