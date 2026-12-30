import sys
from PIL import Image
d=sys.argv[1]
M={'film':'open-a-film','film-3':'open-a-film-3','controls':'open-a-controls','library':'open-b-library','home':'open-b-home','listening':'open-b-listening','table':'half-b-controls','home-wide':'open-a-home'}
for l in sys.argv[2].split(','):
    for k,v in M.items():
        try: i=Image.open(f'{d}/duo-{l}-{v}.jpg').convert('RGB')
        except FileNotFoundError: print('missing',l,v); continue
        c=Image.new('RGB',i.size); c.paste(i); c.save(f'/home/claude/work/shots/raw/duoin-{l}-{k}.jpg',quality=95); print(l,k,i.size)
