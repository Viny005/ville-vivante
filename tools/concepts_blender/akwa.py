from lib import *
F='final' in sys.argv; reset(); P=math.pi
# rue selon +y, 9 m de chaussee, trottoirs 2.6 m
terrain(ground('asphalte',.35,.485),-4.6,4.6,-6,150,1.5,lambda x,y:-.012*abs(x)+.0)
b=Batch(); co=concrete('#8f8a80',.5)
for s in (-1,1):
    y=-6
    while y<140:
        b.box(co,min(s*4.6,s*4.85),max(s*4.6,s*4.85),y,y+.98,-.1,.17); y+=1.0
    y=-6
    while y<140:
        for k in range(2): x0=4.86+k*1.25; b.box(co,min(s*x0,s*(x0+1.24)),max(s*x0,s*(x0+1.24)),y,y+1.24,-.1,.15+R.uniform(-.012,.012))
        y+=1.25
b.done(.012)
sh=lambda n,bg,fg='#f4efe2',size=.36,**k:dict(name=n,bg=bg,fg=fg,size=size,**k)
A=P/2 # cote droit : facade tournee vers -x
def right(y,w,**k): building(7.4,y+w,-P/2,round(w/3.4),**k)
def left(y,w,**k): building(-7.4,y,P/2,round(w/3.4),**k)
right(-4,10.2,floors=3,wall='#cfae74',seed=1,shops=[sh('QUINCAILLERIE MBOA','#1f4f86',size=.27),sh('COUTURE BÉA','#a8322a',open=True),sh('PHOTO MINUTE','#e0b02c','#1d1b18',.31)],awn=['#8f9796',None,'#96584a'],lit=.0)
right(6.8,13.6,floors=5,wall='#b9c2bd',seed=2,shops=[sh('PHARMACIE','#e9e6da','#1d7a45',.36,open=True),sh('LIBRAIRIE DU PORT','#2e6b4a',size=.27),None,sh('TISSUS WAX','#7a2f6b',open=True)],awn=[None,'#a7aeae',None,'#a7aeae'])
right(21,10.2,floors=2,wall='#c77f56',seed=3,shops=[sh('ALIMENTATION','#c43a24',size=.31,open=True)],awn=['#9aa0a0'])
right(32,17,floors=7,wall='#d9d3c3',seed=4); right(50,13.6,floors=4,wall='#a9b39a',seed=5); right(65,17,floors=6,wall='#cdb890',seed=6); right(83,20.4,floors=3,wall='#b98f77',seed=7)
left(-4,13.6,floors=4,wall='#d7cfbb',seed=8,shops=[sh('CAFÉ DU WOURI','#5a2d1c','#f0d9a0',.31,open=True),sh('COIFFURE ÉLÉGANCE','#d4b13a','#2a1a14',.25),None,sh('IMPRIMERIE','#27566f')],awn=['#8c9291',None,'#8c9291',None])
left(10.2,10.2,floors=2,wall='#8fa7a6',seed=9,shops=[sh('TÉLÉPHONES','#dc7a1e',size=.33,open=True)],awn=['#a35a3c','#a7aeae',None])
left(21,17,floors=6,wall='#cbb18a',seed=10); left(39,10.2,floors=3,wall='#b3634a',seed=11); left(50,20.4,floors=5,wall='#c9ccc4',seed=12); left(71,13.6,floors=8,wall='#d8c6a2',seed=13); left(86,17,floors=4,wall='#9fa79a',seed=14)
for i,(x,y) in enumerate([(5.4,3),(5.4,31),(5.4,59),(5.4,87),(-5.4,17),(-5.4,45),(-5.4,73)]): pole(x,y,8.6,arm=-1 if x>0 else 1,lamp=paint('#d9d6cc',.3))
g=random.Random(4)
for a,bb in (((5.4,-25),(5.4,3)),((5.4,3),(5.4,31)),((5.4,31),(5.4,59)),((5.4,59),(5.4,87)),((-5.4,-11),(-5.4,17)),((-5.4,17),(-5.4,45)),((-5.4,45),(-5.4,73))):
    for i in (-.8,-.3,.3,.8): cable((a[0]+i,a[1],8.1),(bb[0]+i,bb[1],8.1),g.uniform(.5,.8))
    for k in range(3): cable((a[0],a[1],7.0-k*.13),(bb[0],bb[1],7.0-k*.13),g.uniform(.6,1.3),.016)
for k in range(9): y0=g.choice([3,31,17,45]); x0=5.4 if y0 in(3,31) else -5.4; cable((x0,y0,7.3),(g.choice([-7.3,7.3]),y0+g.uniform(-6,9),g.uniform(4.2,6.5)),g.uniform(.2,.7),.008)
tree(5.9,14,8.5,3.3,3,90000,z=.1); tree(-6,30,9,3.6,5,70000,z=.1); tree(5.9,46,9,3.6,6,50000); tree(-6,62,10,4,8,40000); palm(-6.1,6.5,8.5,2,3.1,.1,.6)
parasol(-5.75,2.6,'#c8371f',.15,seed=.3); stall(-5.8,2.6,P/2,.15,1); parasol(5.9,8.6,'#1f5fa0',.15,tilt=-.1); stall(5.9,8.4,-P/2,.15,2,('#5f8f2a','#d9a021','#c8431d','#7a4a22')); parasol(-5.7,12.5,'#d79a1c',.15); stall(-5.75,12.3,P/2,.15,3); parasol(5.8,24,'#c8371f',.15); parasol(-5.7,22,'#2b7a4b',.15)
chair(-5.5,4.3,2.1,'#2a5d9c',.15); chair(5.6,6.7,-1.2,'#b3261e',.15); 
for i in range(4): cyl((-6.8+.0,8.2+i*.75,.15),.28,.85,paint(['#2459a0','#b23a22','#3a7a48','#2459a0'][i],.45,.3))
scatter([paint('#8a7a5e',.8),leaf(),concrete()],700,(-4.6,4.6),(0,40),(.008,.03),0,2,.3); scatter([leaf('#6d6a24','#8a6a2c')],250,(4.9,7),(6,22),(.02,.06),.15,3,.08)
b=Batch(); w=paint('#cfcabd',.7,0.,.9); y=-4
while y<130: b.box(w,-.07,.07,y,y+2.6,.001,.006); y+=6
b.done()
right(108,17,floors=5,wall='#c2b08e',seed=15); left(108,17,floors=6,wall='#b5a48b',seed=16); building(-12,150,0,8,7,wall='#c6bda8',seed=17); tree(3,144,11,5,12,30000)
sky(20,11,.12,2.2,1.2,True,.62,'#f3dcc0',.62); sun(20,11,4.2,'#ffc787',1.2)
camera((1.7,-3.2,1.62),(-.55,20,2.9),30,5.6,14); render('akwa',F,1.35,('#d9c4a6',210,.82))
