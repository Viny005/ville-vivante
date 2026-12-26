"""Réunit plusieurs matières glTF en une seule, avec des textures communes.

Une couleur unie devient une petite case de l'atlas. Le vernis et le reflet
spéculaire propres à une matière ne tiennent pas dans un atlas : ils sont perdus
et signalés à l'appelant.
"""
import io

import numpy as np
from PIL import Image

MARGE = 4      # pixels répétés autour de chaque case, contre les fuites de couleur
CASE_UNIE = 4  # côté d'une case de couleur unie


def lineaire(s):
    return np.where(s <= .04045, s / 12.92, ((s + .055) / 1.055) ** 2.4)


def srgb(x):
    x = np.clip(x, 0, 1)
    return np.where(x <= .0031308, x * 12.92, 1.055 * x ** (1 / 2.4) - .055)


def _image(g, lien, mode):
    if lien is None:
        return None
    source = g.j['images'][g.j['textures'][lien['index']]['source']]
    im = Image.open(io.BytesIO(g.vues[source['bufferView']]))
    return im.convert('RGBA').convert(mode) if im.mode == 'P' else im.convert(mode)


def _ranger(cases, limite):
    """Range les cases par étagères. Rend (largeur, hauteur, positions) ou None."""
    ordre = sorted(range(len(cases)), key=lambda i: (-cases[i][1], -cases[i][0]))
    largeur = 32
    while largeur <= limite:
        x = y = etage = 0
        places = {}
        for i in ordre:
            w, h = cases[i]
            if w > largeur:
                break
            if x + w > largeur:
                x, y, etage = 0, y + etage, 0
            places[i] = (x, y)
            x, etage = x + w, max(etage, h)
        else:
            if y + etage <= largeur:
                hauteur = 32
                while hauteur < y + etage:
                    hauteur *= 2
                return largeur, hauteur, places
        largeur *= 2
    return None


def _force_emission(m):
    return m.get('extensions', {}).get('KHR_materials_emissive_strength', {}).get('emissiveStrength', 1.0)


def _enregistrer(g, tableau, nom, echantillonneur, sans_perte):
    tampon = io.BytesIO()
    im = Image.fromarray(tableau)
    if sans_perte or tableau.shape[2] == 4:
        im.save(tampon, 'PNG', optimize=True)
        mime = 'image/png'
    else:
        im.save(tampon, 'JPEG', quality=92, subsampling=0)
        mime = 'image/jpeg'
    return {'index': g.ajouter_texture(tampon.getvalue(), mime, nom, echantillonneur)}


def reunir_matieres(g, rangs, nom, masque, deux_faces, limite=4096, moyennes=()):
    """Crée la matière commune aux matières `rangs`.

    `moyennes` : matières dont la texture se répète, ramenées à leur couleur moyenne.
    Rend (rang de la matière, {ancien rang: (x, y, largeur, hauteur) en UV}, effets perdus).
    """
    sources, perdus = [], []
    for r in rangs:
        m = g.j['materials'][r]
        pbr = m.get('pbrMetallicRoughness', {})
        images = [_image(g, pbr.get('baseColorTexture'), 'RGBA'), _image(g, pbr.get('metallicRoughnessTexture'), 'RGB'),
                  _image(g, m.get('normalTexture'), 'RGB'), _image(g, m.get('emissiveTexture'), 'RGB')]
        if r in moyennes:
            images = [None if im is None else im.resize((1, 1), Image.BOX) for im in images]
            images[2] = None
        presentes = [im.size for im in images if im is not None]
        w = max([s[0] for s in presentes] + [CASE_UNIE])
        h = max([s[1] for s in presentes] + [CASE_UNIE])
        sources.append((m, pbr, images, w, h))
        for extension in ('KHR_materials_clearcoat', 'KHR_materials_specular'):
            if extension in m.get('extensions', {}):
                perdus.append(f"{m.get('name', r)} : {extension}")

    echelle = 1.0
    while True:
        tailles = [(max(CASE_UNIE, round(w * echelle)), max(CASE_UNIE, round(h * echelle))) for _, _, _, w, h in sources]
        rangement = _ranger([(w + 2 * MARGE, h + 2 * MARGE) for w, h in tailles], limite)
        if rangement:
            break
        if all(t == (CASE_UNIE, CASE_UNIE) for t in tailles):
            raise ValueError(f'trop de matières pour un atlas de {limite} pixels')
        echelle /= 2
    largeur, hauteur, places = rangement

    emissions = [np.array(m.get('emissiveFactor', [0, 0, 0]), float) * _force_emission(m) for m, *_ in sources]
    force = max([float(e.max()) for e in emissions] + [0.0])
    avec_normales = any(s[2][2] is not None for s in sources)
    base = np.zeros((hauteur, largeur, 4), np.uint8)
    base[..., 3] = 0 if masque else 255
    orm = np.zeros((hauteur, largeur, 3), np.uint8)
    orm[...] = (255, 255, 0)
    normale = np.zeros_like(orm)
    normale[...] = (128, 128, 255)
    lueur = np.zeros_like(orm)

    zones = {}
    for i, (r, (m, pbr, images, _, _)) in enumerate(zip(rangs, sources)):
        w, h = tailles[i]
        x, y = places[i]

        def lire(im, canaux):
            if im is None:
                return np.ones((h, w, canaux), np.float32)
            if im.size != (w, h):
                im = im.resize((w, h), Image.LANCZOS)
            return np.asarray(im, np.float32) / 255

        def poser(cible, valeurs):
            pixels = (np.clip(valeurs, 0, 1) * 255 + .5).astype(np.uint8)
            cible[y:y + h + 2 * MARGE, x:x + w + 2 * MARGE] = np.pad(
                pixels, ((MARGE, MARGE), (MARGE, MARGE), (0, 0)), mode='edge')

        facteur = np.array(pbr.get('baseColorFactor', [1, 1, 1, 1]), np.float32)
        couleur = lire(images[0], 4)
        alpha = couleur[..., 3:] * facteur[3]
        if masque and m.get('alphaMode') == 'MASK':
            # Tous les seuils sont ramenés à 0,5, celui de la matière commune.
            alpha = alpha * .5 / max(m.get('alphaCutoff', .5), 1e-3)
        else:
            alpha = np.ones_like(alpha)
        poser(base, np.concatenate([srgb(lineaire(couleur[..., :3]) * facteur[:3]), alpha], 2))

        rugueux = lire(images[1], 3) * [1, pbr.get('roughnessFactor', 1), pbr.get('metallicFactor', 1)]
        rugueux[..., 0] = 1
        poser(orm, rugueux)

        if images[2] is not None:
            n = lire(images[2], 3) * 2 - 1
            n[..., :2] *= m['normalTexture'].get('scale', 1)
            n /= np.maximum(np.linalg.norm(n, axis=2, keepdims=True), 1e-6)
            poser(normale, n * .5 + .5)
        if force > 0:
            poser(lueur, srgb(lineaire(lire(images[3], 3)) * emissions[i] / force))
        zones[r] = ((x + MARGE) / largeur, (y + MARGE) / hauteur, w / largeur, h / hauteur)

    uni = all(im is None for s in sources for im in s[2])
    if uni:
        # Palette de couleurs unies : ni mélange entre cases, ni perte de compression.
        echantillonneur = {'magFilter': 9728, 'minFilter': 9728, 'wrapS': 33071, 'wrapT': 33071}
    else:
        echantillonneur = {'magFilter': 9729, 'minFilter': 9987, 'wrapS': 33071, 'wrapT': 33071}
    matiere = {'name': nom, 'pbrMetallicRoughness': {
        'baseColorTexture': _enregistrer(g, base if masque else base[..., :3], nom + '_couleur', echantillonneur, uni),
        'metallicRoughnessTexture': _enregistrer(g, orm, nom + '_orm', echantillonneur, uni),
        'metallicFactor': 1, 'roughnessFactor': 1}}
    if avec_normales:
        matiere['normalTexture'] = _enregistrer(g, normale, nom + '_normale', echantillonneur, uni)
    if force > 0:
        matiere['emissiveTexture'] = _enregistrer(g, lueur, nom + '_lueur', echantillonneur, uni)
        matiere['emissiveFactor'] = [min(force, 1.0)] * 3
        if force > 1:
            matiere['extensions'] = {'KHR_materials_emissive_strength': {'emissiveStrength': force}}
            utilisees = g.j.setdefault('extensionsUsed', [])
            if 'KHR_materials_emissive_strength' not in utilisees:
                utilisees.append('KHR_materials_emissive_strength')
    if masque:
        matiere['alphaMode'], matiere['alphaCutoff'] = 'MASK', .5
    if deux_faces:
        matiere['doubleSided'] = True
    g.j['materials'].append(matiere)
    return len(g.j['materials']) - 1, zones, perdus


def reduire_images(g, limite):
    """Ramène les images trop grandes à `limite` pixels de côté."""
    for source in g.j.get('images', []):
        im = Image.open(io.BytesIO(g.vues[source['bufferView']]))
        if max(im.size) <= limite:
            continue
        opaque = im.mode in ('RGB', 'L')
        im = im if opaque else im.convert('RGBA')
        im.thumbnail((limite, limite), Image.LANCZOS)
        tampon = io.BytesIO()
        if opaque:
            im.save(tampon, 'JPEG', quality=88)
        else:
            im.save(tampon, 'PNG', optimize=True)
        source['mimeType'] = 'image/jpeg' if opaque else 'image/png'
        g.vues[source['bufferView']] = tampon.getvalue()
