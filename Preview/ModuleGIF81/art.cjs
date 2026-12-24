// Original animated symbols. node art.cjs <output directory>, needs @napi-rs/canvas and ffmpeg.
const {createCanvas,Path2D}=require('@napi-rs/canvas'),fs=require('fs'),cp=require('child_process')
const names=['Jet','Pulse','Prism','Aurora','Orbit','Link','Echo','Solar','Beam']
const tau=2*Math.PI
function art(g,i,t){
 g.save();g.translate(60,60);g.lineCap=g.lineJoin='round'
 const u=t*tau,b=Math.sin(u),a=Math.cos(u),v=(b+1)*.5
 function grad(...c){const f=g.createLinearGradient(-36,-37,31,40);c.forEach((x,i)=>f.addColorStop(i/(c.length-1),x));return f}
 function path(d,c,w){let p=new Path2D(d);if(w){g.lineWidth=w;g.strokeStyle=c;g.stroke(p)}else{g.fillStyle=c;g.fill(p)}}
 function circle(x,y,r,c,w,start=0,end=tau){g.beginPath();g.arc(x,y,r,start,end);if(w){g.lineWidth=w;g.strokeStyle=c;g.stroke()}else{g.fillStyle=c;g.fill()}}
 function star(x,y,r,c){g.save();g.translate(x,y);g.scale(r,r);path('M0 -1 Q.1 -.1 1 0 Q.1 .1 0 1 Q-.1 .1 -1 0 Q-.1 -.1 0 -1',c);g.restore()}
 function line(x,y,X,Y,c,w){g.beginPath();g.moveTo(x,y);g.lineTo(X,Y);g.lineWidth=w;g.strokeStyle=c;g.stroke()}
 const white='#fffaff',blue=grad('#f8ffff','#79f5ff','#4985ff','#ca82ff')
 if(i===0){
  for(let j=0;j<3;j++){let z=((t*2+j/3)%1);line(-26-z*20,12+j*13,-18-z*25,4+j*13,['#ffb84e','#ff6a45','#fff48e'][j],4)}
  g.rotate(.15*b);g.translate(5*a,-5*a)
  path('M-37 -4 L-3 -13 L26 -42 Q37 -51 41 -41 Q45 -36 36 -26 L11 -1 L7 37 L-1 45 L-10 9 L-26 24 L-27 38 L-33 43 L-39 26 L-51 19 L-44 13 L-30 14 L-16 0 L-46 4Z',grad('#ff803e','#fff1a8','#ffb33a','#fa5428'))
  path('M-31 18 L35 -40 L12 -10Z',white);star(7,-28,4+v*3,white)
 }else if(i===1){
  for(let j=0;j<5;j++){let x=j*19-38,h=15+Math.pow(.5+.5*Math.cos(u-j*.94),1.1)*57
   g.beginPath();g.roundRect(x-6,35-h,12,h,6);g.fillStyle=grad('#e7ffad','#89ffe0','#14e7b7','#0dbb89');g.fill()
   circle(x,26-h,4,white)}
  line(-40,46,40,46,'#96ffe4',3)
 }else if(i===2){
  g.rotate(b*.11)
  for(let k=0;k<2;k++)circle(0,0,49,k?'#f488ff':'#88ecff',4,u+k*Math.PI,u+k*Math.PI+1.7)
  path('M-23 -22 L25 18 L-3 38 L-3 -38 L25 -18 L-23 22',grad('#bffffc','#4bcbff','#e3a3ff','#fb81f7'),9)
  star(49*a,49*b,6,white);star(-49*a,-49*b,6,white)
 }else if(i===3){
  const arcs=[['#ff6aab','#ffa88b'],['#bf76ff','#78d1ff'],['#51e2ff','#5bffe6']]
  for(let j=0;j<3;j++){
   const f=(t+(2-j)*.19)%1,r=29+j*16+1.9*Math.sin(f*tau)
   let l=g.createLinearGradient(-45,0,45,0);l.addColorStop(0,arcs[j][0]);l.addColorStop(.5,white);l.addColorStop(1,arcs[j][1])
   circle(0,33,r,'#303f78',11,3.93,5.495)
   circle(0,33,r,l,7.2+2*Math.cos(f*tau),3.93,5.495)
   let h=3.93+1.565*f
   star(Math.cos(h)*r,33+Math.sin(h)*r,7*Math.sin(Math.PI*f),white)
  }
  circle(0,29,8+1.6*b,'#ffe5fe');circle(0,29,4,'#ff85dd');star(32,20,4+3*v,'#ffbdec')
 }else if(i===4){
  for(let j=0;j<3;j++){let ang=u*(j===1?-1:1)+j*2.1,r=17+14*j
   circle(0,-4,r,blue,6,ang,ang+5);circle(r*Math.cos(ang),-4+r*Math.sin(ang),5,white)}
  path('M0 16 L15 47 L-15 47Z','#a4f7ff');circle(0,-4,6,white)
 }else if(i===5){
  g.rotate(-.7+.24*b)
  for(let k of [-1,1]){g.save();g.translate(21*k+k*3*a,0);g.beginPath();g.roundRect(-26,-17,52,34,17);g.strokeStyle=k===1?grad('#e8ffa0','#a7ff9f','#37d8a2'):grad('#baffff','#54ffe4','#00ceb6');g.lineWidth=10;g.stroke();g.restore()}
  star(0,-29,5+5*v,white);star(0,29,10-5*v,white)
 }else if(i===6){
  g.translate(-4,0);g.scale(1+.035*b,1+.035*b)
  path('M-41 -15 H-27 L-6 -34 Q2 -40 2 -31 L2 31 Q2 40 -6 34 L-27 15 H-41 Q-47 15 -47 8 V-8 Q-47 -15 -41 -15Z',grad('#fff','#c8eaff','#799dff','#ac65ff'))
  for(let j=0;j<3;j++)circle(-2,0,18+14*j+3*Math.sin(u-j*1.6),['#66fbff','#989cff','#ef87ff'][j],7,-.77,.77)
 }else if(i===7){
  g.rotate(u/8)
  for(let j=0;j<8;j++){g.rotate(tau/8);line(0,-36,0,-47-4*Math.sin(u+j*Math.PI/2),'#ffb723',7.5)}
  circle(0,0,25+1.4*b,grad('#fffad3','#fff17b','#ffa11b','#fa621c'));circle(0,0,18,'#fffaaa',3,3.62,5)
 }else if(i===8){
  g.rotate(.32*b)
  path('M-17 -13 L-37 -47 L37 -47 L17 -13Z',grad('#75eafd','#fbfdca','#fff'));path('M-26 -12 H26 L22 0 L14 9 V43 Q14 50 7 50 H-7 Q-14 50 -14 43 V9 L-22 0Z',grad('#e3ffff','#42fff2','#6c88ff','#9c67ff'))
  line(-16,-5,16,-5,white,4);circle(0,21,7,'#314576');circle(0,21,4,white)
  star(-26,-32,5+4*v,'#fff');star(18,-22,5+4*(1-v),'#fff')
 }
 g.restore()
}
module.exports={art,names}
if(require.main===module){
 let folder=process.argv[2]||'.';fs.mkdirSync(folder,{recursive:true})
 for(let i=0;i<9;i++){
  const c=createCanvas(120,120),g=c.getContext('2d'),seq=[]
  for(let n=0;n<40;n++){g.clearRect(0,0,120,120);art(g,i,n/40);seq.push(Buffer.from(c.data()))}
  cp.execFileSync('ffmpeg',['-loglevel','error','-y','-f','rawvideo','-pix_fmt','rgba','-s','120x120','-r','20','-i','pipe:0','-filter_complex','split[s0][s1];[s0]palettegen=reserve_transparent=1[p];[s1][p]paletteuse=dither=bayer:bayer_scale=4:alpha_threshold=100','-loop','0',folder+'/'+names[i]+'.gif'],{input:Buffer.concat(seq)})
 }
}
