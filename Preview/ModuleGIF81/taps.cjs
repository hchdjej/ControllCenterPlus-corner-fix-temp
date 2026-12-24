// Short, original UI sounds.
module.exports=length=>{
 const hz=48000,a=new Float32Array(hz*length)
 function sound(at,pitch,decay,sweep,volume){
  for(let j=0; j<6*hz*decay;j++){
   let t=j/hz,phase=(pitch*t+sweep*.5*t*t)*Math.PI*2
   a[Math.floor(hz*at)+j]+=volume*Math.sin(phase)*Math.exp(-t/decay)*Math.min(t/.002,1)
  }
 }
 for(let p of [0,.1,.2])sound(.12+p,523.25*2**(p*3.33),.21,0,.055)
 for(let k of [3.9,5.16,6.84,8.26,9.21,9.73,10.25,10.93,16.55,18.57,19.31,20.61,21.24,22.37,23.21,24.3,25.27]){
  sound(k,690,.018,-4700,.14);sound(k+.01,990,.017,80,.045)
 }
 for(let k of [12.3,12.48,12.66,12.84,13.02,13.2,13.38,13.85,14.15,14.42,14.91,15.2,15.48])sound(k,960,.009,0,.045)
 for(let p of [0,1,2,3])sound(26.33+.085*p,[440,659.25,880,987.77][p],.4,0,.058)
 let out=Buffer.alloc(a.length*2);for(let j=0;j<a.length;j++)out.writeInt16LE(Math.round(a[j]*32767),j*2);return out
}
