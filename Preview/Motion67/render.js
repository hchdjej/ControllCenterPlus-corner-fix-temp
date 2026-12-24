const {createCanvas,Path2D}=require('@napi-rs/canvas'),fs=require('fs'),assert=require('assert');
const {ctx,assets,W,H,TAU,clamp,mix,lin,ease,smooth,tri,rand,rgb,hex,fade,blend,group,rpath,box,oval,line,grad,halo,white,fg,soft,dim,mint,blue,green,txt}=require('./design');
const {size,frames}=require('./frames.json');
const [cx,cy,side,tx,ty,sy,by,step,oldcy,oldty,oldside,room,sx,rail]=size;
const menu=require('../../Prefs/Resources/Settings.json'),names=menu.MusicAlbum[2].rows[1].values;
const WIDTH=+(process.env.WIDTH||1080),S=WIDTH/W,HEIGHT=Math.round(WIDTH*16/9);
const {bg,covers}=assets(S);
const timeline=[];
for(let f of frames)timeline[f.j]=f;
for(let i=0;i<3360;i++)if(!timeline[i])timeline[i]=timeline[i-1];
const files=fs.readFileSync('styles.bin'),art=new Float32Array(files.buffer,files.byteOffset,files.length/4);
let marks=[],start=0;
for(let i=0;i<art.length;i+=10)if(art[i]===0){marks.push([start,i]);start=i+10}
assert(marks.length===5400);
const bc=createCanvas(WIDTH,HEIGHT);let C=ctx(bc);
C.drawImage(bg,0,0,WIDTH,HEIGHT);C.scale(S,S);box(0,0,W,H,0,'#0509118C');
halo(197,235,276,'#3A88A1',.14);halo(80,535,226,'#5762C5',.13);
let materials=[0,1].map(i=>{
 let b=createCanvas(1052,648);C=ctx(b);C.scale(4,4);
 box(0,0,263,162,0,grad(14,0,246,152,i?'#354B60':'#414954','#28363F','#151F2C'));
 halo(28,0,180,i?'#0B74A6':'#965845',.35);halo(219,178,163,'#055E58',.48);
 halo(240,1,139,'#9FB3BB',.17);
 return b;
});
const screen=createCanvas(WIDTH,HEIGHT);
C=ctx(screen);
const fmt=s=>{s=Math.floor(s);return Math.floor(s/60)+':'+('0'+s%60).slice(-2)};
const small=(s,x,y,sz,col=soft,align='left')=>txt(s,x,y,sz,col,1,align,0,.7);
const chapters=[0,6,12,18,22,31,39.6,46,51,56];
const titles=['Vòng nhịp quanh bìa','Cùng một đoạn nhạc','Phổ Âm Và Thanh Tua','Kiểu Thanh Nhạc','Sáu kiểu theo nhạc','Khi quay màn hình','Tạm dừng và phát lại','Khi mất tín hiệu','Music Plus 67'];

const circ=(t,at,x,y,r=13)=>{
 let z=lin(t,at-.15,at+.5);if(z<=0||z>=1)return;
 let a=z<.22?ease(z/.22):1-ease((z-.22)/.78);
 group(()=>{oval(x,y,r*(.66+z*.89),'#FFFFFF1D','#FFFFFFDC',.95);oval(x,y,3.25,'#FFFFFFA6')},a);
}
function logo(x,y){
 let clr=grad(x-2,y-11,x+4,y+11,'#BAFFF3','#42EBD3');
 [6,14,21,11,6].forEach((h,j)=>box(x+(j-2)*4.35-1.36,y-h/2,2.72,h,1.36,clr))
}
function transport(x,y,which,play,size=1){
 group(()=>{
 C.translate(x,y);C.scale(size,size);C.fillStyle=white;
 if(!which){
  if(play){box(-8.2,-10.3,6.35,20.6,1.55,white);box(1.85,-10.3,6.35,20.6,1.55,white)}
  else C.fill(new Path2D('M -6.8 -9 Q -6.8 -11.8 -4 -10.2 L 10 -1.9 Q 13 0 10 1.9 L -4 10.2 Q -6.8 11.8 -6.8 9 Z'))
 }else{
  C.scale(which,1);C.translate(0,0);
  for(let i of [-6.15,5.7])group(()=>{C.translate(i,0);C.fill(new Path2D('M -5.8 -6.9 Q -5.8 -8.4 -4 -7.5 L 6.2 -1.05 Q 7.9 0 6.2 1.05 L -4 7.5 Q -5.8 8.4 -5.8 6.9 Z'))})
 }
 })
}
function toggle(x,y,f){
 let c=blend('#414553',green,f);box(x-23,y-14,46,28,14,c);
 oval(x-9+f*18,y+.65,12.35,'#00000020');oval(x-9+f*18,y,12,white);
}
const tag=(a,x,y,wide=0)=>txt(a,x,y,14.4,'#C3CDDB',0,'left',wide);
function shape(x,y,r,spin,kind,color,width,solid=false){
 if(kind===2){oval(x,y,2*r,color);return}
 group(()=>{
    C.translate(x,y);C.rotate(spin);C.beginPath();
    let pts=kind===0?[[0,-3.8],[3.3,2.8],[-3.3,2.8]]:kind===1?[[0,-4],[3.1,0],[0,4],[-3.1,0]]:[[0,-4.6],[1.15,-1.15],[4.6,0],[1.15,1.15],[0,4.6],[-1.15,1.15],[-4.6,0],[-1.15,-1.15]];
    pts.forEach(([a,b],i)=>i?C.lineTo(a*r,b*r):C.moveTo(a*r,b*r));C.closePath();
    if(solid){C.fillStyle=color;C.fill()}
    else{C.lineWidth=width;C.strokeStyle=color;C.stroke()}
 });
}
function face(f,i,rear){
 let [a,b]=marks[(f.j-1320)*10+(i-1)*2+(rear?0:1)];
 for(let k=a;k<b;k+=10){
    let type=art[k],x=art[k+1],y=art[k+2],u=art[k+3],v=art[k+4],w=art[k+5],c='rgba('+[6,7,8].map(a=>Math.round(255*art[k+a])).join(',')+','+art[k+9]+')';
    if(type===1){if(x===u&&y===v)oval(x,y,Math.max(.11,w/2),c);else line(x,y,u,v,c,Math.max(w,.12))}
    else{let shapeIndex=[2,3,1,0][type-2];shape(x,y,w/4,u,shapeIndex,c,w*.3,type===3)}
 }
}
function disc(f,scale=1,legacy=false,mode=0){
 group(()=>{
    let album=f.j>=34*60?1:0;
    C.scale(scale,scale);
    if (mode)face(f,mode,true);
    const d=legacy?oldside:side;
    group(()=>{
        C.scale(d/64,d/64);
        C.beginPath();
        for(let i=0;i<72;i++){
          let a=i*TAU/72-Math.PI/2,cs=Math.cos(a),sn=Math.sin(a);
          C.moveTo(32.75*cs,32.75*sn);C.lineTo(f.r[i]*cs,f.r[i]*sn);
        }
        C.lineWidth=2.3;C.strokeStyle=grad(-36,0,36,0,'#FFFFFF','#DDF6F3','#FFFFFF');C.stroke();
        for(let [x,y,turn,k,a,type] of (legacy?f.q:mode?f.deco[mode]:f.p)){
            shape(x,y,k,turn,type,fade('#F4FFFF',a*.85*(1-smooth(f.j/60,40,40.22)+smooth(f.j/60,42,42.055))),[1.15,1.10,.7,.95][type]);
        }
    });
    group(()=>{oval(0,0,d/2,null);C.clip();C.drawImage(covers[album],-d/2,-d/2,d,d)});
    if (mode)face(f,mode,false);
 });
}
function moduleView(f,x,y,width,legacy=false){
 let t=f.j/60,play=t<40||t>=42,alb=t>=34?1:0,sc=width/263;
 const drag=smooth(t,36.85,37)-smooth(t,38,38.12);
 group(()=>{
 C.translate(x,y);C.scale(sc,sc);
 group(()=>{
   rpath(0,0,263,162,22);C.clip();C.drawImage(materials[alb],0,0,263,162);
   group(()=>{C.translate(cx,legacy?oldcy:cy);disc(f,1,legacy)});
   let label=legacy?oldty:ty;
   txt(alb?'Đêm trên biển':'Nắng bên thềm',tx,label-9.5,13,white,1,'left',153);
   txt(alb?'Music Plus  •  Bản 02':'Music Plus  •  Bản 01',tx,label+9.5,12,'#FFFFFFBF',0,'left',153);
   let levels=legacy?f.old:f.h;
   let barVis=1-smooth(t,40,40.28)+smooth(t,42,42.23);
   group(()=>{
      for(let i=0;i<levels.length;i++){
        let h=levels[i],xx=sx-(levels.length-1)*3+6*i-1.5;
        C.beginPath();C.roundRect(xx,sy-10-h,3,h,[1.5,1.5,0,0]);C.fillStyle='#FAFFFF';C.fill();
      }
   },barVis);
   txt(fmt(f.pos),9,sy,11,'#FFFFFFBF',0,'left',38);
   txt('−'+fmt(168-f.pos),254,sy,11,'#FFFFFFBF',0,'right',40);
   let begin=sx-rail/2,end=begin+rail*f.pos/168;
   const h=6+4*drag;
   box(begin,sy-h/2,rail,h,h/2,'#FFFFFF39');
   group(()=>{
      rpath(begin,sy-h/2,rail,h,h/2);C.clip();
      box(begin,sy-h/2,end-begin,h,0,grad(begin,sy,begin+rail,sy,white,'#B9F2F5',white,'#B9F2F5'));
   });
   let idx=0;
   for(let [x,y,vx,vy,r,a] of f.d){
      if(legacy && idx++%2)continue;
      oval(x+begin,y+sy,2.5*r,fade(white,.32*a));line(x+begin-1.8*vx,y+sy-1.8*vy,x+begin,y+sy,fade(white,a),2*r);
   }
   oval(end,sy,8+drag*.5,'#FFFFFF4B');oval(end,sy,6+drag*.5,white);
   transport(sx-step,by,-1,play,.93);transport(sx,by,0,play,.82);transport(sx+step,by,1,play,.93);
   if(!legacy){circ(t,34,sx+step,by,13);circ(t,40,sx,by,13);circ(t,42,sx,by,13);
   if(drag>0)group(()=>oval(end,sy,13,'#FFFFFF12','#FFFFFFA0',.6),drag)}
 });
 box(0,0,263,162,22,null,grad(0,0,219,162,'#FFFFFF5E','#FFFFFF26','#FFFFFF3B'),.65);
 });
}
function frame(t,idx) {
 C.drawImage(bc,0,0,W,H);
 logo(31,30);txt('Music Plus',50,30,15,white,1);
 small('BẢN 67',266,30,10.3,mint,'right');line(274,24,274,36,'#FFFFFF48',.7);small('MÔ PHỎNG',369,30,10.3,soft,'right');
 let z=smooth(t,chapters[idx],chapters[idx]+.29);
 group(()=>txt(titles[idx],20,79+7*(1-z),28,fg,1,'left',350),idx?.52+.48*z:1);
 let x=20;
 for(let i=0;i<chapters.length-1;i++){
    let w=(350-4*(chapters.length-2))*(chapters[i+1]-chapters[i])/56;
    box(x,643,w,3,1.5,'#FFFFFF2C');
    let k=lin(t,chapters[i],chapters[i+1]);if(k>0)box(x,643,k*w,3,1.5,mint);
    x+=w+4;
 }
 txt('ControllCenter Plus',20,666,11.7,soft,1);txt(fmt(t)+'   /   0:56',369,666,11.5,soft,0,'right');
}
function compare(t,f) {
 small('BẢN 66',22,118,11.7,soft);txt('Bìa 33,4 pt',369,118,13.3,soft,0,'right');
 moduleView(f,20,137,350,true);
 small('BẢN 67',22,382,11.7,mint);txt('Bìa 51,2 pt',369,382,13.3,mint,1,'right');
 moduleView(f,20,401,350);
}
function hero(t,f,close=false){
 tag('Ô 3×2   ·   24 cột phổ   ·   Nút kéo 12 pt',21,115);
 moduleView(f,20,148,350);
 let s=close?1.96:1.92+.04*Math.sin(t*.77);
 group(()=>{C.translate(105,501);disc(f,s)});
 small(close?'CẬN CẢNH':'PHÓNG TO',217,440,10.9,mint);
 txt(close?'Vòng và hạt':'72 tia sáng',216,472,18,fg,1,'left',155);
 let lines=close?['Video mô phỏng.','Độ mượt và pin cần','đo trên iPhone thật.']:['Hạt toả từ đầu tia,','mờ dần trước khi','chạm tên bài hát.'];
 lines.forEach((a,i)=>tag(a,217,506+22*i,155));
}
function check(x,y) {line(x-8,y-1,x-2.5,y+5.5,'#148BFF',3.3);line(x-2.5,y+5.5,x+9,y-8.2,'#148BFF',3.3)}
function stylePage(t) {
 tag('Chữ lớn 22 pt, giữ nguyên sáu lựa chọn.',21,116,350);
 group(()=>{
   box(20,154,350,422,21,'#060609','#FFFFFF16');
   box(30,164,330,402,14,'#1C1C1E');
   for(let i=0;i<6;i++){
     let y=164+67*i,sel=i===2;
     if(i)line(50,y,360,y,'#FFFFFF2F',.5);
     txt(names[i],49,y+33.5,22,fg,1);
     if(sel)check(331,y+33.5);
   }
 });
 txt('Không còn hình minh hoạ và mô tả phụ.',195,604,13.3,soft,0,'center');
}
function grid(t,f) {
 tag('Cận cảnh từng kiểu khi bật vòng nhịp.',21,114,348);
 for(let i=0;i<6;i++){
    let x=20+i%2*180,y=141+Math.floor(i/2)*162;
    box(x,y,170,152,19,'#FFFFFF0D','#FFFFFF17');
    group(()=>{
      C.translate(x+85,y+64);disc(f,1.44,false,i);
    });
    txt(names[i],x+85,y+133,14.4,fg,1,'center');
 }
}
function settings(t) {
 tag('Mở thẳng vào các công tắc và bảng màu.',21,114,348);
 const slide=smooth(t,14.05,16.28);
 box(20,145,350,470,21,'#050507','#FFFFFF22');
 group(()=>{
   rpath(20,145,350,470,21);C.clip();
   C.translate(0,-slide*451);
   let y=168;
   function section(label,rows) {
     txt(label.toUpperCase(),46,y,11.9,'#A9A9B0');y+=16;
     let full=rows.reduce((a,row)=>a+row[1],0);
     box(32,y,326,full,13,'#1C1C1E');
     rows.forEach(([name,h,kind,sel],i)=>{
       if(i)line(47,y,358,y,'#FFFFFF28',.5);
       let lineY=Array.isArray(kind)||kind==='size'?y+20:y+h/2;
       txt(name,47,lineY,Array.isArray(kind)||kind==='size'?14:15.8,fg,0,'left',238);
       if(kind===true)toggle(318,lineY,1);
       else if(kind==='size'){
         txt('12,0 pt',339,lineY,14.4,blue,1,'right');
         let a=y+55;txt('−',59,a,22,blue,1,'center');txt('+',332,a,22,blue,1,'center');
         box(82,a-1.5,226,3,1.5,'#404045');box(82,a-1.5,79,3,1.5,blue);oval(161,a,11.9,white);
       }else if(Array.isArray(kind)){
         let l=298/kind.length;
         box(46,y+36,298,32,8,'#353537');box(47+l*sel,y+37,l-2,30,7,'#68686C');
         kind.forEach((label,k)=>txt(label,46+l*(k+.5),y+52,12.5,fg,sel===k,'center',l-6));
       }else oval(326,lineY,11.8,kind,'#FFFFFF30',.6);
       y+=h;
     });y+=26;
   }
   let [a,b,c]=menu.MusicSpectrum.map(g=>g.rows);
   const tog=x=>[x.title,47,true],pick=(x,i)=>[x.title,76,x.values,i],color=(x,c)=>[x.title,41,c];
   section('Phổ Âm Thanh',[tog(a[0]),pick(a[1],0),color(a[2],white)]);
   section('Màu Thanh Tua',[tog(b[0]),pick(b[1],0),color(b[2],white),color(b[3],'#B9F2F5')]);
   section('Nút Kéo Trên Thanh Tua',[tog(c[0]),pick(c[1],0),color(c[2],white),[c[3].title,82,'size'],tog(c[4]),pick(c[5],1),color(c[8],white)]);
 });
 if(slide>0&&slide<1)box(364,160+245*slide,2.7,194,1.3,'#FFFFFF7A');
}
function status(t,f,idx) {
 let cap=t>=32&&t<39,play=t<40||t>=42,no=t>=46.6&&t<48.55;
 let warn=idx===5?cap:idx===6?!play:no;
 let color=warn?idx===5?'#FF635D':'#FFD496':mint;
 let title=idx===5?(cap?'Đang quay  '+fmt(t-32):t<32?'Trước khi quay':'Đã dừng quay'):idx===6?(play?'Đang phát':'Đã tạm dừng'):(no?'Đang chờ dữ liệu':'Đã nhận tín hiệu');
 oval(25,117,4,color);txt(title,38,117,14.7,color,1);
 if(idx===5)txt('Chuyển bài và kéo tua',368,117,12.4,soft,0,'right');
 moduleView(f,20,147,350);
 if(idx===5){
    small('NHỊP VẼ MỤC TIÊU',21,405,11.6,soft);
    txt(cap?'30':'60',18,456,53,fg,1);
    txt('khung/giây',101,469,16.5,fg,0);
    for(let i=0;i<50;i++){
       let on=!cap||i%2===0,amp=on?16+12*Math.sin(i*.16+4*t)**2:5;
       box(21+i*7,518-amp/2,3,amp,1.5,on?mint:'#FFFFFF20');
    }
    tag('Giảm nhịp phân tích âm thanh và vẽ khi quay.',21,563,346);
    tag('Vòng và hạt giữ tốc độ theo thời gian thực.',21,587,346);
    txt('Đây là mức đặt trong mã. FPS thực tế cần đo trên máy.',21,614,11.5,dim,0,'left',348);
 } else if(idx===6) {
    group(()=>{C.translate(105,495);disc(f,1.94)});
    small(play?'ĐANG PHÁT':'TẠM DỪNG',215,443,11.1,color);
    txt(play?'Vòng theo nhịp':'Vòng nghỉ',214,476,18.3,fg,1,'left',156);
    (play?['Hạt trở lại cùng','tín hiệu âm thanh.']:['Dừng vẽ cột và','phát hạt mới.']).forEach((line,i)=>tag(line,215,515+22*i,155));
 }else{
    let flags=[46.6,47.95,48.55],titles=['Ngắt dữ liệu phổ','Thử kết nối lại','Nhận lại âm thanh'],sub=['Nhạc vẫn phát, cột phổ hạ dần.','Kiểm tra lại kênh đọc dữ liệu.','Vòng và hạt trở lại theo nhạc.'];
    line(36,413,36,570,'#FFFFFF32',1.5);
    line(36,413,36,mix(413,570,lin(t,46.6,48.55)),mint,1.5);
    flags.forEach((v,i)=>{
        let y=414+i*78,on=t>=v,cur=on&&!(t>=flags[i+1]);
        oval(36,y,11,'#101D2E',on?mint:'#506078',1.2);
        if(on)oval(36,y,5,mint);
        txt(titles[i],62,y,17.7,on?fg:dim,1);
        txt(sub[i],62,y+24,13.6,on?soft:dim,0);
        if(cur)oval(36,y,14+3*Math.cos(t*7),null,'#66F0D940',1);
    });
 }
}
function render(j) {
 let f=timeline[j],t=j/60,idx=chapters.findLastIndex(q=>q<=t);
 C.setTransform(S,0,0,S,0,0);frame(t,idx);
 group(()=>{
    let enter=smooth(t,chapters[idx],chapters[idx]+.20);
    if(idx>0 && idx<=4) C.translate(0,(1-enter)*8);
    switch(idx){
      case 0:hero(t,f);break;
      case 1:compare(t,f);break;
      case 2:settings(t);break;
      case 3:stylePage(t);break;
      case 4:grid(t,f);break;
      case 5: case 6: case 7:status(t,f,idx);break;
      case 8:hero(t,f,true);break;
    }
 });
 return screen;
}
if(process.argv[2]==='pipe'){
 for(let i=+process.argv[3];i<+process.argv[4];i++){
   const buf=render(i).data();let sent=0;
   while(sent<buf.length)sent+=fs.writeSync(1,buf,sent,buf.length-sent);
   if(i%300===0)console.error(i,Math.round(process.memoryUsage().rss/1048576))
 }
}else{
 for(let s of process.argv.slice(2)){let c=render(Math.round(+s*60));fs.writeFileSync('check/'+s+'.png',c.toBuffer('image/png'))}
}
