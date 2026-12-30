import json,re,sys,unicodedata
sys.path.insert(0,'/home/claude/work/aso'); from b import T
P='/home/claude/sahra/store/listing.json'; d=json.load(open(P)); old=d['locales']['ar-SA']['description']
ar=old.replace('• مظهر فاتح وداكن، عربي وإنجليزي، خط كبير وVoiceOver','• عشر لغات، مظهر فاتح وداكن، خط كبير وVoiceOver'); T['ar-SA']['description']=ar; assert 'عشر لغات' in ar
LIM=dict(name=30,subtitle=30,keywords=100,promotionalText=170,description=4000); bad=0
BRANDS=['vlc','infuse','netflix','youtube','mx','kmplayer','nplayer','oplayer','plex','disney','apple','outplayer','shahid']
for l,x in T.items():
    for k,n in LIM.items():
        if len(x[k])>n: bad+=1; print('TOO LONG',l,k,len(x[k]),x[k][:60])
    shown=set(re.findall(r'\w+',(x['name']+' '+x['subtitle']).lower())); kw=x['keywords'].split(',')
    dup=[k for k in kw if k.lower() in shown]; rep=[k for k in set(kw) if kw.count(k)>1]; br=[k for k in kw if k.lower() in BRANDS]
    if dup or rep or br or ', ' in x['keywords']: bad+=1; print('KEYWORDS',l,dup,rep,br)
    print(f"{l:8} name {len(x['name']):2} sub {len(x['subtitle']):2} kw {len(x['keywords']):3} promo {len(x['promotionalText']):3} desc {len(x['description']):4}  {x['name']} | {x['subtitle']}")
print('problems',bad)
if '--write' in sys.argv and not bad:
    d['locales']={l:{k:T[l][k] for k in LIM} for l in ['en-US','ar-SA','en-GB','de-DE','fr-FR','es-MX','es-ES','pt-BR','ja','ko','zh-Hans','ru']}
    json.dump(d,open(P,'w',encoding='utf-8'),ensure_ascii=False,indent=1); open(P,'a').write('\n')
