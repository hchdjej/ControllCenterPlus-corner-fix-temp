// Two forked producers and one reader using the same FMLevelBus functions
// as the package. Linux pipes schedule steps; shared state models notifyd.
#define _GNU_SOURCE
#include "../../Audio/FMLevelBus.h"
#include "../../Audio/FMDisplayDSP.h"
#include "../../MusicPlus/AlbumSignal.h"
#include <unistd.h>
#include <sys/wait.h>
#include <sys/mman.h>
enum { Ticks=24000, Period=480 };
static void sendOne(int fd,int i) {assert(write(fd,&i,sizeof(i))==sizeof(i));}
static int getOne(int fd) {int i;assert(read(fd,&i,sizeof(i))==sizeof(i));return i;}
static void produce(int id,int rd,int wr){
    tokenID=56+id*48;
    FMLevelBus tx={0};assert(FMOpenBus(&tx,!id) && nkeys==33);
    assert(tx.demand>=56);
    FMLegacyDSP dsp;FMLegacyPrepare(&dsp);
    FMEnvelope env={0};
    for(int j=0;j<Ticks;j++){
        int i=getOne(rd);assert(i==j);
        nowMS=3000+17*i;
        int k=i%Period,width=-1;
        bool active=FMRequested(&tx,FMNowMS(),id?NULL:&width);
        assert(active==(k<440 && (!id || k>=150)));
        if(!active || (!id && k>=125 && k<300)) { sendOne(wr,0);continue; }
        bool success=false;
        badToken=(k==23 || k==221)?tx.word[3]:-1;
        if(id){
            float a[4]={.7f,.2f,.08f,.4f};FMProfile p;
            assert(FMAnalyze(&env,a,4,0,false,nowMS*.001,FMFrameID(nowMS),&p));
            success=FMPublish(&tx,p.words,p.metadata);
        } else {
            assert(width==0);
            float pcm[512];FMLegacyFrame f;
            for(int n=0;n<512;n++)pcm[n]=(k>=380 && k<410)?0.f:.36f*sinf(.05f*n+.01f*j);
            assert(FMLegacyAnalyze(&dsp,pcm,512,0,FMFrameID(nowMS),&f));
            success=FMPublish(&tx,f.words,f.metadata);
        }
        assert(success==(badToken<0));
        sendOne(wr,success?1:-1);
    }
    FMCloseBus(&tx);_exit(0);
}
int main(void){
    model=mmap(NULL,sizeof(*model),PROT_READ|PROT_WRITE,MAP_SHARED|MAP_ANONYMOUS,-1,0);
    assert(model!=MAP_FAILED && atomic_is_lock_free(&model->values[0]));
    FMLevelBus rx[2]={0};
    assert(FMOpenBus(&rx[1],false) && FMOpenBus(&rx[0],true) && nkeys==33);
    int cmd[2][2],done[2][2];pid_t pid[2];
    for(int id=0;id<2;id++){
        assert(!pipe(cmd[id]) && !pipe(done[id]));
        pid[id]=fork();assert(pid[id]>=0);
        if(!pid[id])produce(id,cmd[id][0],done[id][1]);
        close(cmd[id][0]);close(done[id][1]);
    }
    uint64_t last[2]={0},stamp[2]={0},open=0;
    double peak[2]={0};int counts[5]={0},partial=0,stopped=0,ok=0;
    for(int i=0;i<Ticks;i++){
        int k=i%Period;
        nowMS=3000+17*i;
        if(!k)open=nowMS;
        for(int id=0;id<2;id++){
            bool request=k<440 && (!id || k>=150);
            if(!request || !k || k==150 || k%20==0)
                assert(!notify_set_state(rx[id].demand,request?FMDemandValue(nowMS,0):0));
            sendOne(cmd[id][1],i);
        }
        for(int id=0;id<2;id++){
            int code=getOne(done[id][0]);FMLegacyFrame f={0};
            bool got=FMReadNew(&rx[id],last[id],f.words,&f.metadata);
            assert(got==(code>0));
            if(code<0) partial++;
            if(!got)continue;
            ok++;
            stamp[id]=FMFrameTime(f.metadata,open,nowMS);
            assert(stamp[id]==nowMS);last[id]=f.metadata&FMSequenceMask;
            assert(!FMReadNew(&rx[id],last[id],f.words,&f.metadata));
            float x[72],shaped[72],bars[96];double ring[72];
            if(id){
                FMProfile p;float values[64];
                memcpy(p.words,f.words,sizeof(p.words));p.metadata=f.metadata;
                FMUnpack(&p,values);
                for(int n=0;n<72;n++) x[n]=FMResample(values,n,72,true);
            }else FMLegacyUnpack(&f,x,bars);
            FMRingShape(x,shaped);
            for(int n=0;n<72;n++)ring[n]=shaped[n];
            peak[id]=CCPMPeak(ring,72);
        }
        enum CCPMSource s=CCPMSelectSource(k<440,nowMS,open,stamp[0],peak[0],stamp[1],peak[1],0);
        if(k>=440){assert(s==CCPMWaiting);stopped++;}
        if(k==0 || k==300 || k==410)assert(s==CCPMDirect);
        if(k>=150 && k<300)assert(s==CCPMWave);
        if(k>=139 && k<150)assert(s==CCPMSilence);
        counts[s]++;
    }
    for(int id=0;id<2;id++){
        int status=0;assert(waitpid(pid[id],&status,0)==pid[id] && WIFEXITED(status) && !WEXITSTATUS(status));
        close(cmd[id][1]);close(done[id][0]);FMCloseBus(&rx[id]);
    }
    assert(!munmap(model,sizeof(*model)));
    printf("PASS 3 Linux processes, mock notify state, %d ticks, %d accepted frames, %d rejected partial writes, %d closed ticks, %d primary, %d alternate, %d no live frames\n",
        Ticks,ok,partial,stopped,counts[1],counts[2],counts[3]);
}
