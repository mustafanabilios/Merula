import sys
from PIL import Image
f=sys.argv[1]; i=Image.open(f); s=(1097,493,1646,661) if i.height==1646 else (836,765,2168,1030)
if i.height==1646:
    j=i.resize((1600,686)); k=i.crop((s[0],s[1],s[0]+s[2],s[1]+s[3])).resize((1000,402)); m=i.crop((960,0,2880,1646)).resize((590,506)); c=Image.new('RGB',(1600,1206),'white'); c.paste(j,(0,0)); c.paste(k,(0,700)); c.paste(m,(1010,700))
else:
    j=i.resize((1200,800)); k=i.crop((s[0],s[1],s[0]+s[2],s[1]+s[3])).resize((800,380)); m=i.resize((390,260)); c=Image.new('RGB',(1210,1190),'white'); c.paste(j,(0,0)); c.paste(k,(0,810)); c.paste(m,(815,810))
c.save('/tmp/h.jpg',quality=88)
