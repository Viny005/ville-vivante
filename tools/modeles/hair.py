"""Cheveux et barbes originaux : coques (« shell ») crépues et nattes modélisées sur le crâne."""
import bpy, numpy as np, mh, char
from char import B3, TEX, OUT
from PIL import Image, ImageFilter
UV = mh._b['uvs'].reshape(-1, 2); FV = mh._b['faceVerts'].reshape(-1, 4); FU = mh._b['faceUVs'].reshape(-1, 4)
body = FV.max(1) < 13380
def normals(c):
    n = np.zeros_like(c); q = c[FV]; f = np.cross(q[:, 2]-q[:, 0], q[:, 3]-q[:, 1])
    for k in range(4): np.add.at(n, FV[:, k], f)
    return n/np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
def scalp():
    """densité de cheveux par sommet, lue dans l'écart entre la peau avec et sans cheveux peints"""
    a, b = [np.asarray(Image.open(TEX+f'skin_young_african_male{s}.jpg').convert('L').filter(ImageFilter.GaussianBlur(5))).astype(float) for s in ('', '_bare')]
    d = np.clip((b-a)/32, 0, 1); h, w = d.shape; v = np.zeros(19158)
    x = np.clip((UV[:, 0]*w).astype(int), 0, w-1); y = np.clip(((1-UV[:, 1])*h).astype(int), 0, h-1); s = d[y, x]
    head = mh.BASE[:, 1] > mh.BASE[char.groups()['joint-head']].mean(0)[1]-1.0
    for f, u in zip(FV[body], FU[body]): v[f] = np.maximum(v[f], s[u])
    return v*head
def beard():
    B = mh.BASE; x, y, z = B.T; x = abs(x); s = lambda a, b, t: np.clip((t-a)/(b-a), 0, 1)
    top = 6.60+.50*s(.27, .60, x); jaw = (1-s(top-.05, top+.05, y))*s(6.12, 6.24, y+.12*s(.5, 1.0, z))*s(.35, .6, z)
    m = np.exp(-(((x)/.27)**2)**4)*np.exp(-(((y-(6.805-.25*x*x*4*.3))/.045)**2)**2)*(z > 1.35); cor = np.exp(-((x-.285)/.05)**2)*(abs(y-6.69) < .12)*(z > 1.2)
    r = np.clip(jaw+m+cor*.8, 0, 1); r[13380:] = 0; return r
def paint(lo, hi, S):
    a, b = [Image.open(TEX+f'skin_young_african_male{q}.jpg').convert('L').filter(ImageFilter.GaussianBlur(3)) for q in ('', '_bare')]
    d = np.clip((np.asarray(b).astype(float)-np.asarray(a))/30, 0, 1); h, w = d.shape
    im = Image.fromarray((d*255).astype(np.uint8)).crop((int(lo[0]*w), int((1-hi[1])*h), int(hi[0]*w), int((1-lo[1])*h))).resize((S, S), Image.BICUBIC); return np.asarray(im).astype(float)/255
def shells(n, c, arm, dens, height, col, name, N=9, seed=0, grey=0, coil=1.):
    """N coques ; l'atlas donne à chaque coque son masque de mèches de plus en plus fin"""
    nr = normals(c); sel = dens > .05; ring = np.zeros(19158, bool); ring[FV[body & sel[FV].any(1)]] = True
    f = np.nonzero(body & (ring[FV].any(1) if name == 'afro' else sel[FV].any(1)))[0]; uv = UV[FU[f]]; lo = uv.reshape(-1, 2).min(0); hi = uv.reshape(-1, 2).max(0)
    S = 1024; r = np.random.default_rng(seed); W = Image.new('RGBA', (S*3, S*3))
    def nz(s, sc=1):
        k = int(S*sc); a = np.asarray(Image.fromarray((r.random((k, k))*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(s)).resize((S, S), Image.BICUBIC)).astype(float); a -= a.mean(); return a/a.std()
    hgt = np.clip(.62+.30*nz(2.0)*coil+.16*nz(9), 0, 1); a = nz(1.5); hgt *= .75+.25*np.tanh(a*2)
    den = np.zeros((S, S)); 
    from PIL import ImageDraw
    im = Image.new('L', (S, S)); d = ImageDraw.Draw(im)
    for q, u in zip(FV[f], uv):
        p = (u-lo)/(hi-lo)*(S-1); d.polygon([(float(a), float(S-1-b)) for a, b in p], fill=int(255*np.clip(dens[q].mean(), 0, 1)))
    den = np.asarray(im.filter(ImageFilter.GaussianBlur(20 if name == 'barbe' else 9))).astype(float)/255
    if name == 'afro': den = paint(lo, hi, S)
    else: den = np.clip(den*1.15-.12, 0, .75)*(.8 if height > .02 else .42)
    V = []; F = []; UVo = []; k0 = 0; us = np.unique(FV[f]); mp = np.full(19158, -1); mp[us] = np.arange(len(us)); D = dens[us][:, None]
    col = np.array(col)*(1-max(0, grey-.3))+np.array([.40, .385, .37])*max(0, grey-.3)
    shade = .75+.25*np.tanh(nz(1.2)); g = (r.random((S, S)) < grey)
    g = np.asarray(Image.fromarray((g*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.))).astype(float)/255*1.4
    for i in range(N):
        t = (i+.6)/N; al = np.clip((hgt*np.clip(den*1.5, 0, 1)-t*.92)*7+.5, 0, 1)*np.clip(den*4-.3, 0, 1)
        rgb = np.array(col)[None, None]*(.45+.65*t)*shade[..., None]; rgb = rgb*(1-g[..., None])+g[..., None]*np.array([.52, .50, .48])*(.6+.5*t)
        W.paste(Image.fromarray((np.dstack([np.clip(rgb, 0, 1), al])*255).astype(np.uint8), 'RGBA'), (i%3*S, i//3*S))
        V.append(c[us]+nr[us]*height*t*np.clip(D*1.4+.15, .0, 1)); F.append(mp[FV[f]]+i*len(us)); p = (uv-lo)/(hi-lo)
        UVo.append(np.stack([(p[..., 0]*.998+.001+i%3)/3, 1-(i//3+1-(p[..., 1]*.998+.001))/3], 2))
    W = W.resize((2048, 2048), Image.LANCZOS); fn = OUT+f'{n}_{name}.png'; W.save(fn)
    P = np.concatenate(V); F = np.concatenate(F); U = np.concatenate(UVo).reshape(-1, 2)
    me = bpy.data.meshes.new(f'{n}_{name}'); me.from_pydata(B3(P).tolist(), [], F.tolist()); u = me.uv_layers.new(name='UVMap'); u.data.foreach_set('uv', U.astype(np.float32).ravel())
    me.polygons.foreach_set('use_smooth', [True]*len(F)); me.materials.append(char.mat(f'{n}_{name}_cheveux', fn, .85, alpha=True, spec=.2)); me.update()
    o = bpy.data.objects.new(me.name, me); bpy.context.collection.objects.link(o)
    char.bind(o, np.tile(char.WW[us], (N, 1)), arm)
    if name == 'barbe':  # suit les expressions
        o.shape_key_add(name='Basis')
        for en, uu in char.EXPR.items():
            c2 = c.copy()
            for t_, v in uu.items(): i_, dd = mh.target('expression/units/african/'+t_); c2[i_] += dd*v
            dlt = np.tile((c2-c)[us], (N, 1)); s = o.shape_key_add(name=en, from_mix=False); s.value = 0; s.data.foreach_set('co', B3(P+dlt).astype(np.float32).ravel())
    return o
def racines(c, dens, count):
    """départs des nattes, répartis le plus régulièrement possible sur le cuir chevelu"""
    cand = np.nonzero(dens > .5)[0]; pts = [cand[0]]
    dm = np.linalg.norm(c[cand]-c[pts[0]], axis=1)
    while len(pts) < count: k = dm.argmax(); pts.append(cand[k]); dm = np.minimum(dm, np.linalg.norm(c[cand]-c[cand[k]], axis=1))
    return cand, pts
def braids(n, c, arm, dens, count=130, col=(.045, .035, .032), length=3.6, seed=4, tie=False):
    nr = normals(c); r = np.random.default_rng(seed); cand, pts = racines(c, dens, count)
    hd = c[cand]; C = np.array([0, hd[:, 1].max()-1.05, (hd[:, 2].min()+hd[:, 2].max())/2]); rad = np.array([abs(hd[:, 0]).max()+.05, 1.12, (hd[:, 2].max()-hd[:, 2].min())/2+.05])
    neck = c[char.groups()['joint-neck']].mean(0); sh = c[char.groups()['joint-l-shoulder']].mean(0)
    V = []; F = []; U = []; NS = 7; base = 0; face = c[char.groups()['joint-mouth']].mean(0)
    W = []; tete = np.unique(FV[body]); tete = tete[c[tete, 1] > C[1]-.9]; crane, nc = c[tete], nr[tete]
    for vi in pts:
        # La natte part couchée, suit le crâne vers l'arrière et le côté, puis pend. Celles du sommet passent par-dessus.
        p = c[vi]-nr[vi]*.02; path = [p]; st = .15; L = length*(.85+.3*r.random()); front = p[2] > C[2]+.25
        sd = np.sign(p[0]) if abs(p[0]) > .05 else r.choice([-1, 1]); haut = np.clip((p[1]-C[1])/1.0, 0, 1); couche = .05+.10*haut+.04*r.random()
        pente = np.array([sd*(.55+.25*r.random()), -.45, -.80 if front else -.25-.4*r.random()]); d = nr[vi]*.30+pente*.7; d /= np.linalg.norm(d)
        for k in range(int(L/st)):
            nl = (p-C)/rad**2; nl /= np.linalg.norm(nl); sur = p[1] > C[1]-.25
            but = pente-nl*(pente@nl) if sur else np.array([0, -1., 0]); but /= max(np.linalg.norm(but), .2)
            d = d*.55+(but+np.array([0, -.35, 0])*sur)*.45; d /= np.linalg.norm(d); q = p+d*st
            e = (q-C)/(rad+couche*min(1, (k+1)/3)); m = np.linalg.norm(e)
            if m < 1: q = C+(q-C)/m
            elif sur and k > 0: q = C+(q-C)*(1-.45*(1-1/m))   # la natte retombe sur la chevelure au lieu de faire une arche
            j = np.linalg.norm(crane-q, axis=1).argmin(); creux = .035+.02*min(k, 2)+couche*.25*min(k, 3)/3-(q-crane[j])@nc[j]
            if creux > 0 and np.linalg.norm(crane[j]-q) < .5: q = q+nc[j]*creux   # jamais sous la peau
            rn = np.array([.75, .72]); xz = np.array([q[0], q[2]-neck[2]])
            if q[1] < C[1]-.7:
                m = np.hypot(*(xz/rn))
                if m < 1: xz = xz/max(m, .01); q[0] = xz[0]; q[2] = xz[1]+neck[2]
            if q[2] > C[2]+.35 and q[1] < C[1]+.25 and abs(q[0]) < rad[0]*.98: q[0] += (sd*rad[0]-q[0])*.6   # le visage reste dégagé
            if q[1] < sh[1]+.35+.2*r.random() and abs(q[0]) > .5: break
            path.append(q); d = (q-p)/max(np.linalg.norm(q-p), 1e-6); p = q
        path = np.array(path); m = len(path)
        if m < 4: continue
        for i, q in enumerate(path):
            tg = path[min(i+1, m-1)]-path[max(i-1, 0)]; tg /= np.linalg.norm(tg); a = np.cross(tg, [.3, .1, 1]); a /= np.linalg.norm(a); b = np.cross(tg, a)
            w = .062*(1-.35*i/m)*(1.0 if i < m-1 else .35)
            for j in range(NS): t = 2*np.pi*j/(NS-1); V.append(q+w*(np.cos(t)*a+np.sin(t)*b)); U.append((j/(NS-1), i*.55))
            nw = np.clip((neck[1]+.9-q[1])/1.6, 0, .75); W.append((nw,)*NS)
        for i in range(m-1):
            for j in range(NS-1): a = base+i*NS+j; F.append([a, a+1, a+NS+1, a+NS])
        base += m*NS
    S = 256; y, x = np.mgrid[0:S, 0:S]/S; ph = (x*2) % 1; h = np.abs(np.sin(np.pi*(y*2+np.where((x*2) % 2 < 1, ph, 1-ph)*.9)))**.6; h *= .8+.2*np.sin(x*90+y*40)
    rgb = np.array(col)*(.25+1.25*h[..., None]); fa = OUT+f'{n}_nattes.jpg'; Image.fromarray((np.clip(rgb, 0, 1)*255).astype(np.uint8)).save(fa, quality=95); fb = OUT+f'{n}_nattes_n.png'; char.nrm(h, 5).save(fb)
    me = bpy.data.meshes.new(n+'_nattes'); me.from_pydata(B3(np.array(V)).tolist(), [], F); u = me.uv_layers.new(name='UVMap'); u.data.foreach_set('uv', np.array(U, np.float32)[np.array(F).ravel()].ravel()); me.polygons.foreach_set('use_smooth', [True]*len(F))
    me.materials.append(char.mat(n+'_nattes', fa, .5, fb, two=True, spec=.4)); me.update(); o = bpy.data.objects.new(me.name, me); bpy.context.collection.objects.link(o)
    ww = np.zeros((len(V), len(char.WN)), np.float32); nw = np.array(W).ravel(); ww[:, char.WN.index('head')] = 1-nw; ww[:, char.WN.index('spine_03')] = nw; char.bind(o, ww, arm); return o
