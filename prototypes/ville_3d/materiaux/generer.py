"""Fabrique les matières PBR originales du jeu. Aucune photo ni ressource tierce.

    pip install numpy scipy pillow
    python prototypes/ville_3d/materiaux/generer.py

Chaque matière donne trois images raccordables :
  *_couleur.jpg  albédo sRGB
  *_normale.png  relief, convention OpenGL (celle de Godot)
  *_orm.jpg      R = occlusion, V = rugosité, B = usure (écaille, rouille, poussière)
Le canal B n'est PAS le métal : le shader surface.gdshader s'en sert pour vieillir.
Même graine, mêmes images. Pour utiliser des photos, remplacer les fichiers en
gardant les noms.
"""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
from scipy.spatial import cKDTree

N = 1024
SORTIE = Path(__file__).parent
rng = np.random.default_rng(20261225)
FX, FY = np.meshgrid(np.fft.fftfreq(N) * N, np.fft.fftfreq(N) * N)
RAYON = np.hypot(FX, FY)
Y, X = np.mgrid[0:N, 0:N] / N


def norme(a):
    bas, haut = np.percentile(a, (0.5, 99.5))
    return np.clip((a - bas) / (haut - bas), 0, 1)


def bruit(bas, haut, pente=1.0, etire=(1.0, 1.0)):
    """Bruit raccordable, limité à une bande de fréquences (cycles par image)."""
    r = np.hypot(FX * etire[0], FY * etire[1])
    spectre = np.fft.fft2(rng.standard_normal((N, N)))
    filtre = np.where((r >= bas) & (r <= haut), 1.0 / np.maximum(r, 1) ** pente, 0)
    return norme(np.fft.ifft2(spectre * filtre).real)


def cellules(nombre, voisins=2, deformation=0.0):
    """Distances aux graines les plus proches (tore) et numéro de cellule."""
    points = rng.random((nombre, 2))
    x, y = X, Y
    if deformation:
        x = (X + deformation * (bruit(3, 40, 1.4) - 0.5)) % 1
        y = (Y + deformation * (bruit(3, 40, 1.4) - 0.5)) % 1
    d, i = cKDTree(points, boxsize=1.0).query(np.stack([x.ravel(), y.ravel()], 1), k=voisins)
    return d.reshape(N, N, voisins), i.reshape(N, N, voisins)


def lisse(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def flou(a, s):
    return gaussian_filter(a, s, mode="wrap")


def fissures(nombre, epaisseur, presence):
    d, _ = cellules(nombre, 2, 0.09)
    ecart = d[..., 1] - d[..., 0]
    masque = lisse(0.52, 0.66, bruit(2, 6, 1.0)) if presence < 1 else 1.0
    return (1 - lisse(0, epaisseur, ecart)) * masque


def melange(a, b, t):
    return np.asarray(a) * (1 - t[..., None]) + np.asarray(b) * t[..., None]


def gris(v):
    return np.repeat(v[..., None], 3, 2)


def enregistrer(nom, couleur, hauteur, rugosite, usure, relief):
    """hauteur en pixels de texture : le relief garde donc une pente physique."""
    h = hauteur * relief
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) / 2
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) / 2
    n = np.stack([-dx, dy, np.ones_like(h)], 2)
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    creux = sum(np.maximum(flou(h, s) - h, 0) / s for s in (2, 6, 18))
    occlusion = np.clip(1 - 0.9 * creux, 0.25, 1)

    def octets(a):
        return np.round(np.clip(a, 0, 1) * 255).astype(np.uint8)

    Image.fromarray(octets(couleur)).save(SORTIE / f"{nom}_couleur.jpg", quality=90, subsampling=0)
    Image.fromarray(octets(n * 0.5 + 0.5)).save(SORTIE / f"{nom}_normale.png")
    Image.fromarray(octets(np.stack([occlusion, rugosite, usure], 2))).save(
        SORTIE / f"{nom}_orm.jpg", quality=90, subsampling=0)
    print(nom)


def bitume():
    # Carreau de 2 m : 1 pixel = 2 mm. Gravillons de 6 à 12 mm pris dans le liant.
    d, i = cellules(42000)
    teinte = rng.random(42000)[i[..., 0]]
    bord = d[..., 1] - d[..., 0]
    pierre = lisse(0.0004, 0.0024, bord)
    poli = lisse(0.35, 0.75, bruit(2, 9, 1.0))
    sort = pierre * lisse(0.25, 0.7, teinte * 0.6 + poli * 0.5)
    liant = 0.105 + 0.03 * bruit(60, 400, 0.4)
    grain = 0.20 + 0.17 * teinte + 0.05 * bruit(100, 500, 0.2)
    v = liant * (1 - sort) + grain * sort
    chaud = np.where(teinte > 0.86, 1.0, 0.0) * sort
    couleur = gris(v) * np.array([1.0, 0.985, 0.955]) + chaud[..., None] * np.array([0.05, 0.02, -0.01])
    crevasse = fissures(26, 0.006, 0.5)
    faience = fissures(420, 0.0032, 0.5) * lisse(0.6, 0.8, bruit(2, 5, 1.0))
    ouvert = np.maximum(crevasse, faience)
    sable = lisse(0.45, 0.9, bruit(3, 60, 1.1)) * (1 - sort * 0.7)
    couleur = melange(couleur, [0.30, 0.215, 0.15], sable * 0.35)
    couleur *= (1 - 0.72 * ouvert)[..., None]
    h = sort * (0.55 + 0.45 * teinte) + 0.12 * bruit(100, 500, 0.2) - 2.6 * ouvert
    enregistrer("bitume", couleur, h, 0.93 - 0.17 * sort * poli, sable, 1.15)


def beton():
    nuage = bruit(1, 14, 1.3)
    fin = bruit(90, 500, 0.15)
    v = 0.44 + 0.13 * (nuage - 0.5) + 0.10 * (fin - 0.5)
    couleur = gris(v) * np.array([1.0, 0.975, 0.925])
    d, _ = cellules(2600)
    pores = (1 - lisse(0.0008, 0.0030, d[..., 0])) * (bruit(3, 12) > 0.35)
    fente = fissures(9, 0.0034, 0.5)
    crasse = lisse(0.45, 0.85, bruit(2, 40, 1.2))
    mousse = lisse(0.68, 0.92, bruit(3, 80, 1.0))
    couleur = melange(couleur, [0.165, 0.150, 0.125], crasse * 0.55)
    couleur = melange(couleur, [0.115, 0.125, 0.075], mousse * 0.35)
    couleur *= (1 - 0.55 * np.maximum(pores, fente))[..., None]
    h = 0.5 * bruit(8, 90, 0.9) + 0.35 * fin - 1.6 * pores - 2.8 * fente
    enregistrer("beton", couleur, h, 0.80 + 0.12 * fin + 0.06 * crasse, crasse, 1.0)


def enduit():
    # Peinture neutre : la teinte vient du bâtiment. L'usure met le ciment à nu.
    grain = bruit(70, 380, 0.5)
    taloche = bruit(10, 160, 1.0, (1.0, 2.4))
    nuage = bruit(1, 10, 1.2)
    d, _ = cellules(150, 2, 0.16)
    zone = bruit(2, 40, 1.15)
    ecaille = lisse(0.74, 0.765, zone + 0.05 * (grain - 0.5) + 0.03 * lisse(0.0, 0.03, d[..., 0]))
    fente = fissures(12, 0.0026, 0.5)
    v = 0.80 + 0.10 * (nuage - 0.5) + 0.05 * (grain - 0.5) + 0.05 * (taloche - 0.5)
    peinture = gris(v) * np.array([1.0, 0.99, 0.97])
    ciment = gris(0.40 + 0.14 * (bruit(20, 400, 0.5) - 0.5)) * np.array([1.0, 0.96, 0.89])
    couleur = peinture * (1 - ecaille[..., None]) + ciment * ecaille[..., None]
    couleur *= (1 - 0.5 * fente)[..., None]
    h = 0.55 * grain + 0.9 * taloche - 1.5 * ecaille - 1.8 * fente
    enregistrer("enduit", couleur, h, 0.74 + 0.10 * grain + 0.14 * ecaille, ecaille, 0.95)


def metal_peint():
    # Volets, poteaux, grilles : peinture satinée, éclats et rouille.
    zone = bruit(3, 120, 1.05)
    rouille = lisse(0.73, 0.80, zone)
    aureole = lisse(0.62, 0.80, flou(zone, 5)) * (1 - rouille)
    rayures = np.zeros((N, N))
    for _ in range(70):
        x0, y0, a = rng.random(), rng.random(), rng.normal(0, 0.35)
        s = ((X - x0 + 0.5) % 1 - 0.5) * np.cos(a) + ((Y - y0 + 0.5) % 1 - 0.5) * np.sin(a)
        t = -((X - x0 + 0.5) % 1 - 0.5) * np.sin(a) + ((Y - y0 + 0.5) % 1 - 0.5) * np.cos(a)
        rayures = np.maximum(rayures, np.exp(-(t * N / 0.7) ** 2) * (np.abs(s) < rng.uniform(0.01, 0.09)) * rng.uniform(0.2, 0.8))
    grain = bruit(120, 500, 0.2)
    v = 0.78 + 0.07 * (bruit(1, 12, 1.2) - 0.5) + 0.03 * (grain - 0.5) + 0.12 * rayures
    ton = bruit(20, 300, 0.7)
    oxyde = melange([0.115, 0.045, 0.022], [0.40, 0.17, 0.065], ton)
    couleur = melange(gris(v) * (1 - 0.25 * aureole[..., None]), [0.45, 0.24, 0.12], aureole * 0.35)
    couleur = couleur * (1 - rouille[..., None]) + oxyde * rouille[..., None]
    h = 0.12 * grain + 0.9 * rouille * bruit(60, 400, 0.4) - 0.5 * rayures + 0.5 * rouille
    enregistrer("metal_peint", couleur, h, 0.40 + 0.10 * grain + 0.45 * rouille + 0.12 * aureole, rouille, 0.8)


def tole():
    # Tôle ondulée : 13 ondes de 77 mm par mètre, ondes verticales (axe V de l'image).
    onde = 0.5 + 0.5 * np.cos(X * 2 * np.pi * 13)
    coule = bruit(2, 160, 0.9, (1.0, 5.0))
    zone = bruit(2, 60, 1.1, (1.0, 1.8))
    rouille = lisse(0.52, 0.78, 0.6 * zone + 0.4 * coule)
    zinc = 0.50 + 0.10 * (bruit(8, 90, 0.8) - 0.5) + 0.05 * onde
    ton = bruit(15, 300, 0.8)
    oxyde = melange([0.15, 0.062, 0.032], [0.42, 0.185, 0.08], ton)
    couleur = gris(zinc) * np.array([0.97, 0.99, 1.0])
    couleur = couleur * (1 - rouille[..., None]) + oxyde * rouille[..., None]
    couleur *= (0.72 + 0.28 * lisse(0.0, 0.45, onde))[..., None]
    enregistrer("tole", couleur, onde * 13 + 0.6 * rouille * ton, 0.38 + 0.47 * rouille + 0.06 * ton, rouille, 1.0)


def terre():
    d, i = cellules(5200)
    taille = rng.random(5200)[i[..., 0]]
    caillou = lisse(0.0, 0.0045, (0.0035 + 0.0045 * taille) - d[..., 0]) * (taille > 0.55)
    fin = bruit(60, 500, 0.35)
    motte = bruit(4, 70, 1.0)
    couleur = melange([0.24, 0.105, 0.052], [0.47, 0.245, 0.135], 0.55 * motte + 0.45 * fin)
    couleur = melange(couleur, [0.40, 0.30, 0.225], caillou * 0.75)
    couleur *= (0.86 + 0.28 * bruit(1, 8, 1.0))[..., None]
    enregistrer("terre", couleur, 2.4 * motte + 0.8 * fin + 3.0 * caillou, 0.90 + 0.08 * fin, motte, 1.2)


def ecorce():
    fibre = bruit(6, 240, 0.8, (1.0, 5.0))
    sillon = lisse(0.42, 0.62, bruit(8, 90, 0.7, (1.0, 6.0)))
    v = 0.20 + 0.20 * sillon + 0.10 * (fibre - 0.5)
    couleur = gris(v) * np.array([1.0, 0.86, 0.70])
    couleur = melange(couleur, [0.30, 0.32, 0.24], lisse(0.62, 0.8, bruit(3, 40, 1.0)) * 0.6)
    enregistrer("ecorce", couleur, 5.0 * sillon + 2.0 * fibre, 0.88 + 0.08 * fibre, 1 - sillon, 1.0)


def rameau():
    """Rameau de manguier : 13 feuilles lancéolées, avec transparence."""
    n = 768
    y, x = np.mgrid[0:n, 0:n] / n
    image = np.zeros((n, n, 4))
    image[..., :3] = [0.13, 0.20, 0.06]
    normale = np.zeros((n, n, 3)) + [0.5, 0.5, 1.0]
    tige = np.abs(x - 0.5 - 0.015 * np.sin(y * 7)) < 0.006
    image[tige & (y > 0.30)] = [0.21, 0.15, 0.08, 1]
    feuilles = []
    for k in range(13):
        cote = 1 if k % 2 else -1
        base = np.array([0.5, 0.92 - 0.052 * k])
        angle = -np.pi / 2 + cote * (1.25 - 0.085 * k) + rng.normal(0, 0.10)
        feuilles.append((base, angle, rng.uniform(0.33, 0.43) * (1 - 0.012 * k), rng.random()))
    for base, a, longueur, tir in feuilles:
        u = ((x - base[0]) * np.cos(a) + (y - base[1]) * np.sin(a)) / longueur
        v = (-(x - base[0]) * np.sin(a) + (y - base[1]) * np.cos(a)) / longueur
        v = v - 0.10 * (tir - 0.5) * np.sin(np.clip(u, 0, 1) * np.pi)
        demi = 0.125 * np.sin(np.pi * np.clip(u, 0, 1) ** 0.8) ** 0.8
        dedans = (u > 0) & (u < 1) & (np.abs(v) < demi)
        rib = np.clip(np.abs(v) / np.maximum(demi, 1e-4), 0, 1)
        nervure = np.exp(-(v / 0.006) ** 2)
        veines = 0.5 + 0.5 * np.cos((u * 26 - rib * 3.2) * 2 * np.pi)
        jeune = 1.0 if tir > 0.86 else 0.0
        teinte = np.array([0.085, 0.165, 0.035]) * (0.75 + 0.55 * tir) + jeune * np.array([0.10, 0.05, 0.0])
        c = teinte * (1 + 0.16 * veines * (1 - nervure) - 0.22 * rib)[..., None] + nervure[..., None] * [0.13, 0.16, 0.05]
        c = c + (lisse(0.93, 1.0, u) * 0.10)[..., None] * [1.0, 0.6, 0.2]
        image[dedans, :3] = c[dedans]
        image[dedans, 3] = 1
        pli = np.sign(v) * 0.35 * (0.4 + rib)
        nx, ny = -np.sin(a) * pli, np.cos(a) * pli
        nn = np.stack([nx, -ny, np.ones_like(nx)], 2)
        nn /= np.linalg.norm(nn, axis=2, keepdims=True)
        normale[dedans] = (nn * 0.5 + 0.5)[dedans]
    # Étendre la couleur hors du contour : pas de liseré sombre dans les mipmaps.
    a = image[..., 3]
    for s in (2, 6, 20):
        poids = gaussian_filter(a, s)
        moyen = np.stack([gaussian_filter(image[..., k] * a, s) for k in range(3)], 2) / np.maximum(poids, 1e-3)[..., None]
        zone = (a == 0) & (poids > 1e-3)
        if s == 2:
            fond = image[..., :3].copy()
        fond[zone] = moyen[zone]
    image[..., :3] = np.where(a[..., None] > 0, image[..., :3], fond)
    srgb = np.clip(image[..., :3], 0, 1) ** (1 / 2.2)
    Image.fromarray(np.round(np.dstack([srgb, a]) * 255).astype(np.uint8)).save(SORTIE / "rameau_couleur.png")
    Image.fromarray(np.round(normale * 255).astype(np.uint8)).save(SORTIE / "rameau_normale.png")
    print("rameau")


def taches():
    """Bruit commun du shader : R grandes taches, V moyennes, B fines, coulures en alpha."""
    c = [bruit(1, 10, 1.1), bruit(4, 60, 1.0), bruit(30, 400, 0.6), bruit(3, 200, 0.8, (0.6, 9.0))]
    Image.fromarray(np.round(np.dstack(c)[::2, ::2] * 255).astype(np.uint8)).save(SORTIE / "taches.png")
    print("taches")


if __name__ == "__main__":
    for matiere in (bitume, beton, enduit, metal_peint, tole, terre, ecorce, rameau, taches):
        matiere()
