// One clock, one drawing. The app's Swift code mirrors these numbers.
const clamp=(x,a=0,b=1)=>Math.min(b,Math.max(a,x)), seg=(t,a,b)=>clamp((t-a)/(b-a)), mix=(a,b,k)=>a+(b-a)*k;
const outCubic=x=>1-(1-x)**3, inOut=x=>x<.5?4*x**3:1-((-2*x+2)**3)/2, inCubic=x=>x**3;
const outBack=(x,s=1.7)=>1+(s+1)*(x-1)**3+s*(x-1)**2;
const LIGHT={bg:'#F7F1E5',headA:'#2A2C34',headB:'#0E0F13',rim:'rgba(90,94,108,.55)',pupil:'#0E0F13',word:'#121317',up:'#FFC02A',low:'#F09A00',ring:'#FFB200',mouth:'#7A2413'};
const DARK={bg:'#0B0C10',headA:'#343844',headB:'#171920',rim:'rgba(154,160,180,.75)',pupil:'#08090C',word:'#F7F1E5',up:'#FFC02A',low:'#EE9800',ring:'#FFB200',mouth:'#7A2413'};
// Unit: the head has radius 1 and its middle is 0,0. Beak from .648 to 1.648, half height .5.
function rounded(c,p,r){ c.beginPath(); const n=p.length; c.moveTo((p[n-1][0]+p[0][0])/2,(p[n-1][1]+p[0][1])/2); for(let i=0;i<n;i++) c.arcTo(p[i][0],p[i][1],p[(i+1)%n][0],p[(i+1)%n][1],r); c.closePath(); }
const TRI=[[.648,-.5],[1.648,0],[.648,.5]];
function beak(c,P,open,scale=1){ // open in radians, each half
  for(const s of [-1,1]){ c.save(); c.translate(.648,0); c.rotate(s*open); c.scale(scale,scale); c.translate(-.648,0); c.beginPath(); c.rect(.4,s<0?-1:0,2,1); c.clip(); rounded(c,TRI,.12); c.fillStyle=s<0?P.up:P.low; c.fill(); c.restore(); } }
window.headShape=function(c,P,k=1){ if(k<=0) return; c.save(); c.scale(k,k); const g=c.createRadialGradient(-.3,-.62,0,-.3,-.62,1.75); g.addColorStop(0,P.headA); g.addColorStop(1,P.headB); c.beginPath(); c.arc(0,0,1,0,7); c.fillStyle=g; c.fill(); const l=c.createLinearGradient(0,-1,0,.35); l.addColorStop(0,P.rim); l.addColorStop(1,'rgba(120,120,130,0)'); c.lineWidth=.016; c.strokeStyle=l; c.beginPath(); c.arc(0,0,.992,0,7); c.stroke(); c.restore(); }
function eye(c,P,k=1,lid=1){ if(k<=0) return; c.save(); c.translate(.094,-.277); c.scale(k,k*Math.max(.06,lid)); c.beginPath(); c.arc(0,0,.22,0,7); c.fillStyle=P.ring; c.fill(); c.beginPath(); c.arc(0,0,.138,0,7); c.fillStyle=P.pupil; c.fill(); if(lid>.5){ c.beginPath(); c.arc(.052,-.052,.038,0,7); c.fillStyle='#FFF6DF'; c.fill(); } c.restore(); }
function birdUnused(c,P,{open=0,lid=1}={}){ head(c,P); beak(c,P,open); eye(c,P,1,lid); }
const chirp=(t,a,d=.26)=>Math.sin(Math.PI*seg(t,a,a+d));
function word(c,P,arabic,t,a){ const L=arabic?WORD.arabic:WORD.latin, W=arabic?WORD.aw:WORD.lw, n=L.length; c.save(); c.translate(-W/2,0); c.fillStyle=P.word; L.forEach((d,i)=>{ const k=arabic?n-1-i:i, x=outCubic(seg(t,a+k*.035,a+k*.035+.42)); if(x<=0) return; c.save(); c.globalAlpha=x; c.translate(0,(1-x)*380); c.fill(new Path2D(d)); c.restore(); }); c.restore(); }
// The splash. t in seconds, END is its length.
const END=2.35;
function splash(c,W,H,t,P,arabic=false){
  const R=Math.min(Math.min(W,H)*.205,150), cx=W/2, cy=H*.5-R*.42;
  c.clearRect(0,0,W,H);
  const zoom=seg(t,1.92,END), z=1+inCubic(zoom)*5.2;
  const play=inOut(seg(t,.50,.92)); // 0: a play button in the middle, 1: a beak
  // Middle of the whole mark sits at x = .324; as a play button the triangle itself is centred.
  const shiftX=mix(-.981,-.324,play)*R;
  const ex=cx+shiftX+.094*R, ey=cy-.277*R, end={x:W/2,y:H/2}, zx=mix(ex,end.x,inOut(zoom)), zy=mix(ey,end.y,inOut(zoom));
  c.fillStyle=P.bg; c.fillRect(0,0,W,H);
  c.save(); c.translate(zx,zy); c.scale(z,z); c.translate(-ex,-ey);
  // the press sends out a ring
  const ring=seg(t,.40,.98); if(ring>0&&ring<1){ c.beginPath(); c.arc(cx,cy,R*mix(.5,2.3,outCubic(ring)),0,7); c.lineWidth=R*.09*(1-ring); c.strokeStyle=`rgba(255,178,0,${.75*(1-ring)})`; c.stroke(); }
  c.save(); c.translate(cx+shiftX,cy); c.scale(R,R);
  head(c,P,outBack(seg(t,.52,.98),1.35)*(t>.52));
  const pop=t<.02?0:outBack(seg(t,.02,.34),2.0), press=1-.16*Math.sin(Math.PI*seg(t,.34,.52));
  const open=.24*chirp(t,1.18)+.30*chirp(t,1.46,.34);
  if(pop>0){ c.save(); c.translate(.981,0); c.scale(pop*press,pop*press); c.translate(-.981,0); beak(c,P,open); c.restore(); }
  const blink=1-Math.sin(Math.PI*seg(t,1.06,1.18)); eye(c,P,outBack(seg(t,.80,1.04),2.2)*(t>.80),blink);
  // the song
  for(const [a,n] of [[1.22,2],[1.50,3]]) for(let i=0;i<n;i++){ const k=seg(t,a+i*.07,a+i*.07+.52); if(k<=0||k>=1) continue; c.beginPath(); c.arc(1.62,0,mix(.22,.95,outCubic(k)),-.62,.62); c.lineWidth=.075*(1-k*.5); c.lineCap='round'; c.strokeStyle=`rgba(255,178,0,${Math.sin(Math.PI*k)*.95})`; c.stroke(); }
  c.restore();
  const s=R*1.02/WORD.u*(arabic?.95:1); c.save(); c.translate(cx,cy+R*2.02); c.scale(s,s); word(c,P,arabic,t,1.10); c.restore();
  c.restore();
  // the pupil opens onto the app
  const iris=seg(t,2.06,END); if(iris>0){ c.save(); c.globalCompositeOperation='destination-out'; c.beginPath(); c.arc(zx,zy,mix(.10*R*z,Math.hypot(W,H)*.56,inCubic(iris)),0,7); c.fill(); c.restore(); }
}
