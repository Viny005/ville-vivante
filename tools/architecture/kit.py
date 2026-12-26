"""Kit d'architecture de Douala : façades originales, unités en mètres, façade vers -Y (Blender) / +Z (Godot).
Usage : python kit.py <dossier_glb> <dossier_textures> <fichier.blend>   (pip install bpy numpy)"""
import bpy, math, random, sys, os
from mathutils import Vector, Matrix
OUT,TEX,BLEND=[os.path.abspath(p) for p in sys.argv[1:4]]; os.makedirs(OUT,exist_ok=True)
D=bpy.data; C=bpy.context
bpy.ops.wm.read_factory_settings(use_empty=True)
# nom : (texture, teinte, rugosité, métal)
MATS={'mur':('enduit','#d9c49a',.9,0),'modenature':('enduit','#e9e3d5',.9,0),'beton':('beton','#ffffff',.9,0),'parpaing':('parpaing','#ffffff',.95,0),'tole':('tole','#ffffff',.6,.5),
'rideau':('rideau','#7f9695',.6,.2),'bois':('bois','#ffffff',.85,0),'carrelage':('carrelage','#cfd8d2',.3,0),'laterite':('laterite','#ffffff',.95,0),
'alu':(None,'#a9aeb0',.35,.7),'fer':(None,'#2c2b29',.6,.4),'vitre_a':(None,'#1b2a30',.08,0),'vitre_b':(None,'#22323a',.08,0),'vitre_c':(None,'#18242a',.1,0),'interieur':(None,'#4a4035',.9,0),
'clim':(None,'#d8d6cc',.5,0),'reservoir':(None,'#17181a',.5,0),'panneau':(None,'#8c3a2c',.5,0),'porte':(None,'#3f6d7a',.6,0),'produit_a':(None,'#b7352a',.45,0),'produit_b':(None,'#e5b325',.45,0),'produit_c':(None,'#2d6a9f',.45,0),'produit_d':(None,'#e9e4d8',.5,0),
'linge_a':(None,'#c9412f',.9,0),'linge_b':(None,'#e3e0d4',.9,0),'linge_c':(None,'#2f5f8f',.9,0),'tuile':(None,'#8a4a34',.85,0),'verdure':(None,'#3c5a22',.6,0),'fleur':(None,'#b52f6d',.6,0)}
def lin(h): return tuple((c/12.92 if c<=.04045 else ((c+.055)/1.055)**2.4) for c in (int(h[i:i+2],16)/255 for i in (1,3,5)))+(1,)
M={}
for n,(tx,col,ro,me) in MATS.items():
    m=D.materials.new(n); m.use_nodes=True; m.use_fake_user=True; t=m.node_tree; b=[x for x in t.nodes if x.type=='BSDF_PRINCIPLED'][0]; b.inputs['Base Color'].default_value=lin(col); b.inputs['Roughness'].default_value=ro; b.inputs['Metallic'].default_value=me; m.diffuse_color=lin(col); M[n]=m
def textured():
    """branche les textures (fichier .blend uniquement ; les GLB restent légers)"""
    for n,(tx,col,ro,me) in MATS.items():
        if not tx: continue
        t=M[n].node_tree; b=[x for x in t.nodes if x.type=='BSDF_PRINCIPLED'][0]
        def im(k,data):
            x=t.nodes.new('ShaderNodeTexImage'); x.image=D.images.load(f'{TEX}/{tx}_{k}.jpg',check_existing=True); x.image.colorspace_settings.name='Non-Color' if data else 'sRGB'; return x
        a=im('color',0); mx=t.nodes.new('ShaderNodeMix'); mx.data_type='RGBA'; mx.blend_type='MULTIPLY'; mx.inputs[0].default_value=1; t.links.new(a.outputs[0],mx.inputs[6]); mx.inputs[7].default_value=lin(col); t.links.new(mx.outputs[2],b.inputs['Base Color'])
        o=im('orm',1); s=t.nodes.new('ShaderNodeSeparateColor'); t.links.new(o.outputs[0],s.inputs[0]); t.links.new(s.outputs[1],b.inputs['Roughness']); t.links.new(s.outputs[2],b.inputs['Metallic'])
        nn=t.nodes.new('ShaderNodeNormalMap'); t.links.new(im('normal',1).outputs[0],nn.inputs['Color']); t.links.new(nn.outputs[0],b.inputs['Normal'])
TILE={'laterite':4.}
class K:
    def __init__(s,seed): s.v=[];s.f=[];s.m=[];s.c=[];s.uv=[];s.marks=[]; s.g=random.Random(seed); s.names=[]
    def quad(s,mat,p,shade,uv=None):
        if mat not in s.names: s.names.append(mat)
        n=len(s.v); s.v+=[tuple(q) for q in p]; s.f.append(tuple(range(n,n+len(p)))); s.m.append(s.names.index(mat)); s.c+=shade; k=TILE.get(mat,2.)
        if uv is None:
            a,b,c=[Vector(q) for q in p[:3]]; nr=(b-a).cross(c-a); ax=max(range(3),key=lambda i:abs(nr[i]))
            uv=[((q[1] if ax==0 else q[0])/k,(q[1] if ax==2 else q[2])/k) for q in p]
        s.uv+=uv
    def box(s,mat,x0,x1,y0,y1,z0,z1,skip='',T=None):
        """skip : faces invisibles parmi x X y Y z Z ; couleur de sommet rouge = 1 en haut (départ des coulures)"""
        P=lambda x,y,z:(T@Vector((x,y,z))) if T else Vector((x,y,z))
        F={'z':((x0,y0,z0),(x0,y1,z0),(x1,y1,z0),(x1,y0,z0)),'Z':((x0,y0,z1),(x1,y0,z1),(x1,y1,z1),(x0,y1,z1)),'y':((x0,y0,z0),(x1,y0,z0),(x1,y0,z1),(x0,y0,z1)),'Y':((x1,y1,z0),(x0,y1,z0),(x0,y1,z1),(x1,y1,z1)),'x':((x0,y1,z0),(x0,y0,z0),(x0,y0,z1),(x0,y1,z1)),'X':((x1,y0,z0),(x1,y1,z0),(x1,y1,z1),(x1,y0,z1))}
        for k,q in F.items():
            if k not in skip: s.quad(mat,[P(*a) for a in q],[1. if (a[2]==z1 and k not in 'zZ') else 0. for a in q])
    def cyl(s,mat,x,y,z0,z1,r,n=10,r2=None):
        r2=r if r2 is None else r2; a=[(math.cos(2*math.pi*i/n),math.sin(2*math.pi*i/n)) for i in range(n)]
        for i in range(n): p,q=a[i],a[(i+1)%n]; s.quad(mat,[(x+p[0]*r,y+p[1]*r,z0),(x+q[0]*r,y+q[1]*r,z0),(x+q[0]*r2,y+q[1]*r2,z1),(x+p[0]*r2,y+p[1]*r2,z1)],[0,0,1,1],[(i/n,z0/2),((i+1)/n,z0/2),((i+1)/n,z1/2),(i/n,z1/2)])
        s.quad(mat,[(x+p[0]*r2,y+p[1]*r2,z1) for p in a],[0.]*n)
    def slope(s,mat,p,u,v,th=.03):
        """pan de toiture : p origine, u le long du faîtage, v dans la pente (vers le haut)"""
        p,u,v=Vector(p),Vector(u),Vector(v); n=u.cross(v).normalized()*th; U,V=u.length/2,v.length/2; q=[p,p+u,p+u+v,p+v]
        s.quad(mat,[a+n for a in q],[0,0,0,0],[(0,0),(U,0),(U,V),(0,V)]); s.quad(mat,[a for a in reversed(q)],[0,0,0,0],[(0,V),(U,V),(U,0),(0,0)])
        for a,b in ((q[0],q[1]),(q[1],q[2]),(q[2],q[3]),(q[3],q[0])): s.quad(mat,[a,b,b+n,a+n],[0]*4)
    def mark(s,name,x,y,z,w=0): s.marks.append((name,(x,y,z),w))
    def save(s,name):
        me=D.meshes.new(name); me.from_pydata(s.v,[],s.f); 
        for n in s.names: me.materials.append(M[n])
        me.polygons.foreach_set('material_index',s.m); ul=me.uv_layers.new(name='UVMap'); ca=me.color_attributes.new('Col','FLOAT_COLOR','CORNER')
        for l in me.loops: ul.data[l.index].uv=s.uv[l.vertex_index]; k=s.c[l.vertex_index]; ca.data[l.index].color=(k,k,k,1)
        me.validate(); o=D.objects.new(name,me); C.scene.collection.objects.link(o); hs=[]
        for n,p,w in s.marks: e=D.objects.new(n,None); e.location=p; e.empty_display_size=.3; e.scale=(max(w,.01),1,1) if w else (1,1,1); e.parent=o; C.scene.collection.objects.link(e); hs.append(e)
        bpy.ops.object.select_all(action='DESELECT')
        for q in [o]+hs: q.select_set(True)
        C.view_layer.objects.active=o; me.calc_loop_triangles()
        bpy.ops.export_scene.gltf(filepath=f'{OUT}/{name}.glb',export_format='GLB',use_selection=True,export_yup=True,export_vertex_color='ACTIVE',export_all_vertex_colors=False,export_image_format='NONE',export_tangents=False)
        print('KIT',name,len(me.loop_triangles),'triangles',[round(d,1) for d in o.dimensions],os.path.getsize(f'{OUT}/{name}.glb')//1024,'Ko'); return o
def railing(k,x0,x1,y,z,kind,mat='fer'):
    if kind=='mur': k.box('mur',x0,x1,y,y+.12,z,z+.85); k.box('modenature',x0,x1,y-.03,y+.15,z+.85,z+.91); return
    if kind=='claustra':
        k.box('modenature',x0,x1,y,y+.12,z,z+.12); k.box('modenature',x0,x1,y,y+.12,z+.82,z+.92); q=x0+.04
        while q<x1-.1: k.box('modenature',q,q+.07,y+.01,y+.11,z+.12,z+.82,'zZ'); k.box('modenature',q+.07,q+.22,y+.03,y+.09,z+.42,z+.52,'xX'); q+=.22
        return
    k.box(mat,x0,x1,y,y+.045,z+.95,z+1.0); k.box(mat,x0,x1,y,y+.03,z+.10,z+.13); q=x0+.06
    while q<x1: k.box(mat,q,q+.018,y+.008,y+.026,z+.13,z+.95,'zZ'); q+=.13
def window(k,a0,a1,z0,z1,y,door=False,grille=True,glass='vitre_a'):
    """baie dans l'épaisseur du mur (nu extérieur y)"""
    k.box(glass,a0,a1,y+.16,y+.18,z0,z1,'xXYzZ'); mid=(a0+a1)/2
    for q,w in ((a0,.05),(mid-.03,.06),(a1-.05,.05)): k.box('alu',q,q+w,y+.10,y+.16,z0,z1,'YzZ')
    k.box('alu',a0,a1,y+.10,y+.16,z1-.05,z1,'YxX'); k.box('alu',a0,a1,y+.10,y+.16,z0,z0+.05,'YxX')
    if not door:
        k.box('modenature',a0-.08,a1+.08,y-.07,y+.10,z0-.07,z0)
        if grille:
            q=a0+.1
            while q<a1-.04: k.box('fer',q,q+.014,y+.02,y+.034,z0,z1,'zZY'); q+=.125
            for t in (.28,.72): h=z0+(z1-z0)*t; k.box('fer',a0,a1,y+.018,y+.03,h,h+.016,'YxX')
def ac(k,x,y,z):
    k.box('clim',x,x+.8,y-.30,y,z,z+.52); k.box('fer',x+.09,x+.53,y-.312,y-.30,z+.06,z+.46,'Y'); 
    for i in range(5): k.box('clim',x+.09,x+.53,y-.32,y-.312,z+.09+i*.08,z+.105+i*.08,'Y')
    k.box('fer',x+.1,x+.14,y-.28,y,z-.05,z); k.box('fer',x+.66,x+.70,y-.28,y,z-.05,z); k.box('clim',x+.72,x+.745,y-.03,y-.005,z-1.6,z)
def shop(k,x0,x1,gh,i,awn,opened):
    g=k.g; top=gh-.95; k.box('modenature',x0,x1,.05,.32,top,gh-.16)
    if opened:
        d=2.2; k.box('interieur',x0,x1,d,d+.05,0,top,'xXYzZ'); k.quad('beton',[(x0,.32,.02),(x1,.32,.02),(x1,d,.02),(x0,d,.02)],[0]*4); k.quad('interieur',[(x0,.32,0),(x0,d,0),(x0,d,top),(x0,.32,top)],[0]*4); k.quad('interieur',[(x1,d,0),(x1,.32,0),(x1,.32,top),(x1,d,top)],[0]*4); k.quad('interieur',[(x0,d,top),(x1,d,top),(x1,.32,top),(x0,.32,top)],[0]*4)
        k.box('bois',x0+.25,x1-.9,.75,1.15,0,.95,'z')
        for s in range(4):
            z=.45+s*.52; k.box('bois',x0+.06,x1-.06,d-.38,d,z,z+.03,'xXY'); q=x0+.12
            while q<x1-.3:
                w=g.uniform(.12,.34)
                if g.random()<.8: k.box('produit_'+g.choice('aabbccdd'),q,q+w*.92,d-.34+g.uniform(0,.1),d-.05,z+.03,z+.03+g.choice([.14,.2,.26,.36]),'Yz')
                q+=w
        q=x0; k.corr=None; k.box('rideau',x0,x1,.14,.30,top-.22,top)
    else:
        k.box('rideau',x0,x1,.17,.2,.07,top,'xXYzZ'); k.box('fer',x0,x1,.13,.2,0,.07)
        for q in (x0,x1-.05): k.box('alu',q,q+.05,.12,.2,0,top)
    k.box('panneau',x0+.04,x1-.04,-.03,.05,gh-.9,gh-.24); k.mark(f'enseigne_{i}',(x0+x1)/2,-.045,gh-.57,x1-x0-.3)
    if awn:
        k.slope('tole',(x0-.1,-1.55,top-.30),(x1-x0+.2,0,0),(0,1.6,.42),.02)
        for q in (x0+.05,x1-.09): T=Matrix.Translation((q,.04,top-.95))@Matrix.Rotation(math.radians(64),4,'X'); k.box('fer',0,.035,0,.035,0,1.55,'',T)
def laundry(k,x0,x1,y,z):
    q=x0+.2; k.box('fer',x0,x1,y,y+.008,z,z+.008)
    while q<x1-.5: w=k.g.uniform(.3,.55); h=k.g.uniform(.4,.75); k.box('linge_'+k.g.choice('abc'),q,q+w,y,y+.012,z-h,z,'z'); q+=w+k.g.uniform(.05,.3)
def roof_bits(k,W,H,dep,rebar=True,tank=True,bw=3.4):
    k.box('modenature',-.2,W+.2,-.35,-.2,H+.04,H+.75); k.box('modenature',-.2,-.05,-.2,dep,H+.04,H+.75,'yY'); k.box('modenature',W+.05,W+.2,-.2,dep,H+.04,H+.75,'yY'); k.box('modenature',-.2,W+.2,dep-.15,dep,H+.04,H+.75)
    k.box('mur',W*.55,W*.55+3,dep-4.2,dep-1.2,H+.04,H+2.5); k.box('modenature',W*.55-.15,W*.55+3.15,dep-4.35,dep-1.05,H+2.5,H+2.65); k.box('porte',W*.55+.9,W*.55+1.75,dep-4.23,dep-4.2,H+.05,H+2.05,'Y')
    if tank:
        for a in (0,1.5): 
            for b in (0,1.2): k.box('beton',W*.18+a,W*.18+a+.15,dep*.45+b,dep*.45+b+.15,H,H+1.3)
        k.box('beton',W*.18-.1,W*.18+1.75,dep*.45-.1,dep*.45+1.45,H+1.3,H+1.42); k.cyl('reservoir',W*.18+.82,dep*.45+.67,H+1.42,H+2.75,.66,14); k.cyl('reservoir',W*.18+.82,dep*.45+.67,H+2.75,H+2.95,.55,14,.2)
    if rebar:
        for i in range(int(round(W/bw))+1):
            for a in (-.08,.08):
                for b in (-.28,-.24): h=k.g.uniform(.5,1.0); k.box('fer',i*bw+a,i*bw+a+.014,b,b+.014,H+.75,H+.75+h)
def immeuble(name,bays,floors,seed,balc='barreaux',mur='mur',shops='ofof',awn='1010',bw=3.4,fh=3.05,gh=3.7,dep=10.,chantier=0,rebar=True,side=True,recul=False):
    k=K(seed); g=k.g; W=bays*bw; H=gh+floors*fh; full=floors-chantier
    for i in range(bays+1): cx=i*bw; k.box('modenature' if mur!='parpaing' else 'beton',cx-.17,cx+.17,-.02,.36,0,gh+full*fh,'zZ')
    # murs pignons et arrière
    for x0,x1,sk in ((-.0,.2,'XyzZ'),(W-.2,W,'xyzZ')): k.box('mur',x0,x1,.3,dep,0,gh+full*fh,sk)
    k.box('mur',0,W,dep-.2,dep,0,gh+full*fh,'yxXzZ')
    for fl in range(1,full):
        for j in range(3):
            y=2.+j*2.7
            for x,s in ((0,-1),(W,1)):
                if side and (j+fl)%2==0: k.box('vitre_b',min(x,x+s*.02),max(x,x+s*.02),y,y+.7,gh+fl*fh+1.2,gh+fl*fh+2.1); k.box('modenature',min(x,x+s*.06),max(x,x+s*.06),y-.05,y+.75,gh+fl*fh+1.12,gh+fl*fh+1.2)
    for fl in range(floors+1):
        z=gh+fl*fh; deep=-.98 if (balc and 0<=fl<floors) else -.35; k.box('modenature' if not chantier or fl<full else 'beton',-.2,W+.2,deep,.36,z-.16,z+.04); k.box('beton',.1,W-.1,.36,dep-.1,z-.16,z+.04)
    for i in range(bays):
        x0,x1=i*bw+.17,(i+1)*bw-.17; shop(k,x0,x1,gh,i,awn[i%len(awn)]=='1',shops[i%len(shops)]=='o')
        for fl in range(full):
            z=gh+fl*fh+.04; tp=gh+(fl+1)*fh-.16; door=bool(balc) and (i+fl+seed)%2==0; w=x1-x0; a0,a1=x0+w*.17,x1-w*.17; z0=z+.02 if door else z+.92; z1=z+2.2; gl='vitre_'+g.choice('abc')
            k.box(mur,x0,a0,.1,.3,z,tp,'YzZxX'); k.box(mur,a1,x1,.1,.3,z,tp,'YzZxX'); k.box(mur,a0,a1,.1,.3,z1,tp,'YZxX')
            for a,b in ((a0,a0),(a1,a1)): k.quad(mur,[(a,.1,z0),(a,.28,z0),(a,.28,z1),(a,.1,z1)] if a==a0 else [(a,.28,z0),(a,.1,z0),(a,.1,z1),(a,.28,z1)],[0]*4)
            if not door: k.box(mur,a0,a1,.1,.3,z,z0,'YzxX')
            window(k,a0,a1,z0,z1,.1,door,fl<3 or g.random()<.5,gl)
            if balc:
                railing(k,x0-.17 if i else -.2,x1+.17 if i<bays-1 else W+.2,-.95,z,balc)
                if g.random()<.38: laundry(k,x0,x1,-.72,z+1.95)
            if g.random()<.55: ac(k,g.uniform(x0+.02,x0+.2) if g.random()<.5 else x1-.95,.1,z+2.28)
        for fl in range(full,floors):
            z=gh+fl*fh+.04
            if g.random()<.6: k.box('parpaing',x0,x1,.1,.3,z,z+g.choice([.6,1.0,1.4,2.0]),'z')
    if chantier:
        for fl in range(full,floors):
            z=gh+fl*fh
            for i in range(bays+1):
                for y in (.05,dep/2,dep-.35): k.box('beton',max(0,min(W-.3,i*bw-.15)),max(.3,min(W,i*bw+.15)),y,y+.3,z,z+fh-.16,'zZ')
            for i in range(bays*2+1):
                for y in (1.6,4.,7.): x=.4+i*(W-.8)/(bays*2); k.cyl('bois',x+g.uniform(-.1,.1),y,z+.04,z+fh-.16,.035,6)
        for i in range(bays+1):
            for a in (-.1,.1):
                for y in (.08,.28): h=g.uniform(.8,1.3); x=max(.12,min(W-.12,i*bw+a)); k.box('fer',x,x+.014,y,y+.014,H,H+h)
    else: roof_bits(k,W,H,dep,rebar)
    k.box('clim',.22,.31,-.10,-.02,.25,gh+full*fh,'zZ'); k.box('modenature',-.1,W+.1,-.12,.3,0,.10,'z')
    k.mark('fin_facade',W,0,H); return k.save(name),W
def finish(k,name): return k.save(name)
def maison(name,w,d,h,seed,mur='mur',tin='tole',terrasse=False):
    k=K(seed); g=k.g; dx=w*.42; ops=[(dx,dx+.95,0,2.1,1)]+[(c,c+1.15,1.0,2.05,0) for c in (dx-2.0,dx+1.6,dx+3.4) if .3<c<w-1.4]; ops.sort(); xs=0
    for a0,a1,z0,z1,isd in ops:
        k.box(mur,xs,a0,0,.18,0,h,'zZYxX'); k.box(mur,a0,a1,0,.18,z1,h,'ZYxX'); xs=a1
        for a,s in ((a0,1),(a1,-1)): q=[(a,0,z0),(a,.16,z0),(a,.16,z1),(a,0,z1)]; k.quad(mur,q if s>0 else q[::-1],[0]*4)
        if isd: k.box('porte',a0,a1,.10,.15,0,z1,'xXYzZ'); [k.box('porte',a0+.1,a1-.1,.085,.10,z,z+.8,'Y') for z in (.15,1.1)]
        else: k.box(mur,a0,a1,0,.18,0,z0,'zYxX'); window(k,a0,a1,z0,z1,-.02,False,True,'vitre_'+g.choice('abc'))
    k.box(mur,xs,w,0,.18,0,h,'zZYxX')
    for x0,x1,s in ((0,.18,'XyYzZ'),(w-.18,w,'xyYzZ')): k.box(mur,x0,x1,0,d,0,h,s)
    k.box(mur,0,w,d-.18,d,0,h,'zZyxX'); k.box('beton',-.3,w+.3,-.9,d+.2,-.15,.10,'z')
    rise=1.15; o=.55
    for s,xa in ((0,0.),(1,w)): 
        q=[(xa,0,h),(xa,d,h),(xa,d/2,h+rise)]; k.quad(mur,q if s else q[::-1],[0,0,1] if s else [1,0,0])
    ov=1.35 if terrasse else .75; sl=rise/(d/2); k.slope(tin,(-o,-ov,h-sl*ov),(w+2*o,0,0),(0,d/2+ov,rise+sl*ov)); k.slope(tin,(w+o,d+o,h-sl*o),(-w-2*o,0,0),(0,-d/2-o,rise+sl*o)); k.box(tin,-o,w+o,d/2-.14,d/2+.14,h+rise+.02,h+rise+.06)
    q=.1
    while q<w: T=Matrix.Translation((q,-ov+.05,h-sl*ov-.07))@Matrix.Rotation(math.atan(sl),4,'X'); k.box('bois',0,.06,0,ov,-.04,.04,'',T); q+=1.05
    if terrasse:
        for x in (.1,w*.35,w*.65,w-.22): k.box('modenature',x,x+.14,-1.2,-1.06,.1,h-sl*1.15)
        railing(k,.1,w*.35,-1.18,.1,'claustra'); railing(k,w*.65,w-.1,-1.18,.1,'claustra'); k.box('beton',-.3,w+.3,-1.4,-.9,-.15,.10,'z')
    for i in range(7): x=g.uniform(0,w-.4); t=g.uniform(-.2,d/2-.5); k.box('parpaing',x,x+.4,t,t+.2,h+sl*t+.05,h+sl*t+.24)
    k.box('clim',-.12,-.02,.3,.4,1.5,1.8); return k.save(name)
def hip(k,mat,x0,x1,y0,y1,z,rise,th=.05):
    d=(y1-y0)/2; ym=(y0+y1)/2; a,b=(x0+d,ym,z+rise),(x1-d,ym,z+rise); L=math.hypot(d,rise)/2
    for q in ([(x0,y0,z),(x1,y0,z),b,a],[(x1,y1,z),(x0,y1,z),a,b]): W=(x1-x0)/2; k.quad(mat,q,[0]*4,[(0,0),(W,0),(W-d/2,L),(d/2,L)])
    for q in ([(x1,y0,z),(x1,y1,z),b],[(x0,y1,z),(x0,y0,z),a]): k.quad(mat,q,[0]*3,[(0,0),(d,0),(d/2,L)])
    k.quad('bois',[(x0,y1,z-.02),(x1,y1,z-.02),(x1,y0,z-.02),(x0,y0,z-.02)],[0]*4)
def galerie(name,seed,bays=5):
    """maison commerciale ancienne à galerie, R+1"""
    k=K(seed); bw=3.4; W=bays*bw; g=k.g; dep=10; gh=4.0; H=7.6
    k.box('mur',0,W,2.2,dep,gh,H,'yzZ'); k.box('mur',0,W,2.2,dep,0,gh,'yzZ')
    for i in range(bays):
        x0,x1=i*bw,(i+1)*bw; a0,a1=x0+.9,x1-.9
        k.box('mur',x0,a0,2.0,2.22,0,gh,'YzZxX'); k.box('mur',a1,x1,2.0,2.22,0,gh,'YzZxX'); k.box('mur',a0,a1,2.0,2.22,2.9,gh,'YZxX')
        for q in range(2):
            c=a0+q*(a1-a0)/2; k.box('porte',c+.02,c+(a1-a0)/2-.02,2.08,2.13,.05,2.9,'YzZ')
            for s in range(11): k.box('porte',c+.1,c+(a1-a0)/2-.1,2.055,2.08,.5+s*.2,.6+s*.2,'Y')
        k.box('mur',x0,a0,2.0,2.22,gh,H,'YzZxX'); k.box('mur',a1,x1,2.0,2.22,gh,H,'YzZxX'); k.box('mur',a0,a1,2.0,2.22,gh+2.5,H,'YZxX')
        for q in range(2):
            c=a0+q*(a1-a0)/2; k.box('porte',c+.02,c+(a1-a0)/2-.02,2.08,2.13,gh+.05,gh+2.5,'YzZ')
            for s in range(10): k.box('porte',c+.1,c+(a1-a0)/2-.1,2.055,2.08,gh+.3+s*.2,gh+.4+s*.2,'Y')
        k.mark(f'enseigne_{i}',(x0+x1)/2,-.08,gh-.42,bw-.6)
    for i in range(bays+1):
        x=min(max(i*bw,.14),W-.14); k.box('modenature',x-.17,x+.17,-.05,.29,0,.35); k.cyl('modenature',x,.12,.35,gh-.6,.12,10); k.box('modenature',x-.17,x+.17,-.05,.29,gh-.6,gh-.45); k.box('bois',x-.07,x+.07,.05,.19,gh+.05,H-.1)
    k.box('modenature',-.1,W+.1,-.05,.29,gh-.45,gh-.1); k.box('bois',-.1,W+.1,-.1,2.1,gh-.1,gh+.05); railing(k,0,W,.06,gh+.05,'barreaux','bois'); k.box('bois',-.1,W+.1,.03,.2,H-.12,H)
    k.box('beton',-.2,W+.2,-.3,dep+.1,-.1,.12,'z'); hip(k,'tole',-.7,W+.7,-.8,dep+.6,H,2.6); return k.save(name)
def villa_veranda(name,seed):
    """bâtiment administratif ancien sur soubassement, véranda périphérique (création originale)"""
    k=K(seed); W=16.; dep=11.; b=1.2; H=5.6
    k.box('modenature',-2.2,W+2.2,-2.2,dep+2.2,0,b,'z')
    for i in range(6): k.box('beton',W/2-1.8,W/2+1.8,-2.2-.32*(6-i),-2.2,i*.2,(i+1)*.2-.0,'zY')
    n=5; bw=W/n
    for i in range(n):
        x0,x1=i*bw,(i+1)*bw; a0,a1=x0+bw/2-.65,x0+bw/2+.65
        k.box('mur',x0,a0,0,.3,b,H,'YzZxX'); k.box('mur',a1,x1,0,.3,b,H,'YzZxX'); k.box('mur',a0,a1,0,.3,b+2.9,H,'YZxX'); k.quad('mur',[(a0,0,b),(a0,.3,b),(a0,.3,b+2.9),(a0,0,b+2.9)],[0]*4); k.quad('mur',[(a1,.3,b),(a1,0,b),(a1,0,b+2.9),(a1,.3,b+2.9)],[0]*4)
        k.box('vitre_a',a0,a1,.2,.22,b,b+2.9,'YxXzZ'); k.box('modenature',a0-.12,a1+.12,-.05,0,b+2.9,b+3.1)
        for q in (a0-.68,a1+.03):
            k.box('porte',q,q+.65,-.06,-.02,b+.05,b+2.85)
            for s in range(12): k.box('porte',q+.06,q+.59,-.08,-.06,b+.2+s*.21,b+.31+s*.21,'Y')
    k.box('mur',0,.3,0,dep,b,H,'XyzZ'); k.box('mur',W-.3,W,0,dep,b,H,'xyzZ'); k.box('mur',0,W,dep-.3,dep,b,H,'yxXzZ')
    cols=[(-2+i*(W+4)/6,-2) for i in range(7)]+[(x,-2+j*(dep+4)/4) for x in (-2,W+2) for j in range(1,5)]
    for x,y in cols: k.box('modenature',x-.18,x+.18,y-.18,y+.18,b,b+.3); k.cyl('modenature',x,y,b+.3,4.5,.13,10,.11); k.box('modenature',x-.18,x+.18,y-.18,y+.18,4.5,4.65)
    k.box('modenature',-2.2,W+2.2,-2.15,-1.85,4.65,4.95); k.box('modenature',-2.15,-1.85,-1.85,dep+2,4.65,4.95); k.box('modenature',W+1.85,W+2.15,-1.85,dep+2,4.65,4.95)
    for i in range(6):
        if i not in (2,3): xa=-2+i*(W+4)/6; railing(k,xa+.2,xa+(W+4)/6-.2,-2.05,b,'claustra')
    hip(k,'tuile',-2.8,W+2.8,-2.8,dep+2.8,4.95,4.4); k.mark('enseigne_0',W/2,-2.17,4.8,4); return k.save(name)
def tour(name,seed,floors=9):
    k=K(seed); g=k.g; W=15.3; dep=13.; gh=4.6; fh=3.4; n=9; H=gh+floors*fh
    for i in range(4): x=i*W/3; k.cyl('modenature',min(max(x,.3),W-.3),.4,0,gh,.3,14)
    k.box('vitre_a',.3,W-.3,1.8,1.85,0,gh,'xXYzZ'); k.box('interieur',.3,W-.3,1.85,dep-.2,0,gh,'yzZ')
    for i in range(10): x=.3+i*(W-.6)/9; k.box('alu',x-.03,x+.03,1.72,1.8,0,gh,'YzZ')
    k.box('beton',-.3,W+.3,-.4,dep+.3,-.1,.15,'z')
    for fl in range(floors):
        z=gh+fl*fh
        for (T,L) in ((Matrix(),W),(Matrix.Translation((W,0,0))@Matrix.Rotation(math.pi/2,4,'Z'),dep),(Matrix.Translation((W,dep,0))@Matrix.Rotation(math.pi,4,'Z'),W),(Matrix.Translation((0,dep,0))@Matrix.Rotation(-math.pi/2,4,'Z'),dep)):
            c=int(L/1.7); p=L/c; k.box('carrelage',0,L,-.12,.1,z,z+1.0,'YzxX',T); k.box('modenature',-.12,L+.12,-.2,.1,z-.06,z+.06,'Y',T)
            for i in range(c): k.box('vitre_'+g.choice('abc'),i*p,(i+1)*p,-.04,-.02,z+1.0,z+fh-.06,'xXYzZ',T); k.box('alu',i*p-.035,i*p+.035,-.12,-.02,z+1.,z+fh-.06,'YzZ',T)
    k.box('modenature',-.15,W+.15,-.2,dep+.15,H-.06,H+.9,'z'); k.box('modenature',4,10,4,9.5,H+.9,H+3.6,'z'); 
    for i in range(3): k.box('clim',10.6+i*1.4,11.7+i*1.4,6,7.4,H+.9,H+1.9,'z')
    k.mark('enseigne_0',W/2,-.25,H+.4,6); return k.save(name)
def villa_moderne(name,seed):
    k=K(seed); k.box('mur',0,9,0,9,0,3.3,'z'); k.box('mur',2.6,12.4,1.2,9,3.5,6.8,'z'); k.box('modenature',-.5,12.8,-1.6,9.3,3.3,3.5); k.box('modenature',2.2,12.8,.6,9.3,6.8,7.0); k.box('modenature',2.2,12.8,.6,.75,7.0,7.5)
    for x in (9.4,12.2): k.box('modenature',x,x+.25,-1.4,-1.15,0,3.3)
    k.box('interieur',9,12.4,1.2,9,0,3.3,'yz'); k.box('carrelage',3.7,5.3,-.05,0,0,3.3,'Y'); k.box('porte',4.,5.,-.09,-.05,0,2.3,'Y')
    for a,b,z0,z1,y in ((.6,3.1,.5,2.5,0),(6.,8.4,.5,2.5,0),(3.4,6.,3.6,6.,1.2),(7.,9.4,4.4,6.,1.2),(10.1,11.9,4.4,6.,1.2)):
        k.box('modenature',a-.12,b+.12,y-.10,y,z0-.12,z1+.12,'Y'); k.box('vitre_b',a,b,y-.115,y-.10,z0,z1,'Y'); 
        for q in (a,(a+b)/2-.03,b-.06): k.box('alu',q,q+.06,y-.14,y-.115,z0,z1,'Y')
        if z0<1: 
            q=a+.12
            while q<b: k.box('fer',q,q+.016,y-.17,y-.155,z0,z1); q+=.13
    railing(k,2.6,12.4,-1.5,3.5,'barreaux','alu'); ac(k,5.6,1.2,6.05); k.cyl('reservoir',11,7.5,7.0,8.5,.7,14); k.box('beton',-1,13.4,-2.4,9.6,-.15,.08,'z'); return k.save(name)
def cloture(name,seed,portail,L=6.):
    k=K(seed); g=k.g; h=2.5; a=1.2 if portail else L
    if portail:
        k.box('mur',0,a,0,.2,0,h,'z'); k.box('mur',L-.4,L,0,.2,0,h,'z'); k.box('modenature',-.04,a,-.05,.25,h,h+.1); k.box('modenature',L-.4,L+.04,-.05,.25,h,h+.1)
        for x in (a,L-.75): k.box('modenature',x,x+.35,-.08,.28,0,h+.35,'z'); k.box('modenature',x-.06,x+.41,-.14,.34,h+.35,h+.47)
        for x0,x1 in ((a+.35,(a+L-.4)/2-.01),((a+L-.4)/2+.01,L-.75)):
            k.box('fer',x0,x1,.06,.10,.1,h-.1); q=x0+.12
            while q<x1-.05: k.box('fer',q,q+.05,.03,.06,.2,h-.2,'Y'); q+=.2
            q=x0+.08
            while q<x1: k.cyl('fer',q,.08,h-.1,h+.18,.018,5,.002); q+=.16
        k.box('clim',.6,.75,-.05,0,1.35,1.6)
    else:
        k.box('mur',0,L,0,.2,0,h,'z'); k.box('modenature',0,L,-.05,.25,h,h+.1); 
        for x in (0,L/2,L-.3): k.box('modenature',x,x+.3,-.05,.25,0,h,'zZ')
        for i in range(260):
            x=g.gauss(L*.5,L*.2); 
            if not .1<x<L-.1: continue
            y=g.uniform(-.55,.4); z=h+.25-abs(g.gauss(0,.45))*(1 if y<-.05 else .3)+g.uniform(0,.3); r=g.uniform(.05,.11); T=Matrix.Translation((x,y,z))@Matrix.Rotation(g.uniform(0,6),4,'Z')@Matrix.Rotation(g.uniform(-1,1),4,'X'); m='fleur' if g.random()<.42 else 'verdure'
            k.quad(m,[T@Vector(p) for p in ((-r,0,-r),(r,0,-r),(r*.6,0,r),(-r*.6,0,r))],[0]*4); k.quad(m,[T@Vector(p) for p in ((-r*.6,0,r),(r*.6,0,r),(r,0,-r),(-r,0,-r))],[0]*4)
    return k.save(name)
def hangar(name,seed):
    k=K(seed); W=20.; dep=26.; h=7.; r=2.4
    k.box('parpaing',0,W,0,.2,0,1.6,'zYxX'); 
    for x0,x1 in ((0,6),(14,W)): k.box('tole',x0,x1,.03,.12,1.6,h,'YzZxX')
    k.box('tole',6,14,.03,.12,5.4,h,'YZxX'); k.box('rideau',6.2,13.8,-.02,.02,.0,5.3,'xXYzZ'); k.box('fer',6,6.2,-.06,.2,0,5.4); k.box('fer',13.8,14,-.06,.2,0,5.4); k.box('fer',6,14,-.06,.2,5.3,5.45)
    k.quad('tole',[(0,.03,h),(W,.03,h),(W/2,.03,h+r)],[0,0,1])
    for x0,x1,s in ((0,.2,'XyzZ'),(W-.2,W,'xyzZ')): k.box('parpaing',x0,x1,0,dep,0,1.6,s); k.box('tole',x0+.03,x1-.03,0,dep,1.6,h,s)
    k.box('tole',0,W,dep-.1,dep,0,h,'yzZxX'); k.quad('tole',[(W,dep,h),(0,dep,h),(W/2,dep,h+r)],[0,0,1])
    k.slope('tole',(-.5,-.6,h-.1),(0,0,0) if 0 else (0,dep+1.2,0),(W/2+.5,0,r+.12)) if 0 else None
    for s in (0,1):
        q=[(-.5,-.6,h-.12),(W/2,-.6,h+r),(W/2,dep+.6,h+r),(-.5,dep+.6,h-.12)]; q=q if not s else [(W-a,b,c) for a,b,c in q][::-1]; U=(dep+1.2)/2; V=math.hypot(W/2+.5,r)/2
        uv=[(0,0),(0,V),(U,V),(U,0)]; k.quad('tole',q,[0]*4,uv if not s else uv[::-1]); k.quad('tole',q[::-1],[0]*4,uv[::-1] if not s else uv)
    k.mark('enseigne_0',W/2,-.08,6.3,7); return k.save(name)
def kiosque(name,seed):
    k=K(seed); k.box('bois',0,2.4,0,2,0,.12); k.box('tole',0,2.4,1.94,2,.12,2.3); k.box('tole',0,.06,0,2,.12,2.3); k.box('tole',2.34,2.4,0,2,.12,2.3); k.box('tole',0,2.4,0,.06,.12,1.0); k.box('bois',-.05,2.45,-.4,.15,1.0,1.05); k.box('interieur',.06,2.34,1.88,1.93,.12,2.3,'Y')
    for s in range(3):
        z=1.15+s*.38; k.box('bois',.08,2.32,1.6,1.9,z,z+.025); q=.12
        while q<2.1: w=k.g.uniform(.1,.24); k.box('produit_'+k.g.choice('abcd'),q,q+w*.9,1.64,1.86,z+.025,z+.025+k.g.uniform(.12,.28),'z'); q+=w
    k.slope('tole',(-.25,-.95,2.22),(2.9,0,0),(0,3.2,.38)); 
    for x in (0,2.34): k.box('bois',x,x+.06,-.8,-.74,0,2.22)
    k.mark('enseigne_0',1.2,-.03,2.12,2.1); return k.save(name)
def caniveau(name,seed):
    k=K(seed); L=5.; k.box('beton',0,L,0,.15,-.6,.12,'z'); k.box('beton',0,L,.75,.9,-.6,.12,'z'); k.quad('reservoir',[(0,.15,-.5),(L,.15,-.5),(L,.75,-.5),(0,.75,-.5)],[0]*4)
    for i in range(8):
        if i in (3,): continue
        T=Matrix.Translation((i*.625+.02,0,.12))@Matrix.Rotation(k.g.uniform(-.02,.02),4,'X'); k.box('beton',0,.58,.02,.88,0,.09,'',T)
    return k.save(name)
objs=[]
def add(r): objs.append(r[0] if isinstance(r,tuple) else r)
add(immeuble('immeuble_a_3t_r2',3,2,11,'mur',shops='ofo',awn='101'))
add(immeuble('immeuble_b_4t_r3',4,3,12,'barreaux',shops='offo',awn='0101'))
add(immeuble('immeuble_c_4t_r4_carrele',4,4,13,'claustra','carrelage','foof','1001',rebar=False))
add(immeuble('immeuble_d_5t_r5',5,5,14,'barreaux',shops='foffo',awn='01001'))
add(immeuble('immeuble_e_3t_r1',3,1,15,None,shops='fof',awn='111'))
add(immeuble('immeuble_f_4t_chantier',4,4,16,'mur','parpaing','fofo','0000',chantier=2))
add(immeuble('immeuble_g_5t_r3',5,3,17,'claustra',shops='offof',awn='10010'))
add(galerie('commerce_galerie_ancien',18)); add(villa_veranda('batiment_veranda_ancien',19)); add(tour('tour_bureaux_vitree',20)); add(villa_moderne('villa_bonapriso',21))
add(maison('maison_enduit',8,6.5,2.9,22)); add(maison('maison_parpaing',7,6,2.7,23,'parpaing')); add(maison('maison_terrasse',10,7,3.0,24,terrasse=True))
add(cloture('cloture_bougainvillier',25,False)); add(cloture('cloture_portail',26,True)); add(hangar('hangar_bonaberi',27)); add(kiosque('kiosque_tole',28)); add(caniveau('caniveau_dalles',29))
x=0
for o in objs: o.location.x=x; x+=o.dimensions.x+4
textured(); bpy.ops.file.make_paths_relative() if 0 else None
bpy.ops.wm.save_as_mainfile(filepath=BLEND,compress=True,relative_remap=True)
