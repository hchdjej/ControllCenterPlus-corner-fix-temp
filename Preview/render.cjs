const {createCanvas, loadImage,GlobalFonts}=require('@napi-rs/canvas');
const fs=require('node:fs'),{spawn}=require('node:child_process');
const {once}=require('node:events');
const DATA=JSON.parse(fs.readFileSync(process.argv[2],'utf8'));
const c=createCanvas(944,2046);
const ctx=c.getContext('2d',{alpha:false,willReadFrequently:true});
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
const theme=DATA.packs,rows=DATA.rows, names={2:'Chế độ tối',0:'Nguồn điện thấp',6:'Chế độ im lặng'};
const states={2:['light','dark'],0:['disabled','enabled'],6:['ringer','silent'],9:['disabled','recording'],1:['locked'],bt:['poweron'],wifi:['associated'],brightness:['mid'],volume:['min'],focus:['OFF']};
const actions={2:[5.25],0:[6.95],6:[8.65,12.75],9:[10.55,15.6]};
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
    label(l.text,x+81,y+(key==='title'?-18:22),l.size*3.12, key==='title'?600:500,rgb(l.color),'left',198,-.6)
   }
  });
 }
}
function toggle(x,y,v){
 box(x,y-33,110,66,33,rgb([220,220,225],[49,199,91],v));
 ctx.save();ctx.shadowColor='rgba(0,0,0,.23)';ctx.shadowBlur=8;ctx.shadowOffsetY=3;disc(x+33+44*v,y,29,'#fff');ctx.restore()
}
function tap(t,at,x,y,dark=false){
 let e=t-at;if(e<-.19||e>.47)return;
 let q=step(e,-.18,.17),out=step(e,.02,.44);
 alpha(q*(1-out),()=>{
  disc(x,y,24+out*7,dark?'#33384735':'#ffffff5c');
  ctx.beginPath();ctx.arc(x,y,27+out*31,0,Math.PI*2);ctx.strokeStyle=dark?'#253243a8':'#ffffffdf';ctx.lineWidth=3.8;ctx.stroke();
 });
}
function arrow(x,y,col){
 ctx.strokeStyle=col;ctx.lineWidth=5;ctx.lineJoin=ctx.lineCap='round';
 ctx.beginPath();ctx.moveTo(x-5,y-10);ctx.lineTo(x+5,y);ctx.lineTo(x-5,y+10);ctx.stroke()
}
function render(t){
 const sw=step(t,2.65,.25)-step(t,17.95,.25)+step(t,20.35,.25);
 const group=step(t,2.68,.53)-step(t,17.98,.54)+step(t,20.38,.53);
 const dark=step(t,5.32,.6);
 const rec=step(t,10.55,.22)-step(t,15.6,.22);
 const swap=step(t,15.12,.53);
 const ink=rgb([34,36,45],[249,249,253],dark),sub=rgb([89,90,104],[189,193,211],dark);
 const panel=rgb([241,242,247],[24,25,32],dark),inner=rgb([255,255,255],[45,46,55],dark);
 const rule=rgb([216,216,222],[68,69,78],dark);
 const mat=gradient(35,230,900,1100,rgb([99,103,116],[52,56,72],dark),rgb([92,95,108],[41,43,55],dark));
 ctx.imageSmoothingEnabled=true;ctx.imageSmoothingQuality='high';
 ctx.fillStyle=gradient(250,0,480,1530,rgb([236,235,237],[31,32,43],dark),rgb([196,204,220],[26,30,42],dark));ctx.fillRect(0,0,944,2046);
 glow(770,350,680,'#c2d7f5',.76-dark*.66);glow(20,960,660,'#e6c6d9',.6-dark*.48);
 glow(900,1410,680,'#bacadd',.48-.42*dark);
 label('LƯU QUANG',72,70,25,700,sub,'left',310,2.1);
 disc(270,69,3.6,sub);label('MÔ PHỎNG',296,70,25,500,sub,'left',280,1.75);
 alpha(rec,()=>{box(685,42,187,54,27,'#eb364b');disc(714,69,9,'white');label('Đang ghi',739,70,25,600,'#fff')});
 const chapters=[[0,'Ba nút đã làm đẹp'],[2.64,'Gom ba nút vào ô 2×3'],[5.02,'Chạm từng hàng'],[10.3,'Khi quay màn hình'],[13.76,'Đổi chỗ hai hàng'],[17.67,'Tắt để tách ba nút'],[20.08,'Bật lại, giữ thứ tự đã chọn']];
 chapters.forEach(([start,s],i)=>{
  const intro=i?step(t,start-.04,.26):1,exit=i===chapters.length-1?0:step(t,chapters[i+1][0]-.23,.22);
  alpha(intro*(1-exit),()=>label(s,70,151+16*(1-intro-exit),55,700,ink,'left',805,-1.8));
 });
 const left=72,right=487,w=385,h=rows[0].h0;
 function base(x,y){box(x,y,w,h,46,mat)}
 function pair(x,y,id,title,detail,accent) {
   base(x,y);
   if(DATA.icons[id]){
      disc(x+87,y+h/2,52,id==='plane'?'#ffffff20':'#123b36b8');
      ctx.drawImage(DATA.icons[id],x+31,y+h/2-56,112,112);
   }
   else tile(id,x+87,y+h/2,112,t);
   label(title,x+168,y+h/2-18,32,600,'#f7f9ff','left',198,-.7);
   label(detail,x+168,y+h/2+22,26,500,accent,'left',191,-.3);
 }
 pair(left,223,'plane','Máy bay','Tắt','#e4e5eb');
 pair(right,223,'mobile','Di động','Bật','#b7f5c6');
 pair(left,423.5,'bt','Bluetooth','Bật','#c2defe');
 pair(right,423.5,'wifi','Wi-Fi','Đã kết nối','#c2defe');
 for(let i=0;i<2;i++){
    let yy=rows[i].y0,x=right,level=i?.13:.49;
    base(x,yy);
    ctx.save();box(x,yy,w,h,46);ctx.clip();
    ctx.fillStyle='#e9eaf0';ctx.fillRect(x,yy,w*level,h);ctx.restore();
    tile(i?'volume':'brightness',x+87,yy+h/2,112,t);
    label(i?'13%':'49%',x+265,yy+h/2+1,37,600,'white','center');
 }
 pair(right,rows[2].y0,'focus','Tập trung','Tắt','#d3d6dd');
 // Switching the control layout only changes the three native view bounds.
 // This preview uses the frame and corner calculations from StackPlacement.h.
 const layout=rows.map(r=>({y:mix(r.y0,r.y1,group),h:mix(r.h0,r.h1,group)}));
 const shift=group*swap;
 let pick=step(t,13.98,.23)-step(t,15.16,.22);
 if(group>.998)box(left,624,w,572,46,mat);
 else for(let j=0;j<3;j++){
  let r=layout[j],top=(rows[j].corners&3)?46:46*(1-group),bottom=(rows[j].corners&12)?46:46*(1-group);
  box(left,r.y,w,r.h,[top,top,bottom,bottom],mat);
 }
 for(let [i,r] of rows.entries()){
   const y=layout[i].y+layout[i].h/2;
   const k=r.a===r.b?0:step(shift,.28,.44);
   const changed=Math.sin(k*Math.PI);
   const on=(actions[r.a]||[]).reduce((v,at)=>v+step(t,at-.12,.14)-step(t,at+.01,.31),0);
   if(on>0){
      alpha(.16*on,()=>box(left,layout[i].y,w,layout[i].h,[i===0?46:0,i===0?46:0,i===2?46:0,i===2?46:0],'#fff'));
   }
   ctx.save();ctx.translate(left+87,y);
   let squeeze=1-.046*on-.035*changed;
   ctx.scale(squeeze,squeeze);
   // Keep the same background while transitioning from the previous CAML
   // layers to the next. A row is never left empty during an order change.
   if(k<1)alpha(1-k,()=>tile(r.a,0,0,112,t));
   if(k>0)alpha(k,()=>tile(r.b,0,0,112,t));
   // Clip each changing label to its own band. A crossfade of different
   // words at the same baseline is illegible at the midpoint.
   ctx.save();
   ctx.beginPath();ctx.rect(65,-47,226,94);ctx.clip();
   const roll=i===0?94:-94;
   if(k<1)tile(r.a,0,-roll*k,112,t,true,true);
   if(k>0)tile(r.b,0,roll*(1-k),112,t,true,true);
   ctx.restore();
   ctx.restore();
   for(let at of actions[r.a])tap(t,at,left+87,y);
 }
 base(left,1226);base(right,1226);
 tile(1,left+87,1226+h/2,112,t,true);
 tile(9,right+87,1226+h/2,112,t,true);
 for(let at of actions[9])tap(t,at,right+87,1226+h/2);
 // Separate explanatory settings inset, outside the Control Center grid.
 ctx.save();ctx.shadowColor='#16172920';ctx.shadowBlur=30;ctx.shadowOffsetY=-2;
 box(0,1450,944,660,65,panel);ctx.restore();
 box(411,1470,122,10,5,rgb([198,199,207],[79,81,92],dark));
 ctx.drawImage(DATA.icons.star,72,1510,68,68);
 label('ControllCenter Plus',162,1545,35,700,ink,'left',535,-.9);
 label('CÀI ĐẶT',871,1545,24,600,sub,'right',170,1.8);
 box(60,1605,824,366,32,inner);
 label('Bật bố cục 2x3',97,1658,36,500,ink);
 toggle(736,1657,sw);
 for(let at of [2.65,17.95,20.35])tap(t,at,790,1657,true);
 ctx.fillStyle=rule;ctx.fillRect(96,1709,788,1.5);
 alpha(clamp(1-group*2),()=>{
    label('Hiệu ứng chủ đề',97,1772,33,500,ink);
    toggle(736,1772,1);
    ctx.fillStyle=rule;ctx.fillRect(96,1829,788,1.5);
    label('Chủ đề đang dùng',97,1896,33,500,ink);
    label('Lưu Quang',843,1896,33,600,sub,'right');
 });
 alpha(clamp(group*2-1),()=>{
    for(let j=0;j<3;j++){
        let yy=1753+86*j;
        if(j<2){ctx.fillStyle=rule;ctx.fillRect(96,yy+42,788,1.5)}
        label('Hàng '+(j+1),97,yy,33,500,ink);
        arrow(835,yy,rgb([177,179,185],[137,139,149],dark));
        let r=rows[j];
        if(r.a!==r.b){
           ctx.save();
           ctx.beginPath();ctx.rect(306,yy-31,492,62);ctx.clip();
           const k=step(swap,.22,.56), dy=j===0?62:-62;
           if(k<1)label(names[r.a],790,yy-dy*k,32,400,sub,'right');
           if(k>0)label(names[r.b],790,yy+dy*(1-k),32,400,sub,'right');
           ctx.restore();
        } else label(names[r.a],790,yy,32,400,sub,'right');
    }
    tap(t,13.98,640,1753);
 });
 alpha(pick,()=>{
  ctx.save();ctx.translate(80*(1-pick),0);
  box(60,1605,824,366,32,inner);
  label('Chọn mô-đun • Hàng 1',97,1656,34,600,ink);
  for(let j=0;j<3;j++){
    let yy=1753+86*j;
    ctx.fillStyle=rule;ctx.fillRect(96,yy-44,788,1.5);
    label(names[rows[j].a],97,yy,33,500,ink);
    if(j)label('Hàng '+(j+1),840,yy,31,400,sub,'right');
    else{ctx.strokeStyle='#1985ff';ctx.lineWidth=5;ctx.lineJoin=ctx.lineCap='round';ctx.beginPath();ctx.moveTo(807,yy);ctx.lineTo(817,yy+11);ctx.lineTo(839,yy-13);ctx.stroke()}
  }
  tap(t,15.12,372,1925);ctx.restore();
 });
 box(321,2010,302,11,6,ink);
}

async function main(){
 await ready;
 const dest=process.argv[3];
  const ff=spawn('ffmpeg',['-n','-loglevel','error','-f','rawvideo','-pix_fmt','rgba','-s:v','944x2046','-framerate','60','-i','pipe:0','-an','-c:v','libx264','-threads','6','-vf','scale=out_color_matrix=bt709:in_range=full:out_range=tv,format=yuv420p','-colorspace','bt709','-color_trc','bt709','-color_primaries','bt709','-crf','15','-preset','fast','-movflags','+faststart','-metadata','title=ControllCenter Plus · Lưu Quang · Bố cục 2x3 (mô phỏng)',dest],{stdio:['pipe','inherit','inherit']});
  const start=Date.now();let raw;
  for (let i=0;i<23*60;i++){
   let t=i/60;
   if(!(t>0&&t<2.4 || t>3.3&&t<4.74 || t>6.2&&t<6.72)){render(t);raw=c.data()}
   if(!ff.stdin.write(raw))await once(ff.stdin,'drain');
   if(i%120===0)console.log(i,(Date.now()-start)/1000);
  }
  ff.stdin.end();let status=await once(ff,'exit');if(status[0]) throw new Error('Encoder error');
}
main().catch(e=>{console.error(e);process.exit(1)});
