import bpy, sys, os, json, math, struct, numpy as np
from mathutils import Vector
bpy.ops.wm.read_factory_settings(use_empty=True)
import sys as _s; _s.modules.setdefault('cast', _s.modules[__name__])
import char, anims, mh
from char import OUT, TEX, wax, hexrgb, B3
from PIL import Image
import hair, uniforme, poils, tenues, vetements
def pantalon(src, S):
    """masque du pantalon : pièces du patron (îlots UV) dont le centre est sous la taille"""
    from PIL import ImageDraw
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    from scipy.ndimage import distance_transform_edt
    m, a = mh.pack(f'proxies/outfit_{src}.pack'); uv = a['uvs'].reshape(-1, 2); f = np.array(a['faceUVs']).reshape(-1, 4).astype(int); fv = np.array(a['faceVerts']).reshape(-1, 4).astype(int); n = len(uv)
    _, lab = connected_components(coo_matrix((np.ones(f.size), (f.ravel(), np.roll(f, 1, 1).ravel())), (n, n)), directed=False)
    p, _, _ = mh.fit(m, a, mh.body(mh.macro(.5, 27, .5, .5, .5, .5))); y = p[:, 1]; im = Image.new('L', (S, S)); d = ImageDraw.Draw(im); hip = char.groups()['joint-pelvis']; yh = mh.body(mh.macro(.5, 27, .5, .5, .5, .5))[hip].mean(0)[1]
    for k in np.unique(lab[f[:, 0]]):
        q = lab[f[:, 0]] == k; bas = y[fv[q]].mean() < yh-1.
        for t in uv[f[q]]: d.polygon([(float(u*S), float((1-v)*S)) for u, v in t], fill=2 if bas else 1)
    g = np.asarray(im); return g[tuple(distance_transform_edt(g == 0, return_distances=False, return_indices=True))] == 2
def recolor(srcname, dst, shirt=None, pants=None, kind='A', denim=True, dgain=(1,1,1)):
    s = np.asarray(Image.open(TEX+f'outfit_{srcname}_solid.jpg').convert('RGB').resize((2048, 2048), Image.LANCZOS)).astype(np.float32)/255
    o = np.asarray(Image.open(TEX+f'outfit_{srcname}.jpg').convert('RGB').resize((2048, 2048), Image.LANCZOS)).astype(np.float32)/255
    h, w = s.shape[:2]; y, x = np.mgrid[0:h, 0:w]; y = y/h; x = x/w
    P = pantalon(srcname, h)
    l = s.mean(2, keepdims=True); l = l/np.median(l[~P]); l = np.where(l > .9, 1+(l-1)*(.0 if kind == 'A' else 1.), l)
    r = np.random.default_rng(1).random((h, w, 1))*.06+.97
    out = l*hexrgb(shirt)*r if shirt else o.copy()
    out[P] = (o*np.array(dgain))[P] if not pants else (o.mean(2, keepdims=True)*.35+.75)[P]*hexrgb(pants)
    Image.fromarray((np.clip(out, 0, 1)*255).astype(np.uint8)).save(dst, quality=93); return dst
W = {n: (lambda n=n, a=a: wax(OUT+f'wax_{n}.jpg', *a)) for n, a in {
 'soleil': (['#12305e', '#e8a21c', '#c8371f'], 1, 1024, 0), 'vague': (['#7a1238', '#f0b429', '#0f6e6a'], 2, 1024, 1), 'foret': (['#0d4a3c', '#f2d06b', '#d9541e'], 3, 1024, 0)}.items()}
def tile(src, dst, k=3):
    im = Image.open(src).resize((700, 700)); o = Image.new('RGB', (2048, 2048))
    for i in range(9): o.paste(im, (i%3*700, i//3*700))
    o.save(dst, quality=93); return dst
def shoes(dst, skin):
    a = np.asarray(Image.open(TEX+'outfit_shoes04.jpg').convert('RGB')).copy(); h, w = a.shape[:2]; y, x = np.mgrid[0:h, 0:w]; m = (y < .29*h) & (x > .80*w); a[m] = skin; Image.fromarray(a).save(dst, quality=93); return dst
def suit(dst):
    im = Image.open(TEX+'outfit_toigo_female_suit.png').convert('RGB'); a = np.asarray(im).copy(); h, w = a.shape[:2]; f = a[int(.5*h):int(.55*h), int(.3*w):int(.35*w)].mean((0, 1)); y, x = np.mgrid[0:h, 0:w]; m = (x > .78*w) & (y > .27*h) & (y < .88*h); a[m] = (150, 118, 60); Image.fromarray(a).save(dst, quality=94); return dst
def bottines(dst):
    a = np.asarray(Image.open(TEX+'outfit_shoes01.jpg').convert('L')).astype(np.float32)/255; Image.fromarray((np.clip(.03+a*.16, 0, 1)*255).astype(np.uint8)).convert('RGB').save(dst, quality=93); return dst
V = lambda **k: {('/'.join([k2.split('__')[0], k2.split('__')[1].replace('_', '-')])): v for k2, v in k.items()}
def lr(g, n, v): return {f'{g}/l-{n}': v, f'{g}/r-{n}': v}
CAST = {
 'maya': dict(nom='Maya', macro=(0, 27, .5, .44, .52, .72), fem=.6, cibles={**V(head__head_oval=.6, nose__nose_width2_decr=.3, mouth__mouth_upperlip_volume_incr=.3, chin__chin_width_decr=.3), **lr('cheek', 'cheek-bones-incr', .4)},
   peau=dict(base='young_african_female', bare=True, teinte=(1.0, 1.05, 1.02), sat=.86), sourcils='eyebrows_eyebrow001', nattes=dict(count=150, length=4.2), pieces=['outfit_female_casualsuit01', 'shoes_shoes05'], T=lambda: {'outfit_female_casualsuit01': recolor('female_casualsuit01', OUT+'maya_tenue.jpg', '#d8a531', dgain=(.75, .8, .9))}),
 'idriss': dict(nom='Idriss', afro=dict(height=.10), barbe=dict(longueur=.028, nombre=9000), macro=(1, 34, .62, .46, .53, .66), cibles={**V(head__head_square=.35, nose__nose_scale_horiz_incr=.2, chin__chin_width_incr=.3, neck__neck_scale_horiz_incr=.2)},
   peau=dict(base='young_african_male', teinte=(.80, .74, .72)), sourcils='eyebrows_eyebrow001', pieces=['outfit_male_casualsuit06', 'shoes_shoes02'], T=lambda: {'outfit_male_casualsuit06': recolor('male_casualsuit06', OUT+'idriss_tenue.jpg', '#23425f', dgain=(.55, .6, .7))}),
 'nadia': dict(nom='Nadia', macro=(0, 31, .5, .42, .6, .75), fem=.8, cibles={**V(head__head_diamond=.4, nose__nose_width1_decr=.4, nose__nose_point_width_decr=.3, mouth__mouth_scale_horiz_incr=.2), **lr('eyes', 'eye-scale-incr', .25)},
   peau=dict(base='young_african_female', bare=True, teinte=(1.18, 1.27, 1.25), sat=.84), sourcils='eyebrows_eyebrow001', cheveux='hair_rehmanpolanski_hair_bun_brown', teinte_cheveux=(.42, .36, .33), pieces=['outfit_toigo_female_suit', 'shoes_shoes04'], T=lambda: {'shoes_shoes04': shoes(OUT+'nadia_ch.jpg', (112, 66, 44)), 'outfit_toigo_female_suit': suit(OUT+'nadia_tenue.jpg')}),
 'barthelemy_taximan': dict(nom='Barthélemy, chauffeur de taxi', afro=dict(height=.07, grey=.10), barbe=dict(longueur=.045, nombre=8000, gris=.30), macro=(1, 47, .5, .72, .45, .45), cibles={**V(head__head_fat_incr=.4, head__head_age_incr=.4, stomach__stomach_pregnant_incr=.22, nose__nose_volume_incr=.3), **lr('eyes', 'eye-bag-incr', .5)},
   peau=dict(base='middleage_african_male', teinte=(.86, .78, .74)), sourcils='eyebrows_eyebrow001', pieces=['outfit_male_casualsuit03', 'shoes_shoes01'], T=lambda: {'outfit_male_casualsuit03': recolor('male_casualsuit03', OUT+'barth_tenue.jpg', '#b9c4c9', '#4a4438', 'B')}),
 'ngo_vendeuse': dict(nom='Mama Ngo, vendeuse au marché', macro=(0, 53, .5, .74, .42, .45), fem=.7, cibles={**V(head__head_round=.5, head__head_age_incr=.3, neck__neck_double_incr=.3), **lr('cheek', 'cheek-volume-incr', .5)},
   peau=dict(base='middleage_african_female', bare=True, teinte=(.90, .84, .80)), sourcils='eyebrows_eyebrow001', pieces=['outfit_wdg_mycenaean_tunic', 'shoes_shoes04'], kaba='soleil', T=lambda: {'outfit_wdg_mycenaean_tunic': tile(W['soleil'](), OUT+'ngo_buste.jpg'), 'shoes_shoes04': shoes(OUT+'ngo_ch.jpg', (74, 42, 30))}),
 'rodrigue_bendskineur': dict(nom='Rodrigue, conducteur de moto-taxi', macro=(1, 24, .6, .34, .55, .55), cibles={**V(head__head_rectangular=.4, chin__chin_height_incr=.25, nose__nose_flaring_incr=.4, forehead__forehead_nubian_incr=.4)},
   peau=dict(base='young_african_male', teinte=(.68, .60, .58)), sourcils='eyebrows_eyebrow001', afro=dict(height=.13), pieces=['outfit_male_casualsuit04', 'shoes_shoes05'], T=lambda: {'outfit_male_casualsuit04': recolor('male_casualsuit04', OUT+'rodrigue_tenue.jpg', '#d9591c', dgain=(.8, .85, .95))}),
 'tchoumi_affaires': dict(nom='M. Tchoumi, dirigeant à Bonanjo', afro=dict(height=.10, grey=.05), macro=(1, 44, .55, .56, .6, .65), cibles={**V(head__head_oval=.4, nose__nose_hump_incr=.3, forehead__forehead_temple_decr=.2)},
   peau=dict(base='middleage_african_male', teinte=(1.12, 1.0, .92)), sourcils='eyebrows_eyebrow001', pieces=['outfit_toigo_male_double-breasted_suit', 'shoes_shoes04'], T=lambda: {}),
 'eboa_notable': dict(nom='Papa Eboa, notable de Deido', barbe=dict(longueur=.16, nombre=11000, gris=.88), macro=(1, 74, .36, .42, .42, .5), cibles={**V(head__head_age_incr=.6, nose__nose_volume_incr=.5, ), **lr('cheek', 'cheek-volume-decr', .5), **lr('eyes', 'eye-bag-incr', .7), **lr('ears', 'ear-scale-incr', .4)},
   peau=dict(base='old_african_male', bare=True, teinte=(.80, .78, .80), sat=.8), sourcils='eyebrows_eyebrow001', poil=(1.6, 1.5, 1.4), pieces=['outfit_male_casualsuit03', 'shoes_shoes01', 'hat_fedora01'], T=lambda: {'outfit_male_casualsuit03': recolor('male_casualsuit03', OUT+'eboa_tenue.jpg', '#ece4d2', '#5a4a3a', 'B')}),
 'junior_ecolier': dict(nom='Junior, écolier de 12 ans', afro=dict(height=.06), macro=(1, 12, .48, .42, .5, .6), cibles={**V(head__head_round=.3)},
   peau=dict(base='young_african_male', teinte=(.90, .82, .78)), sourcils='eyebrows_eyebrow001', pieces=['outfit_male_casualsuit04', 'shoes_shoes04'], T=lambda: {'outfit_male_casualsuit04': recolor('male_casualsuit04', OUT+'junior_tenue.jpg', '#b59a63', '#a68a54')}),
 'passante_estelle': dict(nom='Estelle, coiffeuse', macro=(0, 23, .5, .40, .47, .7), fem=.8, cibles={**V(head__head_round=.3, nose__nose_flaring_incr=.3, chin__chin_prominent_incr=.2), **lr('cheek', 'cheek-volume-incr', .3)},
   peau=dict(base='young_african_female', bare=True, teinte=(.76, .74, .70), sat=.9), sourcils='eyebrows_eyebrow001', nattes=dict(count=130, length=2.3, seed=9), pieces=['outfit_female_casualsuit01', 'shoes_shoes05'], T=lambda: {'outfit_female_casualsuit01': recolor('female_casualsuit01', OUT+'estelle_tenue.jpg', '#c9543c', dgain=(.35, .37, .42))}),
 'passante_sandrine': dict(nom='Sandrine, employée de bureau', macro=(0, 39, .5, .60, .55, .55), fem=.7, cibles={**V(head__head_oval=.4, nose__nose_width1_incr=.3, neck__neck_scale_horiz_incr=.15), **lr('eyes', 'eye-bag-incr', .3)},
   peau=dict(base='young_african_female', bare=True, teinte=(.94, .92, .88), sat=.86), sourcils='eyebrows_eyebrow001', nattes=dict(count=140, length=3.4, seed=12, tie=True), pieces=['outfit_toigo_female_suit', 'shoes_shoes04'], T=lambda: {'shoes_shoes04': shoes(OUT+'sandrine_ch.jpg', (88, 50, 36)), 'outfit_toigo_female_suit': suit(OUT+'sandrine_tenue.jpg')}),
 'passante_claudine': dict(nom='Claudine, commerçante', macro=(0, 45, .5, .60, .52, .5), fem=.7, cibles={**V(head__head_diamond=.3, nose__nose_hump_decr=.3), **lr('cheek', 'cheek-bones-incr', .5)},
   peau=dict(base='middleage_african_female', bare=True, teinte=(1.10, 1.06, 1.0)), sourcils='eyebrows_eyebrow001', pieces=['outfit_wdg_mycenaean_tunic', 'shoes_shoes04'], kaba='vague', T=lambda: {'outfit_wdg_mycenaean_tunic': tile(W['vague'](), OUT+'claudine_buste.jpg'), 'shoes_shoes04': shoes(OUT+'claudine_ch.jpg', (96, 58, 42))}),
 'passante_nadine': dict(nom='Nadine, étudiante', macro=(0, 28, .5, .52, .44, .62), fem=.8, cibles={**V(head__head_oval=.3, mouth__mouth_lowerlip_volume_incr=.3, nose__nose_volume_incr=.2)},
   peau=dict(base='young_african_female', bare=True, teinte=(.66, .62, .60), sat=.9), sourcils='eyebrows_eyebrow001', pieces=['outfit_wdg_mycenaean_tunic', 'shoes_shoes04'], kaba='foret', T=lambda: {'outfit_wdg_mycenaean_tunic': tile(W['foret'](), OUT+'nadine_buste.jpg'), 'shoes_shoes04': shoes(OUT+'nadine_ch.jpg', (62, 36, 27))}),
 'passant_joel': dict(nom='Joël, livreur', afro=dict(height=.07), macro=(1, 29, .55, .44, .48, .6), cibles={**V(head__head_oval=.3, nose__nose_width2_incr=.2, chin__chin_width_decr=.2)},
   peau=dict(base='young_african_male', teinte=(1.0, .92, .88)), sourcils='eyebrows_eyebrow001', pieces=['outfit_male_casualsuit04', 'shoes_shoes05'], T=lambda: {'outfit_male_casualsuit04': recolor('male_casualsuit04', OUT+'joel_tenue.jpg', '#6e7f5a', dgain=(.45, .48, .55))}),
 'passant_armand': dict(nom='Armand, mécanicien', afro=dict(height=.05), barbe=dict(longueur=.05, nombre=9000), macro=(1, 38, .66, .58, .62, .5), cibles={**V(head__head_square=.5, nose__nose_flaring_incr=.3, neck__neck_scale_horiz_incr=.4)},
   peau=dict(base='middleage_african_male', teinte=(.72, .66, .63)), sourcils='eyebrows_eyebrow001', pieces=['outfit_male_casualsuit06', 'shoes_shoes01'], T=lambda: {'outfit_male_casualsuit06': recolor('male_casualsuit06', OUT+'armand_tenue.jpg', '#7a2f2a', dgain=(.9, .85, .8))}),
 'mireille_ecoliere': dict(nom='Mireille, écolière de 11 ans', macro=(0, 11, .46, .44, .5, .6), fem=.4, cibles={**V(head__head_round=.35)}, humeur=.34,
   peau=dict(base='young_african_female', bare=True, teinte=(.86, .82, .78), sat=.9), sourcils='eyebrows_eyebrow001', nattes=dict(count=90, length=1.1, seed=21), pieces=['outfit_male_casualsuit04', 'shoes_shoes04'], T=lambda: {'outfit_male_casualsuit04': recolor('male_casualsuit04', OUT+'mireille_tenue.jpg', '#5f8fc4', '#2f4f86')}),
 'lyceen_boris': dict(nom='Boris, lycéen de 16 ans', afro=dict(height=.09), macro=(1, 16, .5, .40, .55, .6), cibles={**V(head__head_oval=.35, chin__chin_height_incr=.2)},
   peau=dict(base='young_african_male', teinte=(.80, .74, .70)), sourcils='eyebrows_eyebrow001', pieces=['outfit_male_casualsuit04', 'shoes_shoes04'], T=lambda: {'outfit_male_casualsuit04': recolor('male_casualsuit04', OUT+'boris_tenue.jpg', '#b8a06c', '#9c8450')}),
 'lyceenne_aicha': dict(nom='Aïcha, lycéenne de 16 ans', macro=(0, 16, .48, .44, .5, .6), fem=.6, cibles={**V(head__head_oval=.4, nose__nose_width2_decr=.15)},
   peau=dict(base='young_african_female', bare=True, teinte=(1.02, .98, .94), sat=.88), sourcils='eyebrows_eyebrow001', nattes=dict(count=120, length=1.7, seed=17, tie=True), pieces=['outfit_male_casualsuit04', 'shoes_shoes04'], T=lambda: {'outfit_male_casualsuit04': recolor('male_casualsuit04', OUT+'aicha_tenue.jpg', '#6f9ccb', '#34558c')}),
 'mami_rose': dict(nom='Mami Rose, grand-mère de New Bell', macro=(0, 72, .36, .56, .40, .4), fem=.5, cibles={**V(head__head_age_incr=.6, neck__neck_double_incr=.25, nose__nose_volume_incr=.3), **lr('cheek', 'cheek-volume-decr', .3), **lr('eyes', 'eye-bag-incr', .7)}, humeur=.32,
   peau=dict(base='old_african_female', bare=True, teinte=(.82, .80, .80), sat=.85), sourcils='eyebrows_eyebrow001', poil=(1.6, 1.5, 1.4), pieces=['outfit_wdg_mycenaean_tunic', 'shoes_shoes04'], kaba='foret', T=lambda: {'outfit_wdg_mycenaean_tunic': tile(W['foret'](), OUT+'rose_buste.jpg'), 'shoes_shoes04': shoes(OUT+'rose_ch.jpg', (70, 44, 34))}),
 'patrouille_homme': dict(nom='Agent de patrouille', macro=(1, 33, 0.62, 0.5, 0.6, 0.6), cibles={**V(head__head_square=.3, nose__nose_flaring_incr=.2, chin__chin_prominent_incr=.2)},
   peau=dict(base='young_african_male', teinte=(.86, .79, .76)), sourcils='eyebrows_eyebrow001', afro=dict(height=.035), uniforme='AGENT 27', pieces=['outfit_male_casualsuit03', 'shoes_shoes01'], T=lambda: {'outfit_male_casualsuit03': uniforme.tissu(OUT+'patrouille_homme_tenue.jpg', (1, 33, 0.62, 0.5, 0.6, 0.6)), 'shoes_shoes01': bottines(OUT+'patrouille_homme_ch.jpg')}),
 'patrouille_femme': dict(nom='Agente de patrouille', macro=(0, 31, 0.58, 0.48, 0.6, 0.65), fem=.55, cibles={**V(head__head_oval=.4, nose__nose_width2_decr=.2), **lr('cheek', 'cheek-bones-incr', .3)},
   peau=dict(base='young_african_female', bare=True, teinte=(.92, .92, .89), sat=.86), sourcils='eyebrows_eyebrow001', afro=dict(height=.035), chignon=True, uniforme='AGENT 14', pieces=['outfit_male_casualsuit03', 'shoes_shoes01'], T=lambda: {'outfit_male_casualsuit03': uniforme.tissu(OUT+'patrouille_femme_tenue.jpg', (0, 31, 0.58, 0.48, 0.6, 0.65)), 'shoes_shoes01': bottines(OUT+'patrouille_femme_ch.jpg')}),
}
def grid(name, P, uv, m, close=True):
    nr, nc = P.shape[:2]; F = [[i*nc+j, i*nc+j+1, (i+1)*nc+j+1, (i+1)*nc+j] for i in range(nr-1) for j in range(nc-1)]
    me = bpy.data.meshes.new(name); me.from_pydata(B3(P.reshape(-1, 3)).tolist(), [], F); u = me.uv_layers.new(name='UVMap')
    L = np.array(F).ravel(); u.data.foreach_set('uv', uv.reshape(-1, 2)[L].astype(np.float32).ravel()); me.polygons.foreach_set('use_smooth', [True]*len(F)); me.materials.append(m); me.validate(); me.update()
    o = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(o); return o
def kaba(n, c, arm, tex, coiffe=True):
    """Kaba : robe ample traditionnelle sawa. Corps évasé à plis, volant bas ; buste fourni par la tunique."""
    G = char.groups(); J = lambda k: c[G['joint-'+k]].mean(0)
    top = J('l-shoulder')[1]-1.55; bot = J('l-ankle')[1]+.45; bd = c[:13380]
    nr, nc = 46, 145; th = np.linspace(0, 2*np.pi, nc); P = np.zeros((nr, nc, 3)); uv = np.zeros((nr, nc, 2)); WS = np.zeros((nr, nc, len(char.WN)), np.float32); I = char.WN.index
    arms = c[:13380]; lim = J('l-shoulder')[0]*1.02
    for i in range(nr):
        t = i/(nr-1); y = top+(bot-top)*t; b = bd[(abs(bd[:, 1]-y) < .35) & (abs(bd[:, 0]) < lim*(1+.35*min(1, t*2)))]
        rx = np.abs(b[:, 0]).max(); z0, z1 = b[:, 2].min(), b[:, 2].max(); cz = (z0+z1)/2; rz = (z1-z0)/2
        if i == 0: pr = [rx, rz, cz]
        rx = max(rx, pr[0]*.995); rz = max(rz, pr[1]*.995); pr = [rx, rz, cz*.3+pr[2]*.7]; cz = pr[2]
        e = .12+.75*t**.8; fold = (.03+.20*t**1.1)*(np.sin(th*17+np.sin(th*3)*1.4)*.6+.4*np.sin(th*29+2+t*2))
        if t > .84: fold = fold+.12*np.sin(th*46)*(t-.84)/.16+.10*(1 if t > .85 else 0)
        P[i] = np.stack([(rx+e+fold)*np.sin(th), np.full(nc, y), cz+(rz+e*.9+fold)*np.cos(th)], 1); uv[i] = np.stack([th/(2*np.pi)*5, np.full(nc, 1-t*4.2)], 1)
        side = np.clip(np.sin(th)*1.4*.5+.5, 0, 1); hip = J('l-upper-leg')[1]; knee = J('l-knee')[1]
        up = np.clip((y-hip)/3.0, 0, 1); lo = np.clip((hip-y)/3.5, 0, 1); kn = np.clip((knee+.6-y)/3, 0, .55)
        WS[i, :, I('spine_02')] = up; pe = (1-up)*(1-.8*lo); WS[i, :, I('pelvis')] = pe; r = (1-up)-pe
        for sd, s in (('l', side), ('r', 1-side)): WS[i, :, I('thigh_'+sd)] = r*s*(1-kn); WS[i, :, I('calf_'+sd)] = r*s*kn
    o = grid(n+'_kaba', P, uv, char.mat(n+'_kaba', tex, .85, two=True, spec=.25)); char.bind(o, WS.reshape(-1, len(char.WN)), arm)
    if not coiffe: return [o]
    # foulard noué assorti
    hd = bd[bd[:, 1] > J('head')[1]]; ear = c[G['joint-head-2']].mean(0) if 'joint-head-2' in G else None
    ytop = bd[:, 1].max(); h = bd[(bd[:, 1] > ytop-1.35)]; rx = np.abs(h[:, 0]).max(); z0, z1 = h[:, 2].min(), h[:, 2].max(); cz = (z0+z1)/2; rz = (z1-z0)/2
    nr, nc = 30, 97; P = np.zeros((nr, nc, 3)); uv = np.zeros((nr, nc, 2)); th = np.linspace(0, 2*np.pi, nc); cy = ytop-.95
    for i in range(nr):
        ph = np.pi*.5*(1-i/(nr-1)*1.0); f = i/(nr-1); rim = -.12*np.cos(th)*-1
        yy = cy+(ytop-cy+.42)*np.sin(ph)-.05*f**3+.42*np.cos(th)*f**2-.22*f**4*(1-np.cos(th)); k = np.cos(ph)**.8*(1-.10*f**5*(1-.6*np.cos(th)))
        d = .09*(1-.5*f**6)+.045*(1-.6*f**6)*np.sin(9*yy+3.2*np.cos(th)+1.2*np.sin(2*th))+.02*np.sin(23*yy+4*np.sin(th))
        P[i] = np.stack([(rx+d)*k*np.sin(th), yy, cz+(rz+d)*k*np.cos(th)], 1); uv[i] = np.stack([th/(2*np.pi)*2.4, np.full(nc, f*.9)], 1)
    m = char.mat(n+'_foulard', tex, .85, two=True, spec=.25); o2 = grid(n+'_foulard', P, uv, m)
    objs = [o2]
    for sg in (-1, 1):
        nr, nc = 22, 25; P = np.zeros((nr, nc, 3)); uv = np.zeros((nr, nc, 2)); u = np.linspace(0, 2*np.pi, nc)
        for i in range(nr):
            s = i/(nr-1); r = .30*np.sin(np.pi*min(1, s*.92+.08))**.7*(1+.16*np.sin(u*5+s*5)); a = s*2.3-.2
            q = np.array([sg*(.05+.52*np.sin(a*.9)), ytop-.02+.32*np.sin(a*1.1), cz+rz*.80+.12-.18*s])
            P[i] = q+np.stack([r*.5*np.cos(u)*sg, r*np.sin(u), r*.75*np.cos(u)], 1); uv[i] = np.stack([u/6.28*.7, np.full(nc, s*.7)], 1)
        objs.append(grid(n+f'_noeud{sg}', P, uv, m))
    for ob in objs:
        w = np.zeros((len(ob.data.vertices), len(char.WN)), np.float32); w[:, I('head')] = 1; char.bind(ob, w, arm)
    return [o]+objs
def make(id, anim=True):
    d = dict(CAST[id]); d['id'] = id; d = tenues.appliquer(d); r = np.random.default_rng(sum(map(ord, id))*7); ci = dict(d['cibles']); r2 = np.random.default_rng(sum(map(ord, id))*13)
    PAIRS = [('nose/nose-scale-horiz', 'decr', 'incr'), ('nose/nose-scale-vert', 'decr', 'incr'), ('nose/nose-point', 'down', 'up'), ('nose/nose-width3', 'decr', 'incr'), ('nose/nose-hump', 'decr', 'incr'), ('nose/nose-trans', 'down', 'up'), ('mouth/mouth-scale-horiz', 'decr', 'incr'), ('mouth/mouth-scale-vert', 'decr', 'incr'), ('mouth/mouth-lowerlip-volume', 'decr', 'incr'), ('mouth/mouth-trans', 'down', 'up'), ('chin/chin-height', 'decr', 'incr'), ('chin/chin-prominent', 'decr', 'incr'), ('chin/chin-width', 'decr', 'incr'), ('forehead/forehead-scale-vert', 'decr', 'incr'), ('eyebrows/eyebrows-angle', 'down', 'up'), ('eyebrows/eyebrows-trans', 'down', 'up'), ('head/head-scale-vert', 'decr', 'incr'), ('neck/neck-scale-horiz', 'decr', 'incr')]
    for a, lo, hi in PAIRS:
        v = float(np.clip(r.normal(0, .38), -.75, .75)); k = f'{a}-{hi if v > 0 else lo}'
        if a == 'eyebrows/eyebrows-angle': v = float(np.clip(v, -.15, .15))   # pas de colère au repos
        if a+'-'+lo not in ci and a+'-'+hi not in ci: ci[k] = abs(v)
    for a, lo, hi in [('eyes/%s-eye-corner1', 'down', 'up'), ('eyes/%s-eye-height2', 'decr', 'incr'), ('eyes/%s-eye-trans', 'in', 'out'), ('eyes/%s-eye-scale', 'decr', 'incr'), ('cheek/%s-cheek-bones', 'decr', 'incr'), ('cheek/%s-cheek-volume', 'decr', 'incr'), ('ears/%s-ear-wing', 'decr', 'incr')]:
        v = float(np.clip(r.normal(0, .34), -.6, .6))
        for sd in 'lr':   # deux côtés proches, jamais identiques
            v2 = v+float(r2.normal(0, .16)); k = f'{a % sd}-{hi if v2 > 0 else lo}'; ci.setdefault(k, abs(v2))
    e = 'expression/units/african/'; ci[e+'mouth-corner-puller'] = d.get('humeur', .26); ci[e+'eyebrows-left-inner-up'] = .48+float(r2.normal(0, .05)); ci[e+'eyebrows-right-inner-up'] = .48+float(r2.normal(0, .05))
    ci[e+'eye-left-closure'] = .17+float(r2.normal(0, .02)); ci[e+'eye-right-closure'] = .17+float(r2.normal(0, .02))   # paupières au repos, pas écarquillées
    m = d['macro']; d['cibles'] = ci; d['tex'] = tenues.textures(d); arm, ob = char.build(d); c = ob.pop('_c'); d['_c'] = c
    ex = kaba(id, c, arm, tenues.tissu_de(d, d['kaba'], 'kaba'), not d.get('foulard')) if d.get('kaba') else []
    ex += tenues.ajouter(d, c, arm, ob); dn = hair.scalp()
    if d.get('afro'): ex.append(hair.shells(id, c, arm, dn, col=(.030, .024, .022), name='afro', seed=len(id), **d['afro']))
    if d.get('barbe'): ex += [poils.barbe(id, c, arm, hair.beard(), seed=len(id)+1, loin=l, **d['barbe']) for l in (False, True)]
    if d.get('nattes'): ex.append(hair.braids(id, c, arm, dn, **d['nattes']))
    if d.get('uniforme'): ex += uniforme.equiper(id, c, arm, ob, d['uniforme'])+(uniforme.chignon(id, c, arm) if d.get('chignon') else [])
    if anim: anims.make(arm, d.get('fem', 0))
    return arm, list(ob.values())+ex, d
def patch(path, d):
    b = open(path, 'rb').read(); n = struct.unpack('<I', b[12:16])[0]; j = json.loads(b[20:20+n]); rest = b[20+n:]
    for m in j['materials']:
        if m['name'].endswith(('_cheveux', '_sourcils', '_cils', '_yeux')): m['alphaMode'] = 'MASK' if not m['name'].endswith('_yeux') else 'BLEND'; m['alphaCutoff'] = .45
        if m['alphaMode'] == 'BLEND' if 'alphaMode' in m else False: m.pop('alphaCutoff', None)
    j['asset']['copyright'] = 'Ville Vivante. Corps, peaux, cheveux et vetements : MakeHuman (CC0 1.0). Assemblage, animations, wax : originaux du projet.'
    s = json.dumps(j, separators=(',', ':'), ensure_ascii=False).encode(); s += b' '*(-len(s) % 4)
    open(path, 'wb').write(b[:8]+struct.pack('<III', 12+8+len(s)+len(rest), len(s), 0x4E4F534A)+s+rest)
    return j
if __name__ == '__main__':
    for id in sys.argv[1:]:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        arm, obs, d = make(id); os.makedirs('/tmp/work/glb', exist_ok=True); p = f'/tmp/work/glb/{id}.glb'
        bpy.context.scene.render.fps = 30
        bpy.ops.wm.save_as_mainfile(filepath=f'/tmp/work/glb/{id}.blend')
        bpy.ops.export_scene.gltf(filepath=p, export_format='GLB', export_animation_mode='ACTIONS', export_yup=True, export_morph=True, export_morph_normal=False, export_tangents=False, export_force_sampling=False, export_optimize_animation_size=True, export_image_format='AUTO')
        j = patch(p, d); t = sum(j['accessors'][q['indices']]['count']//3 for m in j['meshes'] for q in m['primitives'])
        print('OK', id, os.path.getsize(p)//1024, 'Ko', t, 'tri', len(j['animations']), [a['name'] for a in j['animations']][:30], len(j['meshes']))
