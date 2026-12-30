import sys
from PIL import Image
w=sys.argv[1]; ns=sys.argv[2:]; W,H=800,450
s=Image.new('RGB',(2*W+10,((len(ns)+1)//2)*(H+10)),(70,70,70))
for i,n in enumerate(ns):
    try: s.paste(Image.open(f'{n}-{w}.png').convert('RGB').resize((W,H)),((i%2)*(W+10),(i//2)*(H+10)))
    except Exception as e: print(e)
s.save('sheet.png')
