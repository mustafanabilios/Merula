// "First Song": the short film that comes with the app. 1280 x 720, 24 pictures a second.
const W=1280,H=720,LEN=40;
const lerpC=(a,b,k)=>{const p=h=>[1,3,5].map(i=>parseInt(h.slice(i,i+2),16));const x=p(a),y=p(b);return `rgb(${x.map((v,i)=>Math.round(mix(v,y[i],k))).join(',')})`};
const rnd=s=>{let x=Math.sin(s*127.1+311.7)*43758.5453;return x-Math.floor(x)};
function skyC(c,k,h=H){ // k: 0 sunset, 1 night
  const g=c.createLinearGradient(0,0,0,h); g.addColorStop(0,lerpC('#2B2A4A','#05060C',k)); g.addColorStop(.42,lerpC('#8C4A5C','#0D1020',k)); g.addColorStop(.72,lerpC('#F08A4B','#1A1A30',k)); g.addColorStop(1,lerpC('#FFC46B','#2A2138',k)); c.fillStyle=g; c.fillRect(-200,-200,W+400,h+400); }
function stars(c,a){ if(a<=0) return; for(let i=0;i<120;i++){ c.globalAlpha=a*(.3+.7*rnd(i+9)); c.fillStyle='#F7F1E5'; c.beginPath(); c.arc(rnd(i)*W,rnd(i+400)*H*.6,.7+rnd(i+800)*1.3,0,7); c.fill(); } c.globalAlpha=1; }
function city(c,k,lit,seed,base,scale,col,win,dx=0){ // rooftops with windows that light up
  let x=-80+dx; let i=0; while(x<W+120){ const w=(60+rnd(seed+i)*90)*scale, h=(90+rnd(seed+i+50)*230)*scale; c.fillStyle=col; c.fillRect(x,base-h,w+1,h+400);
    if(rnd(seed+i+70)>.6){ c.fillRect(x+w*.4,base-h-26*scale,3*scale,28*scale); }
    if(win){ const cw=15*scale, ch=21*scale; for(let wx=x+12*scale;wx<x+w-14*scale;wx+=cw+10*scale) for(let wy=base-h+16*scale;wy<base+60;wy+=ch+14*scale){ const r=rnd(Math.round(wx-dx)*3.1+Math.round(wy)*7.7+seed); if(r<lit*.72){ const on=clamp((lit*.72-r)*14); c.globalAlpha=on*(.65+.35*rnd(r*999)); c.fillStyle=r*1000%1>.25?'#FFC45C':'#F7E3B8'; c.fillRect(wx,wy,cw,ch); c.globalAlpha=1; } } }
    x+=w+(rnd(seed+i+20)>.7?14*scale:0); i++; } }
function wholeBird(c,P,{open=0,lid=1,bob=0,wing=0,flying=0,tail=0}={}){ // side view, head of radius 1 at 0,0
  c.save(); c.translate(0,bob); const g=c.createLinearGradient(0,-1,-1.5,3); g.addColorStop(0,P.headA); g.addColorStop(1,P.headB);
  if(!flying){ c.strokeStyle='#F09A00'; c.lineWidth=.14; c.lineCap='round'; for(const x of [-1.25,-.75]){ c.beginPath(); c.moveTo(x,2.6); c.lineTo(x+.05,3.45-bob); c.stroke(); } }
  c.fillStyle=g; c.save(); flying?c.translate(-2.95,1.0):c.translate(-2.35,1.75); c.rotate((flying?.06:.52)+tail); c.beginPath(); c.moveTo(.6,-.55); c.quadraticCurveTo(-1.4,-.42,-2.75,-.30); c.quadraticCurveTo(-3.0,.0,-2.75,.26); c.quadraticCurveTo(-1.2,.5,.6,.62); c.fill(); c.restore();
  c.beginPath(); if(flying){ c.ellipse(-1.55,.75,2.05,1.05,.18,0,7); } else { c.moveTo(.93,.36); c.bezierCurveTo(1.25,1.6,.2,3.0,-1.1,2.9); c.bezierCurveTo(-2.5,2.8,-3.35,2.2,-3.1,1.55); c.bezierCurveTo(-2.6,.9,-1.5,.4,-.92,-.4); } c.fill();
  if(flying){ for(const [s,a] of [[-1,.9],[1,1]]){ c.save(); c.translate(-1.4,.35); c.globalAlpha=a; c.scale(1,-Math.cos(wing)*(s<0?.82:1)); c.beginPath(); c.moveTo(.85,0); c.quadraticCurveTo(.5,2.6,-1.5,4.1); c.quadraticCurveTo(-1.9,4.0,-1.7,3.4); c.quadraticCurveTo(-1.5,1.4,-1.35,0); c.closePath(); c.fillStyle=s<0?P.headA:P.headB; c.fill(); c.restore(); } }
  else { c.beginPath(); c.moveTo(-.55,1.15); c.bezierCurveTo(-.4,2.3,-1.7,2.6,-3.0,2.05); c.bezierCurveTo(-2.3,1.9,-1.4,1.3,-.55,1.15); c.fillStyle='rgba(150,156,176,.16)'; c.fill(); }
  c.restore(); c.save(); c.translate(0,bob); bird(c,P,{open,lid}); c.restore(); }
function song(c,t,times){ for(const a of times) for(let i=0;i<3;i++){ const k=seg(t,a+i*.09,a+i*.09+.7); if(k<=0||k>=1) continue; c.beginPath(); c.arc(1.62,0,mix(.22,1.3,outCubic(k)),-.62,.62); c.lineWidth=.08*(1-k*.5); c.lineCap='round'; c.strokeStyle=`rgba(255,178,0,${Math.sin(Math.PI*k)*.95})`; c.stroke(); } }
const SING1=[11.2,11.9,12.9,13.4,14.3], SING2=[31.6,32.2,33.1], opens=(t,L)=>L.reduce((s,a)=>s+.34*chirp(t,a,.42),0);
function wire(c,y,sag,col){ c.strokeStyle=col; c.lineWidth=4; c.beginPath(); c.moveTo(-40,y-sag); c.quadraticCurveTo(W/2,y+sag,W+40,y-sag); c.stroke(); }
function ken(c,img,k,z0,z1,x0,x1){ const z=mix(z0,z1,k),w=W*z,h=H*z; c.drawImage(img,(W-w)/2+mix(x0,x1,k),(H-h)/2,w,h); }
function flyer(c,x,y,s,t){ c.save(); c.translate(x,y+Math.sin(t*5)*6); c.scale(s,s); c.rotate(-.06); wholeBird(c,DARK,{flying:1,wing:t*9.5}); c.restore(); }
const SHOTS=[['caravan',17,3.1],['tide',20.1,3.1],['harbour',23.2,3.1],['north',26.3,3.2]];
function frame(c,t,img){
  c.setTransform(1,0,0,1,0,0); c.globalAlpha=1; c.clearRect(0,0,W,H);
  if(t<9.6){ // evening: the bird comes home
    const k=seg(t,0,9.6), push=1+.07*inOut(k), night=mix(0,.35,k); c.save(); c.translate(W/2,H*.6); c.scale(push,push); c.translate(-W/2,-H*.6); skyC(c,night);
    const sy=mix(415,505,k); let g=c.createRadialGradient(880,sy,20,880,sy,420); g.addColorStop(0,'rgba(255,220,150,.75)'); g.addColorStop(1,'rgba(255,160,80,0)'); c.fillStyle=g; c.fillRect(0,0,W,H); c.fillStyle='#FFF0CF'; c.beginPath(); c.arc(880,sy,92,0,7); c.fill();
    city(c,0,0,3,600,.75,lerpC('#7A3F55','#241F38',night),false,-20*k); city(c,0,mix(0,.10,k),40,690,1,lerpC('#3A2238','#100F1C',night),true,-46*k); wire(c,398,16,'#120E18');
    const land=5.0; if(t<land){ const q=inOut(seg(t,1.4,land)), x=mix(-160,470,q), y=mix(110,296,q)-Math.sin(Math.PI*q)*60; flyer(c,x,y,30,t); }
    else { const b=Math.exp(-(t-land)*4)*Math.sin((t-land)*16)*.35; c.save(); c.translate(470,306); c.scale(30,30); wholeBird(c,LIGHT,{bob:b,tail:-b*.4,lid:1-chirp(t,6.9,.16)}); c.restore(); }
    c.restore();
  } else if(t<17){ // it sings, and the windows answer
    const k=seg(t,9.6,17), night=mix(.4,.9,k), lit=mix(.06,.95,inOut(seg(t,11,16))); c.save(); const z=mix(1.03,1.12,k); c.translate(W/2,H/2); c.scale(z,z); c.translate(-W/2,-H/2); skyC(c,night); stars(c,seg(t,11,16)*.8); city(c,0,lit,40,740,1.5,lerpC('#3A2238','#0C0C16',night),true,-30*k); c.fillStyle='rgba(8,8,16,.18)'; c.fillRect(0,0,W,H);
    c.save(); c.translate(430,300); c.scale(158,158); wholeBird(c,DARK,{open:opens(t,SING1),lid:1-chirp(t,10.4,.16),bob:-.05*opens(t,SING1)}); song(c,t,SING1); c.restore(); wire(c,860,16,'#0A0A12'); c.restore();
  } else if(t<29.5){ // stories, near and far
    c.fillStyle='#000'; c.fillRect(0,0,W,H); SHOTS.forEach(([n,a,d],i)=>{ const x=seg(t,a-(i?.5:0),a+.0); if(t<a-.5||t>a+d) return; c.globalAlpha=i?x:1; ken(c,img[n],seg(t,a-.5,a+d),1.04,1.16,i%2?18:-18,i%2?-18:18); c.globalAlpha=1; });
    const q=seg(t,18.6,28.8); if(q>0&&q<1) flyer(c,mix(-160,W+200,(q*1.5)%1),mix(210,150,q)+Math.sin(q*9)*50,17,t);
  } else { // night: back on the wire, and the beak was a play button all along
    const k=seg(t,29.5,40); skyC(c,1); stars(c,1); const mx=905,my=205; let g=c.createRadialGradient(mx,my,40,mx,my,330); g.addColorStop(0,'rgba(247,227,184,.35)'); g.addColorStop(1,'rgba(247,227,184,0)'); c.fillStyle=g; c.fillRect(0,0,W,H); c.fillStyle='#F7E8C8'; c.beginPath(); c.arc(mx,my,78,0,7); c.fill(); c.fillStyle='rgba(190,165,120,.28)'; for(const [a,b,r] of [[-26,-18,16],[20,14,22],[-8,34,11],[34,-26,9]]){ c.beginPath(); c.arc(mx+a,my+b,r,0,7); c.fill(); }
    city(c,0,.55,3,640,.75,'#0D0D18',true,-12*k); city(c,0,.85,40,720,1,'#090910',true,-24*k); const out=inOut(seg(t,34.6,36)); wire(c,420,16,`rgba(4,4,8,${1-out})`);
    c.fillStyle=`rgba(11,12,16,${out})`; c.fillRect(0,0,W,H);
    const R=mix(30,118,out), x=mix(470,W/2-.324*118,out), y=mix(328,292,out);
    c.save(); c.translate(x,y); c.scale(R,R); if(out<1){ c.save(); c.globalAlpha=1-out; wholeBird(c,DARK,{open:opens(t,SING2)}); c.restore(); song(c,t,SING2); }
    c.globalAlpha=1; bird(c,DARK,{open:opens(t,SING2)+.30*chirp(t,36.9,.36),lid:1-chirp(t,36.2,.16)-chirp(t,38.6,.16)}); if(t>36.8) song(c,t,[36.95]); c.restore();
    const s=118/1000*1.05; c.save(); c.translate(W/2,292+118*2.02); c.scale(s,s); word(c,DARK,false,t,36.6); c.restore();
  }
  // soft edges, and a breath of black at both ends
  const v=c.createRadialGradient(W/2,H/2,H*.55,W/2,H/2,H*1.05); v.addColorStop(0,'rgba(0,0,0,0)'); v.addColorStop(1,'rgba(0,0,0,.38)'); c.fillStyle=v; c.fillRect(0,0,W,H);
  const cut=Math.max(1-seg(t,0,.9),seg(t,39.2,40),chirp(t,9.35,.5)**3,chirp(t,16.75,.5)**3,chirp(t,29.25,.5)**3); if(cut>0){ c.fillStyle=`rgba(0,0,0,${cut})`; c.fillRect(0,0,W,H); }
}
