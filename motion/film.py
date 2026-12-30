import base64,sys,io,subprocess
from playwright.sync_api import sync_playwright
mode=sys.argv[1]
with sync_playwright() as p:
    b=p.chromium.launch(executable_path='/usr/bin/google-chrome',args=['--no-sandbox','--allow-file-access-from-files']); g=b.new_page(viewport={'width':1280,'height':720}); g.goto('file:///home/claude/work/brand/motion/film.html'); g.evaluate('window.ready')
    pic=lambda t: base64.b64decode(g.evaluate(f'shot({t})').split(',')[1])
    if mode=='sheet':
        from PIL import Image
        ts=[1.2,3.4,5.3,8.8,10.2,11.5,13.6,16.4,17.8,20.6,24,27.5,30.5,32.4,35.2,37.4]; s=Image.new('RGB',(4*486,4*276),(40,40,40))
        for i,t in enumerate(ts): s.paste(Image.open(io.BytesIO(pic(t))).resize((480,270)),((i%4)*486,(i//4)*276))
        s.save('film.png')
    else:
        f=subprocess.Popen(['ffmpeg','-y','-loglevel','error','-f','image2pipe','-framerate','24','-i','-','-c:v','libx264','-preset','slow','-crf','19','-pix_fmt','yuv420p','film-video.mp4'],stdin=subprocess.PIPE)
        for i in range(40*24): f.stdin.write(pic(i/24))
        f.stdin.close(); f.wait()
    b.close()
