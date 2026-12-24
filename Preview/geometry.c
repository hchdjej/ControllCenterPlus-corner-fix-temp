#include "../Common/StackPlacement.h"
#include <stdio.h>
#include <assert.h>
int main(void) {
    const double x=72,y=624,w=385,h=572,scale=3,side=2220./13.;
    CCRect all={x/2,y/2,w/2,h/2};
    double dy=(h-side)/2;
    CCPStackOrder order={{2,0,6}};
    CCPStackOrder swapped=CCPStackChoose(order,0,6);
    printf("{\"rows\":[");
    for (int r=0;r<3;r++) {
        CCRect separate={x/2,(y+dy*r)/2,w/2,side/2};
        assert(CCPCanJoinRow(all,separate,r,scale));
        CCRect joined=CCPJoinRow(all,separate,r,scale);
        printf("%s{\"y0\":%.4f,\"h0\":%.4f,\"y1\":%.4f,\"h1\":%.4f,\"a\":%d,\"b\":%d,\"corners\":%u}",
               r?",":"",separate.y*2,separate.height*2,joined.y*2,joined.height*2,order.item[r],swapped.item[r],CCPGroupCornerBits(r));
    }
    puts("]}");
}
