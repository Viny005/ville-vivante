import bpy, sys, os, math, numpy as np
bpy.ops.wm.read_factory_settings(use_empty=True)
from cad import *; from gltfx import export
from PIL import Image
OUT='/tmp/work/tex/'; O={}; ls=np.linspace
paint=mat('peinture_moto','#a3161a',.25,coat=1); black=mat('noir_satine','#141416',.45,.2); rubber=mat('pneu','#151515',.88); chrome=mat('chrome','#d6d8db',.10,1); alu=mat('aluminium','#9a9c9e',.42,.9); seatm=mat('selle_simili','#1a1918',.62); lens=mat('phare_verre','#e8eef0',.02,alpha=.12,spec=.9); red=mat('feu_rouge','#8e0a0c',.1,coat=.6,emis=(.8,.02,.01),est=.12); amber=mat('clignotant','#b04c06',.12,coat=.5); steel=mat('acier_use','#6f6c68',.45,.85); dial=mat('compteur','#0b0d10',.2)
def add(n,parts,m,pv=(0,0,0)): O[n]=merge(n,parts,m); O[n]['pv']=pv; return O[n]
RF=np.array([0,.655,.305]); RR=np.array([0,-.625,.305]); T=lambda *a,**k: tube(*a,**k)
def wheel(c,w,name,drum):
    h=w/2; pr=[(.235,-h*.7),(.262,-h*1.0),(.285,-h*.85),(.300,-h*.5),(.305,-h*.12),(.300,-h*.10),(.300,h*.10),(.305,h*.12),(.300,h*.5),(.285,h*.85),(.262,h*1.0),(.235,h*.7)]
    t=[lathe(pr,56,'x',c)]
    for i in range(46):
        a=i/46*2*np.pi; R_=np.array([[1,0,0],[0,math.cos(a),-math.sin(a)],[0,math.sin(a),math.cos(a)]])
        for x in(-.45,.45): t.append(rbox(c+R_@np.array([x*h*1.1,0,.298]),(h*.62,.022,.012),.003,1,rot=R_))
    add(name,t,rubber,tuple(c)); rim=[lathe([(.238,-h*.72),(.243,-h*.78),(.226,-h*.5),(.220,0),(.226,h*.5),(.243,h*.78),(.238,h*.72)],56,'x',c)]
    for i in range(36):
        a=i/36*2*np.pi; sg=1 if i%2 else -1; a2=a+(.55 if i%4<2 else -.55); r0=.055; rim.append(tube([c+[sg*.034,r0*math.cos(a2),r0*math.sin(a2)],c+[0,.222*math.cos(a),.222*math.sin(a)]],.0017,5,sm=False))
    add(name+'_jante',rim,chrome,tuple(c)); add(name+'_moyeu',[lathe([(.001,-.052),(.03,-.05),(drum,-.045),(drum,.03),(.05,.04),(.02,.055),(.001,.056)],36,'x',c)],alu,tuple(c))
wheel(RF,.072,'roue_avant',.062); wheel(RR,.088,'roue_arriere',.068)
# direction : axe de fourche
hd=np.array([0,.315,.90]); ax=np.array([0,-.42,1.0]); ax/=np.linalg.norm(ax)
fk=[];fl=[]
for q in(1,-1):
    top=np.array([q*.092,.255,.955]); bot=np.array([q*.092,.655,.305]); m_=top+(bot-top)*.50; fk.append(T([top,m_],.0155,14,sm=False)); fl.append(T([m_-(bot-top)*.02,bot+(bot-top)*.03],.023,14,sm=False)); fl.append(rbox(bot,(.03,.045,.05),.012)); 
add('fourche_tubes',fk,chrome,tuple(hd)); add('fourche_fourreaux',fl,alu,tuple(hd)); add('tes_fourche',[rbox((0,.270,.930),(.235,.06,.03),.012,rot=rx(-23)),rbox((0,.345,.812),(.235,.06,.035),.012,rot=rx(-23))],black,tuple(hd))
def arcp(c,r,a0,a1,w,thk,n=22):
    A=ls(a0,a1,n); xs=ls(-1,1,11); V=[];N=[]
    for a in A:
        for x in xs: rr=r-.028*abs(x)**3; V.append([x*w,c[1]+rr*math.cos(a),c[2]+rr*math.sin(a)]); N.append(np.array([x**3*.8,math.cos(a),math.sin(a)])/np.linalg.norm([x**3*.8,math.cos(a),math.sin(a)]))
    F=[[i*11+j,i*11+j+1,(i+1)*11+j+1,(i+1)*11+j] for i in range(n-1) for j in range(10)]; return fix(np.array(V),F,np.array(N),np.zeros((len(V),2)))
add('gardeboue_avant',[arcp(RF,.335,math.radians(20),math.radians(172),.058,0)],paint,tuple(hd)); add('gardeboue_avant_supports',[T([RF+[q*.05,0,0],RF+[q*.058,-.12,.29]],.005,8,sm=False) for q in(1,-1)],chrome,tuple(hd))
add('gardeboue_arriere',[arcp(RR,.350,math.radians(38),math.radians(172),.066,0)],black)
bar=[(-.36,.165,1.085),(-.24,.215,1.105),(-.12,.235,1.055),(-.05,.262,.985),(.05,.262,.985),(.12,.235,1.055),(.24,.215,1.105),(.36,.165,1.085)]
add('guidon',[T(bar,.0112,12)],chrome,tuple(hd)); add('poignees',[T([(q*.255,.209,1.104),(q*.375,.160,1.082)],.0175,14,sm=False) for q in(1,-1)],rubber,tuple(hd))
add('leviers',[T([(q*.20,.235,1.105),(q*.25,.255,1.10),(q*.36,.215,1.082)],.006,8) for q in(1,-1)]+[rbox((q*.215,.222,1.108),(.05,.045,.05),.012) for q in(1,-1)]+[T([(q*.17,.225,1.09),(q*.20,.21,1.19),(q*.245,.20,1.25)],.005,8) for q in(1,-1)]+[rbox((q*.27,.20,1.275),(.125,.022,.082),.02) for q in(1,-1)],black,tuple(hd))
add('miroirs',[rbox((q*.27,.1885,1.275),(.108,.002,.066),.0009) for q in(1,-1)],chrome,tuple(hd))
Hc=np.array([0,.405,.895]); add('phare_cuve',[lathe([(.001,-.10),(.04,-.095),(.078,-.05),(.092,.0),(.094,.025)],36,'s',Hc)],black,tuple(hd)); add('phare_cercle',[lathe([(.094,.02),(.099,.028),(.096,.040),(.088,.040)],36,'s',Hc)],chrome,tuple(hd)); add('phare_reflecteur',[lathe([(.001,-.03),(.03,-.024),(.06,-.002),(.089,.034)],36,'s',Hc),lathe([(.001,.012),(.009,.006),(.009,-.03)],14,'s',Hc)],mat('reflecteur','#e4e6e8',.08,1),tuple(hd)); add('phare_verre',[lathe([(.001,.055),(.05,.050),(.089,.038)],36,'s',Hc)],lens,tuple(hd))
add('compteurs',[lathe([(.001,-.03),(.036,-.03),(.042,.012),(.040,.020)],28,'z',(q*.052,.325,1.02)) for q in(1,-1)],black,tuple(hd)); add('cadrans',[lathe([(.001,.017),(.038,.017)],28,'z',(q*.052,.325,1.02)) for q in(1,-1)],dial,tuple(hd))
add('clignotants',[rbox((q*.175,.36,.87),(.06,.05,.045),.02) for q in(1,-1)]+[rbox((q*.155,-.90,.74),(.06,.05,.045),.02) for q in(1,-1)],amber); add('clignotants_tiges',[T([(q*.09,.36,.87),(q*.15,.36,.87)],.007,8,sm=False) for q in(1,-1)]+[T([(q*.04,-.89,.74),(q*.13,-.90,.74)],.007,8,sm=False) for q in(1,-1)],black)
# cadre
fr=[T([(0,.30,.86),(0,.10,.80),(0,-.20,.745)],.021,12),T([(0,.31,.82),(0,.27,.55),(0,.20,.33)],.019,12)]
for q in(1,-1): fr+=[T([(q*.03,-.05,.76),(q*.105,-.28,.745),(q*.105,-.86,.80)],.013,10),T([(q*.09,-.28,.74),(q*.095,-.22,.50),(q*.085,-.17,.33)],.013,10),T([(q*.02,.21,.31),(q*.085,.05,.235),(q*.085,-.20,.30)],.013,10),T([(q*.095,-.19,.36),(q*.098,-.625,.305)],.016,10,sm=False),T([(q*.10,-.62,.72),(q*.10,-.25,.46)],.010,8,sm=False)]
fr+=[T([(-.16,.02,.262),(.16,.02,.262)],.011,10,sm=False),T([(-.21,-.38,.36),(.21,-.38,.36)],.010,10,sm=False),T([(.10,-.08,.25),(.17,-.18,.06),(.19,-.20,.02)],.010,8)]; add('cadre',fr,black)
# amortisseurs
am=[];sp=[]
for q in(1,-1):
    a=np.array([q*.125,-.50,.735]); c=np.array([q*.125,-.61,.335]); am+=[T([a,c],.013,10,sm=False)]; k=ls(0,1,120); hx=a+(c-a)*(.12+.62*k[:,None])+np.stack([.026*np.cos(k*2*np.pi*9),.026*np.sin(k*2*np.pi*9),0*k],1); sp.append(tube(hx,.0045,6,sm=False))
add('amortisseurs',am,black); add('ressorts',sp,chrome)
# réservoir : forme en goutte
def tank():
    U=ls(0,1,26); W=ls(0,2*np.pi,41); V=[]
    for u in U:
        s=.285-.50*u; w=.142*np.sin(np.pi*np.clip(u*.80+.12,0,1))**.62; h=.105*np.sin(np.pi*np.clip(u*.78+.14,0,1))**.55; z=.865-.055*u; e=min(1,(u*18+.02))**.5*min(1,((1-u)*18+.02))**.5
        for a in W: c,s_=math.cos(a),math.sin(a); xx=w*e*np.sign(c)*abs(c)**.80; kn=1-.13*np.exp(-((u-.72)/.2)**2)*(abs(c)**2); V.append([xx*kn,s,z+h*e*np.sign(s_)*abs(s_)**.85*(1 if s_>0 else .75)])
    V=np.array(V); n=len(W); F=[[i*n+j,i*n+(j+1)%n,(i+1)*n+(j+1)%n,(i+1)*n+j] for i in range(25) for j in range(n-1)]; N=np.zeros_like(V)
    for f in F:
        nn=np.cross(V[f[1]]-V[f[0]],V[f[3]]-V[f[0]]); 
        for q in f:N[q]+=nn
    N[::n]+=N[n-1::n]; N[n-1::n]=N[::n]; N/=np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-12); ce=np.array([0,.035,.84]); sg=np.sign(np.sum(N*(V-[0,0,.84])*[1,0,1],1)); sg[sg==0]=1; N*=sg[:,None]; return fix(V,F,N,np.zeros((len(V),2)))
add('reservoir',[tank()],paint); add('bouchon',[lathe([(.001,.016),(.026,.015),(.030,.004),(.030,-.006)],28,'z',(0,.10,.962))],chrome)
def seat():
    U=ls(0,1,34); W=ls(-1,1,17); V=[];N=[]
    for u in U:
        s=-.165-.70*u; w=.105+.045*np.sin(np.pi*min(1,u*1.2))+.0*u; z=.845+.045*(1/(1+math.exp(-(u-.52)*22))) +.012*math.sin(u*np.pi); e=(min(1,u*14+.05)*min(1,(1-u)*14+.05))**.5
        for x in W: V.append([x*w*(.6+.4*e),s,z-.085*(1-e)-.085*abs(x)**4.5]); 
    V=np.array(V); n=17; F=[[i*n+j,i*n+j+1,(i+1)*n+j+1,(i+1)*n+j] for i in range(33) for j in range(16)]; N=np.zeros_like(V)
    for f in F:
        nn=np.cross(V[f[1]]-V[f[0]],V[f[3]]-V[f[0]]); nn*=1 if nn[2]>0 else -1
        for q in f:N[q]+=nn
    N/=np.linalg.norm(N,axis=1,keepdims=True); return fix(V,F,N,np.zeros((len(V),2)))
add('selle',[seat(),rbox((0,-.51,.765),(.21,.66,.035),.012)],seatm); add('poignee_passager',[T([(-.115,-.60,.80),(-.125,-.90,.865),(0,-.975,.875),(.125,-.90,.865),(.115,-.60,.80)],.010,10)],chrome)
add('caches_lateraux',[rbox((q*.118,-.30,.63),(.022,.25,.17),.010,rot=rx(-8)) for q in(1,-1)],paint); add('coque_arriere',[rbox((q*.115,-.63,.785),(.024,.44,.07),.011,rot=rx(-5)) for q in(1,-1)],paint)
add('feu_arriere',[rbox((0,-.945,.775),(.13,.05,.06),.02)],red); add('support_plaque',[rbox((0,-.985,.60),(.17,.008,.16),.003,rot=rx(-12)),rbox((0,-.955,.70),(.05,.05,.12),.01)],black)
# moteur : cylindre incliné à ailettes, carters
En=[rbox((0,.02,.36),(.21,.31,.19),.05,4),rbox((0,-.10,.42),(.19,.18,.16),.04)]; Rc=rx(-14)
for i in range(9): En.append(rbox(np.array([0,.055,.47])+Rc@np.array([0,0,i*.0165]),(.150-.004*abs(i-3),.150,.0065),.003,1,rot=Rc))
En+=[rbox(np.array([0,.055,.47])+Rc@np.array([0,0,.075]),(.105,.105,.15),.02,rot=Rc),rbox(np.array([0,.055,.47])+Rc@np.array([0,0,.170]),(.135,.14,.05),.018,rot=Rc)]
En+=[lathe([(.001,.128),(.055,.126),(.082,.112),(.088,.09)],36,'x',(0,.085,.345)),lathe([(.001,.124),(.05,.122),(.066,.11),(.070,.09)],32,'x',(0,-.075,.355))]; l=lathe([(.001,.122),(.060,.120),(.080,.108),(.086,.09)],36,'x',(0,.085,.345)); En.append(mir(l)); add('moteur',En,alu)
add('carburateur',[rbox((0,-.10,.555),(.07,.11,.08),.02),rbox((0,-.22,.56),(.13,.12,.15),.03),T([(0,.06,.66),(.05,.05,.72),(.03,.0,.78)],.004,6)],black)
ex=[T([(-.05,.14,.56),(-.075,.235,.52),(-.10,.255,.38),(-.135,.17,.235),(-.150,-.10,.225),(-.155,-.30,.255)],.0185,14)]; ex.append(tube([(-.158,-.27,.25),(-.165,-.36,.265),(-.180,-.88,.385),(-.182,-.92,.392)],[.022,.040,.043,.030],20,sm=False)); add('echappement',ex,chrome); add('pare_chaleur',[tube([(-.212,-.42,.285),(-.222,-.74,.36)],[.012,.012],8,sm=False)],black)
# chaîne, sélecteur, repose-pieds, pare-jambes
add('carter_chaine',[rbox((.115,-.35,.375),(.03,.56,.10),.014,rot=rx(6)),lathe([(.03,.012),(.082,.012),(.086,-.004)],36,'x',(.10,-.625,.305))],steel)
add('reposepieds',[T([(q*.13,.02,.262),(q*.25,.0,.268)],.0165,12,sm=False) for q in(1,-1)]+[T([(q*.17,-.38,.36),(q*.265,-.39,.365)],.0155,12,sm=False) for q in(1,-1)],rubber)
add('parejambes',[T([(-.06,.285,.62),(-.20,.30,.61),(-.285,.29,.50),(-.27,.24,.36),(-.12,.185,.32),(.12,.185,.32),(.27,.24,.36),(.285,.29,.50),(.20,.30,.61),(.06,.285,.62)],.0115,12)],chrome)
add('pedales',[T([(.12,.13,.29),(.15,.20,.28),(.19,.21,.285)],.007,8),T([(-.14,.02,.25),(-.17,.15,.255),(-.21,.17,.26)],.007,8),T([(-.12,-.10,.36),(-.19,-.15,.44),(-.235,-.13,.475)],.008,8)],steel)
add('cables',[T([(q*.20,.245,1.09),(q*.12,.36,1.0),(q*.05,.32,.86),(q*.03,.18,.70)],.0035,6) for q in(1,-1)]+[T([(.21,.245,1.08),(.15,.40,.92),(.075,.52,.58),(.055,.64,.35)],.0035,6)],rubber)
im=__import__('subprocess'); from PIL import ImageDraw,ImageFont; import glob
FT='/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
if not os.path.exists(FT): FT=(glob.glob('/usr/share/fonts/**/*old*.ttf',recursive=True)+glob.glob('/usr/share/fonts/**/*.ttf',recursive=True))[0]
i_=Image.new('RGB',(512,440),(236,234,224)); d=ImageDraw.Draw(i_); d.rectangle([6,6,505,433],outline=(20,20,20),width=7); f=ImageFont.truetype(FT,150)
for tx,y in(('VV',115),('317 M',310)): d.text((256,y),tx,font=f,fill=(18,18,20),anchor='mm')
i_.save(OUT+'plaque_moto.jpg'); pm=mat('plaque_moto',(1,1,1),.4,img=OUT+'plaque_moto.jpg')
V=np.array([[-.08,0,-.07],[.08,0,-.07],[.08,0,.07],[-.08,0,.07]])@rx(-12).T+[0,-.9905,.60]; add('plaque',[fix(V,[[0,1,2,3]],np.tile(rx(-12)@np.array([0,-1,0]),(4,1)),np.array([[1,0],[0,0],[0,1],[1,1]],float)*1.)],pm)
root=bpy.data.objects.new('moto_taxi',None); bpy.context.collection.objects.link(root); dr=bpy.data.objects.new('direction',None); bpy.context.collection.objects.link(dr); dr.parent=root; dr.location=B(hd[None])[0]
for n,o in O.items():
    pv=np.array(o['pv'],float); del o['pv']; me=o.data; co=np.zeros(len(me.vertices)*3); me.vertices.foreach_get('co',co); off=B(pv[None])[0]; me.vertices.foreach_set('co',(co.reshape(-1,3)-off).astype(np.float32).ravel()); st=tuple(pv)==tuple(hd) or n.startswith('roue_avant')
    if n.endswith(('_jante','_moyeu')) and n.startswith('roue'): o.parent=O[n.rsplit('_',1)[0]]
    elif st: o.parent=dr; o.location=off-B(hd[None])[0]
    else: o.parent=root; o.location=off
bpy.ops.wm.save_as_mainfile(filepath='/tmp/work/glb/moto_taxi.blend'); print('TRI',sum(sum(len(q.vertices)-2 for q in o.data.polygons) for o in O.values())); export('/tmp/work/glb/moto_taxi.glb')
