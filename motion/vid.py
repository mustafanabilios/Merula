import base64,subprocess
from playwright.sync_api import sync_playwright
with sync_playwright() as p:
    b=p.chromium.launch(executable_path='/usr/bin/google-chrome',args=['--no-sandbox','--allow-file-access-from-files']); g=b.new_page(); g.on('pageerror',lambda e:print('ERR',e)); g.goto('file:///home/claude/work/brand/motion/vid.html'); g.wait_for_timeout(800)
    f=subprocess.Popen('ffmpeg -y -loglevel error -f image2pipe -framerate 60 -c:v mjpeg -i - -c:v libx264 -pix_fmt yuv420p -crf 17 -movflags +faststart splash.mp4'.split(),stdin=subprocess.PIPE)
    for l in ('en','ar'):
        for i in range(int(60*4.0)): f.stdin.write(base64.b64decode(g.evaluate(f"frame('{l}',{i/60})").split(',')[1]))
    f.stdin.close(); f.wait(); b.close()
