// Portrait interaction study. Reads the released page titles and the original animated symbols.
const {createCanvas,GlobalFonts}=require('@napi-rs/canvas'),{art,names}=require('./art.cjs')
const schema=require('../../Prefs/Resources/Settings.json')
const fs=require('fs'),cp=require('child_process'),{once}=require('events')
for(let file of ['400Regular','700Bold'])GlobalFonts.registerFromPath('/usr/share/fonts/truetype/artifacts/inter/Inter_'+file+'.ttf','Inter')
const ratio=2.5,w=432,h=864,canvas=createCanvas(w*ratio,h*ratio),g=canvas.getContext('2d')
let t=0,seconds=32,fps=30
const off='#36363a',gray='#a7a7b1',card='#1c1c1e',ink='#f8f9ff',blue='#259aff',green='#32d771',pink='#ffb2c6'
const clamp=x=>Math.min(1,Math.max(0,x)),ease=x=>.5-.5*Math.cos(Math.PI*clamp(x)),go=(at,du=.32)=>ease((t-at)/du)
function box(x,y,W,H,r,c,b){g.beginPath();g.roundRect(x,y,W,H,r);g.fillStyle=c;g.fill();if(b){g.strokeStyle=b;g.lineWidth=.8;g.stroke()}}
function clip(x,y,W,H,r=0){g.beginPath();g.roundRect(x,y,W,H,r);g.clip()}
function dot(x,y,r,c){g.beginPath();g.arc(x,y,r,0,Math.PI*2);g.fillStyle=c;g.fill()}
function text(s,x,y,size=16,c=ink,bold=false,align='left',limit=398){
 g.textBaseline='middle';g.textAlign=align;g.font=(bold?'700 ':'400 ')+size+'px Inter';g.fillStyle=c;g.fillText(s,x,y,limit)
}
function center(s,y,size,c,b){text(s,216,y,size,c,b,'center')}
function line(a,b,c,d,col,width=1){g.beginPath();g.moveTo(a,b);g.lineTo(c,d);g.lineWidth=width;g.strokeStyle=col;g.stroke()}
function arrow(x,y,r=5,c=gray,left=false){let d=left?1:-1;line(x+d*r,y-r,x,y,c,r*.34);line(x,y,x+d*r,y+r,c,r*.34)}
function tick(x,y,c=blue){line(x-6,y,x-2,y+5,c,2.3);line(x-2,y+5,x+7,y-7,c,2.3)}
function icon(i,x,y,D,time=t){g.save();g.translate(x-D/2,y-D/2);g.scale(D/120,D/120);art(g,i,Math.floor(time*20)%40/40);g.restore()}
function sw(x,y,p){box(x-25,y-15.5,50,31,16,off);g.save();g.globalAlpha*=p;box(x-25,y-15.5,50,31,16,green);g.restore();dot(x-9.5+19*p,y,13.5,'#fff')}
function touch(x,y,at,d=.5){let k=(t-at)/d;if(k<0||k>=1)return;g.save();g.globalAlpha*=Math.sin(Math.PI*k);dot(x,y,15,'#90cfff65');g.beginPath();g.arc(x,y,13+17*k,0,Math.PI*2);g.strokeStyle='#bde7ff';g.lineWidth=1.6;g.stroke();g.restore()}
function fog(x,y,r,col){let f=g.createRadialGradient(x,y,0,x,y,r);f.addColorStop(0,col);f.addColorStop(1,col.slice(0,7)+'00');g.fillStyle=f;g.fillRect(x-r,y-r,r*2,r*2)}
function sky(){
 box(0,0,w,h,0,'#090b20')
 fog(42+45*Math.sin(.7*t),239,330,'#4845dedb');fog(384,380+45*Math.cos(t*.5),290,'#d949a06b')
 fog(100,709,300,'#0584af94');fog(395,12,245,'#009e8990')
}
function header(name,action=''){
 box(0,43,w,56,0,'#121214');arrow(18,71,8,blue,true);center(name,71,17,ink,true)
 if(action)text(action,413,71,16,blue,true,'right');line(0,99,w,99,'#303034',.55)
}
function intro(){
 sky()
 center('GIF GIF GIF',192,59,ink,true);center('Thêm GIF Vào Trung Tâm Điều Khiển',248,18,'#dce1ff')
 let idx=[0,3,2,6,7,8,1,4,5]
 for(let j=0;j<9;j++){
  let x=104+(j%3)*112,y=350+Math.floor(j/3)*110
  const a=go(.035*j-.2,.48)
  g.save();g.translate(x,y+13*(1-a)+2*Math.sin(t*3+j));g.scale(.7+.3*a,.7+.3*a)
  box(-48,-48,96,96,26,'#0e122ecc','#ffffff42')
  icon(idx[j],0,0,67)
  g.restore()
 }
 center('4 công tắc    ·    9 vị trí',693,18,'#e3ecff',true)
}
function root(){
 box(0,0,w,h,0,'#000');g.save();g.translate(0,-130*go(2.62,.61))
 center('ControllCenter Plus',105,32,pink,true);text('BẬT HOẶC TẮT TINH CHỈNH',33,164,12,gray)
 box(17,181,398,65,15,card);text('Trung Tâm Điều Khiển',33,204,16);text('Bật Để Các Chức Năng Hoạt Động',33,226,12,gray);sw(374,214,1)
 text('CHỨC NĂNG',33,281,12,gray);box(17,299,398,585,15,card)
 schema.Root[1].rows.forEach((r,i)=>{
  let y=299+65*i
  if(r.key==='ModuleGIF'){g.save();clip(17,299,398,585,15);g.globalAlpha=go(3.12)*(.6+.2*Math.cos(t*5));box(17,y,398,65,0,'#154371');g.restore()}
  if(i)line(33,y,414,y,'#37373b',.6)
  text(r.title,33,y+23,16,ink,false,'left',342);text(r.note,33,y+44,12.5,gray,false,'left',342);arrow(397,y+32)
 });touch(250,851,3.7);g.restore()
}
function settings(last=false){
 box(0,0,w,h,0,'#000')
 let y=117
 let vals=last?[1,go(23.25),go(24.3),go(25.3)]:[go(5.18),0,0,0]
 const scroll=last?126*go(23.6,.6)+52*go(25.49,.35):0
 g.save();clip(0,98,w,664);g.translate(0,-scroll)
 for(let j=0;j<4;j++){
  let r=schema.ModuleGIF[j].rows[0],p=vals[j],height=57+55*r.children.length*p
  box(17,y,398,height,15,card)
  text(r.title,33,y+28,16.5);sw(374,y+28,p)
  if(last&&j)touch(374,y+28,[0,23.04,24.12,25.09][j])
  if(!j&&!last)touch(374,y+28,4.98)
  g.save();clip(17,y+54,398,height-54)
  for(let n=0;n<r.children.length;n++){
   let child=r.children[n],Y=y+57+n*55
   line(33,Y,414,Y,'#3c3c41',.6);text(child.title,33,Y+18,15.8);arrow(397,Y+27)
   text(last?(child.slot===3?'Wi-Fi đêm':names[child.slot]):'Chọn GIF',33,Y+38,12.3,gray)
   if(child.slot===3&&!last)touch(216,Y+27,6.63)
  }
  g.restore();y+=height+15
  if(j===0){text('Chọn từng ô để đặt GIF riêng. Các ô đang ẩn sẽ hiện',30,y+3,12.7,gray);text('GIF khi mở rộng Kết nối.',30,y+21,12.7,gray);y+=48}
 }
 g.restore();header('GIF GIF GIF','Nhập')
}
function album(){
 let p=go(8.32,.4)-go(11.08,.38)
 if(!p)return
 g.save();box(0,43,w,720,0,'rgba(0,0,0,'+(.7*p)+')');g.translate(0,(1-p)*690)
 box(0,97,w,800,20,'#18181b');box(192,104,48,5,3,'#525259')
 text('Huỷ',18,142,16,blue);center('Ảnh',142,17,ink,true);text('Thêm',414,142,16,t>9.4?blue:gray,true,'right')
 box(15,172,402,36,10,'#303035');text('Tìm kiếm',31,190,14,gray)
 const order=[0,2,7,3,6,8,4,1,5]
 for(let j=0;j<9;j++){
  let X=(j%3)*145,Y=228+Math.floor(j/3)*145
  box(X,Y,142,142,0,'#292a30');icon(order[j],X+71,Y+71,94,0)
  if([3,6,7].includes(order[j])){
   let rank=[3,6,7].indexOf(order[j])
   let a=9.02+rank*.52
   if(t>a+.18){box(X,Y,142,142,0,'#2487ff27');dot(X+122,Y+121,13,blue);text(''+(rank+1),X+122,Y+121,14,ink,true,'center')}
   touch(X+71,Y+71,a)
  }
 }
 touch(391,143,10.73);g.restore()
}
function dialog(del){
 let p=del?go(21.32,.19)-go(22.5,.18):go(16.6,.2)-go(18.64,.2)
 if(!p)return
 g.save();g.globalAlpha*=p;box(0,43,w,722,0,'#000000a1');g.translate(216,del?416:332);g.scale(.91+.09*p,.91+.09*p)
 box(-152,-84,304,168,16,'#2b2b30','#ffffff17')
 text(del?'Xoá GIF?':'Đổi tên GIF',0,-57,17,ink,true,'center')
 if(del){
  let lines=['Gỡ GIF khỏi 1 ô đang dùng và xoá','khỏi thư viện của tweak. Ảnh gốc','trong album được giữ nguyên.']
  lines.forEach((s,i)=>text(s,0,-28+18*i,13.6,'#ebebed',false,'center'))
 }else{
  box(-132,-17,264,35,7,'#1c1c20','#ffffff35')
  let s=t<17.15?'Aurora':'Wi-Fi đêm'.slice(0,Math.ceil(go(17.15,.96)*9))
  text(s+'│',-121,1,15)
 }
 line(-152,37,152,37,'#555559',.6);line(0,37,0,84,'#555559',.6)
 text('Huỷ',-76,60,16,blue,del,'center');text(del?'Xoá':'Lưu',76,60,16,del?'#ff5e53':blue,true,'center')
 touch(del?-76:76,60,del?22.17:18.37)
 g.restore()
}
function editor(){
 box(0,0,w,h,0,'#000');header('Wi-Fi','Nhập');touch(392,71,8.02)
 text('Xem trực tiếp',19,128,17,ink,true);box(17,151,398,148,16,card)
 const imported=t>11.24,scale=100+44*go(12.25,1.2),X=-4*go(13.76,.78),Y=-3*go(14.84,.75)
 function preview(cx,cy,D){
  g.save();dot(cx,cy,D/2,'#0a84ff');g.clip()
  if(imported)icon(3,cx+X*D/54,cy+Y*D/54,D*.62*scale/100)
  else{for(let j=1;j<4;j++){g.beginPath();g.arc(cx,cy+19,12*j,3.97,5.45);g.strokeStyle='#fff';g.lineWidth=7;g.stroke()}dot(cx,cy+19,4,'#fff')}
  g.restore()
 }
 preview(216,225,121)
 text('Vị trí và kích thước',19,330,17,ink,true);box(334,313,81,34,11,'#062343');text('Đặt lại',375,330,15,blue,false,'center')
 box(17,358,398,204,17,card)
 for(let i=0;i<3;i++){
  let y=379+i*65,V=[scale,X,Y][i],x=39+354*(i?(V+64)/128:(V-25)/375)
  text(['Kích thước GIF','Trái / Phải','Lên / Xuống'][i],33,y,15)
  text(Math.round(V)+(i?' pt':'%'),398,y,15,ink,false,'right')
  line(39,y+28,393,y+28,'#414147',4);line(39,y+28,x,y+28,imported?blue:'#545456',4)
  dot(x,y+28,13.6,imported?'white':'#85858a');touch(x,y+28,[12.1,13.62,14.71][i],i?1.13:1.54)
 }
 if(imported){
  box(17,578,398,160,16,card)
  for(let i=0;i<3;i++){let j=[7,6,3][i],y=605+53*i
   if(i)line(103,y-26,415,y-26,'#3c3c40',.55)
   icon(j,61,y,46,0);text(i==2&&t>18.64?'Wi-Fi đêm':names[j],106,y,16);if(i==2)tick(388,y)
  }
 }else{
  box(17,578,398,55,14,card);text('Dùng biểu tượng gốc',38,605,16);tick(388,605)
  text('Chạm Nhập ở góc trên bên phải để chọn GIF động từ Ảnh.',23,657,12.5,gray,false,'left',384)
 }
 box(0,738,w,48,0,'#151517');line(0,738,w,738,'#3c3c41',.6)
 text('Xem trước',17,761,16,imported?blue:gray);center('Đổi tên',761,16,imported?blue:gray)
 text('Xoá',414,761,16,imported?'#ff5048':gray,false,'right')
 touch(216,760,16.31);touch(62,760,19.09);touch(395,760,21.04)
 dialog(false);dialog(true)
 let big=go(19.36,.28)-go(20.71,.28)
 if(big){g.save();g.translate((1-big)*432,0);box(0,43,w,743,0,card);header('Wi-Fi');preview(216,423,388);touch(20,72,20.41);g.restore()}
 album()
}
function result(){
 sky()
 text('Trung tâm điều khiển',24,122,28,ink,true);text('Bố cục tách ô  •  2 × 1',25,158,15,'#ebebff')
 if(t>=28.65) {box(278,143,129,30,15,'#76183b');dot(294,158,5,'#ff6a84');text('Đang quay',307,158,14,ink,true)}

 const order=[0,1,2,3,4,5],title=['Máy bay','Di động','Bluetooth','Wi-Fi','AirDrop','Điểm phát']
 for(let i=0;i<6;i++){
  let x=21+i%2*201,y=201+Math.floor(i/2)*101
  box(x,y,189,88,23,'#121426ce','#ffffff19');dot(x+43,y+44,31,'#ffffff20')
  icon(order[i],x+43+(i===3?-4.6:0),y+44+(i===3?-3.45:0),i===3?62:44)
  text(title[i],x+81,y+34,15,ink,true,'left',97);text(['Đã tắt','Đã bật','Đã bật','Nhà','Danh bạ','Đã tắt'][i],x+81,y+55,13,'#b8becf')
  if(i>0&&i<5)dot(x+170,y+68,3.5,i===1?green:blue)
 }
 for(let i=0;i<2;i++){
  let x=21+i*100,y=504,k=i? .48+.3*go(27.1,1.25):.69-.3*go(28.85,1.15)
  g.save();box(x,y,88,188,25,'#121428ca','#ffffff19');clip(x,y,88,188,25)
  box(x,y+188*(1-k),88,188,0,'#eef1ff');box(x+14,y+20,60,30,15,'#1f2441d9');text(Math.round(100*k)+'%',x+44,y+35,15,ink,true,'center')
  icon(i?6:7,x+44,y+146,48);touch(x+44,y+188*(1-k),i?27:28.7,1.55);g.restore()
 }
 box(222,504,189,88,23,'#111427dd','#ffffff19');icon(8,316,548,54)
 box(222,604,189,88,23,'#151429d0','#ffffff19')
 dot(256,648,17,'#e4e7fc');dot(263,643,15,'#201f3c');text('Tập trung',286,648,16,ink,true)
}
const captions=[
 [0,'GIF GIF GIF','Chọn một ảnh động riêng cho từng ô.'],
 [2.4,'Mở GIF GIF GIF','Cuộn đến cuối danh sách Chức Năng.'],
 [4.18,'Bật GIF Connectivity','Chọn một trong sáu ô, ví dụ Wi-Fi.'],
 [7.32,'Nhập từ Ảnh','Chọn một hoặc nhiều GIF động trong album.'],
 [11.49,'Xem trực tiếp','Kéo để chỉnh kích thước và vị trí của GIF.'],
 [16.02,'Đổi tên','Tên mới chỉ dùng trong thư viện của tweak.'],
 [18.96,'Xem trước','Chạm để phóng lớn ô đang chỉnh.'],
 [21,'Xoá có xác nhận','Ảnh gốc trong album vẫn được giữ lại.'],
 [22.86,'Bật ba công tắc còn lại','Chọn GIF riêng cho từng thanh và đèn pin.'],
 [26.3,'Chín vị trí sau khi gán GIF','Kéo để chỉnh âm lượng trên ô có GIF.'],
 [28.65,'Mô phỏng khi quay màn hình','GIF mẫu giữ chu kỳ 2 giây khi chỉnh độ sáng.']]
function draw(time){
 t=time;g.resetTransform();g.scale(ratio,ratio);g.lineJoin=g.lineCap='round'
 let screens=[intro,root,()=>settings(false),editor,()=>settings(true),result],at=[0,2.2,4,6.96,22.75,26.06],page=0
 while(page<5&&t>=at[page+1])page++
 let p=page?go(at[page],.36):1
 g.save();clip(0,43,w,743)
 if(p<1){g.save();g.translate(-p*96,0);screens[page-1]();g.restore();box(0,43,w,743,0,'rgba(0,0,0,'+.32*p+')')}
 g.save();g.translate((1-p)*432,0);screens[page]();g.restore();g.restore()
 box(0,0,432,43,0,'#0c0d12')
 text('ControllCenter Plus',18,22,13,ink,true);text('1.2.6-82',157,22,12,gray)
 box(320,9,94,25,12,'#18314a');text('MÔ PHỎNG',367,21,11,'#94d7ff',true,'center')
 let k=captions.filter(q=>q[0]<=t).at(-1)
 box(0,786,432,78,0,'#0c0d12');box(0,786,w,2,0,'#30313b');box(0,786,w*t/seconds,2,0,'#62d6ff')
 text(k[1],18,811,17,ink,true);text(k[2],18,837,14,'#bbbfcc',false,'left',395)
}
async function main(){
 if(process.argv[2]==='proof'){
  const sheet=createCanvas(4*270,3*540),s=sheet.getContext('2d')
  ;[1,3.58,6.3,7.94,10.65,13.5,16,18.1,20,22,25.9,28.5].forEach((t,i)=>{draw(t);s.drawImage(canvas,i%4*270,Math.floor(i/4)*540,270,540)})
  fs.writeFileSync(process.argv[3],sheet.toBuffer('image/png'));return
 }
 const sound=require('./taps.cjs')(seconds)
 const ff=cp.spawn('ffmpeg',['-v','error','-y','-f','rawvideo','-pix_fmt','rgba','-s',canvas.width+'x'+canvas.height,'-r',''+fps,'-i','pipe:0','-f','s16le','-ar','48000','-ac','1','-i','pipe:3','-c:a','aac','-b:a','96k','-vcodec','libx264','-pix_fmt','yuv420p','-crf','16','-preset','veryfast','-threads','5','-movflags','+faststart',process.argv[2]],{stdio:['pipe','inherit','inherit','pipe']})
 ff.stdio[3].end(sound)
 for(let n=0;n<fps*seconds;n++){draw(n/fps);if(!ff.stdin.write(canvas.data()))await once(ff.stdin,'drain')}
 ff.stdin.end();let [ret]=await once(ff,'exit');process.exitCode=ret
}
main()
