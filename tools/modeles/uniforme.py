"""Tenue fictive de la « Garde urbaine » de Ville Vivante : tissu, casquette, insigne, ceinturon, radio.
Formes, couleurs et insigne sont des créations du projet ; aucun service réel n'est représenté. Pas d'arme.
Repère de travail : décimètres, Y vers le haut, X vers la gauche du personnage, Z vers l'avant."""
import os
import bpy, bmesh, numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from PIL import Image, ImageDraw, ImageFont
import char, mh, plis
from char import OUT, TEX, B3, hexrgb

CHEMISE, EMPIECEMENT, PANTALON, SAFRAN, NOIR = '#416468', '#273f46', '#2b2f36', '#dc9a26', '#15171a'
TENUE = 'male_casualsuit03'
# Inter 4 ExtraBold, https://github.com/rsms/inter ; chemin modifiable selon la machine.
POLICE = os.environ.get('VV_POLICE', '/usr/share/fonts/opentype/inter/Inter-ExtraBold.otf')
rgb = lambda h: tuple(int(h[i:i+2], 16) for i in (1, 3, 5))


def ecrire(d, xy, texte, taille, fill):
    d.text(xy, texte, font=ImageFont.truetype(POLICE, taille), fill=fill, anchor='mm')


def embleme(dst, metal=False, S=512):
    """Écu : soleil levant sur trois vagues et une pirogue. Dessin original."""
    k = 3; T = S*k; fond, bord, eau = (rgb('#24464d'), rgb(SAFRAN), rgb('#8fc3c4')) if not metal else ((118, 82, 28), (226, 176, 84), (240, 200, 118))
    im = Image.new('RGB', (T, T), bord); d = ImageDraw.Draw(im); q = lambda *a: [v*T for v in a]
    d.polygon(q(.07, .06, .93, .06, .93, .56, .86, .72, .72, .86, .5, .95, .28, .86, .14, .72, .07, .56), fill=fond)
    for i in range(11):
        a = np.pi*(i+.5)/11; b = .055
        d.polygon(q(.5+.15*np.cos(a-b*2.2), .56-.15*np.sin(a-b*2.2), .5+.34*np.cos(a), .56-.34*np.sin(a), .5+.15*np.cos(a+b*2.2), .56-.15*np.sin(a+b*2.2)), fill=bord)
    d.pieslice(q(.37, .43, .63, .69), 180, 360, fill=bord)
    d.polygon(q(.24, .565, .76, .565, .68, .635, .32, .635), fill=eau)
    for j in range(3):
        x = np.linspace(.16+.05*j, .84-.05*j, 60); y = .70+.062*j+.014*np.sin(x*34+j)
        d.line([(a*T, b*T) for a, b in zip(x, y)], fill=eau, width=int(.022*T), joint='curve')
    ecrire(d, (T*.5, T*.125), 'GARDE URBAINE', int(T*.082), bord)
    im.resize((S, S), Image.LANCZOS).save(dst, quality=94); return dst


def etiquette(dst, texte, fond=NOIR, encre='#f1ead8', w=512, h=128):
    im = Image.new('RGB', (w, h), rgb(fond)); d = ImageDraw.Draw(im); d.rectangle((5, 5, w-6, h-6), outline=rgb(SAFRAN), width=5)
    t = 78
    while d.textlength(texte, font=ImageFont.truetype(POLICE, t)) > w*.86: t -= 2
    ecrire(d, (w/2, h/2), texte, t, rgb(encre)); im.save(dst, quality=94); return dst


def tissu(dst, macro, S=2048):
    """Peint l'uniforme d'après la position de chaque point du vêtement sur le corps."""
    m, a = mh.pack(f'proxies/outfit_{TENUE}.pack'); c = mh.body(mh.macro(*macro)); p, r, w = mh.fit(m, a, c); G = char.groups(); J = lambda k: c[G['joint-'+k]].mean(0)
    W = (char.WW[r]*np.abs(w)[..., None]).sum(1); W /= np.maximum(W.sum(1, keepdims=True), 1e-6)
    R = np.stack([W[:, [i for i, n in enumerate(char.WN) if n.startswith(v)]].sum(1) for v in (('spine', 'clavicle', 'neck', 'pelvis'), ('upperarm', 'lowerarm', 'hand'))], 1)
    uv = a['uvs'].reshape(-1, 2); fv = a['faceVerts']; fu = a['faceUVs']; tri = []; tuv = []; k = 0
    for n in map(int, a['faceSizes']):
        for i in range(1, n-1): tri.append([fv[k], fv[k+i], fv[k+i+1]]); tuv.append(uv[[fu[k], fu[k+i], fu[k+i+1]]])
        k += n
    P, w, m = plis.positions(p, R, np.array(tri), np.array(tuv), S)
    from cast import pantalon
    from scipy.ndimage import distance_transform_edt, gaussian_filter
    i = distance_transform_edt(~m, return_distances=False, return_indices=True); P = P[tuple(i)]; bras = w[tuple(i)][..., 1] > .5; bas = pantalon(TENUE, S)
    x, y, z = np.moveaxis(P, 2, 0); rng = np.random.default_rng(5); ep = J('l-shoulder')[1]; av = z > J('spine-2')[2] if 'joint-spine-2' in G else z > 0
    C = np.zeros((S, S, 3), np.float32); C[:] = hexrgb(CHEMISE)
    def teinte(k, col, a=1.): C[k] = C[k]*(1-a)+(hexrgb(col) if isinstance(col, str) else np.array(col))*a
    haut = ~bas; tronc = haut & ~bras; ligne = ep-.95+.10*np.abs(x)
    emp = haut & (y > ligne) & (~bras | (np.abs(x) < J('l-shoulder')[0]+.35)); teinte(emp, EMPIECEMENT)
    teinte(tronc & (np.abs(y-ligne) < .035), SAFRAN)
    # patte de boutonnage, boutons, poches de poitrine à rabat
    f = tronc & av; ombre = lambda k, v=.72: C.__setitem__(k, C[k]*v)
    ombre(f & (np.abs(np.abs(x)-.17) < .014)); ombre(f & (np.abs(x) < .012), .6)
    for q in np.arange(ligne.min()-3.6, ep+.2, .72):
        d = np.hypot(x, y-q); teinte(f & (d < .055), '#141a1c'); teinte(f & (d < .04), '#4c5a5c')
    py = ep-1.45
    for sx in (-1, 1):
        u = x*sx-.98; v = y-py; k = f & (np.abs(u) < .52) & (v < .02) & (v > -1.12); b = np.minimum(.52-np.abs(u), np.minimum(.02-v, v+1.12))
        ombre(k & (b < .018), .62); ombre(k & (np.abs(v+.34+.10*np.abs(u)) < .016), .55); ombre(k & (np.abs(v+.38+.10*np.abs(u)) < .03), .85); teinte(k & (np.hypot(u, v+.24) < .05), '#4c5a5c')
    # bas de manche et bande de pantalon
    wr = np.linalg.norm(P-J('l-hand')*np.where(x[..., None] > 0, 1, -1)**np.array([1, 0, 0]), axis=2); teinte(haut & bras & (wr < .95), EMPIECEMENT); teinte(haut & bras & (np.abs(wr-.97) < .03), SAFRAN)
    teinte(bas, PANTALON); hy, ky, ay = J('l-upper-leg'), J('l-knee'), J('l-ankle')
    cx = np.interp(y, [ay[1], ky[1], hy[1]], [ay[0], ky[0], hy[0]]); cz = np.interp(y, [ay[1], ky[1], hy[1]], [ay[2], ky[2], hy[2]])
    cote = bas & (np.abs(x) > cx) & (np.abs(z-cz) < .13); teinte(cote, SAFRAN, .92); ombre(bas & (np.abs(x) > cx) & (np.abs(np.abs(z-cz)-.15) < .014), .6)
    # inscription dans le dos
    T = Image.new('L', (1024, 200)); ecrire(ImageDraw.Draw(T), (512, 100), 'PATROUILLE', 150, 255); T = np.asarray(T)/255
    dos = tronc & ~av; u = ((-x)/2.7+.5)*1023; v = ((ep-1.62)-y)/.53*199; k = dos & (u >= 0) & (u < 1023) & (v >= 0) & (v < 199)
    al = T[v[k].astype(int), u[k].astype(int)][:, None]; C[k] = C[k]*(1-al)+np.array([.86, .84, .76])*al
    yy, xx = np.mgrid[0:S, 0:S]; serge = 1+.035*np.sin((xx+yy)*1.55); C *= (serge*(1+.03*gaussian_filter(rng.normal(0, 1, (S, S)), 1.2)*3))[..., None]
    Image.fromarray((np.clip(C, 0, 1)*255).astype(np.uint8)).save(dst, quality=94); return dst


def P_de(o): v = np.empty(len(o.data.vertices)*3, np.float32); o.data.vertices.foreach_get('co', v); v = v.reshape(-1, 3)*10; return np.stack([-v[:, 0], v[:, 2], v[:, 1]], 1)


class Surface:
    """Vêtement déjà posé : lancer de rayon et poids d'os au plus près."""
    def __init__(s, o):
        s.P = P_de(o); s.t = BVHTree.FromPolygons([Vector(p) for p in s.P.tolist()], [list(f.vertices) for f in o.data.polygons]); s.W = np.zeros((len(s.P), len(char.WN)), np.float32)
        nom = [char.WN.index(g.name) for g in o.vertex_groups]
        for v in o.data.vertices:
            for g in v.groups: s.W[v.index, nom[g.group]] = g.weight
    def tir(s, o, d, portee=3.):
        h = s.t.ray_cast(Vector(o), Vector(d).normalized(), portee); return None if h[0] is None else np.array(h[0])
    def poids(s, Q):
        return np.stack([s.W[np.linalg.norm(s.P-q, axis=1).argmin()] for q in Q])


def maille(nom, P, uv, m):
    from cast import grid
    return grid(nom, P, uv, m)


def rigide(P, os): W = np.zeros((len(P), len(char.WN)), np.float32); W[:, char.WN.index(os)] = 1; return W


def plaque(nom, S, arm, centre, n, haut, w, h, m, ep=.035, bombe=0., ecu=False, souple=False, N=17):
    """Pièce plaquée sur le vêtement ; bord rabattu vers le tissu pour lui donner une épaisseur."""
    n = np.array(n, float)/np.linalg.norm(n); haut = np.array(haut, float); haut -= n*haut.dot(n); haut /= np.linalg.norm(haut); dr = np.cross(haut, n); c0 = np.array(centre, float)
    P = np.zeros((N, N, 3)); uv = np.zeros((N, N, 2)); prof = 0.
    for i in range(N):
        for j in range(N):
            a = np.clip((i-1)/(N-3), 0, 1); b = np.clip((j-1)/(N-3), 0, 1)*2-1; l = 1. if not ecu or a < .5 else np.sqrt(max(1-((a-.5)/.5)**2, .0004))**.8
            q = c0+haut*h*(.5-a)+dr*w*.5*b*l; t = S.tir(q+n*1.2, -n, 2.4); pr = (t-c0).dot(n) if t is not None else prof; prof = pr
            bord = i in (0, N-1) or j in (0, N-1); P[i, j] = q+n*(pr+(-.02 if bord else ep+bombe*(1-b*b)*(1-(2*a-1)**2))); uv[i, j] = ((b*l+1)/2, 1-a)
    P = P[:, ::-1]; uv = uv[:, ::-1]   # face visible vers l'extérieur
    o = maille(nom, P, uv, m); Q = P.reshape(-1, 3); W = S.poids(Q) if souple else np.repeat(S.poids(c0[None]+n*prof), len(Q), 0); char.bind(o, W, arm); return o


def boite(nom, centre, n, dim, m, arm, W, arr=.04):
    """Étui à arêtes arrondies : dim = largeur, hauteur, épaisseur."""
    n = np.array([n[0], 0, n[2]])/np.hypot(n[0], n[2]); dr = np.cross([0, 1, 0], n); bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
    for v in bm.verts: q = v.co.copy(); v.co = Vector((q.x*dim[0], q.y*dim[1], q.z*dim[2]))
    bmesh.ops.bevel(bm, geom=bm.edges[:], offset=arr, segments=3, profile=.5, affect='EDGES')
    L = np.array([v.co[:] for v in bm.verts]); P = np.array(centre)+L[:, :1]*dr+L[:, 1:2]*np.array([0, 1, 0])+L[:, 2:]*n
    F = [[v.index for v in f.verts] for f in bm.faces]; bm.free(); me = bpy.data.meshes.new(nom); me.from_pydata(B3(P).tolist(), [], F); me.uv_layers.new(name='UVMap'); me.materials.append(m)
    # B3 inverse l'orientation : les normales sont recalculées vers l'extérieur
    b2 = bmesh.new(); b2.from_mesh(me); bmesh.ops.recalc_face_normals(b2, faces=b2.faces[:]); b2.to_mesh(me); b2.free(); me.polygons.foreach_set('use_smooth', [True]*len(me.polygons)); me.update()
    o = bpy.data.objects.new(nom, me); bpy.context.collection.objects.link(o); char.bind(o, np.repeat(W[None], len(P), 0), arm); return o


def tube(nom, pts, r, m, arm, W, k=9):
    pts = np.array(pts, float); P = np.zeros((len(pts), k, 3)); uv = np.zeros((len(pts), k, 2)); t = np.gradient(pts, axis=0); t /= np.linalg.norm(t, axis=1, keepdims=True); a = np.array([.31, .2, .93]); L = np.linspace(0, 2*np.pi, k)
    for i in range(len(pts)):
        u = np.cross(t[i], a); u /= np.linalg.norm(u); v = np.cross(t[i], u); P[i] = pts[i]+r*(np.cos(L)[:, None]*u+np.sin(L)[:, None]*v); uv[i] = np.stack([np.linspace(0, 1, k), np.full(k, i*.5)], 1)
    o = maille(nom, P, uv, m); char.bind(o, W if len(W) == P.shape[0]*k else np.repeat(W, k, 0), arm); return o


def casquette(n, c, arm, marge=.13):
    bd = c[:13380]; top = bd[:, 1].max(); h = bd[bd[:, 1] > top-1.25]; rx = np.abs(h[:, 0]).max()+marge; z0, z1 = h[:, 2].min(), h[:, 2].max(); cz = (z0+z1)/2; rz = (z1-z0)/2+marge
    nc = 121; th = np.linspace(-np.pi, np.pi, nc); y0 = top-.86; inc = .13*np.cos(th)   # légèrement relevée devant
    def tour(nom, prof, m, ru=1.):
        P = np.zeros((len(prof), nc, 3)); uv = np.zeros((len(prof), nc, 2))
        for i, (e, y, av) in enumerate(prof):
            k = 1+e if e > -.5 else 1+e; P[i] = np.stack([rx*k*np.sin(th), y0+y+inc+av*np.cos(th), cz+rz*k*np.cos(th)], 1); uv[i] = np.stack([th/(2*np.pi)*ru+.5, np.full(nc, i/(len(prof)-1))], 1)
        o = maille(nom, P, uv, m); char.bind(o, rigide(P.reshape(-1, 3), 'head'), arm); return o
    # frise tissée du bandeau
    F = Image.new('RGB', (2048, 128), rgb(PANTALON)); d = ImageDraw.Draw(F)
    for i in range(32):
        x = i*64; d.polygon([(x, 104), (x+32, 24), (x+64, 104), (x+50, 104), (x+32, 56), (x+14, 104)], fill=rgb(SAFRAN)); d.polygon([(x+24, 104), (x+32, 80), (x+40, 104)], fill=rgb('#8fc3c4'))
    d.rectangle((0, 0, 2048, 8), fill=rgb(SAFRAN)); d.rectangle((0, 119, 2048, 128), fill=rgb(SAFRAN)); fr = OUT+n+'_bandeau.jpg'; F.save(fr, quality=94)
    S = 512; y, x = np.mgrid[0:S, 0:S]; r = np.random.default_rng(8); tx = hexrgb(EMPIECEMENT)*(1+.07*np.sin((x+y)*1.6)+.05*r.normal(0, 1, (S, S)))[..., None]; ft = OUT+n+'_calotte.jpg'; Image.fromarray((np.clip(tx, 0, 1)*255).astype(np.uint8)).save(ft, quality=92)
    O = [tour(n+'_bandeau', [(-.03, .0, 0), (0, .0, 0), (.004, .20, 0), (.0, .40, 0)], char.mat(n+'_bandeau', fr, .8, two=True, spec=.3))]
    O.append(tour(n+'_calotte', [(-.005, .39, 0), (.03, .43, .01), (.10, .54, .05), (.165, .65, .10), (.19, .72, .13), (.18, .77, .14), (.12, .80, .14), (.0, .815, .13), (-.25, .90, .10), (-.55, .955, .05), (-.8, .975, .02), (-.999, .98, 0)], char.mat(n+'_calotte', ft, .85, two=True, spec=.25)))
    # visière vernie
    na = 41; a = np.linspace(-1.12, 1.12, na); prof = 9; P = np.zeros((prof*2, na, 3)); uv = np.zeros((prof*2, na, 2))
    for i in range(prof*2):
        s = i/(prof-1) if i < prof else (2*prof-1-i)/(prof-1); av = .68*s*np.cos(a/1.12*np.pi/2)**.65; ep = .0 if i < prof else -.035
        P[i] = np.stack([rx*1.005*np.sin(a)*(1+.05*s), y0+.03+.13*np.cos(a)-.36*s**1.25*np.cos(a/1.12*np.pi/2)**.5-.05*s*(a/1.12)**2+ep, cz+rz*1.005*np.cos(a)+av], 1); uv[i] = np.stack([a/2.24+.5, np.full(na, s)], 1)
    o = maille(n+'_visiere', P, uv, char.mat(n+'_visiere', tuple(hexrgb('#050608')), .16, two=True, spec=.6, coat=.6)); char.bind(o, rigide(P.reshape(-1, 3), 'head'), arm); O.append(o)
    b = np.linspace(-1.16, 1.16, 60); pts = np.stack([rx*1.02*np.sin(b), y0+.075+.13*np.cos(b), cz+rz*1.02*np.cos(b)], 1); O.append(tube(n+'_jugulaire', pts, .032, char.mat(n+'_cordon', tuple(hexrgb(SAFRAN)), .5, two=True), arm, rigide(pts, 'head')))
    return O


def chignon(n, c, arm):
    """Tresse enroulée sur la nuque, sous la casquette."""
    bd = c[:13380]; top = bd[:, 1].max(); y = top-1.42; q = bd[(np.abs(bd[:, 1]-y) < .12) & (np.abs(bd[:, 0]) < .3)]; z = q[:, 2].min(); t = np.linspace(0, 1, 150); a = t*2*np.pi*3.2; R = .43*(1-t*.80)
    pts = np.stack([R*np.cos(a), y+R*np.sin(a)*.9, z-.10-.27*t], 1); S = 256; yy, xx = np.mgrid[0:S, 0:S]/S; h = np.abs(np.sin(np.pi*(yy*3+np.abs((xx*2) % 1-.5)*2)))**.6; f = OUT+n+'_tresse.jpg'
    Image.fromarray((np.clip(np.array([.05, .038, .034])*(.3+1.2*h[..., None]), 0, 1)*255).astype(np.uint8)).save(f, quality=94)
    return [tube(n+'_chignon', pts, .125, char.mat(n+'_tresse', f, .5, two=True, spec=.4), arm, rigide(pts, 'head'), 11)]


def equiper(n, c, arm, ob, matricule):
    S = Surface(ob['outfit_'+TENUE]); G = char.groups(); J = lambda k: c[G['joint-'+k]].mean(0); ep, co = J('l-shoulder'), J('l-elbow'); O = casquette(n, c, arm)
    cuir = char.mat(n+'_cuir', (.004, .004, .005), .5, two=True, spec=.35); plast = char.mat(n+'_radio', (.012, .013, .014), .5, spec=.45)
    laiton = char.mat(n+'_laiton', embleme(OUT+n+'_insigne.jpg', True), .28); laiton.node_tree.nodes['Principled BSDF'].inputs['Metallic'].default_value = .85
    brode = char.mat(n+'_ecusson', embleme(OUT+n+'_ecusson.jpg'), .85, spec=.2); et = lambda k, t: char.mat(n+'_'+k, etiquette(OUT+n+f'_{k}.jpg', t), .55)
    # poitrine : insigne à gauche, matricule à droite
    av = lambda x, y: S.tir((x, y, 4), (0, 0, -1), 6)
    for nom, x, y, w, h, m, k in (('insigne', .98, ep[1]-1.10, .54, .62, laiton, True), ('matricule', -.98, ep[1]-1.28, .92, .21, et('matricule', matricule), False)):
        p = av(x, y); e = .06; nx = np.cross(av(x+e, y)-av(x-e, y), av(x, y+e)-av(x, y-e)); O.append(plaque(n+'_'+nom, S, arm, p, nx, (0, 1, 0), w, h, m, .035, .05 if k else .01, ecu=k))
    # insigne de casquette
    cal = Surface(next(o for o in O if o.name.endswith('_calotte'))); top = c[:13380, 1].max(); p = cal.tir((0, top-.10, 4), (0, 0, -1), 6)
    O.append(plaque(n+'_cocarde', cal, arm, p, (0, -.25, 1), (0, 1, .2), .34, .38, laiton, .03, .03, ecu=True))
    for sx, sd in ((1, 'l'), (-1, 'r')):
        a, b = J(sd+'-shoulder'), J(sd+'-elbow'); ax = (b-a)/np.linalg.norm(b-a); dh = np.array([sx, 0, 0])-ax*ax[0]*sx; dh /= np.linalg.norm(dh); q = a+ax*.95
        O.append(plaque(n+'_ecusson_'+sd, S, arm, S.tir(q+dh*3, -dh, 4), dh, -ax, .62, .70, brode, .02, 0, ecu=True, souple=True))
        # patte d'épaule et ses deux chevrons
        f = Image.new('RGB', (128, 256), rgb(NOIR)); d = ImageDraw.Draw(f); d.rectangle((3, 3, 124, 252), outline=rgb('#3a4245'), width=3)
        for k in (70, 110): d.line([(20, k+28), (64, k), (108, k+28)], fill=rgb(SAFRAN), width=14, joint='curve')
        d.ellipse((52, 200, 76, 224), fill=rgb(SAFRAN)); fp = OUT+n+'_patte.jpg'; f.save(fp, quality=94)
        mx = a[0]*.80; t = S.tir((mx, a[1]+3, a[2]), (0, -1, 0), 4); e = .12; g = S.tir((mx+e, a[1]+3, a[2]), (0, -1, 0), 4)-S.tir((mx-e, a[1]+3, a[2]), (0, -1, 0), 4); g /= np.linalg.norm(g); nn = np.cross([0, 0, 1], g); nn *= np.sign(nn[1])
        O.append(plaque(n+'_patte_'+sd, S, arm, t, nn, -g*sx, .46, .98, char.mat(n+'_patte', fp, .7), .035, .0, souple=True))
    # ceinturon tendu autour de la taille
    yb = J('pelvis')[1]+.62; nc = 97; th = np.linspace(0, 2*np.pi, nc); ctr = np.array([0, yb, J('pelvis')[2]]); R = np.zeros(nc)
    for j, t in enumerate(th):
        d = np.array([np.sin(t), 0, np.cos(t)])
        for dy in (-.24, 0, .24):
            o = ctr+[0, dy, 0]; r = 0.
            for _ in range(6):
                h = S.tir(o+d*(r+.01), d, 2.4-r) if r < 2.3 else None
                if h is None: break
                r = np.linalg.norm(h-o)
            R[j] = max(R[j], r)
    X = np.stack([R*np.sin(th), R*np.cos(th)], 1); s = X@np.stack([np.sin(th), np.cos(th)]); R2 = np.array([min((s[:, k].max()/max(np.cos(th[k]-t), 1e-6) for k in range(nc) if np.cos(th[k]-t) > .2)) for t in th])+.035
    pr = [(-.03, -.25), (.05, -.25), (.06, -.2), (.06, .2), (.05, .25), (-.03, .25)]; P = np.stack([np.stack([(R2+e)*np.sin(th), np.full(nc, yb+y), ctr[2]+(R2+e)*np.cos(th)], 1) for e, y in pr]); uv = np.zeros((len(pr), nc, 2))
    o = maille(n+'_ceinturon', P, uv, cuir); w1 = S.poids(P[2]); bl = np.zeros_like(w1); 
    for k in ('pelvis', 'spine_01', 'spine_02'): bl[:, char.WN.index(k)] = w1[:, char.WN.index(k)]
    W1 = bl.mean(0); W1 /= W1.sum(); char.bind(o, np.repeat(W1[None], P.shape[0]*nc, 0), arm); O.append(o)
    def sur(deg, e): t = np.radians(deg); r = np.interp(t % (2*np.pi), th, R2)+e; d = np.array([np.sin(t), 0, np.cos(t)]); return ctr+d*r, d
    p, d = sur(0, .10); O.append(boite(n+'_boucle', p, d, (.62, .50, .10), laiton_uni(n), arm, W1, .03))
    p, d = sur(48, .16); O.append(boite(n+'_etui_gauche', p-[0, .06, 0], d, (.62, .66, .24), cuir, arm, W1, .07))
    p, d = sur(-48, .15); O.append(boite(n+'_etui_droit', p-[0, .04, 0], d, (.50, .60, .22), cuir, arm, W1, .07))
    p, d = sur(-118, .20); O.append(boite(n+'_radio', p-[0, .10, 0], d, (.58, 1.15, .32), plast, arm, W1, .06)); ra = p+[0, .47, 0]
    O.append(tube(n+'_antenne', [ra+[0, y, 0] for y in np.linspace(0, .9, 6)], .04, plast, arm, np.repeat(W1[None], 6, 0)))
    p, d = sur(118, .16); O.append(tube(n+'_lampe', [p+[0, y, 0] for y in (.42, .41, .2, .19, -.9)], .10, plast, arm, np.repeat(W1[None], 5, 0), 13))
    # micro d'épaule et son cordon spiralé
    p = av(-1.15, ep[1]-.55); Wm = S.poids(p[None])[0]; O.append(boite(n+'_micro', p+[0, 0, .10], (0, 0, 1), (.36, .50, .20), plast, arm, Wm, .05))
    return O


def laiton_uni(n):
    m = char.mat(n+'_boucle', tuple(hexrgb('#c79a4a')), .3); m.node_tree.nodes['Principled BSDF'].inputs['Metallic'].default_value = .85; return m
