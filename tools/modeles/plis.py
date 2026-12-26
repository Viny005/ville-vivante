"""Plis de vêtement calculés sur le corps porté, puis écrits dans l'espace UV du vêtement : relief et creux assombris."""
import numpy as np
from PIL import Image, ImageFilter
from scipy.ndimage import map_coordinates, gaussian_filter
_r = np.random.default_rng(11).random((32, 32, 32)).astype(np.float32)*2-1
def bruit(P, f, g=0): return map_coordinates(_r, ((P*np.array(f)+g*7.3).T) % 32, order=1, mode='grid-wrap')
def crete(P, f, g, larg=.35): return np.exp(-(bruit(P, f, g)/larg)**2)   # pli étroit, tissu tendu entre deux plis
def positions(p, W, tri, tuv, S):
    """raster des triangles : position 3D et poids d'os pour chaque texel"""
    pos = np.zeros((S, S, 3), np.float32); wt = np.zeros((S, S, W.shape[1]), np.float32); m = np.zeros((S, S), bool)
    for t, u in zip(tri, tuv):
        q = u*[S, -S]+[0, S]-.5; x0, y0 = np.floor(q.min(0)).astype(int); x1, y1 = np.ceil(q.max(0)).astype(int)
        x0, y0 = max(x0, 0), max(y0, 0); x1, y1 = min(x1, S-1), min(y1, S-1)
        if x1 < x0 or y1 < y0: continue
        X, Y = np.meshgrid(np.arange(x0, x1+1), np.arange(y0, y1+1)); a, b, c = q; d = (b[0]-a[0])*(c[1]-a[1])-(c[0]-a[0])*(b[1]-a[1])
        if abs(d) < 1e-9: continue
        v = ((X-a[0])*(c[1]-a[1])-(c[0]-a[0])*(Y-a[1]))/d; w = ((b[0]-a[0])*(Y-a[1])-(X-a[0])*(b[1]-a[1]))/d; k = (v > -.02) & (w > -.02) & (v+w < 1.02)
        if not k.any(): continue
        B = np.stack([1-v-w, v, w], -1)[k]; pos[Y[k], X[k]] = B@p[t]; wt[Y[k], X[k]] = B@W[t]; m[Y[k], X[k]] = True
    return pos, wt, m
def appliquer(p, W, noms, a, img, nmf, sortie, force=1., S=2048, uni=True):
    """renvoie (texture, relief)"""
    fs = a['faceSizes']; fv = a['faceVerts']; fu = a['faceUVs']; uv = a['uvs'].reshape(-1, 2); tri = []; tuv = []; k = 0
    for n in map(int, fs):
        for i in range(1, n-1): tri.append([fv[k], fv[k+i], fv[k+i+1]]); tuv.append(uv[[fu[k], fu[k+i], fu[k+i+1]]])
        k += n
    H = 1024; G = {'tronc': ('spine_', 'clavicle', 'neck'), 'bassin': ('pelvis',), 'bras': ('upperarm',), 'avant': ('lowerarm',), 'cuisse': ('thigh',), 'mollet': ('calf', 'foot')}
    R = np.stack([W[:, [i for i, n in enumerate(noms) if n.startswith(v)]].sum(1) for v in G.values()], 1)
    pos, w, m = positions(p, R, np.array(tri), np.array(tuv), H); P = pos[m]; w = w[m]; g = dict(zip(G, w.T))
    bas = P[:, 1].min(); tr = P[g['tronc'] > .5]; ymax, ymin = (tr[:, 1].max(), tr[:, 1].min()) if len(tr) else (1, 0); t = np.clip((P[:, 1]-ymin)/max(ymax-ymin, .1), 0, 1)
    wx = P+.35*np.stack([bruit(P, (.9, .9, .9), i) for i in range(3)], 1); s = np.sign(P[:, 0]); dia = np.stack([wx[:, 0]*s*.72+wx[:, 1]*.70, -wx[:, 0]*s*.70+wx[:, 1]*.72, wx[:, 2]], 1)
    dr = np.clip(1.25-t*1.25, 0, 1)   # tissu flottant sous la poitrine
    h = 2.6*g['tronc']*(.050*dr*crete(wx, (1.25, .30, 1.0), 1)+.032*np.clip(1-abs(t-.72)/.35, 0, 1)*crete(dia, (.35, 1.5, .6), 2)+.040*np.clip(1-t/.40, 0, 1)*crete(wx, (.42, 1.9, .5), 3))
    h += g['bassin']*(.030*crete(wx, (.5, 1.7, .6), 4)+.016*crete(dia, (.5, 1.6, .7), 5)); h += 2.2*g['bras']*(.040*crete(dia, (.7, 1.5, .8), 6)+.018*crete(wx, (1.6, .8, 1.6), 7)); h += g['avant']*(.040*crete(dia, (.8, 1.7, .9), 8))
    h += (.5 if nmf else 1)*g['cuisse']*(.020*crete(dia, (.6, 1.3, .7), 9)); h += g['mollet']*(.040*crete(wx, (.55, 1.8, .6), 10)); h = h*force
    hm = np.zeros((H, H), np.float32); hm[m] = h; mm = gaussian_filter(m.astype(np.float32), 2.2); hm = np.where(mm > .01, gaussian_filter(hm, 2.2)/np.maximum(mm, .01), 0)
    ok = lambda ax: m & np.roll(m, 1, ax) & np.roll(m, -1, ax); D = lambda A, ax: (np.roll(A, -1, ax)-np.roll(A, 1, ax))/2
    lx = np.linalg.norm(D(pos, 1), axis=2); ly = np.linalg.norm(D(pos, 0), axis=2); med = np.median(lx[ok(1)]); lim = lambda l: np.clip(l, med*.4, med*4)
    gx = np.where(ok(1), D(hm, 1)/lim(lx), 0); gy = np.where(ok(0), D(hm, 0)/lim(ly), 0); up = lambda A: np.asarray(Image.fromarray(A.astype(np.float32)).resize((S, S), Image.BICUBIC))
    gx, gy = up(gx), up(gy); r = np.random.default_rng(2); y, x = np.mgrid[0:S, 0:S]; tis = .05*(np.sin(x*2.1)*np.sin(y*2.1))+.035*r.normal(0, 1, (S, S))   # grain de maille
    base = np.zeros((S, S, 3), np.float32); base[..., 2] = 1
    if nmf: base = np.asarray(Image.open(nmf).convert('RGB').resize((S, S))).astype(np.float32)/127.5-1
    N = np.stack([base[..., 0]-np.clip(gx, -1.1, 1.1)+tis, base[..., 1]+np.clip(gy, -1.1, 1.1)+tis[::-1], np.maximum(base[..., 2], .2)], 2); N /= np.linalg.norm(N, axis=2, keepdims=True)
    fn = sortie+'_relief.jpg'; Image.fromarray(((N*.5+.5)*255+.5).astype(np.uint8)).save(fn, quality=90)
    cr = up(np.where(m, hm-gaussian_filter(hm, 9)/np.maximum(gaussian_filter(m.astype(np.float32), 9), .05), 0)); om = np.clip(1+cr*(7.5 if uni else 5), .72, 1.10)
    im = Image.open(img).convert('RGB').resize((S, S)) ; A = np.asarray(im).astype(np.float32)*om[..., None]*(1+.02*r.normal(0, 1, (S, S, 1))); ft = sortie+'_couleur.jpg'; Image.fromarray(np.clip(A, 0, 255).astype(np.uint8)).save(ft, quality=90); return ft, fn
