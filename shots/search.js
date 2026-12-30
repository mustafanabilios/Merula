// Search results: a real screen, one short line in the reader's language, and the bird that sings it.
const SAY={en:['Your films,','with subtitles.'],ar:['أفلامك،','ومعها الترجمة.'],de:['Deine Filme,','mit Untertiteln.'],fr:['Vos films,','avec sous-titres.'],es:['Tus películas,','con subtítulos.'],'pt-BR':['Seus filmes,','com legendas.'],ru:['Ваши фильмы','с субтитрами.'],ja:['あなたの映画に、','字幕を。'],ko:['내 영화에,','자막까지.'],'zh-Hans':['你的电影，','字幕齐全。']};
window.searchArt=async function(){
  const Q=new URLSearchParams(location.search), L=Q.get('l')||'en', AR=L==='ar', CJK=['ja','ko','zh-Hans'].includes(L), W=3840,H=2560, st=document.getElementById('stage'); st.style.background='#FFB200';
  const FF={ja:"Alexandria,'Noto Sans JP'",ko:"Alexandria,'Noto Sans KR'",'zh-Hans':"Alexandria,'Noto Sans SC'",ru:"Montserrat"}[L]||'Alexandria', px=v=>v+'px';
  const el=(css,html='')=>{const e=document.createElement('div');Object.assign(e.style,{position:'absolute',boxSizing:'border-box'},css);e.innerHTML=html;st.appendChild(e);return e};
  const cv=z=>{ const c=document.createElement('canvas'); Object.assign(c.style,{position:'absolute',left:0,top:0,zIndex:z}); c.width=W;c.height=H; st.appendChild(c); return c.getContext('2d'); };
  await Promise.all(['700','500'].map(w=>document.fonts.load(`${w} 60px ${FF}`,SAY[L].join('')+'Aa')));
  // the bird looks over the phone and sings
  const R=318, bx=965, by=1035, rot=-10, top=1205; const s=cv(1); s.lineCap='round'; const tx=bx+1.5*R*Math.cos(rot*Math.PI/180), ty=by+1.5*R*Math.sin(rot*Math.PI/180);
  for(let i=0;i<8;i++){ s.beginPath(); s.arc(tx,ty,330+i*400,-1.25,.75); s.lineWidth=150; s.strokeStyle=`rgba(255,226,150,${.52-.052*i})`; s.stroke(); }
  const c=cv(6); c.save(); c.translate(bx,by); c.scale(R,R); c.rotate(rot*Math.PI/180); headShape(c,LIGHT); beak(c,{...LIGHT,up:'#FFF3D9',low:'#F9E4B4',ring:'#FFF3D9'},.24); eye(c,{...LIGHT,ring:'#FFF3D9'},1,1); c.restore();
  // the line
  const lines=SAY[L], size=CJK?178:AR?158:178, e=el({left:px(1580),width:px(AR?1390:1424),top:px(CJK?752:AR?742:762),textAlign:AR?'right':'left',direction:AR?'rtl':'ltr',color:'#121317',zIndex:20});
  e.innerHTML=lines.map(l=>`<div style="font:700 ${size}px/${CJK?1.25:AR?1.32:1.14} ${FF};letter-spacing:${AR||CJK?0:-.045}em;white-space:nowrap"><span>${l}</span></div>`).join('');
  const wide=Math.max(...[...e.querySelectorAll('span')].map(q=>q.getBoundingClientRect().width)); if(wide>1424) for(const d of e.children) d.style.fontSize=px(size*1424/wide);
  // phone
  const w=2720,x=(W-w)/2,y=top,b=w*.0125,iw=w-2*b,ih=iw/(2622/1206),r=ih*.135;
  el({left:px(x+60),top:px(y+130),width:px(w-120),height:px(ih-20),background:'rgba(110,52,0,.55)',borderRadius:px(r),filter:'blur(75px)',zIndex:4});
  el({left:px(x),top:px(y),width:px(w),height:px(ih+2*b),background:'#050608',borderRadius:px(r+b),padding:px(b),zIndex:10,boxShadow:'inset 0 0 0 6px #6b6e78, inset 0 0 0 12px #1b1d23'},`<img src="raw/iphone-${L}-controls.jpg" style="width:100%;height:100%;display:block;object-fit:cover;border-radius:${r}px"><div style="position:absolute;background:#000;border-radius:999px;left:${b+iw*.0165}px;top:50%;width:${ih*.092}px;height:${ih*.31}px;transform:translateY(-50%)"></div>`);
};
