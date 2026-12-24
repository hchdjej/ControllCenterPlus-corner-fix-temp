const {createCanvas, Path2D,GlobalFonts}=require('@napi-rs/canvas'),fs=require('fs');
let C;
const W=390,H=390*16/9,TAU=Math.PI*2;
const clamp=(x,lo=0,hi=1)=>Math.min(hi,Math.max(lo,x)),mix=(a,b,t)=>a+(b-a)*t,lin=(t,a,b)=>clamp((t-a)/(b-a)),ease=x=>x*x*(3-2*x),smooth=(t,a,b)=>ease(lin(t,a,b)),tri=x=>1-Math.abs((x%1)*2-1);
function rand(seed){return ()=>((seed=Math.imul(seed,1664525)+1013904223>>>0)/4294967296)}
function rgb(s){return [1,3,5].map(i=>parseInt(s.slice(i,i+2),16))}
function hex(r){return '#'+r.map(a=>clamp(Math.round(a),0,255).toString(16).padStart(2,'0')).join('').toUpperCase()}
function fade(c,k){return 'rgba('+rgb(c).join(',')+','+clamp(k)+')'}
function blend(x,y,f){const b=rgb(y);return hex(rgb(x).map((a,i)=>mix(a,b[i],f)))}
function ctx(c){C=c.getContext('2d');C.imageSmoothingEnabled=true;C.imageSmoothingQuality='high';C.lineJoin='round';C.lineCap='round';return C}
function group(fn,alpha=1){if(alpha<0.0001)return;C.save();C.globalAlpha*=clamp(alpha);fn();C.restore()}
function rpath(x,y,w,h,r){C.beginPath();C.roundRect(x,y,w,h,Math.min(w/2,h/2,r))}
function box(x,y,w,h,r,color,stroke=null,lw=.5){rpath(x,y,w,h,r);if(color){C.fillStyle=color;C.fill()}if(stroke){C.strokeStyle=stroke;C.lineWidth=lw;C.stroke()}}
function oval(x,y,r,c,stroke=null,lw=1){C.beginPath();C.arc(x,y,r,0,TAU);if(c){C.fillStyle=c;C.fill()}if(stroke){C.strokeStyle=stroke;C.lineWidth=lw;C.stroke()}}
function line(x,y,a,b,color,w){C.beginPath();C.moveTo(x,y);C.lineTo(a,b);C.strokeStyle=color;C.lineWidth=w;C.stroke()}
function grad(x,y,u,v,...colors){let g=C.createLinearGradient(x,y,u,v);colors.forEach((c,i)=>{if(Array.isArray(c))g.addColorStop(c[0],c[1]);else g.addColorStop(i/(colors.length-1),c)});return g}
function halo(x,y,r,c,k=1){let g=C.createRadialGradient(x,y,0,x,y,r);g.addColorStop(0,fade(c,k));g.addColorStop(.47,fade(c,k*.46));g.addColorStop(1,fade(c,0));C.fillStyle=g;C.fillRect(x-r,y-r,2*r,2*r)}
const white='#ffffff',fg='#F8FAFF',soft='#B8C0D1',dim='#939FB8',mint='#66F0D9',blue='#54ADFF',green='#31D36B';
function txt(s,x,y,font=14,col=fg,bold=0,align='left',width=0,track=0){
 C.font=(bold?'700 ':'400 ')+font+'px Inter';C.textAlign=align;C.textBaseline='alphabetic';C.fillStyle=col;
 if(track)C.letterSpacing=track+'px';
 const len=C.measureText(s).width;
 if(width && len>width)C.fillText(s,x,y+font*.354,width);else C.fillText(s,x,y+font*.354);
 if(track)C.letterSpacing='0px';
}
function tex(c,scale,seed){const f=rand(seed);let pix=C.getImageData(0,0,c.width,c.height);for(let i=0;i<pix.data.length;i+=4){let d=scale*(f()-.5);pix.data[i]+=d;pix.data[i+1]+=d;pix.data[i+2]+=d}C.save();C.resetTransform();C.putImageData(pix,0,0);C.restore()}
// Original small-format cover illustrations. Each has a luminous disc, cut-paper peaks and rippled reflections.
function art(which){
 let c=createCanvas(600,600);ctx(c);C.scale(6,6);
 const r=rand(55+30*which), light=which?'#A3FFFF':'#FFDB98',mid=which?'#14D9FF':'#FF9638',night=which?'#0173B0':'#EB5432';
 box(0,0,100,100,0,grad(0,0,0,100,night,[.46,mid],[.67,light],[1,night]));
 halo(53,41,66,light,.76);halo(50,39,33,light,.55);
 for(let i=0;i<70;i++)oval(100*r(),r()*48,r()*.38,fade('#fffaff',r()*.9));
 group(()=>{C.translate(53,40);C.rotate(-.33);C.strokeStyle=fade('#ffffff',.45);C.lineWidth=.18;C.beginPath();C.ellipse(0,0,53,15,0,0,TAU);C.stroke();oval(-44,-8.4,1.15,'#FFF9D5')});
 oval(53,40,22,grad(53,19,53,61,'#fffef1',which?'#CCFEFF':'#FFE7AE',light));
 for(let j=0;j<6;j++){
  let y=42+j*2.77;box(29,y,49,.28+j*.15,0,fade(mid,.42));
 }
 for(let k=0;k<4;k++){
  let ink=blend(which?'#128ACC':'#D43C28',which?'#020F44':'#361337',k/3);
  C.beginPath();C.moveTo(-1,75);
  let noise=0;
  for(let j=-1;j<=101;j+=.33){
   const base=58+k*4.1-((Math.cos(j/18+1.2*k)+1)*.5+0.1)*Math.pow(Math.abs(j-54)/52,.66)*21;
   noise=noise*.9+(r()-.5)*2.5;C.lineTo(j,base+Math.sin(j*.3+k)+noise);
  }
  C.lineTo(101,100);C.lineTo(-1,100);C.fillStyle=ink;C.fill();
 }
 box(0,69,100,31,0,grad(0,69,0,100,mid,night,which?'#031153':'#45152E'));
 for(let j=0;j<860;j++){let y=r()*31,x=100*r();line(x,69+y,x+1+5*r(),69+y,fade(Math.abs(x-50)<4+y*.36?light:night,.06+r()*.77),.22+r()*.75)}
 for(let side=0;side<2;side++)group(()=>{
  if(side){C.translate(100,0);C.scale(-1,1)}
  let ink=which?'#031437':'#381125';C.beginPath();C.moveTo(0,46+side*13);for(let i=0;i<=43;i++)C.lineTo(i,58+side*6+Math.sqrt(i)*3.64+r()*2+Math.cos(i/5));C.lineTo(0,84);C.fillStyle=ink;C.fill();
  for(let i=0;i<27;i++){let x=r()*36,y=58+side*6+Math.sqrt(x)*3.64+r()*2+Math.cos(x/5);line(x,y,x,y-(.4+r()*4.7),ink,.5)}
 });
 tex(c,14,551);return c;
}
function stage(scale,seed=123){
 let b=createCanvas(Math.round(W*scale),Math.round(H*scale));ctx(b);C.scale(scale,scale);
 box(0,0,W,H,0,grad(0,0,W,H,'#131631','#0A0C16','#09101B'));
 halo(10,119,277,'#245679',.64);halo(387,150,281,'#523797',.58);
 halo(58,262,232,'#0B828D',.35);halo(386,336,210,'#9B438C',.14);
 halo(47,669,295,'#103955',.22);halo(409,630,243,'#33275B',.27);
 for(let i=0;i<186;i++){
  C.beginPath();C.moveTo(-48,180-i*.35);C.bezierCurveTo(128,416-i*.97,262,280-i*.41,431,3+i*.71);
  C.strokeStyle=grad(0,100,390,80,fade('#39FFD6',.002+i*i*.00000044),fade('#9995FF',.007),fade('#CF83FF',.001+i*i*.00000056));C.lineWidth=1.6;C.stroke()
 }
 tex(b,4,seed);return b
}
function playerBG(i){
 let c=createCanvas(1050,516);ctx(c);C.scale(3,3);
 box(0,0,350,172,0,grad(0,0,350,172,'#222D40','#171625','#181E31'));
 halo(37,0,157,i?'#107BBB':'#EB623F',.32);halo(318,-8,189,i?'#384F9F':'#723F84',.41);halo(78,171,173,'#175272',.34);
 tex(c,5,102);return c
}
function assets(scale){
 const covers=[art(0),art(1)],backs=[playerBG(0),playerBG(1)];const bg=stage(scale);
 return {covers,backs,bg}
}
if(process.argv[2]==='art'){
 for(let i=0;i<2;i++){const a=art(i);fs.writeFileSync('art'+i+'.png',a.toBuffer('image/png'));for(let k of [20,24]){let sample=createCanvas(k,k);ctx(sample);C.drawImage(a,0,0,k,k);fs.writeFileSync('art'+i+'-'+k+'.bin',sample.data())}}
}
module.exports={ctx,assets,W,H,TAU,clamp,mix,lin,ease,smooth,tri,rand,rgb,hex,fade,blend,group,rpath,box,oval,line,grad,halo,white,fg,soft,dim,mint,blue,green,txt}
