// Pictures for the App Store page. Every one shows a real screen of the app; the bird does the talking.
const Q=new URLSearchParams(location.search), D=Q.get('d')||'iphone', L=Q.get('l')||'en', N=+(Q.get('n')||1), AR=L==='ar';
const SIZE={iphone:[1206,2622],ipad:[2064,2752],duoin:[2007,2853],duoout:[1398,2034],site:[1280,960],og:[1200,630]}[D], [W,H]=SIZE, U=W/1206, PAD=D!=='iphone';
const RAW=n=>`raw/${D}-${L}-${n}.jpg`;
const st=document.getElementById('stage'); Object.assign(st.style,{width:W+'px',height:H+'px'}); document.documentElement.lang=L;
const el=(tag,css,html='')=>{const e=document.createElement(tag);Object.assign(e.style,{position:'absolute',boxSizing:'border-box'},css);e.innerHTML=html;st.appendChild(e);return e};
const px=v=>v+'px';
const INK='#121317',IVORY='#F7F1E5',AMBER='#FFB200',NIGHT='#0B0C10';
function bg(c){ st.style.background=c; }
// Headline, with a smaller line under it.
function head(lines,color,{size=PAD?172:150,top=(PAD?150:190)-(AR?(PAD?30:48):0),sub='',subColor=color,align='center',x=0,w=W}={}){
  const s=size*(PAD?1:1)*(AR?.94:1), e=el('div',{left:px(x),width:px(w),top:px(top),textAlign:align,color,direction:AR?'rtl':'ltr',padding:`0 ${PAD?120:70}px`,zIndex:30});
  e.innerHTML=lines.map(l=>`<div style="font:700 ${s}px/${AR?1.34:1.08} Alexandria;letter-spacing:${AR?0:-.045}em;white-space:nowrap">${l}</div>`).join('')+(sub?`<div style="font:500 ${s*.36}px/1.45 Alexandria;color:${subColor};margin-top:${s*.24}px;letter-spacing:${AR?0:-.015}em">${sub}</div>`:''); 
  const limit=w-(PAD?240:140); for(const d of e.children){ const r=document.createRange(); r.selectNodeContents(d); const q=r.getBoundingClientRect().width; if(q>limit&&d.style.whiteSpace==='nowrap'){ for(const k of e.children) if(k.style.whiteSpace==='nowrap') k.dataset.k=Math.min(+(k.dataset.k||1),limit/q); } }
  const k=Math.min(1,...[...e.children].map(d=>+(d.dataset.k||1))); if(k<1) for(const d of e.children) if(d.style.whiteSpace==='nowrap') d.style.fontSize=px(s*k); return e; }
// A plain phone or tablet around a real screen. `w` is the outer width as it lies.
function device(img,{x,y,w,wide=false,rot=0,z=10,ratio,kind=D,shadow=1,origin='center'}){
  const tablet=kind==='ipad', duo=kind.startsWith('duo'); ratio=ratio||{iphone:2622/1206,ipad:2752/2064,duoin:2853/2007,duoout:2034/1398}[kind]; const b=w*(wide?(tablet?.020:duo?.017:.0125):(tablet?.028:duo?.024:.028)), iw=w-2*b, ih=wide?iw/ratio:iw*ratio, short=Math.min(iw,ih), r=short*(tablet?.045:duo?.075:.135);
  if(shadow) el('div',{left:px(x+w*.02),top:px(y+short*.09),width:px(w*.96),height:px((ih+2*b)*.97),background:`rgba(8,8,12,${.42*shadow})`,borderRadius:px(r+b),transform:`rotate(${rot}deg)`,transformOrigin:origin,zIndex:z-1,filter:`blur(${short*.055}px)`});
  const e=el('div',{left:px(x),top:px(y),width:px(w),height:px(ih+2*b),background:'#050608',borderRadius:px(r+b),padding:px(b),transform:`rotate(${rot}deg)`,transformOrigin:origin,zIndex:z,boxShadow:`inset 0 0 0 ${short*.0045}px #6b6e78, inset 0 0 0 ${short*.009}px #1b1d23`});
  e.innerHTML=`<img src="${img}" style="width:100%;height:100%;display:block;object-fit:cover;border-radius:${r}px">`+(kind==='iphone'?`<div style="position:absolute;background:#000;border-radius:999px;${wide?`left:${b+iw*.0165}px;top:50%;width:${short*.092}px;height:${short*.31}px;transform:translateY(-50%)`:`top:${b+ih*.0135}px;left:50%;height:${short*.092}px;width:${short*.31}px;transform:translateX(-50%)`}"></div>`:''); e.h=ih+2*b; return e; }
function canvas(z=20){ const c=el('canvas',{left:0,top:0,zIndex:z,pointerEvents:'none'}); c.width=W; c.height=H; return c.getContext('2d'); }
function birdAt(c,{x,y,R,rot=0,open=0,lid=1,P=LIGHT,part='all'}){ c.save(); c.translate(x,y); c.rotate(rot*Math.PI/180); c.scale(R,R); if(part==='all'||part==='head') head_(c,P); if(part==='all'||part==='beak') beak(c,P,open); if(part==='lower'||part==='upper'){ const s=part==='upper'?-1:1; c.save(); c.translate(.648,0); c.rotate(s*open); c.translate(-.648,0); c.beginPath(); c.rect(.4,s<0?-1:0,2,1); c.clip(); rounded(c,TRI,.12); c.fillStyle=s<0?P.up:P.low; c.fill(); c.restore(); } if(part==='all'||part==='head') eye(c,P,1,lid); c.restore(); }
const head_=window.headShape;
function songAt(c,{x,y,R,rot=0,ks=[.35,.55,.75],col='255,178,0'}){ c.save(); c.translate(x,y); c.rotate(rot*Math.PI/180); c.scale(R,R); for(const k of ks){ c.beginPath(); c.arc(1.62,0,mix(.22,1.5,k),-.62,.62); c.lineWidth=.075*(1-k*.4); c.lineCap='round'; c.strokeStyle=`rgba(${col},${1-k*.35})`; c.stroke(); } c.restore(); }
function pill(t,{x,y,s=1,rot=0,bg=IVORY,fg=INK,z=25,size=46}){ return el('div',{left:px(x),top:px(y),transform:`translate(-50%,-50%) rotate(${rot}deg) scale(${s})`,background:bg,color:fg,font:`700 ${size*(PAD?1.45:1)}px/1 Alexandria`,padding:`${size*.52*(PAD?1.45:1)}px ${size*.8*(PAD?1.45:1)}px`,borderRadius:'999px',whiteSpace:'nowrap',zIndex:z,boxShadow:'0 18px 40px rgba(0,0,0,.28)'},`<bdi>${t}</bdi>`); }
// A half-open iPhone Duo on a table: the upper half of the screen stands, the lower half lies in front of it.
function foldDevice(img,{x,y,w,z=12,ratio=2853/2007}){ const b=w*.022, iw=w-2*b, half=iw*ratio/2, r=iw*.062, box=el('div',{left:px(x),top:px(y),width:px(w),height:px(half*2+2*b),perspective:px(w*2.7),perspectiveOrigin:'50% 8%',zIndex:z});
  const pane=(top)=>`<div style="position:absolute;left:0;width:${w}px;height:${half+b}px;${top?'top:0;transform-origin:50% 100%;transform:rotateX(9deg)':`top:${half+b}px;transform-origin:50% 0;transform:rotateX(68deg)`};background:#08090b;border-radius:${top?`${r+b}px ${r+b}px 0 0`:`0 0 ${r+b}px ${r+b}px`};box-shadow:inset 0 0 0 ${w*.0035}px #757986,inset 0 0 0 ${w*.007}px #16171c${top?'':`,0 ${w*.05}px ${w*.10}px rgba(0,0,0,.45)`}"><div style="position:absolute;left:${b}px;right:${b}px;${top?`top:${b}px;bottom:0;border-radius:${r}px ${r}px 0 0`:`top:0;bottom:${b}px;border-radius:0 0 ${r}px ${r}px`};overflow:hidden;background:#000"><img src="${img}" style="position:absolute;left:0;width:100%;${top?'top:0':'bottom:0'}"><div style="position:absolute;inset:0;background:${top?'linear-gradient(0deg,rgba(0,0,0,.55),transparent 9%)':'linear-gradient(180deg,rgba(0,0,0,.6),rgba(255,255,255,.05) 14%,transparent 60%)'}"></div></div></div>`;
  box.innerHTML=pane(false)+pane(true); return box; }
const T=(en,ar)=>AR?ar:en;
const TABLET=D==='ipad'||D==='duoin', FOLD=D.startsWith('duo');
const FROM=(d,n,l=L)=>`raw/${d}-${l}-${n}.jpg`;
const S={
 11(){ bg(IVORY); const w=W*.92; device(FROM('iphone','film'),{x:W*.18,y:H*.20,w,wide:true,rot:-6,kind:'iphone',ratio:2622/1206,z:12,origin:'left bottom'});
  const R=H*.27,x=W*.20,y=H*.96,c0=canvas(11),c1=canvas(20),o=.20,r=-50; birdAt(c0,{x,y,R,rot:r,open:o,part:'head'}); birdAt(c0,{x,y,R,rot:r,open:o,part:'upper'}); birdAt(c1,{x,y,R,rot:r,open:o,part:'lower'}); },
 12(){ bg(NIGHT); device(FROM('iphone','subtitles'),{x:W*.05,y:H*.13,w:W*.90,wide:true,kind:'iphone',ratio:2622/1206,z:12}); const c=canvas(22),R=H*.13,x=W*.13,y=H*.80; birdAt(c,{x,y,R,open:.36,P:DARK,rot:-14}); songAt(c,{x,y,R,rot:-14,ks:[.12,.36]});
  const ls=[['Leave the light on for me.',AMBER,INK],['اترك الضوء مضاءً لأجلي.'],['Laisse la lumière allumée.']]; ls.forEach((q,i)=>pill(q[0],{x:W*(.52+.03*(i%2)),y:H*(.715+.083*i),rot:[-2,1,-1][i],bg:q[1]||IVORY,fg:INK,size:19})); },
 13(){ bg(AMBER); const w=W*.46,y=H*.10,hinge=y+w*.022+(w-w*.044)*2853/2007/2; const c0=canvas(6); c0.fillStyle='#F09A00'; c0.fillRect(0,hinge-H*.02,W,H); foldDevice(FROM('duoin','table'),{x:W*.34,y,w});
  const c=canvas(20),R=W*.052; c.save(); c.translate(W*.235,hinge-R*3.45+H*.055); c.scale(R,R); wholeBird(c,{...LIGHT,up:'#FFF0CF',low:'#F7E1AE',ring:'#FFF0CF'},{}); c.restore(); },
 14(){ bg(NIGHT); const w=W*.80; device(FROM('iphone','film'),{x:W*.42,y:H*.17,w,wide:true,rot:-5,kind:'iphone',ratio:2622/1206,z:12,origin:'left bottom'}); el('div',{left:px(W*.06),top:px(H*.60),color:IVORY,zIndex:30,font:`700 ${H*.115}px/1.05 Alexandria`,letterSpacing:'-.045em'},'Press play.'); el('div',{left:px(W*.06),top:px(H*.755),color:AMBER,zIndex:30,font:`500 ${H*.045}px/1.3 Alexandria`},'Merula, the video player<br>for iPhone and iPad'); const c=canvas(20); birdAt(c,{x:W*.155,y:H*.33,R:H*.155,P:DARK}); },

 1(){ // the bird holds the film in its beak
  bg(IVORY); head(T(['Press play.','The bird does the rest.'],['اضغط تشغيل.','والباقي على الشحرور.']),INK,{size:TABLET?190:170});
  const w=W*(TABLET?.92:1.42), x=TABLET?W*.15:W*.015, y=TABLET?H*(FOLD?.333:.292):H*.318, rot=TABLET?-4.5:-9; const d=device(RAW('film'),{x,y,w,wide:true,rot,z:15,origin:'left bottom'});
  const c0=canvas(12), c1=canvas(20), R=TABLET?W*.31:W*.475, bx=TABLET?W*.30:W*.30, by=TABLET?H*1.0:H*.785, r=TABLET?-52:-54, o=.20; birdAt(c0,{x:bx,y:by,R,rot:r,open:o,part:'head'}); birdAt(c0,{x:bx,y:by,R,rot:r,open:o,part:'upper'}); birdAt(c1,{x:bx,y:by,R,rot:r,open:o,part:'lower'}); },
 2(){ // it sings the lines, in many languages
  bg(NIGHT); head(T(['Subtitles','come to you'],['الترجمة','تأتي إليك']),IVORY,{sub:T('In the language you read','باللغة التي تقرأ بها'),subColor:AMBER});
  const w=W*(TABLET?.82:1.30); device(RAW('film-3'),{x:TABLET?W*.09:-W*.15,y:TABLET?H*.285:H*.345,w,wide:true,rot:0,z:12});
  const c=canvas(22), R=TABLET?W*.145:W*.185, x=TABLET?W*.17:W*.165, y=H*(TABLET?.885:.83); birdAt(c,{x,y,R,open:.36,P:DARK,rot:-14}); songAt(c,{x,y,R,rot:-14,ks:TABLET?[.12,.36]:[.04,.20]});
  const lines=[['Leave the light on for me.',.0],['اترك الضوء مضاءً لأجلي.',.3],['Laisse la lumière allumée.',.6],['Déjame la luz encendida.',.9],['Işığı açık bırak.',1]]; const L0=TABLET?W*.63:W*.70, dy=H*(TABLET?.053:.055), y0=H*(TABLET?.742:.675); (AR?[lines[1],lines[0],lines[2],lines[3],lines[4]]:lines).forEach(([t],i)=>pill(t,{x:L0+(i%2?W*.035:0),y:y0+i*dy,rot:-4+i*2,bg:i?IVORY:AMBER,size:TABLET?33:38})); },
 3(){ // feeding
  bg(INK); head(T(['Feed it','almost anything'],['أطعمه أي','صيغة تقريبًا']),IVORY,{sub:T('No converting. No waiting.','بلا تحويل وبلا انتظار.'),subColor:AMBER});
  const w=W*(TABLET?.60:.70); device(RAW('library'),{x:TABLET?W*.36:W*.27,y:H*(TABLET?.36:.345),w,rot:TABLET?4:5,z:10});
  const c=canvas(22), R=TABLET?W*.20:W*.265, x=TABLET?W*.17:W*.16, y=H*(TABLET?.80:.775); birdAt(c,{x,y,R,open:.38,P:DARK,rot:-6});
  const mx=x+R*1.7,my=y-R*.2; [['MKV',.16,-.05,1,-6],['MP4',.40,-.115,1.05,5],['AVI',.33,.055,.98,8],['WebM',.63,-.03,1.05,-7],['FLAC',.61,.105,.92,6],['MOV',.86,-.13,1.0,9],['TS',.86,.045,.96,-5]].forEach(([t,k,v,s,r])=>pill(t,{x:mx+(W*1.0-mx)*k,y:my+v*H,s:s*(TABLET?.9:1.12)*(k<.2?.78:1),rot:r,bg:k===.40?AMBER:IVORY})); },
 4(){ bg(AMBER); head(T(['Always where','you left off'],['تكمل من','حيث توقفت']),INK,{sub:T('Down to the second.','بالثانية نفسها.')});
  const w=W*(TABLET?.80:.86); device(RAW('home'),{x:(W-w)/2,y:H*(AR?.362:.345),w,z:10}); 
  const c=canvas(9), R=TABLET?W*.13:W*.18; birdAt(c,{x:W*(TABLET?.72:.665),y:H*(AR?.362:TABLET?.345:.335),R:R*(AR?.86:1),rot:-8,open:0,P:{...LIGHT,up:'#FFF0CF',low:'#F7E1AE',ring:'#FFF0CF'}}); },
 5(){ bg(NIGHT); head(T(['Everything under','your thumb'],['كل شيء','تحت إبهامك']),IVORY);
  const w=W*(TABLET?.86:1.62), x=TABLET?W*.07:-W*.30, y=H*(TABLET?.262:.40), rot=TABLET?0:-12; device(RAW('controls'),{x,y,w,wide:true,rot,z:12});
  const g=(gx,gy,t,s)=>{ el('div',{left:px(gx),top:px(gy),transform:'translate(-50%,-50%)',textAlign:'center',color:IVORY,zIndex:26,width:px(W*(TABLET?.27:.36)),direction:AR?'rtl':'ltr'},`<svg viewBox="0 0 120 120" width="${TABLET?190:170}" height="${TABLET?190:170}" fill="none" stroke="${AMBER}" stroke-width="7" stroke-linecap="round" stroke-linejoin="round" style="display:block;margin:0 auto ${TABLET?22:18}px">${s}</svg><div style="font:700 ${(TABLET?54:46)*(AR?.9:1)}px/1.4 Alexandria">${t}</div>`); };
  const dot='<circle cx="60" cy="60" r="19" fill="#FFB200" stroke="none"/>', gy=H*(TABLET?.875:.875); g(W*.18,gy,T('Swipe<br>to jump','اسحب<br>للتنقل'),dot+'<path d="M28 42L10 60l18 18M92 42l18 18-18 18"/>'); g(W*.5,gy,T('Tap twice<br>to skip','المس مرتين<br>للتخطي'),dot+'<circle cx="60" cy="60" r="33"/><circle cx="60" cy="60" r="49" opacity=".55"/>'); g(W*.82,gy,T('Hold for<br>double speed','اضغط مطوّلًا<br>للسرعة المضاعفة'),'<path d="M30 34l30 26-30 26zM64 34l30 26-30 26z" fill="#FFB200"/>'); },
 7(){ // half open on a table
  bg(AMBER); head(T(['Stand it up.','Lean back.'],['أوقفه على','الطاولة واسترخِ']),INK,{sub:T('Film above the fold, controls below.','الفيلم فوق الطيّة، والأزرار تحتها.')});
  const w=W*.66, y=H*.345, hinge=y+w*.022+(w-w*.044)*2853/2007/2; const c0=canvas(6); c0.fillStyle='#F09A00'; c0.fillRect(0,hinge-H*.012,W,H); foldDevice(RAW('table'),{x:W*.22,y,w});
  const c=canvas(20), R=W*.062; c.save(); c.translate(W*.16,hinge-R*3.45+H*.035); c.scale(R,R); wholeBird(c,{...LIGHT,up:'#FFF0CF',low:'#F7E1AE',ring:'#FFF0CF'},{}); c.restore(); },
 6(){ bg(IVORY); const words=T(['Ads','Account','Tracking'],['إعلانات','حساب','تتبّع']), s=(TABLET?235:212)*(AR?.84:1); words.forEach((t,i)=>{ const e=el('div',{left:0,width:px(W),top:px((TABLET?130:170)+i*s*(AR?1.32:1.12)),textAlign:'center',zIndex:20,color:INK,font:`700 ${s}px/1.12 Alexandria`,letterSpacing:AR?0:'-.045em',lineHeight:AR?1.3:1.12},`<span style="position:relative;display:inline-block">${t}<i style="position:absolute;left:-7%;right:-7%;top:${AR?54:56}%;height:${s*.13}px;background:${AMBER};border-radius:99px;transform:rotate(${[-3,2.2,-1.8][i]}deg)"></i></span>`); });
  el('div',{left:0,width:px(W),top:px((TABLET?130:170)+3*s*(AR?1.32:1.12)+s*.18),textAlign:'center',font:`500 ${TABLET?66:58}px/1.4 Alexandria`,color:'#5E594F',zIndex:20,direction:AR?'rtl':'ltr'},T('Just you and your films.','أنت وأفلامك فقط.'));
  const w=W*(TABLET?.70:.80); device(RAW('listening'),{x:TABLET?W*.25:W*.235,y:H*(TABLET?.475:.435),w,z:10,rot:3}); const c=canvas(22), R=TABLET?W*.17:W*.20; birdAt(c,{x:TABLET?W*.16:W*.13,y:H*(TABLET?.90:.915),R,rot:-10,open:.0,lid:.0}); }
};
Promise.all(['700','500'].flatMap(w=>['Aa','ابج','şğı'].map(s=>document.fonts.load(w+' 60px Alexandria',s)))).then(()=>{ S[N](); return Promise.all([...document.images].map(i=>i.complete?1:new Promise(r=>{i.onload=i.onerror=r}))); }).then(()=>{ window.done=1; });
