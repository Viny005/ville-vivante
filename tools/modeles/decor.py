import bpy, math, random
import scene, anims
from mathutils import Vector
def bring(name):
    old=set(bpy.data.objects); oa=set(bpy.data.actions)
    with bpy.data.libraries.load(f'/tmp/work/glb/{name}.blend') as (s,d): d.objects=s.objects; d.actions=s.actions if name not in('taxi','moto_taxi') and not name.startswith('berline') else []
    new=[o for o in d.objects if o]; [bpy.context.collection.objects.link(o) for o in new if o.name not in bpy.context.collection.objects]
    root=[o for o in new if o.parent is None][0]; acts={a.name.split('.0')[0]:a for a in d.actions if a}
    return root,new,acts
def pose(root,acts,n,f):
    a=acts[n]; ad=root.animation_data or root.animation_data_create(); ad.action=a
    if a.slots: ad.action_slot=a.slots[0]
    # figer la pose à l'image f (les personnages d'une scène ont des images différentes)
    bpy.context.scene.frame_set(f); bpy.context.view_layer.update(); M={b.name:(b.rotation_quaternion.copy(),b.location.copy()) for b in root.pose.bones}; ad.action=None
    for b in root.pose.bones: b.rotation_quaternion,b.location=M[b.name]
def expr(objs,**k):
    for o in objs:
        if o.type=='MESH' and o.data.shape_keys:
            for n,v in k.items():
                q=o.data.shape_keys.key_blocks.get(n)
                if q:q.value=v
def smooth(objs,l=1):
    for o in objs:
        if o.type=='MESH' and not o.name.split('.')[0].endswith(('afro','barbe','nattes','cheveux')) and 'hair' not in o.name: m=o.modifiers.new('s','SUBSURF'); m.levels=0; m.render_levels=l
def noise_mat(name,c1,c2,scale,rough,bump=.3,c3=None,wet=0,brick=False):
    m=bpy.data.materials.new(name); m.use_nodes=True; nt=m.node_tree; N=nt.nodes; L=nt.links; b=N['Principled BSDF']; tc=N.new('ShaderNodeTexCoord')
    def nz(s,d=8,r=.6): n=N.new('ShaderNodeTexNoise'); n.inputs['Scale'].default_value=s; n.inputs['Detail'].default_value=d; n.inputs['Roughness'].default_value=r; L.new(tc.outputs['Object'],n.inputs['Vector']); return n
    a=nz(scale); r=N.new('ShaderNodeValToRGB'); r.color_ramp.elements[0].position=.35; r.color_ramp.elements[1].position=.68; r.color_ramp.elements[0].color=(*c1,1); r.color_ramp.elements[1].color=(*c2,1); L.new(a.outputs[0],r.inputs[0]); col=r.outputs[0]
    f=nz(scale*45,4,.7); mx=N.new('ShaderNodeMix'); mx.data_type='RGBA'; mx.blend_type='OVERLAY'; mx.inputs[0].default_value=.55; L.new(col,mx.inputs[6]); L.new(f.outputs[0],mx.inputs[7]); col=mx.outputs[2]
    h=f.outputs[0]
    if brick:
        bk=N.new('ShaderNodeTexBrick'); bk.inputs['Scale'].default_value=1; bk.inputs['Brick Width'].default_value=.42; bk.inputs['Row Height'].default_value=.21; bk.inputs['Mortar Size'].default_value=.009; bk.inputs['Mortar Smooth'].default_value=.6; mp=N.new('ShaderNodeMapping'); mp.inputs['Rotation'].default_value=(math.pi/2,0,0); L.new(tc.outputs['Object'],mp.inputs[0]); L.new(mp.outputs[0],bk.inputs[0]); mt=N.new('ShaderNodeMath'); mt.operation='MULTIPLY_ADD'; mt.inputs[1].default_value=-1.2; L.new(bk.outputs['Fac'],mt.inputs[0]); L.new(f.outputs[0],mt.inputs[2]); h=mt.outputs[0]
        sx=N.new('ShaderNodeSeparateXYZ'); L.new(tc.outputs['Object'],sx.inputs[0]); g=nz(2.2); ad=N.new('ShaderNodeMath'); ad.operation='MULTIPLY_ADD'; ad.inputs[1].default_value=1.1; L.new(g.outputs[0],ad.inputs[0]); L.new(sx.outputs[2],ad.inputs[2]); rr=N.new('ShaderNodeMapRange'); rr.inputs[1].default_value=.55; rr.inputs[2].default_value=1.15; rr.inputs[3].default_value=.85; rr.inputs[4].default_value=0; L.new(ad.outputs[0],rr.inputs[0]); m2=N.new('ShaderNodeMix'); m2.data_type='RGBA'; L.new(rr.outputs[0],m2.inputs[0]); L.new(col,m2.inputs[6]); m2.inputs[7].default_value=(*c3,1); col=m2.outputs[2]
    b.inputs['Roughness'].default_value=rough
    if wet:
        w=nz(.55,3,.5); wr=N.new('ShaderNodeValToRGB'); wr.color_ramp.elements[0].position=.55-wet*.1; wr.color_ramp.elements[1].position=.60-wet*.1; L.new(w.outputs[0],wr.inputs[0]); inv=N.new('ShaderNodeMapRange'); inv.inputs[3].default_value=rough; inv.inputs[4].default_value=.03; L.new(wr.outputs[0],inv.inputs[0]); L.new(inv.outputs[0],b.inputs['Roughness']); dk=N.new('ShaderNodeMix'); dk.data_type='RGBA'; dk.blend_type='MULTIPLY'; L.new(wr.outputs[0],dk.inputs[0]); L.new(col,dk.inputs[6]); dk.inputs[7].default_value=(.35,.33,.31,1); col=dk.outputs[2]
        hm=N.new('ShaderNodeMix'); L.new(wr.outputs[0],hm.inputs[0]); L.new(h,hm.inputs[2]); hm.inputs[3].default_value=.35; h=hm.outputs[0]
    L.new(col,b.inputs['Base Color']); bp=N.new('ShaderNodeBump'); bp.inputs['Strength'].default_value=bump; bp.inputs['Distance'].default_value=.02; L.new(h,bp.inputs['Height']); L.new(bp.outputs[0],b.inputs['Normal']); return m
def box(c,s,m,rot=(0,0,0)):
    bpy.ops.mesh.primitive_cube_add(size=1,location=c,rotation=rot); o=bpy.context.object; o.scale=s; bpy.ops.object.transform_apply(location=False,rotation=False,scale=True); o.data.materials.append(m); return o
def plain(n,c,r=.6,metal=0):
    m=bpy.data.materials.new(n); m.use_nodes=True; b=m.node_tree.nodes['Principled BSDF']; b.inputs[0].default_value=(*c,1); b.inputs['Roughness'].default_value=r; b.inputs['Metallic'].default_value=metal; return m
def street(wally=5.0,wet=.5,wall=((.22,.36,.38),(.40,.52,.50)),sunrot=(.80,.12,-.55),power=4.2):
    """décor neutre de présentation : bitume usé, bas-côté de latérite, mur de parpaings enduits, tôle"""
    asph=noise_mat('bitume',(.035,.034,.033),(.085,.080,.074),1.6,.82,.35,wet=wet); lat=noise_mat('laterite',(.20,.075,.032),(.36,.16,.075),1.1,.95,.8)
    bpy.ops.mesh.primitive_plane_add(size=80); bpy.context.object.data.materials.append(asph)
    bpy.ops.mesh.primitive_grid_add(x_subdivisions=160,y_subdivisions=12,size=1,location=(0,wally-1.15,.012)); g=bpy.context.object; g.scale=(40,2.3,1); r=random.Random(3)
    for v in g.data.vertices: v.co.z=.02*r.random(); v.co.y+=(.05*math.sin(v.co.x*60)+.03*r.random())*(v.co.y<-.45)
    g.data.materials.append(lat)
    W=noise_mat('mur',wall[0],wall[1],1.4,.93,.55,c3=(.22,.10,.05),brick=True); box((0,wally+.15,1.35),(40,.2,2.7),W)
    cg=plain('poteau',(.42,.40,.36),.9)
    for x in range(-18,19,4): box((x+.7,wally+.02,1.4),(.26,.16,2.8),W)
    box((0,wally+.13,2.74),(40,.30,.09),cg)
    scene.world('park',.75,1.9); scene.sun(sunrot,power,(1,.90,.76),.012)
def shot(p,cam,w,h,spp=64,exp=.3): scene.cam(*cam); scene.render(p,w,h,spp,exp=exp)
