#!/bin/bash
# finsearch.sh langs
cd /home/claude/work/shots; python3 creative.py search $1 | grep -E "ERR|LOG"; python3 - $1 <<'P'
import sys,os
from PIL import Image
M={'de':'de-DE','fr':'fr-FR','es':'es-MX','en':'en-US','ar':'ar-SA'}
for l in sys.argv[1].split(','):
    o=f'/home/claude/sahra-store/store/creative/{M.get(l,l)}'; os.makedirs(o,exist_ok=True); Image.open(f'out/search-{l}.png').convert('RGB').save(o+'/search.jpg',quality=93,subsampling=0); print(l,os.path.getsize(o+'/search.jpg')//1024,'KB')
P
