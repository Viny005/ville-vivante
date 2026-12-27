"""Barbes en vrais poils : rubans courts plantés dans la peau, qui suivent le squelette et les expressions."""
import bpy, numpy as np
import char, mh
from char import B3, OUT
from hair import FV, FU, UV, body, normals
from PIL import Image, ImageDraw, ImageFilter


def fond(jpg, dens, force=.55):
    """Assombrit la peau sous les poils : c'est ce qui se voit entre eux et de loin."""
    im = Image.open(jpg).convert('RGB'); S = im.width; m = Image.new('L', (S, S)); d = ImageDraw.Draw(m)
    for q in np.nonzero(body & (dens[FV].max(1) > .02))[0]:
        d.polygon([(float(u*S), float((1-v)*S)) for u, v in UV[FU[q]]], fill=int(255*dens[FV[q]].mean()))
    r = np.random.default_rng(4); g = np.asarray(Image.fromarray((r.random((S, S))*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.1))).astype(np.float32); g = (g-g.mean())/g.std()
    k = np.clip(np.asarray(m.filter(ImageFilter.GaussianBlur(7))).astype(np.float32)/255, 0, 1)*np.clip(1+.22*g, 0, 1.4)
    a = np.asarray(im).astype(np.float32)*(1-force*np.clip(k, 0, 1))[..., None]; Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save(jpg, quality=94)


def barbe(n, c, arm, dens, longueur=.05, nombre=7000, gris=0., seed=1, loin=False):
    """loin : version allégée, moins de poils mais plus larges, sans expressions, affichée à distance."""
    # Une barbe grise tranche sur la peau : trop clairsemée, elle disparaîtrait au changement.
    if loin: nombre //= 4 if gris > 0 else 10
    r = np.random.default_rng(seed); nr = normals(c); f = np.nonzero(body & (dens[FV].mean(1) > .06))[0]; Q = c[FV[f]]
    aire = np.linalg.norm(np.cross(Q[:, 2]-Q[:, 0], Q[:, 3]-Q[:, 1]), axis=1); p = aire*dens[FV[f]].mean(1)**1.3; k = f[r.choice(len(f), nombre, p=p/p.sum())]
    a, b = r.random((2, nombre)); W = np.stack([(1-a)*(1-b), a*(1-b), a*b, (1-a)*b], 1); melange = lambda X: (X[FV[k]]*W.reshape(nombre, 4, *[1]*(X.ndim-1))).sum(1)
    R = melange(c); N = melange(nr); N /= np.linalg.norm(N, axis=1, keepdims=True); d0 = np.clip(melange(dens), .15, 1)
    bas = np.array([0, -1., .25])-N*(N@np.array([0, -1., .25]))[:, None]; bas /= np.maximum(np.linalg.norm(bas, axis=1, keepdims=True), 1e-6)
    al = r.normal(0, 1, (nombre, 3))*.32; D = N*.55+bas*.75+al; D /= np.linalg.norm(D, axis=1, keepdims=True); D2 = N*.15+bas*.95+al*1.5; D2 /= np.linalg.norm(D2, axis=1, keepdims=True)
    L = (longueur*(.55+.7*r.random(nombre))*(.35+.65*d0))[:, None]; cote = np.cross(D, N)+r.normal(0, .3, (nombre, 3)); cote /= np.linalg.norm(cote, axis=1, keepdims=True); w = ((.018 if gris > 0 else .015) if loin else .0044)*(.8+.5*r.random((nombre, 1)))
    M = R+D*L*.5; T = M+D2*L*.5; R0 = R-N*.004; V = np.stack([R0-cote*w, R0+cote*w, M-cote*w*.85, M+cote*w*.85, T], 1); i = np.arange(nombre)*5
    F = [q for j in i.tolist() for q in ((j, j+1, j+3, j+2), (j+2, j+3, j+4))]; teinte = np.where(r.random(nombre) < gris, .75, .25)+r.uniform(-.2, .2, nombre)
    S = 64; g = np.zeros((S, S, 3)); x = np.linspace(0, 1, S)[None, :, None]; noir = np.array([.022, .017, .015])*(1+1.2*x*2); blanc = np.array([.42, .40, .38])+(x-.5)*.35; g[:] = np.where(x < .5, noir, blanc)
    g *= np.linspace(1.15, .75, S)[:, None, None]; fi = OUT+f'{n}_poils.png'; Image.fromarray((np.clip(g, 0, 1)*255).astype(np.uint8)).save(fi)
    me = bpy.data.meshes.new(n+('_barbe_loin' if loin else '_barbe')); P = V.reshape(-1, 3); me.from_pydata(B3(P).tolist(), [], F); uv = np.stack([np.repeat(np.clip(teinte, .02, .98), 5), np.tile([0, 0, .5, .5, 1], nombre)], 1); u = me.uv_layers.new(name='UVMap'); u.data.foreach_set('uv', uv[np.concatenate(F)].astype(np.float32).ravel())
    me.polygons.foreach_set('use_smooth', [True]*len(F)); me.materials.append(char.mat(n+'_poils', fi, .8, two=True, spec=.12)); me.update()
    # éclairés comme la peau dessous, avec un peu de désordre
    nn = np.repeat(N, 5, 0)+np.repeat(al, 5, 0)*.5; nn /= np.linalg.norm(nn, axis=1, keepdims=True); me.normals_split_custom_set_from_vertices((B3(nn)*10).tolist())
    o = bpy.data.objects.new(me.name, me); bpy.context.collection.objects.link(o); char.bind(o, np.repeat(melange(char.WW), 5, 0), arm)
    if loin: return o
    o.shape_key_add(name='Basis')
    for en, uu in char.EXPR.items():
        dl = np.zeros_like(c)
        for t, v in uu.items(): j, dd = mh.target('expression/units/african/'+t); dl[j] += dd*v
        s = o.shape_key_add(name=en, from_mix=False); s.value = 0; s.data.foreach_set('co', B3(P+np.repeat(melange(dl), 5, 0)).astype(np.float32).ravel())
    return o
