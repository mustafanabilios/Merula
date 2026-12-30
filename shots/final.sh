#!/bin/bash
# final.sh device numbers: the finished pictures, as flat RGB files where App Store Connect's script looks for them
cd /home/claude/work/shots; D=$1; N=$2; F=${3:-$D}; python3 art.py $D en,ar $N out 2>&1 | grep -E "ERR|^\("
python3 - $D $N $F <<'P'
import sys,os,glob
from PIL import Image
d,ns,f=sys.argv[1:]; T='/home/claude/sahra/store/screenshots'
for l,loc in (('en','en-US'),('ar','ar-SA')):
    o=f'{T}/{loc}/{f}'; os.makedirs(o,exist_ok=True); [os.remove(x) for x in glob.glob(o+'/*')]
    for k,n in enumerate(ns.split(','),1):
        i=Image.open(f'out/{d}-{l}-{n}.png').convert('RGB'); i.save(f'{o}/{k:02d}.jpg',quality=93,subsampling=0); print(loc,f,k,i.size,os.path.getsize(f'{o}/{k:02d}.jpg')//1024,'KB')
P
