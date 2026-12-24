// Deterministic time-ordered sessions. One iteration is one simulated display
// callback, not a rendered frame, FFT, iPhone app launch or battery reading.
#include "../Audio/CCPMPCM.h"
#include "../MusicPlus/AlbumSignal.h"
#include "../Common/CCPMContinuity.h"
#include "../Common/CCPMMotion.h"
#include <stdlib.h>
#include <inttypes.h>
#include <stdio.h>

static inline uint64_t scramble(uint64_t x){
    x=(x^(x>>30))*UINT64_C(0xbf58476d1ce4e5b9);
    x=(x^(x>>27))*UINT64_C(0x94d049bb133111eb);
    return x^(x>>31);
}
int main(int argc,char **argv) {
    uint64_t sessions=argc==2?strtoull(argv[1],NULL,10):1000000;
    if (!sessions || sessions>10000000) return 2;
    uint64_t errors=0,record=0,normal=0,direct=0,recovered=0,waiting=0,backdrop=0,off=0,hash=0,weak=0;
    #pragma omp parallel for schedule(static) reduction(+:errors,record,normal,direct,recovered,waiting,backdrop,off,weak) reduction(^:hash)
    for(uint64_t s=0;s<sessions;s++) {
        uint64_t seed=scramble(38271+s), base=100000+s*60000;
        uint64_t time6=0,start=base,lastLive=base,packet=0,healthy=0,wave=0;
        uint64_t strong=0,last=0,quiet=0;
        double lastFrame=0,rear=0,peak=0;
        bool sub=false;
        unsigned begin=275+(seed%50),end=begin+115+((seed>>16)%60);
        for(unsigned j=0;j<1000;j++) {
            uint64_t r=scramble(seed+j);
            bool capture=(j>=250 && j<750),thermal=(j>=650 && j<675 && (seed&1));
            unsigned fps=CCPMFrameRate(capture,false,thermal);
            if(capture) ++record;else ++normal;
            time6+=6000/fps;
            uint64_t now=base+time6/6;
            double target=base*.001+time6/6000.,arrival=target-((int)(r&31)-4)*.0005;
            double t=CCPMDisplayTime(target,target-1./fps,arrival,lastFrame);
            double delta=CCPMDisplayDelta(t,lastFrame);
            if ((lastFrame && fabs(delta-1./fps)>1.e-6) || !isfinite(t) || t<=lastFrame) ++errors;
            lastFrame=t;
            if(CCPMDeferPaint(fps<60,arrival,target,rear)) ++backdrop;
            else rear=arrival;
            bool running=j<830 || j>=880;
            bool lost=(j>=begin && j<end) || (j>=100 && j<143);
            bool silence=(j>=535 && j<600);
            if(!running || j==880) {
                start=lastLive=now;strong=last=quiet=packet=healthy=wave=0;
                peak=0;sub=false;
            }
            if(running && !lost) {
                // A second silent device may arrive just before the playback window.
                if ((r&64) && CCPMOfferWindow(now,last,strong,quiet,0,fps<60)) {
                    quiet=last=now; ++weak;
                }
                double power=silence?0:((double)(1+(r&1023))*.00001);
                if (CCPMOfferWindow(now,last,strong,quiet,power,fps<60)) {
                    last=now;
                    if(silence)quiet=now;else strong=now;
                }
                if(last==now){packet=now;peak=silence?0:.75;}
                if (!silence && (packet!=now || peak==0)) ++errors;
            }
            if (running && peak>0 && CCPMRecent(now,packet,120)){
                lastLive=packet;
                if(!healthy)healthy=now;
            } else healthy=0;
            sub=CCPMWantsWave(running,sub,now,lastLive,packet,healthy);
            if(sub && lost && (seed&2))wave=now;
            else wave=0;
            enum CCPMSource pick=CCPMSelectSource(running,now,start,packet,peak,wave,wave?.5:0,0);
            // Independent expectations. Recent, real samples outrank the waveform.
            bool live=running && packet>=start && now-packet<121 && peak>0;
            bool alt=running && lost && !live && (seed&2) && now-lastLive>=121;
            if (!running) {
                off++;
                if (pick!=CCPMWaiting || sub) errors++;
            } else if (live) {
                direct++;
                if (pick!=CCPMDirect || (healthy && now-healthy>=800 && sub)) errors++;
            } else if (alt) {
                recovered++;
                if(pick!=CCPMWave) errors++;
            } else {
                waiting++;
                if (pick==CCPMWave || pick==CCPMDirect || pick==CCPMTempo) errors++;
            }
            if (silence && j>=540 && pick==CCPMDirect) errors++;
            hash^=scramble((s*1000+j)*131u+pick*7+(sub?2:0)+(unsigned)(delta*1000));
        }
    }
    const uint64_t total=sessions*1000;
    if(record!=total/2 || normal!=total/2 || direct+off+waiting+recovered!=total) ++errors;
    printf("sessions=%"PRIu64" checks=%"PRIu64" errors=%"PRIu64" capture=%"PRIu64" normal=%"PRIu64"\n",
        sessions,total,errors,record,normal);
    printf("direct=%"PRIu64" real_waveform_model=%"PRIu64" resting_or_gap=%"PRIu64" paused=%"PRIu64
           " silent_competitor=%"PRIu64" deferred_rear_only=%"PRIu64" checksum=%016"PRIx64"\n",
        direct,recovered,waiting,off,weak,backdrop,hash);
    return errors!=0;
}
