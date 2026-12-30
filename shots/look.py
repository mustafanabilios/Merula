# look.py out height columns files...: several screens on one sheet
import sys
from PIL import Image,ImageOps
o,H,n=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]); ims=[]
for f in sys.argv[4:]:
    i=ImageOps.exif_transpose(Image.open(f)).convert('RGB'); ims.append(i.resize((int(i.width*H/i.height),H)))
rows=[ims[k:k+n] for k in range(0,len(ims),n)]; W=max(sum(i.width+8 for i in r) for r in rows); c=Image.new('RGB',(W,len(rows)*(H+8)),'gray')
for y,r in enumerate(rows):
    x=0
    for i in r: c.paste(i,(x,y*(H+8))); x+=i.width+8
c.save(o,quality=84); print(c.size)
