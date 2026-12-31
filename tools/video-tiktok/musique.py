# Musique originale calculée pour la vidéo (rythme 6/8, balafon, guitare, basse, percussions). Aucun échantillon.
import numpy as np, wave, sys
SR=44100; D=float(sys.argv[2]); N=int((D+1)*SR); rng=np.random.default_rng(7)
L=np.zeros(N); R=np.zeros(N); E=1/6
def put(x,t,g,pan=0.0):
    i=int(t*SR); n=min(len(x),N-i)
    if i<0 or n<=0: return
    L[i:i+n]+=x[:n]*g*np.cos((pan+1)*np.pi/4); R[i:i+n]+=x[:n]*g*np.sin((pan+1)*np.pi/4)
T=lambda d:np.arange(int(d*SR))/SR
hz=lambda m:440*2**((m-69)/12)
def balafon(m):
    f=hz(m);t=T(.7);x=np.sin(2*np.pi*f*t)*np.exp(-t*7)+.35*np.sin(2*np.pi*f*3.93*t)*np.exp(-t*22)+.12*np.sin(2*np.pi*f*9.2*t)*np.exp(-t*50)
    x=np.tanh(1.6*x)*.7; x[:200]+=rng.normal(0,.25,200)*np.linspace(1,0,200); return x
def guitare(m,d=.45):
    p=int(SR/hz(m)); b=rng.uniform(-1,1,p); b=(b+np.roll(b,1))/2; n=int(d*SR); o=np.empty(n)
    for i in range(0,n,p):
        k=min(p,n-i); o[i:i+k]=b[:k]; b=.985*(b*.55+np.roll(b,1)*.45)
    return o*np.minimum(1,np.linspace(12,0,n))
def basse(m,d=.3):
    t=T(d);f=hz(m);return np.tanh(1.8*(np.sin(2*np.pi*f*t)+.35*np.sin(4*np.pi*f*t)+.12*np.sin(6*np.pi*f*t)))*np.exp(-t*4)*np.minimum(1,(d-t)*40)*np.minimum(1,t*300)
def kick(): t=T(.28);return np.sin(2*np.pi*(48*t+9*(1-np.exp(-t*28))))*np.exp(-t*13)
def shaker(a): t=T(.07);x=rng.normal(0,1,len(t));return np.diff(x,prepend=0)*np.exp(-t*60)*a
def clap(): t=T(.16);x=rng.normal(0,1,len(t));x=np.convolve(x,np.ones(4)/4,'same');return (x-np.convolve(x,np.ones(30)/30,'same'))*(np.exp(-t*32)+.6*np.exp(-((t-.012)*300)**2))
def tam(f): t=T(.25);return np.sin(2*np.pi*(f*t+1.2*(1-np.exp(-t*40))))*np.exp(-t*17)
def cloche(): t=T(.12);return (np.sin(2*np.pi*840*t)+.7*np.sin(2*np.pi*1255*t))*np.exp(-t*38)
A=[([60,64,67,72],36),([65,69,72,77],41),([67,71,74,79],43),([60,64,67,72],36)]
A2=[([57,60,64,69],33),([65,69,72,77],41),([60,64,67,72],36),([67,71,74,79],43)]
MOT=[[3,2,1,2,0,1],[3,1,2,3,2,1],[2,3,2,1,2,0],[3,2,3,1,0,1]]
calme=[tuple(map(float,c.split('-'))) for c in sys.argv[3].split(',')]
for b in range(int(D)):
    ch,bs=(A if (b//4)%4!=2 else A2)[b%4]; fin=b>=int(D)-2
    c=any(x<=b<y for x,y in calme); full=b>=2 and not c and not fin
    if fin:
        if b==int(D)-2:
            for m in ch: put(balafon(m+12),b,.22,.2); put(guitare(m,1.6),b,.2,-.2)
            put(basse(36,.9),b,.5); put(kick(),b,.8); put(clap(),b,.5)
        continue
    for k in range(6):
        t=b+k*E+rng.normal(0,.003); v=.9 if k in(0,3) else .62
        put(balafon(ch[MOT[b%4][k]]+12),t,.17*v,.35)
        if k%2==0: put(balafon(ch[(k//2+b)%3]),t,.15,-.35)
        if b>=1 and not c: put(shaker(.5 if k%3 else .9),t,.10,.5)
        if full:
            if k in(0,3): put(kick(),t,.72)
            if k in(2,5): put(guitare(ch[2 if k==2 else 1]+12,.2),t,.16,-.5); put(guitare(ch[3],.2),t,.14,-.5)
            if k==3: put(clap(),t,.42,.1)
            if k in(0,2,3,5): put(cloche(),t,.05,-.6)
            put(tam([190,0,240,0,190,280][k] or 150),t,.15 if k in(2,4,5) else .05,.3)
    if full:
        for k,n in((0,0),(2,7),(3,12),(5,7)): put(basse(bs+n-(12 if bs+n>50 else 0)),b+k*E,.42)
    if full and b%8==7:
        for k in range(6): put(tam(300-25*k),b+.5+k*E/2,.28,.2-.1*k)
x=np.stack([L,R],1)
for d,g in((.11,.16),(.23,.09),(.37,.05)):
    n=int(d*SR); y=np.zeros_like(x); y[n:]=x[:-n,::-1]*g; x=x+y
x=np.tanh(x*1.1/np.percentile(abs(x),99.9)*.9)*.9
w=wave.open(sys.argv[1],'wb'); w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x*32767).astype('<i2').tobytes())
