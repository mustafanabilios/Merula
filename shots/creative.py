import sys,os
from playwright.sync_api import sync_playwright
from PIL import Image,ImageDraw
# creative.py head|search langs [src]
D,LS=sys.argv[1],sys.argv[2].split(','); src=sys.argv[3] if len(sys.argv)>3 else 'head-src.png'
W,H={'head':(3840,1646),'search':(3840,2560)}[D]; S={'head':(1097,493,1646,661),'search':(836,765,2168,1030)}[D]; os.makedirs('out',exist_ok=True)
with sync_playwright() as p:
    b=p.chromium.launch(executable_path='/usr/bin/google-chrome',args=['--no-sandbox','--allow-file-access-from-files','--force-color-profile=srgb']); g=b.new_page(viewport={'width':W,'height':H}); g.on('pageerror',lambda e:print('ERR',e)); g.on('console',lambda m:print('LOG',m.text) if m.type=='error' else None)
    for l in LS:
        g.goto(f'file:///home/claude/work/shots/creative.html?d={D}&l={l}&src={src}'); g.wait_for_function('window.done',timeout=60000); g.screenshot(path=f'out/{D}-{l}.png'); i=Image.open(f'out/{D}-{l}.png').convert('RGB'); i.save(f'out/{D}-{l}.png'); print(l,i.size,os.path.getsize(f'out/{D}-{l}.png'))
    b.close()
