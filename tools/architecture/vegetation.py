"""Végétation tropicale originale. Usage : python vegetation.py <dossier_glb>"""
import sys,os,math; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import vegetation_lib as lib; from vegetation_lib import *
OUT=os.path.abspath(sys.argv[1]); pl={}
def P_(n,c,r):
    if n not in pl:
        x=D.materials.new(n); x.use_nodes=True; b=[q for q in x.node_tree.nodes if q.type=='BSDF_PRINCIPLED'][0]; b.inputs['Base Color'].default_value=srgb(c); b.inputs['Roughness'].default_value=r; x.use_backface_culling=False; pl[n]=x
    return pl[n]
lib.wood=lambda h='':P_('ecorce','#6a5b4a',.9); lib.paint=lambda h,*a:P_('tige','#6f7a3a',.6)
items={'manguier_a':(lambda:lib.tree(0,0,8.6,3.6,3,11000),'#38561f'),'manguier_b':(lambda:lib.tree(0,0,9.6,4.2,8,13000),'#42602a'),'badamier':(lambda:lib.tree(0,0,7.2,3.4,12,9000),'#4c6b2a'),'palmier_a':(lambda:lib.palm(0,0,9,2),'#4a6a26'),'palmier_b':(lambda:lib.palm(0,0,7,5,3.1,lean=.3),'#4f7029'),'bananier':(lambda:[lib.banana(0,0,2.8,1),lib.banana(.7,.4,2.2,2),lib.banana(-.4,.7,1.8,4)],'#557a2b')}
for n,(f,c) in items.items():
    reset(); pl.clear(); lib._c.clear(); lib.leaf=lambda *a:P_('feuille',c,.5); f()
    for o in list(C.scene.objects):
        if o.type=='CURVE': o.data.bevel_resolution=0 if o.data.bevel_depth<.1 else 2
    bpy.ops.object.select_all(action='SELECT'); C.view_layer.objects.active=[o for o in C.scene.objects if o.type=='MESH'][0]; bpy.ops.object.convert(target='MESH'); bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.join(); o=C.object; o.name=n; bpy.ops.object.transform_apply()
    me=o.data; ix=[i for i,m in enumerate(me.materials) if m.name=='feuille']
    if 'm' in n[:1] or n=='badamier':
        # normales orientées depuis le centre du houppier : ombrage doux, sans scintillement
        vs=[v.co for p in me.polygons if p.material_index in ix for v in (me.vertices[p.vertices[0]],)]; ce=sum(vs,Vector())/len(vs); ce.z-=1.2; no=[tuple(cn.vector) for cn in me.corner_normals]
        for p in me.polygons:
            if p.material_index in ix:
                for l in p.loop_indices: d=(me.vertices[me.loops[l].vertex_index].co-ce).normalized(); no[l]=tuple((d*.8+p.normal*(.35 if p.normal.dot(d)>0 else -.35)).normalized())
        me.normals_split_custom_set(no)
    me.calc_loop_triangles(); bpy.ops.export_scene.gltf(filepath=f'{OUT}/{n}.glb',export_format='GLB',export_yup=True); print('KIT',n,len(me.loop_triangles),[round(q,1) for q in o.dimensions],os.path.getsize(f'{OUT}/{n}.glb')//1024,'Ko')
