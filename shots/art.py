import sys,os,subprocess
from playwright.sync_api import sync_playwright
from PIL import Image
# art.py device langs numbers [out]
D,LS,NS=sys.argv[1],sys.argv[2].split(','),[int(x) for x in sys.argv[3].split(',')]; out=sys.argv[4] if len(sys.argv)>4 else 'out'; os.makedirs(out,exist_ok=True)
W,H={'iphone':(1206,2622),'ipad':(2064,2752),'duoin':(2007,2853),'duoout':(1398,2034),'site':(1280,960),'og':(1200,630)}[D]
with sync_playwright() as p:
    b=p.chromium.launch(executable_path='/usr/bin/google-chrome',args=['--no-sandbox','--allow-file-access-from-files','--force-color-profile=srgb']); g=b.new_page(viewport={'width':W,'height':H}); g.on('pageerror',lambda e:print('ERR',e)); g.on('console',lambda m:print('LOG',l,n,m.text) if m.type=='error' else None)
    for l in LS:
        for n in NS: g.goto(f'file:///home/claude/work/shots/art.html?d={D}&l={l}&n={n}'); g.wait_for_function('window.done',timeout=20000); g.screenshot(path=f'{out}/{D}-{l}-{n}.png')
    b.close()
h=900; ims=[Image.open(f'{out}/{D}-{l}-{n}.png').convert('RGB') for l in LS for n in NS]; ims=[i.resize((int(i.width*h/i.height),h),Image.LANCZOS) for i in ims]; per=max(1,len(NS)); w=ims[0].width+14
s=Image.new('RGB',(per*w,((len(ims)+per-1)//per)*(h+14)),(120,120,120))
for k,i in enumerate(ims): s.paste(i,((k%per)*w,(k//per)*(h+14)))
s.save('sheet.png'); print(s.size)
