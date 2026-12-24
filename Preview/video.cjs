const {createCanvas, loadImage,GlobalFonts}=require('@napi-rs/canvas');
const fs=require('node:fs'),{spawn}=require('node:child_process');
const {once}=require('node:events');
const DATA=JSON.parse(fs.readFileSync(process.argv[2],'utf8'));
const c=createCanvas(860,1864);
let ctx=c.getContext('2d',{alpha:false,willReadFrequently:true});
const ready=(async()=>{
 let pics=[];
 function load(o,k){pics.push(loadImage(o[k]).then(a=>o[k]=a))}
 for(let k in DATA.icons) load(DATA.icons,k);
 for(let item of Object.values(DATA.packs))for(let l of Object.values(item.layers))if(l.img) load(l,'img');
 await Promise.all(pics);
})();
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
const theme=DATA.packs;
const states={2:['light','dark'],0:['disabled','enabled'],6:['ringer','silent'],9:['disabled','recording'],1:['locked'],bt:['poweron'],wifi:['associated'],brightness:['mid'],volume:['min'],focus:['OFF']};
const actions={9:[41.4]};
function track(a,t){
 const k=a.repeat?Math.max(t,0)%a.length/a.length:clamp(t/a.length);
 const i=a.times.findIndex((x,i)=>i&&x>=k);
 return i<1?a.values.at(-1):mix(a.values[i-1],a.values[i],(k-a.times[i-1])/(a.times[i]-a.times[i-1]))
}
function evaluate(id,t){
 const m=theme[id],events=actions[id]||[],index=events.filter(x=>x<=t).length;
 const at=index?t-events[index-1]:t+20;
 const cur=m.states[states[id][index%states[id].length]],prev=m.states[states[id][Math.max(index-1,0)%states[id].length]];
 let op={},tr={};
 let k=step(at,0,m.duration);
 for(let name in m.layers) op[name]=mix(prev.opacity[name],cur.opacity[name],k);
 for(let a of cur.anim){
    if(a.prop==='opacity') op[a.key]=mix(prev.opacity[a.key],track(a,at),k);
    else {if(!tr[a.key])tr[a.key]={};tr[a.key][a.prop]=track(a,at)}
 }
 return {op,tr,at}
}
function tile(id,x,y,d,t,withText=false,onlyText=false) {
 const m=theme[id],{op,tr,at}=evaluate(id,t);
 for(let [key,l] of Object.entries(m.layers)) {
  alpha(l.text?step(op[key],.38,.24):op[key],()=>{
   if(l.img&&!onlyText){
    ctx.translate(x,y);
    let props=tr[key]||(/^g\d/.test(key)?tr.face:null)||{};
    const scale=props['transform.scale.xy']??1;
    ctx.scale(scale,scale);ctx.rotate(-(props['transform.rotation.z']||0));
    ctx.drawImage(l.img,-d/2,-d/2,d,d);
   }
   if(l.text && withText){
    ctx.shadowColor='rgba(12,15,23,.55)';ctx.shadowBlur=2.7;ctx.shadowOffsetY=1;
    const light=id==='1'||(id==='9' && t>=41.4);
    if(light)ctx.shadowColor='transparent';
    const tone=light?(key==='title'?'#2f3246':id==='9'?'#b91b50':'#0573ae'):rgb(l.color);
    label(l.text,x+81,y+(key==='title'?-18:22),l.size*3.12, key==='title'?600:500,tone,'left',198,-.6)
   }
  });
 }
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
 const sunX=w*(mode===0?.7:mode===1?.32:mode===2?.67:.55)+Math.sin(time*.38)*w*.04;
 const sunY=h*(mode===1?.46:mode===2?.478:.352)+h*.012*Math.sin(time*.65);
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
  let R=w*(mode===1?.153:.073);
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
 text('21:51',66,30,17,ink,600,'center');
 let recording=t>=41.4;
 box(151,11,128,36,21,'#000');
 if(recording) {disc(168,29,7,'#ff3b30');disc(168,29,5,'#000');disc(168,29,3.5,'#ff3b30')}
 text('Mô phỏng',recording?224:215,29,12,'#d7d7df',500,'center');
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
function mainPage(t){
 box(0,0,W,H,0,'#000');nav(null,null,'Cài đặt');
 text('ControllCenter Plus',215,145,32,multi(64,0,370,0,['#e994a3','#ffd1d8','#e994a3']),700,'center',379);
 text('Bật Hoặc Tắt Tinh Chỉnh',34,203,13,secondary);
 box(17,222,396,65,12,panel);text('Trung Tâm Điều Khiển',34,244,16.5);
 text('Bật Để Các Chức Năng Hoạt Động',34,266,12.7,secondary);
 sw(345,254,1);text('Chức Năng',34,326,13,secondary);
 const list=schema.Root[1].rows;
 clip(17,345,396,list.length*64,13,()=>{
  for(let [i,a] of list.entries()) {
    const y=345+i*64;
    box(17,y,396,64,0,i===2&&Math.abs(t-1.46)<.14?'#414143':panel);
    text(a.title,34,y+22,16.4,ink,400,'left',340);text(a.note,34,y+43,13,secondary);
    if(i)box(34,y,379,.5,0,'#434346');caret(393,y+32);
  }
 });
 touch(t,1.46,246,505);
}
const slots=schema.Video,sy=[],sh=[];
let acc=115;
for(let [i,g] of slots.entries()){sy.push(acc);sh.push(g.rows[0].note?120:104);acc+=sh[i]+17+(i===0?49:0)}
const bottom=acc+64-H;
function videoPage(t){
 box(0,0,W,H,0,'#000');
 let dist=bottom*(step(t,3.38,2.34)*.54+step(t,5.86,1.48)*.46-step(t,7.99,1.06));
 clip(0,102,W,H-102,0,()=>{
 move(0,-dist,()=>{
 for(let [i,g] of slots.entries()){
    let y=sy[i],h=sh[i],center=y+(h-51)/2;
    if (y>dist+H || y+h<dist+30)continue;
    box(17,y,396,h,13,panel);
    const changes=[2.73,28.02,31.35],chosen=[t>=14.42&&(t<25.72||t>26.23),t>=29.7,t>=33.05][i];
    text(g.rows[0].title,34,center-(g.rows[0].note?10:0),16.5,ink,400,'left',298);
    if(g.rows[0].note)text(g.rows[0].note,34,center+12,12.7,secondary);
    sw(345,center,i<3?step(t,changes[i],.19):0);
    box(34,y+h-51,379,.5,0,'#434346');
    text(g.rows[1].title,34,y+h-(chosen?33:25),16,ink);
    if(chosen) text('Đã chọn nền',34,y+h-13,12.3,secondary);
    caret(393,y+h-25);
    if(i===0){
      text('Chọn ảnh hoặc video cho từng mục. Video nền phát',34,y+h+17,12.7,secondary);
      text('không tiếng khi mở Trung tâm điều khiển.',34,y+h+34,12.7,secondary)
    }
    if(i===14){
      text('Các mục dùng chung thư viện. Khi có nhiều video, máy',34,y+h+17,12,secondary);
      text('nóng hoặc đang ghi màn hình, một số ô có thể hiện',34,y+h+33,12,secondary);
      text('ảnh tĩnh để giảm tải.',34,y+h+49,12,secondary)
    }
    if(i<3){touch(t,changes[i],373,center);touch(t,[9.37,28.62,32.02][i],185,y+h-24)}
 }
 });
 });
 let indicator=step(t,3.34,.2)*(1-step(t,9.04,.28));
 alpha(indicator,()=>box(425,108+dist/bottom*421,2.5,338,2,'#ffffff8a'));
 nav('Video Trung Tâm Điều Khiển',null,'',true);
}
const names=['Aurora.mp4','Vệt nắng.jpg','Tinh vân.mp4','Đồi thông.mp4'];
function badge(x,y,idx=false){
 disc(x,y,11.7,'white');disc(x,y,10.5,blue);
 if(idx)text('1',x,y,13,ink,600,'center');else line([[x-5,y],[x-1.3,y+4],[x+5.3,y-4.5]],'#fff',2)
}
function movieIcon(x,y){
 box(x,y,23,18,4,'#00000091');box(x+3,y+4.5,12,9,2.5,'#fff');ctx.fillStyle='white';
 ctx.beginPath();ctx.moveTo(x+15.8,y+7);ctx.lineTo(x+20.5,y+4.3);ctx.lineTo(x+20.5,y+13.5);ctx.lineTo(x+15.8,y+11);ctx.fill()
}
function gallery(t,slot){
 box(0,0,W,H,0,'#000');
 nav(['Video Trung Tâm Điều Khiển','Video Connectivity','Video Brightness'][slot],t>=13.68&&t<14.42?'Dừng':'Nhập',slot?'Quay lại':'',slot===0);
 const old=t<14.42;
 const ids=old?[1,2,3]:t<25.72?[0,1,2,3]:[0,1,2];
 const sel=slot===2?(t>=33.05?1:-1):slot===1?(t>=29.7?2:-1):old?-1:t<23.39?0:t<25.72?3:t<26.23?-1:0;
 let progress=step(t,13.6,.22)*(1-step(t,14.29,.15));
 alpha(progress,()=>text('Đang nhập 1/1',W/2,119,13,secondary,500,'center'));
 for(let [i,id] of ids.entries()){
   let x=10+i%3*139.3,y=114+Math.floor(i/3)*166+22*progress,z=131;
   let newPic=!old && id===0;
   alpha(newPic?step(t,14.41,.18):1,()=>{
    clip(x,y,z,z,13,()=>artwork(id,x,y,z,z));
    if(id!==1)movieIcon(x+6,y+z-25);
    if(sel===id)badge(x+z-17,y+17);
    text((id===0&&t>22.53)?'Cực quang.mp4':names[id],x,y+z+15,12,'#ffffff',400,'left',131);
   })
 }
 for(let [i,title] of ['Xem trước','Đổi tên','Xóa'].entries())text(title,71.7+143.33*i,872,15.8,sel<0?'#505057':i===2?'#ff453a':blue,400,'center');
 for (let e of [[10.42,390,81],[15.35,72,872],[19.97,215,872],[23.4,83,338],[24.15,358,872],[26.24,77,172],[27.02,20,80],[29.7,350,175],[30.55,39,80],[33.06,216,175],[33.9,39,80]]) touch(t,...e);
}
function photos(t){
 let fade=step(t,10.49,.42)*(1-step(t,13.31,.36));
 alpha(fade,()=>box(0,0,W,H,0,'#00000088'));
 move(0,(H-57)*(1-fade),()=>{
  clip(0,57,W,H-30,17,()=>{
   box(0,57,W,H,0,'#18181a');box(193,64,44,5,3,'#58585f');
   text('Hủy',17,97,16,blue);text('Thêm',414,97,16,t<12.12?'#737379':blue,600,'right');
   box(140,81,154,32,8,'#353538');box(142,83,74,28,7,'#646466');
   text('Ảnh',179,97,13,ink,600,'center');text('Album',255,97,13,ink,500,'center');
   box(12,130,406,37,10,'#303034');
   ctx.strokeStyle='#a1a1a6';ctx.lineWidth=1.7;ctx.beginPath();ctx.arc(31,147,6,0,pi*2);ctx.stroke();line([[36,152],[41,157]],'#a1a1a6',2);
   text('Tìm kiếm ảnh hoặc video',50,149,15.5,'#a7a7af');
   const photos=[5,0,4,1,3,2,7,6,5,4,1,7,3,2,6,0,5,4];
   for(let [i,id] of photos.entries()){
     let x=i%3*144,y=182+Math.floor(i/3)*144,z=142;
     let a=i===1?step(t,12.12,.17):0;
     if(a)box(x,y,z,z,0,'#000');
     move(x+71,y+71,()=>{
      artwork(id,-71,-71,z,z);
      if(![0,3,5,6,10,11,17].includes(i)){
       box(-71,42,z,29,0,gradient(0,42,0,29,'#00000000','#00000095'));
       text(['0:15','0:08','0:12','0:18'][i%4],64,59,12.5,'#fff',600,'right');
      }
     },1-a*.052);
     if(a)badge(x+z-17,y+17,true);
   }
   touch(t,12.12,214,237);touch(t,13.25,392,97);
  });
 });
}
function xmark(x,y){
 disc(x,y,17,'#1515219f');
 line([[x-5,y-5],[x+5,y+5]],'#fff',2);line([[x-5,y+5],[x+5,y-5]],'#fff',2)
}
function preview(t){
 let a=step(t,15.42,.34)*(1-step(t,18.98,.32));
 move(0,(H+50)*(1-a),()=>{
  artwork(0,0,0,W,H,Math.max(0,t-15.42));xmark(31,81);
  box(16,804,398,75,19,'#0b1127bf');
  box(33,845,364,4,2,'#ffffff65');box(33,845,Math.max(3,(t-15.42)/8*364),4,2,'#fff');
  text('0:0'+Math.max(0,Math.floor(t-15.42)),32,863,11.5,'#e0e0e5',500);
  text('−0:0'+Math.ceil(8-(t-15.42)),398,863,11.5,'#e0e0e5',500,'right');
  box(209,816,4,16,1,'white');box(217,816,4,16,1,'white');
  touch(t,18.93,31,81);
 })
}
function keyboard(t,k){
 move(0,620+(1-k)*343,()=>{
   box(0,0,W,330,0,'#242426');
   for(let [j,str] of ['qwertyuiop','asdfghjkl','zxcvbnm'].entries()){
      let y=13+j*56,x=(W-42.6*str.length)/2;
      for(let i=0;i<str.length;i++){
         let hit=('cucquang'[Math.floor((t-20.85)*6)]||'')===str[i];
         box(3+x+42.6*i,y,36.8,45,5,hit?'#9a9aa0':'#5b5b5e');text(str[i],21+x+42.6*i,y+20,22,'white',400,'center');
      }
   }
   box(5,125,48,45,5,'#414144');text('⇧',29,147,22,ink,400,'center');box(376,125,48,45,5,'#414144');text('⌫',400,147,18,ink,400,'center');
   box(5,181,80,45,5,'#414144');text('123',45,204,16,ink,400,'center');
   box(91,181,235,45,5,'#5b5b5e');text('dấu cách',208,204,16,ink,400,'center');
   box(332,181,93,45,5,'#414144');text('nhập',380,204,16,ink,400,'center');
   ctx.strokeStyle='#eee';ctx.lineWidth=1.3;ctx.beginPath();ctx.arc(34,254,11,0,pi*2);ctx.stroke();
   line([[23,254],[45,254]],'#eee',1.3);ctx.beginPath();ctx.ellipse(34,254,5,11,0,0,pi*2);ctx.stroke();
 })
}
function alertPanel(t,rename){
 const k=rename?step(t,20.04,.22)*(1-step(t,22.53,.22)):step(t,24.24,.22)*(1-step(t,25.67,.22));
 alpha(k,()=>{
  box(0,0,W,H,0,'#00000080');
  const cy=rename?314:462,h=rename?146:190;
  move(215,cy,()=>{
   box(-143,-h/2,286,h,15,'#303033fa');
   text(rename?'Đổi tên':'Xóa khỏi thư viện?',0,27-h/2,17,ink,600,'center');
   if(rename){
     box(-124,-23,248,30,7,'#17171a');
     let parts=['Aurora','','C','Cự','Cực','Cực q','Cực qu','Cực qua','Cực quan','Cực quang'],val=parts[Math.min(9,Math.max(0,Math.floor((t-20.54)*6.4)))];
     text(val,-116,-8,14.5);ctx.font='400 14.5px Inter, Arial, sans-serif';let pos=ctx.measureText(val).width+1;
     if(t%1<.6)box(-115+pos,-17,1.5,18,0,blue);
     disc(107,-8,7,'#88888d');line([[104,-11],[110,-5]],'#181819',1.2);line([[110,-11],[104,-5]],'#181819',1.2);
   }else {
     ['Tệp đang được chọn ở mục Video','Trung Tâm Điều Khiển. Xóa bản','nhập và bỏ chọn ở các mục đó?','Bản gốc trong Ảnh vẫn được giữ.'].forEach((s,i)=>text(s,0,-39+i*17,13.1,ink,400,'center'));
   }
   box(-143,h/2-45,286,.5,0,'#59595e');box(0,h/2-45,.5,45,0,'#59595e');
   text('Hủy',-72,h/2-22,16.5,blue,600,'center');text(rename?'Lưu':'Xóa',72,h/2-22,16.5,rename?blue:'#ff453a',500,'center');
  },1+.08*(1-k));
  touch(t,rename?22.48:25.62,287,cy+h/2-22);
 });
 if(rename)keyboard(t,k)
}
function push(value,a,b){
 if(value<=0)return a();
 if(value>=1)return b();
 move(-.25*W*value,0,a);box(0,0,W,H,0,'rgba(0,0,0,'+.35*value+')');
 move(W*(1-value),0,b);
}
function pages(t){
 const branch=step(t,1.53,.38);
 push(branch,()=>mainPage(t),()=>{
  const slot=t<28.45?0:t<31.69?1:2;
  let show=step(t,[9.44,28.69,32.09][slot],.34)*(1-step(t,[27.08,30.61,33.97][slot],.34));
  push(show,()=>videoPage(t),()=>gallery(t,slot));
 });
 if(t>10.48&&t<13.69)photos(t);
 if(t>15.42&&t<19.35)preview(t);
 if(t>20.04&&t<22.78)alertPanel(t,true);
 if(t>24.24&&t<25.93)alertPanel(t,false);
}
function glass(x,y,w,h,r=21,fill='#101122b8'){
 box(x,y,w,h,r,fill);
 box(x+.6,y+.6,w-1.2,h-1.2,r-.5);
 ctx.lineWidth=.8;ctx.strokeStyle=gradient(x,y,0,h,'#ffffff26','#ffffff09');ctx.stroke();
}
function tri(x,y,size,color,dir=1) {
 ctx.fillStyle=color;ctx.beginPath();ctx.moveTo(x-size*.4*dir,y-size*.52);ctx.lineTo(x+size*.5*dir,y);ctx.lineTo(x-size*.4*dir,y+size*.52);ctx.closePath();ctx.fill();
}
function moduleArt(id,x,y,d,t,txt=false){
 if(DATA.icons[id]) {ctx.drawImage(DATA.icons[id],x-d/2,y-d/2,d,d);return}
 move(x,y,()=>tile(id,0,0,d*2.2,t,txt),1/2.2);
}
function cc(t,v){
 const u=t<43.45?Math.max(0,t-35.24):Math.max(0,t-43.81);
 const record=t>=41.4;
 alpha(v,()=>{
   artwork(0,0,0,W,H,u);
   box(0,0,W,H,0,'#08091b58');
 });
 alpha(step(v,.05,.88),()=>move(215,-55+70*v,()=>move(-215,0,()=>{
   const left=30,right=222,w=178,h=79,X=[left,right];
   text('Viettel  5G',33,66,14.2,'#f8fbff',600);
   text('82%',392,66,14.2,'#f8fbff',600,'right');
   const cells=[['plane','Máy bay','Tắt'],['mobile','Di động','Bật'],['bt','Bluetooth','Bật'],['wifi','Wi-Fi','Đã kết nối']];
   const Y=[90,182];
   ctx.save();ctx.beginPath();
   for(let i=0;i<4;i++)ctx.roundRect(X[i%2],Y[i>>1],w,h,21);
   ctx.clip();artwork(2,left,Y[0],370,171,u);box(left,Y[0],370,171,0,'#1c18364f');ctx.restore();
   for(let [i,[id,name,state]] of cells.entries()){
      let x=X[i%2],y=Y[i>>1];
      glass(x,y,w,h,21,'#0d082a47');
      let color=i===1?'#32ca60':i?'#0387ff':'#ffffff38';
      disc(x+40,y+39.5,28,color);
      moduleArt(id,x+40,y+39.5,49,t);
      text(name,x+79,y+29,15.2,'white',600,'left',95);
      if(i)disc(x+82,y+51,2.8,color);
      text(state,x+79+(i?10:0),y+51,12.3,'#f2eefc',400,'left',85);
   }
   const yy=275,hh=263;
   glass(left,yy,w,hh,22,'#0d1222cd');
   for(let [i,id] of ['1','6','9'].entries()){
       let my=yy+(i+.5)*hh/3,active=i===0||i===2&&record;
       if(active)box(left+6,my-38,w-12,76,38,'#f3f6fff2');
       if(i===2 && t>=38.4 && t<41.4){
         let secs=41.4-t,progress=1-secs/3;
         disc(left+40,my,20,'#ffffff35');ctx.lineWidth=2;ctx.strokeStyle='#ff6b61';ctx.beginPath();ctx.arc(left+40,my,20,-pi/2,-pi/2+progress*2*pi);ctx.stroke();
         text(''+Math.ceil(secs),left+40,my,19,'#fff',600,'center');text('Ghi màn hình',left+70,my,13.9,'#fefeff',500,'left',101)
       }else moduleArt(id,left+40,my,53,t,true)
   }
   for(let i=0;i<2;i++){
     let y=yy+i*92,lvl=i?.27:.37;
     clip(right,y,w,h,21,()=>{
        if(!i){artwork(1,right,y,w,h,null);box(right,y,w,h,0,'#2a192745')}else glass(right,y,w,h,21);
        box(right,y,w*lvl,h,0,'#ffffffba');
        moduleArt(i?'volume':'brightness',right+38,y+h/2,50,t);
        ctx.save();ctx.shadowColor='#0009';ctx.shadowBlur=3;
        text(i?'27%':'37%',right+117,y+29,16,'#fff',600,'center');
        text('saoqiang',right+117,y+51,13.5,'#f6effc',500,'center');ctx.restore()
     })
   }
   glass(right,459,w,h);disc(right+39,498,26,'#ffffff22');moduleArt('focus',right+39,498,50,t);
   text('Tập trung',right+78,498,15.4,ink,500,'left',94);
   glass(left,552,270,173);disc(165,598,24,'#ffffff25');
   disc(157,605,4.2,'white');disc(170,602,4.2,'white');line([[160,605],[160,590],[173,587],[173,602]],'white',2.6);line([[160,593],[173,590]],'white',1.8);
   text('Play Music',165,646,18,ink,600,'center');
   tri(165,692,20,'#ffffff');for(let i of [-1,1]){let x=165+i*83;tri(x,692,13,'#fff',i);tri(x+9*i,692,13,'#fff',i);box(x+i*17,685,2.6,14,1,'white')}
   glass(313,552,87,80);moduleArt('2',356.5,592,55,0);
   glass(313,645,87,80);moduleArt('0',356.5,685,55,0);
   touch(t,38.38,112,494);
   if(record) {disc(147,66,4,'#ff4f53');text('Đang ghi',157,66,12.5,'#ffebe9',500)}
 }),.87+.13*v));
}
function render(t){
 ctx.resetTransform();ctx.scale(2,2);box(0,0,W,H,0,'#000');
 const s=step(t,35.15,.57)*(1-step(t,42.42,.47))+step(t,43.71,.53);
 if(s<1)pages(t);
 if(s>0)cc(t,s);
 if(t>34.67&&t<35.76)touch(t,35.09,372,49+174*step(t,35.09,.45));
 status(t);box(144,H-14,142,5,3,'#f8f8fc');
}
async function samples(dest) {
 fs.mkdirSync(dest,{recursive:true});
 const p=require('node:path');
 const renderScene=(id,time)=>{
    ctx.resetTransform();ctx.scale(2,2);scene(id,time);
    return c.data()
 };
 renderScene(1,0);
 fs.writeFileSync(p.join(dest,'Vệt nắng.jpg'),c.toBuffer('image/jpeg',94));
 for(let [id,name] of [[0,'Cực quang'],[2,'Tinh vân']]) {
   const ff=spawn('ffmpeg',['-y','-loglevel','error','-f','rawvideo','-pix_fmt','rgba','-s:v','860x1864','-framerate','30','-i','pipe:0','-an','-c:v','libx264','-threads','5','-vf','scale=590:1280:out_color_matrix=bt709:in_range=full:out_range=tv,setsar=1,format=yuv420p','-colorspace','bt709','-color_trc','bt709','-color_primaries','bt709','-crf','16','-preset','fast','-movflags','+faststart','-metadata','title='+name,p.join(dest,name+'.mp4')],{stdio:['pipe','inherit','inherit']});
   for(let frame=0;frame<240;frame++){
     const time=2.7*(1-Math.cos(2*Math.PI*frame/240));
     if(!ff.stdin.write(renderScene(id,time))) await once(ff.stdin,'drain');
   }
   ff.stdin.end();
   const [exit]=await once(ff,'exit');
   if(exit!==0)throw new Error('Sample encode failed');
 }
}
async function run(){
 if(process.argv[4]==='samples') return samples(process.argv[3]);
 await ready;
 const dest=process.argv[3];
 if(process.argv[4]==='inspect'){
   for(const n of process.argv.slice(5)){
     render(+n);
     let thumb=createCanvas(430,932);thumb.getContext('2d').drawImage(c,0,0,430,932);
     fs.writeFileSync(dest+'/screen'+n+'.png',thumb.toBuffer('image/png'))
   }return;
 }
 const ff=spawn('ffmpeg',['-y','-hide_banner','-loglevel','error','-f','rawvideo','-pix_fmt','rgba','-s:v','860x1864','-framerate','30','-i','pipe:0','-an','-c:v','libx264','-threads','6','-vf','scale=out_color_matrix=bt709:in_range=full:out_range=tv,format=yuv420p','-colorspace','bt709','-color_trc','bt709','-color_primaries','bt709','-crf','16','-preset','veryfast','-movflags','+faststart','-metadata','title=ControllCenter Plus 1.2.6-20 · Video nền · Mô phỏng',dest],{stdio:['pipe','inherit','inherit']});
 let raw;
 for(let i=0;i<48*30;i++) {
   const t=i/30;
   if(i===0||t>=1.29){render(t);raw=c.data()}
   if(!ff.stdin.write(raw))await once(ff.stdin,'drain');
   if(i%150===0)console.log('seconds',t);
 }
 ff.stdin.end();let [status]=await once(ff,'exit');if(status!==0)throw new Error('FFmpeg failed');
}
run().catch(e=>{console.error(e);process.exit(1)});
