// Render a standalone approximation of Core Animation with the tweak's geometry.
// Build from this directory with g++ -O3 -march=native -fopenmp render.cpp -o render.
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <vector>
#include <algorithm>
#include <array>
#include <string>
#include <cassert>
#include <memory>
#include <omp.h>
#include "../edition/Common/GlowGeometry.h"
using namespace std;
using byte_t=unsigned char;
using Frame=vector<byte_t>;
constexpr int W=1080,H=1920,N=W*H*3, FPS=60, FEND=4050;
constexpr float tau=2*M_PI;
inline float sat(float a){return max(0.f,min(1.f,a));}
inline float fract(float x){return x-floorf(x);}
inline float sm(float x){x=sat(x);return x*x*(3-2*x);}
inline float sq(float x){return x*x;}
inline float tent(float x){return 1-abs(2*fract(x)-1);}
inline float wrap(float x){return x-roundf(x);}
struct Col{
 float r,g,b;
 Col():r(0),g(0),b(0){}
 Col(float a,float b,float c):r(a),g(b),b(c){}
 Col(int n):r(n>>16),g((n>>8)&255),b(n&255){}
 inline void mix(Col c,float f){f=sat(f);r+=f*(c.r-r);g+=f*(c.g-g);b+=f*(c.b-b);}
 inline void add(Col c,float a){r+=a*c.r;g+=a*c.g;b+=a*c.b;}
 inline Col(const byte_t *k):r(k[0]),g(k[1]),b(k[2]){}
 inline void write(byte_t *k) const {k[0]=min(255.f,r+.5f);k[1]=min(255.f,g+.5f);k[2]=min(255.f,b+.5f);}
};
constexpr int accent[]={0xd7eaff,0xffaf79,0x6bffdd,0xfe96ca,0xffd398,0x66e1ff,0xffaccb};
const Col white(0xffffff);
struct Point{float x,y;};
struct Sample{int idx; float d,u,z,angle,dx,dy;};
struct Rect{int x,y,w,h,r; float scale,phase;};
const Rect detail[]={{84,446,912,416,108,5.52,.072},{84,928,442,678,58,2.8,.34},{554,928,207,442,58,2.8,.117},{789,928,207,442,58,2.8,.638},{554,1398,207,208,58,2.8,.303},{789,1398,207,208,58,2.8,.73}};
struct Tile {
 Rect a;
 CCGTrack p;
 vector<Sample> samples;
 float L,c,width,scale;
 int style,level;
 double duration;
 inline float perimeter(float px,float py)const{
  float r=p.r+p.inset,x=px,y=py,w=p.w,h=p.h;
  if (x>=r && x<=w-r){if(y<h/2)return (x-r)/L;return (p.x+p.y+p.quarter*2+(w-r-x))/L;}
  if(y>=r && y<=h-r){if(x>w/2)return (p.x+p.quarter+y-r)/L;return (2*p.x+p.y+p.quarter*3+h-r-y)/L;}
  if(x>w*.5f){
    if(y<h*.5f)return (p.x+p.r*(atan2f(y-r,x-w+r)+tau/4))/L;
    return (p.x+p.quarter+p.y+p.r*atan2f(y-h+r,x-w+r))/L;
  }
  if(y>h*.5f)return (2*p.x+p.quarter*2+p.y+p.r*(atan2f(y-h+r,x-r)-tau/4))/L;
  return 1.f+(p.r*(atan2f(y-r,x-r)+tau/4))/L;
 }
 Tile(Rect rect,int st,int level):a(rect),style(st),level(level){
  scale=a.scale;
  p=CCGFit(a.w/scale,a.h/scale,a.r/scale,level,3.);
  L=p.length; c=CCGCenter(p);width=p.width;duration=CCGLap(p,style);
  float rad=p.r+p.inset;
  for(int y=0;y<a.h;y++)for(int x=0;x<a.w;x++){
   float u=(x+.5f)/scale,v=(y+.5f)/scale;
   float dx=abs(u-p.w/2.f)-(p.w*.5-rad),dy=abs(v-p.h*.5f)-(p.h*.5-rad);
   float sd=rad-sqrtf(sq(max(0.f,dx))+sq(max(0.f,dy)))-min(max(dx,dy),0.f);
   float d=sd-p.inset;
   if(d>(style==CCGAurora?8.5f:style==CCGSakura?6.f:5.5f)|| sd<0.f)continue;
   float phi=perimeter(u,v);
   float angle=atan2f(v/p.h-.5f,u/p.w-.5f)/tau;
   samples.push_back({3*((y+a.y)*W+x+a.x),d,phi,fract(phi-c),angle,dx,dy});
  }
 }
 inline float line(float dist,float half)const{return sat(.5f+(half-abs(dist))*scale);}
 inline float rim(const Sample &q,float w)const{
   w=max(1.f,roundf(w*3))/3;
   float d=q.d+p.inset;
   return line(d-w*.5f,.5f*w);
 }
 inline Point ornament(float u,float clearance)const{
   auto center=CCGOrnament(p,u,clearance);
   return {(float)center.x,(float)center.y};
 }
 inline float roundline(float x,float w,float y)const{return sat(.5f+(w-sqrtf(x*x+y*y))*scale);}
 inline Point point(float u,float offset=0)const{auto a=CCGShift(p,u,offset);return {(float)a.x,(float)a.y};}
 template<typename Func>
 void around(Frame &out,Point pt,float r,Func fn) const{
  int x0=max(0,(int)floorf(scale*(pt.x-r))),x1=min(a.w,(int)ceilf(scale*(pt.x+r)));
  int y0=max(0,(int)floorf(scale*(pt.y-r))),y1=min(a.h,(int)ceilf(scale*(pt.y+r)));
  float R=a.r/scale;
  for(int y=y0;y<y1;y++)for(int x=x0;x<x1;x++){
    float u=(x+.5f)/scale,v=(y+.5f)/scale;
    float dx=u-pt.x,dy=v-pt.y;
    float sd=R-sqrtf(sq(max(0.f,abs(u-float(p.w*.5))-(float(p.w*.5)-R)))+sq(max(0.f,abs(v-float(p.h*.5))-(float(p.h*.5)-R))));
    if(sd<0)continue;
    auto pix=out.data()+3*((a.y+y)*W+a.x+x);
    Col b(pix);fn(b,dx,dy);b.write(pix);
  }
 }
 void spark(Frame &out,Point pt,float r,Col tint,float opacity,float rays)const{
  around(out,pt,r+11,[&](Col &b,float x,float y){
    float dist=sqrtf(x*x+y*y);
    float m=max(0.f,dist-r);
    float bloom=.55f*expf(-m*.32f)+.06f*expf(-.016f*dist*dist);
    b.add(tint,bloom*opacity*sm(1.f-(dist-6)/5.f));
    if(!rays)b.mix(0x66acff,opacity*.68*sat(1.3f-m)*line(dist,r+.65f));
    else b.mix(tint,opacity*line(dist,r+.28f));
    b.mix(white,opacity*line(dist,r-(rays?.36f:0.f)));
    if(rays>0){
     float a=sqrtf(abs(y)/rays)+sqrtf(abs(x)/(.8f*rays));
     b.mix(white,opacity*sat((1.1f-a)*5.5f));
    }
  });
 }
 void pearls(Frame &out,float t)const{
  float trail=CCGTrail(p);
  for(auto &q:samples){
   auto pix=out.data()+q.idx; Col b(pix);
   b.mix(0xc2e3ff,.32*rim(q,.60*width));
   float f=fract(t-q.u);
   if(f<.5f){
    int i=min(2,(int)(6*f)); float phase=(f-i/6.f)/trail;
    if(phase<1){
      float o=1-.105*i;
      b.mix(0x64adff,.65*o*line(q.d,CCGTailWidth(p,phase,true)));
      b.mix(white,o*line(q.d,CCGTailWidth(p,phase/.89,false)));
    }
   }
   b.write(pix);
  }
  for(int i=0;i<3;i++)spark(out,point(t-i/6.f),p.dot,0xe1f3ff,1.f-.105f*i,0);
 }
 void wheel(Frame &out,float t)const{
  static const Col palette[]={0xff375f,0xff8c26,0xffea52,0x32fa91,0x36efff,0x5276ff,0xdb49ff,0xff375f};
  static const Col northern[]={0x31ffc5,0x78fff4,0x51aeff,0x9365ff,0xebc1ff,0x63cec7,0x31ffc5};
  bool aur=style==CCGAurora;
  float v[2][2049];
  if(aur)for(int i=0;i<=2048;i++)for(int j=0;j<2;j++)v[j][i]=CCGWave(i/2048.,t,j);
  float s=aur?.78f:1.f;
  for(auto &q:samples){
    float d=q.d,d2=d;
    if(aur){
      float a=fract(q.u)*2048;int n=min(2047,(int)a);
      d-=v[0][n]+(a-n)*(v[0][n+1]-v[0][n]);d2-=v[1][n]+(a-n)*(v[1][n+1]-v[1][n]);
    }
    float outer=line(d,(width+8)*.5*s);
    if(outer==0&&(!aur||abs(d2)>width*.27f+.6f/scale))continue;
    auto pix=out.data()+q.idx;Col b(pix);
    float pos=aur?fract(2*(q.angle+t))*6:fract(q.angle-t)*7;
    int k=min(aur?5:6,(int)pos);auto pal=aur?northern:palette;
    Col rgb=pal[k];rgb.mix(pal[k+1],pos-k);
    if(!aur){
      float m=.045f*rim(q,width+4);
      m+=(1-m)*.088f*rim(q,width+2.6);
      m+=(1-m)*.152f*rim(q,width+1.5);
      m+=(1-m)*.265f*rim(q,width+.675);
      m+=(1-m)*rim(q,width);
      b.mix(rgb,m);b.mix(white,.37f*rim(q,width*.23));b.write(pix);continue;
    }
    float m=.56f*rim(q,.62f*width);
    m+=(1-m)*.088f*line(d,(width+5.2)*.5*s);
    m+=(1-m)*.152f*line(d,(width+3)*.5*s);
    m+=(1-m)*.265f*line(d,(width+1.35)*.5*s);
    m+=(1-m)*line(d,width*.5*s);
    if(aur)m+=(1-m)*.78f*line(d2,width*.27);
    b.mix(rgb,m);
    b.mix(white,(aur?.44:.37)*line(d2,max(.16f,width*(aur?.08f:.1175f))));
    b.write(pix);
  }
 }
 void novas(Frame &out,float t)const{
  bool twin=style==CCGTwin;
  struct Nova{float z,dir,len,shorter,o,r,ray;Col color;};
  Nova list[4];int n=0;
  float tw[2]={.24f+.71f*tent(t*4),.24f+.71f*tent(t*3+.40f)};
  for(int i=0;i<2;i++){
    int m=twin?1:2;
    for(int j=0;j<m;j++){
     float dir=twin&&i?-1:1;
     float z=twin?(i?.5f-t:t):i?2*t+.37f-j*.52f:t-j*.32f;
     float a=abs(wrap(t*2-.5f));
     float pulse=twin?(1+.22f*sq(sat(1-a*6))):1;
     auto color=twin?(i?0xff4eb9:0x1bddff):(i?0xffb759:0x79bfff);
     list[n++]={fract(z),dir,float(CCGWakeLength(p,!twin&&i)),float(CCGWakeLength(p,true)),1-.15f*j,
       float(.8*CCGStarSize(p,twin,!twin&&i)*pulse),float(CCGStarRay(p,twin,!twin&&i)*pulse),color};
    }
  }
  float unit=L/max(5.f,roundf(L/25));
  for(auto &q:samples){
    auto pix=out.data()+q.idx;Col b(pix);
    if(twin){
     b.mix(0xab88ff,.067*rim(q,width+1.35));b.mix(0xab88ff,.28*rim(q,width*.8));
    }else if(abs(q.d)<3){
      b.mix(0xbddaff,.20*rim(q,.64*width));
      float a=q.u*L/unit;
      for(int j=0;j<2;j++)b.mix(j?0xffdeb0:0xbbeaff,tw[j]*.9f*roundline(wrap(a+.5f*j)*unit,max(.45f,width*(j?.215f:.275f)),q.d));
    }
    for(int l=0;l<n;l++){
     auto &e=list[l];float dz=fract((e.z-q.z)*e.dir);
     if(dz>=e.len) continue;
     float u=dz/e.len,w=CCGWakeHalf(p,u,!twin&&l>=2,1);
     b.mix(e.color,e.o*.29f*line(q.d,CCGWakeHalf(p,u,!twin&&l>=2,0)));
     b.mix(e.color,e.o*line(q.d,w));
     if(dz<e.shorter){
      float v=dz/e.shorter;
      b.mix(white,.78*e.o*line(q.d,CCGWakeHalf(p,v,false,2)));
     }
    }
    b.write(pix);
  }
  for(int l=0;l<n;l++){auto &e=list[l];spark(out,ornament(c+e.z,CCGStarClearance(p)),e.r,e.color,e.o,e.ray);}
 }
 void tide(Frame &out,float t)const{
   float w[4]={width+.25f,width+3.8f,width*1.14f,width*.82f};
   int col[4]={0x167aff,0x1bc8ff,0x11efff,0xf3ffff};
   float ends[2],starts[2][4],o[2];
   for(int i=0;i<2;i++){
     float u=fract(t-i*.5f),f=1.43*CCGDrift(u);
     ends[i]=sat(f);
     o[i]=CCGTideFade(u)*(1-.22f*i);
     for(int j=0;j<4;j++)starts[i][j]=sat(f-CCGTideTrail(j));
   }
   for(auto &q:samples){
    auto pix=out.data()+q.idx;Col b(pix);
    b.mix(0x168dff,.106*rim(q,width+1.35));b.mix(0x168dff,.44*rim(q,width*.8));
    float a=abs(wrap(q.z))*2;
    for(int i=0;i<2;i++){
     if(a<starts[i][0]-.055f || a>ends[i]+.055f) continue;
     for(int j=0;j<4;j++){
      if(starts[i][j]>=ends[i]) continue;
      float dist=max(0.f,max(starts[i][j]-a,a-ends[i]))*.5*L;
      b.mix(col[j],o[i]*(j==1?.35:1)*roundline(dist,w[j]*.5,q.d));
     }
    }
    b.write(pix);
   }
   for(int i=0;i<2;i++){
     float u=fract(t-i*.5f),opacity=CCGFoam(u)*(1.f-.22f*i);
     if(opacity<=0) continue;
     for(int side=-1;side<=1;side+=2)spark(out,point(c+side*.5*CCGCrest(u)),p.dot*.74,0x8cecff,opacity,.01f);
   }
 }
 // A table of the radial profile of the split-tipped Bezier petal.
 static float petal(float angle){
   static const auto table=[](){
     array<float,4098> a{};
     for(int part=0;part<2;part++)for(int i=0;i<64000;i++){
       double t=i/64000.,v=1.-t;
       double x=part?.18*v*v*v+3*.54*v*v*t+3*.30*v*t*t:.13*t*v+.18*t*t;
       double y=part?v*v*v+3*.89*v*v*t+3*.26*v*t*t:.86*v*v+2*t*v+t*t;
       int idx=round(4096*atan2(x,y));
       a[idx]=max(a[idx],(float)hypot(x,y));
     }
     return a;
   }();
   float v=min(1.f,angle)*4096;
   int j=v;
   return table[j]+(table[j+1]-table[j])*(v-j);
 }
 void blossom(Frame &out,float t)const{
  for(auto &q:samples){
    auto pix=out.data()+q.idx; Col b(pix);
    b.mix(0xff84ac,.185*rim(q,width+1.35));b.mix(0xff84ac,.77*rim(q,width*.8));b.write(pix);
  }
  int count=CCGFlowers(p);
  float r=CCGPetalRadius(p);
  for(int i=0;i<count;i++){
   for(int j=0;j<2;j++){
    float f=fract(t+(i-.27f*j)/count),ang=2*tau*f*(j?-1:1);
    float o=j?.38+.57*tent(f*3):1;
    Point at=ornament(c+f,CCGFlowerClearance(p));
    around(out,at,r+6,[&](Col &b,float x,float y){
     float D=sqrtf(x*x+y*y),rad=j?.8f*r:r;
     float a=atan2f(x,-y)-ang;
     float u=j?abs(wrap(a/tau))*tau:abs(wrap(a*5/tau))*tau/5;
     if(!j)b.add(0xff4e97,.40*expf(-.5*sq(D/(r*.93f)))*sm((r+5.8f-D)/3.5f));
     if(u>1.0f||D>rad+1.f)return;
     float edge=petal(u)*rad-D;
     if(j)b.mix(0xffc6dd,sat(edge*scale+.5)*o);
     else{
       b.mix(0xfff0f7,sat((edge+.20f)*scale+.5));
       b.mix(i%2?0xff98bc:0xffc8df,sat((edge-.20f)*scale+.5));
       b.mix(0xfff3c8,line(D,r*.26f));
       b.mix(0xffbf55,line(D,r*.26f-.29f));
     }
    });
   }
  }
 }
 void draw(Frame &out,double time)const{
  double cycles=time/duration+a.phase;
  float t=cycles-floor(cycles);
  switch(style){
   case 0:pearls(out,t);break;
   case 1:case 2:wheel(out,t);break;
   case 3:case 4:novas(out,t);break;
   case 5:tide(out,t);break;
   case 6:blossom(out,t);break;
  }
 }
};
struct Scene{
 int start,stop,st,lev;
 Frame plate;
 vector<Tile> tiles;
 void add(string name,int f,int duration,int id,int level){
   st=id;start=f;stop=f+duration;lev=level;
   FILE *p=fopen((name+".rgb").c_str(),"rb");assert(p);plate.resize(N);
   assert(fread(plate.data(),1,N,p)==N);fclose(p);
   if(st<0){
    for(int j=0;j<7;j++)tiles.emplace_back(Rect{84,384+181*j,912,150,48,2.62f,.171f*j+.06f},j,lev);
   }else for(auto r:detail)tiles.emplace_back(r,id,lev);
 }
 void show(Frame &out,int f)const{
   out=plate;
   float t=f/60.f;
   for(auto &tile:tiles)tile.draw(out,t);
   if(st>=0){
    int x0=84+st*132;
    int end=roundf(118*sat(float(f-start)/(stop-start)));
    for(int y=1840;y<1846;y++)for(int x=x0;x<x0+end;x++)Col(accent[st]).write(out.data()+3*(y*W+x));
   }
   // Small points of light outside the mock controls.
   for(int i=0;i<48;i++){
    float u=fract(i*.6180339f),v=fract(i*.3123f-t*(.005f+.002f*(i%4)));
    float x=(i%2?W-32:32)+26*sinf(2*tau*u+t*.32f);
    float y=H*v;
    if(i%5==1){x=(i%2?.805:.18)*W+165*sin(u*tau+t*.22f);y=1634+37*cos(i*.92f+t*.51f);}
    float flux=(.25+.24*sin(3*i+t*.87))*sm(v*10)*sm((1-v)*10);
    float r=1.1+1.65*u;
    if(i%5==1)flux*=.42;
    for(int j=max(0,int(y)-10);j<=min(H-1,int(y)+10);j++)for(int k=max(0,int(x)-10);k<=min(W-1,int(x)+10);k++){
      float d=(sq(y-j)+sq(x-k))/(r*r);
      auto p=out.data()+3*(j*W+k);Col b(p);
      b.add(st>=0?Col(accent[st]):white,flux*(expf(-1.3f*d)+.13f*expf(-.16f*d)));b.write(p);
    }
   }
 }
};
Scene scenes[13];
Frame clearPlate[8];
void init(){
 for(int i=0;i<8;i++){
  FILE *s=fopen(("bg"+to_string(i)+".rgb").c_str(),"rb");assert(s);
  auto &background=clearPlate[i];background.resize(N);
  assert(fread(background.data(),1,N,s)==N);fclose(s);
 }
 scenes[0].add("i",0,300,-1,3);
 for(int j=0;j<7;j++)scenes[j+1].add("s"+to_string(j+1),300+j*450,450,j,3);
 for(int j=0;j<5;j++)scenes[j+8].add("d"+to_string(j+1),3450+j*120,120,-1,j+1);
}
void render(Frame &out,int f){
 int id=0;while(id<12 && f>=scenes[id].stop)id++;
 int cut=-1;
 for(int i=1;i<13;i++)if(abs(f-scenes[i].start)<(i>8?5:21)){cut=i;break;}
 if(cut<0){scenes[id].show(out,f);return;}
 auto &a=scenes[cut-1],&b=scenes[cut];Frame tmp;
 a.show(out,f);b.show(tmp,f);
 float u=(f-b.start)/float(cut>8?10:42)+.5f;
 bool swap=cut==1||cut==8;
 if(cut>8){
   // The simulated stepper moves without double-exposing two numerals.
   int weight=roundf(sm(u)*1024);
   for(int i=0;i<N;i++){
     if(i>=W*3*1670 && i<W*3*1835) {
       if(u>=.5f)out[i]=tmp[i];
     } else out[i]=((1024-weight)*out[i]+weight*tmp[i]+512)>>10;
   }
   return;
 }
 Frame former=out;
 const auto &bgA=clearPlate[a.st+1],&bgB=clearPlate[b.st+1];
 for(int y=0;y<H;y++){
    float yr=y/(float)H;
    float v=u+(.50f-clamp(yr,.18f,.88f))*.58f;
    float mixbg=sm((v-.13f)/.74f);
    float outVisible=1-sm((v-.235f)/.26f);
    float inVisible=sm((v-.495f)/.26f);
    float glide=(y>=150 && y<399)?18.f:swap&&y>=399?12.f:0.f;
    int ya=clamp(y+(int)nearbyint(glide*(1-outVisible)),0,H-1);
    int yb=clamp(y-(int)nearbyint(glide*(1-inVisible)),0,H-1);
    int i0=3*W*y,ia=3*W*ya,ib=3*W*yb;
    const float isolation=swap?1.f:1.f-sm((y-390)/45.f);
    float mixFX=sm((v-.265f)/.47f);
    int wa=roundf(1024*((1-mixFX)*(1-isolation)+outVisible*isolation));
    int wb=roundf(1024*(mixFX*(1-isolation)+inVisible*isolation));
    int center=1024-wa-wb;
    int centerB=roundf(center*mixbg);
    int centerA=center-centerB;
    int shine=roundf(1024*255*(swap?.043f:.028f)*sq(sinf(sm((v-.21f)/.57f)*M_PI)))+512;
    for(int i=0;i<3*W;i++){
      int fA=former[ia+i]*wa,fB=tmp[ib+i]*wb;
      int air=bgA[i0+i]*centerA+bgB[i0+i]*centerB;
      out[i0+i]=clamp((fA+fB+air+shine)>>10,0,255);
    }
 }
}
int main(int argc,char**argv){
 init();
 const int from=argc>1?atoi(argv[1]):0,end=argc>2?atoi(argv[2]):FEND,step=argc>3?atoi(argv[3]):1;
 const int batch=9;
 Frame output[batch];
 for(int k=from;k<end;k+=batch*step){
  #pragma omp parallel for num_threads(3) schedule(static)
  for(int i=0;i<batch;i++)if(k+step*i<end)render(output[i],k+step*i);
  for(int i=0;i<batch;i++)if(k+step*i<end)if(fwrite(output[i].data(),1,N,stdout)!=N)return 2;
  if(k%450==0)fprintf(stderr,"render %d\n",k);
 }
 return 0;
}
