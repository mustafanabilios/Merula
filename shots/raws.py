# raws.py folder...: the real screens, upright and without orientation tags, under the names the designs use
import sys,glob,os,re
from PIL import Image
for d in sys.argv[1:]:
    for f in sorted(glob.glob(d+'/store-*.jpg')):
        m=re.match(r'store-(iphone|ipad)-(en|ar|de|fr|es|pt-BR|ja|ko|zh-Hans|ru)-(.+?)(-wide)?\.jpg',os.path.basename(f))
        if not m or m[3].startswith(('splash','welcome','sample')): continue
        i=Image.open(f); e=i.getexif().get(274); i=i.convert('RGB')
        if m[4] and i.height>i.width: print('standing',f)
        c=Image.new('RGB',i.size); c.paste(i); c.save(f'raw/{m[1]}-{m[2]}-{m[3]}.jpg',quality=95); print(m[1],m[2],m[3],i.size,e)
