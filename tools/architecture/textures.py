"""Textures PBR originales et répétables du kit d'architecture (NumPy, aucune source tierce)."""
import numpy as np, sys, os
from PIL import Image
N=1024; out=sys.argv[1]; os.makedirs(out,exist_ok=True)
fx=np.fft.fftfreq(N)*N; FX,FY=np.meshgrid(fx,fx)
def noise(seed,lo,hi,beta=1.6,ax=1.,ay=1.):
    """bruit périodique filtré entre lo et hi cycles, normalisé 0..1"""
    r=np.random.default_rng(seed); f=np.hypot(FX*ax,FY*ay); a=np.where((f>=lo)&(f<=hi),np.maximum(f,1e-6)**-beta,0); a[0,0]=0
    s=np.fft.ifft2(np.fft.fft2(r.normal(size=(N,N)))*a).real; s=(s-s.mean())/s.std(); return np.clip(.5+s/5,0,1).astype(np.float32)
def ss(x,a,b): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def mix(a,b,t): return a+(b-a)*t[...,None]
def c(h): return np.array([int(h[i:i+2],16)/255 for i in (0,2,4)],np.float32)
def save(name,alb,height,rough,metal,depth,ao=None):
    """depth : amplitude du relief en pixels"""
    h=height*depth; dx=(np.roll(h,-1,1)-np.roll(h,1,1))/2; dy=(np.roll(h,-1,0)-np.roll(h,1,0))/2
    n=np.stack([-dx,dy,np.ones_like(h)],-1); n/=np.linalg.norm(n,axis=-1,keepdims=True)
    if ao is None: 
        lo=np.fft.ifft2(np.fft.fft2(height)*np.exp(-(np.hypot(FX,FY)/60)**2)).real; ao=np.clip(1-(lo-height)*2.2,.45,1)
    if np.isscalar(metal): metal=np.full((N,N),metal,np.float32)
    q=lambda a:Image.fromarray((np.clip(a,0,1)*255+.5).astype(np.uint8))
    q(alb).save(f'{out}/{name}_color.jpg',quality=90); q(n*.5+.5).save(f'{out}/{name}_normal.jpg',quality=94); q(np.stack([ao,rough,metal],-1)).save(f'{out}/{name}_orm.jpg',quality=90)
yy,xx=np.mgrid[0:N,0:N].astype(np.float32)/N
big=noise(1,1,12); mid=noise(2,6,90,1.3); fine=noise(3,60,420,.6)
# enduit neutre : teinté dans le moteur (2 m)
pits=ss(noise(4,40,200,.5),.66,.74); cr=1-ss(np.abs(noise(5,2,60,1.5)-.5),0,.006); cr*=ss(noise(6,1,6),.52,.62); peel=ss(noise(7,3,120,1.5)*.75+ss(big,.45,.8)*.25,.80,.815)
a=np.ones((N,N,3),np.float32)*.90; a*=(1-.13*ss(big,.35,.75))[...,None]; a*=(1-.10*(mid-.5)-.06*(fine-.5))[...,None]; a=mix(a,c('8f887b'),peel*.9); a=mix(a,c('4e473d'),cr*.55)
save('enduit',a,mid*.35+fine*.25-pits*.12-peel*.55-cr*.6,.84+.10*mid,0.,5.)
# béton brut (2 m), traces de banche tous les 0,5 m
j=np.minimum(np.abs((yy*4)%1),1-np.abs((yy*4)%1)); join=1-ss(j,.0,.02); bub=ss(noise(8,30,120,.5),.80,.86)
a=mix(np.ones((N,N,3),np.float32)*c('9b968b'),c('6f6a60'),ss(big,.3,.75)); a*=(1-.18*(mid-.5)-.12*(fine-.5))[...,None]; a=mix(a,c('4b463e'),bub*.6+join*.35*(1-bub))
save('beton',a,mid*.4+fine*.2-bub*.8-join*.5,.86+.1*mid,0.,6.)
# parpaing : 5 blocs de 40 cm sur 2 m, 10 rangs de 20 cm
r=np.floor(yy*10); u=(xx*5+.5*(r%2))%1; v=(yy*10)%1; dj=np.minimum(np.minimum(u,1-u)*.40,np.minimum(v,1-v)*.20)+(fine-.5)*.004+(mid-.5)*.006; mort=1-ss(dj,.007,.011)
bid=(np.floor(xx*5+.5*(r%2))%5+r*7).astype(int); tone=np.random.default_rng(9).uniform(.84,1.08,100)[bid%100]
a=mix(np.ones((N,N,3),np.float32)*c('8c887e'),c('67625a'),ss(big,.4,.8)); a*=(tone*(1-.35*(fine-.5)-.15*(mid-.5)))[...,None]; a=mix(a,c('a39d91'),mort*.75); squeeze=mort*ss(noise(10,8,60,1.),.5,.7)
save('parpaing',a,(1-mort)*.6+fine*.55+squeeze*.5,.93+.05*fine,0.,7.)
# tôle ondulée : 26 ondes sur 2 m, rouille aux recouvrements
w=.5+.5*np.cos(xx*2*np.pi*26); lap=1-ss(np.minimum(yy%1,1-yy%1),0,.06); run=noise(11,2,160,1.3,.12,1.); rust=ss(big*.45+run*.45+lap*.16+noise(12,20,200,1.)*.15,.545,.66)
a=mix(np.ones((N,N,3),np.float32)*c('a7abaa'),c('8b9090'),ss(mid,.3,.7)); a=mix(a,mix(np.ones((N,N,3),np.float32)*c('84492a'),c('4a2918'),ss(noise(13,10,200,1.),.35,.65)),rust); a*=(.82+.18*w)[...,None]
nails=np.zeros((N,N),np.float32)
save('tole',a,w*1.+fine*.02*rust,.42+.5*rust,.75*(1-rust),9.,np.clip(.7+.3*w,0,1))
# rideau métallique : 24 lames sur 2 m
s=(yy*24)%1; prof=np.where(s<.82,np.sqrt(np.maximum(np.sin(np.pi*s/.82),0)),0); chip=ss(noise(14,8,200,1.1)*.8+ss(yy,.55,1.)*.12,.735,.765); dirt=ss(noise(15,1,60,1.4,.2,1.),.5,.75)
a=np.ones((N,N,3),np.float32)*.88; a*=(1-.22*dirt)[...,None]; a=mix(a,c('6a4a38'),chip*.65); a*=(.72+.28*prof)[...,None]
save('rideau',a,prof,.48+.35*dirt,.25*(1-chip),9.,.6+.4*prof)
# bois : planches de 20 cm
p=np.floor(xx*10); e=np.minimum((xx*10)%1,1-(xx*10)%1); gap=1-ss(e,.015,.04); gr=noise(16,3,400,1.,.045,1.); tone=np.random.default_rng(17).uniform(.7,1.1,10)[p.astype(int)%10]
a=mix(np.ones((N,N,3),np.float32)*c('927353'),c('4a3828'),ss(gr,.35,.68)); a=mix(a,c('8b857b'),ss(big,.5,.8)*.6); a*=tone[...,None]; a=mix(a,c('1d1611'),gap)
save('bois',a,gr*.5-gap*1.2,.80+.12*gr,0.,6.)
# carrelage de façade : carreaux de 20 x 10 cm sur 2 m
r=np.floor(yy*20); u=(xx*10)%1; v=(yy*20)%1; d=np.minimum(np.minimum(u,1-u)*.2,np.minimum(v,1-v)*.1); jt=1-ss(d,.0018,.0032); idt=(np.floor(xx*10)+r*10).astype(int); tone=np.random.default_rng(18).uniform(.88,1.04,200)[idt%200]; miss=(np.random.default_rng(19).random(200)<.012)[idt%200]
a=np.ones((N,N,3),np.float32)*.9*tone[...,None]; a*=(1-.1*ss(big,.4,.8))[...,None]; a=mix(a,c('6d675d'),np.maximum(jt*.85,miss*1.)); save('carrelage',a,(1-jt)*(1-miss*.9),np.where(miss|(jt>.5),.9,.22+.25*mid),0.,3.)
# latérite battue (4 m)
st=ss(noise(20,60,240,.4),.69,.74); a=mix(np.ones((N,N,3),np.float32)*c('a5663c'),c('7b482a'),ss(big,.3,.72)); a=mix(a,c('b98258'),ss(mid,.55,.8)*.6); a*=(1-.25*(fine-.5))[...,None]; a=mix(a,c('8e7a66'),st*.7)
save('laterite',a,big*.8+mid*.6+fine*.2+st*.5,.92+.05*fine,0.,7.)
# masque partagé de salissure : R coulures, G taches, B poussière
save_=np.stack([ss(noise(21,3,200,1.1,.04,1.),.46,.74),ss(noise(22,1,60,1.6),.42,.72),noise(23,2,200,1.2)],-1); Image.fromarray((save_*255).astype(np.uint8)).save(f'{out}/salissure.jpg',quality=90)
