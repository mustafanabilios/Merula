#!/bin/bash
# finish.sh device numbers languages [folder]: the finished pictures as flat files in the folder store
cd /home/claude/work/shots; python3 art.py $1 $3 $2 out 2>&1 | grep -E "ERR|LOG"
python3 - $1 $2 $3 ${4:-$1} <<'P'
import sys,os,glob
from PIL import Image
d,ns,ls,f=sys.argv[1:]; T='/home/claude/sahra-store/store/screenshots'; M={'de':'de-DE','fr':'fr-FR','es':'es-MX','en':'en-US','ar':'ar-SA'}
for l in ls.split(','):
    o=f'{T}/{M.get(l,l)}/{f}'; os.makedirs(o,exist_ok=True); [os.remove(x) for x in glob.glob(o+'/*')]; n=0
    for k,x in enumerate(ns.split(','),1):
        Image.open(f'out/{d}-{l}-{x}.png').convert('RGB').save(f'{o}/{k:02d}.jpg',quality=90,subsampling=0); n+=os.path.getsize(f'{o}/{k:02d}.jpg')
    print(l,f,len(ns.split(',')),n//1024,'KB')
P
