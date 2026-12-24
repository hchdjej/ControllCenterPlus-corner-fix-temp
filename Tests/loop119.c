#include "../Common/VideoLoopPolicy119.h"
#include <assert.h>
#include <pthread.h>
#include <stdio.h>

static atomic_size_t usage;
static void *contend(void *arg) {
    size_t limit=CCVLoopLimit119(false);
    size_t bytes=CCVLoopEstimate119((uintptr_t)arg%2?512:256,256,20,1,false).bytes;
    for (unsigned i=0;i<10000;i++) {
        if (CCVLoopReserve119(&usage,bytes,limit)) {
            size_t n=atomic_load(&usage);
            assert(n>=bytes && n<=limit);
            CCVLoopRelease119(&usage,bytes);
        }
    }
    return NULL;
}
static void reservations(void) {
    size_t limit=CCVLoopLimit119(false);
    assert(limit==6u<<20 && CCVLoopLimit119(true)==12u<<20);
    assert(!CCVLoopReserve119(&usage,0,limit));
    assert(!CCVLoopReserve119(&usage,SIZE_MAX,limit));
    assert(CCVLoopReserve119(&usage,limit,limit));
    assert(!CCVLoopReserve119(&usage,1,limit));
    CCVLoopRelease119(&usage,limit);
    pthread_t threads[8];
    for (uintptr_t i=0;i<8;i++)
        assert(!pthread_create(threads+i,NULL,contend,(void *)i));
    for (unsigned i=0;i<8;i++) assert(!pthread_join(threads[i],NULL));
    assert(!atomic_load(&usage));
}
static void planes(void) {
    uint8_t src[640*256],dst[640*256];
    for (size_t i=0;i<sizeof src;i++) src[i]=(uint8_t)(i*31+(i>>8)*11);
    for (size_t w=64;w<=512;w+=64) for (size_t stride=w;stride<=w+128;stride+=64)
        for (size_t pitch=w;pitch<=w+128;pitch+=64) for (size_t rows=128;rows<=256;rows+=128) {
            memset(dst,0x78,sizeof dst);
            assert(CCVLoopCopyPlane119(dst,pitch,src,stride,w,rows));
            for (size_t row=0;row<rows;row++) {
                assert(!memcmp(dst+row*pitch,src+row*stride,w));
                for (size_t x=w;x<pitch;x++) assert(dst[row*pitch+x]==0x78);
            }
        }
    assert(!CCVLoopCopyPlane119(NULL,512,src,512,512,2));
    assert(!CCVLoopCopyPlane119(dst,512,NULL,512,512,2));
    assert(!CCVLoopCopyPlane119(dst,511,src,512,512,2));
    assert(!CCVLoopCopyPlane119(dst,512,src,511,512,2));
    assert(!CCVLoopCopyPlane119(dst,SIZE_MAX,src,512,512,2));
    assert(!CCVLoopCopyPlane119(dst,512,src,512,512,SIZE_MAX));
}
int main(void) {
    assert(!CCVLoopEstimate119(1920,1080,20,1,true).frames);
    assert(!CCVLoopEstimate119(512,258,20,1,true).frames);
    assert(!CCVLoopEstimate119(255,256,20,1,true).frames);
    assert(!CCVLoopEstimate119(256,256,20,2.01,true).frames);
    assert(!CCVLoopEstimate119(256,256,30,1,true).frames);
    assert(!CCVLoopEstimate119(256,256,20,NAN,true).frames);
    assert(!CCVLoopEstimate119(INFINITY,256,20,1,true).frames);
    assert(!CCVLoopEstimate119(256,256,0,1,true).frames);
    assert(!CCVLoopEstimate119(512,256,20,2,false).frames);
    assert(CCVLoopEstimate119(512,256,20,2,true).frames==40);
    unsigned tested=0;
    for (unsigned hz=1;hz<=20;hz++) for (unsigned frames=1;frames<=2*hz;frames++) {
        CCVLoopPlan119 plan=CCVLoopEstimate119(256,256,hz,(double)frames/hz,false);
        assert(plan.frames==frames && plan.bytes<=4u<<20);
        assert(!CCVLoopInOrder119(plan,0,0,.001,1./hz));
        assert(!CCVLoopInOrder119(plan,0,0,0,NAN));
        assert(!CCVLoopInOrder119(plan,0,0,0,-1.));
        double end=0;
        for (unsigned i=0;i<frames;i++) {
            assert(!CCVLoopComplete119(plan,i,end));
            assert(CCVLoopInOrder119(plan,i,end,(double)i/hz,1./hz));
            if (i) {
                assert(!CCVLoopInOrder119(plan,i,end,(double)(i-1)/hz,1./hz));
                assert(!CCVLoopInOrder119(plan,i,end,(double)(i+1)/hz,1./hz));
            }
            end+=1./hz;
        }
        assert(!CCVLoopInOrder119(plan,frames,end,end,1./hz));
        assert(!CCVLoopComplete119(plan,frames,end-.01));
        assert(CCVLoopComplete119(plan,frames,end));
        tested++;
    }
    reservations();planes();
    printf("PASS 119: %u complete loops, rejects partial timelines, NV12 row bytes and 80000 concurrent reservations\n",tested);
    return 0;
}
