const {createCanvas, loadImage,GlobalFonts}=require('@napi-rs/canvas');
const fs=require('node:fs'),{spawn}=require('node:child_process');
const {once}=require('node:events');
const {Path2D}=require('@napi-rs/canvas');
const c=createCanvas(860,1864);
let ctx=c.getContext('2d',{alpha:false});
const curves=fs.readFileSync(process.argv[2],"utf8").trim().split("\n").map(v=>v.split(" ").map(Number));
const clamp=x=>Math.max(0,Math.min(1,x)), mix=(x,y,k)=>x+(y-x)*k;
const step=(x,a,d)=>{let t=clamp((x-a)/d);return t*t*t*(10+t*(-15+t*6))};
const rgb=(a,b=a,t=0)=>'rgb('+a.map((x,i)=>Math.round(mix(x,b[i],t))).join(',')+')';
function box(x,y,w,h,r,ink){
 ctx.beginPath();ctx.roundRect(x,y,w,h,r);
 if(ink){ctx.fillStyle=ink;ctx.fill()}
}
function disc(x,y,r,ink) {ctx.fillStyle=ink;ctx.beginPath();ctx.arc(x,y,r,0,2*Math.PI);ctx.fill()}
function label(s,x,y,size,weight,col,align='left',max=900,ls=-.4){
 ctx.save();ctx.font=weight+' '+size+'px Inter, Arial, sans-serif';ctx.textAlign=align;ctx.textBaseline='middle';
 ctx.letterSpacing=ls+'px';ctx.fillStyle=col;ctx.fillText(s,x,y,max);ctx.restore()
}
function alpha(a,fn){if(a<=.001)return;ctx.save();ctx.globalAlpha*=clamp(a);fn();ctx.restore()}
function gradient(x,y,w,h,from,to){
 let g=ctx.createLinearGradient(x,y,x+w,y+h);g.addColorStop(0,from);g.addColorStop(1,to);return g
}
function glow(x,y,r,cl,a){
 const g=ctx.createRadialGradient(x,y,0,x,y,r);g.addColorStop(0,cl);g.addColorStop(1,cl+'00');
 alpha(a,()=>{ctx.fillStyle=g;ctx.fillRect(0,0,944,2046)})
}
const schema = JSON.parse(fs.readFileSync(require('node:path').join(__dirname,'../Prefs/Resources/Settings.json'),'utf8'));
const W=430,H=932,blue='#0a84ff',ink='#f7f7fa',secondary='#99999f',panel='#1c1c1e',pi=Math.PI;
function text(s,x,y,size=16,col=ink,weight=400,align='left',max=425){label(s,x,y,size,weight,col,align,max,-size*.019)}
function line(list,color,w=1){
 ctx.lineWidth=w;ctx.strokeStyle=color;ctx.lineJoin='round';ctx.lineCap='round';ctx.beginPath();
 list.forEach(([x,y],i)=>i?ctx.lineTo(x,y):ctx.moveTo(x,y));ctx.stroke();
}
function clip(x,y,w,h,r,fn){ctx.save();box(x,y,w,h,r);ctx.clip();fn();ctx.restore()}
function move(x,y,fn,s=1){ctx.save();ctx.translate(x,y);ctx.scale(s,s);fn();ctx.restore()}
function fade(x,y,r,from,to){let g=ctx.createRadialGradient(x,y,0,x,y,r);g.addColorStop(0,from);g.addColorStop(1,to);disc(x,y,r,g)}
function multi(x,y,x2,y2,stops){const g=ctx.createLinearGradient(x,y,x2,y2);stops.forEach((v,i)=>g.addColorStop(i/(stops.length-1),v));return g}
function rand(i){let n=Math.sin(i*317.84+13.7)*43758.5453;return n-Math.floor(n)}
const palettes=[
 ['#030922','#132a62','#096795','#59e3e2','#f4bffe','#102448','#090e2a','#050917'],
 ['#221a5b','#883980','#ef5f85','#ff9763','#ffe3ac','#813d63','#381f46','#1d102e'],
 ['#130929','#412476','#913bac','#ec80ec','#ebb5f3','#582c77','#2f1b56','#120f32'],
 ['#081e43','#004070','#05a4ac','#8feaca','#fff9c8','#146884','#0a3959','#0b182d'],
 ['#16213b','#24577f','#bc606a','#fb653e','#ffca69','#732b36','#321825','#110f1b'],
 ['#210d34','#452674','#946dc9','#ffabb4','#fff1cc','#5c385e','#291d4f','#10182e'],
 ['#040d21','#0d2538','#06495a','#76dbbc','#f5fcae','#235667','#152932','#02101d'],
 ['#23071b','#641036','#e3473d','#ffa431','#ffeb9f','#633141','#250f27','#0c080f']
];
// All scenery is drawn here. The four types of motion are sky curtains,
// moving light on the lake, drifting stars and orbital dust.
function scene(id,t,w=430,h=932){
 const p=palettes[id%8],mode=id%4,sky=h*.67,night=id===0||id===6;
 const time=t*.75+id*3.23;
 const sunX=w*(mode===0?.51:mode===1?.32:mode===2?.67:.55)+Math.sin(time*.38)*w*.04;
 const sunY=h*(mode===1?.46:mode===2?.478:.118)+h*.012*Math.sin(time*.65);
 box(0,0,w,sky+1,0,multi(0,0,0,sky,p.slice(0,5)));
 if (night) {
   ctx.save();ctx.globalCompositeOperation='screen';
   for(let i=0;i<2;i++){
     let rgb=i?'108,69,252':'17,231,188';
     const x0=i?w*.94:w*.15;
     fade(x0,sky*.49,w*.85,'rgba('+rgb+',.42)','rgba('+rgb+',0)');
     for(let j=0;j<170;j++){
       let u=j/169,x=u*w,phase=2*pi*u*.93;
       let y=sky*(.53+.24*i+.17*Math.cos(phase+time*.52)+.08*Math.sin(phase*1.9-.7*time+i*.9));
       let d=sky*(.17+rand(j*.8+66)*.15+.15*Math.cos(phase*1.8+time));
       let a=.22+.1*Math.sin(phase*1.9+time*.32)+.09*rand(j);
       let g=ctx.createLinearGradient(x,y-d,x,y+24);
       g.addColorStop(0,'rgba('+rgb+',0)');g.addColorStop(.78,'rgba('+rgb+','+a+')');
       g.addColorStop(.93,'rgba('+rgb+','+a*.7+')');g.addColorStop(1,'rgba('+rgb+',0)');
       ctx.fillStyle=g;ctx.beginPath();ctx.moveTo(x,y+24);ctx.lineTo(x+w/163,y+24);ctx.lineTo(x+w/163+18,y-d);ctx.lineTo(x+18,y-d);ctx.fill();
     }
   }ctx.restore();
 }
 for(let i=0;i<245;i++) {
   let x=(rand(i+92)*w+time*(.5+rand(i)*.9))%w,y=rand(i*2.3+50)*sky*.86;
   const a=(.47+.38*Math.cos(time*1.7+i*4.36))*(1-y/(sky*1.1));
   let r=.28+Math.pow(rand(i*.63),6)*1.36;
   disc(x,y,r,'rgba(247,252,255,'+a+')');
   if (i%29===0) {line([[x,y-3],[x,y+3]],'rgba(251,253,255,'+a*.8+')',.7);line([[x-2,y],[x+2,y]],'rgba(251,253,255,'+a*.7+')',.7);}
 }
 if(mode===2){
   let r=w*.256;
   fade(sunX,sunY,r*1.65,'#f795ffb5','#ca56ff00');
   function ring(half){ctx.save();ctx.translate(sunX,sunY);ctx.rotate(-.35+.1*Math.sin(time*.5));
     for(let k=0;k<23;k++){ctx.beginPath();ctx.ellipse(0,0,r*(1.22+k*.025),r*(.23+k*.006),0,half?0:pi,half?pi:2*pi);ctx.lineWidth=rand(k)*2;ctx.strokeStyle='rgba(255,220,240,'+(.12+rand(k+41)*.53)+')';ctx.stroke()}ctx.restore()}
   ring(false);
   let g=ctx.createRadialGradient(sunX-.5*r,sunY-.64*r,0,sunX,sunY,r);
   ['#ffe1bb','#fa8ae7','#a162d0','#3d2068','#2b194c'].forEach((col,i)=>g.addColorStop(i/4,col));disc(sunX,sunY,r,g);
   ring(true);
 }else{
  let R=w*(mode===1?.153:.053);
  fade(sunX,sunY,R*4,p[4]+'a8',p[4]+'00');
  disc(sunX,sunY,R,multi(0,sunY-R,0,sunY+R,['#ffffff','#fff7e7',p[4]]));
  if(night) {
    for(let i=0;i<30;i++){let a=rand(57+i)*2*pi,r=rand(11+i)*R*.83;disc(sunX+Math.cos(a)*r,sunY+Math.sin(a)*r,rand(i)*R*.13,'#839cd621')}
    const phase=(time*103)%950;
    line([[phase-280,h*.13+phase*.31],[phase-145,h*.13+(phase-135)*.31]],'#edfaff99',1.2);
  }
 }
 for(let j=0;j<9;j++){
   let y=sky*(.61+.36*rand(j+id*12)),x=(rand(j+60)*w*1.8+time*(5+rand(j+4)*8))%(w*1.9)-.48*w;
   ctx.save();ctx.translate(x,y);ctx.scale(1,.05+rand(j+2)*.087);
   fade(0,0,w*.44,'#fff6da36','#ffffff00');ctx.restore();
 }
 const ridge=(x,i)=>sky*(.719+.058*i+.16*Math.sin(2.2*x/w+.28)+.059*Math.sin(11*x/w+1.7*i)+.036*Math.cos(28*x/w+i*.9)+.017*Math.sin(.36*x)+.007*Math.cos(1.1*x+i));
 for(let i=0;i<4;i++) {
    ctx.beginPath();ctx.moveTo(0,sky);
    for(let x=0;x<=w;x+=1.8)ctx.lineTo(x,ridge(x,i)+rand(x+i)*3);
    ctx.lineTo(w,sky);ctx.closePath();
    ctx.fillStyle=multi(0,sky*.63,0,sky,[p[5+i%3],i<2?p[5]+'a9':p[i===2?6:7]]);
    alpha(.56+i*.14,()=>ctx.fill());
 }
 box(0,sky,w,h-sky,0,multi(0,sky,0,h,[p[3],p[5],p[6],p[7]]));
 for(let i=0;i<570;i++){
    let d=rand(i*3.2),y=sky+(h-sky)*d,extent=(.2+rand(i*4.67)*.8)*(2+d*11);
    let x=(rand(i+960)*w+Math.sin(time*.7+i+.6*d)*5+w)%w;
    let bright=Math.abs(x-sunX)<(10+rand(i*.42)*36)*(1.+d*d*2.3);
    let a=(.1+.32*rand(i+86))*(.67+.33*Math.sin(time*2.7+i));
    line([[x-extent,y],[x+extent,y]],bright?'rgba(255,242,214,'+a*1.73+')':'rgba(210,244,255,'+a*.39+')',.4+d*1.2);
 }
 for(let i=0;i<2;i++){
   ctx.save();if(i){ctx.translate(w,0);ctx.scale(-1,1)}
   let edge=w*(.32+.17*i);
   ctx.fillStyle=p[7];ctx.beginPath();ctx.moveTo(0,h);ctx.lineTo(0,h*(.756-.052*i));ctx.lineTo(edge,h*.934);ctx.lineTo(w*.93,h);ctx.fill();
   for(let j=0;j<36;j++){
      let x=edge*rand(j+71*i),y=h*(.77-.052*i+(.17+.052*i)*x/edge),size=(.048+rand(90+j)*.12)*(1-x/edge*.73)*h;
      ctx.beginPath();ctx.moveTo(x,y-size);
      for(let s of [1,-1])for(let m=0;m<10;m++){let k=s===1?m:9-m;ctx.lineTo(x+s*(k+1)*size*.013,y-size*(.86-.092*k));ctx.lineTo(x+s*(k+1)*size*.005,y-size*(.88-.092*k));}
      ctx.closePath();ctx.fill();
   }ctx.restore();
 }
 for(let i=0;i<26;i++){
    let x=rand(i+.1)*w+Math.sin(i+time)*12,y=h*(.71+rand(i+93)*.315)-time*(i%5+1)*2;
    fade(x,y,1+rand(15+i)*4,'#ffebaff0','#ffca5300');
 }
}
const thumbs={};
function artwork(id,x,y,w,h,t=null){
  const draw=()=>{let k=Math.max(w/W,h/H);ctx.translate(x+(w-W*k)*.5,y+(h-H*k)*.5);ctx.scale(k,k);
   if(t===null) {
    if(!thumbs[id]){
       let original=ctx;const a=createCanvas(W,H);ctx=a.getContext('2d');scene(id,0);ctx=original;thumbs[id]=a;
    }
    ctx.drawImage(thumbs[id],0,0,W,H);
   }else scene(id,t);
  };clip(x,y,w,h,0,draw);
}
const ease=(t,a,d)=>step(t,a,d);
function touch(t,start,x,y){
 let active=step(t,start-.15,.14)*(1-step(t,start+.03,.34));
 alpha(active,()=>{
   let r=14+step(t,start,.36)*13;
   disc(x,y,r,'#e3edff49');
   ctx.beginPath();ctx.arc(x,y,r,0,pi*2);ctx.strokeStyle='#ffffffd9';ctx.lineWidth=1.5;ctx.stroke()
 });
}
function status(t){
 text('9:41',66,30,17,ink,600,'center');
 let recording=false;
 box(151,11,128,36,21,'#000');
 if(recording) {disc(168,29,7,'#ff3b30');disc(168,29,5,'#000');disc(168,29,3.5,'#ff3b30')}
 text('MÔ PHỎNG',recording?224:215,29,12,'#d7d7df',500,'center');
 for(let i=0;i<4;i++) box(320+i*5,36-5-3*i,3.4,5+3*i,1,'white');
 text('5G',354,30,13,'white',600,'center');
 box(371,23,29,14,4,'#fefefe');box(401,27,2,6,1,'#b9b9bc');
 text('82',385,30.5,11,'#040409',700,'center');
}
function nav(title,right=null,back='Quay lại',all=false){
 box(0,0,W,102,0,'#030304');
 line([[21,71],[12,80],[21,89]],blue,3);
 if(back) text(back,29,81,16,blue,400,'left',70);
 if(title) text(title,215,81,16.8,'white',600,'center',all?274:225);
 else ctx.drawImage(DATA.icons.star,199,65,32,32);
 if(right)text(right,415,81,16.5,blue,400,'right',52);
 box(0,101.5,W,.5,0,'#252526');
}
function caret(x,y){line([[x-3.5,y-5],[x+1.5,y],[x-3.5,y+5]],'#66666c',2.5)}
function sw(x,y,v) {
 box(x,y-15.5,51,31,15.5,rgb([57,57,61],[48,209,88],v));
 disc(x+15.5+20*v,y+.5,14,'#12122118');disc(x+15.5+20*v,y,13.7,'#ffffff');
}
function glass(x,y,w,h,r=21,fill='#101122b8'){
 box(x,y,w,h,r,fill);
 box(x+.6,y+.6,w-1.2,h-1.2,r-.5);
 ctx.lineWidth=.8;ctx.strokeStyle=gradient(x,y,0,h,'#ffffff26','#ffffff09');ctx.stroke();
}
function tri(x,y,size,color,dir=1) {
 ctx.fillStyle=color;ctx.beginPath();ctx.moveTo(x-size*.4*dir,y-size*.52);ctx.lineTo(x+size*.5*dir,y);ctx.lineTo(x-size*.4*dir,y+size*.52);ctx.closePath();ctx.fill();
}
function path(d,col,w=2,f=null){
 const g=new Path2D(d);ctx.lineJoin='round';ctx.lineCap='round';
 if(f){ctx.fillStyle=f;ctx.fill(g)}
 if(w){ctx.lineWidth=w;ctx.strokeStyle=col;ctx.stroke(g)}
}
function ring(x,y,r,col,l=2){ctx.beginPath();ctx.arc(x,y,r,0,pi*2);ctx.lineWidth=l;ctx.strokeStyle=col;ctx.stroke()}
function icon(id,x,y,col='#fff',s=1,alt=false) {
 move(x,y,()=>{
 const d=(a,w=2.55,f=null)=>path(a,col,w,f);
 switch(id){
 case 'wifi':
 d('M-15 -6 Q0 -18 15 -6 M-10 0 Q0 -8 10 0 M-5 6 Q0 2 5 6',3.5);disc(0,11,2,col);break;
 case 'plane':d('M-16 -2 L-5 -2 L-11 -14 L-7 -14 L4 -2 L13 -2 Q19 0 13 2 L4 2 L-7 14 L-11 14 L-5 2 L-16 2 L-19 7 L-20 7 L-19 0 L-20 -7 L-19 -7 Z',1,col);break;
 case 'bt':d('M-9 -8 L8 8 L0 15 L0 -15 L8 -8 L-9 8');break;
 case 'mobile':d('M-11 -11 Q-21 0 -11 11 M-7 -7 Q-13 0 -7 7 M7 -7 Q13 0 7 7 M11 -11 Q21 0 11 11 M0 0 V14');disc(0,0,3.6,col);break;
 case 'lock':d('M-13 8 A15 15 0 1 1 -4 14 M-7 -5 V-13 H-14 M-5 -1 V-3 A5 5 0 0 1 5 -3 V0',2.4);box(-7,-1,14,11,2,col);break;
 case 'moon':d('M6 -15 A16 16 0 1 0 15 6 Q-6 11 6 -15',1,col);break;
 case 'battery':d('M-16 -8 H12 Q15 -8 15 -5 V5 Q15 8 12 8 H-16 Z M18 -2 V2',2);box(-13,-5,16,10,2,col);break;
 case 'sun':disc(0,0,8,col);for(let i=0;i<8;i++){ctx.rotate(pi/4);d('M0 -12 V-16',2.5)}break;
 case 'sound':d('M-16 -5 H-10 L-2 -12 V12 L-10 5 H-16 Z',2,col);d('M4 -6 Q10 0 4 6 M9 -10 Q19 0 9 10');break;
 case 'cam':d('M-14 -10 H-8 L-5 -14 H5 L8 -10 H14 Q18 -10 18 -6 V9 Q18 13 14 13 H-14 Q-18 13 -18 9 V-6 Q-18 -10 -14 -10 Z');ring(0,1,7,col,2.7);disc(12,-5,1.65,col);break;
 case 'alarm':ring(0,2,13,col,2.5);d('M0 -6 V2 L6 5 M-13 -8 L-9 -13 M13 -8 L9 -13 M-9 12 L-12 15 M9 12 L12 15');break;
 case 'calc':d('M-9 -16 H9 Q13 -16 13 -12 V12 Q13 16 9 16 H-9 Q-13 16 -13 12 V-12 Q-13 -16 -9 -16 Z');box(-9,-12,18,6,1.5,col);for(let i=0;i<9;i++)disc(-7+(i%3)*7,-1+6*Math.floor(i/3),1.85,col);break;
 case 'qr':for(let [a,b] of [[-14,-14],[3,-14],[-14,3]]) {box(a,b,11,11,2);ctx.lineWidth=2.5;ctx.strokeStyle=col;ctx.stroke();disc(a+5.5,b+5.5,1.8,col)}d('M3 3 H7 V10 H3 V14 M13 3 V6 M13 11 V14 H10');break;
 case 'music':d('M-7 9 V-10 L10 -14 V6 M-7 -6 L10 -10',3);disc(-11,10,5,col);disc(6,7,5,col);break;
 case 'shazam':d('M-8 2 L-3 -3 Q2 -8 6 -4 Q10 0 6 4 L0 10 Q-6 16 -12 10 Q-17 5 -13 -1 M8 -2 L3 3 Q-2 8 -6 4 Q-10 0 -6 -4 L0 -10 Q6 -16 12 -10 Q17 -5 13 1',3.1);break;
 case 'gear':ring(0,0,12,col,3);ring(0,0,6,col,2.1);for(let i=0;i<12;i++){ctx.rotate(pi/6);d('M0 -13 V-16',3.5)}break;
 case 'phone':d('M-16 -11 Q-15 -15 -10 -15 L-6 -6 L-10 -3 Q-7 5 3 10 L7 6 L15 10 Q15 16 9 16 Q-10 12 -16 -11',1.5,col);break;
 case 'sms':disc(0,-1,15,col);d('M-8 7 L-12 15 L0 10',1,col);break;
 case 'compass':ring(0,0,16,col,1.5);for(let i=0;i<24;i++){ctx.rotate(pi/12);d('M0 -12 V-14',.95)}d('M-3 -3 L12 -12 L3 3 Z',0,'#ff4755');d('M-3 -3 L-12 12 L3 3 Z',0,'white');break;
 case 'note':for(let i=0;i<3;i++) d('M-12 '+(i*7-2)+'h24',1.4);break;
 case 'flower':for(let i=0;i<8;i++){ctx.rotate(pi/4);box(-3.8,-18,7.6,16,4,['#ff9747','#ffd733','#9dc940','#24cbb9','#4da4fe','#936aef','#fe437f','#ff6151'][i]+'da')}break;
 case 'calendar':text('THỨ NĂM',0,-10,7,'#f04245',600,'center');text('17',0,4,22,'#141522',400,'center');break;
 }
 },s)
}
const app=['calendar','flower','cam','gear','alarm','note','calc','music','phone','compass','sms','music'];
const appNames=['Lịch','Ảnh','Camera','Cài đặt','Đồng hồ','Ghi chú','Máy tính','Nhạc'];
function appIcon(i,x,y){
 const col=['#fff','#fff','#b7bec9','#929cac','#15141b','#fff','#34343a','#ff325b','#1bc356','#fff','#19c666','#ff375c'][i];
 box(x-31,y-31,62,62,14,multi(0,y-31,0,y+31,[i===7||i===11?'#ff7992':i===8||i===10?'#69f677':i===6?'#54545c':i===4?'#252433':'white',col]));
 if(i==5)clip(x-31,y-31,62,62,14,()=>box(x-31,y-31,62,17,0,'#ffcb36'));
 if(i==9)disc(x,y,26,'#14a1fa');
 icon(app[i],x,y,i==2||i===3?'#2f3240':i==5?'#999':i==6?'#ffc336':'#fff',1.4);
 if(i<8){ctx.save();ctx.shadowColor='#001133ab';ctx.shadowBlur=5;text(appNames[i],x,y+46,12.3,'#fff',500,'center');ctx.restore()}
}
function home(){
 scene(1,0);box(0,0,W,H,0,'#140c2023');
 glass(26,87,378,162,25,multi(26,87,385,246,['#633e70d4','#38244ace']));
 text('Hồ Chí Minh',47,119,18,ink,600);text('28°',46,163,47,ink,400);
 text('Trời quang',47,219,14,ink,500);text('Cao 32°   Thấp 25°',374,219,14,ink,500,'right');
 fade(335,150,73,'#ffdf7ab0','#ffa77200');icon('sun',335,150,'#ffe479',1.96);
 text('Thời tiết',215,265,12,'white',500,'center');
 for(let i=0;i<8;i++) appIcon(i,64+100.5*(i%4),330+100*(i>>2));
 glass(16,815,398,96,34,'#ffffff30');
 for(let i=0;i<4;i++)appIcon(8+i,65+100*i,862);
 glass(169,751,92,30,15,'#00000040');ring(187,765,4,'white',1.3);line([[190,768],[193,771]],'white',1.3);text('Tìm kiếm',199,766,12,ink,500);
}
const base=createCanvas(860,1864);let save=ctx;ctx=base.getContext('2d');ctx.scale(2,2);home();ctx=save;
function settings(t){
 box(0,0,W,H,0,'#000');nav('Không Cần Mount',null,'');
 text('Tài nguyên',34,146,14,secondary);
 glass(16,166,398,139,14,'#1c1c1e');box(33,234,381,.5,0,'#505057');
 for(let i=0;i<2;i++){
 let r=schema.Theme[0].rows[i],y=190+i*69;text(r.title,32,y,16.5,ink,500);text(r.note,32,y+22,12,secondary,400,'left',299);sw(347,y+11,1)}
 text('Thư viện',34,351,14,secondary);
 box(16,370,398,174,14,'#1c1c1e');
 let now=t<9.9?1:2;
 for(let [i,name] of ['Hệ thống','Băng lam','Hổ phách'].entries()){
 let y=399+i*58;
 if(i==2)alpha((1-step(t,9.9,.38))*step(t,9.75,.15),()=>box(16,y-29,398,57,10,'#3d3d43'));
 if(i)box(33,y-29,381,.5,0,'#48484b');text(name,33,y,17);
 if(i===now)line([[375,y],[380,y+5],[391,y-7]],blue,2.5)
 }
 text('Chọn chủ đề rồi bật hiệu ứng hoặc biểu tượng. Khi thay',34,565,12.8,secondary);
 text('tệp trong cùng thư mục, mở lại Trung tâm điều khiển để',34,583,12.8,secondary);
 text('xem thay đổi.',34,601,12.8,secondary);
 box(16,642,398,68,14,'#1c1c1e');text('Mở thư mục chủ đề',33,665,16.5);text('ControllCenter Plus · Mở bằng Filza',33,688,13,secondary);caret(390,676);
 touch(t,9.9,170,515);
}
function drawPanel(t,p,amber){
 let accent=amber?'#ffcd81':'#77ebff',deep=amber?'#c16e34':'#1372cb';
 let metal=amber?['#fff0bd','#ffbd65','#f3865c']:['#dfffff','#8decff','#50aafc'];
 let shade=amber?'#281420ce':'#071632c9';
 function themed(id,x,y,r=25,on=false){
 let stroke=multi(x-r,y-r,x+r,y+r,metal);
 ctx.save();
 if(!on){fade(x,y,r*1.45,deep+'6c',deep+'00');ctx.shadowColor=deep;ctx.shadowBlur=10}
 if(amber){
    move(x,y,()=>{ctx.rotate(pi/4);box(-r*.83,-r*.83,r*1.66,r*1.66,r*.35);ctx.lineWidth=1;ctx.strokeStyle=on?deep+'82':'#ffd08999';ctx.stroke()})
 }else ring(x,y,r,on?'#4487bd66':'#96eeff66',1);
 icon(id,x,y,on?deep:stroke,r/24);ctx.restore()
 }
 let sheet=step(t,15.05,.36)*(1-step(t,17.76,.34));
 alpha(Math.min(1,p*1.2),()=>move(215,461-96*(1-p),()=>move(-215,-461,()=>{
 text('Viettel',30,93,15,'#fff',600);
 text('82%',395,93,15,'#fff',600,'right');
 let left=24,right=222,w=184,h=80;
 const tiles=[['plane','Máy bay','Tắt'],['mobile','Di động','Bật'],['bt','Bluetooth','Bật'],['wifi','Wi-Fi','Đã kết nối']];
 for(let i=0;i<4;i++){
   let x=i%2?right:left,y=154+94*(i>>1),cy=y+40;
   glass(x,y,w,h,23,shade);
   let [id,title,detail]=tiles[i],c=i===1?'#28c769':i===0?'#ffffff28':'#107cff';
   disc(x+41,cy,26,c);icon(id,x+41,cy,'#fff',.92);
   text(title,x+79,cy-10,15,ink,600);text(detail,x+79,cy+11,12.2,'#d8e1f0');
 }
 glass(left,342,w,268,23,shade);
 let locked=1-step(t,2.62,.18);
 for(let i=0;i<3;i++){
   let cy=342+268*(i+.5)/3;
   if(i) box(left+16,cy-45,w-32,.5,0,'#e5f4ff30');
   if(i===0)alpha(locked,()=>box(left+6,cy-37,w-12,74,27,'#f2f7ff'));
   let on=i===0&&locked>.5;
   themed(['lock','battery','shazam'][i],left+41,cy,24,on);
   text(['Khóa xoay','Nguồn điện','Nhận dạng'][i],left+77,cy-10,14.8,on?'#152e50':ink,600);
   text([on?'Bật':'Tắt','Tiêu thụ thấp','Âm nhạc'][i],left+77,cy+11,12.4,on?'#375780':'#bac9dc');
 }
 for(let i=0;i<2;i++) {
  let y=342+94*i,f=i?.34+.34*step(t,3.35,.8):.48;
  glass(right,y,w,h,23,shade);
  clip(right,y,w,h,23,()=>{
    box(right,y,w*f,h,0,multi(right,y,right+w*f,y+h,metal));
    let drawText=(fg)=>{text(Math.round(f*100)+'%',right+124,y+30,18,fg,600,'center');text('saoqiang',right+124,y+51,12.2,fg,500,'center')};
    drawText(ink);clip(right,y,w*f,h,0,()=>drawText('#0a1932'));
    icon(i?'sound':'sun',right+41,y+40,'#14264a',1.04);
  });
 }
 glass(right,530,w,h,23,shade);themed('moon',right+41,570,24);text('Tập trung',right+78,570,15.4,ink,500);
 for(let [i,id] of ['alarm','qr','calc','cam'].entries()){
   let x=left+99*i,y=624;
   glass(x,y,85,83,23,shade);themed(id,x+42.5,y+41.5,28)
 }
 touch(t,2.62,131,385);touch(t,15.04,124,565);
 alpha(step(t,3.19,.16)*(1-step(t,4.15,.28)),()=>{let x=289+63*step(t,3.35,.8);disc(x,501,16,'#ffffff52');ring(x,501,16,'white',1.1)});
 }),(.85+.15*p)*(1-.04*sheet)));
 if(sheet>0)alpha(sheet,()=>{
   box(0,0,W,H,0,'#020418aa');
   move(215,460,()=>{
     glass(-186,-225,372,450,33,'#111522fc');
     themed('shazam',-52,-179,23);text('Nhận dạng',-18,-187,16,accent,600);text('Âm nhạc',-18,-167,13,'#dcddee',500);
     text('Nhận dạng nhạc',0,-126,21,ink,600,'center');
     text('Lịch sử',-161,-63,16,'#ebebf5',600);
     for(let i=0;i<3;i++){
       let y=-9+i*82;clip(-161,y-29,58,58,9,()=>artwork([0,1,2][i],-161,y-29,58,58));text(['Cực quang','Chiều trên hồ','Bầu trời sao'][i],-87,y-9,16,ink,500);text('Nhạc mẫu',-87,y+13,13,secondary);text('•••',140,y,11,'#dfdfec',600,'center');
     }
   },.72+.28*sheet);
 });
 touch(t,17.73,219,762);
}
function gesture(t,start,duration,down){
 let u=step(t,start,duration);
 alpha(step(t,start-.13,.14)*(1-step(t,start+duration,.21)),()=>{
  let x=down?381-29*u:215,y=down?34+231*u:902-225*u;
  disc(x,y,15,'#f6feff45');ring(x,y,15,'#ffffffc3',1.25)
 })
}
const bg=createCanvas(860,1864),bgCtx=bg.getContext('2d');bgCtx.scale(2,2);
function render(t){
 ctx.resetTransform();ctx.scale(2,2);
 let p=step(t,.98,.62)-.62*step(t,4.82,.54)+.62*step(t,5.36,.58)-step(t,6.68,.48)+step(t,11.96,.43)-step(t,18.9,.42)+step(t,20.12,.36)-step(t,21.32,.33);
 p=clamp(p);
 let app=step(t,7.85,.44)*(1-step(t,10.86,.48));
 if(app<1)ctx.drawImage(base,0,0,W,H);
 if(app>0)move(365-150*app,330+136*app,()=>clip(-215,-466,W,H,28*(1-app),()=>move(-215,-466,()=>settings(t))),.12+.88*app);
 touch(t,7.8,364,330);gesture(t,10.83,.34,false);
 if(p>0){
  const enter=t<4.8||(t>=11.96&&t<18.9)||(t>=20.12&&t<21.32);
  const val=curves[Math.round(p*1000)][enter?0:1];
  if(val>0){
   const main=ctx;ctx=bgCtx;scene(0,t*1.47);box(0,0,W,H,0,'#05091e38');ctx=main;
   alpha(val,()=>ctx.drawImage(bg,0,0,W,H));
  }
  drawPanel(t,p,t>10.5)
 }
 for(const [a,b,dir] of [[.98,.62,1],[6.68,.48,0],[11.96,.43,1],[18.9,.42,0],[20.12,.36,1],[21.32,.33,0]])gesture(t,a,b,dir);
 alpha(step(t,4.74,.1)*(1-step(t,5.94,.16)),()=>{let y=902-139*(step(t,4.82,.54)-step(t,5.36,.58));disc(215,y,15,'#ffffff50');ring(215,y,15,'white',1.35)});
 status(t);box(144,H-14,142,5,3,'#f8f8fc');
}
async function run(){
 if(process.argv[3]==='frames'){
  for(let frame of process.argv.slice(4)){render(+frame);fs.writeFileSync('../screen/'+frame+'.png',c.toBuffer('image/png'))}return;
 }
 const ff=spawn('ffmpeg',['-hide_banner','-loglevel','error','-y','-f','rawvideo','-pix_fmt','rgba','-s:v','860x1864','-framerate','60','-i','pipe:0','-an','-vf','scale=out_color_matrix=bt709:in_range=full:out_range=tv,format=yuv420p','-c:v','libx264','-profile:v','high','-level','4.2','-threads','5','-preset','veryfast','-crf','16','-colorspace','bt709','-color_primaries','bt709','-color_trc','bt709','-movflags','+faststart',process.argv[3]],{stdio:['pipe','inherit','inherit']});
 for(let i=0;i<1368;i++){render(i/60);if(!ff.stdin.write(c.data()))await once(ff.stdin,'drain');if(i%240===0)console.log(i)}
 ff.stdin.end();const [code]=await once(ff,'exit');if(code)throw Error(code)
}
run().catch(e=>{console.error(e);process.exit(1)});
