// Language: the visitor's own, with a button to change it. Remembered for the visit where the browser allows it.
(function(){
  const known=()=>{try{return localStorage.getItem('lang')}catch(e){return null}}, keep=l=>{try{localStorage.setItem('lang',l)}catch(e){}};
  const show=l=>{document.documentElement.lang=l;document.documentElement.dir=l==='ar'?'rtl':'ltr';document.querySelectorAll('[data-l]').forEach(e=>{e.hidden=e.dataset.l!==l});const t=document.querySelector('title');if(t&&t.dataset[l])document.title=t.dataset[l];const b=document.querySelector('.lang');if(b){b.textContent=l==='ar'?'English':'العربية';b.lang=l==='ar'?'en':'ar';}};
  const wanted=new URLSearchParams(location.search).get('lang')||known()||((navigator.language||'').toLowerCase().startsWith('ar')?'ar':'en'); let now=wanted==='ar'?'ar':'en'; show(now);
  const b=document.querySelector('.lang'); if(b) b.addEventListener('click',()=>{now=now==='ar'?'en':'ar';keep(now);show(now)});
  // The bird: the app's opening scene once, then it sits there, blinks and sings.
  const c=document.getElementById('bird'); if(!c||typeof splash!=='function') return;
  const x=c.getContext('2d'), dark=matchMedia('(prefers-color-scheme: dark)'), still=matchMedia('(prefers-reduced-motion: reduce)'); let start=0, frameId=0;
  const size=()=>{const r=Math.min(devicePixelRatio||1,2),w=c.clientWidth;c.width=w*r;c.height=w*r;x.setTransform(r,0,0,r,0,0);return w};
  const draw=t=>{const w=c.clientWidth,P={...(dark.matches?DARK:LIGHT)};if(t<1.85){splash(x,w,w,t,P,now==='ar');return}
    splash(x,w,w,1.86,P,now==='ar'); const k=(t-1.86)%5,R=Math.min(w*.205,150),cx=w/2-.324*R,cy=w*.5-R*.42; x.fillStyle=P.bg; x.fillRect(0,cy-R*1.6,w,R*3.02); x.save(); x.translate(cx,cy); x.scale(R,R); bird(x,P,{open:.24*chirp(k,2.6)+.3*chirp(k,2.9,.34),lid:1-chirp(k,1.2,.14)}); for(let i=0;i<3;i++){const q=seg(k,2.62+i*.12,3.2+i*.12); if(q>0&&q<1){x.beginPath();x.arc(1.62,0,mix(.22,.95,outCubic(q)),-.62,.62);x.lineWidth=.075*(1-q*.5);x.lineCap='round';x.strokeStyle=`rgba(255,178,0,${Math.sin(Math.PI*q)*.95})`;x.stroke()}} x.restore(); };
  const loop=n=>{if(!start)start=n;draw((n-start)/1000);frameId=requestAnimationFrame(loop)};
  const run=()=>{cancelAnimationFrame(frameId);size();start=0;if(still.matches)draw(1.86);else frameId=requestAnimationFrame(loop)};
  addEventListener('resize',()=>{size();if(still.matches)draw(1.86)}); still.addEventListener('change',run); dark.addEventListener('change',run); run();
})();
