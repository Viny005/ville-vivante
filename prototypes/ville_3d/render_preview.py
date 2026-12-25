import bpy, bmesh, json, math, sys, os
from mathutils import Matrix, Vector
args=sys.argv[sys.argv.index('--')+1:]
if len(args)!=2: raise SystemExit('Usage: blender -b --python render_preview.py -- scene.json output-directory')
dat=json.load(open(args[0]))
out=args[1]
os.makedirs(out,exist_ok=True)
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
C=Matrix(((1,0,0,0),(0,0,-1,0),(0,1,0,0),(0,0,0,1)))
def pose(t):
    return C @ Matrix(((*t[0],0),(*t[1],0),(*t[2],0),(*t[3],1))).transposed()
def linear(x): return x/12.92 if x<.04045 else ((x+.055)/1.055)**2.4
meshes={};mats={}
def getmat(rgb):
    rgb=tuple(rgb)
    if rgb not in mats:
        m=bpy.data.materials.new(str(rgb));m.diffuse_color=(*[linear(x) for x in rgb],1);m.use_nodes=True
        bs=m.node_tree.nodes.get('Principled BSDF');bs.inputs['Base Color'].default_value=m.diffuse_color; bs.inputs['Roughness'].default_value=.84
        mats[rgb]=m
    return mats[rgb]
for item in dat['objects']:
    typ=item['kind']; col=tuple(item['color']); key=(typ,col)
    if typ=='label':
        curve=bpy.data.curves.new('enseigne','FONT');curve.body=item['text'];curve.align_x='CENTER';curve.align_y='CENTER';curve.size=item['scale']*1.05
        curve.materials.append(getmat(col));obj=bpy.data.objects.new('enseigne',curve)
    else:
        if key not in meshes:
            bm=bmesh.new()
            if typ=='box': bmesh.ops.create_cube(bm,size=1)
            else: bmesh.ops.create_uvsphere(bm,u_segments=12,v_segments=8,radius=.5)
            mesh=bpy.data.meshes.new(typ);bm.to_mesh(mesh);bm.free();mesh.materials.append(getmat(col));meshes[key]=mesh
            if typ=='sphere':
                for p in mesh.polygons:p.use_smooth=True
        obj=bpy.data.objects.new(typ,meshes[key])
    bpy.context.collection.objects.link(obj)
    obj.matrix_world=pose(item['transform'])
world=bpy.data.worlds.new('Ciel couvert');world.use_nodes=True
bg=world.node_tree.nodes.get('Background');bg.inputs[0].default_value=(.51,.64,.75,1);bg.inputs[1].default_value=.65
scene=bpy.context.scene;scene.world=world
sun=bpy.data.lights.new('soleil','SUN');sun.energy=2.4;sun.angle=.17
obj=bpy.data.objects.new('soleil',sun);bpy.context.collection.objects.link(obj);obj.rotation_euler=(math.radians(26),math.radians(-38),math.radians(-42))
cam=bpy.data.cameras.new('Vue');obj=bpy.data.objects.new('Vue',cam);bpy.context.collection.objects.link(obj);scene.camera=obj
scene.render.engine='CYCLES';scene.cycles.samples=28;scene.cycles.use_denoising=False
scene.render.resolution_x=1024;scene.render.resolution_y=576;scene.render.resolution_percentage=100
scene.render.image_settings.file_format='JPEG';scene.render.image_settings.quality=91
scene.view_settings.view_transform='AgX';scene.render.threads_mode='FIXED';scene.render.threads=8
cam.lens=18.0
obj.matrix_world=pose(dat['camera'])
scene.render.filepath=os.path.join(out,'Ville-Vivante-3D-rue.jpg');bpy.ops.render.render(write_still=True)
cam.lens=24
obj.location=(0,-24,14);target=Vector((0,34,2));obj.rotation_euler=(target-obj.location).to_track_quat('-Z','Y').to_euler()
scene.render.filepath=os.path.join(out,'Ville-Vivante-3D-ilot.jpg');bpy.ops.render.render(write_still=True)
