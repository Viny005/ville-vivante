"""Cheveux crépus courts en boucles : petites cartes plantées sur le crâne, plus courtes et plus rares aux tempes.
Pour les coiffures nattées, les mêmes cartes couchées tirent les cheveux vers le départ de chaque natte.
Usage : python3 coiffure.py dossier_brut id... ; puis assembler_coiffures.gd range le tout dans modeles/coiffures.
Texture seule : python3 coiffure.py --texture prototypes/ville_3d/apparence/boucles.png. Calculée, aucune photo."""
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

CARTES = 6500
CASES = 4      # dessins de boucles différents, en largeur ; ligne du bas : cheveux blancs mêlés aux noirs


def texture(chemin, cote=256, fin=4):
    """Chaque case montre des cheveux en ressort, serrés à la racine et libres au bout."""
    r = np.random.default_rng(8)
    n = cote * fin
    planche = Image.new('RGBA', (cote * CASES, cote * 2))
    noir, blanc = ((14, 11, 10), (74, 62, 55)), ((92, 89, 85), (196, 191, 184))
    for ligne in range(2):
        for case in range(CASES):
            im = Image.new('RGBA', (n, n), (*noir[0], 0))
            d = ImageDraw.Draw(im)
            for _ in range(46):
                sombre, clair = blanc if ligne and r.random() < .34 else noir
                x0 = r.uniform(.12, .88)
                haut = r.uniform(.35, .97) * (1 - 1.1 * abs(x0 - .5) ** 1.6)
                rayon = r.uniform(.022, .060)
                tours = haut / r.uniform(.07, .13)
                phase, penche = r.uniform(0, 6.28), r.normal(0, .10)
                t = np.linspace(0, 1, 150)
                a = phase + t * tours * 2 * np.pi
                x = x0 + penche * t + rayon * (.35 + .65 * t) * np.cos(a)
                y = t * haut + rayon * .55 * np.sin(a)
                eclat = np.clip(.40 + .42 * np.sin(a + .6) + .25 * (t - .5), 0, 1)
                for i in range(len(t) - 1):
                    k = eclat[i]
                    teinte = tuple(int(s + (c - s) * k) for s, c in zip(sombre, clair))
                    d.line([(x[i] * n, (1 - y[i]) * n), (x[i + 1] * n, (1 - y[i + 1]) * n)], fill=(*teinte, 255), width=int(n * (.0125 - .005 * t[i])))
            petit = np.asarray(im.resize((cote, cote), Image.LANCZOS)).astype(np.float32)
            # Couleur étendue autour des cheveux : pas de liseré clair ou noir en s'éloignant.
            a = petit[..., 3:] / 255
            fond = np.asarray(Image.fromarray((petit[..., :3] * a).clip(0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(6))).astype(np.float32)
            poids = np.asarray(Image.fromarray((a[..., 0] * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(6))).astype(np.float32)[..., None] / 255
            rgb = petit[..., :3] * a + (fond / np.maximum(poids, .02)).clip(0, 255) * (1 - a)
            planche.paste(Image.fromarray(np.dstack([rgb, petit[..., 3]]).clip(0, 255).astype(np.uint8), 'RGBA'), (case * cote, ligne * cote))
    planche.save(chemin)


def cartes(c, dens, height, grey=0., coil=1., seed=0, nombre=CARTES):
    """Une ligne par carte : repère 3x4 en mètres, repère du jeu, puis case, blanc, nuance et 0."""
    from hair import FV, body, normals
    r = np.random.default_rng(seed)
    nr = normals(c)
    f = np.nonzero(body & (dens[FV].mean(1) > .16))[0]
    Q = c[FV[f]]
    aire = np.linalg.norm(np.cross(Q[:, 2] - Q[:, 0], Q[:, 3] - Q[:, 1]), axis=1)
    p = aire * np.clip(dens[FV[f]].mean(1), 0, 1) ** .45
    k = f[r.choice(len(f), nombre, p=p / p.sum())]
    a, b = r.random((2, nombre))
    W = np.stack([(1 - a) * (1 - b), a * (1 - b), a * b, (1 - a) * b], 1)
    melange = lambda X: (X[FV[k]] * W.reshape(nombre, 4, *[1] * (X.ndim - 1))).sum(1)
    unit = lambda v: v / np.linalg.norm(v, axis=1, keepdims=True)
    R, N, D = melange(c), unit(melange(nr)), np.clip(melange(dens), 0, 1)
    H = height * (.75 + .5 * r.random(nombre)) * (.20 + .90 * D ** 1.6) + .010
    # Une touffe sur trois est couchée : vu de face, le crâne ne se devine plus entre les boucles.
    couche = np.where(r.random(nombre) < .34, .75, .28)[:, None]
    haut = unit(N + r.normal(0, 1, (nombre, 3)) * couche)
    haut = unit(haut + N * np.maximum(0, .25 - (haut * N).sum(1))[:, None])
    cote = unit(np.cross(haut, r.normal(0, 1, (nombre, 3))))
    face = np.cross(cote, haut)
    large = np.maximum(H * 1.15, .030) * (.85 + .3 * r.random(nombre))
    return ranger(r, R - N * H[:, None] * .12, cote, haut, face, large, H, grey * 3)


def departs(c, dens, count, nombre=CARTES, seed=0, **_):
    """Autour de chaque natte, les cheveux tirés vers son départ ; la raie reste visible entre deux nattes."""
    from hair import FV, body, normals, racines
    r = np.random.default_rng(seed)
    nr = normals(c)
    f = np.nonzero(body & (dens[FV].mean(1) > .16))[0]
    Q = c[FV[f]]
    aire = np.linalg.norm(np.cross(Q[:, 2] - Q[:, 0], Q[:, 3] - Q[:, 1]), axis=1)
    k = f[r.choice(len(f), nombre * 2, p=aire / aire.sum())]
    a, b = r.random((2, nombre * 2))
    W = np.stack([(1 - a) * (1 - b), a * (1 - b), a * b, (1 - a) * b], 1)[..., None]
    unit = lambda v: v / np.maximum(np.linalg.norm(v, axis=1, keepdims=True), 1e-6)
    R, N = (c[FV[k]] * W).sum(1), unit((nr[FV[k]] * W).sum(1))
    P = c[racines(c, dens, count)[1]]
    ecart = np.linalg.norm(R[:, None] - P[None], axis=2)
    ordre = np.argsort(ecart, 1)[:, :2]
    d1, d2 = np.take_along_axis(ecart, ordre, 1).T
    garde = np.nonzero((d2 - d1 > .022) & (d1 > .03) & (d1 < .55))[0][:nombre]
    R, N, d1, vers = R[garde], N[garde], d1[garde], P[ordre[garde, 0]] - R[garde]
    haut = unit(unit(vers - N * (vers * N).sum(1)[:, None]) + N * .16 + r.normal(0, .07, R.shape))
    cote = unit(np.cross(haut, N))
    H = np.minimum(d1 * 1.1, .16)
    large = np.full(len(R), .050) * (.8 + .4 * r.random(len(R)))
    return ranger(r, R + N * .006, cote, haut, np.cross(cote, haut), large, H, 0)


def ranger(r, R, cote, haut, face, large, H, blanc):
    nombre = len(R)
    base = np.stack([cote * large[:, None], haut * H[:, None], face * large[:, None]], 2)   # colonnes du repère
    lignes = np.concatenate([base, R[:, :, None]], 2) * .1   # décimètres de MakeHuman vers mètres
    lignes[:, [0, 2]] *= -1   # avant du modèle : -Z
    extra = np.stack([r.integers(0, CASES, nombre), r.random(nombre) < blanc, .75 + .5 * r.random(nombre), np.zeros(nombre)], 1)
    return np.concatenate([lignes.reshape(nombre, 12), extra], 1).astype('<f4')


if __name__ == '__main__':
    if sys.argv[1] == '--texture':
        texture(sys.argv[2])
        sys.exit()
    import bpy
    import cast
    import hair
    for id in sys.argv[2:]:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        _, _, d = cast.make(id, anim=False)
        x = cartes(d['_c'], hair.scalp(), seed=len(id), **d['afro']) if d.get('afro') else departs(d['_c'], hair.scalp(), nombre=4000, **d['nattes'])
        x.tofile(f'{sys.argv[1]}/{id}.cartes')
        print(id, len(x), x[:, [3, 7, 11]].min(0), x[:, [3, 7, 11]].max(0))
