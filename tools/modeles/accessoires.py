"""Pièces portées par-dessus les tenues : gilet, casque et bottes de chantier, blouson, imperméable.
Taillées sur chaque modèle, elles suivent son squelette. Formes originales, sans marque.
Usage : python3 accessoires.py id sortie.glb ; puis apparence/assembler_accessoires.gd.
Repère de travail : décimètres, Y vers le haut, X vers la gauche du personnage, Z vers l'avant."""
import sys
import bpy
import bmesh   # fourni par bpy, donc après lui
import numpy as np
from mathutils import Vector
from scipy.ndimage import gaussian_filter1d, maximum_filter
import cast
import char
import uniforme
import vetements as V
from uniforme import maille, rigide

PIECES = {
    'passant_armand': ('gilet', 'casque', 'bottes', 'impermeable'),
    'passant_joel': ('gilet', 'casque', 'blouson', 'impermeable'),
    'rodrigue_bendskineur': ('gilet', 'casque', 'bottes', 'blouson', 'impermeable'),
    'barthelemy_taximan': ('gilet', 'casque', 'bottes', 'blouson', 'impermeable'),
    'passante_nadine': ('gilet', 'casque', 'bottes', 'blouson', 'impermeable'),
    'passante_estelle': ('impermeable',),
    'tchoumi_affaires': ('impermeable',),
}
ETROITS = ('passante_nadine',)
I = char.WN.index


def melange(poids):
    w = np.zeros(len(char.WN), np.float32)
    for os, p in poids.items():
        w[I(os)] = p
    return w


class Taille:
    """Mesures d'un personnage habillé."""

    def __init__(s, id):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        s.id = id
        s.arm, s.obs, d = cast.make(id, False)
        s.c = d['_c']
        g = char.groups()
        s.J = lambda k: s.c[g['joint-' + k]].mean(0)
        nom = lambda o: o.name[len(id) + 1:]
        s.haut = next(o for o in s.obs if d['pieces'][0].split('_', 1)[1] in o.name)
        s.corps = next(o for o in s.obs if nom(o) == 'corps')
        s.pieds = [o for o in s.obs if 'shoes' in o.name or 'sandale' in o.name]
        s.S = uniforme.Surface(s.haut)
        s.B = uniforme.Surface(s.corps)
        s.tete = np.vstack([uniforme.P_de(o) for o in s.obs if any(k in o.name for k in ('_afro', '_nattes', '_cheveux', '_corps'))])
        s.m = {}

    def matiere(s, nom, couleur, rugosite=.8):
        cle = nom
        if cle not in s.m:
            s.m[cle] = char.mat(f'{s.id}_{nom}', tuple(char.hexrgb(couleur) ** 2.2), rugosite, two=True, spec=.3)
        return s.m[cle]

    def rayon(s, p, d, portee):
        """Bord extérieur, peau ou tissu, le long d'un rayon parti de l'intérieur."""
        r = [np.linalg.norm(h - p) for h in (S.tir(p, d, portee) for S in (s.S, s.B)) if h is not None]
        return max(r) if r else np.nan

    def dessus(s, nom, bas, bras, marge, lisse=4):
        """Le haut du vêtement, écarté du corps ; bas et manches coupés net."""
        o = s.haut.copy()
        o.data = s.haut.data.copy()
        o.name = o.data.name = f'{s.id}_{nom}'
        bpy.context.collection.objects.link(o)
        b = bmesh.new()
        b.from_mesh(o.data)
        ep = s.J('l-shoulder')
        el = s.J('l-elbow')
        plan = lambda p, n, vider: bmesh.ops.bisect_plane(
            b, geom=b.verts[:] + b.edges[:] + b.faces[:], plane_co=Vector((-p[0] / 10, p[2] / 10, p[1] / 10)),
            plane_no=Vector((-n[0], n[2], n[1])), clear_outer=vider)
        plan((0, bas, 0), (0, -1, 0), True)
        for sg in (1, -1):
            a = np.array([sg * ep[0], ep[1], ep[2]])
            n = np.array([sg * el[0], el[1], el[2]]) - a
            n /= np.linalg.norm(n)
            d = n
            if bras <= 0:   # sans manche : emmanchure droite
                n = np.array([sg, 0, 0])
            p = a + n * bras
            plan(p, n, False)
            # Le plan traverse aussi le tronc : n'enlever que le côté du bras.
            loin = []
            for f in b.faces:
                m = f.calc_center_median() * 10
                m = np.array([-m.x, m.z, m.y])
                axe = np.linalg.norm(np.cross(m - a, d))
                if (m - p) @ n > 0 and (m[1] > ep[1] - 1.5 if bras <= 0 else axe < .68 and m[0] * sg > ep[0] * .95):
                    loin.append(f)
            bmesh.ops.delete(b, geom=loin, context='FACES')
        # Efface les reliefs du dessous : poches, boucles de salopette, plis.
        for _ in range(lisse):
            bmesh.ops.smooth_vert(b, verts=[v for v in b.verts if not v.is_boundary], factor=.5, use_axis_x=True, use_axis_y=True, use_axis_z=True)
        b.normal_update()
        for v in b.verts:
            v.co += v.normal * marge / 10
        b.to_mesh(o.data)
        b.free()
        o.data.materials.clear()
        return o

    def bandes(s, o, plans, matiere, dans):
        """Coupe le maillage aux bords des bandes, puis leur donne leur propre matière."""
        b = bmesh.new()
        b.from_mesh(o.data)
        for p, n in plans:
            bmesh.ops.bisect_plane(b, geom=b.verts[:] + b.edges[:] + b.faces[:], plane_co=Vector((-p[0] / 10, p[2] / 10, p[1] / 10)),
                                   plane_no=Vector((-n[0], n[2], n[1])))
        o.data.materials.append(matiere)
        for f in b.faces:
            m = f.calc_center_median() * 10
            f.material_index = 1 if dans(-m.x, m.z, m.y) else 0
            f.smooth = True
        b.to_mesh(o.data)
        b.free()


def gilet(t):
    hanche = t.J('l-upper-leg')[1]
    ep = t.J('l-shoulder')
    o = t.dessus('gilet', hanche + .35, -.12, .13)
    o.data.materials.append(t.matiere('gilet', '#e8571c', .75))
    taille = hanche + 1.25
    b1, b2, l = taille, taille + 1.15, .27
    x = ep[0] * .60
    plans = [((0, y, 0), (0, 1, 0)) for y in (b1, b1 + l, b2, b2 + l)] + [((sg * v, 0, 0), (1, 0, 0)) for sg in (1, -1) for v in (x, x + l)]
    t.bandes(o, plans, t.matiere('bandes', '#c9ccc8', .32),
             lambda px, py, pz: b1 < py < b1 + l or b2 < py < b2 + l or (py >= b2 + l and x < abs(px) < x + l))
    return [o]


def manches(t, nom, m, marge, bout=1.0):
    """Une manche par bras, de l'emmanchure au poignet."""
    O = []
    for sd, sg in (('l', 1), ('r', -1)):
        a, e, h = (t.J(f'{sd}-{k}') for k in ('shoulder', 'elbow', 'hand'))
        T = np.linspace(.20, 1.86 + .10 * bout, 26)
        ax = np.array([a + (e - a) * v if v < 1 else e + (h - e) * (v - 1) for v in T])
        ax = gaussian_filter1d(ax, 1.2, axis=0, mode='nearest')
        nc = 21
        an = np.linspace(0, 2 * np.pi, nc)
        R = np.zeros((len(T), nc))
        rep = []
        for i, p in enumerate(ax):
            d = ax[min(i + 1, len(T) - 1)] - ax[max(i - 1, 0)]
            d /= np.linalg.norm(d)
            u = np.cross(d, (0, 0, 1))
            u /= np.linalg.norm(u)
            w = np.cross(d, u)
            rep.append((u, w))
            for j, q in enumerate(an[:-1]):
                R[i, j] = t.rayon(p, u * np.cos(q) + w * np.sin(q), 1.0 if T[i] > .45 else .80)
            v = R[i, :-1]
            v[np.isnan(v)] = np.nanmedian(v) if np.isfinite(v).any() else .5
        R[:, :-1] = np.minimum(gaussian_filter1d(gaussian_filter1d(R[:, :-1], 1.3, axis=1, mode='wrap'), 1.0, axis=0, mode='nearest'), .95)
        R[:, -1] = R[:, 0]
        # Plis au coude et tissu resserré au poignet.
        pli = .035 * np.sin(T * 26)[:, None] * np.exp(-((T - 1.05) / .32) ** 2)[:, None]
        serre = np.where(T > 1.86, -.04, .05)[:, None]
        P = np.array([[ax[i] + (rep[i][0] * np.cos(q) + rep[i][1] * np.sin(q)) * (R[i, j] + marge + pli[i, 0] + serre[i, 0]) for j, q in enumerate(an)] for i in range(len(T))])
        uv = np.stack(np.meshgrid(np.linspace(0, 1, nc), T), 2)
        c = P.reshape(-1, 3)
        g = np.repeat(T, nc)
        k = np.clip((g - .72) / .56, 0, 1)
        W = np.zeros((len(c), len(char.WN)), np.float32)
        W[:, I('clavicle_' + sd)] = np.clip((.45 - g) / .5, 0, 1)
        W[:, I('upperarm_' + sd)] = (1 - W[:, I('clavicle_' + sd)]) * (1 - k)
        W[:, I('lowerarm_' + sd)] = k
        # En haut, mêmes attaches que le tissu du dessous : l'épaule ne s'ouvre pas.
        h = g < 1.0
        f = np.clip((1.0 - g[h]) / .35, 0, 1)[:, None]
        W[h] = W[h] * (1 - f) + t.S.poids(c[h]) * f
        o = maille(f'{t.id}_{nom}_manche_{sd}', P, uv, m)
        char.bind(o, W, t.arm)
        O.append(o)
    return O


def blouson(t):
    m = t.matiere('blouson', '#2c3f55', .7)
    o = t.dessus('blouson', t.J('l-upper-leg')[1] + .35, 1.0, .10)
    o.data.materials.append(m)
    bas = t.J('l-upper-leg')[1] + .35
    # Fermeture à glissière et ceinture élastique plus sombres.
    t.bandes(o, [((x, 0, 0), (1, 0, 0)) for x in (-.06, .06)] + [((0, bas + .42, 0), (0, 1, 0))], t.matiere('garniture', '#17191c', .6),
             lambda x, y, z: (abs(x) < .06 and z > 0) or y < bas + .42)
    return [o] + manches(t, 'blouson', m, .15)


def capuche(t, m, marge=.16):
    tete = t.tete[t.tete[:, 1] > t.J('head')[1] - .1]
    haut = tete[:, 1].max() + marge
    crane = tete[tete[:, 1] > haut - 1.6]
    rx = np.percentile(np.abs(crane[:, 0]), 99) + marge
    z0, z1 = np.percentile(crane[:, 2], 1), crane[:, 2].max()
    cz, rz = (z0 + z1) / 2, (z1 - z0) / 2 + marge
    cou = t.J('neck')
    bas = cou[1] - .32
    lignes, nc = 24, 49
    P = np.zeros((lignes, nc, 3))
    W = np.zeros((lignes, nc, len(char.WN)), np.float32)
    milieu = haut - 1.15
    for i, f in enumerate(np.linspace(0, 1, lignes)):
        if f < .45:
            a = f / .45 * np.pi / 2
            y, k = milieu + (haut - milieu) * np.cos(a), max(np.sin(a), .001) ** .85
        else:
            g = (f - .45) / .55
            y, k = milieu + (bas - milieu) * g, 1 + .20 * g ** 2
        # Ouverture du visage : du front jusque sous le menton.
        ouvre = np.interp(y, [bas, milieu, haut - .62, haut - .35], [150, 122, 128, 180])
        th = np.radians(np.linspace(-ouvre, ouvre, nc))
        # La nuque descend plus bas que le devant et rejoint le dos du vêtement.
        nuque = np.maximum(np.cos(th), 0) * .45 * np.clip((f - .7) / .3, 0, 1)
        P[i] = np.stack([rx * k * np.sin(th), np.full(nc, y) - nuque, cz - rz * k * np.cos(th)], 1)
        cap = np.clip((y - bas) / 1.1, 0, 1)
        W[i, :, I('head')] = cap
        W[i, :, I('neck_01')] = (1 - cap) * .6
        W[i, :, I('spine_03')] = (1 - cap) * .4
    uv = np.stack(np.meshgrid(np.linspace(0, 1, nc), np.linspace(0, 1, lignes)), 2)
    o = maille(t.id + '_impermeable_capuche', P, uv, m)
    char.bind(o, W.reshape(-1, len(char.WN)), t.arm)
    return o


def impermeable(t):
    m = t.matiere('impermeable', '#d9b22a', .28)
    hanche = t.J('l-upper-leg')[1]
    O = [t.dessus('impermeable', hanche + .3, 1.0, .19)]
    O[0].data.materials.append(m)
    pts = np.vstack([t.c[:13380], t.S.P])
    O.append(V.tomber(t.id, 'impermeable_bas', t.c, t.arm, m, hanche + .62, t.J('l-knee')[1] - .2, serre=.24, corps=pts, rabat=False, ampleur=.62, plis_=.05, nplis=9))
    # Le bas suit surtout les cuisses : sans cela, une jambe qui avance le traverse.
    pan = O[-1]
    W = t.S.poids(uniforme.P_de(pan)).reshape(40, -1, len(char.WN))
    W = gaussian_filter1d(gaussian_filter1d(W, 5, axis=1, mode='wrap'), 2, axis=0, mode='nearest')
    W = (W / W.sum(2, keepdims=True)).reshape(-1, len(char.WN))
    pan.modifiers.clear()
    pan.vertex_groups.clear()
    char.bind(pan, W, t.arm)
    return O + manches(t, 'impermeable', m, .25) + [capuche(t, m, .22)]


def casque(t):
    """Casque de chantier : calotte à nervures, visière courte."""
    tete = t.tete[t.tete[:, 1] > t.J('head')[1]]
    corps = t.c[:13380]
    haut = max(corps[:, 1].max() + .22, np.percentile(tete[:, 1], 98) + .08)
    y0 = corps[:, 1].max() - .78
    crane = tete[tete[:, 1] > y0]
    rx = np.percentile(np.abs(crane[:, 0]), 99.8) + .10
    z0, z1 = np.percentile(crane[:, 2], (.1, 99.5))
    cz, rz = (z0 + z1) / 2, (z1 - z0) / 2 + .11
    nc, nr = 97, 22
    th = np.linspace(-np.pi, np.pi, nc)
    P = np.zeros((nr + 3, nc, 3))
    for i in range(nr):
        a = i / (nr - 1) * np.pi / 2
        k = max(np.cos(a), .001) ** .80
        nerf = .035 * np.exp(-((np.abs(np.sin(th)) * rx * k) / .16) ** 2) * np.sin(a) ** .5
        P[nr - 1 - i] = np.stack([rx * k * np.sin(th), y0 + (haut - y0) * np.sin(a) + nerf + .10 * np.cos(th) * (1 - np.sin(a)), cz + rz * k * np.cos(th)], 1)
    avant = np.clip(np.cos(th), 0, 1) ** .8
    for i, (d, dy) in enumerate(((.12, -.03), (.12, -.07), (.0, -.05))):   # rebord, plus long devant
        e = d + (avant * .42 if d else 0)
        P[nr + i] = np.stack([(rx + d + (avant * .05 if d else 0)) * np.sin(th), np.full(nc, y0 + dy) + .10 * np.cos(th) - (avant * .10 if d else 0), cz + (rz + e) * np.cos(th)], 1)
    uv = np.stack(np.meshgrid(np.linspace(0, 1, nc), np.linspace(0, 1, nr + 3)), 2)
    o = maille(t.id + '_casque', P, uv, t.matiere('casque', '#e3b51f', .35))
    char.bind(o, rigide(P.reshape(-1, 3), 'head'), t.arm)
    return [o]


def bottes(t):
    m = t.matiere('bottes', '#23251f', .5)
    pied = np.vstack([t.c[:13380]] + [uniforme.P_de(o) for o in t.pieds])
    jambe = np.vstack([t.c[:13380], t.S.P])
    sol = min(pied[:, 1].min(), 0)
    O = []
    # Un pantalon large retombe sur la botte ; un pantalon étroit rentre dedans.
    rentre = t.id in ETROITS
    for sd, sg in (('l', 1), ('r', -1)):
        ge, ch = t.J(sd + '-knee'), t.J(sd + '-ankle')
        # Tige : du mollet à la cheville, par-dessus le pantalon.
        Y = np.linspace(ge[1] - 1.5, sol + .70, 16)
        nc = 29
        an = np.linspace(0, 2 * np.pi, nc)
        A = np.zeros((len(Y) + 1, nc, 3))
        rayons = []
        for y in Y:
            f = np.clip((ge[1] - y) / (ge[1] - ch[1]), 0, 1)
            o = ge + (ch - ge) * f
            q = jambe[(abs(jambe[:, 1] - y) < .18) & (jambe[:, 0] * sg > 0) & (np.hypot(jambe[:, 0] - o[0], jambe[:, 2] - o[2]) < 1.3)]
            if y < ch[1] + .3 and (q[:, 2] < o[2] + .55).any():   # le bas du pantalon, pas le dessus du pied
                q = q[q[:, 2] < o[2] + .55]
            x, z = (q[:, 0].min() + q[:, 0].max()) / 2, (q[:, 2].min() + q[:, 2].max()) / 2
            # Bord du pantalon dans chaque direction, plis compris.
            vers = np.arctan2(q[:, 0] - x, q[:, 2] - z)
            ecart = np.hypot(q[:, 0] - x, q[:, 2] - z)
            bord = []
            for w in an:
                proche = np.abs((vers - w + np.pi) % (2 * np.pi) - np.pi) < .42
                bord.append(ecart[proche].max() if proche.any() else np.median(ecart))
            rayons.append([x, z] + bord)
        rayons = np.array(rayons)
        rayons[:, 2:] = maximum_filter(rayons[:, 2:], (3, 3), mode=('nearest', 'wrap'))
        rayons = gaussian_filter1d(rayons, .9, axis=0, mode='nearest')
        for i, (x, z, *bord) in enumerate(rayons):
            bord = np.array(bord)
            pli = .03 * np.sin(i * 2.6) * (i > 9)
            A[i + 1] = np.stack([x + (bord + .13 + pli) * np.sin(an), np.full(nc, Y[i]), z + (bord + .13 + pli) * np.cos(an)], 1)
        A[0] = A[1]
        A[0, :, [0, 2]] = (A[1, :, [0, 2]].T * .94 + np.array([rayons[0][0], rayons[0][1]]) * .06).T
        W = np.zeros((A.shape[0] * nc, len(char.WN)), np.float32)
        g = np.clip((ch[1] + .55 - A[..., 1].ravel()) / .8, 0, 1)
        W[:, I('foot_' + sd)] = g
        W[:, I('calf_' + sd)] = 1 - g
        o = maille(f'{t.id}_bottes_tige_{sd}', A, np.stack(np.meshgrid(np.linspace(0, 1, nc), np.linspace(0, 1, len(A))), 2), m)
        char.bind(o, W, t.arm)
        if rentre:
            O.append(o)
        else:
            bpy.data.objects.remove(o)
        talon = min(l[1] - l[2 + nc // 2] for l in rayons[-4:]) - .06 if rentre else 99
        # Pied : sections du talon à la pointe, semelle plate.
        f = pied[(pied[:, 1] < sol + 1.25) & (pied[:, 0] * sg > 0)]
        z0, z1 = min(f[:, 2].min() - .24, talon), f[:, 2].max() + .14
        nz = 26
        S = []
        for v in np.linspace(0, 1, nz):
            z = z0 + (z1 - z0) * v
            q = f[abs(f[:, 2] - np.clip(z, f[:, 2].min() + .15, f[:, 2].max() - .10)) < .22]
            S.append(((q[:, 0].min() + q[:, 0].max()) / 2, (q[:, 0].max() - q[:, 0].min()) / 2 + .10, q[:, 1].max() - sol + .10))
        S = gaussian_filter1d(np.array(S), 1.6, axis=0, mode='nearest')
        P = np.zeros((nz, nc, 3))
        for i, v in enumerate(np.linspace(0, 1, nz)):
            bout = np.sqrt(max(1 - abs(2 * v - 1) ** 7, 0))
            x, l, h = S[i]
            h = min(h, 1.15) * (.35 + .65 * bout)
            ca, sa = np.cos(an), np.sin(an)
            P[i, :, 0] = x + l * bout * np.sign(sa) * np.abs(sa) ** .75
            P[i, :, 1] = sol + np.where(ca > 0, h * .38 + h * .62 * np.abs(ca) ** .8, h * .38 * (1 - np.abs(ca) ** .35))
            P[i, :, 2] = z0 + (z1 - z0) * v
        W = np.zeros((nz * nc, len(char.WN)), np.float32)
        av = np.clip((P[..., 2].ravel() - (z0 + (z1 - z0) * .66)) / .35, 0, 1)
        W[:, I('ball_' + sd)] = av
        W[:, I('foot_' + sd)] = 1 - av
        o = maille(f'{t.id}_bottes_pied_{sd}', P, np.stack(np.meshgrid(np.linspace(0, 1, nc), np.linspace(0, 1, nz)), 2), m)
        char.bind(o, W, t.arm)
        O.append(o)
    return O


FAIRE = {'gilet': gilet, 'casque': casque, 'bottes': bottes, 'blouson': blouson, 'impermeable': impermeable}


def unir(t, nom, O):
    """Un seul objet par pièce, donc un appel d'affichage par matière."""
    bpy.ops.object.select_all(action='DESELECT')
    for o in O:
        o.select_set(True)
    bpy.context.view_layer.objects.active = O[0]
    if len(O) > 1:
        bpy.ops.object.join()
    O[0].name = O[0].data.name = 'piece_' + nom
    return O[0]


if __name__ == '__main__':
    t = Taille(sys.argv[1])
    faites = [unir(t, p, FAIRE[p](t)) for p in PIECES[t.id]]
    for o in list(bpy.data.objects):
        if o != t.arm and o not in faites:
            bpy.data.objects.remove(o)
    bpy.ops.export_scene.gltf(filepath=sys.argv[2], export_format='GLB', export_yup=True, export_animations=False, export_tangents=False)
    print('OK', t.id, [o.name for o in faites])
