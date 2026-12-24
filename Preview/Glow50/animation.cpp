// Standalone simulation. The opacity curve and vector paths come from
// the tweak. The sample hand motion and UI are illustrative, not device data.
#define main render48
#include "render.cpp"
#undef main
#include "../edition/Common/GlowTransition.h"
constexpr int count50=8, total=1200;
constexpr int first[]={0,150,450,750,960,1200};
struct Key{float t,p;};
const Key keys[]={
 {0,1},{2.62f,1},{3.01f,0},{3.41f,0},{3.82f,1},{4.68f,1},{5.05f,0},{5.57f,0},{6.02f,1},
 {7.52f,1},{8.53f,.50f},{10.32f,.50f},{11.32f,1},
 {12.51f,1},{13.24f,.34f},{13.83f,.78f},{14.46f,.26f},{15.30f,1},
 {16.1f,1},{16.78f,0},{17.91f,0},{18.55f,1},{20.5f,1}
};
float openness(float t){
 for(int i=1;i<int(size(keys));i++){
  Key a=keys[i-1],b=keys[i];
  if(t<=b.t)return a.p+(b.p-a.p)*sm((t-a.t)/(b.t-a.t));
 }
 return 1;
}
struct FrameState{float p,g;};
FrameState driver[total];
Frame backgrounds[5],digits[101],buttons,coverage;
vector<Tile> tiles;
Frame load(string name,int count){
 auto f=fopen((name+".raw").c_str(),"rb");assert(f);
 Frame a(count);auto done=fread(a.data(),1,count,f);assert(int(done)==count);fclose(f);return a;
}
void prepare(){
 for(int k=0;k<5;k++)backgrounds[k]=load("bg"+to_string(k),N);
 for(int k=0;k<=100;k++)digits[k]=load("digits"+to_string(k),165*67);
 buttons=load("buttons",N);coverage=load("coverage",W*H);
 for(int k=0;k<count50;k++){
  Rect r={94+308*(k%3),450+308*(k/3),k==7?584:276,276,67,3.55f,fract(.13f+.253f*k)};
  tiles.emplace_back(r,k==7?0:k,3);
 }
 CCGGate gate{CCGShown,1,false};
 int hidden=0;
 for(int i=0;i<total;i++){
   float p=openness(i/60.f);
   CCGReadGate(&gate,p,true);
   assert(abs(gate.alpha-CCGVisibility(p))<1e-6);
   driver[i]={p,(float)gate.alpha};
   if(!p) { hidden++;assert(!gate.alpha); }
 }
 fprintf(stderr,"PASS 1200 positions, %d hidden frames, using CCGReadGate\n",hidden);
}
void line50(Frame &out,int cy,float v,int color){
 int dx=336+roundf(v*507);
 for(int j=-16;j<=16;j++)for(int x=319;x<=860;x++){
  float f=sat(max(min(6.4f-abs(j),min(x-330.f,dx+.5f-x)),14.5f-sqrtf(sq(j)+sq(x-dx))));
  if(!f)continue;
  auto ptr=&out[3*((cy+j)*W+x)];Col c(ptr);c.mix(color,f);c.write(ptr);
 }
 const auto &d=digits[lround(v*100)];
 for(int y=0;y<67;y++)for(int x=0;x<165;x++)if(d[y*165+x]){
  auto p=&out[3*(W*(cy-32+y)+x+858)];Col c(p);c.mix(color,d[y*165+x]/255.f);c.write(p);
 }
}
void paint(Frame &out,int n){
 float t=n/60.f;
 int s=int(upper_bound(first,first+5,n)-first)-1;
 out=backgrounds[s];
 for(int i=1;i<5;i++){
  if(abs(n-first[i])>=7) continue;
  float v=sm(.5f+(n-first[i])/14.f);
  for(auto area: {pair<int,int>(180,384),pair<int,int>(1404,1462)})
   for(int j=3*W*area.first;j<3*W*area.second;j++)out[j]=roundf(backgrounds[i-1][j]*(1-v)+backgrounds[i][j]*v);
 }
 auto [p,g]=driver[n];
 line50(out,1540,p,0xECF6FF);line50(out,1654,g,0x7AF1D7);
 // Slow, local starlight. No flare or glow is drawn outside a module.
 for(int k=0;k<26;k++){
  int x=32+(137*k+47)%1014,y=410+(239*k+18)%393;
  float a=.35f+.32f*sinf(t*1.6f+.87f*k);
  for(int dy=-6;dy<=6;dy++)for(int dx=-6;dx<=6;dx++){
   float glow=expf(-.54f*(dx*dx+dy*dy))+.15f*expf(-.086f*(dx*dx+dy*dy));
   auto dest=out.data()+3*(W*(y+dy)+x+dx);Col c(dest);c.mix(0xffffff,a*glow);c.write(dest);
  }
 }
 if(p>0){
  thread_local Frame layer;layer=buttons;
  for(int k=0;k<count50;k++){
   const auto &tile=tiles[k];Rect a=tile.a;
   float opacity=k==7?1:g;
   if(opacity>0)tile.draw(layer,t);
   float offset=-(1-p)*(78+3*(k/3));
   int y0=floorf(offset);float f=offset-y0;
   for(int iy=0;iy<=a.h;iy++)for(int ix=0;ix<a.w;ix++){
     int src=(iy+a.y)*W+a.x+ix;
     float u=coverage[src]/255.f*(1-f),v=coverage[src-W]/255.f*f;
     float sum=u+v;if(sum==0)continue;
     float baseGain=1-p*sum;
     int dest=3*(src+y0*W);
     for(int c=0;c<3;c++){
        int j=src*3+c;
        float orig=u*buttons[j]+v*buttons[j-W*3];
        float rim=u*layer[j]+v*layer[j-W*3];
        out[dest+c]=clamp((int)(.5f+out[dest+c]*baseGain+p*(orig+(rim-orig)*opacity)),0,255);
     }
   }
  }
 }
}
int main(int argc,char **argv){
 prepare();
 if(argc>1){
   for(int i=1;i<argc;i++){
     int n=atoi(argv[i]); Frame out;paint(out,n);
     FILE *f=fopen(("still"+to_string(n)+".rgb").c_str(),"wb");
     fwrite(out.data(),1,N,f);fclose(f);
   }
   return 0;
 }
 const int batch=9;Frame out[batch];
 for(int k=0;k<total;k+=batch){
  #pragma omp parallel for num_threads(3) schedule(static)
  for(int i=0;i<batch;i++)if(k+i<total)paint(out[i],k+i);
  for(int i=0;i<batch;i++)if(k+i<total)if(fwrite(out[i].data(),1,N,stdout)!=N)return 2;
 }
}
