"""Lecture, retouche et écriture d'un fichier GLB, avec numpy seulement.

Chaque bufferView est gardée à part, en octets. On ajoute des données à la fin,
puis `nettoyer` retire tout ce que la scène n'utilise plus.
"""
import json
import struct

import numpy as np

TYPES = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
CODES = {np.dtype(t): c for c, t in TYPES.items()}
TAILLES = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT2': 4, 'MAT3': 9, 'MAT4': 16}
# Extensions obligatoires que l'outil sait garder telles quelles.
CONNUES = {'KHR_materials_clearcoat', 'KHR_materials_specular', 'KHR_materials_emissive_strength', 'KHR_materials_ior'}


class ErreurGlb(ValueError):
    """Fichier que l'outil ne sait pas traiter sans risque."""


def textures_de(matiere):
    """Tous les liens de texture d'une matière, extensions comprises."""
    liens = []

    def visiter(valeur):
        if isinstance(valeur, dict):
            for cle, v in valeur.items():
                if cle.endswith('Texture') and isinstance(v, dict) and 'index' in v:
                    liens.append(v)
                else:
                    visiter(v)
        elif isinstance(valeur, list):
            for v in valeur:
                visiter(v)

    visiter({c: v for c, v in matiere.items() if c != 'extras'})
    return liens


class Glb:
    def __init__(self, j, vues):
        self.j = j
        self.vues = vues

    # ---------- lecture ----------
    @classmethod
    def lire(cls, chemin):
        with open(chemin, 'rb') as f:
            return cls.depuis_octets(f.read())

    @classmethod
    def depuis_octets(cls, b):
        if len(b) < 20 or b[:4] != b'glTF' or struct.unpack_from('<I', b, 4)[0] != 2:
            raise ErreurGlb('ce fichier n\'est pas un GLB version 2')
        fin = min(struct.unpack_from('<I', b, 8)[0], len(b))
        o, j, corps = 12, None, b''
        while o + 8 <= fin:
            longueur, genre = struct.unpack_from('<II', b, o)
            morceau = b[o + 8:o + 8 + longueur]
            if genre == 0x4E4F534A:
                j = json.loads(morceau.decode('utf-8'))
            elif genre == 0x004E4942 and not corps:
                corps = morceau
            o += 8 + longueur
        if j is None:
            raise ErreurGlb('partie JSON absente')
        inconnues = set(j.get('extensionsRequired', [])) - CONNUES
        if inconnues:
            raise ErreurGlb('extensions obligatoires non prises en charge : ' + ', '.join(sorted(inconnues)))
        if len(j.get('buffers', [])) > 1 or any('uri' in x for x in j.get('buffers', [])):
            raise ErreurGlb('données placées hors du fichier')
        if any('bufferView' not in im for im in j.get('images', [])):
            raise ErreurGlb('image placée hors du fichier')
        vues = []
        for v in j.get('bufferViews', []):
            d = v.get('byteOffset', 0)
            vues.append(corps[d:d + v['byteLength']])
        return cls(j, vues)

    def _tableau(self, vue, decalage, code, n, nombre):
        t = np.dtype(TYPES[code])
        pas = self.j['bufferViews'][vue].get('byteStride', 0) or t.itemsize * n
        return np.ndarray((nombre, n), t, buffer=self.vues[vue], offset=decalage, strides=(pas, t.itemsize)).copy()

    def accesseur(self, i):
        """Valeurs d'un accesseur, une ligne par élément. Les entiers normalisés deviennent des flottants."""
        a = self.j['accessors'][i]
        n, code, nombre = TAILLES[a['type']], a['componentType'], a['count']
        if 'bufferView' in a:
            v = self._tableau(a['bufferView'], a.get('byteOffset', 0), code, n, nombre)
        else:
            v = np.zeros((nombre, n), TYPES[code])
        s = a.get('sparse')
        if s:
            ou, quoi = s['indices'], s['values']
            rangs = self._tableau(ou['bufferView'], ou.get('byteOffset', 0), ou['componentType'], 1, s['count'])[:, 0]
            v[rangs.astype(np.int64)] = self._tableau(quoi['bufferView'], quoi.get('byteOffset', 0), code, n, s['count'])
        if a.get('normalized') and v.dtype != np.float32:
            v = np.maximum(v.astype(np.float32) / np.iinfo(v.dtype).max, -1)
        return v

    # ---------- ajout ----------
    def _ajouter_vue(self, octets, cible=None):
        vue = {'buffer': 0, 'byteLength': len(octets)}
        if cible:
            vue['target'] = cible
        self.j.setdefault('bufferViews', []).append(vue)
        self.vues.append(octets)
        return len(self.vues) - 1

    def ajouter_accesseur(self, tableau, genre, cible=34962, bornes=False):
        t = np.ascontiguousarray(tableau)
        if t.ndim == 1:
            t = t[:, None]
        a = {'bufferView': self._ajouter_vue(t.tobytes(), cible), 'componentType': CODES[t.dtype],
             'count': len(t), 'type': genre}
        if bornes:
            a['min'] = [float(x) for x in t.min(0)]
            a['max'] = [float(x) for x in t.max(0)]
        self.j.setdefault('accessors', []).append(a)
        return len(self.j['accessors']) - 1

    def ajouter_texture(self, octets, mime, nom, echantillonneur=None):
        self.j.setdefault('images', []).append({'bufferView': self._ajouter_vue(octets), 'mimeType': mime, 'name': nom})
        t = {'source': len(self.j['images']) - 1}
        if echantillonneur:
            self.j.setdefault('samplers', []).append(echantillonneur)
            t['sampler'] = len(self.j['samplers']) - 1
        self.j.setdefault('textures', []).append(t)
        return len(self.j['textures']) - 1

    # ---------- nettoyage ----------
    def retirer_noeuds(self, gardes):
        """Retire les noeuds vides. `gardes` : indices à conserver même vides."""
        noeuds = self.j.get('nodes', [])
        utiles = {i for i, n in enumerate(noeuds) if 'mesh' in n or 'camera' in n or n.get('extensions')} | set(gardes)
        for peau in self.j.get('skins', []):
            utiles.update(peau['joints'])
            if 'skeleton' in peau:
                utiles.add(peau['skeleton'])
        for animation in self.j.get('animations', []):
            utiles.update(c['target']['node'] for c in animation['channels'] if 'node' in c['target'])
        for scene in self.j.get('scenes', []):
            utiles.update(scene.get('nodes', []))
        parent = {e: i for i, n in enumerate(noeuds) for e in n.get('children', [])}
        for i in list(utiles):
            while i in parent:
                i = parent[i]
                utiles.add(i)
        carte = {a: b for b, a in enumerate(sorted(utiles))}
        self.j['nodes'] = [noeuds[a] for a in sorted(utiles)]
        for n in self.j['nodes']:
            enfants = [carte[e] for e in n.pop('children', []) if e in carte]
            if enfants:
                n['children'] = enfants
        for scene in self.j.get('scenes', []):
            if 'nodes' in scene:
                scene['nodes'] = [carte[i] for i in scene['nodes']]
        for peau in self.j.get('skins', []):
            peau['joints'] = [carte[i] for i in peau['joints']]
            if 'skeleton' in peau:
                peau['skeleton'] = carte[peau['skeleton']]
        for animation in self.j.get('animations', []):
            for c in animation['channels']:
                if 'node' in c['target']:
                    c['target']['node'] = carte[c['target']['node']]

    def _garder(self, cle, utiles):
        """Réduit une liste du JSON et rend la correspondance ancien -> nouveau."""
        ordre = sorted(utiles)
        if ordre:
            self.j[cle] = [self.j[cle][i] for i in ordre]
        else:
            self.j.pop(cle, None)
        return {a: b for b, a in enumerate(ordre)}

    def nettoyer(self):
        j = self.j
        carte = self._garder('meshes', {n['mesh'] for n in j.get('nodes', []) if 'mesh' in n})
        for n in j.get('nodes', []):
            if 'mesh' in n:
                n['mesh'] = carte[n['mesh']]
        primitives = [p for m in j.get('meshes', []) for p in m['primitives']]

        carte = self._garder('materials', {p['material'] for p in primitives if 'material' in p})
        for p in primitives:
            if 'material' in p:
                p['material'] = carte[p['material']]
        liens = [t for m in j.get('materials', []) for t in textures_de(m)]
        carte = self._garder('textures', {t['index'] for t in liens})
        for t in liens:
            t['index'] = carte[t['index']]
        for cle, champ in (('images', 'source'), ('samplers', 'sampler')):
            carte = self._garder(cle, {t[champ] for t in j.get('textures', []) if champ in t})
            for t in j.get('textures', []):
                if champ in t:
                    t[champ] = carte[t[champ]]

        carte = self._garder('skins', {n['skin'] for n in j.get('nodes', []) if 'skin' in n})
        for n in j.get('nodes', []):
            if 'skin' in n:
                n['skin'] = carte[n['skin']]

        # Accesseurs : (objet qui contient le lien, clé du lien).
        usages = []
        for p in primitives:
            usages += [(p['attributes'], c) for c in p['attributes']]
            usages += [(t, c) for t in p.get('targets', []) for c in t]
            if 'indices' in p:
                usages.append((p, 'indices'))
        usages += [(s, 'inverseBindMatrices') for s in j.get('skins', []) if 'inverseBindMatrices' in s]
        for animation in j.get('animations', []):
            usages += [(s, c) for s in animation['samplers'] for c in ('input', 'output')]
        carte = self._garder('accessors', {o[c] for o, c in usages})
        for o, c in usages:
            o[c] = carte[o[c]]

        usages = [(a, 'bufferView') for a in j.get('accessors', []) if 'bufferView' in a]
        usages += [(a['sparse'][c], 'bufferView') for a in j.get('accessors', []) if 'sparse' in a
                   for c in ('indices', 'values')]
        usages += [(im, 'bufferView') for im in j.get('images', [])]
        utiles = sorted({o[c] for o, c in usages})
        carte = self._garder('bufferViews', utiles)
        self.vues = [self.vues[i] for i in utiles]
        for o, c in usages:
            o[c] = carte[o[c]]

    # ---------- écriture ----------
    def octets(self):
        corps = bytearray()
        for vue, donnees in zip(self.j.get('bufferViews', []), self.vues):
            corps += b'\0' * (-len(corps) % 4)
            vue['byteOffset'], vue['byteLength'] = len(corps), len(donnees)
            corps += donnees
        corps += b'\0' * (-len(corps) % 4)
        self.j['buffers'] = [{'byteLength': len(corps)}]
        texte = json.dumps(self.j, separators=(',', ':'), ensure_ascii=False).encode('utf-8')
        texte += b' ' * (-len(texte) % 4)
        return (b'glTF' + struct.pack('<II', 2, 28 + len(texte) + len(corps))
                + struct.pack('<II', len(texte), 0x4E4F534A) + texte
                + struct.pack('<II', len(corps), 0x004E4942) + bytes(corps))
