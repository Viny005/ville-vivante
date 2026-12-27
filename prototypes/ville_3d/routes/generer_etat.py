"""Fabrique etat_chaussee.webp, la carte d'usure de la rue. Original, aucune photo.

    pip install numpy scipy pillow
    python prototypes/ville_3d/routes/generer_etat.py

512 x 8192 pixels pour 10,24 m sur 178 m, environ 2 cm par pixel.
  R  rang des nids-de-poule : le réglage F2 fait apparaître les plus hauts d'abord
  V  reprises : 0,5 = goudron d'origine, plus bas = reprise récente, plus haut = délavée
  B  sable et poussière posés sur le goudron
  A  fissures, remplies de sable sur les photos d'Akwa
Même graine, même image. Le shader chaussee.gdshader fait le reste.
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import gaussian_filter, zoom
from scipy.spatial import cKDTree

L, H = 512, 8192
MX, MZ = 10.24 / L, 178.0 / H
rng = np.random.default_rng(23710)


def lisse(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def bruit(sx, sz):
    """Bruit adouci, sx et sz en mètres ; raccordé dans le sens de la rue."""
    pas = max(1, int(min(sx / MX, sz / MZ) / 3))
    a = rng.standard_normal((H // pas + 1, L // pas + 1))
    a = gaussian_filter(a, (sz / MZ / pas, sx / MX / pas), mode=("wrap", "reflect"))
    a = zoom(a, (H / a.shape[0], L / a.shape[1]), order=1)
    bas, haut = np.percentile(a[::7, ::5], (1, 99))
    return np.clip((a - bas) / (haut - bas), 0, 1).astype(np.float32)


x = ((np.arange(L) + 0.5) * MX - 5.12).astype(np.float32)[None, :]
z = ((np.arange(H) + 0.5) * MZ - 89.0).astype(np.float32)[:, None]
fin, moyen, large = bruit(0.07, 0.07), bruit(0.35, 0.5), bruit(1.4, 4.0)

# Nids-de-poule : près des bords et sous les roues, jamais ronds.
trous = np.zeros((H, L), np.float32)
for k in range(74):
    cz = -86 + 172 * (k + rng.random()) / 74
    bord = rng.random() < 0.6
    cx = rng.choice([-1, 1]) * (rng.uniform(3.1, 4.15) if bord else rng.uniform(0.7, 2.6))
    rx, rz = rng.uniform(0.16, 0.46), rng.uniform(0.2, 0.75)
    j0, j1 = int((cz - 1.6 + 89) / MZ), int((cz + 1.6 + 89) / MZ)
    j0, j1 = max(j0, 0), min(j1, H)
    zone = slice(j0, j1)
    d = np.hypot((x - cx) / rx, (z[zone] - cz) / rz) + (moyen[zone] - 0.5) * 1.1 + (fin[zone] - 0.5) * 0.35
    trous[zone] = np.maximum(trous[zone], rng.uniform(0.35, 1.0) * np.clip(1.25 - d, 0, 1))

# Reprises de goudron rectangulaires et tranchées de réseaux.
reprises = Image.new("L", (L, H), 128)
joints = Image.new("L", (L, H), 0)
stylo, trait = ImageDraw.Draw(reprises), ImageDraw.Draw(joints)


def rectangle(cx, cz, lx, lz, valeur):
    biais = rng.uniform(-0.04, 0.04, 8)
    coins = [(cx - lx, cz - lz), (cx + lx, cz - lz), (cx + lx, cz + lz), (cx - lx, cz + lz)]
    points = [((a + biais[2 * i] + 5.12) / MX, (b + biais[2 * i + 1] + 89) / MZ) for i, (a, b) in enumerate(coins)]
    stylo.polygon(points, fill=int(valeur))
    trait.line(points + points[:1], fill=120, width=1)


for k in range(42):
    rectangle(rng.uniform(-3.7, 3.7), rng.uniform(-86, 86), rng.uniform(0.25, 1.1), rng.uniform(0.3, 1.9),
              rng.uniform(66, 104) if rng.random() < 0.6 else rng.uniform(150, 185))
for cz in (-66.0, -37.5, 8.5, 37.0, 74.5):
    rectangle(0, cz, 4.6, rng.uniform(0.22, 0.38), rng.uniform(70, 170))
reprises = np.asarray(reprises.filter(ImageFilter.GaussianBlur(1.1)), np.float32) / 255

# Fissures : longues lignes errantes avec branches, et plaques de faïençage.
trait = ImageDraw.Draw(joints)


def fissure(px, pz, angle, longueur, largeur):
    points = [(px, pz)]
    while longueur > 0:
        pas = rng.uniform(0.06, 0.2)
        angle += rng.normal(0, 0.34)
        angle *= 0.93
        px, pz = px + np.sin(angle) * pas, pz + np.cos(angle) * pas
        points.append((px, pz))
        longueur -= pas
        if rng.random() < 0.05 and largeur > 1:
            fissure(px, pz, angle + rng.choice([-1, 1]) * rng.uniform(0.6, 1.2), rng.uniform(0.3, 1.6), 1)
    trait.line([((a + 5.12) / MX, (b + 89) / MZ) for a, b in points], fill=int(rng.uniform(150, 255)), width=largeur)


for k in range(95):
    fissure(rng.uniform(-4.2, 4.2), rng.uniform(-88, 84), rng.normal(0, 0.5), rng.uniform(1.0, 9.0), 2 if rng.random() < 0.3 else 1)
fissures = np.asarray(joints.filter(ImageFilter.GaussianBlur(0.7)), np.float32) / 255
graines = np.stack([rng.uniform(-5.2, 5.2, 34000), rng.uniform(-89, 89, 34000)], 1)
ici = np.stack(np.broadcast_arrays(x + (moyen - 0.5) * 0.3, z + (fin - 0.5) * 0.06), -1).reshape(-1, 2)
d = cKDTree(graines).query(ici, k=2, workers=-1)[0].reshape(H, L, 2)
plaques = lisse(0.66, 0.84, 0.65 * large + 0.35 * moyen)
fissures = np.maximum(fissures, (1 - lisse(0.0, 0.022, d[..., 1] - d[..., 0])) * plaques * 0.8)
# Lignes interrompues, plus fines par endroits.
fissures *= 0.35 + 0.65 * lisse(0.25, 0.6, 0.5 * fin + 0.5 * moyen)
# Le tour des trous est toujours fissuré.
fissures = np.maximum(fissures, (1 - lisse(0.0, 0.03, d[..., 1] - d[..., 0])) * lisse(0.02, 0.2, trous) * 0.7)

# Sable : voile par plaques, étiré par les roues, retenu par les fissures.
trainees = bruit(0.05, 2.2)
sable = 0.55 * lisse(0.45, 0.95, large) * (0.45 + 0.55 * trainees) + 0.35 * lisse(0.55, 0.95, moyen) * trainees
sable = np.clip(sable + 0.5 * gaussian_filter(fissures, 1.6) * lisse(0.35, 0.7, large), 0, 1)

image = np.stack([trous, reprises, sable, np.clip(fissures, 0, 1)], -1)
Image.fromarray(np.round(np.clip(image, 0, 1) * 255).astype(np.uint8), "RGBA").save(
    Path(__file__).parent / "etat_chaussee.webp", quality=82, method=4, exact=True)
