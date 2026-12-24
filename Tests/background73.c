#include "../Common/MusicBackgroundPolicy.h"
#include "../Common/MusicMisc.h"
#include "../Common/MusicExpanded.h"
#include <stdio.h>
#include <assert.h>
int main(void) {
    unsigned states=0,light=0,full=0,poster=0;
    for(unsigned bits=0;bits<2048;bits++){
#define B(k) ((bits>>k)&1)
        CCPMBGInput x={B(0),B(1),B(2),B(3),B(4),B(5),B(6),B(7),B(8),B(9),B(10)};
        CCPMBGMode m=CCPMBGChoose(x);
        bool visible=B(0) && B(1) && B(2) && !(B(4) && B(3));
        assert((m!=CCPMBGOff)==visible);
        assert((m==CCPMBGPhoto)==(visible && (!B(5)||B(9)||B(10))));
        if(m==CCPMBGLight){assert(B(6) && (B(7)||B(8)));++light;}
        if(m==CCPMBGFull){assert(!B(6) || (!B(7)&&!B(8)));++full;}
        if(m==CCPMBGPhoto)++poster;
        ++states;
    }
    assert(CCPMBGResume(NAN,15)==0 && CCPMBGResume(8,INFINITY)==0);
    assert(CCPMBGResume(7.5,3)==1.5 && CCPMBGResume(4.99,5)==0);
    printf("PASS %u states including %u full, %u light, %u poster.\n",states,full,light,poster);
    unsigned n=0;
    for(unsigned j=0;j<64;j++){
        CCPMIdleState s={0};
        bool playing=j&1,metadata=j&2;
        double duration=(j&4)?180:0;
        CCPMUpdateIdle(&s,true,j&8,j&16,playing,metadata,duration);
        if(j&32)CCPMTapTwice(&s);
        bool idle=!playing && !metadata && duration<=.1;
        for(int hide=0;hide<2;hide++) for(int copy=0;copy<2;copy++)for(int capture=0;capture<2;capture++){
            CCPMBGInput input={true,true,true,s.mode==CCPMNowPlaying,hide,true,copy,capture,false,false,false};
            // R6 refresh sends !idle to showForPlayback:visible:.
            assert((CCPMBGChoose(input)!=CCPMBGOff)==(!hide||idle));++n;
        }
    }
    printf("PASS %u comparisons against R6 song/idle visibility including paused playback, empty and double tap.\n",n);
    CCPMusicValues v={.scale=.8,.font=13,.length=1,.spacing=44};
    unsigned layouts=0;
    for(int mode=0;mode<4;mode++)for(int shortSide=60;shortSide<=100;shortSide++)
      for(int gap=8;gap<=18;gap++)for(int expand=0;expand<2;expand++){
        CCSize g=CCPMusicGrid(true,mode);
        double w=g.width*shortSide+(g.width-1)*gap,h=g.height*shortSide+(g.height-1)*gap;
        if(expand){w=350;h=345;}
        CCPMExpansion state={.target=expand};CCPMExpanded e;
        CCPMusicFrames f=CCPMVisibleFrames(&state,w,h,v,&e);
        double height=expand?e.height:h;
        assert(f.side>0 && f.buttonY<=height && f.coverY>=0 && f.seekX<=w && f.seekY<height);
        if(expand)assert(height<e.footerY-e.footerH/2);
        ++layouts;
      }
    printf("PASS %u compact and expanded bounds including all four grid modes.\n",layouts);
}
