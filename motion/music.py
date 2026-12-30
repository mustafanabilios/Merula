import numpy as np, wave
SR=44100; N=40*SR; L=np.zeros(N+SR*4); R=L.copy(); rng=np.random.default_rng(3)
f=lambda m:440*2**((m-69)/12)
def put(s,t,g,pan=0):
    i=int(t*SR); n=min(len(s),len(L)-i); L[i:i+n]+=s[:n]*g*np.cos((pan+1)*np.pi/4); R[i:i+n]+=s[:n]*g*np.sin((pan+1)*np.pi/4)
def pad(m,d):
    t=np.arange(int((d+1.6)*SR))/SR; e=np.clip(t/1.3,0,1)*np.clip((d+1.6-t)/1.6,0,1); s=sum(np.sin(2*np.pi*f(m)*k*(1+x)*t+rng.random()*6)/k**1.7 for k in (1,2,3) for x in (-.0018,.0016)); return s*e*.5
def pluck(m,d=2.6):
    t=np.arange(int(d*SR))/SR; s=sum(np.sin(2*np.pi*f(m)*k*(1+.0004*k*k)*t)*np.exp(-t*(2.2+k*1.5))/k**1.1 for k in range(1,7)); return s*np.clip(t/.004,0,1)
def whistle(notes,vib=26):
    out=[]
    for a,b,d in notes:
        t=np.arange(int(d*SR))/SR; q=t/d; fr=a+(b-a)*(q*q*(3-2*q))+45*np.sin(2*np.pi*vib*t)*np.sin(np.pi*q); ph=2*np.pi*np.cumsum(fr)/SR; out.append((np.sin(ph)+.10*np.sin(2*ph))*np.sin(np.pi*q)**.6)
        out.append(np.zeros(int(.018*SR)))
    return np.concatenate(out)
D=[(0,[50,57,62,66,69]),(5,[47,54,62,66,71]),(10,[43,55,59,62,69]),(13.5,[45,57,61,64,69]),(17,[50,57,62,66,73]),(20.1,[47,54,59,66,69]),(23.2,[43,50,59,62,66]),(26.3,[45,52,57,61,67]),(29.5,[43,55,62,66,71]),(33,[45,57,61,64,71]),(36.6,[38,50,57,62,66,69,74])]
for i,(a,c) in enumerate(D):
    b=D[i+1][0] if i+1<len(D) else 40
    for k,m in enumerate(c): put(pad(m,b-a),max(0,a-.2),.052 if m>52 else .085,(k-2)*.22)
    if a>=36: 
        for k,m in enumerate(c[2:]): put(pluck(m+12,4),a+k*.075,.12,(k-2)*.3)
        continue
    q=.5 if a<10 else .3875 if a>=17 and a<29 else .4375; n=0; tt=a
    while tt<b-.05:
        up=[c[-3]+12,c[-1]+12,c[-2]+12,c[-1]+12,c[-4]+12,c[-2]+12][n%6]; put(pluck(up),tt,.062*(.8+.4*rng.random())*(1.25 if n%6==0 else 1),np.sin(n*1.3)*.5); 
        if n%6==0: put(pluck(c[0]+12,3),tt,.09)
        tt+=q; n+=1
SONGS=[[(2300,2900,.10),(2900,2500,.12),(2500,3300,.15)],[(2700,2100,.16),(2150,2600,.10)],[(3100,2500,.09),(2500,3000,.09),(3000,2350,.20)],[(2200,2750,.22)],[(2600,3250,.10),(3250,2700,.10),(2700,2250,.22)]]
for i,a in enumerate([11.2,11.9,12.9,13.4,14.3]): put(whistle(SONGS[i]),a,.17,.25)
for i,a in enumerate([31.6,32.2,33.1]): put(whistle(SONGS[(i+2)%5]),a,.12,-.15)
put(whistle(SONGS[0]),36.95,.17); 
for a,g in ((6.9,.05),(18.9,.05),(25,.045)): put(whistle(SONGS[1]),a,g,-.5)
def rev(x):
    y=x.copy()
    for d,g in ((.0297,.30),(.0371,.27),(.0411,.25),(.0437,.23),(.083,.18),(.131,.14),(.197,.10),(.29,.07)): k=int(d*SR); y[k:]+=x[:-k]*g
    return y
L,R=rev(L)[:N],rev(R)[:N]; e=np.ones(N); e[:SR]*=np.linspace(0,1,SR); e[-int(1.5*SR):]*=np.linspace(1,0,int(1.5*SR))**1.5; S=np.tanh(np.stack([L*e,R*e],1)*1.25); S/=np.abs(S).max()/.82
w=wave.open('film.wav','wb'); w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((S*32767).astype('<i2').tobytes()); print(np.sqrt((S**2).mean()))
