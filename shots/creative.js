// Header (one idea: the bird is a projector, its song lights up the night) and search results (what the app does, at a glance).
const Q=new URLSearchParams(location.search), D=Q.get('d')||'head', L=Q.get('l')||'en', AR=L==='ar', SRC=Q.get('src')||'head-src.png';
const [W,H]={head:[3840,1646],search:[3840,2560]}[D], st=document.getElementById('stage'); Object.assign(st.style,{width:W+'px',height:H+'px'}); document.documentElement.lang=L;
const px=v=>v+'px', el=(tag,css,html='')=>{const e=document.createElement(tag);Object.assign(e.style,{position:'absolute',boxSizing:'border-box'},css);e.innerHTML=html;st.appendChild(e);return e};
const INK='#121317',IVORY='#F7F1E5',AMBER='#FFB200',NIGHT='#0B0C10';
const canvas=(z=20)=>{ const c=el('canvas',{left:0,top:0,zIndex:z,pointerEvents:'none'}); c.width=W; c.height=H; return c.getContext('2d'); };
const load=u=>new Promise((r,j)=>{const i=new Image();i.onload=()=>r(i);i.onerror=()=>j(u);i.src=u});
let seed=7; const rnd=()=>{ seed=(seed*16807)%2147483647; return seed/2147483647; };
async function header(){
  const img=await load(SRC), c=canvas(1);
  const X=1470,Y=815,R=150, tip=[X+1.52*R,Y], rot=-3;
  // the night without the bird's light
  c.filter='saturate(.45) brightness(.42)'; c.drawImage(img,0,0,W,H); c.filter='none';
  const n=c.createLinearGradient(0,0,0,H); n.addColorStop(0,'rgba(9,13,34,.90)'); n.addColorStop(.45,'rgba(24,38,84,.72)'); n.addColorStop(.78,'rgba(30,46,94,.60)'); n.addColorStop(1,'rgba(10,14,34,.80)'); c.fillStyle=n; c.fillRect(0,0,W,H);
  // the cone, in which the film comes alive
  const cone=(c,a0,a1,x=X+.72*R)=>{ const len=W*1.2, t=a=>[x+len*Math.cos(a),Y+len*Math.sin(a)]; c.beginPath(); c.moveTo(x,Y); c.lineTo(...t(a0)); c.lineTo(...t(a1)); c.closePath(); };
  const A0=-.42,A1=.50, off=document.createElement('canvas'); off.width=W; off.height=H; const o=off.getContext('2d');
  o.filter='blur(7px)'; cone(o,A0,A1); o.fillStyle='#fff'; o.fill(); o.filter='none'; o.globalCompositeOperation='source-in'; o.filter='brightness(1.12) saturate(1.12) contrast(1.04)'; o.drawImage(img,0,0,W,H); o.filter='none'; o.globalCompositeOperation='source-over';
  // near the beak there is only light; the picture forms further out
  o.globalCompositeOperation='destination-in'; const mk=o.createRadialGradient(tip[0],Y,60,tip[0],Y,620); mk.addColorStop(0,'rgba(0,0,0,0)'); mk.addColorStop(.35,'rgba(0,0,0,.35)'); mk.addColorStop(1,'#000'); o.fillStyle=mk; o.fillRect(0,0,W,H); o.globalCompositeOperation='source-over'; c.drawImage(off,0,0);
  c.save(); c.filter='blur(6px)'; cone(c,A0,A1); const w0=c.createRadialGradient(tip[0]-R*.6,Y,0,tip[0]-R*.6,Y,760); w0.addColorStop(0,'rgba(255,205,96,1)'); w0.addColorStop(.22,'rgba(255,190,70,.92)'); w0.addColorStop(.55,'rgba(240,164,60,.40)'); w0.addColorStop(1,'rgba(230,150,60,0)'); c.fillStyle=w0; c.fill(); c.restore();
  // the light itself: strong at the beak, gone where the picture begins
  c.save(); c.globalCompositeOperation='screen'; const g=c.createRadialGradient(tip[0]-R*.3,Y,0,tip[0],Y,1500); g.addColorStop(0,'rgba(255,214,120,1)'); g.addColorStop(.09,'rgba(255,200,88,.82)'); g.addColorStop(.24,'rgba(255,194,96,.34)'); g.addColorStop(.5,'rgba(255,194,96,.08)'); g.addColorStop(1,'rgba(255,190,90,0)');
  c.filter='blur(5px)'; cone(c,A0,A1); c.fillStyle=g; c.fill();
  // rays
  c.filter='blur(9px)'; for(let i=0;i<13;i++){ const a=mix(A0,A1,rnd()), w=.006+rnd()*.02; cone(c,a,a+w); const r=c.createRadialGradient(tip[0],Y,0,tip[0],Y,1900); r.addColorStop(0,'rgba(255,224,150,.30)'); r.addColorStop(1,'rgba(255,224,150,0)'); c.fillStyle=r; c.fill(); }
  // edge glow
  for(const a of [A0,A1]){ c.filter='blur(4px)'; const e=W; const lg=c.createLinearGradient(tip[0],Y,tip[0]+e*Math.cos(a),Y+e*Math.sin(a)); lg.addColorStop(0,'rgba(255,220,140,.9)'); lg.addColorStop(.6,'rgba(255,220,140,.10)'); lg.addColorStop(1,'rgba(255,220,140,0)'); c.strokeStyle=lg; c.lineWidth=5; c.beginPath(); c.moveTo(X+.72*R,Y); c.lineTo(tip[0]+e*Math.cos(a),Y+e*Math.sin(a)); c.stroke(); }
  // dust in the light
  c.filter='none'; for(let i=0;i<520;i++){ const a=mix(A0,A1,rnd()), d=120+1500*Math.pow(rnd(),1.5), s=(.8+rnd()*2.6), k=.75*(1-d/1700); c.fillStyle=`rgba(255,236,190,${k*rnd()})`; c.beginPath(); c.arc(tip[0]+d*Math.cos(a),Y+d*Math.sin(a),s,0,7); c.fill(); }
  c.restore();
  const vg=c.createLinearGradient(0,0,700,0); vg.addColorStop(0,'rgba(9,12,30,.75)'); vg.addColorStop(1,'rgba(9,12,30,0)'); c.fillStyle=vg; c.fillRect(0,0,700,H);
  // the hill the bird stands on
  const feet=Y+3.42*R, h=canvas(5); const hg=h.createLinearGradient(0,feet,0,H); hg.addColorStop(0,'#0c0f1c'); hg.addColorStop(.3,'#090b15'); hg.addColorStop(1,'#06070d'); h.fillStyle=hg; h.beginPath(); h.moveTo(-10,H); h.lineTo(-10,feet+150); h.bezierCurveTo(500,feet+10,900,feet-14,1330,feet); h.bezierCurveTo(1750,feet+18,2060,feet+130,2520,H+10); h.closePath(); h.fill();
  // light of the film on the hill
  h.save(); h.clip(); h.globalCompositeOperation='screen'; const lg=h.createRadialGradient(2050,feet+40,0,2050,feet+40,620); lg.addColorStop(0,'rgba(255,190,90,0)'); lg.addColorStop(1,'rgba(255,190,90,0)'); h.fillStyle=lg; h.fillRect(0,0,W,H); h.restore();
  // a soft halo so the black bird stands out from the night
  const s=canvas(6), hl=s.createRadialGradient(X-.9*R,Y+1.0*R,0,X-.9*R,Y+1.0*R,900); hl.addColorStop(0,'rgba(112,142,205,.55)'); hl.addColorStop(.5,'rgba(80,108,170,.22)'); hl.addColorStop(1,'rgba(60,80,130,0)'); s.globalCompositeOperation='source-over'; s.fillStyle=hl; s.fillRect(0,0,W,feet); 
  const b=canvas(12); b.save(); b.translate(X,Y); b.scale(R,R); b.rotate(rot*Math.PI/180); wholeBird(b,{...DARK,headA:'#2c3040',headB:'#0c0d12',ring:'#FFB200'},{open:.30}); b.restore();
  // its own light on its breast
  const k=canvas(13); k.save(); k.translate(X,Y); k.scale(R,R); k.rotate(rot*Math.PI/180); k.beginPath(); k.moveTo(.93,.36); k.bezierCurveTo(1.25,1.6,.2,3.0,-1.1,2.9); k.strokeStyle=(()=>{const q=k.createLinearGradient(.9,.2,-.2,2.7); q.addColorStop(0,'rgba(255,196,90,.95)'); q.addColorStop(1,'rgba(255,196,90,0)'); return q;})(); k.lineWidth=.045; k.lineCap='round'; k.filter='blur(2px)'; k.stroke(); k.restore();
}
Promise.all(['700','500'].map(w=>document.fonts.load(w+' 60px Alexandria','Aa'))).then(()=>({head:header,search:window.searchArt}[D])()).then(()=>Promise.all([...document.images].map(i=>i.complete?1:new Promise(r=>{i.onload=i.onerror=r})))).then(()=>{window.done=1}).catch(e=>{console.error(e);window.done=1;});
