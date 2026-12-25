from lib import *
F='final' in sys.argv; reset(); P=math.pi; g=random.Random(9)
terrain(ground('asphalte',.55,.475),-3.6,3.6,-6,100,1.,lambda x,y:-.01*abs(x)); terrain(ground('laterite',.6,.42),-6.8,-3.55,-6,100,.4,lambda x,y:.03*(abs(x)-3.5)); terrain(ground('laterite',.6,.42),3.55,6.8,-6,100,.4,lambda x,y:.03*(abs(x)-3.5))
n=lambda s,bg,c,sz=.4,**k:dict(name=s,bg=bg,neon=c,size=sz,nes=5,**k); o=dict(open='lit',es=.32)
building(6.2,-5+13.6,-P/2,4,2,wall='#b98a5e',seed=21,lit=.55,shops=[n('CHEZ TANTINE','#3a1512','#ff5a3c',.34,**o),n('LE BALAFON','#171b33','#5fd0ff',.42,**o),n('POISSON BRAISÉ','#2b1a10','#ffb04a',.31,**o),None],awn=[None,'#8f9796',None,None])
building(6.2,9.5+13.6,-P/2,4,3,wall='#8f9d93',seed=22,lit=.55,shops=[None,n('CABARET MUNA','#2b0f26','#ff6fb5',.33,**o),n('SNACK','#10271a','#7dff9a',.5,**o),None])
building(-6.2,-5,P/2,3,1,wall='#c2a878',seed=23,lit=.55,shops=[n('LA PAILLOTE','#231a0e','#ffd35a',.38,**o),None,n('BAR DU ROND-POINT','#0f2030','#6fb8ff',.27,**o)],awn=['#9b6a4a',None,'#8f9796'])
building(-6.2,6.5,P/2,4,3,wall='#a86f55',seed=24,lit=.55,shops=[n('GRILLADES','#2b120c','#ff8a3c',.42,**o),None,n('AUBERGE','#250d0d','#ff4a3a',.42,**o),n('MAQUIS 237','#12261d','#8dffb5',.38,**o)],awn=['#8f9796',None,'#96584a',None])
building(6.2,24+17,-P/2,5,4,wall='#b7a98c',seed=25,lit=.55); building(-6.2,21,P/2,5,2,wall='#8b8f86',seed=26,lit=.55); building(6.2,43+17,-P/2,5,2,wall='#a57f60',seed=27,lit=.55); building(-6.2,39,P/2,6,4,wall='#b5a48b',seed=28,lit=.55); building(-9,72,0,6,4,wall='#a49a86',seed=29,lit=.55)
for x,y,s in ((4.4,1,-1),(-4.4,12,1),(4.4,25,-1),(-4.4,38,1),(4.4,52,-1)):
    pole(x,y,7.6,arm=s,lamp=glow('#ffb45e',30)); lamp((x+s*1.5,y,6.7),330,'#ffa850',.12)
for a,b_ in (((4.4,-20),(4.4,1)),((4.4,1),(4.4,25)),((-4.4,-14),(-4.4,12)),((-4.4,12),(-4.4,38)),((4.4,25),(4.4,52))):
    for i in (-.8,-.3,.3,.8): cable((a[0]+i,a[1],7.1),(b_[0]+i,b_[1],7.1),.6)
# guirlandes d'ampoules
for (x0,y0,x1,y1) in ((-6,3.4,6,5),(-6,9,6,8),(6,14.5,-6,15.5)):
    a,b_=Vector((x0,y0,3.9)),Vector((x1,y1,4.2)); cable(a,b_,.55)
    for i in range(1,16):
        t=i/16; p=a.lerp(b_,t)-Vector((0,0,.55*4*t*(1-t)+.07)); q=ball('#ffffff',.035).copy(); q.materials.clear(); q.materials.append(glow(('#ffcf8a','#ffcf8a','#ff7a5a','#8fd0ff')[i%4],22)); ob=D.objects.new('a',q); ob.location=p; C.collection.objects.link(ob)
        if i%4==2: lamp(p-Vector((0,0,.08)),16,'#ffc98a',.05)
# tables et chaises
for k,(x,y,c) in enumerate(((4.75,2.7,'#b3261e'),(4.7,5.5,'#d8a51e'),(4.9,9.2,'#b3261e'),(4.7,14,'#2a5d9c'),(-4.75,3.0,'#2a5d9c'),(-4.7,8.4,'#b3261e'),(-4.8,14.6,'#d8a51e'),(4.8,18,'#b3261e'),(-4.7,19,'#b3261e'))):
    table(x,y,g.uniform(-.3,.3),c,.03,g.choice([2,3,4]),k)
    for q in range(4): a=q*P/2+g.uniform(-.35,.35); r=g.uniform(.72,.95); chair(x+r*math.cos(a),y+r*math.sin(a),a-P/2,c,.03)
# fours a poisson : demi-fut, braises, grille
def grill(x,y,rz):
    T=Matrix.Translation((x,y,.03))@Matrix.Rotation(rz,4,'Z'); b=Batch(T); ir=tin('#4a4542',.9,.7); b.box(ir,-.5,.5,-.27,-.25,.6,.84); b.box(ir,-.5,.5,.25,.27,.6,.84); b.box(ir,-.5,-.48,-.27,.27,.6,.84); b.box(ir,.48,.5,-.27,.27,.6,.84); b.box(ir,-.5,.5,-.27,.27,.58,.6)
    for a in (-.45,.42):
        for c in (-.23,.2): b.box(ir,a,a+.03,c,c+.03,0,.6)
    for k in range(26): b.box(ir,-.49+k*.039,-.484+k*.039,-.26,.26,.85,.856)
    b.done()
    for k in range(150):
        q=ball('#ff5a14',.026).copy(); q.materials.clear(); q.materials.append(glow('#ff4a10',14) if k%3 else paint('#1d1a18',.95)); ob=D.objects.new('b',q); ob.location=T@Vector((g.uniform(-.45,.45),g.uniform(-.22,.22),.66+g.uniform(0,.05))); C.collection.objects.link(ob)
    for k in range(6):
        v=[];f=[]
        for i in range(17):
            t=i/16; w=.055*math.sin(math.pi*min(1,t*1.12))**.7 if t<.84 else .02+.28*(t-.84)
            for a in range(10): an=a*P/5; v.append(T@Vector((-.40+k*.155+w*math.cos(an),-.2+t*.40,.885+.028*(1 if t<.84 else .3)*math.sin(an))))
        for i in range(16):
            for a in range(10): j=(a+1)%10; f.append((i*10+a,i*10+j,i*10+10+j,i*10+10+a))
        mesh('poisson',v,f,paint('#6e4526',.3,0.,.9),True)
    lamp(T@Vector((0,0,.8)),14,'#ff6a20',.2)
grill(-3.55,4.9,P/2); grill(3.75,7.4,P/2); parasol(-3.75,4.9,'#c8371f',.02,2.25,1.3); parasol(3.9,7.4,'#1f5fa0',.02,2.25,1.3); lamp((-3.75,4.9,2.1),35,'#ffe0b0',.04); lamp((3.9,7.4,2.1),35,'#ffe0b0',.04)
for (x,y,c) in ((5.6,2.2,'#ff6a4a'),(5.6,5.7,'#5fc0ff'),(5.6,9,'#ffb04a'),(-5.6,-2.8,'#ffd35a'),(-5.6,3.7,'#6fb8ff'),(-5.6,8.4,'#ff8a3c'),(-5.6,15,'#ff4a3a'),(5.6,16,'#ff6fb5')): lamp((x-.5*(1 if x>0 else -1),y,2.6),30,c,.3)
tree(5.4,21.5,8.5,3.5,3,60000); palm(-5.2,24.5,8.5,4,3.1)
sky(-7,60,.1,1.5,1,False,.55,'#2a3040',.05,.55,'#2b2c3a')
camera((-.7,-4.2,1.58),(.25,12,1.95),30,2.8,8.5); render('deido',F,1.25,('#3a2c2a',160,.6),look='AgX - Base Contrast' if False else 'AgX - Medium High Contrast',bloom=.17)
