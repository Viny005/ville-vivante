import bpy,sys,math
from math import radians as R
bpy.ops.wm.read_factory_settings(use_empty=True)
import scene; from decor import *
k=sys.argv[1]; q=float(sys.argv[2]) if len(sys.argv)>2 else .4; Wd=lambda w,h:(int(w*q),int(h*q)); spp=20 if q<.6 else 56; O=f'/tmp/work/out/s_{k}.png'
def person(n,at,rot,clip,f,sm=1,**e):
    a,o,ac=bring(n); pose(a,ac,clip,f); a.location=at; a.rotation_mode='XYZ'; a.rotation_euler=(0,0,R(rot)); expr(o,**e); smooth(o,sm); return a,o
if k=='casting':
    street(4.2,wet=.35)
    L=[('eboa_notable','Repos-loop',0,{'sourire':.35}),('nadia','Marche_1m05-loop',3,{'sourire':.4}),('idriss','Repos-loop',30,{}),('ngo_vendeuse','Conversation-loop',45,{'sourire':.7,'parle_E':.3}),('barthelemy_taximan','Conversation-loop',112,{'sourire':.35}),('junior_ecolier','Salut',28,{'sourire':.9}),('maya','Telephone_main_droite-loop',0,{'sourire':.25}),('rodrigue_bendskineur','Repos-loop',90,{'sourire':.4}),('tchoumi_affaires','Marche_1m05-loop',18,{})]
    for i,(n,c,f,e) in enumerate(L): person(n,((4-i)*.83,1.3+.32*(i%2),0),180+[ -8,6,-4,14,-16,4,8,-6,10][i],c,f,**e)
    shot(O,((.3,-6.6,1.35),(0,1.4,.96),37),*Wd(2400,1100),spp)
if k in('maya','barthelemy_taximan','ngo_vendeuse','nadia','eboa_notable','rodrigue_bendskineur'):
    street(3.2,wet=.2); a,o=person(k,(0,0,0),180+18,'Repos-loop',0,2,sourire={'maya':.35,'ngo_vendeuse':.55,'barthelemy_taximan':.25}.get(k,.2)); h=(a.matrix_world@a.pose.bones['head'].head)
    scene.area((-1.1,-1.3,h.z+.6),h,.9,26,(1,.93,.85)); shot(O,((.12,-1.55,h.z+.08),(0,0,h.z+.045),85,2.8),*Wd(960,1200),spp+20,.25)
if k=='expressions':
    street(3.2,wet=.2); a,o=person('nadia',(0,0,0),180+8,'Repos-loop',0,1); h=(a.matrix_world@a.pose.bones['head'].head).copy(); scene.area((-1.1,-1.3,h.z+.6),h,.9,24,(1,.93,.85))
    for i,(n,v) in enumerate([('neutre',0),('sourire',1),('surprise',.9),('colere',1),('tristesse',1),('peur',.9),('douleur',.9),('parle_O',1)]):
        expr(o,**{x:0 for x in('sourire','surprise','colere','tristesse','peur','douleur','parle_O')}); expr(o,**{n:v}); shot(f'/tmp/work/out/e_{i}.png',((.05,-1.5,h.z+.08),(0,0,h.z+.055),95),*Wd(560,640),spp+10,.25)
def taxi(at=(0,0,0),rot=0,n='taxi'):
    r,o,_=bring(n); r.location=at; r.rotation_euler=(0,0,R(rot)); return r,o
def ride(ch,car,at,clip,f=0,**e):
    a,o=person(ch,at,180,clip,f,1,**e); a.parent=car; return a,o
if k=='taxi':
    street(4.6,wet=.75); r,o=taxi((.1,1.75,0),20); ride('barthelemy_taximan',r,(.35,.10,.265),'Conduite_voiture-loop',0,sourire=.3)
    person('ngo_vendeuse',(2.35,2.9,.02),180+38,'Conversation-loop',45,sourire=.7,parle_A=.3); person('junior_ecolier',(3.0,3.2,.02),180+48,'Repos-loop',0,sourire=.5); person('tchoumi_affaires',(-2.6,3.6,.02),90,'Marche_1m05-loop',18)
    shot(O,((-2.75,-4.1,1.30),(.25,1.55,.78),40),*Wd(2400,1350),spp,.35)
if k=='moto':
    street(4.6,wet=.6); r,o,_=bring('moto_taxi'); r.location=(0,1.2,0); r.rotation_euler=(0,0,R(52)); ride('rodrigue_bendskineur',r,(0,.28,0),'Conduite_moto-loop',0,sourire=.4)
    shot(O,((-1.75,-2.0,1.25),(-.05,1.2,.80),45),*Wd(1800,1350),spp,.35)
if k=='degats':
    street(4.6,wet=.5); r,o=taxi((0,1.6,0),16)
    expr(o,degat_avant=.8,degat_gauche=0,degat_droite=.5)
    g=lambda n:[x for x in o if x.name.split('.')[0]==n][0]; 
    with bpy.data.libraries.load('/tmp/work/glb/taxi.blend') as (S_,D_): D_.materials=['vitre_brisee']
    m=D_.materials[0]
    for n in('parebrise','porte_avant_d_vitre'): g(n).data.materials[0]=m
    g('capot').rotation_euler[0]=-.06; shot(O,((-3.1,-4.0,1.5),(-.2,1.3,.62),42),*Wd(2000,1125),spp,.35)
if k=='ouvert':
    street(4.6,wet=.5); r,o=taxi((-.2,1.5,0),-22); g=lambda n:[x for x in o if x.name.split('.')[0]==n][0]
    for n,s in(('porte_avant_g',-1),('porte_arriere_g',-1)): g(n).rotation_euler[2]=s*R(62)
    g('coffre').rotation_euler[0]=.95; shot(O,((3.6,-3.9,1.75),(.2,1.5,.62),38),*Wd(2000,1125),spp,.35)
if k=='habitacle':
    street(4.6,wet=.5); r,o=taxi((0,0,0),0); ride('barthelemy_taximan',r,(.35,.10,.265),'Conduite_voiture-loop',0); shot(O,((-.42,.28,1.16),(.27,-.52,.90),17),*Wd(2000,1125),spp+30,2.2)
