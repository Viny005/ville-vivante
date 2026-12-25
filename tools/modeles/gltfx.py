import bpy, json, struct, os
def export(p, note='Ville Vivante. Modele original du projet, genere par script. Aucune marque reproduite.'):
    bpy.ops.export_scene.gltf(filepath=p, export_format='GLB', export_yup=True, export_morph=True, export_morph_normal=True, export_animations=False, export_image_format='AUTO')
    b = open(p, 'rb').read(); n = struct.unpack('<I', b[12:16])[0]; j = json.loads(b[20:20+n]); rest = b[20+n:]
    for m in j['materials']:
        q = m['name']
        if q.startswith(('vitre', 'phare_verre', 'film')): m['alphaMode'] = 'BLEND'
        elif q.startswith(('numero', 'devise', 'enseigne_texte')): m['alphaMode'] = 'MASK'; m['alphaCutoff'] = .4
        elif not q.startswith('film'): m.pop('alphaMode', None)
    j['asset']['copyright'] = note; s = json.dumps(j, separators=(',', ':'), ensure_ascii=False).encode(); s += b' '*(-len(s) % 4)
    open(p, 'wb').write(b[:8]+struct.pack('<III', 20+len(s)+len(rest), len(s), 0x4E4F534A)+s+rest); print('GLB', p, os.path.getsize(p)//1024, 'Ko')
