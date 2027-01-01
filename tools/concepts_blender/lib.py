import os, sys, bpy, math, random, numpy as np
from mathutils import Vector, Matrix
R=random.Random(7); C=bpy.context; D=bpy.data
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s=C.scene; s.render.engine='CYCLES'; s.cycles.device='CPU'; return s
def srgb(h):
    h=h.lstrip('#'); v=[int(h[i:i+2],16)/255 for i in (0,2,4)]
    return tuple((c/12.92 if c<=.04045 else ((c+.055)/1.055)**2.4) for c in v)+(1,)
class M:
    """petit assistant de noeuds"""
    def __init__(s,name):
        s.m=D.materials.new(name); 
        try: s.m.use_nodes=True
        except Exception: pass
        s.t=s.m.node_tree; s.t.nodes.clear()
        s.b=s.n('ShaderNodeBsdfPrincipled'); s.o=s.n('ShaderNodeOutputMaterial'); s.l(s.b.outputs[0],s.o.inputs[0])
        s.pos=s.n('ShaderNodeNewGeometry').outputs['Position']
    def n(s,t,**k):
        x=s.t.nodes.new(t)
        for a,b in k.items(): setattr(x,a,b)
        return x
    def l(s,a,b): s.t.links.new(a,b)
    def put(s,sock,v):
        if isinstance(v,bpy.types.NodeSocket): s.l(v,sock)
        else: sock.default_value=v
    def scale(s,vec,xyz):
        x=s.n('ShaderNodeVectorMath',operation='MULTIPLY'); s.l(vec,x.inputs[0]); x.inputs[1].default_value=xyz; return x.outputs[0]
    def noise(s,sc,det=6,rough=.6,xyz=(1,1,1),dist=0,vec=None):
        x=s.n('ShaderNodeTexNoise'); s.l(s.scale(vec or s.pos,xyz),x.inputs['Vector'])
        x.inputs['Scale'].default_value=sc; x.inputs['Detail'].default_value=det; x.inputs['Roughness'].default_value=rough; x.inputs['Distortion'].default_value=dist
        return x.outputs[0]
    def ramp(s,f,a,b,smooth=True):
        x=s.n('ShaderNodeMapRange',interpolation_type='SMOOTHSTEP' if smooth else 'LINEAR'); s.l(f,x.inputs[0]); x.inputs[1].default_value=a; x.inputs[2].default_value=b; return x.outputs[0]
    def math(s,op,a,b=0.):
        x=s.n('ShaderNodeMath',operation=op); s.put(x.inputs[0],a); s.put(x.inputs[1],b); return x.outputs[0]
    def mix(s,f,a,b):
        x=s.n('ShaderNodeMix',data_type='RGBA'); s.put(x.inputs[0],f); s.put(x.inputs[6],a); s.put(x.inputs[7],b); return x.outputs[2]
    def fmix(s,f,a,b):
        x=s.n('ShaderNodeMix',data_type='FLOAT'); s.put(x.inputs[0],f); s.put(x.inputs[2],a); s.put(x.inputs[3],b); return x.outputs[0]
    def xyz(s,i):
        x=s.n('ShaderNodeSeparateXYZ'); s.l(s.pos,x.inputs[0]); return x.outputs[i]
    def bump(s,h,st=.3,d=.01):
        x=s.n('ShaderNodeBump'); s.l(h,x.inputs['Height']); x.inputs['Strength'].default_value=st; x.inputs['Distance'].default_value=d; s.l(x.outputs[0],s.b.inputs['Normal']); return x
    def set(s,**k):
        nm=dict(col='Base Color',rough='Roughness',metal='Metallic',spec='Specular IOR Level',trans='Transmission Weight',em='Emission Color',es='Emission Strength',coat='Coat Weight',alpha='Alpha')
        for a,v in k.items(): s.put(s.b.inputs[nm[a]],v)
        return s
_c={}
def cached(f):
    def g(*a,**k):
        key=(f.__name__,a,tuple(sorted(k.items())))
        if key not in _c: _c[key]=f(*a,**k)
        return _c[key]
    return g
@cached
def plaster(h,grime=.6,seed=0):
    m=M('enduit'+h); 
    off=m.n('ShaderNodeVectorMath',operation='ADD'); m.l(m.pos,off.inputs[0]); off.inputs[1].default_value=(seed*13.1,seed*7.7,0); p=off.outputs[0]
    big=m.noise(.6,8,.65,vec=p); fine=m.noise(14,5,.6,vec=p)
    streak=m.noise(5,5,.6,(1,1,.05),.3,vec=p)
    z=m.xyz(2)
    base=m.mix(m.ramp(big,.35,.7),srgb(h),tuple(c*.72 for c in srgb(h)[:3])+(1,))
    s=m.math('MULTIPLY',m.ramp(streak,.56,.85),grime*.55)
    c=m.mix(s,base,srgb('#4a463c'))
    foot=m.math('MULTIPLY',m.ramp(z,1.1,.0),m.ramp(big,.25,.6))
    c=m.mix(m.math('MULTIPLY',foot,.8*grime+.1),c,srgb('#5b4333'))
    peel=m.ramp(m.noise(1.7,9,.7,vec=p),.68-.08*grime,.70-.08*grime)
    c=m.mix(m.math('MULTIPLY',peel,grime),c,srgb('#8d877c'))
    h_=m.math('SUBTRACT',m.math('MULTIPLY',fine,.25),m.math('MULTIPLY',peel,.5))
    m.bump(h_,.5,.012); m.set(col=c,rough=m.fmix(s,.82,.95),spec=.25); return m.m
@cached
def concrete(h='#8f8a80',wet=0.):
    m=M('beton'); a=m.noise(1.3,9,.65); f=m.noise(30,4,.6); st=m.ramp(m.noise(4,5,.6,(1,1,.06)),.5,.75)
    c=m.mix(m.ramp(a,.3,.7),srgb(h),tuple(x*.55 for x in srgb(h)[:3])+(1,)); c=m.mix(m.math('MULTIPLY',st,.6),c,srgb('#39372f'))
    m.bump(m.math('ADD',f,a),.4,.01); m.set(col=c,rough=m.fmix(m.ramp(a,.4,.6),.85-wet*.6,.9-wet*.2)); return m.m
@cached
def ground(kind,wet=.5,lvl=.5):
    m=M('sol'+kind); big=m.noise(.28,7,.55,dist=.4); mid=m.noise(2.2,8,.62); fine=m.noise(70,3,.6)
    if kind=='asphalte':
        a,b=srgb('#4b4a48'),srgb('#34332f'); dirt=srgb('#7a5a42'); fs=.5
    else: a,b=srgb('#a8683d'),srgb('#7a4a2a'); dirt=srgb('#a97850'); fs=.8
    c=m.mix(m.ramp(mid,.3,.7),a,b); c=m.mix(m.math('MULTIPLY',m.ramp(m.noise(.7,8,.7),.5,.72),.7),c,dirt)
    v=m.n('ShaderNodeTexVoronoi',voronoi_dimensions='2D',feature='DISTANCE_TO_EDGE')
    w=m.n('ShaderNodeVectorMath',operation='ADD'); nn=m.n('ShaderNodeTexNoise'); nn.inputs['Scale'].default_value=1.5; m.l(m.pos,nn.inputs['Vector']); m.l(m.pos,w.inputs[0]); m.l(nn.outputs[1],w.inputs[1])
    m.l(w.outputs[0],v.inputs['Vector']); v.inputs['Scale'].default_value=.55
    crack=m.math('MULTIPLY',m.ramp(v.outputs[0],.012,.0),m.ramp(big,.4,.6)) if kind=='asphalte' else 0.
    h=m.math('ADD',m.math('MULTIPLY',mid,.6 if kind=='asphalte' else 1.6),m.math('MULTIPLY',fine,.12*fs))
    if kind=='asphalte': h=m.math('SUBTRACT',h,m.math('MULTIPLY',crack,.5)); c=m.mix(crack,c,srgb('#15130f'))
    lev=m.math('ADD',m.math('MULTIPLY',big,.75),m.math('MULTIPLY',mid,.25))
    pud=m.ramp(lev,lvl,lvl-.018); damp=m.ramp(lev,lvl+.12,lvl-.02)
    damp=m.math('MAXIMUM',damp,wet) 
    c=m.mix(m.math('MULTIPLY',damp,.62),c,tuple(x*.25 for x in b[:3])+(1,))
    if kind!='asphalte': c=m.mix(pud,c,srgb('#6a4428'))
    else: c=m.mix(pud,c,srgb('#16130f'))
    r=m.fmix(damp,.9,.38); r=m.fmix(pud,r,.025)
    bp=m.bump(h,.6,.02); m.l(m.math('MULTIPLY',m.math('SUBTRACT',1.,pud),.55),bp.inputs['Strength'])
    m.set(col=c,rough=r,spec=.5); return m.m
@cached
def tin(h='#9aa0a0',rust=.6,rough=.45):
    m=M('tole'); a=m.noise(.9,9,.7); b=m.noise(6,6,.65,(1,1,.3)); k=m.math('MULTIPLY',m.ramp(m.math('ADD',m.math('MULTIPLY',a,.7),m.math('MULTIPLY',b,.3)),.62-.2*rust,.72-.16*rust),min(1,rust*1.5))
    rc=m.mix(b,srgb('#7a3e1f'),srgb('#3c2013')); c=m.mix(k,srgb(h),rc)
    m.bump(b,.2,.004); m.set(col=c,metal=m.fmix(k,.75,0.),rough=m.fmix(k,rough,.92)); return m.m
@cached
def paint(h,rough=.5,metal=0.,dirt=.35):
    m=M('peint'+h); a=m.ramp(m.noise(3,8,.7),.48,.75); c=m.mix(m.math('MULTIPLY',a,dirt),srgb(h),srgb('#4b4238'))
    m.set(col=c,rough=m.fmix(a,rough,.85),metal=metal); return m.m
@cached
def wood(h='#7b5a3c'):
    m=M('bois'); a=m.noise(9,6,.65,(1,1,.08)); b=m.noise(1.5,5); c=m.mix(a,srgb(h),tuple(x*.35 for x in srgb(h)[:3])+(1,)); c=m.mix(m.ramp(b,.5,.75),c,srgb('#77716a'))
    m.bump(a,.4,.006); m.set(col=c,rough=.85); return m.m
@cached
def glass(h='#1b2a30',lit=0.):
    m=M('vitre'); a=m.noise(1.4,5); m.set(col=m.mix(a,srgb(h),tuple(x*.4 for x in srgb(h)[:3])+(1,)),rough=m.fmix(m.ramp(m.noise(3,6),.5,.8),.04,.25),spec=.8)
    if lit: m.set(em=srgb('#ffcf8c'),es=lit)
    return m.m
@cached
def glow(h,s):
    m=M('lumiere'); m.set(col=(0,0,0,1),em=srgb(h),es=s); return m.m
@cached
def leaf(h='#2f4a1c',h2='#6b7d2c'):
    m=M('feuille'); oi=m.n('ShaderNodeObjectInfo'); a=m.noise(3.1,3); c=m.mix(m.ramp(a,.3,.75),srgb(h),srgb(h2))
    m.set(col=c,rough=.42,spec=.45); t=m.n('ShaderNodeBsdfTranslucent'); m.l(m.mix(.5,c,srgb('#9fb038')),t.inputs[0]); x=m.n('ShaderNodeMixShader'); x.inputs[0].default_value=.32
    m.l(m.b.outputs[0],x.inputs[1]); m.l(t.outputs[0],x.inputs[2]); m.l(x.outputs[0],m.o.inputs[0]); return m.m
@cached
def cloth(h):
    m=M('toile'); a=m.noise(2,6); c=m.mix(m.ramp(a,.4,.8),srgb(h),tuple(x*.6 for x in srgb(h)[:3])+(1,)); m.set(col=c,rough=.9); t=m.n('ShaderNodeBsdfTranslucent'); m.l(c,t.inputs[0]); x=m.n('ShaderNodeMixShader'); x.inputs[0].default_value=.35
    m.l(m.b.outputs[0],x.inputs[1]); m.l(t.outputs[0],x.inputs[2]); m.l(x.outputs[0],m.o.inputs[0]); return m.m
# ---------- maillages
def mesh(name,v,f,mat,smooth=False):
    me=D.meshes.new(name); me.from_pydata([tuple(p) for p in v],[],f); me.materials.append(mat)
    if smooth: me.polygons.foreach_set('use_smooth',[True]*len(me.polygons))
    o=D.objects.new(name,me); C.collection.objects.link(o); return o
class Batch:
    """regroupe des boites par matiere"""
    def __init__(s,mt=None): s.d={}; s.mt=mt or Matrix()
    def box(s,mat,x0,x1,y0,y1,z0,z1,mt=None):
        v,f=s.d.setdefault(mat,([],[])); n=len(v); T=s.mt@mt if mt else s.mt
        for x,y,z in ((x0,y0,z0),(x1,y0,z0),(x1,y1,z0),(x0,y1,z0),(x0,y0,z1),(x1,y0,z1),(x1,y1,z1),(x0,y1,z1)): v.append(T@Vector((x,y,z)))
        for q in ((0,3,2,1),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)): f.append(tuple(n+i for i in q))
    def corr(s,mat,x0,x1,z0,z1,y,step=.09,amp=.018,axis='z'):
        """panneau ondule vertical; axis z: ondulations horizontales (rideau)"""
        v,f=s.d.setdefault(mat,([],[])); 
        L=(z1-z0) if axis=='z' else (x1-x0); k=max(2,int(L/step*4)); n=len(v)
        for i in range(k+1):
            t=i/k*L; d=y+amp*math.sin(t/step*2*math.pi)
            for e in (0,1):
                p=(x1 if e else x0,d,z0+t) if axis=='z' else (x0+t,d,z1 if e else z0); v.append(s.mt@Vector(p))
        for i in range(k): a=n+2*i; f.append((a,a+1,a+3,a+2))
    def done(s,bevel=0):
        for mat,(v,f) in s.d.items():
            o=mesh('lot',v,f,mat)
            if bevel: b=o.modifiers.new('b','BEVEL'); b.width=bevel; b.segments=2; b.limit_method='ANGLE'
def roof(mat,p,ux,uy,step=.076*2,amp=.018,uz=None):
    """tole ondulee: p origine, ux le long des vagues, uy pente"""
    p,ux,uy=Vector(p),Vector(ux),Vector(uy); nrm=ux.cross(uy).normalized(); L=ux.length; k=int(L/step*6); v=[];f=[]
    for i in range(k+1):
        t=i/k; h=amp*math.sin(t*L/step*2*math.pi)
        for e in (0,.5,1): v.append(p+ux*t+uy*e+nrm*(h+R.uniform(-.003,.003)))
    for i in range(k):
        for e in (0,1): a=3*i+e; f.append((a,a+3,a+4,a+1))
    return mesh('toit',v,f,mat,True)
def tube(pts,r,mat,res=3,rad=None):
    c=D.curves.new('tube','CURVE'); c.dimensions='3D'; c.bevel_depth=r; c.bevel_resolution=res; s=c.splines.new('POLY'); s.points.add(len(pts)-1)
    for i,p in enumerate(pts): s.points[i].co=(*p,1); s.points[i].radius=rad[i] if rad else 1
    c.materials.append(mat); o=D.objects.new('tube',c); C.collection.objects.link(o); return o
def cable(a,b,sag,r=.012,mat=None):
    a,b=Vector(a),Vector(b); tube([a.lerp(b,i/16)-Vector((0,0,sag*4*(i/16)*(1-i/16))) for i in range(17)],r,mat or paint('#171614',.7),1)
def cyl(p,r,h,mat,r2=None,n=24):
    r2=r if r2 is None else r2; v=[];f=[]
    for i in range(n):
        a=2*math.pi*i/n
        v+=[(p[0]+r*math.cos(a),p[1]+r*math.sin(a),p[2]),(p[0]+r2*math.cos(a),p[1]+r2*math.sin(a),p[2]+h)]
    for i in range(n): j=(i+1)%n; f.append((2*i,2*j,2*j+1,2*i+1))
    f.append(tuple(2*i+1 for i in range(n))); f.append(tuple(2*i for i in reversed(range(n))))
    return mesh('cyl',v,f,mat)
def text(s,p,size,mat,rotz=0,ext=.004,font=None):
    c=D.curves.new('txt','FONT'); c.body=s; c.size=size; c.extrude=ext; c.align_x='CENTER'; c.align_y='CENTER'
    if font: c.font=D.fonts.load(font,check_existing=True)
    c.materials.append(mat); o=D.objects.new('txt',c); o.location=p; o.rotation_euler=(math.pi/2,0,rotz); C.collection.objects.link(o); return o
def leaves(centers,radii,n,L,W,mat,droop=.5,seed=1):
    g=np.random.default_rng(seed); k=g.integers(0,len(centers),n); d=g.normal(size=(n,3)); d/=np.linalg.norm(d,axis=1)[:,None]
    r=g.uniform(.45,1.05,n)**.6; p=np.array(centers)[k]+d*(np.array(radii)[k]*r)[:,None]*np.array([1,1,.72])
    u=d+g.normal(size=(n,3))*.7; u[:,2]-=droop; u/=np.linalg.norm(u,axis=1)[:,None]
    w=np.cross(u,g.normal(size=(n,3))); w/=np.linalg.norm(w,axis=1)[:,None]; nr=np.cross(u,w); s=g.uniform(.6,1.25,n)[:,None]
    q=np.stack([p,p+(u*.45*L+w*W*.5-nr*L*.05)*s,p+(u*L-nr*L*.22)*s,p+(u*.45*L-w*W*.5-nr*L*.05)*s],1).reshape(-1,3)
    me=D.meshes.new('feuillage'); me.vertices.add(4*n); me.vertices.foreach_set('co',q.ravel()); me.loops.add(4*n); me.loops.foreach_set('vertex_index',np.arange(4*n)); me.polygons.add(n); me.polygons.foreach_set('loop_start',np.arange(n)*4); me.update(); me.validate(); me.materials.append(mat)
    o=D.objects.new('feuillage',me); C.collection.objects.link(o); return o
def tree(x,y,h=9,r=4,seed=1,n=70000,mat=None,z=0):
    g=random.Random(seed); bark=wood('#5a4c3d'); top=Vector((x+g.uniform(-.4,.4),y+g.uniform(-.4,.4),z+h*.42)); tube([(x,y,z-.2),(x+.05,y,z+h*.2),top],.24*h/9,bark,4,[1.25,1,.85]); cs=[];rs=[]
    for i in range(34):
        a=g.uniform(0,6.283); e=g.uniform(-.25,1); q=math.sqrt(max(0,1-max(0,e)**2)); rr=g.uniform(.55,.95)
        c=Vector((x+math.cos(a)*r*q*rr,y+math.sin(a)*r*q*rr,z+h*.62+e*h*.34)); cs.append(tuple(c)); rs.append(g.uniform(.6,1.25)*r/4)
        mid=top.lerp(c,.5)+Vector((g.uniform(-.3,.3),g.uniform(-.3,.3),.25)); tube([top,mid,c],.07*h/9,bark,1,[1.3,.7,.3])
    return leaves(cs,rs,n,.24,.075,mat or leaf(),.7,seed)
def frond(o,a,L,mat,up=.9,seed=0,width=.55,nl=46):
    g=random.Random(seed); v=[];f=[]; d=Vector((math.cos(a),math.sin(a),0)); s=Vector((-math.sin(a),math.cos(a),0)); pts=[]
    for i in range(nl+1):
        t=i/nl; pts.append(Vector(o)+d*L*(t-.12*t*t)+Vector((0,0,L*(up*t-1.25*up*t*t-.25*t*t*t))))
    for i in range(3,nl):
        t=i/nl; ax=(pts[i+1]-pts[i-1]).normalized(); ll=L*width*.62*math.sin(math.pi*min(1,.12+t*.86))**.6*g.uniform(.85,1.1)
        for e in (-1,1):
            q=(s*e+ax*.75).normalized(); a0=pts[i]; w=ax*.021*L/3; b=a0+q*ll*.55+Vector((0,0,-ll*.08)); c=a0+q*ll+Vector((0,0,-ll*g.uniform(.3,.55))); n=len(v)
            v+=[a0-w,a0+w,b+w*1.1,b-w*1.1,c]; f+=[(n,n+1,n+2,n+3),(n+3,n+2,n+4)]
    mesh('palme',v,f,mat); tube(pts,.02*L/3,mat,1,[1.6-1.4*i/nl for i in range(nl+1)])
def palm(x,y,h=9,seed=1,L=3.4,z=0,lean=.8):
    g=random.Random(seed); pts=[(x+lean*(i/9)**2,y,z+h*i/9) for i in range(10)]; tube(pts,.17,wood('#7c6f60'),4,[1.5]+[1]*8+[.9])
    for i in range(24): frond(pts[-1],i*2.4+g.uniform(-.2,.2),L*g.uniform(.8,1.1),leaf('#3a5a1e','#80902f'),1.05-1.35*(i/24),seed*50+i)
def banana(x,y,h=2.6,seed=1,z=0):
    g=random.Random(seed); tube([(x,y,z),(x,y,z+h*.55)],.11,paint('#6f7a3a',.6),3,[1.2,.7])
    for i in range(9):
        a=i*2.39+g.uniform(-.3,.3); L=h*g.uniform(.65,.95); up=g.uniform(.5,1.3); d=Vector((math.cos(a),math.sin(a),0)); s=Vector((-d.y,d.x,0)); v=[];f=[]; N=18
        for j in range(N+1):
            t=j/N; p=Vector((x,y,z+h*.52))+d*L*t+Vector((0,0,L*(up*t-1.15*up*t*t-.25*t**3))); w=L*.15*math.sin(math.pi*min(1,.06+t*.92))**.55
            for e in (-1,0,1): v.append(p+s*e*w*g.uniform(.85,1.05)+Vector((0,0,.05*L*abs(e))))
        for j in range(N):
            for e in (0,1):
                if g.random()<.93: q=3*j+e; f.append((q,q+1,q+4,q+3))
        mesh('bananier',v,f,leaf('#486b22','#8a9f3a'),True)
def pole(x,y,h=8.5,z=0,arm=0,lamp=None,mat=None):
    tube([(x,y,z),(x,y,z+h)],.11,mat or wood('#5b4a3a'),4,[1.25,.8]); b=Batch(); b.box(wood('#5b4a3a'),x-.9,x+.9,y-.05,y+.05,z+h-.65,z+h-.53); b.done()
    for i in (-.8,-.3,.3,.8): cyl((x+i,y,z+h-.53),.035,.13,paint('#e4e0d6',.2),n=10)
    if lamp is not None: tube([(x,y,z+h-1.3),(x+arm*.6,y,z+h-.7),(x+arm*1.5,y,z+h-.6)],.03,paint('#8b8f90',.4,.6),2); b=Batch(); b.box(lamp,x+arm*1.5-.25,x+arm*1.5+.25,y-.1,y+.1,z+h-.68,z+h-.6); b.done()
def parasol(x,y,c1,z=0,h=2.2,r=1.25,c2='#e8e2d2',tilt=.08,seed=0):
    v=[(0,0,h+.42)];f=[]
    for i in range(16):
        a=i*math.pi/8; v+=[(r*math.cos(a),r*math.sin(a),h+(0 if i%2==0 else -.05)),(r*1.01*math.cos(a),r*1.01*math.sin(a),h-.2+(0 if i%2==0 else -.03))]
    T=Matrix.Translation((x,y,z))@Matrix.Rotation(tilt,4,'X')@Matrix.Rotation(seed,4,'Z'); 
    for k,c in ((0,c1),(1,c2)):
        ff=[]
        for i in range(16):
            if (i//2)%2!=k: continue
            j=(i+1)%16; ff+=[(0,1+2*i,1+2*j),(1+2*i,2+2*i,2+2*j,1+2*j)]
        mesh('parasol',[T@Vector(p) for p in v],ff,cloth(c))
    tube([T@Vector((0,0,0)),T@Vector((0,0,h+.4))],.02,paint('#c9c6bd',.4,.5),2)
    cyl((x,y,z),.24,.1,concrete())
def stall(x,y,rz=0,z=0,seed=0,goods=('#d8541f','#e0a21b','#6e9a2b','#a5231c')):
    g=random.Random(seed); T=Matrix.Translation((x,y,z))@Matrix.Rotation(rz,4,'Z'); b=Batch(T); w=wood('#8a6a47')
    b.box(w,-.9,.9,-.4,.4,.72,.76)
    for a in (-.85,.8):
        for c in (-.36,.31): b.box(w,a,a+.05,c,c+.05,0,.72)
    b.box(w,-.9,.9,-.38,-.35,.35,.42); b.done(.004)
    v=[];
    for k,c in enumerate(goods):
        cx=-.66+k*.44
        for lay,m in ((0,4),(1,3),(2,2)):
            for i in range(m):
                for j in range(m):
                    me=D.objects.new('fruit',ball(c)); me.location=T@Vector((cx+(i-(m-1)/2)*.085,(j-(m-1)/2)*.085,.80+lay*.06)); q=g.uniform(.9,1.1); me.scale=(q,q,q*.93); C.collection.objects.link(me)
@cached
def ball(c,r=.043):
    import bmesh; bm=bmesh.new(); bmesh.ops.create_uvsphere(bm,u_segments=14,v_segments=9,radius=r); me=D.meshes.new('b'); bm.to_mesh(me); me.materials.append(paint(c,.32,0.,.1)); me.polygons.foreach_set('use_smooth',[True]*len(me.polygons)); return me
def chair(x,y,rz,c='#b3261e',z=0):
    T=Matrix.Translation((x,y,z))@Matrix.Rotation(rz,4,'Z'); b=Batch(T); m=paint(c,.35,0.,.15)
    b.box(m,-.21,.21,-.21,.21,.42,.445)
    for a in (-.21,.175):
        for q in (-.21,.175): b.box(m,a,a+.035,q,q+.035,0,.43)
    K=Matrix.Translation((0,.2,.44))@Matrix.Rotation(-.18,4,'X')
    for i in range(5): b.box(m,-.19+i*.083,-.14+i*.083,0,.02,0,.40,K)
    b.box(m,-.21,.21,0,.025,.36,.44,K)
    for a in (-.23,.19): b.box(m,a,a+.04,-.2,.22,.62,.645); b.box(m,a,a+.035,-.2,-.17,.43,.63)
    b.done(.006)
def table(x,y,rz=0,c='#b3261e',z=0,bottles=3,seed=0):
    T=Matrix.Translation((x,y,z))@Matrix.Rotation(rz,4,'Z'); b=Batch(T); m=paint(c,.35,0.,.2); b.box(m,-.42,.42,-.42,.42,.70,.725)
    for a in (-.38,.34):
        for q in (-.38,.34): b.box(m,a,a+.04,q,q+.04,0,.7)
    b.done(.006); g=random.Random(seed)
    gl=paint('#3a2410',.08,0.,0.)
    for i in range(bottles): 
        p=T@Vector((g.uniform(-.3,.3),g.uniform(-.3,.3),.725)); cyl(p,.036,.17,gl,n=16); cyl(p+Vector((0,0,.17)),.036,.06,gl,.014,16); cyl(p+Vector((0,0,.23)),.014,.06,gl,n=12)
# ---------- pirogue monoxyle (utilisee par accessoires.py ; wouri.py garde encore sa copie)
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
# ---------- immeuble a poteaux et dalles debordantes
def building(x,y,rz,bays,floors,wall='#d9c49a',trim='#e9e3d5',grime=.6,shops=(),balc=True,bw=3.4,fh=3.1,gh=3.7,depth=9,lit=0.,seed=0,rebar=True,awn=None,glassc='#1b2a30'):
    """facade le long de +x local, tournee vers -y local"""
    g=random.Random(seed); T=Matrix.Translation((x,y,0))@Matrix.Rotation(rz,4,'Z'); b=Batch(T); W=bays*bw
    p=plaster(wall,grime,seed); t=plaster(trim,grime*.9,seed+1); co=concrete(); al=paint('#a9aeb0',.35,.7); ir=paint('#2c2b29',.6,.4)
    b.box(p,0,W,.35,depth,0,gh+floors*fh); H=gh+floors*fh
    for i in range(bays+1): cx=i*bw; b.box(t,cx-.17,cx+.17,0,.36,0,H)
    for fl in range(floors+1):
        z=gh+fl*fh; b.box(t,-.2,W+.2,-.95 if (balc and fl<floors) else -.35,.36,z-.16,z+.04)
    b.box(t,-.2,W+.2,-.3,-.16,H,H+.75)
    for i in range(bays):
        x0,x1=i*bw+.17,(i+1)*bw-.17
        # rez-de-chaussee
        b.box(t,x0,x1,.05,.3,gh-.95,gh-.16); s=shops[i] if i<len(shops) else None; op=s and s.get('open')
        if op:
            b.box(glow('#ffb96a',s.get('es',2.2)) if op=='lit' else paint('#3b342b',.9),x0,x1,.33,.345,0,gh-.95)
            for sh in range(4):
                b.box(wood('#6b5136'),x0+.1,x1-.1,.12,.33,.5+sh*.55,.53+sh*.55)
                q=x0+.12
                while q<x1-.3: ww=g.uniform(.07,.24); g.random()<.78 and b.box(paint(g.choice(['#b7352a','#e5b325','#2d6a9f','#e9e4d8','#3e7f46','#d9772b','#7a3b7e']),.4),q,q+ww*.9,.14+g.uniform(0,.08),.3,.53+sh*.55,.53+sh*.55+g.choice([.12,.16,.22,.24,.3,.34])); q+=ww
        else:
            b.corr(paint(g.choice(['#6f8a8c','#8c9a8f','#9b5a3b','#5a7189','#a7a59b']),.5,.4,.6),x0,x1,.02,gh-.95,.2,.085,.014); b.box(ir,x0,x1,.14,.2,0,.09)
        if s and s.get('name'):
            b.box(paint(s['bg'],.45,0.,.4),x0,x1,-.02,.05,gh-.9,gh-.24); 
            text(s['name'],T@Vector(((x0+x1)/2,-.03,gh-.57)),s.get('size',.36),paint(s.get('fg','#f4efe2'),.5,0.,.3) if not s.get('neon') else glow(s['neon'],s.get('nes',6)),rz)
        if awn and awn[i%len(awn)]:
            a=T@Vector((x0-.1,.0,gh-1.0)); ux=T.to_3x3()@Vector((x1-x0+.2,0,0)); uy=T.to_3x3()@Vector((0,-1.7,-.42)); roof(tin(awn[i%len(awn)],.45),a,ux,uy)
            for q in (x0,x1): tube([T@Vector((q,-1.6,gh-1.4)),T@Vector((q,-.0,gh-1.75))],.018,ir,1)
        # etages
        for fl in range(floors):
            z=gh+fl*fh; door=balc and (i+fl)%2==0; wz0=.06 if door else .95; wx=(x1-x0); a0=x0+wx*.16; a1=x1-wx*.16; L=lit and g.random()<.42
            b.box(p,x0,a0,.1,.36,z,z+fh-.16); b.box(p,a1,x1,.1,.36,z,z+fh-.16); b.box(p,a0,a1,.1,.36,z+2.25,z+fh-.16)
            if wz0>.1: b.box(p,a0,a1,.1,.36,z,z+wz0); b.box(t,a0-.06,a1+.06,.02,.12,z+wz0-.07,z+wz0)
            b.box(glass(glassc,lit*g.uniform(.4,1.2) if L else 0.),a0,a1,.26,.30,z+wz0,z+2.25)
            for q in (a0,(a0+a1)/2-.025,a1-.05): b.box(al,q,q+.05,.2,.27,z+wz0,z+2.25)
            b.box(al,a0,a1,.2,.27,z+2.19,z+2.25); b.box(al,a0,a1,.2,.27,z+wz0,z+wz0+.05)
            if not door:
                q=a0+.08
                while q<a1: b.box(ir,q,q+.014,.12,.134,z+wz0,z+2.25); q+=.13
                for k in (.3,.75): b.box(ir,a0,a1,.115,.13,z+wz0+(1.3)*k,z+wz0+1.3*k+.014)
            if balc:
                b.box(al if seed%2 else ir,x0-.17,x1+.17,-.92,-.88,z+.98,z+1.03); q=x0-.1
                if seed%3: 
                    while q<x1+.1: b.box(al if seed%2 else ir,q,q+.018,-.91,-.89,z+.04,z+.98); q+=.12
                else: b.box(p,x0-.17,x1+.17,-.95,-.83,z+.04,z+.8)
            if g.random()<.5:
                q=g.uniform(x0+.05,x0+.3); b.box(paint('#d8d6cc',.5),q,q+.8,-.3 if not balc else -.25,.08,z+2.28,z+2.78); b.box(ir,q+.08,q+.5,-.31 if not balc else -.26,-.24,z+2.33,z+2.73)
                tube([T@Vector((q+.7,.0,z+2.3)),T@Vector((q+.72,.06,z+1.2)),T@Vector((q+.7,.06,z+.1))],.014,paint('#cfccc2',.6),1)
            if balc and g.random()<.4:
                q=x0+.4
                while q<x1-.5: c=g.choice(['#c9412f','#e3e0d4','#2f5f8f','#d99a2b','#4c7c4a','#9b4f86']); b.box(cloth(c),q,q+g.uniform(.3,.5),-.8,-.79,z+1.25,z+1.9); q+=g.uniform(.45,.7)
                tube([T@Vector((x0,-.795,z+1.92)),T@Vector((x1,-.795,z+1.92))],.005,ir,1)
    b.done(.008)
    if rebar:
        for i in range(bays+1):
            for a in (-.1,.1):
                for q in (.08,.26): 
                    hh=g.uniform(.6,1.1); tube([T@Vector((i*bw+a,q,H)),T@Vector((i*bw+a+g.uniform(-.05,.05),q,H+hh))],.008,tin('#7a4a2c',.9),1)
        c=T@Vector((W*.6,3,H)); cyl(c+Vector((0,0,1.2)),.7,1.5,paint('#17181a',.5)); 
    tube([T@Vector((.3,-.02,H)),T@Vector((.3,-.02,.3))],.05,paint('#b9b5a8',.6),2)
def house(x,y,rz,w=7,d=6,h=2.8,wall='#b98f63',roofc='#8f9494',rust=.8,grime=.9,seed=0,door='#3f6d7a',lit=0.,raw=False):
    T=Matrix.Translation((x,y,0))@Matrix.Rotation(rz,4,'Z'); g=random.Random(seed); b=Batch(T); p=blocks() if raw else plaster(wall,grime,seed)
    dx=g.uniform(.2,.5)*w; wins=[c for c in (dx-1.7,dx+2.0,dx+3.9) if .3<c<w-1.4]; xs=0
    op=[(dx,dx+.92,0,2.1,1)]+[(c,c+1.1,1.0,2.0,0) for c in wins]; op.sort(); b.box(p,0,w,.2,d,0,h)
    for a0,a1,z0,z1,isd in op:
        b.box(p,xs,a0,0,.2,0,h); b.box(p,a0,a1,0,.2,z1,h); xs=a1
        if isd: b.box(paint(door,.6,0.,.6),a0,a1,.1,.16,0,z1); [b.box(paint(door,.6,0.,.6),a0+.1,a1-.1,.085,.1,z1*k+.1,z1*k+.8) for k in (0,.45)]
        else:
            b.box(p,a0,a1,0,.2,0,z0); b.box(glow('#ffc27a',lit) if lit else paint('#14110e',.8),a0,a1,.17,.2,z0,z1)
            for k in range(7): q=z0+.05+k*.135; b.box(paint('#ddd6c4',.6,0.,.6),a0,a1,.05,.13,q,q+.02,None)
    b.box(p,xs,w,0,.2,0,h); b.box(concrete(),-.15,w+.15,-.6,.05,-.1,.12); b.done(.01)
    M3=T.to_3x3(); rise=.9; o=T@Vector((-.4,-.9,h-.02)); roof(tin(roofc,rust),o,M3@Vector((w+.8,0,0)),M3@Vector((0,d/2+.9,rise+.3))); roof(tin(roofc,rust),T@Vector((w+.4,d+.6,h-.02)),M3@Vector((-w-.8,0,0)),M3@Vector((0,-d/2-.6,rise+.3)))
    b=Batch(T); q=0
    while q<w: b.box(wood(),q,q+.06,-.85,0,h-.16,h-.08); q+=1.1
    b.done()
    if g.random()<.8:
        for i in range(5): b=Batch(T@Matrix.Translation((g.uniform(.5,w-.8),g.uniform(-.2,1.2),h+.12+.0))@Matrix.Rotation(.33,4,'X')); b.box(concrete(),0,.4,0,.2,.18,.36); b.done(.01)
@cached
def blocks():
    m=M('parpaing'); br=m.n('ShaderNodeTexBrick'); co=m.n('ShaderNodeCombineXYZ'); m.l(m.math('ADD',m.xyz(0),m.xyz(1)),co.inputs[0]); m.l(m.xyz(2),co.inputs[1]); m.l(co.outputs[0],br.inputs[0])
    for k,v in (('Scale',1),('Brick Width',.42),('Row Height',.21),('Mortar Size',.012),('Mortar Smooth',.4)): br.inputs[k].default_value=v
    br.inputs['Color1'].default_value=srgb('#8b877e'); br.inputs['Color2'].default_value=srgb('#6f6b63'); br.inputs['Mortar'].default_value=srgb('#a5a095'); a=m.noise(1.2,8,.65); f=m.noise(40,4)
    c=m.mix(m.math('MULTIPLY',m.ramp(a,.45,.72),.75),br.outputs[0],srgb('#3f3a2f')); c=m.mix(m.ramp(m.xyz(2),.8,0.),c,srgb('#6b4128')); m.bump(m.math('ADD',m.math('MULTIPLY',f,.4),br.outputs[1]),.5,.01); m.set(col=c,rough=.95); return m.m
def terrain(mat,x0,x1,y0,y1,step,hf):
    nx,ny=int((x1-x0)/step),int((y1-y0)/step); v=[(x0+(x1-x0)*i/nx,y0+(y1-y0)*j/ny,0) for j in range(ny+1) for i in range(nx+1)]; v=[(a,b,hf(a,b)) for a,b,_ in v]
    return mesh('terrain',v,[(j*(nx+1)+i,j*(nx+1)+i+1,(j+1)*(nx+1)+i+1,(j+1)*(nx+1)+i) for j in range(ny) for i in range(nx)],mat,True)
def scatter(mats,n,xr,yr,s=(.02,.08),z=0,seed=0,flat=.6):
    import bmesh; g=random.Random(seed); ms=[]
    for m_ in mats:
        bm=bmesh.new(); bmesh.ops.create_icosphere(bm,subdivisions=1,radius=1)
        for v in bm.verts: v.co*=g.uniform(.7,1.2)
        me=D.meshes.new('c'); bm.to_mesh(me); me.materials.append(m_); ms.append(me)
    for i in range(n):
        o=D.objects.new('c',g.choice(ms)); q=g.uniform(*s)*g.random()**.5; o.scale=(q,q*g.uniform(.6,1),q*flat); o.location=(g.uniform(*xr),g.uniform(*yr),z+q*flat*.4); o.rotation_euler=(0,0,g.uniform(0,6.3)); C.collection.objects.link(o)
# ---------- ciel, camera, sortie
def sky(sun_el,sun_rot,strength=.1,dust=1.,air=1.,disc=True,clouds=.5,cloudcol='#dfe3e6',bright=1.,overcast=0.,ocol='#aeb7bb'):
    w=D.worlds.new('w'); C.scene.world=w
    try: w.use_nodes=True
    except Exception: pass
    t=w.node_tree; t.nodes.clear(); n=lambda k:t.nodes.new(k); s=n('ShaderNodeTexSky')
    s.sky_type='MULTIPLE_SCATTERING' if 'MULTIPLE_SCATTERING' in [e.identifier for e in s.bl_rna.properties['sky_type'].enum_items] else 'NISHITA'
    s.sun_elevation=math.radians(sun_el); s.sun_rotation=math.radians(sun_rot); s.sun_disc=disc
    for a,v in (('aerosol_density',dust),('dust_density',dust),('air_density',air),('sun_size',math.radians(1.2))):
        if hasattr(s,a): setattr(s,a,v)
    tc=n('ShaderNodeTexCoord'); sep=n('ShaderNodeSeparateXYZ'); t.links.new(tc.outputs['Generated'],sep.inputs[0])
    def ma(op,a,b=0.):
        x=n('ShaderNodeMath'); x.operation=op
        for i,v in enumerate((a,b)):
            if isinstance(v,(int,float)): x.inputs[i].default_value=v
            else: t.links.new(v,x.inputs[i])
        return x.outputs[0]
    z=ma('MAXIMUM',sep.outputs[2],.04); cx=n('ShaderNodeCombineXYZ'); t.links.new(ma('DIVIDE',sep.outputs[0],z),cx.inputs[0]); t.links.new(ma('DIVIDE',sep.outputs[1],z),cx.inputs[1])
    def cl(sc,a,b,det=9):
        no=n('ShaderNodeTexNoise'); t.links.new(cx.outputs[0],no.inputs[0]); no.inputs['Scale'].default_value=sc; no.inputs['Detail'].default_value=det; no.inputs['Roughness'].default_value=.58; no.inputs['Distortion'].default_value=.35
        r=n('ShaderNodeMapRange'); r.interpolation_type='SMOOTHSTEP'; t.links.new(no.outputs[0],r.inputs[0]); r.inputs[1].default_value=a; r.inputs[2].default_value=b; return r.outputs[0]
    def mx(f,a,b):
        x=n('ShaderNodeMix'); x.data_type='RGBA'
        for i,v in ((0,f),(6,a),(7,b)):
            if isinstance(v,(int,float,tuple)): x.inputs[i].default_value=v
            else: t.links.new(v,x.inputs[i])
        return x.outputs[2]
    k=1/strength; cc=tuple(q*bright*k for q in srgb(cloudcol)[:3])+(1,); dk=tuple(q*.42 for q in cc[:3])+(1,)
    cm=cl(.55,.62-.3*clouds,.80-.25*clouds); sh=cl(1.1,.35,.75); c=mx(cm,s.outputs[0],mx(sh,cc,dk))
    if overcast: c=mx(overcast,c,mx(cl(.8,.3,.75),tuple(q*bright*k for q in srgb(ocol)[:3])+(1,),tuple(q*.5*bright*k for q in srgb(ocol)[:3])+(1,)))
    bg=n('ShaderNodeBackground'); t.links.new(c,bg.inputs[0]); bg.inputs[1].default_value=strength; o=n('ShaderNodeOutputWorld'); t.links.new(bg.outputs[0],o.inputs[0])
def sun(el,rot,e,col='#ffd9a8',ang=1.):
    l=D.lights.new('s','SUN'); l.energy=e; l.angle=math.radians(ang); l.color=srgb(col)[:3]; o=D.objects.new('s',l); d=Vector((math.sin(math.radians(rot))*math.cos(math.radians(el)),math.cos(math.radians(rot))*math.cos(math.radians(el)),math.sin(math.radians(el)))); o.rotation_euler=d.to_track_quat('Z','Y').to_euler(); C.collection.objects.link(o)
def lamp(p,e,col='#ffb060',r=.08):
    l=D.lights.new('p','POINT'); l.energy=e; l.color=srgb(col)[:3]; l.shadow_soft_size=r; o=D.objects.new('p',l); o.location=p; C.collection.objects.link(o)
def camera(p,tgt,mm=35,f=5.6,focus=12):
    c=D.cameras.new('c'); c.lens=mm; c.dof.use_dof=True; c.dof.aperture_fstop=f; c.dof.focus_distance=focus; o=D.objects.new('c',c); o.location=p; o.rotation_euler=(Vector(tgt)-Vector(p)).to_track_quat('-Z','Y').to_euler(); C.collection.objects.link(o); C.scene.camera=o
def render(name,final,exposure=0.,haze=None,spp=None,look='AgX - Medium High Contrast',bloom=.12):
    """haze=(couleur sRGB, distance de demi-voile en m, plafond)"""
    s=C.scene; r=s.render; r.resolution_x,r.resolution_y=(1920,1080) if final else (768,432); s.render.threads_mode='FIXED'; s.render.threads=int(__import__('os').environ.get('TH','4')); s.cycles.samples=spp or (72 if final else 32); s.cycles.use_adaptive_sampling=True; s.cycles.adaptive_threshold=.02 if final else .06
    s.cycles.use_denoising=True; s.cycles.max_bounces=7; s.cycles.sample_clamp_indirect=6; s.cycles.caustics_reflective=False; s.cycles.caustics_refractive=False
    s.view_settings.view_transform='AgX'; s.view_settings.look=look; s.view_settings.exposure=exposure
    vl=C.view_layer; vl.use_pass_z=True; r.use_persistent_data=False
    vl.use_pass_mist=True; C.scene.world.mist_settings.start=0; C.scene.world.mist_settings.depth=1000; C.scene.world.mist_settings.falloff='LINEAR'
    i=r.image_settings; base=os.path.join(os.environ.get('VV_RENDUS','.'),name)
    if hasattr(i,'media_type'): i.media_type='MULTI_LAYER_IMAGE'
    i.file_format='OPEN_EXR_MULTILAYER'; r.filepath=base+'.exr'; bpy.ops.render.render(write_still=True); im=D.images['Render Result']
    if hasattr(i,'media_type'): i.media_type='IMAGE'
    i.file_format='PNG'; i.color_mode='RGB'; im.save_render(base+'_raw.png',scene=s)
    post(name,final,haze,bloom)
def post(name,final,haze,bloom):
    import OpenEXR; from PIL import Image; from scipy.ndimage import gaussian_filter as gf, zoom
    base=os.path.join(os.environ.get('VV_RENDUS','.'),name); a=np.asarray(Image.open(base+'_raw.png').convert('RGB')).astype(np.float32)/255; h,w=a.shape[:2]
    ch={k:v for p in OpenEXR.File(base+'.exr',separate_channels=True).parts for k,v in p.channels.items()}; zc=[k for k in ch if 'mist' in k.lower()] or sys.exit(str(list(ch))); z=ch[zc[0]].pixels.astype(np.float32)*1000; z[z>995]=1e5
    if haze:
        col,half,cap=haze; f=np.minimum(cap,1-np.exp(-np.minimum(z,1e5)*.693/half)); f[z>9e4]=cap*.55 if cap<1 else 1; f=f[...,None]; a=a*(1-f)+np.array([int(col[i:i+2],16)/255 for i in (1,3,5)])*f
    q=4; sm=a[::q,::q]; hl=np.maximum(sm-.72,0)*3.2; b=sum(np.stack([gf(hl[...,c],sg*h/1080) for c in range(3)],-1) for sg in (3,10,34))/3; b=np.asarray(Image.fromarray((np.clip(b,0,1)*255).astype(np.uint8)).resize((w,h),Image.BICUBIC))/255.; a=1-(1-a)*(1-np.clip(b*bloom*6,0,1))
    yy,xx=np.mgrid[0:h,0:w]; v=1-.20*(((xx/w-.5)**2+(yy/h-.5)**2)*2)**1.1; g=np.random.default_rng(3).normal(size=(h,w)); g=gf(g,.6); a=a*v[...,None]+(g*.011)[...,None]*(1-a*.6)
    Image.fromarray((np.clip(a,0,1)*255).astype(np.uint8)).save(base+('.png' if final else '_test.png'))
