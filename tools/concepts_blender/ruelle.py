from lib import *
F='final' in sys.argv; reset(); P=math.pi; from mathutils import noise as N
# ruelle en laterite montant legerement, caniveau a droite
cx=lambda y:.9*math.sin(y*.085)
def hf(x,y):
    d=x-cx(y); q=.05*N.noise(Vector((x*.9,y*.45,0)))+.02*N.noise(Vector((x*3,y*3,1)))
    for r in (-.75,.75): q-=.055*math.exp(-((d-r)/.2)**2)
    q+=.10*min(1,abs(d)/2.6)**2; q-=.62*math.exp(-((d-2.75)/.33)**4); return q
terrain(ground('laterite',.4,.44),-9,11,-5,75,.1,hf)
w=mesh('eau',[(1.2,-5,-.33),(5.5,-5,-.33),(5.5,75,-.33),(1.2,75,-.33)],[(0,1,2,3)],M('eau').set(col=srgb('#3a2c1c'),rough=.04,spec=.6).m)
g=random.Random(5); cols=['#b98f63','#7f9a94','#c9b183','#a8674a','#8d9b7a','#c8c0ae','#6f8fa3']; y=-3.5
i=0
while y<62:
    ww=g.uniform(6,8.5); c=cx(y+ww/2); house(-3.3+c-.1,y,P/2,ww,5.5,g.uniform(2.6,3.1),cols[i%7],rust=g.uniform(.5,1.),seed=20+i,raw=(i%3==1),door=g.choice(['#3f6d7a','#7a3b2c','#4c6b45'])) if False else house(-3.4+c,y,P/2,ww,5.5,g.uniform(2.6,3.0),cols[i%7],rust=g.uniform(.5,1.),seed=20+i,raw=(i%3==1),door=g.choice(['#3f6d7a','#7a3b2c','#4c6b45'])); y+=ww+g.uniform(.5,1.8); i+=1
y=-4.5; 
while y<62:
    ww=g.uniform(5.5,8); c=cx(y+ww/2); house(4.1+c,y+ww,-P/2,ww,5.5,g.uniform(2.6,3.0),cols[(i+3)%7],rust=g.uniform(.4,1.),seed=40+i,raw=(i%2==0),door=g.choice(['#3f6d7a','#7a3b2c','#4c6b45'])); y+=ww+g.uniform(.6,2.4); i+=1
building(-9,63,-.15,5,2,wall='#b8a888',seed=9,balc=True); building(6,70,0,5,3,wall='#a9b0a6',seed=10)
for yy in (3.1,14.5,27):
    b=Batch(Matrix.Translation((2.75+cx(yy),yy,.09))@Matrix.Rotation(g.uniform(-.1,.1),4,'Z')); 
    for k in range(4): b.box(wood(),-.95,1.0+g.uniform(-.1,.1),k*.24,k*.24+.21,g.uniform(0,.02),.05)
    b.done(.006)
for k,(yy) in enumerate((6,26,46)): pole(2.0+cx(yy),yy,7.2)
for a,bb in ((-16,6),(6,26),(26,46)):
    for k in (-.8,-.3,.3,.8): cable((2+cx(max(a,0))+k,a,6.7),(2+cx(bb)+k,bb,6.7),.6)
for k in range(12): yy=g.choice([6,26,46]); s=g.choice([-1,1]); cable((2+cx(yy),yy,6.2),((-3.6 if s<0 else 4.3)+cx(yy),yy+g.uniform(-7,8),2.8),g.uniform(.1,.5),.007)
tree(-7.6,17,9.5,4,3,90000); tree(8.2,9,8.5,3.6,4,80000); tree(8,33,10,4.6,7,70000); palm(-6.5,33,10,3,3.3); palm(8.5,21,11,5,3.4); palm(-8,8,9,8,3.2,lean=1.6)
banana(-2.9,11.2,2.9,1); banana(-3.4,11.9,2.5,2); banana(4.0,8.6,2.5,3); banana(4.2,18.5,3,4); banana(3.9,19.3,2.5,5)
# vie domestique : bassines, bidons, linge, banc, pneus
for (x,yy,c) in ((-2.75,1.6,'#d9b12a'),(-2.75,2.0,'#d9b12a'),(-2.7,2.45,'#2f6fae')):
    b=Batch(Matrix.Translation((x+cx(yy),yy,.1))@Matrix.Rotation(g.uniform(-.4,.4),4,'Z')); b.box(paint(c,.4),-.09,.09,-.14,.14,0,.36); b.box(paint(c,.4),-.03,.03,-.1,.05,.36,.42); b.done(.03)
cyl((-2.4+cx(3.4),3.4,.08),.2,.2,paint('#b3352a',.35),.29,32); cyl((-2.55+cx(4.2),4.2,.1),.17,.19,paint('#3f7fb5',.35),.25,32)
def tyre(x,y,z):
    bpy.ops.mesh.primitive_torus_add(location=(x,y,z),major_radius=.25,minor_radius=.085,major_segments=36); o=C.object; o.data.materials.append(paint('#1a1a19',.8)); o.data.polygons.foreach_set('use_smooth',[True]*len(o.data.polygons))
for k in range(3): tyre(2.0+cx(9.2)+g.uniform(-.03,.03),9.2,.16+k*.165)
chair(-2.5+cx(6.6),6.6,1.3,'#2a5d9c',.08); stall(-2.5+cx(8.6),8.7,P/2,.08,3,('#c8431d','#6e9a2b','#d9a021','#d8541f')); parasol(-2.45+cx(8.7),8.7,'#c8371f',.05,tilt=-.07)
ly=16; tube([(-3.4+cx(ly),ly,2.35),(.2+cx(ly),ly,2.12),(4+cx(ly),ly,2.35)],.006,paint('#cfcac0',.6),1); x=-2.9
while x<-.2:
    ww=g.uniform(.35,.7); zt=2.33+.06*x*0; hh=g.uniform(.5,.95); v=[];f=[]; cc=g.choice(['#c9412f','#e3e0d4','#2f5f8f','#d99a2b','#4c7c4a'])
    for a in range(9):
        for bq in range(9): v.append((x+cx(ly)+a/8*ww,ly+.05*math.sin(a*1.3+x)*bq/8+.02*math.sin(bq),2.2-(x+3)*.02-bq/8*hh))
    for a in range(8):
        for bq in range(8): f.append((a*9+bq,a*9+bq+1,(a+1)*9+bq+1,(a+1)*9+bq))
    mesh('linge',v,f,cloth(cc),True); x+=ww+.08
scatter([concrete(),paint('#7a4a2e',.95),leaf('#5a5a22','#8a6a2c')],1500,(-3,2.3),(-2,30),(.01,.055),.0,2,.6)
# herbes en pied de mur
leaves([(-3.1+cx(yy),yy,.12) for yy in np.arange(0,40,.7)],[.2]*58,9000,.22,.014,leaf('#46611f','#7f8f35'),-1.2,4); leaves([(3.6+cx(yy),yy,.05) for yy in np.arange(0,40,.6)],[.24]*67,12000,.24,.014,leaf('#46611f','#7f8f35'),-1.2,5)
sky(34,-52,.12,1.6,1.1,True,.8,'#e9ebec',.95); sun(34,-52,3.4,'#fff0d8',1.5)
camera((.15,-3.4,1.58),(.35,14,1.75),30,5.6,9); render('ruelle',F,.75,('#cfd3cf',190,.8))
