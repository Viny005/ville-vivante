"""Vêtements portés à Douala : tissus peints d'après la position sur le corps, pagnes, sandales, casquette, tablier, sac.
Motifs, écritures et coupes sont des créations du projet ; aucune marque, aucun écusson et aucun pagne du commerce n'est copié.
Repère de travail : décimètres, Y vers le haut, X vers la gauche du personnage, Z vers l'avant."""
import os
import bpy, bmesh, numpy as np
from mathutils import Vector
from PIL import Image, ImageDraw, ImageFont, ImageFilter
from scipy.ndimage import distance_transform_edt, gaussian_filter, map_coordinates
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
import char, mh, plis, uniforme
from char import OUT, TEX, B3, hexrgb
from uniforme import maille, rigide, tube, POLICE

I = char.WN.index


# --- Pagnes imprimés -------------------------------------------------------------------------

def _case(x, y, n, quinconce=True):
    v = y*n; r = np.floor(v); u = x*n+(.5*(r % 2) if quinconce else 0); return (u % 1)-.5, (v % 1)-.5, np.floor(u), r


def _soleil(x, y):
    u, v, _, _ = _case(x, y, 4); R = np.hypot(u, v); T = np.arctan2(v, u); a = np.zeros_like(R, int)
    a[R < .40+.05*np.cos(16*T)] = 1; a[R < .30] = 0; a[R < .26*(.75+.25*np.cos(8*T))] = 2; a[R < .09] = 3; a[np.hypot(((u+.5) % 1)-.5, abs(v)-.5) < .05] = 3; return a


def _feuilles(x, y):
    u, v, i, j = _case(x, y, 5); s = np.where((i+j) % 2 > 0, 1, -1); p, q = (u*.8+v*.6*s), (-u*.6*s+v*.8); a = np.zeros_like(u, int)
    l = .17*np.sqrt(np.clip(1-(p/.44)**2, 0, 1))*(1+.35*p); a[abs(q) < l] = 1; a[(abs(q) < l*.80) & (np.abs(np.sin((p*1.1+abs(q))*34)) < .75)] = 2; a[(abs(q) < .012) & (abs(p) < .46)] = 1
    a[np.hypot(((u+.5) % 1)-.5, ((v+.5) % 1)-.5) < .075] = 3; return a


def _disques(x, y):
    u, v, i, j = _case(x, y, 3); R = np.hypot(u, v); T = np.arctan2(v, u); a = np.zeros_like(u, int)
    a[R < .46] = 1; a[R < .42] = 0; a[(R < .39) & (np.sin(T*20+R*30) > -.1)] = 2; a[R < .25] = 3; a[R < .19] = 1; a[(R < .15) & (np.sin(R*110) > 0)] = 0; return a


def _ecailles(x, y):
    a = np.zeros_like(x, int); fait = np.zeros_like(x, bool); n = 6
    for k in range(3):                    # chaque rangée recouvre la suivante
        v = y*n+k; r = np.floor(v); f = v-r; u = ((x*n/1+.5*((r-k) % 2)) % 1)-.5; R = np.hypot(u, f-1+k*1.)
        m = (R < .60) & ~fait; b = np.zeros_like(a); b[R < .60] = 1; b[R < .53] = 2; b[R < .38] = 0; b[R < .30] = 3; b[R < .14] = 1; a[m] = b[m]; fait |= m
    return a


def _losanges(x, y):
    u, v, i, j = _case(x, y, 4, False); d = abs(u)+abs(v); a = np.where((i+j) % 2 > 0, 0, 2); a[abs(d-.40) < .035] = 1; a[d < .28] = 3; a[d < .20] = 1; a[(abs(u) < .025) & (d < .2)] = 0
    a[np.hypot(abs(u)-.42, abs(v)-.42) < .05] = 1; return a


def _vagues(x, y):
    t = (y*5+.22*np.sin(2*np.pi*x*3)) % 1; a = np.zeros_like(x, int); a[t < .36] = 1; a[(t > .12) & (t < .24)] = 2; a[(t > .52) & (t < .58)] = 3
    k = (x*18) % 1; a[(abs(t-.76) < .07) & (np.hypot((k-.5)*.28, t-.76) < .065)] = 1; return a


def _branches(x, y):
    a = np.zeros_like(x, int)
    for k, dx in ((1, 0.), (2, .5)):
        c = .5+.16*np.sin(2*np.pi*(y+dx)); u = ((x*2+dx-c+.5) % 1)-.5; a[abs(u) < .018] = 1
        p = (y*12) % 1-.5; s = np.where(np.floor(y*12) % 2 > 0, 1, -1); w = u*s; f = np.hypot((w-.17)/.155, (p-.9*(w-.1))/.34); a[(f < 1) & (w > 0)] = k; a[(f < .55) & (w > 0)] = 3 if k == 1 else 1
    return a


def _pois(x, y):
    u, v, i, j = _case(x, y, 9); R = np.hypot(u, v); a = np.zeros_like(x, int); a[R < .22] = 1; a[(R < .22) & ((i+j*2) % 5 == 0)] = 2; return a


MOTIFS = {'soleil': _soleil, 'feuilles': _feuilles, 'disques': _disques, 'ecailles': _ecailles, 'losanges': _losanges, 'vagues': _vagues, 'branches': _branches, 'pois': _pois}


def pagne(motif, couleurs, S=1024, graine=1, craquele=True):
    """Carreau répétable d'un imprimé original : fond, puis trois encres, contour clair et veines de cire."""
    y, x = np.mgrid[0:S*2, 0:S*2]/(S*2.); a = MOTIFS[motif](x, y); C = np.array([hexrgb(c) for c in couleurs]); img = C[np.minimum(a, len(C)-1)]
    bord = (a != np.roll(a, 3, 0)) | (a != np.roll(a, 3, 1)); r = np.random.default_rng(graine)
    if craquele: img[bord] = img[bord]*.45+np.array([.93, .88, .76])*.55
    im = Image.fromarray((np.clip(img, 0, 1)*255).astype(np.uint8)).resize((S, S), Image.LANCZOS); img = np.asarray(im)/255.
    if craquele:
        b = gaussian_filter(r.random((S, S)), 5, mode='wrap'); b = abs(b-b.mean())/b.std(); img[b < .035] = img[b < .035]*.55+.30
    return np.clip(img*(.95+.05*r.random((S, S, 1))), 0, 1)


def ecrire_tissu(nom, img, k=1):
    f = OUT+nom+'.jpg'; im = Image.fromarray((np.tile(img, (k, k, 1))*255).astype(np.uint8)); im.save(f, quality=93); return f


# --- Peindre un habit ----------------------------------------------------------------------------

def bas_de(a, p, y0):
    """Sommets du pantalon ou de la jupe : pièces séparées du haut, dont le milieu est sous la taille."""
    fs = a['faceSizes'].astype(int); fv = a['faceVerts'].astype(int); n = len(p); k = np.repeat(np.concatenate([[0], np.cumsum(fs)[:-1]]), fs); pr = fv[k]
    _, lab = connected_components(coo_matrix((np.ones(len(fv)), (pr, fv)), (n, n)), directed=False); m = np.bincount(lab, p[:, 1])/np.bincount(lab); return m[lab] < y0


class Toile:
    """Texture d'un habit : pour chaque point, sa place sur le corps. Les tracés suivent donc le corps, pas le patron."""
    def __init__(s, piece, d, S=2048):
        piece = piece.replace('outfit_', ''); s.S = S; H = 1024; m, a = mh.pack(f'proxies/outfit_{piece}.pack'); w = mh.macro(*d['macro']); w.update(d['cibles']); c = mh.body(w); p, r, ww = mh.fit(m, a, c); G = char.groups(); s.J = J = lambda k: c[G['joint-'+k]].mean(0)
        W = (char.WW[r]*np.abs(ww)[..., None]).sum(1); W /= np.maximum(W.sum(1, keepdims=True), 1e-6); som = lambda v: W[:, [i for i, n in enumerate(char.WN) if n.startswith(v)]].sum(1)
        R = np.stack([som(('upperarm', 'lowerarm', 'hand')), bas_de(a, p, J('pelvis')[1]).astype(float)], 1); uv = a['uvs'].reshape(-1, 2); fv, fu = a['faceVerts'], a['faceUVs']; tri = []; tuv = []; k = 0
        for n in map(int, a['faceSizes']):
            for i in range(1, n-1): tri.append([fv[k], fv[k+i], fv[k+i+1]]); tuv.append(uv[[fu[k], fu[k+i], fu[k+i+1]]])
            k += n
        P, w, m = plis.positions(p, R, np.array(tri), np.array(tuv), H); i = tuple(distance_transform_edt(~m, return_distances=False, return_indices=True)); P, w = P[i], w[i]
        gr = lambda A, o=1: np.asarray(Image.fromarray(A.astype(np.float32)).resize((S, S), Image.BILINEAR if o else Image.NEAREST))
        s.x, s.y, s.z = (gr(P[..., k]) for k in range(3)); s.bras = gr(w[..., 0]) > .3; s.bas = gr(w[..., 1], 0) > .5; s.bas |= ~s.bras & (s.y < J('l-knee')[1]) & s.bas.any(); s.haut = ~s.bas; s.tronc = s.haut & ~s.bras; s.ep = J('l-shoulder')[1]; s.zm = c[:13380][abs(c[:13380, 1]-(s.ep-1)) < .3][:, 2].mean(); s.av = s.z > s.zm
        f = TEX+f'outfit_{piece}'; f = next(q for q in (f+'_solid.jpg', f+'_solid.png', f+'.jpg', f+'.png') if os.path.exists(q)); l = np.asarray(Image.open(f).convert('L').resize((S, S), Image.LANCZOS)).astype(np.float32)/255
        o = TEX+f'outfit_{piece}'; s.brut = np.asarray(Image.open(next(q for q in (o+'.jpg', o+'.png') if os.path.exists(q))).convert('RGB').resize((S, S), Image.LANCZOS)).astype(np.float32)/255
        s.ombre = np.ones((S, S), np.float32)
        for k in (s.haut, s.bas):
            if k.any(): s.ombre[k] = np.clip(l[k]/max(np.median(l[k]), .02), .55, 1.18)**.8
        s.C = np.ones((S, S, 3), np.float32)*.8; s.r = np.random.default_rng(4)
        # distance le long du bras, depuis l'épaule, et tour du corps en décimètres
        q = np.stack([np.abs(s.x), s.y, s.z], -1); e, h = J('l-shoulder'), J('l-hand'); ax = (h-e)/np.linalg.norm(h-e); s.long = (q-e)@ax; s.bras &= s.long > .30; s.tronc = s.haut & ~s.bras; n2 = np.cross(ax, [0, 0, 1]); n2 /= np.linalg.norm(n2); s.rond = np.arctan2((q-e)@np.cross(n2, ax), (q-e)@n2)*.55; d = s.z-s.zm; s.tour = np.arctan2(s.x, np.where(d >= 0, 1, -1)*np.maximum(np.abs(d), np.clip((s.y-(s.ep-1.6))/1.2, 0, 1)*1.25))*1.45      # couture d'épaule entre devant et dos

    def teindre(s, k, col, a=1.):
        col = hexrgb(col) if isinstance(col, str) else np.asarray(col); s.C[k] = s.C[k]*(1-a)+(col[k] if col.ndim == 3 else col)*a; return s
    def assombrir(s, k, v=.7): s.C[k] *= v; return s
    def coord(s, bras=True):
        """Droit fil du tissu : à plat sur le tronc, le long du bras sur les manches."""
        u = np.where(s.bras & bras, s.rond, s.tour); v = np.where(s.bras & bras, s.long, s.y); return u, v
    def imprimer(s, k, tuile, taille=2.6, bras=True):
        u, v = s.coord(bras); n = tuile.shape[0]; A = np.stack([map_coordinates(tuile[..., i], [(-v/taille % 1)*n, (u/taille % 1)*n], order=1, mode='grid-wrap') for i in range(3)], -1); return s.teindre(k, A)
    def rayer(s, k, col, pas=.5, part=.4, vertical=False, a=1.):
        u, v = s.coord(); return s.teindre(k & ((((u if vertical else v)/pas) % 1) < part), col, a)
    def carreaux(s, k, cols, pas=.75):
        s.teindre(k, cols[0]); u, v = s.coord()
        for t in (u, v):
            f = (t/pas) % 1; s.teindre(k & (f < .34), cols[1], .5); s.teindre(k & (abs(f-.62) < .045), cols[2], .75)
        return s
    def chemise(s, boutons='#d9d4c8', poche=True, k=1.):
        """Patte de boutonnage, boutons, poche de poitrine et couture d'épaule."""
        f = s.tronc & s.av; s.assombrir(f & (abs(abs(s.x)-.16) < .014), .78); s.assombrir(f & (abs(s.x-.16) < .012), .7)
        for q in np.arange(s.ep-4.6, s.ep+.3, .85):
            e = np.hypot(s.x, s.y-q); s.teindre(f & (e < .058), '#2a2826', .6); s.teindre(f & (e < .046), boutons)
        if poche:
            u, v = s.x-.92, s.y-(s.ep-1.35); q = f & (abs(u) < .48) & (v < .0) & (v > -1.05); b = np.minimum(.48-abs(u), np.minimum(-v, v+1.05)); s.assombrir(q & (b < .02), .6); s.assombrir(q & (abs(v+.18) < .012), .7)
        return s
    def texte(s, mots, y, col, dos=False, large=3.2, a=.92):
        T = Image.new('L', (1200, 400)); d = ImageDraw.Draw(T); t = 330
        while d.textlength(mots, font=ImageFont.truetype(POLICE, t)) > 1130: t -= 6
        d.text((600, 200), mots, font=ImageFont.truetype(POLICE, t), fill=255, anchor='mm'); return s.image(np.asarray(T)/255., y, large/3., col, dos, large, a)
    def image(s, T, y, h, col, dos=False, large=3.2, a=.92):
        """Sérigraphie, un peu usée par les lavages."""
        n, m = T.shape; k = s.tronc & (~s.av if dos else s.av); u = ((-s.x if dos else s.x)/large+.5)*(m-1); v = ((s.ep-y)-s.y)/h*(n-1); k = k & (u >= 0) & (u < m-1) & (v >= 0) & (v < n-1)
        use = np.clip(1.15-.5*(gaussian_filter(s.r.random((s.S, s.S)), 2)*2.0), 0, 1)[k]; al = (map_coordinates(T, [v[k], u[k]], order=1)*use*a)[:, None]; s.C[k] = s.C[k]*(1-al)+hexrgb(col)*al; return s
    def col_et_poignets(s, col, l=.16, manche=None):
        u = s.y-s.ep; R = np.hypot(s.x, s.z-s.zm); s.teindre(s.tronc & (u > .50) & (R < .62+l), col)
        if manche: s.teindre(s.bras & (s.long > manche-l) & (s.long < manche+.4), col)
        return s
    def jean(s, k, ton='#3d5674', use=.35, dechire=False):
        """Toile de jean : cuisses et genoux délavés, coutures, sans les trous de la photo d'origine."""
        l = s.brut.mean(2); l = np.clip(l/max(np.median(l[k]), .02), .6, 1.35); y1, y0 = s.J('l-upper-leg')[1], s.J('l-ankle')[1]; g = np.exp(-((s.y-(y1-1.6))/1.9)**2)+.6*np.exp(-((s.y-s.J('l-knee')[1])/.7)**2); g = g*np.clip((s.z-s.zm)/.7+.45, 0, 1)
        l[s.y < y0+1.6] = np.clip(l[s.y < y0+1.6], .8, 1.05); c = hexrgb(ton)*l[..., None]; f = np.clip(g*use*1.1, 0, .75)[..., None]; c = c*(1-f)+hexrgb('#a3b3c2')*l[..., None]*f; return s.teindre(k, c*(1+.05*s.r.normal(0, 1, (s.S, s.S, 1))))
    def salir(s, k, col='#1d1a17', n=26, a=.45, graine=3):
        b = gaussian_filter(np.random.default_rng(graine).random((s.S, s.S)), 26); b = (b-b.mean())/b.std(); f = gaussian_filter(s.r.random((s.S, s.S)), 3); f = (np.clip((b-.8+(f-f.mean())/f.std()*.25)/1.2, 0, 1)*a)[k][:, None]; s.C[k] = s.C[k]*(1-f)+hexrgb(col)*f; return s
    def ecrire(s, nom, grain=.018):
        A = s.C*s.ombre[..., None]*(1+grain*s.r.normal(0, 1, (s.S, s.S, 1))); f = OUT+nom+'.jpg'; Image.fromarray((np.clip(A, 0, 1)*255).astype(np.uint8)).save(f, quality=94); return f


# --- Couper une pièce : manches courtes, short, haut seul ---------------------------------------------

def couper(piece, p, a, c, sans_bas=False, genou=None, manche=None, ceinture=None, cheville=None):
    """Sommets gardés et sommets déplacés, pour un ourlet net à la hauteur voulue."""
    G = char.groups(); J = lambda k: c[G['joint-'+k]].mean(0); p = p.copy(); bas = bas_de(a, p, J('pelvis')[1]); garde = np.ones(len(p), bool)
    if sans_bas: garde &= ~bas
    fv = a['faceVerts'].astype(int); fs = a['faceSizes'].astype(int); face = np.repeat(np.arange(len(fs)), fs)
    def ourlet(t, zone, sens):
        """t : abscisse le long de la direction `sens` ; on garde t < 0. Les sommets juste après sont ramenés sur la coupe."""
        dehors = zone & (t > 0); entame = np.zeros(len(fs), bool); entame[face[(zone & (t <= 0))[fv]]] = True; bord = np.zeros(len(p), bool); bord[fv[entame[face]]] = True; bord &= dehors
        d = sens*np.where((np.arange(3) == 0) & (p0[:, :1] < 0), -1, 1); p[bord] = (p0-d*t[:, None])[bord]; garde[dehors & ~bord] = False
    p0 = p.copy()
    if ceinture is not None:                # le tissu se resserre sous la ceinture
        z = abs(p0[:, 0]) < J('l-elbow')[0]; q = z & (abs(p0[:, 1]-ceinture) < .5); m = p0[q].mean(0); f = 1-.24*np.clip((ceinture+.42-p0[:, 1])/.36, 0, 1)*z; p0[:, 0] *= f; p0[:, 2] = m[2]+(p0[:, 2]-m[2])*f; p[:] = p0
    if ceinture is not None: ourlet(ceinture-p0[:, 1], abs(p0[:, 0]) < J('l-elbow')[0], np.array([0, -1., 0]))      # le haut est rentré dans la jupe
    if cheville is not None: ourlet(p0[:, 1]-J('l-ankle')[1]-cheville, np.ones(len(p), bool), np.array([0, 1., 0]))
    if genou is not None: ourlet(genou-p0[:, 1], bas & (p0[:, 1] < J('pelvis')[1]), np.array([0, -1., 0]))
    if manche is not None:
        e, h = J('l-shoulder'), J('l-hand'); ax = (h-e)/np.linalg.norm(h-e); q = np.stack([abs(p0[:, 0]), p0[:, 1], p0[:, 2]], 1); long = (q-e)@ax
        ourlet(long-manche, ~bas & (abs(p0[:, 0]) > e[0]*.9) & ((np.linalg.norm(q-e-long[:, None]*ax, axis=1) < 1.3) | (abs(p0[:, 0]) > e[0]*1.35)), ax)
    return garde, p


def peau_visible(c, genou=None, manche=None, jambes=False, pieds=False, cheville=None):
    """Peau à rendre sous un habit coupé, un peu plus haut que l'ourlet."""
    G = char.groups(); J = lambda k: c[G['joint-'+k]].mean(0); b = c[:13380]; k = np.zeros(len(b), bool); jambe = (abs(b[:, 0]) < J('l-upper-leg')[0]*3) & (b[:, 1] < J('l-upper-leg')[1])
    if genou is not None: k |= jambe & (b[:, 1] < genou+.12)
    if jambes: k |= jambe
    if cheville is not None: k |= jambe & (b[:, 1] > J('l-ankle')[1]+cheville-.35)
    if pieds: k |= b[:, 1] < J('l-ankle')[1]+1.2
    if manche is not None:
        e, h = J('l-shoulder'), J('l-hand'); ax = (h-e)/np.linalg.norm(h-e); q = np.stack([abs(b[:, 0]), b[:, 1], b[:, 2]], 1); l = (q-e)@ax; k |= (l > manche-.12) & (np.linalg.norm(q-e-l[:, None]*ax, axis=1) < 1.6) & (abs(b[:, 0]) > e[0])
    return k


def hauteurs(c, q):
    """Taille et ourlet d'une jupe, en décimètres : ourlet donné depuis le genou ou depuis la cheville."""
    G = char.groups(); J = lambda k: c[G['joint-'+k]].mean(0)[1]; return J('pelvis')+.75, J('l-knee')+q['genou'] if 'genou' in q else J('l-ankle')+q['bas']


def encolure(c):
    """Haut du dos et du cou, visibles dans l'encolure ronde des robes."""
    ep = c[char.groups()['joint-l-shoulder']].mean(0); b = c[:13380]; return (b[:, 1] > ep[1]+.30) & (abs(b[:, 0]) < ep[0]*.62)


def cache(c, jupe=None, foulard=False):
    """Peau couverte par une jupe (haut, bas) ou un foulard : retirée pour ne jamais traverser le tissu."""
    G = char.groups(); b = c[:13380]; k = np.zeros(len(b), bool); bras = char.WW[:13380][:, [i for i, n in enumerate(char.WN) if n.startswith(('upperarm', 'lowerarm', 'hand', 'index', 'middle', 'ring', 'pinky', 'thumb'))]].sum(1) > .2
    if jupe: k |= ~bras & (b[:, 1] < jupe[0]-.2) & (b[:, 1] > jupe[1]+1.3)
    if foulard:
        top = b[:, 1].max(); h = b[b[:, 1] > top-1.35]; cz = (h[:, 2].min()+h[:, 2].max())/2; co = np.cos(np.arctan2(b[:, 0], b[:, 2]-cz)); k |= b[:, 1] > top-1.0+.42*co-.26*(1-co)+.16
    return k


# --- Pièces cousues par le projet ------------------------------------------------------------------------

def tomber(n, nom, c, arm, m, haut, bas, serre=.07, ampleur=.35, plis_=.05, nplis=11, arc=None, rabat=True, ecart=0., rep=3., lignes=40, corps=None):
    """Tissu qui tombe de la taille : pagne noué, jupe droite, jupe plissée ou tablier (arc en radians, centré devant)."""
    G = char.groups(); J = lambda k: c[G['joint-'+k]].mean(0); bd = c[:13380] if corps is None else corps; nc = 145 if arc is None else 61; th = np.linspace(0, 2*np.pi, nc) if arc is None else np.linspace(-arc, arc, nc)
    P = np.zeros((lignes, nc, 3)); uv = np.zeros((lignes, nc, 2)); WS = np.zeros((lignes, nc, len(char.WN)), np.float32); lim = J('l-shoulder')[0]*1.02; pr = None; H = haut-bas; hip = J('l-upper-leg')[1]; knee = J('l-knee')[1]
    for i in range(lignes):
        t = i/(lignes-1); y = haut-H*t; b = bd[(abs(bd[:, 1]-y) < .30) & (abs(bd[:, 0]) < lim*(1.05+.3*min(1, t*2)))]; rx = np.abs(b[:, 0]).max(); z0, z1 = b[:, 2].min(), b[:, 2].max(); cz = (z0+z1)/2; rz = (z1-z0)/2
        if pr is None: pr = [rx, rz, cz]
        rx, rz = max(rx, pr[0]*.985), max(rz, pr[1]*.985); cz = cz*.3+pr[2]*.7; pr = [rx, rz, cz]; e = serre+ecart+ampleur*t**1.1
        f = plis_*(.25+t)*(np.sin(th*nplis+np.sin(th*3)*1.2)*.6+.4*np.sin(th*nplis*1.7+1+t*2))
        if rabat:       # le pan de dessus se superpose devant, sur la jambe droite, et tire depuis le noeud
            q = ((th-np.radians(332)+np.pi) % (2*np.pi))-np.pi; f = f+.075*(1/(1+np.exp(-q*26)))*np.exp(-np.clip(q, 0, None)*1.3)+.045*np.exp(-((q-.55+t*.75)/.12)**2)*(1-t*.6)+.04*np.exp(-((q-.95+t*.95)/.12)**2)*(1-t)
        P[i] = np.stack([(rx+e+f)*np.sin(th), np.full(nc, y)+(.10*np.sin(th*2+1)*t if rabat else 0), cz+(rz+e*.9+f)*np.cos(th)], 1)
        uv[i] = np.stack([th/(2*np.pi)*rep, np.full(nc, -H*t/10.*rep*1.15)], 1); cote = np.clip(np.sin(th)*.7+.5, 0, 1); up = np.clip((y-hip)/2.4, 0, 1)*.6; lo = np.clip((hip+.3-y)/3.2, 0, 1); kn = np.clip((knee+.6-y)/3, 0, .55)
        WS[i, :, I('spine_01')] = up; pe = (1-up)*(1-.8*lo); WS[i, :, I('pelvis')] = pe; r = (1-up)-pe
        for sd, s in (('l', cote), ('r', 1-cote)): WS[i, :, I('thigh_'+sd)] = r*s*(1-kn); WS[i, :, I('calf_'+sd)] = r*s*kn
    o = maille(n+'_'+nom, P, uv, m); char.bind(o, WS.reshape(-1, len(char.WN)), arm); return o


def noeud(n, c, arm, m, haut, corps):
    """Bourrelet de tissu roulé et petit noeud sur la hanche."""
    G = char.groups(); y = haut-.05; b = corps; b = b[(abs(b[:, 1]-y) < .25) & (abs(b[:, 0]) < c[G['joint-l-shoulder']].mean(0)[0])]; rx = np.abs(b[:, 0]).max(); z0, z1 = b[:, 2].min(), b[:, 2].max(); cz = (z0+z1)/2; rz = (z1-z0)/2; t = np.linspace(0, 2*np.pi, 73)
    W = rigide(np.zeros((73, 3)), 'pelvis')*.4+rigide(np.zeros((73, 3)), 'spine_01')*.6; pts = np.stack([(rx+.09)*np.sin(t), y+.03*np.sin(t*2), cz+(rz+.09)*np.cos(t)], 1); O = [tube(n+'_pagne_ourlet', pts, .075, m, arm, W)]
    a = np.radians(332); q = np.array([(rx+.16)*np.sin(a), y, cz+(rz+.16)*np.cos(a)]); s = np.linspace(0, 1, 9); O.append(tube(n+'_pagne_noeud', np.stack([q[0]-.05-.12*s, q[1]+.02-.62*s**1.3, q[2]+.07*np.sin(s*3)+.02], 1), .085, m, arm, np.repeat(W[:1], 9, 0))); return O


def foulard(n, c, arm, m, forme='noue'):
    """Foulard de tête : noué derrière et plat, ou haut et drapé."""
    G = char.groups(); bd = c[:13380]; top = bd[:, 1].max(); h = bd[bd[:, 1] > top-1.35]; rx = np.abs(h[:, 0]).max(); z0, z1 = h[:, 2].min(), h[:, 2].max(); cz = (z0+z1)/2; rz = (z1-z0)/2; nr, nc = 30, 97; th = np.linspace(0, 2*np.pi, nc); cy = top-.95; hh = .34 if forme == 'noue' else .75
    P = np.zeros((nr, nc, 3)); uv = np.zeros((nr, nc, 2))
    for i in range(nr):
        f = i/(nr-1); ph = np.pi*.5*(1-f); yy = cy+(top-cy+hh)*np.sin(ph)-.05*f**3+.42*np.cos(th)*f**2-.26*f**4*(1-np.cos(th)); k = np.cos(ph)**(.8 if forme == 'noue' else .55)*(1-.10*f**5*(1-.6*np.cos(th))); d = .09*(1-.5*f**6)+(.03 if forme == 'noue' else .07)*(1-.6*f**6)*np.sin(9*yy+3.2*np.cos(th)+1.2*np.sin(2*th))
        P[i] = np.stack([(rx+d)*k*np.sin(th), yy, cz-(0 if forme == 'noue' else .16*(1-f))+(rz+d)*k*np.cos(th)], 1); uv[i] = np.stack([th/(2*np.pi)*2.4, np.full(nc, f*.9)], 1)
    O = [maille(n+'_foulard', P, uv, m)]; s = np.linspace(0, 1, 10)
    for sg in (-1, 1):         # deux pans courts sur la nuque
        q = np.stack([sg*(.06+.22*s), cy-.10-.75*s**1.2, cz-rz-.12-.10*np.sin(s*3)], 1); o = tube(n+f'_foulard_pan{sg}', q, .10, m, arm, rigide(q, 'head'), 9); O.append(o)
    char.bind(O[0], rigide(P.reshape(-1, 3), 'head'), arm); return O


def casquette(n, c, arm, m, arriere=False, marge=.11):
    """Casquette souple à six pans et visière courbe, sans logo."""
    bd = c[:13380]; top = bd[:, 1].max(); h = bd[bd[:, 1] > top-1.2]; rx = np.abs(h[:, 0]).max()+marge; z0, z1 = h[:, 2].min(), h[:, 2].max(); cz = (z0+z1)/2; rz = (z1-z0)/2+marge; nc = 97; th = np.linspace(-np.pi, np.pi, nc); y0 = top-.92; sens = -1 if arriere else 1; inc = .16*np.cos(th)*sens; nr = 20
    P = np.zeros((nr, nc, 3)); uv = np.zeros((nr, nc, 2))
    for i in range(nr):
        f = i/(nr-1); a = f*np.pi/2; k = np.cos(a)**.72; co = 1-.012*(np.abs(((th/(np.pi/3)) % 1)-.5) > .46); P[i] = np.stack([rx*k*co*np.sin(th), y0+(top-y0+.20)*np.sin(a)**.92+inc*(1-f), cz+rz*k*co*np.cos(th)], 1); uv[i] = np.stack([th/(2*np.pi)*2+.5, np.full(nc, f*.5)], 1)
    O = [maille(n+'_casquette', P, uv, m)]; char.bind(O[0], rigide(P.reshape(-1, 3), 'head'), arm); na = 37; a = np.linspace(-1.0, 1.0, na); K = 8; P = np.zeros((K*2, na, 3)); uv = np.zeros((K*2, na, 2))
    for i in range(K*2):
        s = i/(K-1) if i < K else (2*K-1-i)/(K-1); g = np.cos(a*np.pi/2)**.5; P[i] = np.stack([rx*1.0*np.sin(a*1.12), y0+.05+.16*np.cos(a)-.10*s-.20*s*np.abs(a)**1.6-(.035 if i >= K else 0), sens*(rz*np.cos(a*1.12)+.80*s*g)+cz], 1); uv[i] = np.stack([a*.5+.5, np.full(na, .5+s*.3)], 1)
    if arriere: P = P[:, ::-1]
    o = maille(n+'_casquette_visiere', P, uv, m); char.bind(o, rigide(P.reshape(-1, 3), 'head'), arm); return O+[o]


def sandales(n, c, arm, m, bride, sol, forme='tong'):
    """Semelle au contour du pied, puis brides en V (tong) ou larges (claquette)."""
    G = char.groups(); O = []; bd = c[:13380]
    for sd, sg in (('l', 1), ('r', -1)):
        f = bd[(bd[:, 1] < sol+.55) & (bd[:, 0]*sg > 0)]; z0, z1 = f[:, 2].min(), f[:, 2].max(); nz = 26; L = []; R = []
        for t in np.linspace(0, 1, nz):
            z = z0-.05+(z1-z0+.12)*t; q = f[abs(f[:, 2]-z) < .16]; q = q if len(q) else f[np.abs(f[:, 2]-z).argsort()[:6]]; b = np.sqrt(max(1-(2*t-1)**10, 0.)); mid = (q[:, 0].min()+q[:, 0].max())/2; w = (q[:, 0].max()-q[:, 0].min())/2+.05; L.append((mid-w*b, z)); R.append((mid+w*b, z))
        C = np.array(L+R[::-1]); C = np.stack([gaussian_filter(C[:, k], 1.0, mode='wrap') for k in (0, 1)], 1); C = np.vstack([C, C[:1]]); me = C[:-1].mean(0); rg = [(.0, sol+.015), (.96, sol+.015), (1., sol-.01), (1., sol-.15), (.96, sol-.17), (0., sol-.17)]
        P = np.stack([np.stack([me[0]+(C[:, 0]-me[0])*k, np.full(len(C), y), me[1]+(C[:, 1]-me[1])*k], 1) for k, y in rg]); uv = np.stack([np.stack([(P[i, :, 0]-me[0])*.6+.5, (P[i, :, 2]-me[1])*.35+.5], 1) for i in range(len(rg))]); W = np.zeros((P.shape[0]*P.shape[1], len(char.WN)), np.float32); av = np.clip((P[..., 2].ravel()-(z0+(z1-z0)*.66))/.35, 0, 1); W[:, I('ball_'+sd)] = av; W[:, I('foot_'+sd)] = 1-av
        o = maille(n+'_sandale_'+sd, P, uv, m); char.bind(o, W, arm); O.append(o); pied = bd[(bd[:, 1] < sol+1.6) & (bd[:, 0]*sg > 0)]
        def dessus(x, z):
            q = pied[(np.hypot(pied[:, 0]-x, pied[:, 2]-z) < .14)]; return (q[:, 1].max() if len(q) else sol+.05)
        zl = z1-z0; mi = f[abs(f[:, 2]-(z0+zl*.62)) < .2]; xi, xe = mi[:, 0].min(), mi[:, 0].max(); xi, xe = (xi, xe) if sg > 0 else (xe, xi); xo = (xi*.68+xe*.32); zo = z0+zl*.84
        for k, x in enumerate((xi, xe)):
            t = np.linspace(0, 1, 16); X = (xo+(x-xo)*t) if forme == 'tong' else (xi+(xe-xi)*t); Z = (zo+(z0+zl*.52-zo)*t) if forme == 'tong' else np.full(16, z0+zl*(.66+.12*k)); Y = np.array([dessus(a, b) for a, b in zip(X, Z)]); Y = gaussian_filter(Y, 1.2, mode='nearest')+.03
            if forme == 'tong': Y[-1] = sol; Y[-2] = (Y[-3]+sol)/2; Y[0] = Y[1]
            else: Y[0] = Y[-1] = sol
            q = np.stack([X, Y, Z], 1); O.append(tube(n+f'_sandale_bride_{sd}{k}', q, .045 if forme == 'tong' else .075, bride, arm, rigide(q, 'foot_'+sd), 7))
    return O


def sac_a_dos(n, c, arm, S, m, sangle):
    """Sac d'écolier bombé, ses deux bretelles épousent l'épaule."""
    G = char.groups(); J = lambda k: c[G['joint-'+k]].mean(0); ep = J('l-shoulder'); y = ep[1]-1.75; h = S.tir((0, y, -5), (0, 0, 1), 8); hh = S.tir((0, ep[1]-.7, -5), (0, 0, 1), 8); zd = min(h[2], hh[2]); W = np.zeros(len(char.WN), np.float32); W[I('spine_03')] = .55; W[I('spine_02')] = .45
    O = [uniforme.boite(n+'_sac', (0, y, zd-.56), (0, 0, -1), (2.35, 3.1, 1.0), m, arm, W, .34), uniforme.boite(n+'_sac_poche', (0, y-.62, zd-1.16), (0, 0, -1), (1.7, 1.35, .36), m, arm, W, .14)]
    for sg in (1, -1):
        x = sg*ep[0]*.62; pts = [(x*.72, ep[1]-.35, zd-.10)]
        for ang in np.linspace(150, 20, 9):          # passe par-dessus l'épaule
            a = np.radians(ang); o = np.array([x, ep[1]-.35, J('l-shoulder')[2]]); d = np.array([0, np.sin(a), np.cos(a)]); q = S.tir(o+d*3.2, -d, 4.); pts += [q+d*.08] if q is not None else []
        for t in np.linspace(.12, 1, 7):
            q = S.tir((x+sg*.38*t**2, ep[1]-.35-2.2*t, 5), (0, 0, -1), 8); pts += [q+[0, 0, .09]] if q is not None else []
        pts.append((x+sg*.75, ep[1]-2.7, J('l-shoulder')[2])); pts.append((sg*1.0, ep[1]-2.9, zd-.2)); pts = np.array(pts); s = np.linspace(0, len(pts)-1, 44); pts = np.stack([gaussian_filter(np.interp(s, range(len(pts)), pts[:, k]), 2.4, mode='nearest') for k in range(3)], 1); O.append(ruban(n+f'_sac_bretelle{sg}', pts, .20, sangle, arm, S.poids(pts), S))
    return O


def ruban(nom, pts, l, m, arm, W, S):
    """Sangle plate posée sur le vêtement : à plat selon sa surface, jamais enfoncée dedans."""
    t = np.gradient(pts, axis=0); t /= np.linalg.norm(t, axis=1, keepdims=True); v = []; axe = pts[:, 2].min()*.4+pts[:, 2].max()*.6
    for p in pts: q, _, _, r = S.t.find_nearest(Vector(p)); e = (p-np.array(q))/max(r, 1e-6); v.append(e if e@(p-[0, p[1]-.5, axe]) > 0 else -e)
    v = np.stack([gaussian_filter(np.array(v)[:, k], 3, mode='nearest') for k in range(3)], 1); v -= t*(v*t).sum(1, keepdims=True); v /= np.linalg.norm(v, axis=1, keepdims=True); u = np.cross(t, v); k = [(-1, 0), (-.8, 1), (.8, 1), (1, 0), (.8, -1), (-.8, -1), (-1, 0)]
    for i, p in enumerate(pts):
        for a in (-l, 0, l):
            h = S.tir(p+u[i]*a+v[i]*1., -v[i], 1.05); pts[i] = pts[i]+v[i]*max(0, 1.03-np.linalg.norm(h-(p+u[i]*a+v[i]))-(pts[i]-p)@v[i]) if h is not None else pts[i]
    pts = np.stack([gaussian_filter(pts[:, j], 1.2, mode='nearest') for j in range(3)], 1)
    P = np.stack([pts+u*l*a+v*(.035*b+.045) for a, b in k], 1); uv = np.stack([np.stack([np.full(len(k), i*.1), np.linspace(0, 1, len(k))], 1) for i in range(len(pts))]); o = maille(nom, P, uv, m); char.bind(o, np.repeat(W, len(k), 0), arm); return o
