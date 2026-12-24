#!/bin/bash
# Cross-check the *uncompressed demo renderer* against a separate integer
# rounded rectangle. Deliberately exclude text, transitions and ambient dust.
set -eu
src="$(cd "$(dirname "$0")/.." && pwd)"
temp=$(mktemp -d)
trap 'rm -rf -- "$temp"' EXIT
ln -s "$src" "$temp/edition"
mkdir "$temp/run"
cp "$src/Preview/Glow48/render.cpp" "$temp/run/"
cd "$temp/run"
# Use the scale of the test case for both fitting and rounding.
sed -i 's/level,3\.);/level,scale);/;s/roundf(w\*3))\/3/roundf(w*scale))\/scale/' render.cpp
grep -q 'roundf(w\*scale))/scale' render.cpp
cat > pixels.cpp <<'CPP'
#define main demo_cli
#include "render.cpp"
#undef main
static bool inside(int x,int y,Rect a) {
    int dx=max(0,abs(2*(x-a.x)+1-a.w)-(a.w-2*a.r));
    int dy=max(0,abs(2*(y-a.y)+1-a.h)-(a.h-2*a.r));
    return dx*dx+dy*dy<=4*a.r*a.r;
}
int main() {
    long long frames=0,outer=0,fail=0,active=0;
    #pragma omp parallel for num_threads(3) reduction(+:frames,outer,fail,active) schedule(dynamic)
    for(int style=0;style<7;style++){
        Frame data(N,12);
        vector<Rect> tiles;
        for(int sc:{2,3})for(int pt:{56,68,80,92,108})for(int radius:{0,12,19,38,90}){
            int w=pt*sc,r=min(w/2,radius*sc);
            tiles.push_back(Rect{135,510,w,w,r,(float)sc,.171f*style+.06f});
        }
        for(Rect a:tiles){
            vector<int> checks;
            for(int y=a.y-3;y<a.y+a.h+3;y++)for(int x=a.x-3;x<a.x+a.w+3;x++)
                if(!inside(x,y,a))checks.push_back(3*(W*y+x));
            for(int level=1;level<=5;level++){
                Tile tile(a,style,level);
                for(int j=0;j<32;j++){
                    for(int y=a.y-3;y<a.y+a.h+3;y++)
                        memset(data.data()+3*(W*y+a.x-3),12,(a.w+6)*3);
                    tile.draw(data,tile.duration*j/32.);
                    for(int i:checks)fail+=data[i]!=12||data[i+1]!=12||data[i+2]!=12;
                    outer+=checks.size();
                    int mid=3*(W*a.y+a.x+a.w/2);
                    bool hit=false;
                    for(int y=0;y<8;y++,mid+=3*W)
                        hit|=data[mid]!=12||data[mid+1]!=12||data[mid+2]!=12;
                    active+=hit;
                    frames++;
                }
            }
        }
    }
    printf("%s 1x1 2x/3x simulated borders before encoding: %lld tile frames, %lld outside pixels checked, %lld changed outside, %lld with active top edge.\n",
        fail==0 && active==frames?"PASS":"FAIL",frames,outer,fail,active);
    return fail!=0 || active!=frames;
}
CPP
g++ -std=c++17 -O3 -fopenmp pixels.cpp -o pixels
./pixels
