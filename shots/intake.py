# Takes every finished screen from all machines' results into raw/, unless it is still empty, and says what is missing.
import glob,os,re
from PIL import Image
from collections import Counter
os.chdir('/home/claude/work/shots'); new=0
def filled(i):
    s=i.resize((40,40)); c=Counter((r>>5,g>>5,b>>5) for r,g,b in s.get_flattened_data()); return c.most_common(1)[0][1]/1600<.8
for f in sorted(glob.glob('/home/claude/work/all/lang-*/shots/*.jpg'),key=os.path.getmtime):
    n=os.path.basename(f)
    m=re.match(r'store-(iphone|ipad)-(pt-BR|zh-Hans|\w\w)-(film-3|film|controls|home|library|listening)(-wide)?\.jpg$',n); q=re.match(r'duo-(pt-BR|zh-Hans|\w\w)-(half-b-controls|open-a-film-3|open-a-film|open-a-controls|open-b-listening|open-b-home|open-b-library)\.jpg$',n)
    if m: o=f'raw/{m[1]}-{m[2]}-{m[3]}.jpg'
    elif q: o=f"raw/duoin-{q[1]}-{ {'half-b-controls':'table'}.get(q[2],q[2][7:]) }.jpg"
    else: continue
    mark='raw/.'+os.path.basename(o)
    if os.path.exists(mark) and os.path.getmtime(mark)>=os.path.getmtime(f): continue
    i=Image.open(f).convert('RGB')
    if 'duoin' in o and (i.width>i.height)!=any(k in o for k in ('film','controls')): continue
    if not filled(i): print('empty',f.split('/all/')[1]); continue
    c=Image.new('RGB',i.size); c.paste(i); c.save(o,quality=95); open(mark,'w').close(); os.utime(mark,(os.path.getmtime(f),)*2); new+=1
print('new',new)
for d,ns in (('iphone','home film film-3 controls library listening'),('ipad','home film film-3 controls library listening'),('duoin','table film film-3 controls library home listening')):
    print(d,{l:[n for n in ns.split() if not os.path.exists(f'raw/.{d}-{l}-{n}.jpg')] or 'complete' for l in ('de','fr','es','pt-BR','ja','zh-Hans','ko','ru')})
