#include "../Common/SplitGeometry.h"
#include <stdio.h>
#include <assert.h>
static unsigned cases,moves;
static void test(char *order,int pos) {
    if (pos<CCPCount) {
        for (int i=pos;i<CCPCount;i++) {
            char a=order[i]; order[i]=order[pos];order[pos]=a;
            test(order,pos+1);
            order[pos]=order[i];order[i]=a;
        }
        return;
    }
    for (unsigned state=0;state<729;state++) {
        unsigned bits=0,units=0,occupied=0;
        int size[CCPCount];
        for (int i=0,n=state;i<CCPCount;i++,n/=3) {
            size[i]=n%3;
            bits|=CCPSizeBits(i,size[i]-1);
            units+=size[i];
        }
        CCPGrid g=CCPArrange(order,bits);
        assert(g.rows==(units?(int)(units+3)/4:1));
        double h=CCPPreviewHeight(356,g.rows);
        CCPCompactLayout layout=CCPResolveLayout(g,356,h,(CCPReference){0},3);
        for (int i=0;i<CCPCount;i++) {
            CCPCell c=g.cell[i];
            assert(c.w==size[i]);
            CCRect r=layout.boxes[i];
            if (!c.w) {
                assert(!r.width && !r.height && !CCPBox(g,i,356,h,0).width);
                char out[7]; CCPDropOrder(order,bits,i,(i+1)%6,out);
                assert(!strcmp(order,out));
                continue;
            }
            unsigned mask=((1u<<c.w)-1)<<(4*c.y+c.x);
            assert(!(occupied&mask)); occupied|=mask;
            assert(c.x+c.w<=4 && c.y<g.rows);
            assert(r.x>=0 && r.y>=0 && r.width>0 && r.height>=77);
            assert(r.x+r.width<=356 && r.y+r.height<=h);
            for (int j=0;j<i;j++) if (size[j]) {
                CCRect b=layout.boxes[j];
                assert(b.x+b.width<=r.x || b.y+b.height<=r.y ||
                       r.x+r.width<=b.x || r.y+r.height<=b.y);
                for (int reverse=0;reverse<2;reverse++) {
                    int from=reverse?j:i,to=reverse?i:j;
                    char out[7]; CCPDropOrder(order,bits,from,to,out);
                    CCPGrid moved=CCPArrange(out,bits);
                    assert(CCPOrderOK(out) && moved.rows==g.rows);
                    assert(CCPDistance(moved.cell[from],g.cell[from])>0);
                    for (int n=0;n<CCPCount;n++) assert(moved.cell[n].w==size[n]);
                    moves++;
                }
            }
        }
        cases++;
    }
}
int main(void) {
    char order[]=CCP_DEFAULT_ORDER;
    test(order,0);
    assert(cases==524880 && moves==6998400);
    printf("%u visible tile drag operations passed\n",moves);
    printf("%u visibility/size/order combinations passed\n",cases);
}
