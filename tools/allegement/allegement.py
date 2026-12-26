"""Allège un modèle GLB sans toucher à l'original.

    python tools/allegement/allegement.py mesurer  modele.glb [autre.glb ...]
    python tools/allegement/allegement.py produire modele.glb dossier_sortie --profil vehicule
    python tools/allegement/allegement.py comparer avant.png apres.png

`produire` écrit <nom>_pres.glb (mêmes triangles, matières réunies),
<nom>_loin.glb (version simplifiée) et <nom>_mesures.json.
Mode d'emploi : docs/ALLEGEMENT_MODELES.md
"""
import argparse
import copy
import json
import sys
from fnmatch import fnmatchcase
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
from atlas import reduire_images, reunir_matieres  # noqa: E402
from glb import ErreurGlb, Glb, textures_de  # noqa: E402

PROFILS = {
    # Le jeu retrouve la peau et les yeux par leur matière : ne pas les réunir.
    'personnage': {
        'mobiles': [], 'matieres': ['*_peau', '*_yeux'], 'matieres_loin': [],
        'retirer_loin': ['*eyelash*', '*teeth*', '*tongue*'], 'triangles': 6000, 'formes_loin': False},
    # Noms lus par vehicule_realiste.gd : roues, ouvrants, vitres, feux, peinture et plaques.
    'vehicule': {
        'mobiles': ['roue_avant', 'roue_arriere', 'roue_avant_[gd]', 'roue_arriere_[gd]',
                    'porte_avant_[gd]', 'porte_arriere_[gd]', 'porte_*_vitre',
                    'parebrise', 'lunette', 'capot', 'coffre', 'guidon'],
        'matieres': ['peinture', 'feu_rouge', 'ampoule', 'plaque_avant', 'plaque_arriere', 'plaque'],
        'matieres_loin': ['peinture', 'feu_rouge', 'ampoule'],
        'retirer_loin': ['sieges_avant', 'appuis_tete', 'banquette', 'pieds_siege', 'plage_arriere', 'plancher',
                         'planche_de_bord', 'cadrans', 'aerateurs', 'volant', 'colonne_direction', 'levier_vitesse',
                         'pedales', 'retroviseur_interieur', 'montants_interieurs', 'ciel_toit', 'pendentif',
                         'boite_mouchoirs', '*_garniture', 'frein_*', 'phare_*_verre', 'phare_verre'],
        'triangles': 6000, 'formes_loin': True},
}


def correspond(nom, motifs):
    return any(fnmatchcase(nom, m) for m in motifs)


# ---------- scène ----------
def matrice_locale(n):
    if 'matrix' in n:
        return np.array(n['matrix'], float).reshape(4, 4).T
    x, y, z, w = n.get('rotation', (0, 0, 0, 1))
    m = np.eye(4)
    m[:3, :3] = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                          [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                          [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]]) * n.get('scale', (1, 1, 1))
    m[:3, 3] = n.get('translation', (0, 0, 0))
    return m


class Scene:
    def __init__(self, g):
        self.noeuds = g.j.get('nodes', [])
        self.parent = {e: i for i, n in enumerate(self.noeuds) for e in n.get('children', [])}
        self.os = {i for s in g.j.get('skins', []) for i in s['joints']}
        self.animes = {c['target']['node'] for a in g.j.get('animations', []) for c in a['channels']
                       if 'node' in c['target']}
        self.formes_animees = {c['target']['node'] for a in g.j.get('animations', []) for c in a['channels']
                               if 'node' in c['target'] and c['target']['path'] == 'weights'}

    def nom(self, i):
        return self.noeuds[i].get('name', f'noeud_{i}')

    def monde(self, i):
        m = matrice_locale(self.noeuds[i])
        while i in self.parent:
            i = self.parent[i]
            m = matrice_locale(self.noeuds[i]) @ m
        return m

    def ancre(self, i, mobiles):
        """Noeud avec lequel la pièce bouge. (rang, vrai si la pièce est mobile)"""
        while True:
            if i in self.os or i in self.animes or correspond(self.nom(i), mobiles):
                return i, True
            if i not in self.parent:
                return i, False
            i = self.parent[i]


# ---------- géométrie ----------
class Morceau:
    """Une surface du modèle : sommets, triangles, matière et formes (expressions ou dégâts)."""

    def __init__(self, noeud, matiere, attributs, triangles, formes):
        self.noeud, self.matiere, self.triangles = noeud, matiere, triangles
        self.attributs, self.formes = attributs, formes


def lire_morceaux(g, scene, a_part, avec_formes=True):
    resultat = []
    for i, n in enumerate(scene.noeuds):
        if 'mesh' not in n or i in a_part:
            continue
        maille = g.j['meshes'][n['mesh']]
        noms = maille.get('extras', {}).get('targetNames', [])
        for p in maille['primitives']:
            if p.get('mode', 4) != 4 or p.get('extensions'):
                raise ErreurGlb(f'{scene.nom(i)} : surface qui n\'est pas une simple liste de triangles')
            if any(c in p['attributes'] for c in ('JOINTS_1', 'WEIGHTS_1')):
                raise ErreurGlb(f'{scene.nom(i)} : plus de quatre os par sommet')
            a = {c: g.accesseur(v) for c, v in p['attributes'].items()
                 if c in ('POSITION', 'NORMAL', 'TEXCOORD_0', 'COLOR_0', 'JOINTS_0', 'WEIGHTS_0')}
            nombre = len(a['POSITION'])
            if 'NORMAL' not in a:
                raise ErreurGlb(f'{scene.nom(i)} : normales absentes')
            a.setdefault('TEXCOORD_0', np.zeros((nombre, 2), np.float32))
            if 'COLOR_0' in a and a['COLOR_0'].shape[1] == 3:
                a['COLOR_0'] = np.hstack([a['COLOR_0'], np.ones((nombre, 1), np.float32)])
            t = g.accesseur(p['indices'])[:, 0] if 'indices' in p else np.arange(nombre)
            formes = {}
            if avec_formes:
                for k, cible in enumerate(p.get('targets', [])):
                    formes[noms[k] if k < len(noms) else f'forme_{k}'] = {
                        c: g.accesseur(v) for c, v in cible.items() if c in ('POSITION', 'NORMAL')}
            resultat.append(Morceau(i, p.get('material'), a, t.astype(np.int64).reshape(-1, 3), formes))
    return resultat


def deplacer(m, matrice):
    """Exprime le morceau dans le repère d'un autre noeud."""
    if np.allclose(matrice, np.eye(4), atol=1e-9):
        return
    lin = matrice[:3, :3]
    nor = np.linalg.inv(lin).T
    m.attributs['POSITION'] = (m.attributs['POSITION'] @ lin.T + matrice[:3, 3]).astype(np.float32)
    n = m.attributs['NORMAL'] @ nor.T
    longueur = np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)
    m.attributs['NORMAL'] = (n / longueur).astype(np.float32)
    for f in m.formes.values():
        if 'POSITION' in f:
            f['POSITION'] = (f['POSITION'] @ lin.T).astype(np.float32)
        if 'NORMAL' in f:
            f['NORMAL'] = (f['NORMAL'] @ nor.T / longueur).astype(np.float32)
    if np.linalg.det(lin) < 0:
        m.triangles = m.triangles[:, ::-1]


def coller(morceaux):
    """Met bout à bout des morceaux. Rend (attributs, formes, triangles, rang du morceau de chaque sommet)."""
    nombres = [len(m.attributs['POSITION']) for m in morceaux]
    debuts = np.concatenate([[0], np.cumsum(nombres)])
    attributs = {}
    for c in ('POSITION', 'NORMAL', 'TEXCOORD_0', 'COLOR_0', 'JOINTS_0', 'WEIGHTS_0'):
        if not any(c in m.attributs for m in morceaux):
            continue
        if c in ('JOINTS_0', 'WEIGHTS_0') and not all(c in m.attributs for m in morceaux):
            raise ErreurGlb('pièces avec et sans squelette dans le même groupe')
        attributs[c] = np.concatenate([m.attributs[c] if c in m.attributs else np.ones((n, 4), np.float32)
                                       for m, n in zip(morceaux, nombres)])
    noms = list(dict.fromkeys(f for m in morceaux for f in m.formes))
    champs = [c for c in ('POSITION', 'NORMAL') if any(c in f for m in morceaux for f in m.formes.values())]
    formes = {f: {c: np.concatenate([m.formes.get(f, {}).get(c, np.zeros((n, 3), np.float32))
                                     for m, n in zip(morceaux, nombres)]) for c in champs} for f in noms}
    triangles = np.concatenate([m.triangles + d for m, d in zip(morceaux, debuts)])
    return attributs, formes, triangles, np.repeat(np.arange(len(morceaux)), nombres)


def _cles(colonnes):
    """Numérote les lignes identiques. Rend (premier exemplaire, numéro de chaque ligne)."""
    _, premier, numero = np.unique(np.stack(colonnes, 1), axis=0, return_index=True, return_inverse=True)
    return premier, numero.reshape(-1)


def _triangles_restants(cases, triangles):
    """Rangs des triangles qui gardent trois coins distincts, sans doublon de même sens."""
    c = cases[triangles]
    bons = np.flatnonzero((c[:, 0] != c[:, 1]) & (c[:, 1] != c[:, 2]) & (c[:, 2] != c[:, 0]))
    c = c[bons]
    if not len(c):
        return bons
    tourne = (c.argmin(1)[:, None] + np.arange(3)) % 3
    premier, _ = _cles(list(np.take_along_axis(c, tourne, 1).T))
    return bons[np.sort(premier)]


def simplifier(positions, normales, uv, triangles, piece, cible):
    """Réunit les sommets proches, dans une grille dont le pas est réglé pour atteindre `cible`.

    Le sommet gardé dans chaque case est celui qui respecte le mieux les plans voisins (erreur
    quadrique) : c'est un sommet d'origine, donc ses os et ses formes restent exacts. Couleur et
    normale viennent d'un sommet de la même pièce et de la même zone de texture.
    Rend (sommet qui donne la place, sommet qui donne l'aspect, triangles).
    """
    tout = np.arange(len(positions))
    if len(triangles) <= cible:
        return tout, tout, triangles
    p = positions.astype(float)
    mini = p.min(0)
    diagonale = float(np.linalg.norm(p.max(0) - mini)) or 1.0

    def ranger(pas):
        return _cles(list(np.floor((p - mini) / pas).astype(np.int64).T))[1]

    fin, large = diagonale / 4000, diagonale / 4
    for _ in range(14):
        pas = (fin * large) ** .5
        if len(_triangles_restants(ranger(pas), triangles)) > cible:
            fin = pas
        else:
            large = pas
    cases = ranger(large)
    restants = _triangles_restants(cases, triangles)
    if not len(restants):
        raise ValueError('modèle trop petit pour être simplifié à ce point')

    # Erreur quadrique de chaque case : somme des plans des triangles qui la touchent.
    q = p - (mini + p.max(0)) / 2
    a, b, c = (q[triangles[:, k]] for k in range(3))
    n = np.cross(b - a, c - a)
    aire = np.linalg.norm(n, axis=1)
    n = n / np.maximum(aire, 1e-20)[:, None]
    plan = np.column_stack([n, -(n * a).sum(1)])
    produits = (plan[:, :, None] * plan[:, None, :] * aire[:, None, None]).reshape(-1, 16)
    nombre = int(cases.max()) + 1
    coins = cases[triangles]
    somme = np.zeros((nombre, 16))
    for k in range(16):
        somme[:, k] = np.bincount(coins.ravel(), np.repeat(produits[:, k], 3), nombre)
    h = np.column_stack([q, np.ones(len(q))])
    erreur = np.einsum('ni,nij,nj->n', h, somme[cases].reshape(-1, 4, 4), h)
    effectif = np.bincount(cases, minlength=nombre)
    centre = np.column_stack([np.bincount(cases, q[:, k], nombre) for k in range(3)]) / effectif[:, None]
    poids = np.bincount(coins.ravel(), np.repeat(aire, 3), nombre)
    # Sur une surface plane toutes les places se valent : préférer alors le milieu de la case.
    erreur += 1e-3 * poids[cases] * ((q - centre[cases]) ** 2).sum(1)
    # Un sommet hors de tout triangle ne doit pas représenter sa case.
    employe = np.zeros(len(p), bool)
    employe[triangles.ravel()] = True
    ordre = np.lexsort((erreur, ~employe, cases))
    _, debut = np.unique(cases[ordre], return_index=True)
    gagnant = ordre[debut]

    axe = np.abs(normales).argmax(1)
    sens = axe * 2 + (np.take_along_axis(normales, axe[:, None], 1)[:, 0] < 0)
    zone = np.floor(uv * 4).astype(np.int64)
    coins_gardes = triangles[restants]
    utiles, compact = np.unique(coins_gardes, return_inverse=True)
    premier, numero = _cles([cases[utiles], piece[utiles], sens[utiles].astype(np.int64), zone[utiles, 0], zone[utiles, 1]])
    aspect = utiles[premier]
    return gagnant[cases[aspect]], aspect, numero[compact.reshape(-1)].reshape(-1, 3)


# ---------- réunion ----------
def _repetee(m):
    uv = m.attributs['TEXCOORD_0'][np.unique(m.triangles)]
    return bool(len(uv)) and (uv.min() < -.01 or uv.max() > 1.01)


def _trier_matieres(g, morceaux, protegees, loin):
    """Donne à chaque matière sa destination : gardée seule, ou lot commun."""
    destination, repetees, transparentes = {}, set(), []
    for m in morceaux:
        r = m.matiere
        if r is None:
            destination[r] = ('seule', None)
            continue
        matiere = g.j['materials'][r]
        liens = textures_de(matiere)
        if liens and _repetee(m):
            repetees.add(r)
        if any(t.get('texCoord', 0) or t.get('extensions') for t in liens) \
                or 'KHR_materials_unlit' in matiere.get('extensions', {}):
            destination[r] = ('seule', r)
        elif correspond(matiere.get('name', ''), protegees):
            destination[r] = ('seule', r)
        elif matiere.get('alphaMode') == 'BLEND' and not loin:
            destination[r] = ('seule', r)
            transparentes.append(r)
        elif loin:
            destination[r] = ('lot', matiere.get('alphaMode') == 'MASK', True)
        else:
            destination[r] = ('lot', matiere.get('alphaMode') == 'MASK', bool(matiere.get('doubleSided')))
    if not loin:
        for r in repetees:
            destination[r] = ('seule', r)
    return destination, repetees


def alleger(original, profil, loin=False, triangles=None, taille=4096, garder_matieres=(), garder_pieces=(), nom='modele'):
    """Rend (Glb allégé, compte rendu). `original` n'est pas modifié."""
    g = Glb(copy.deepcopy(original.j), list(original.vues))
    scene = Scene(g)
    mobiles = [] if loin else list(profil['mobiles']) + list(garder_pieces)
    protegees = list(profil['matieres_loin' if loin else 'matieres']) + list(garder_matieres)
    rapport = {'retirees': [], 'effets_perdus': [], 'textures_moyennees': [], 'pieces_a_part': []}

    if loin:
        for i, n in enumerate(scene.noeuds):
            if 'mesh' in n and correspond(scene.nom(i), profil['retirer_loin']):
                rapport['retirees'].append(scene.nom(i))
                n.pop('mesh')
                n.pop('skin', None)
        # Les formes animées disparaissent avec les expressions.
        for a in g.j.get('animations', []):
            a['channels'] = [c for c in a['channels'] if c['target']['path'] != 'weights']
        g.j['animations'] = [a for a in g.j.get('animations', []) if a['channels']]
        if not g.j['animations']:
            g.j.pop('animations')
        a_part = set()
    else:
        a_part = {i for i in scene.formes_animees if 'mesh' in scene.noeuds[i]}
        rapport['pieces_a_part'] = [scene.nom(i) for i in sorted(a_part)]

    morceaux = lire_morceaux(g, scene, a_part, not loin or profil['formes_loin'])
    if not morceaux:
        raise ErreurGlb('aucune surface à traiter')
    destination, repetees = _trier_matieres(g, morceaux, protegees, loin)

    lots = {}
    for r, d in destination.items():
        if d[0] == 'lot':
            lots.setdefault(d, []).append(r)
    finale = {r: r for r, d in destination.items() if d[0] == 'seule'}
    zones = {}
    for (_, masque, deux_faces), rangs in lots.items():
        if len(rangs) == 1 and not (loin and (rangs[0] in repetees or g.j['materials'][rangs[0]].get('alphaMode') == 'BLEND')):
            finale[rangs[0]] = rangs[0]
            continue
        titre = f"{nom}_{'loin' if loin else 'pres'}_{'decoupe' if masque else 'opaque'}{'_2f' if deux_faces else ''}"
        commune, z, perdus = reunir_matieres(g, rangs, titre, masque, deux_faces, taille, repetees if loin else ())
        zones.update(z)
        finale.update({r: commune for r in rangs})
        rapport['effets_perdus'] += perdus
        if loin:
            rapport['textures_moyennees'] += [g.j['materials'][r].get('name', str(r)) for r in rangs if r in repetees]

    # Un groupe devient une maille : pièces qui bougent ensemble, ou même squelette.
    groupes = {}
    for m in morceaux:
        n = scene.noeuds[m.noeud]
        if 'skin' in n:
            cle = ('peau', n['skin'], bool(m.formes))
        else:
            cle = ('rigide',) + scene.ancre(m.noeud, mobiles)
        groupes.setdefault(cle, []).append(m)

    total = sum(len(m.triangles) for m in morceaux)
    for cle, membres in groupes.items():
        if cle[0] == 'rigide' and cle[2]:
            hote = cle[1]
        else:
            poids = {}
            for m in membres:
                poids[m.noeud] = poids.get(m.noeud, 0) + len(m.triangles)
            hote = max(poids, key=poids.get)
        if hote in a_part:
            raise ErreurGlb(f'{scene.nom(hote)} : formes animées et pièces attachées, cas non pris en charge')
        peau = scene.noeuds[membres[0].noeud].get('skin')
        if cle[0] == 'rigide':
            inverse = np.linalg.inv(scene.monde(hote))
            for m in membres:
                if m.noeud != hote:
                    deplacer(m, inverse @ scene.monde(m.noeud))
        for i in {m.noeud for m in membres}:
            scene.noeuds[i].pop('mesh', None)
            scene.noeuds[i].pop('skin', None)
            scene.noeuds[i].pop('weights', None)

        attributs, formes, tri, piece = coller(membres)
        place = aspect = np.arange(len(piece))
        if loin and triangles:
            part = max(12, round(triangles * len(tri) / total))
            place, aspect, tri = simplifier(attributs['POSITION'], attributs['NORMAL'], attributs['TEXCOORD_0'],
                                            tri, piece, part)
        # L'UV passe dans l'atlas après la simplification, qui compare des UV d'origine.
        uv = attributs['TEXCOORD_0'].astype(np.float32).copy()
        for k, m in enumerate(membres):
            if m.matiere in zones:
                x, y, w, h = zones[m.matiere]
                ici = piece == k
                uv[ici] = np.clip(uv[ici], 0, 1) * [w, h] + [x, y]
        attributs['TEXCOORD_0'] = uv

        matiere_piece = [finale[m.matiere] for m in membres]
        ordre = list(dict.fromkeys(matiere_piece))
        surface_piece = np.array([ordre.index(r) for r in matiere_piece])
        surface = surface_piece[piece[aspect[tri[:, 0]]]]
        primitives = []
        for s, r in enumerate(ordre):
            t = tri[surface == s]
            if not len(t):
                continue
            sommets, t = np.unique(t, return_inverse=True)
            primitives.append(_ecrire_primitive(g, attributs, formes, place[sommets], aspect[sommets],
                                                t.reshape(-1), r))
        maille = {'name': scene.nom(hote), 'primitives': primitives}
        if formes:
            maille['extras'] = {'targetNames': list(formes)}
            maille['weights'] = [0] * len(formes)
        g.j['meshes'].append(maille)
        scene.noeuds[hote]['mesh'] = len(g.j['meshes']) - 1
        if peau is not None:
            scene.noeuds[hote]['skin'] = peau

    gardes = [i for i in range(len(scene.noeuds)) if correspond(scene.nom(i), mobiles)]
    g.retirer_noeuds(gardes)
    g.nettoyer()
    if loin:
        reduire_images(g, taille)
    return g, rapport


def _ecrire_primitive(g, attributs, formes, place, aspect, indices, matiere):
    a = {}
    for c, v in attributs.items():
        v = v[place if c in ('POSITION', 'JOINTS_0', 'WEIGHTS_0') else aspect]
        if c == 'JOINTS_0':
            v = v.astype(np.uint16)
        else:
            v = v.astype(np.float32)
        a[c] = g.ajouter_accesseur(v, 'VEC2' if c == 'TEXCOORD_0' else 'VEC3' if c in ('POSITION', 'NORMAL') else 'VEC4',
                                   bornes=c == 'POSITION')
    entier = np.uint16 if len(place) < 65535 else np.uint32
    p = {'attributes': a, 'indices': g.ajouter_accesseur(indices.astype(entier), 'SCALAR', 34963)}
    if matiere is not None:
        p['material'] = matiere
    if formes:
        p['targets'] = [{c: g.ajouter_accesseur(v[place if c == 'POSITION' else aspect].astype(np.float32), 'VEC3',
                                                bornes=c == 'POSITION') for c, v in f.items()} for f in formes.values()]
    return p


# ---------- mesures ----------
def mesurer(g):
    """Compte ce que Godot aura à dessiner, une fois par noeud qui montre la maille."""
    m = {'noeuds': len(g.j.get('nodes', [])), 'mailles': 0, 'surfaces': 0, 'triangles': 0, 'sommets': 0}
    for n in g.j.get('nodes', []):
        if 'mesh' not in n:
            continue
        m['mailles'] += 1
        for p in g.j['meshes'][n['mesh']]['primitives']:
            sommets = g.j['accessors'][p['attributes']['POSITION']]['count']
            m['surfaces'] += 1
            m['sommets'] += sommets
            m['triangles'] += (g.j['accessors'][p['indices']]['count'] if 'indices' in p else sommets) // 3
    m['matieres'] = len(g.j.get('materials', []))
    m['images'] = len(g.j.get('images', []))
    m['animations'] = len(g.j.get('animations', []))
    m['ko'] = round(len(g.octets()) / 1024)
    return m


def tableau(lignes):
    colonnes = ['surfaces', 'triangles', 'sommets', 'matieres', 'mailles', 'noeuds', 'images', 'animations', 'ko']
    print('| Modèle | ' + ' | '.join(colonnes) + ' |')
    print('|---' * (len(colonnes) + 1) + '|')
    for nom, m in lignes:
        print(f'| {nom} | ' + ' | '.join(str(m[c]) for c in colonnes) + ' |')


def comparer(avant, apres):
    """Écart entre deux captures, sur 255."""
    a, b = (np.asarray(Image.open(x).convert('RGB'), float) for x in (avant, apres))
    if a.shape != b.shape:
        raise ValueError('les deux images n\'ont pas la même taille')
    e = np.abs(a - b).max(2)
    return {'ecart_moyen': round(float(e.mean()), 3), 'ecart_max': int(e.max()),
            'pixels_differents_pct': round(float((e > 8).mean() * 100), 3)}


def produire(args):
    entree, sortie = Path(args.modele).resolve(), Path(args.sortie).resolve()
    if 'modeles' in sortie.parts and 'prototypes' in sortie.parts:
        raise ValueError('sortie refusée dans les modèles du jeu : leur remplacement est la tâche T-155')
    original = Glb.lire(entree)
    profil, nom = PROFILS[args.profil], entree.stem
    commun = {'garder_matieres': args.garder_matiere, 'garder_pieces': args.garder_piece, 'nom': nom}
    pres, rapport_pres = alleger(original, profil, taille=args.taille_pres, **commun)
    loin, rapport_loin = alleger(original, profil, loin=True, triangles=args.triangles or profil['triangles'],
                                 taille=args.taille_loin, **commun)
    mesures = {'original': mesurer(original), 'pres': mesurer(pres), 'loin': mesurer(loin)}
    if mesures['pres']['triangles'] != mesures['original']['triangles']:
        raise RuntimeError('la version proche a perdu des triangles : rien n\'est écrit')
    sortie.mkdir(parents=True, exist_ok=True)
    (sortie / f'{nom}_pres.glb').write_bytes(pres.octets())
    (sortie / f'{nom}_loin.glb').write_bytes(loin.octets())
    (sortie / f'{nom}_mesures.json').write_text(json.dumps(
        {'modele': nom, 'profil': args.profil, 'mesures': mesures, 'pres': rapport_pres, 'loin': rapport_loin},
        ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
    tableau([(f'{nom} {v}', m) for v, m in mesures.items()])
    if rapport_pres['effets_perdus']:
        print('\nEffets perdus de près, à comparer sur les captures :')
        for e in rapport_pres['effets_perdus']:
            print(' -', e)


def main(arguments=None):
    analyse = argparse.ArgumentParser(description='Réunit les matières et simplifie un modèle GLB.')
    actions = analyse.add_subparsers(dest='action', required=True)
    a = actions.add_parser('mesurer')
    a.add_argument('modeles', nargs='+')
    a = actions.add_parser('produire')
    a.add_argument('modele')
    a.add_argument('sortie')
    a.add_argument('--profil', choices=PROFILS, required=True)
    a.add_argument('--triangles', type=int, help='objectif de la version éloignée')
    a.add_argument('--taille-pres', type=int, default=4096, help='côté maximal des textures réunies, de près')
    a.add_argument('--taille-loin', type=int, default=512, help='côté maximal des textures, de loin')
    a.add_argument('--garder-matiere', action='append', default=[], metavar='MOTIF')
    a.add_argument('--garder-piece', action='append', default=[], metavar='MOTIF')
    a = actions.add_parser('comparer')
    a.add_argument('avant')
    a.add_argument('apres')
    args = analyse.parse_args(arguments)
    try:
        if args.action == 'mesurer':
            tableau([(Path(m).stem, mesurer(Glb.lire(m))) for m in args.modeles])
        elif args.action == 'comparer':
            print(json.dumps(comparer(args.avant, args.apres), ensure_ascii=False))
        else:
            produire(args)
    except (ValueError, RuntimeError, OSError) as erreur:
        print('Erreur :', erreur, file=sys.stderr)
        return 1
    return 0


if __name__ == '__main__':
    sys.exit(main())
