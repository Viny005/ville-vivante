"""Animations originales du projet, calculées (cinématique inverse pour les appuis). 30 i/s."""
import bpy, math, numpy as np
from mathutils import Matrix, Vector, Quaternion, Euler
FPS=30; S=math.sin; C=math.cos; PI=math.pi; R=math.radians
X,Y,Z=Vector((1,0,0)),Vector((0,1,0)),Vector((0,0,1))
def q(ax,deg): return Quaternion(ax,R(deg))
class Rig:
    def __init__(s,arm):
        s.a=arm; s.rest={b.name:b.matrix_local.to_quaternion() for b in arm.data.bones}
        H=lambda n:arm.data.bones[n].head_local.copy(); s.H=H
        s.hipz=H('thigh_r').z; s.l1=(H('calf_r')-H('thigh_r')).length; s.l2=(H('foot_r')-H('calf_r')).length; s.ank=H('foot_r').z
        s.thz=H('thigh_r').z-H('pelvis').z; s.pel=H('pelvis')
        s.p1=R(0);d=H('calf_r')-H('thigh_r'); s.a1=math.atan2(d.y,-d.z); d=H('foot_r')-H('calf_r'); s.a2=math.atan2(d.y,-d.z)
        s.k=(s.l1+s.l2)/.84
        for b in arm.pose.bones: b.rotation_mode='QUATERNION'
        # bras de la pose A vers le corps
        s.down={}
        for sd,sg in(('r',1),('l',-1)):
            u=(H('lowerarm_'+sd)-H('upperarm_'+sd)).normalized(); f=(H('hand_'+sd)-H('lowerarm_'+sd)).normalized()
            t=Vector((sg*.13,.02,-1)).normalized(); s.down[sd]=(u.rotation_difference(t), f.rotation_difference(Vector((sg*.04,.16,-1)).normalized()))
    def start(s,name,n,loop):
        s.act=bpy.data.actions.new(name+('-loop' if loop else '')); s.a.animation_data_create(); s.a.animation_data.action=s.act; s.act.use_fake_user=True; s.n=n; s.prev={}
    def key(s,f,pose,loc=None,rootz=None):
        """pose : os -> rotation monde relative au repos (quaternion absolu, hiérarchie comprise pour les bras)"""
        for b in s.a.pose.bones:
            r=pose.get(b.name)
            if r is None: loc_q=Quaternion()
            else: loc_q=s.rest[b.name].inverted()@r@s.rest[b.name]
            p=s.prev.get(b.name)
            if p and p.dot(loc_q)<0: loc_q.negate()
            s.prev[b.name]=loc_q; b.rotation_quaternion=loc_q; b.keyframe_insert('rotation_quaternion',frame=f)
        pb=s.a.pose.bones['pelvis']; v=Vector(loc or (0,0,0)); pb.location=s.rest['pelvis'].inverted()@v; pb.keyframe_insert('location',frame=f)
    def leg(s,p,sd,dy,h,pitch,pel_loc=(0,0,0),pelq=Quaternion(),abd=0):
        """cheville à dy en avant, h au-dessus du sol ; pitch absolu du pied (deg, + = pointe levée)"""
        hip=s.H('thigh_'+sd)-s.pel; hip=pelq@hip+s.pel+Vector(pel_loc)
        ty=s.H('foot_'+sd).y+dy-hip.y; tz=s.ank+h-hip.z
        L=min(math.hypot(ty,tz),(s.l1+s.l2)*.998); base=math.atan2(ty,-tz)
        ca=max(-1,min(1,(s.l1**2+L*L-s.l2**2)/(2*s.l1*L))); cb=max(-1,min(1,(s.l1**2+s.l2**2-L*L)/(2*s.l1*s.l2)))
        th=base+math.acos(ca); kn=PI-math.acos(cb); sh=th-kn
        tq=Quaternion(X,th-s.a1); sq=Quaternion(X,sh-s.a2); fq=Quaternion(X,R(pitch))
        sg=1 if sd=='r' else -1
        if abd: tq=q(Y,-sg*abd)@tq; sq=q(Y,-sg*abd)@sq
        p['thigh_'+sd]=pelq.inverted()@tq; p['calf_'+sd]=tq.inverted()@sq; p['foot_'+sd]=sq.inverted()@fq
    def arm(s,p,sd,swing=0,elbow=15,out=0,twist=0,hand=0,wrist=None,fore=0):
        """swing = bras vers l'avant, out = écart, twist = rotation interne, elbow = flexion"""
        sg=1 if sd=='r' else -1; d,f=s.down[sd]
        up=q(X,swing)@q(Y,-sg*out)
        U=up@q(Z,sg*twist)@d; F=up@q(Z,sg*twist)@q(X,elbow)@f
        F=F
        # l'épaule suit le bras : elle s'abaisse le long du corps, elle remonte bras levé
        cl=q(Y,sg*(9-.16*abs(swing)-.12*out)); p['clavicle_'+sd]=cl
        p['upperarm_'+sd]=cl.inverted()@U; p['lowerarm_'+sd]=U.inverted()@F
        p['hand_'+sd]=F.inverted()@(up@q(Z,sg*twist)@q(X,elbow+hand)@q(Z,sg*(70 if wrist is None else wrist))@f)
    def reach(s,p,loc,sd,target,pole=(.5,-.3,-1),hand=(0,.75,-.55),croise=False,travers=None):
        """IK du bras : poignet au point cible (repère du personnage). croise : la main passe de l'autre
        côté du corps ; travers : direction voulue de l'auriculaire vers l'index."""
        for b in s.a.pose.bones:
            q_=p.get(b.name); b.rotation_quaternion=s.rest[b.name].inverted()@q_@s.rest[b.name] if q_ else Quaternion()
        s.a.pose.bones['pelvis'].location=s.rest['pelvis'].inverted()@Vector(loc); s.a.animation_data.action=None; bpy.context.view_layer.update()
        pb=s.a.pose.bones; sg=1 if sd=='r' else -1; A=pb['upperarm_'+sd].head.copy(); Pd=pb['clavicle_'+sd].matrix.to_quaternion()@s.rest['clavicle_'+sd].inverted(); T=Vector(target); T.x=sg*(T.x if croise else abs(T.x))
        H=s.H; u=H('lowerarm_'+sd)-H('upperarm_'+sd); f=H('hand_'+sd)-H('lowerarm_'+sd); a,b=u.length,f.length; d=T-A; L=min(d.length,(a+b)*.995); d.normalize(); po=Vector((pole[0]*sg,pole[1],pole[2])); po=(po-d*po.dot(d)).normalized()
        ca=(a*a+L*L-b*b)/(2*a*L); el=A+d*a*ca+po*a*math.sqrt(max(0,1-ca*ca)); U=u.rotation_difference(el-A); F_=f.rotation_difference(A+d*L-el)
        hv=H('middle_01_'+sd)-H('hand_'+sd); hd=Vector((hand[0]*sg,hand[1],hand[2])); Hq=hv.rotation_difference(hd); k=H('index_01_'+sd)-H('pinky_01_'+sd); k2=Hq@k; want=Vector((-sg,0,.12)) if travers is None else Vector((sg*travers[0],travers[1],travers[2])); want=(want-hd.normalized()*want.dot(hd.normalized())); k2=k2-hd.normalized()*k2.dot(hd.normalized()); Hq=k2.rotation_difference(want)@Hq
        p['upperarm_'+sd]=Pd.inverted()@U; p['lowerarm_'+sd]=U.inverted()@F_; p['hand_'+sd]=F_.inverted()@Hq; s.a.animation_data.action=s.act
    def fingers(s,p,sd,c,idx=None):
        for i,fn in enumerate(('index','middle','ring','pinky')):
            v=idx if (idx is not None and fn=='index') else c
            for j in(1,2,3):
                b=f'{fn}_0{j}_{sd}'; h=s.a.data.bones[b]; hv=s.H('hand_'+sd); a=(s.H('pinky_01_'+sd)-s.H('index_01_'+sd)).normalized()
                p[b]=q(a,(1 if sd=='l' else -1)*v*(.8 if j==1 else 1)*(1 if sd=='l' else 1))
        a=(s.H('hand_'+sd)-s.H('middle_01_'+sd)).normalized()
    def torso(s,p,pel=Quaternion(),lean=0,twist=0,side=0,head=0,hturn=0,hside=0):
        p['pelvis']=pel
        for b,w in(('spine_01',.3),('spine_02',.35),('spine_03',.35)): p[b]=q(X,-lean*w)@q(Z,twist*w)@q(Y,side*w)
        p['neck_01']=q(X,head*.4)@q(Z,hturn*.4)@q(Y,hside*.4); p['head']=q(X,head*.6)@q(Z,hturn*.6)@q(Y,hside*.6)
def lerpk(ks,t):
    """clés [(t,v)] périodiques, cosinus"""
    for (a,u),(b,v) in zip(ks,ks[1:]):
        if a<=t<=b: w=(t-a)/(b-a); w=w*w*(3-2*w); return u+(v-u)*w
    return ks[-1][1]
def gait(r,name,speed,T,st,lift,bob,lean,arm_sw,elb,tw,crouch,limp=0,fem=0,toe=22,apres=None):
    n=round(T*FPS); T=n/FPS; r.start(name,n,True); D=speed*T*st
    for f in range(n+1):
        t=f/n; p={}
        ph={'r':t%1,'l':(t+.5)%1}
        z=-crouch-bob*C(4*PI*t-(.5 if speed>2.5 else 0)*PI*2*st*0) - (limp*.03*max(0,S(2*PI*t)))
        swx=.018*S(2*PI*(t+.0))*(1 if speed<2.5 else .5)*(1+fem)
        yaw=5*C(2*PI*t); roll=(3+3*fem)*S(2*PI*t)*(1 if speed<2.5 else .6)
        pel=q(X,-lean*.35)@q(Z,yaw)@q(Y,roll); loc=(swx,0,z)
        for sd in('r','l'):
            u=ph[sd]; s2=1-.35*limp if sd=='l' else 1; d=D*s2
            if u<st: w=u/st; dy=d*(.5-w); h=0; pit=lerpk([(0,14 if speed<2.5 else 4),(.16,0),(.62,0),(1,-toe)],w); h=max(0,(-pit)/toe)**1.4*.085*(toe/22) if pit<0 else 0
            else:
                w=(u-st)/(1-st); e=w*w*(3-2*w)
                over=.10*D*S(PI*w)*(1 if w<.5 else .7)
                dy=-d*.5+d*e+over*(w-.5)*2*.3; h=lift*S(PI*w**.85)*(1-.3*limp)+(1-w)**2*.085*(toe/22); pit=lerpk([(0,-toe),(.35,-toe*1.3),(.75,8),(1,14 if speed<2.5 else 4)],w)
            r.leg(p,sd,dy,h,pit,loc,pel,abd=-1.5+1*limp)
        r.torso(p,pel,lean*.65,-yaw-tw*C(2*PI*t),-roll*.9+(4*limp*S(2*PI*t)),lean*.6+(-8 if limp else 0),tw*C(2*PI*t)*.8,0)
        for sd,sg in(('r',-1),('l',1)):
            a=arm_sw*C(2*PI*t)*sg
            r.arm(p,sd,a+(4 if speed<2.5 else 8),elb+max(0,a)*.45,3,0 if speed<2.5 else 12); r.fingers(p,sd,22 if speed<2.5 else 55)
        if limp: r.arm(p,'l',18,52,-4,35); r.fingers(p,'l',30)
        if apres: apres(p,loc,t)
        r.key(f,p,loc)
def stand(r,p,t,w=1):
    b=S(2*PI*t); loc=(.012*S(2*PI*t)*w,0,-.012); pel=q(Y,1.2*S(2*PI*t)*w)
    for sd in('r','l'): r.leg(p,sd,.02 if sd=='r' else -.03,0,0,loc,pel,abd=-3)
    return loc,pel,b
def make(arm,fem=0,quotidien=False):
    r=Rig(arm)
    gait(r,'Marche_1m05',1.05,1.14,.62,.055,.011,2,19,14,4,.022,fem=fem)
    gait(r,'Marche_1m40',1.40,1.02,.61,.06,.015,3,25,17,5,.03,fem=fem)
    gait(r,'Trot_3m20',3.2,.74,.37,.20,.030,8,34,75,8,.055,fem=fem*.4,toe=30)
    gait(r,'Course_5m60',5.6,.62,.26,.34,.036,13,36,82,11,.07,fem=fem*.3,toe=34)
    gait(r,'Marche_blesse',.55,1.35,.70,.03,.010,8,8,20,2,.035,limp=1)
    # Charge portée sur la tête : buste droit, tête immobile, une main la tient
    ht=r.H('head').z
    def charge(p,loc,t):
        r.torso(p,p['pelvis'],-1.5,-2*C(2*PI*t),-1.4*S(2*PI*t),1.5,0,0); r.reach(p,loc,'r',(.235,.03,ht+.235),pole=(1,-.25,-.35),hand=(-.55,.15,.6)); r.fingers(p,'r',18)
    gait(r,'Marche_charge_tete',1.05,1.12,.63,.05,.008,0,17,14,2,.020,fem=max(fem,.5),apres=charge)
    # Repos : respiration, transfert de poids, regard
    n=180; r.start('Repos',n,True)
    for f in range(0,n+1,3):
        t=f/n; p={}; loc,pel,_=stand(r,p,t); br=S(2*PI*t*3)
        r.torso(p,pel,-1+br*.8,2*S(2*PI*t),-1.2*S(2*PI*t),1-br*.5,14*S(2*PI*t+.6)*max(0,S(2*PI*t)),2*S(2*PI*t))
        for sd in('r','l'): r.arm(p,sd,2+br,16,3+br*.4,6); r.fingers(p,sd,24)
        r.key(f,p,loc)
    # Conversation : gestes de la main droite puis des deux mains
    n=150; r.start('Conversation',n,True)
    for f in range(0,n+1,2):
        t=f/n; p={}; loc,pel,_=stand(r,p,t); g=S(PI*min(1,max(0,(t-.05)/.5)))**.6 if .05<t<.55 else 0; g2=S(PI*(t-.55)/.4)**.7 if .55<t<.95 else 0; b=S(2*PI*t*6)
        r.torso(p,pel,1+2*g2,4*S(2*PI*t),0,-2+4*S(2*PI*t*5)*max(g,g2),7*S(2*PI*t),4*S(2*PI*t*2))
        r.arm(p,'r',4+30*g+20*g2+5*b*g,18+68*g+58*g2+10*b*max(g,g2),4+7*g+6*g2,6-16*g-8*g2,wrist=70-85*max(g,g2)); r.fingers(p,'r',24-14*g)
        r.arm(p,'l',4+20*g2,18+58*g2+10*b*g2,4+6*g2,6-8*g2,wrist=70-85*g2); r.fingers(p,'l',24-12*g2); r.key(f,p,loc)
    n=60; r.start('Salut',n,False)
    for f in range(0,n+1,2):
        t=f/n; p={}; loc,pel,_=stand(r,p,t,.4); g=min(1,t/.22,(1-t)/.22); g=g*g*(3-2*g); wv=S(2*PI*t*4)*g
        r.torso(p,pel,0,-3*g,0,2*g,0,3*g); r.arm(p,'r',3+48*g,16+84*g,3+26*g+8*wv,6-20*g,hand=0,wrist=70-80*g); r.fingers(p,'r',24*(1-g)); r.arm(p,'l',3,16,3,6); r.fingers(p,'l',24); r.key(f,p,loc)
    n=120; r.start('Telephone_main_droite',n,True)
    for f in range(0,n+1,3):
        t=f/n; p={}; loc,pel,_=stand(r,p,t); b=S(2*PI*t)
        r.torso(p,pel,3,0,0,-20+b,-5,0); r.arm(p,'r',24,82+b,2,24,wrist=-60); r.fingers(p,'r',38); r.arm(p,'l',3,16,3,6); r.fingers(p,'l',24); r.key(f,p,loc)
    # Appel : téléphone à l'oreille, l'autre main accompagne
    n=180; r.start('Appel_telephone',n,True)
    for f in range(0,n+1,3):
        t=f/n; p={}; loc,pel,_=stand(r,p,t); g=max(0,S(2*PI*t*2))**.7*(1 if t<.5 else .4); b=S(2*PI*t*7)
        r.torso(p,pel,1,5*S(2*PI*t),0,3+1.5*b*g,-6+7*S(2*PI*t),7); r.reach(p,loc,'r',(.150,.045,ht-.050),pole=(.8,-.05,-1),hand=(-.30,-.12,.95)); r.fingers(p,'r',44)
        r.arm(p,'l',4+24*g,18+62*g+7*b*g,4+6*g,6-8*g,wrist=70-80*g); r.fingers(p,'l',24-14*g); r.key(f,p,loc)
    # Négociation : refus de la tête, paumes ouvertes, puis main tendue vers la marchandise
    n=180; r.start('Negociation',n,True)
    for f in range(0,n+1,2):
        t=f/n; p={}; loc,pel,_=stand(r,p,t); e=lambda a,b_:S(PI*min(1,max(0,(t-a)/(b_-a))))**.6 if a<t<b_ else 0
        g=e(.03,.38); k=e(.45,.92); b=S(2*PI*t*9)
        r.torso(p,pel,1+5*k,6*k,2*g,-2+9*k,13*S(2*PI*(t-.03)/.35*2.5)*g-9*k,4*g)
        r.arm(p,'r',4+26*g+46*k,18+74*g+22*k+6*b*k,4+17*g,6-26*g+4*k,wrist=70-112*g-70*k); r.arm(p,'l',4+26*g,18+74*g,4+17*g,6-26*g,wrist=70-112*g)
        r.fingers(p,'r',24-20*max(g,k)); r.fingers(p,'l',24-20*g); r.key(f,p,loc)
    n=96; r.start('Rire',n,True)
    for f in range(0,n+1,2):
        t=f/n; p={}; loc,pel,_=stand(r,p,t); g=.55+.45*S(2*PI*t-.6); b=S(2*PI*t*9)*g
        r.torso(p,pel,3+9*g+1.6*b,4*S(2*PI*t),0,12*g-10-2*b,6*S(2*PI*t),4); r.arm(p,'r',16+10*g,86+14*g,2,30,wrist=20); r.arm(p,'l',4+4*g,20+8*g,5,6); r.fingers(p,'r',26); r.fingers(p,'l',22); r.key(f,p,loc)
    # Assis sur un banc de 45 cm, et passage debout / assis
    def assise(g,b=0,t=0):
        p={}; e=g*g*(3-2*g); loc=(0,-.36*r.k*e,-(r.hipz-(.45+.085)*1.0)*e-.012); pen=30*S(PI*g); pel=q(X,-pen*.5+6*e)
        for sd,sg in(('r',1),('l',-1)): r.leg(p,sd,.045*sg+.02*e,0,0,loc,pel,abd=1+6*e)
        r.torso(p,pel,pen*.5+4*e+b,2*b,0,-pen*.4+3*b,12*S(2*PI*t),0)
        for sd in('r','l'):   # mains posées sur les cuisses
            r.arm(p,sd,3+14*S(PI*g),16+20*S(PI*g),3,6); u={k:p[k+'_'+sd].copy() for k in('upperarm','lowerarm','hand')}
            if e>0:
                r.reach(p,loc,sd,(.135,-.045*r.k,.045+.535+.085),pole=(.9,-.8,-.5),hand=(-.12,.85,-.22))
                for k in u: p[k+'_'+sd]=u[k].slerp(p[k+'_'+sd],e)
            r.fingers(p,sd,20)
        return p,loc
    n=150; r.start('Assis',n,True)
    for f in range(0,n+1,3): t=f/n; p,loc=assise(1,S(2*PI*t*2)*.8,t); r.key(f,p,loc)
    n=42; r.start('S_asseoir',n,False)
    for f in range(n+1): p,loc=assise(f/n); r.key(f,p,loc)
    # Mécanicien penché sur un moteur : les mains travaillent à 85 cm
    n=120; r.start('Reparer',n,True)
    for f in range(0,n+1,2):
        t=f/n; p={}; loc=(0,-.10*r.k,-.035); pel=q(X,-22)
        for sd,sg in(('r',1),('l',-1)): r.leg(p,sd,.05*sg,0,0,loc,pel,abd=4)
        r.torso(p,pel,24,3*S(2*PI*t),0,-14+3*S(4*PI*t),10*S(2*PI*t),0)
        r.reach(p,loc,'r',(.13+.03*S(6*PI*t),.50*r.k,.93*r.k+.03*C(6*PI*t)),pole=(.9,-.3,-.5),hand=(-.15,.85,-.5)); r.reach(p,loc,'l',(.17,.47*r.k+.02*S(4*PI*t),.95*r.k),pole=(.9,-.3,-.5),hand=(-.2,.85,-.45))
        for sd in('r','l'): r.fingers(p,sd,38)
        r.key(f,p,loc)
    # Pousser un véhicule : bras tendus, petits pas appuyés (0,80 m/s)
    def pousse(p,loc,t):
        r.torso(p,p['pelvis'],24,2*S(2*PI*t),0,-20,0,0)
        for sd in('r','l'): r.reach(p,loc,sd,(.21,.62*r.k,1.02*r.k),pole=(.9,-.4,-.4),hand=(-.05,.45,.9)); r.fingers(p,sd,6)
    gait(r,'Pousser',.80,1.05,.66,.05,.012,4,17,14,2,.018,fem=0,apres=pousse)
    # Passager assis derrière le conducteur de moto, mains sur les cuisses
    n=120; r.start('Passager_moto',n,True); zs=-(r.hipz-.97)
    for f in range(0,n+1,3):
        t=f/n; b=S(2*PI*t); p={}; loc=(0,0,zs+.004*S(2*PI*t*4)); pel=q(X,-3)
        for sd in('r','l'): r.leg(p,sd,.26,.30,2,loc,pel,abd=14)
        r.torso(p,pel,4,2*b,1.5*b,3,16*b,0)
        for sd in('r','l'): r.reach(p,loc,sd,(.165,.30,.985),pole=(.9,-.6,-.4),hand=(-.10,.85,-.25)); r.fingers(p,sd,24)
        r.key(f,p,loc)
    # À l'arrêt : un pied par terre
    for nom,haut,gui in(('Arret_moto',.93,(.315,.385,1.135)),('Arret_velo',.95,(.262,.425,1.065))):
        n=120; r.start(nom,n,True); zs=-(r.hipz-haut)
        for f in range(0,n+1,3):
            t=f/n; b=S(2*PI*t); p={}; loc=(-.035,0,zs); pel=q(X,-6)@q(Y,-3)
            r.leg(p,'l',.10,0,0,loc,pel,abd=16)
            if nom=='Arret_moto': r.leg(p,'r',.27,.215,2,loc,pel,abd=11)
            else: r.leg(p,'r',.20,.40,-6,loc,pel,abd=2)
            r.torso(p,pel,7,0,1,4+2*b,18*b,0)
            for sd in('r','l'): r.reach(p,loc,sd,gui,pole=(.9,-.5,-.6),hand=(-.05,.85,-.35)); r.fingers(p,sd,58)
            r.key(f,p,loc)
    n=64; r.start('Danse',n,True)
    for f in range(n+1):
        t=f/n; b=2*PI*t*2; p={}; loc=(.055*S(b),0,-.075-.025*C(2*b)); pel=q(Z,10*S(b))@q(Y,9*S(b))
        for sd,sg in(('r',1),('l',-1)): r.leg(p,sd,.03*sg,.035*max(0,-sg*S(b)),-10*max(0,-sg*S(b)),loc,pel,abd=4)
        r.torso(p,pel,5+3*C(2*b),-16*S(b),-12*S(b),3*C(2*b),6*S(b),7*S(b))
        for sd,sg in(('r',1),('l',-1)): r.arm(p,sd,26+17*S(b)*sg,84+14*C(2*b),20+7*S(b),18); r.fingers(p,sd,42)
        r.key(f,p,loc)
    # Conduite : assise, mains sur le volant
    n=120; r.start('Conduite_voiture',n,True); zs=-(r.hipz-.30*r.k)
    for f in range(0,n+1,3):
        t=f/n; b=S(2*PI*t); p={}; loc=(0,0,zs); pel=q(X,14)
        r.leg(p,'r',.70*r.k,.02,16+5*b,loc,pel,abd=3); r.leg(p,'l',.62*r.k,.02,12,loc,pel,abd=6)
        r.torso(p,pel,-4,0,0,-9,12*S(2*PI*t)*max(0,b),0)
        r.reach(p,loc,'r',(.165,.425,.575+.02*b),hand=(-.1,.75,.25)); r.reach(p,loc,'l',(-.165,.425,.575-.02*b),hand=(-.1,.75,.25)); r.fingers(p,'r',58); r.fingers(p,'l',58); r.key(f,p,loc)
    n=120; r.start('Conduite_moto',n,True); zs=-(r.hipz-.93)
    for f in range(0,n+1,3):
        t=f/n; b=S(2*PI*t); p={}; loc=(0,0,zs+.004*S(2*PI*t*4)); pel=q(X,-6)
        for sd in('r','l'): r.leg(p,sd,.27,.215,2,loc,pel,abd=11); r.fingers(p,sd,62)
        r.torso(p,pel,9,0,2*b,9,8*b,0)
        for sd in('r','l'): r.reach(p,loc,sd,(.315,.385,1.135),pole=(.9,-.5,-.6),hand=(-.05,.85,-.35))
        r.key(f,p,loc)
    # Vélo : les chevilles suivent les pédales, un tour de manivelle par boucle
    n=36; r.start('Conduite_velo',n,True); zs=-(r.hipz-1.02)
    for f in range(n+1):
        t=f/n; b=S(2*PI*t); p={}; loc=(.012*b,0,zs+.004*C(4*PI*t)); pel=q(X,-10)@q(Y,2.5*b)
        for sd,sg in(('r',0),('l',PI)):
            a=2*PI*t+sg; r.leg(p,sd,.195+.17*S(a)-.125-(r.H('foot_'+sd).y-r.H('thigh_'+sd).y)*0,.297+.17*C(a),-6-12*S(a+.6),loc,pel,abd=1); r.fingers(p,sd,60)
        r.torso(p,pel,13,-1.5*b,-2*b,14,5*S(2*PI*t),0)
        for sd in('r','l'): r.reach(p,loc,sd,(.262,.425,1.065),pole=(.8,-.5,-.6),hand=(-.05,.85,-.35))
        r.key(f,p,loc)
    n=48; r.start('Nage_crawl',n,True)
    for f in range(n+1):
        t=f/n; p={}; pel=q(X,-84)@q(Z,16*S(2*PI*t)); loc=(0,0,-r.pel.z+.0+.02*S(4*PI*t))
        p['pelvis']=pel
        for sd,sg in(('r',0),('l',.5)):
            k=S(2*PI*(t*3+sg)); p['thigh_'+sd]=q(X,4+16*k); p['calf_'+sd]=q(X,-12+12*k); p['foot_'+sd]=q(X,-48)
            u=(t+sg)%1; a=-360*u+170; r.arm(p,sd,a,18+62*max(0,S(2*PI*(u-.45))),8); r.fingers(p,sd,4)
        for b in('spine_01','spine_02','spine_03'): p[b]=q(X,4)@q(Z,4*S(2*PI*t))
        p['neck_01']=q(X,14)@q(Z,24*max(0,S(2*PI*t))); p['head']=q(X,10)@q(Z,28*max(0,S(2*PI*t))); r.key(f,p,loc)
    n=48; r.start('Escalade',n,True)
    for f in range(n+1):
        t=f/n; p={}; loc=(.03*S(2*PI*t),0,-.10+.03*C(4*PI*t)); pel=q(X,-6)@q(Y,5*S(2*PI*t))
        for sd,sg in(('r',1),('l',-1)):
            u=.5+.5*S(2*PI*t)*sg; r.leg(p,sd,.24,.12+.30*u,6,loc,pel,abd=9); v=1-u; r.arm(p,sd,118+36*v,64-44*v,8); r.fingers(p,sd,52)
        r.torso(p,pel,4,5*S(2*PI*t),5*S(2*PI*t),22,8*S(2*PI*t),0); r.key(f,p,loc)
    # Chute (réaction simple, à enchaîner avec un ragdoll) puis demande d'aide au sol
    def ground(t,g,r=r):
        p={}; e=g*g*(3-2*g); kz=-(r.hipz-.12*r.k)*e; loc=(0,-.32*e,kz-.012); pel=q(X,12*e)
        for sd,sg in(('r',0),('l',1)): r.leg(p,sd,(.58 if sg else .34)*r.k*e*1.0,0,8*e*(1 if sg else 0),loc,pel,abd=9*e)
        r.torso(p,pel,-10*S(PI*g)+14*e,0,0,-4+10*S(PI*g)-6*e,0,0)
        r.arm(p,'r',3-30*e+50*S(PI*g),16+10*e,3+24*e+20*S(PI*g),6); r.arm(p,'l',3+30*S(PI*g)+34*e,16+46*e,3+20*S(PI*g),6+20*e)
        for sd in('r','l'): r.fingers(p,sd,24-18*e)
        return p,loc
    n=36; r.start('Chute_arriere',n,False)
    for f in range(n+1):
        t=f/n; g=min(1,t/.62)**1.6; p,loc=ground(t,g); r.key(f,p,loc)
    n=36; r.start('Se_relever',n,False)
    for f in range(n+1):
        t=f/n; p,loc=ground(t,1-t); r.key(f,p,loc)
    n=90; r.start('Besoin_de_secours',n,True)
    for f in range(0,n+1,3):
        t=f/n; b=S(2*PI*t); p,loc=ground(0,1); r.arm(p,'l',62+16*S(4*PI*t),38,20,0,wrist=-10); p['head']=q(X,2+3*b)@q(Z,12*b); r.fingers(p,'l',6); r.key(f,p,loc)
    n=24; r.start('Impact_leger',n,False)
    for f in range(n+1):
        t=f/n; g=S(PI*min(1,t**.6)); p={}; loc=(.03*g,-.06*g,-.012-.05*g); pel=q(Z,8*g)
        r.leg(p,'r',.02,0,0,loc,pel); r.leg(p,'l',-.03-.12*g,0,-8*g,loc,pel); r.torso(p,pel,12*g,16*g,8*g,-14*g,14*g,8*g)
        for sd in('r','l'): r.arm(p,sd,3+28*g,16+44*g,3+10*g,6+14*g); r.fingers(p,sd,24)
        r.key(f,p,loc)
    if quotidien:   # rangés à part du modèle, voir gestes.py
        import anims_quotidien; anims_quotidien.make(r)
    arm.animation_data.action=None
    for b in arm.pose.bones: b.rotation_quaternion=(1,0,0,0); b.location=(0,0,0)
    return r
def use(arm,name,frame):
    a=bpy.data.actions[name]; arm.animation_data.action=a
    if hasattr(arm.animation_data,'action_slot') and a.slots: arm.animation_data.action_slot=a.slots[0]
    bpy.context.scene.frame_set(frame)
