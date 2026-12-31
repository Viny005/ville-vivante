"""Offline views of the actual Godot scene. Uses the same original textures."""
import bpy, bmesh, json, math, sys, os
from pathlib import Path
from mathutils import Matrix, Vector
args=sys.argv[sys.argv.index('--')+1:]
if len(args)!=2: raise SystemExit('Usage: blender -b --python render_preview.py -- scene.json output-directory')
dat=json.load(open(args[0]))
textures=Path(__file__).resolve().parent/'textures'
out=args[1]
os.makedirs(out,exist_ok=True)
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
C=Matrix(((1,0,0,0),(0,0,-1,0),(0,1,0,0),(0,0,0,1)))
def pose(t):
    return C @ Matrix(((*t[0],0),(*t[1],0),(*t[2],0),(*t[3],1))).transposed()
def linear(x): return x/12.92 if x<.04045 else ((x+.055)/1.055)**2.4
meshes={};mats={}
def getmat(rgb,surface='solid',roughness=None,metallic=None,alpha=1.0):
    rgb=tuple(rgb);key=(rgb,surface,roughness,metallic,alpha)
    if key not in mats:
        m=bpy.data.materials.new(str(key));m.diffuse_color=(*[linear(x) for x in rgb],alpha);m.use_nodes=True
        nodes=m.node_tree.nodes;links=m.node_tree.links
        bs=nodes.get('Principled BSDF');bs.inputs['Base Color'].default_value=m.diffuse_color; bs.inputs['Roughness'].default_value=.84
        if surface=='glass':
            bs.inputs['Roughness'].default_value=.26
            bs.inputs['Metallic'].default_value=.25
        elif (textures/f'{surface}_color.png').exists():
            coordinate=nodes.new('ShaderNodeNewGeometry')
            scale=nodes.new('ShaderNodeVectorMath');scale.operation='SCALE';scale.inputs['Scale'].default_value=.32
            links.new(coordinate.outputs['Position'],scale.inputs[0])
            grain=nodes.new('ShaderNodeTexImage');grain.image=bpy.data.images.load(str(textures/f'{surface}_color.png'),check_existing=True);grain.projection='FLAT' if surface in ('asphalt','concrete') else 'BOX';grain.projection_blend=.16
            links.new(scale.outputs[0],grain.inputs[0])
            tint=nodes.new('ShaderNodeMixRGB');tint.blend_type='MULTIPLY';tint.inputs[0].default_value=1;tint.inputs[1].default_value=m.diffuse_color
            links.new(grain.outputs['Color'],tint.inputs[2]);links.new(tint.outputs[0],bs.inputs['Base Color'])
            bump=nodes.new('ShaderNodeBump');bump.inputs['Strength'].default_value=.34;bump.inputs['Distance'].default_value=.045 if surface=='asphalt' else .026
            links.new(grain.outputs['Color'],bump.inputs['Height']);links.new(bump.outputs['Normal'],bs.inputs['Normal'])
        if roughness is not None: bs.inputs['Roughness'].default_value=roughness
        if metallic is not None: bs.inputs['Metallic'].default_value=metallic
        if alpha<1: bs.inputs['Alpha'].default_value=alpha
        mats[key]=m
    return mats[key]
for i,item in enumerate(dat['objects']):
    typ=item['kind']; col=tuple(item['color']); surface=item.get('surface','solid'); rough=item.get('roughness'); metal=item.get('metallic'); alpha=item.get('alpha',1.0); key=(typ,col,surface,rough,metal,alpha)
    if typ=='label':
        curve=bpy.data.curves.new('enseigne','FONT');curve.body=item['text'];curve.align_x='CENTER';curve.align_y='CENTER';curve.size=item['scale']*1.05
        curve.materials.append(getmat(col));obj=bpy.data.objects.new('enseigne',curve)
    elif typ=='mesh':
        mesh=bpy.data.meshes.new('personnage')
        ids=item['indices']
        mesh.from_pydata(item['vertices'],[],[(ids[j],ids[j+2],ids[j+1]) for j in range(0,len(ids),3)])
        mesh.update();mesh.materials.append(getmat(col,surface,rough,metal,alpha))
        for p in mesh.polygons:p.use_smooth=True
        obj=bpy.data.objects.new('personnage',mesh)
    else:
        if key not in meshes:
            bm=bmesh.new()
            if typ=='box': bmesh.ops.create_cube(bm,size=1)
            else: bmesh.ops.create_uvsphere(bm,u_segments=20,v_segments=12,radius=.5)
            mesh=bpy.data.meshes.new(typ);bm.to_mesh(mesh);bm.free();mesh.materials.append(getmat(col,surface,rough,metal,alpha));meshes[key]=mesh
            if typ=='sphere':
                for p in mesh.polygons:p.use_smooth=True
        obj=bpy.data.objects.new(typ,meshes[key])
    bpy.context.collection.objects.link(obj)
    obj.matrix_world=pose(item['transform'])
world=bpy.data.worlds.new('Ciel tropical');world.use_nodes=True
bg=world.node_tree.nodes.get('Background')
sky=world.node_tree.nodes.new('ShaderNodeTexSky');sky.sky_type='NISHITA';sky.sun_disc=False;sky.sun_elevation=math.radians(42);sky.sun_rotation=math.radians(138);sky.altitude=.08;sky.air_density=1.15;sky.dust_density=2.3
weather=dat.get('weather',{})
cloud=weather.get('cloud',0.0)
minute=dat.get('minute',702)%1440
night=minute>=1170 or minute<330
if night or cloud>.15:
    gray=(.045,.065,.09) if night else (.37,.42,.46)
    bg.inputs['Color'].default_value=(*gray,1)
    bg.inputs[1].default_value=.38 if night else .85
else:
    world.node_tree.links.new(sky.outputs['Color'],bg.inputs['Color']);bg.inputs[1].default_value=.32
scene=bpy.context.scene;scene.world=world
sun=bpy.data.lights.new('soleil','SUN');sun.energy=3.0*dat.get('sun_energy',1.05)/1.05;sun.angle=.11 if cloud<.2 else .5;sun.color=(1,.92,.79)
obj=bpy.data.objects.new('soleil',sun);bpy.context.collection.objects.link(obj);obj.rotation_euler=(math.radians(40),math.radians(-18),math.radians(-46))
for source in dat.get('lights',[]):
    lamp=bpy.data.lights.new('lampadaire','POINT');lamp.energy=source['energy']*180;lamp.color=tuple(source['color']);lamp.shadow_soft_size=.4
    light_obj=bpy.data.objects.new('lampadaire',lamp);bpy.context.collection.objects.link(light_obj)
    light_obj.location=C.to_3x3()@Vector(source['position'])
cam=bpy.data.cameras.new('Vue');obj=bpy.data.objects.new('Vue',cam);bpy.context.collection.objects.link(obj);scene.camera=obj
scene.render.engine='CYCLES';scene.cycles.samples=64;scene.cycles.use_denoising=False;scene.cycles.adaptive_threshold=.035
scene.render.resolution_x=1152;scene.render.resolution_y=648;scene.render.resolution_percentage=100
scene.render.image_settings.file_format='JPEG';scene.render.image_settings.quality=93
if os.environ.get('VV_PREVIEW_FAST')=='1':
    scene.cycles.samples=32;scene.cycles.use_denoising=False
    scene.render.resolution_x=960;scene.render.resolution_y=540
scene.view_settings.view_transform='AgX';scene.view_settings.exposure=.25;scene.render.threads_mode='FIXED';scene.render.threads=8
cam.lens=18.0
obj.matrix_world=pose(dat['camera'])
scene.render.filepath=os.path.join(out,'Ville-Vivante-3D-rue.jpg');bpy.ops.render.render(write_still=True)
if os.environ.get('VV_PREVIEW_STREET_ONLY')=='1': raise SystemExit(0)
cam.lens=27
obj.location=(1,-23,10);target=Vector((.4,34,2));obj.rotation_euler=(target-obj.location).to_track_quat('-Z','Y').to_euler()
scene.render.filepath=os.path.join(out,'Ville-Vivante-3D-ilot.jpg');bpy.ops.render.render(write_still=True)
