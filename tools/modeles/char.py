"""Construit un personnage : maillage, vêtements, squelette, expressions. Avant = -Z glTF, origine au sol."""
import bpy, sys, json, os, numpy as np, mathutils
import mh
from PIL import Image, ImageFilter, ImageChops
M2 = '/tmp/p/x/anny/anny/data/mpfb2/'
TEX = mh.A+'/textures/'; OUT = '/tmp/work/tex/'
B3 = lambda p: np.stack([-p[:, 0], p[:, 2], p[:, 1]], 1)/10
_groups = None
def groups():
    global _groups
    if _groups is None:
        _groups = {}; g = None
        for l in open(M2+'3dobjs/base.obj'):
            if l.startswith('g '): g = l.split()[1]; _groups.setdefault(g, set())
            elif l.startswith('f '): _groups[g].update(int(t.split('/')[0])-1 for t in l.split()[1:])
        _groups = {k: np.array(sorted(v)) for k, v in _groups.items()}
    return _groups
def hexrgb(h): return np.array([int(h[i:i+2], 16)/255 for i in (1, 3, 5)])
def tint(src, dst, col=(1, 1, 1), gamma=1., sat=1., size=None, seed=0):
    im = Image.open(src); im = im.convert('RGBA') if im.mode == 'P' and 'transparency' in im.info else im   # sinon la découpe des poils est perdue
    al = im.getchannel('A') if im.mode in ('RGBA', 'LA') else None
    if size: im = im.resize((size, size), Image.LANCZOS); al = al.resize((size, size)) if al else None
    a = np.asarray(im.convert('RGB')).astype(np.float32)/255
    l = a.mean(2, keepdims=True); a = l+(a-l)*sat
    a = np.clip(np.clip(a, 0, 1)**gamma*np.array(col, np.float32), 0, 1)
    o = Image.fromarray((a*255+.5).astype(np.uint8))
    if al: o.putalpha(al); dst += '.png'
    else: dst += '.jpg'
    o.save(dst, **({} if al else {'quality': 93})); return dst
def nrm(h, s):
    gx = np.roll(h, -1, 1)-np.roll(h, 1, 1); gy = np.roll(h, -1, 0)-np.roll(h, 1, 0)
    n = np.stack([-gx*s, gy*s, np.ones_like(h)], 2); n /= np.linalg.norm(n, axis=2, keepdims=True)
    return Image.fromarray(((n*.5+.5)*255+.5).astype(np.uint8))
def skin_maps(jpg, name, age):
    p = OUT+f'{name}_peau_normal.jpg'; q = OUT+f'{name}_peau_orm.jpg'
    im = Image.open(jpg).convert('L'); a = np.asarray(im).astype(np.float32)/255
    lo = np.asarray(im.filter(ImageFilter.GaussianBlur(6))).astype(np.float32)/255
    det = np.clip((a-lo)*3, -.35, .35)
    r = np.random.default_rng(3)
    def noise(s):
        return np.asarray(Image.fromarray((r.random((2048, 2048))*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(s))).astype(np.float32)/255
    n1 = noise(1.3); n1 = (n1-n1.mean())/n1.std(); n2 = noise(4); n2 = (n2-n2.mean())/n2.std()
    pores = -np.clip(-n1-.6, 0, 2)*.055+n2*.014
    nrm(det*(.55+age/90)+pores, 1.5).save(p, quality=93)
    rough = np.clip(.57+n2*.035+np.clip(-n1-.6, 0, 2)*.05-det*.25, .3, .8)
    Image.fromarray((np.stack([np.ones_like(rough), rough, rough*0], 2)*255).astype(np.uint8)).save(q, quality=92)
    c_ = np.asarray(Image.open(jpg).convert('RGB')).astype(np.float32); S_ = c_.shape[0]; g1, g2, g3 = noise(38), noise(11), noise(2.2); g1, g2, g3 = [(g-g.mean())/g.std() for g in (g1, g2, g3)]
    t_ = np.stack([1+.030*g1+.016*g2, 1+.018*g1+.020*g2, 1+.006*g1+.022*g2], 2)*(1-np.clip(g3-2.1, 0, 1)*.16*(.4+age/60))[..., None]*(1+pores*1.1)[..., None]
    if t_.shape[0] == S_: Image.fromarray(np.clip(c_*t_, 0, 255).astype(np.uint8)).save(jpg, quality=93)
    return p, q
def mat(name, img, rough=.6, normal=None, orm=None, alpha=False, sss=0, coat=0, two=False, nstr=1., spec=.5):
    m = bpy.data.materials.new(name); m.use_nodes = True; nt = m.node_tree; b = nt.nodes['Principled BSDF']
    m.use_backface_culling = not two
    if isinstance(img, str):
        t = nt.nodes.new('ShaderNodeTexImage'); t.image = bpy.data.images.load(img, check_existing=True)
        nt.links.new(t.outputs[0], b.inputs['Base Color'])
        if alpha: nt.links.new(t.outputs[1], b.inputs['Alpha'])
    else: b.inputs['Base Color'].default_value = (*img, 1)
    b.inputs['Roughness'].default_value = rough; b.inputs['Specular IOR Level'].default_value = spec
    if normal:
        t = nt.nodes.new('ShaderNodeTexImage'); t.image = bpy.data.images.load(normal, check_existing=True); t.image.colorspace_settings.name = 'Non-Color'
        n = nt.nodes.new('ShaderNodeNormalMap'); n.inputs[0].default_value = nstr
        nt.links.new(t.outputs[0], n.inputs[1]); nt.links.new(n.outputs[0], b.inputs['Normal'])
    if orm:
        t = nt.nodes.new('ShaderNodeTexImage'); t.image = bpy.data.images.load(orm, check_existing=True); t.image.colorspace_settings.name = 'Non-Color'
        s = nt.nodes.new('ShaderNodeSeparateColor'); nt.links.new(t.outputs[0], s.inputs[0]); nt.links.new(s.outputs[1], b.inputs['Roughness'])
    if sss:
        b.inputs['Subsurface Weight'].default_value = sss; b.inputs['Subsurface Radius'].default_value = (1, .35, .18); b.inputs['Subsurface Scale'].default_value = .006
    if coat: b.inputs['Coat Weight'].default_value = coat; b.inputs['Coat Roughness'].default_value = .03
    return m
def mesh(name, P, sizes, fv, fuv, uvs, keep=None, m=None):
    sizes = np.asarray(sizes).astype(int); st = np.concatenate([[0], np.cumsum(sizes)]).astype(int); F = []; U = []
    for i, n in enumerate(sizes):
        f = fv[st[i]:st[i]+n]
        if keep is not None and not keep[f].all(): continue
        F.append(f); U.append(fuv[st[i]:st[i]+n])
    # MakeHuman répète le dernier sommet pour les triangles
    G = []; V = []
    for f, u in zip(F, U):
        s = []; t = []
        for a, b in zip(f, u):
            if a not in s: s.append(int(a)); t.append(int(b))
        if len(s) > 2: G.append(s); V.append(t)
    used = np.unique(np.concatenate([np.array(g) for g in G])); mp = np.full(len(P), -1); mp[used] = np.arange(len(used))
    me = bpy.data.meshes.new(name); me.from_pydata(B3(P[used]).tolist(), [], [[int(mp[i]) for i in g] for g in G]); 
    uv = me.uv_layers.new(name='UVMap'); uv.data.foreach_set('uv', uvs.reshape(-1, 2)[np.concatenate([np.array(v) for v in V])].astype(np.float32).ravel())
    me.polygons.foreach_set('use_smooth', [True]*len(me.polygons)); me.validate()
    o = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(o)
    if m: me.materials.append(m)
    return o, used
def weights():
    w = json.load(open(M2+'rigs/standard/weights.game_engine.json'))['weights']; names = list(w)
    W = np.zeros((19158, len(names)), np.float32)
    for j, n in enumerate(names):
        if w[n]: a = np.array(w[n]); W[a[:, 0].astype(int), j] = a[:, 1]
    return names, W/np.maximum(W.sum(1, keepdims=True), 1e-6)
WN, WW = weights()
def bind(o, W, arm, names=WN):
    # 4 influences max, comme Godot
    idx = np.argsort(-W, 1)[:, :4]
    for j, n in enumerate(names):
        g = None
        for v in np.nonzero((idx == j).any(1) & (W[:, j] > .004))[0]:
            if g is None: g = o.vertex_groups.new(name=n)
            g.add([int(v)], float(W[v, j]), 'REPLACE')
    o.parent = arm; md = o.modifiers.new('Armature', 'ARMATURE'); md.object = arm
EXPR = {
 'clignement': {'eye-left-closure': 1, 'eye-right-closure': 1},
 'sourire': {'mouth-corner-puller': .9, 'mouth-part-later': .12, 'eye-left-slit': .3, 'eye-right-slit': .3},
 'surprise': {'eyebrows-left-up': .9, 'eyebrows-right-up': .9, 'eye-left-opened-up': .7, 'eye-right-opened-up': .7, 'mouth-open': .35},
 'colere': {'eyebrows-left-down': 1, 'eyebrows-right-down': 1, 'eye-left-slit': .35, 'eye-right-slit': .35, 'mouth-compression': .7, 'nose-left-dilatation': .6, 'nose-right-dilatation': .6},
 'tristesse': {'eyebrows-left-inner-up': 1, 'eyebrows-right-inner-up': 1, 'mouth-depression': .7, 'eye-left-slit': .25, 'eye-right-slit': .25},
 'douleur': {'eyebrows-left-down': .7, 'eyebrows-right-down': .7, 'eye-left-closure': .6, 'eye-right-closure': .6, 'mouth-retraction': .8, 'nose-compression': .5},
 'peur': {'eyebrows-left-inner-up': .8, 'eyebrows-right-inner-up': .8, 'eye-left-opened-up': .9, 'eye-right-opened-up': .9, 'mouth-retraction': .5, 'mouth-open': .2},
 'parle_A': {'mouth-open': .55}, 'parle_O': {'mouth-pursing': .7, 'mouth-open': .25}, 'parle_E': {'mouth-retraction': .5, 'mouth-part-later': .4},
 'parle_M': {'mouth-compression': .6}}
def wax(dst, cols, seed, size=1024, motif=0):
    """Motif original inspiré des pagnes wax : aucun dessin de marque copié."""
    c = [hexrgb(x) for x in cols]; y, x = np.mgrid[0:size, 0:size]/size; r = np.random.default_rng(seed)
    n = 4; u = (x*n) % 1-.5; ro = (np.floor(x*n) % 2); v = ((y*n+ro*.5) % 1)-.5
    R = np.hypot(u, v); T = np.arctan2(v, u); img = np.ones((size, size, 3))*c[0]
    if motif == 0:
        pet = R < .36*(.72+.28*np.cos(8*T)); img[pet] = c[1]; img[R < .22*(.8+.2*np.cos(8*T+np.pi))] = c[2]; img[R < .09] = c[0]; img[R < .05] = c[1]
        img[(abs(R-.44) < .012)] = c[2]
        img[(np.sin(T*24) > .2) & (abs(R-.40) < .018)] = c[1]
    else:
        zz = (y*6+.35*abs(((x*6) % 1)-.5)*2) % 1
        img[zz < .33] = c[1]; img[(zz > .5) & (zz < .62)] = c[2]
        img[R < .25] = c[2]; img[R < .20] = c[0]; img[(R < .15) & (np.cos(6*T) > -.2)] = c[1]
    cr = np.asarray(Image.fromarray((r.random((size, size))*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(2.2))).astype(float); cr = abs(cr-cr.mean())/cr.std()
    img[cr < .035] = img[cr < .035]*.6+.15
    img *= (.93+.07*r.random((size, size, 1)))
    Image.fromarray((np.clip(img, 0, 1)*255).astype(np.uint8)).save(dst, quality=93); return dst
def build(d):
    n = d['id']; w = mh.macro(*d['macro']); w.update(d.get('cibles', {})); c = mh.body(w)
    ground = c[:13380, 1].min(); 
    fitp = {}
    for part in d['pieces']+['eyes_high-poly', d['sourcils'], 'eyelashes_eyelashes02', 'teeth_teeth_base', 'tongue_tongue01']+([d['cheveux']] if d.get('cheveux') else []):
        fitp[part] = mh.pack(f'proxies/{part}.pack')
    shoe = [p for p in d['pieces'] if p.startswith('shoes')]
    P0 = {}
    for k, (m, a) in fitp.items(): P0[k] = mh.fit(m, a, c)
    if shoe: ground = min(ground, P0[shoe[0]][0][:, 1].min())
    if d.get('sandales'): ground -= .17      # épaisseur de la semelle
    sh = np.array([0, ground, 0]); c = c-sh; P0 = {k: (p-sh, r, ww) for k, (p, r, ww) in P0.items()}
    # squelette
    ad = bpy.data.armatures.new(n+'_squelette'); arm = bpy.data.objects.new(n, ad); bpy.context.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm; bpy.ops.object.mode_set(mode='EDIT')
    rig = json.load(open(M2+'rigs/standard/rig.game_engine.json')); G = groups()
    def jp(j): return B3((c[G[j['cube_name']]] if j['strategy'] == 'CUBE' else c[j['vertex_indices']]).mean(0)[None])[0]
    for b, v in rig.items():
        e = ad.edit_bones.new(b); e.head = jp(v['head']); e.tail = jp(v['tail'])
        if b == 'Root': e.head = (0, 0, 0); e.tail = (0, .15, 0)
        if (e.tail-e.head).length < .005: e.tail = e.head+mathutils.Vector((0, 0, .03))
    for b, v in rig.items():
        if v['parent']: ad.edit_bones[b].parent = ad.edit_bones[v['parent']]
    ep, er, ew = P0['eyes_high-poly']; left = ep[:, 0] > 0
    for s, k in (('l', left), ('r', ~left)):
        e = ad.edit_bones.new('eye_'+s); q = B3(ep[k]); e.head = (q.min(0)+q.max(0))/2; e.tail = e.head+mathutils.Vector((0, .03, 0)); e.parent = ad.edit_bones['head']
    bpy.ops.object.mode_set(mode='OBJECT')
    # corps
    s = d['peau']; jpg = tint(TEX+f"skin_{s['base']}{'_bare' if s.get('bare') else ''}.jpg", OUT+n+'_peau', s.get('teinte', (1, 1, 1)), s.get('gamma', 1), s.get('sat', 1))
    if d.get('barbe'):
        import hair, poils; poils.fond(jpg, hair.beard(), .66*(1-.6*d['barbe'].get('gris', 0)))
    import poils as _p
    pb = P0[d['sourcils']][0]; ds = np.zeros(len(c)); iv = np.nonzero(np.abs(c[:13380]-pb.mean(0)).max(1) < 1.2)[0]; ds[iv] = np.exp(-(np.linalg.norm(c[iv, None]-pb[None], axis=2).min(1)/.055)**2)
    _p.fond(jpg, ds, .42*(1-.7*(d.get('poil', (0,))[0] > 1)))   # base des sourcils
    nm, orm = skin_maps(jpg, n, d['macro'][1])
    keep = np.zeros(19158, bool); keep[:13380] = True
    for k in d['pieces']: keep[fitp[k][1]['deleteVerts']] = False
    KV = {}
    if d.get('coupes') or d.get('sandales') or d.get('jupe'):      # habits recoupés : manches courtes, short, haut seul
        import vetements as V
        hj = V.hauteurs(c, d['jupe']) if 'jupe' in d else None
        for k, q in d.get('coupes', {}).items():
            q = dict(q); q['genou'] = c[G['joint-l-knee']].mean(0)[1]+q['genou'] if 'genou' in q else None; r = P0[k]
            KV[k], np_ = V.couper(k, r[0], fitp[k][1], c, q.get('sans_bas', False), q['genou'], q.get('manche'), hj[0]-.3 if hj and k.startswith('outfit') else None, q.get('cheville')); P0[k] = (np_, r[1], r[2])
            vis = V.peau_visible(c, q['genou'], q.get('manche'), q.get('sans_bas', False), cheville=None if q.get('couvert') else q.get('cheville')); keep[:13380] |= vis
        if d.get('sandales'): keep[:13380] |= V.peau_visible(c, pieds=True)
        if any('tunic' in k for k in d['pieces']): keep[:13380] |= V.encolure(c)
        keep[:13380] &= ~V.cache(c, hj, bool(d.get('foulard') or d.get('kaba')))
    sz = np.full(len(mh._b['faceVerts'])//4, 4)
    ob = {}
    ob['corps'], used = mesh(n+'_corps', c, sz, mh._b['faceVerts'], mh._b['faceUVs'], mh._b['uvs'], keep, mat(n+'_peau', jpg, .5, nm, orm, sss=.12, nstr=.7, spec=.42))
    bind(ob['corps'], WW[used], arm)
    face_parts = {}
    MAT = {'eyes_high-poly': lambda: mat(n+'_yeux', tint(TEX+d.get('yeux', 'eyes_darkbrown.png'), OUT+n+'_yeux', (.74, .70, .66)), .22, coat=.35, alpha=True, two=True),
           d['sourcils']: lambda: mat(n+'_sourcils', tint(TEX+d['sourcils']+'.png', OUT+n+'_sourcils', d.get('poil', (.25, .2, .18))), .8, alpha=True, two=True),
           'eyelashes_eyelashes02': lambda: mat(n+'_cils', TEX+'eyelashes_eyelashes02.png', .8, alpha=True, two=True),
           'teeth_teeth_base': lambda: mat(n+'_dents', TEX+'teeth_teeth_base.png', .3, two=True), 'tongue_tongue01': lambda: mat(n+'_langue', TEX+'tongue_tongue01.jpg', .4, two=True)}
    if d.get('cheveux'): MAT[d['cheveux']] = lambda: mat(n+'_cheveux', tint(TEX+d['cheveux']+('.png' if os.path.exists(TEX+d['cheveux']+'.png') else '.jpg'), OUT+n+'_cheveux', d.get('teinte_cheveux', (.35, .3, .28)), sat=d.get('sat_cheveux', .4)), .62, alpha=True, two=True, spec=.35)
    for k in d['pieces']:
        def f(k=k):
            t = d['tex'].get(k)
            nmf = k.replace('shoes_', 'outfit_').replace('hat_', 'outfit_')+'_normal.jpg'; nmf = TEX+nmf if os.path.exists(TEX+nmf) else None
            if t is None:
                b = k.replace('shoes_', 'outfit_').replace('hat_', 'outfit_'); t = TEX+b+('.jpg' if os.path.exists(TEX+b+'.jpg') else '.png')
            if k.startswith('outfit'):
                import plis
                p_, r_, w_ = P0[k]; Wk = (WW[r_]*np.abs(w_)[..., None]).sum(1); Wk /= np.maximum(Wk.sum(1, keepdims=True), 1e-6)
                t, nmf = plis.appliquer(p_, Wk, WN, fitp[k][1], t, nmf, OUT+n+'_tissu', .45 if 'suit' in k and 'toigo' in k else .8 if 'tunic' in k else 1., uni='tunic' not in k)
            return mat(n+'_'+k.split('_', 1)[1], t, d.get('rug', {}).get(k, .85 if k.startswith('outfit') else .5), nmf, two=True, spec=.3 if k.startswith('outfit') else .5)
        MAT[k] = f
    for k, (m, a) in fitp.items():
        p, r, ww = P0[k]
        kv = KV.get(k, np.ones(len(p), bool))
        if k == d.get('cheveux') and d.get('coupe'): kv = d['coupe'](p)
        o, us = mesh(n+'_'+k.split('_', 1)[1], p, a['faceSizes'], a['faceVerts'], a['faceUVs'], a['uvs'], kv, MAT[k]())
        ob[k] = o
        W = (WW[r]*np.abs(ww)[..., None]).sum(1); W /= np.maximum(W.sum(1, keepdims=True), 1e-6)
        if k == 'eyes_high-poly':
            E = np.stack([left, ~left], 1).astype(np.float32); bind(o, E[us], arm, ['eye_l', 'eye_r'])
        else: 
            if k.startswith(('hair', 'hat', 'eyeb', 'eyel', 'teeth', 'tongue')) : W = np.zeros_like(W); W[:, WN.index('head')] = 1
            if k.startswith('hair'):
                nk = np.clip((c[G['joint-neck']].mean(0)[1]-p[:, 1])/1.2, 0, .8); W[:, WN.index('head')] = 1-nk; W[:, WN.index('spine_03')] = nk
            bind(o, W[us], arm)
        ob[k]['us'] = us.tolist(); face_parts[k] = us
    for o in ob.values(): o.shape_key_add(name='Basis')if o in (ob['corps'], ob[d['sourcils']], ob['eyelashes_eyelashes02'], ob['teeth_teeth_base'], ob['tongue_tongue01']) else None
    for en, u in EXPR.items():
        c2 = c.copy()
        for t, v in u.items():
            i, dd = mh.target('expression/units/african/'+t); c2[i] += dd*v
        sk = ob['corps'].shape_key_add(name=en, from_mix=False); sk.value = 0; sk.data.foreach_set('co', B3(c2[used]).astype(np.float32).ravel())
        for k in (d['sourcils'], 'eyelashes_eyelashes02', 'teeth_teeth_base', 'tongue_tongue01'):
            m, a = fitp[k]; p, _, _ = mh.fit(m, a, c2)
            sk = ob[k].shape_key_add(name=en, from_mix=False); sk.value = 0; sk.data.foreach_set('co', B3(p[face_parts[k]]).astype(np.float32).ravel())
    for o in ob.values():
        if 'us' in o: del o['us']
    arm['coords'] = 0; ob['_c'] = c
    return arm, ob
