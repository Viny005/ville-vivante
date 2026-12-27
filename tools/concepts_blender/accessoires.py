import sys,os; import lib; from lib import *
plain={}
def P_(name,c,r=.6,m=0.,two=False):
    k=(name,c)
    if k not in plain:
        x=D.materials.new(name+'_'+c.strip('#')); x.use_nodes=True; b=[n for n in x.node_tree.nodes if n.type=='BSDF_PRINCIPLED'][0]; b.inputs['Base Color'].default_value=srgb(c); b.inputs['Roughness'].default_value=r; b.inputs['Metallic'].default_value=m; x.use_backface_culling=not two; plain[k]=x
    return plain[k]
lib.paint=lambda h,rough=.5,metal=0.,dirt=0: P_('peint',h,rough,metal)
lib.wood=lambda h='#7b5a3c': P_('bois',h,.85); lib.concrete=lambda h='#8f8a80',wet=0: P_('beton',h,.9); lib.cloth=lambda h: P_('toile',h,.9,0,True); lib.leaf=lambda h='#2f4a1c',h2='': P_('feuille',h,.45,0,True); lib.tin=lambda h='#9aa0a0',rust=.6,rough=.45: P_('tole',h,.6,.4)
src=open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'wouri.py')).read(); a=src.index('def pirogue'); pir=src[a:src.index('pirogue(1.9')]
out=os.path.join(sys.argv[1],''); os.makedirs(out,exist_ok=True)
items=dict(chaise_plastique=lambda:lib.chair(0,0,0),table_bar=lambda:lib.table(0,0),parasol_marche=lambda:lib.parasol(0,0,'#c8371f',tilt=0),etal_fruits=lambda:lib.stall(0,0),manguier=lambda:lib.tree(0,0,9,3.8,3,9000),palmier=lambda:lib.palm(0,0,9,2),bananier=lambda:lib.banana(0,0,2.8,1),poteau_electrique=lambda:lib.pole(0,0,8.5,arm=1,lamp=P_('lampe','#ffe0b0')),pirogue=lambda:lib.pirogue(0,0,0))
for n,f in items.items():
    reset(); plain.clear(); lib._c.clear(); 
    exec(pir,lib.__dict__); lib.P=math.pi; f()
    bpy.ops.object.select_all(action='SELECT'); C.view_layer.objects.active=[o for o in C.scene.objects if o.type=='MESH'][0]
    bpy.ops.object.convert(target='MESH'); bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.join(); o=C.object; o.name=n; bpy.ops.object.transform_apply(location=True)
    o.data.calc_loop_triangles(); tris=len(o.data.loop_triangles); bpy.ops.export_scene.gltf(filepath=out+n+'.glb',export_format='GLB'); print('KIT',n,tris,[round(x,2) for x in o.dimensions],os.path.getsize(out+n+'.glb')//1024,'Ko')
