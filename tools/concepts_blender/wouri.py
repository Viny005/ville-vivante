from lib import *
F='final' in sys.argv; reset(); P=math.pi
# eau du fleuve
m=M('fleuve'); a=m.noise(.9,5,.55,(1,.35,1),.3); b=m.noise(.05,4,.5); bp=m.bump(a,.12,.06); m.set(col=srgb('#3d3626'),rough=m.fmix(b,.03,.16),spec=.6)
mesh('eau',[(-3000,-20,0),(3000,-20,0),(3000,6000,0),(-3000,6000,0)],[(0,1,2,3)],m.m)
# pont : deux tabliers, travees de 135 m a hauteur variable, courbe douce
co=concrete('#a7a196'); 
def deck(off,wd,top):
    v=[];f=[]; N=300; L=135*6; k=0
    def pt(s): 
        a=s/L; x=-150+s*.93+off*.35; y=150+s*.40+90*a*a*0+60*math.sin(a*1.5)+off; return Vector((x,y,0))
    for i in range(N+1):
        s=i/N*L; p=pt(s); t=(pt(s+1)-pt(s-1)).normalized(); n=Vector((-t.y,t.x,0)); u=((s+67.5)%135)/135; h=2.6+4.6*(abs(math.cos(math.pi*(s%135)/135)))**2.2; z=top+5*math.sin(math.pi*min(1,s/L))
        for (a,zz) in ((-wd/2,z),(wd/2,z),(wd/2,z-.5),(wd*.28,z-1),(wd*.24,z-h),(-wd*.24,z-h),(-wd*.28,z-1),(-wd/2,z-.5)): v.append(p+n*a+Vector((0,0,zz)))
    for i in range(N):
        for q in range(8): j=(q+1)%8; f.append((8*i+q,8*i+j,8*i+8+j,8*i+8+q))
    mesh('tablier',v,f,co)
    for q in range(7):
        s=q*135; p=pt(min(L,max(.1,s))); t=(pt(s+1)-pt(s-1)).normalized(); r=math.atan2(t.y,t.x); B=Batch(Matrix.Translation(p)@Matrix.Rotation(r,4,'Z')); z=top+5*math.sin(math.pi*min(1,s/L)); B.box(co,-1.6,1.6,-wd*.24,wd*.24,-3,z-6.5); B.box(co,-5,5,-wd*.42,wd*.42,-1,2.2); B.done(.3)
    ir=paint('#8b8f90',.4,.5)
    for i in range(0,N,2):
        s=i/N*L; p=pt(s); z=top+5*math.sin(math.pi*s/L); t=(pt(s+1)-pt(s-1)).normalized(); n=Vector((-t.y,t.x,0)); 
        if i%12==0: tube([p-n*(wd/2-.4)+Vector((0,0,z)),p-n*(wd/2-.4)+Vector((0,0,z+9)),p-n*(wd/2-2.6)+Vector((0,0,z+9.8))],.11,ir,1)
    tube([pt(i/60*L)-Vector((0,0,0))+Vector((0,-wd/2,top+1.1+5*math.sin(math.pi*i/60))) for i in range(61)],.07,ir,1)
deck(0,23,15.5); deck(26,9,14.5)
# mangrove rive gauche et droite
g=random.Random(3); lf=leaf('#33491d','#6d7a2f')
def mangrove(x,y,s,seed,n):
    q=random.Random(seed); bark=wood('#5d5143'); top=(x,y,2.2*s)
    for i in range(16):
        a=q.uniform(0,6.28); r=q.uniform(.8,2.1)*s; tube([(x,y,q.uniform(1.2,2.2)*s),(x+math.cos(a)*r*.6,y+math.sin(a)*r*.6,1.25*s),(x+math.cos(a)*r*.93,y+math.sin(a)*r*.93,.4*s),(x+math.cos(a)*r,y+math.sin(a)*r,-.4)],.035*s,bark,2)
    cs=[];rs=[]
    for i in range(16):
        c=(x+q.uniform(-1.9,1.9)*s,y+q.uniform(-1.9,1.9)*s,q.uniform(2.4,5.6)*s); cs.append(c); rs.append(q.uniform(.6,1.2)*s); tube([(x,y,1.8*s),(x*.5+c[0]*.5,y*.5+c[1]*.5,2.3*s),c],.05*s,bark,1,[1.2,.8,.3])
    leaves(cs,rs,n,.17,.07,lf,.0,seed)
for i,(x,y,s,n) in enumerate(((-7.2,9,1.05,45000),(-10,14,1.3,45000),(-9.5,20.5,1.2,40000),(-14,27,1.5,40000),(-17,38,1.6,30000),(-24,52,1.8,25000),(-33,70,2,20000))): mangrove(x,y,s,50+i,n)
for i in range(46):
    x=-420+i*22+g.uniform(-8,8); y=640+g.uniform(-20,30); h=g.uniform(9,17); leaves([(x+g.uniform(-9,9),y,h*g.uniform(.3,.8)) for _ in range(9)],[g.uniform(4,7) for _ in range(9)],2600,1.6,.9,lf,.3,i)
# vase en premier plan
def hv(x,y): 
    from mathutils import noise as N
    return -.35+.34*max(0,1-(y+4+.35*(x+1)*(1 if x<0 else -.1))/7.5)+.05*N.noise(Vector((x*.8,y*.8,0)))+.02*N.noise(Vector((x*4,y*4,3)))
terrain(ground('vase',1.,.36),-16,12,-6,12,.12,hv)
# pirogues monoxyles
def pirogue(x,y,rz,L=8.,c='#2f6f8f',z=0,seed=0):
    T=Matrix.Translation((x,y,z))@Matrix.Rotation(rz,4,'Z'); v=[];f=[]; N=30; K=11
    for i in range(N+1):
        t=i/N*2-1; w=.52*(1-abs(t)**2.6)+.03; sh=.42+.34*abs(t)**3; ke=-.12+.36*abs(t)**4
        for th in (1,.86):
            for k in range(K): a=math.pi*k/(K-1); v.append(T@Vector((t*L/2*(1 if th==1 else .97),-math.cos(a)*w*th,sh-(sh-ke)*math.sin(a)**.8*(1 if th==1 else .88))))
    S=2*K
    for i in range(N):
        for k in range(K-1):
            a=i*S+k; f.append((a,a+1,a+1+S,a+S)); a+=K; f.append((a,a+S,a+1+S,a+1))
        for k in (0,K-1): a=i*S+k; f.append((a,a+S,a+S+K,a+K))
    for i in (0,N*S): f+=[(i+k,i+k+1,i+K+k+1,i+K+k) for k in range(K-1)]
    v.append(sum((v[k] for k in range(K)),Vector())/K); f+=[(len(v)-1,k,k+1) for k in range(K-1)]; v.append(sum((v[N*S+k] for k in range(K)),Vector())/K); f+=[(len(v)-1,N*S+k+1,N*S+k) for k in range(K-1)]
    o=mesh('pirogue',v,f,paint(c,.55,0.,.8),True); b=Batch(T)
    for q in (-.27,.02,.3): hw=.45*(1-abs(2*q)**2.6); b.box(wood(),q*L-.1,q*L+.1,-hw,hw,.27,.31)
    b.done(.005); tube([T@Vector((-2,-.2,.36)),T@Vector((2.6,.15,.42))],.022,wood(),2)
pirogue(1.9,5.6,1.05,8,'#2f6f8f',.0,1); pirogue(7.2,10.6,.62,7.4,'#a8432b',.02,2); pirogue(4.,46,.25,8,'#33312d',.02,3); pirogue(-3.4,13.5,1.35,7,'#c79a34',.0,4)
for (a,bb) in (((-.2,1.4,-.35),1.3),((10.6,12.6,-.4),1.4),((-4.6,8.8,-.4),1.5)): tube([a,(a[0]+.05,a[1],bb)],.045,wood(),2)
sky(5.5,24,.13,4.5,1.6,True,.42,'#f0cdb0',.5); sun(6.5,24,2.4,'#ffb27a',1.5)
camera((-.4,-3.6,1.75),(2.4,30,3.1),28,8,30); render('wouri',F,.7,('#dcc3ae',330,.93))
