import bpy, math, mathutils, os, glob, re, base64
HDRD='/tmp/work/hdri/'
def hdri(name):
    os.makedirs(HDRD, exist_ok=True); p=HDRD+name+'.exr'
    if not os.path.exists(p):
        s=open(glob.glob('/tmp/p/x/pmndrs*/package/hdri/'+name+'.exr.js')[0]).read()
        open(p,'wb').write(base64.b64decode(re.search(r'base64,([A-Za-z0-9+/=]+)',s).group(1)))
    return p
def world(name,strength=1,rot=0):
    w=bpy.data.worlds.new('w'); bpy.context.scene.world=w; w.use_nodes=True; nt=w.node_tree
    t=nt.nodes.new('ShaderNodeTexEnvironment'); t.image=bpy.data.images.load(hdri(name)); m=nt.nodes.new('ShaderNodeMapping'); c=nt.nodes.new('ShaderNodeTexCoord')
    m.inputs['Rotation'].default_value[2]=rot; nt.links.new(c.outputs['Generated'],m.inputs[0]); nt.links.new(m.outputs[0],t.inputs[0])
    hs=nt.nodes.new('ShaderNodeHueSaturation'); hs.inputs['Saturation'].default_value=.45; nt.links.new(t.outputs[0],hs.inputs['Color']); bg=nt.nodes['Background']; nt.links.new(hs.outputs[0],bg.inputs[0]); bg.inputs[1].default_value=strength
def cam(loc,look,lens=50,fstop=None):
    c=bpy.data.cameras.new('c'); o=bpy.data.objects.new('c',c); bpy.context.collection.objects.link(o); o.location=loc
    v=mathutils.Vector(look)-mathutils.Vector(loc); o.rotation_euler=v.to_track_quat('-Z','Y').to_euler(); c.lens=lens
    if fstop: c.dof.use_dof=True; c.dof.focus_distance=v.length; c.dof.aperture_fstop=fstop
    bpy.context.scene.camera=o; return o
def area(loc,look,size,power,col=(1,1,1)):
    l=bpy.data.lights.new('a','AREA'); l.size=size; l.energy=power; l.color=col; o=bpy.data.objects.new('a',l); bpy.context.collection.objects.link(o); o.location=loc
    o.rotation_euler=(mathutils.Vector(look)-mathutils.Vector(loc)).to_track_quat('-Z','Y').to_euler(); return o
def sun(rot,power,col=(1,.95,.86),ang=.01):
    l=bpy.data.lights.new('s','SUN'); l.energy=power; l.color=col; l.angle=ang; o=bpy.data.objects.new('s',l); bpy.context.collection.objects.link(o); o.rotation_euler=rot; return o
def render(path,w,h,spp=48,film=False,look='AgX - Medium High Contrast',exp=0):
    s=bpy.context.scene; s.render.engine='CYCLES'; s.cycles.device='CPU'; s.cycles.samples=spp; s.cycles.use_adaptive_sampling=True; s.cycles.adaptive_threshold=.03
    s.cycles.use_denoising=True; s.cycles.max_bounces=6; s.cycles.transparent_max_bounces=64; s.render.resolution_x=w; s.render.resolution_y=h; s.render.resolution_percentage=100; s.render.film_transparent=film
    try: s.view_settings.view_transform='AgX'; s.view_settings.look=look
    except Exception as e: print(e)
    s.view_settings.exposure=exp; s.render.image_settings.file_format='JPEG' if path.endswith('jpg') else 'PNG'; s.render.image_settings.quality=93; s.render.filepath=path; bpy.ops.render.render(write_still=True)
