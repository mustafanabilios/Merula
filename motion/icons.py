from d import *
import re
def shift(s,dx): return s
def merula(bg,body,rim,ring,pupil,up,lo,glint,rimw=8):
    B=play(752,594,372,44,372); X=356
    defs=lg('bg',[(0,bg[0],1),(1,bg[1],1)])+rg('bd',[(0,body[0],1),(1,body[1],1)],290,300,760,US)+lg('rim',[(0,rim,.95),(.5,rim,.16),(1,rim,0)])
    defs+=lg('up',[(0,up[0],1),(1,up[1],1)])+f'<clipPath id="k"><path d="{B}"/></clipPath>'
    b=f'<rect width="1024" height="1024" fill="url(#bg)"/><circle cx="{X}" cy="608" r="470" fill="url(#bd)"/><circle cx="{X}" cy="608" r="{470-rimw/2}" fill="none" stroke="url(#rim)" stroke-width="{rimw}"/>'
    b+=f'<circle cx="456" cy="440" r="86" fill="{ring}"/><circle cx="456" cy="440" r="54" fill="{pupil}"/><circle cx="476" cy="420" r="15" fill="{glint}"/>'
    b+=f'<g clip-path="url(#k)"><rect x="580" y="380" width="430" height="430" fill="url(#up)"/><path d="M580 594H1040V820H580Z" fill="{lo}"/></g>'
    return svg(b,defs)
def umbra(c=('#FFF1D2','#FFC67A','#FF7A3C','#FF5A2C'),bg='#07070A',p=('#FFF3DA','#FFC271')):
    defs=rg('co',[(0,c[1],0),(.60,c[1],0),(.632,c[0],1),(.67,c[1],.78),(.78,c[2],.26),(1,c[3],0)],512,512,500,US)
    defs+=rg('be',[(0,'#FFFFFF',1),(.16,c[0],1),(.36,c[1],.55),(1,c[2],0)],822,512,190,US)+lg('p',[(0,p[0],1),(1,p[1],1)],0,0,1,0)
    defs+='<mask id="o"><rect width="1024" height="1024" fill="#fff"/><circle cx="500" cy="512" r="306" fill="#000"/></mask>'
    b=f'<rect width="1024" height="1024" fill="{bg}"/><circle cx="512" cy="512" r="500" fill="url(#co)"/><circle cx="506" cy="512" r="308" fill="{bg}"/><g mask="url(#o)"><circle cx="822" cy="512" r="190" fill="url(#be)"/></g>'
    return svg(b+f'<path fill="url(#p)" d="{play(500,512,270,34,250)}"/>',defs)
def alhazen(bg,ink):
    a=rounded([(150,262),(530,512),(150,762)],[52,8,52])
    defs=lg('f',[(0,'#fff',.92),(1,'#fff',.04)]).replace('x1="0" y1="0" x2="0" y2="1"',US+' x1="530" y1="0" x2="1030" y2="0"')+lg('bg',[(0,bg[0],1),(1,bg[1],1)])
    defs+='<mask id="m"><rect x="500" width="524" height="1024" fill="url(#f)"/></mask>'
    return svg(f'<rect width="1024" height="1024" fill="url(#bg)"/><path mask="url(#m)" fill="{ink}" d="M520 512L1064 154V870Z"/><path fill="{ink}" d="{a}"/>',defs)
I={
 'merula-light':merula(('#FBF7EE','#EFE7D6'),('#2A2C34','#0E0F13'),'#5A5E6C','#FFB200','#0E0F13',('#FFC63A','#FFB200'),'#F09A00','#FFF6DF'),
 'merula-dark':merula(('#15171D','#050608'),('#30333E','#14161B'),'#9AA0B4','#FFB200','#07080A',('#FFC63A','#FFB200'),'#EE9800','#FFF6DF',9),
 'merula-tinted':merula(('#1A1A1A','#050505'),('#3A3A3A','#1A1A1A'),'#A8A8A8','#F2F2F2','#0A0A0A',('#FFFFFF','#F2F2F2'),'#C4C4C4','#FFFFFF',9),
 'umbra-light':umbra(), 'umbra-dark':umbra(bg='#000000'), 'umbra-tinted':umbra(('#FFFFFF','#D0D0D0','#8A8A8A','#5A5A5A'),'#050505',('#FFFFFF','#D8D8D8')),
 'alhazen-light':alhazen(('#0F4A4A','#0A3334'),'#FFE3A3'), 'alhazen-dark':alhazen(('#0C1717','#040808'),'#FFE3A3'), 'alhazen-tinted':alhazen(('#1A1A1A','#050505'),'#F4F4F4'),
}
if __name__=='__main__':
    s=Image.new('RGB',(3*496,3*496+90),(98,102,112))
    for i,(k,v) in enumerate(I.items()):
        open(f'icon-{k}.svg','w').write(v); subprocess.run(['rsvg-convert','-w','1024',f'icon-{k}.svg','-o',f'icon-{k}.png'],check=True)
        im=Image.open(f'icon-{k}.png').convert('RGB'); a=im.resize((480,480),Image.LANCZOS); s.paste(a,((i%3)*496,(i//3)*496),sq(a)); t=im.resize((60,60),Image.LANCZOS); s.paste(t,(20+i*76,3*496+14),sq(t))
    s.save('icons.png')
