"""Contrôles de l'outil d'allègement, sur de petits modèles fabriqués ici.

    python -m unittest discover -s tools/allegement -v
"""
import io
import sys
import tempfile
import unittest
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
import allegement  # noqa: E402
from allegement import PROFILS, Scene, alleger, lire_morceaux, mesurer, simplifier  # noqa: E402
from glb import ErreurGlb, Glb  # noqa: E402


def sphere(n=16, rayon=1.0):
    """Sphère avec couture de texture, comme un modèle exporté."""
    v, u = np.mgrid[0:n + 1, 0:n + 1] / n
    a, b = u.ravel() * 2 * np.pi, v.ravel() * np.pi
    normales = np.stack([np.sin(b) * np.cos(a), np.cos(b), np.sin(b) * np.sin(a)], 1).astype(np.float32)
    i = (np.arange(n)[:, None] * (n + 1) + np.arange(n)).ravel()
    tri = np.concatenate([np.stack([i, i + 1, i + n + 1], 1), np.stack([i + 1, i + n + 2, i + n + 1], 1)])
    return normales * rayon, normales, np.stack([u.ravel(), v.ravel()], 1).astype(np.float32), tri


def vide():
    return Glb({'asset': {'version': '2.0'}, 'scene': 0, 'scenes': [{'nodes': [0]}], 'nodes': [{'name': 'racine', 'children': []}],
                'meshes': [], 'materials': [], 'accessors': [], 'bufferViews': []}, [])


def ajouter(g, nom, matiere, parent=0, formes=(), peau=None, **noeud):
    p, n, uv, tri = sphere()
    a = {'POSITION': g.ajouter_accesseur(p, 'VEC3', bornes=True), 'NORMAL': g.ajouter_accesseur(n, 'VEC3'),
         'TEXCOORD_0': g.ajouter_accesseur(uv, 'VEC2')}
    if peau is not None:
        a['JOINTS_0'] = g.ajouter_accesseur(np.zeros((len(p), 4), np.uint8), 'VEC4')
        a['WEIGHTS_0'] = g.ajouter_accesseur(np.tile(np.float32([1, 0, 0, 0]), (len(p), 1)), 'VEC4')
        noeud['skin'] = peau
    primitive = {'attributes': a, 'indices': g.ajouter_accesseur(tri.astype(np.uint16).ravel(), 'SCALAR', 34963),
                 'material': matiere}
    maille = {'name': nom, 'primitives': [primitive]}
    if formes:
        primitive['targets'] = [{'POSITION': g.ajouter_accesseur(p * .1, 'VEC3', bornes=True)} for _ in formes]
        maille['extras'] = {'targetNames': list(formes)}
    g.j['meshes'].append(maille)
    g.j['nodes'].append({'name': nom, 'mesh': len(g.j['meshes']) - 1, **noeud})
    rang = len(g.j['nodes']) - 1
    g.j['nodes'][parent].setdefault('children', []).append(rang)
    return rang


def matiere(g, nom, couleur=(1, 1, 1, 1), image=None, **reste):
    pbr = {'baseColorFactor': list(couleur), 'metallicFactor': 0, 'roughnessFactor': .5}
    if image is not None:
        tampon = io.BytesIO()
        image.save(tampon, 'PNG')
        pbr['baseColorTexture'] = {'index': g.ajouter_texture(tampon.getvalue(), 'image/png', nom)}
    g.j['materials'].append({'name': nom, 'pbrMetallicRoughness': pbr, **reste})
    return len(g.j['materials']) - 1


def vehicule():
    g = vide()
    peinture = matiere(g, 'peinture', image=Image.new('RGB', (64, 64), (200, 160, 20)))
    noir, chrome = matiere(g, 'plastique_noir', (.01, .01, .01, 1)), matiere(g, 'chrome', (.7, .7, .7, 1))
    vitre = matiere(g, 'vitre', (.02, .03, .03, .24), alphaMode='BLEND')
    ajouter(g, 'caisse', peinture, formes=['degat_avant'])
    ajouter(g, 'bas_de_caisse', noir, translation=[0, -1, 0], scale=[2, 1, 1])
    ajouter(g, 'pare_chocs', chrome, formes=['degat_avant'], translation=[0, 0, 3])
    ajouter(g, 'parebrise', vitre)
    ajouter(g, 'volant', noir)
    roue = ajouter(g, 'roue_avant_g', noir, translation=[1, 0, 2], rotation=[0, .70710678, 0, .70710678])
    ajouter(g, 'roue_avant_g_jante', chrome, parent=roue, translation=[.2, 0, 0])
    return g


def personnage():
    g = vide()
    g.j['nodes'].append({'name': 'os'})
    g.j['nodes'][0]['children'].append(1)
    g.j['skins'] = [{'joints': [1], 'inverseBindMatrices': g.ajouter_accesseur(np.eye(4, dtype=np.float32).reshape(1, 16), 'MAT4', None)}]
    temps = g.ajouter_accesseur(np.float32([0, 1]), 'SCALAR', None, bornes=True)
    places = g.ajouter_accesseur(np.zeros((2, 3), np.float32), 'VEC3', None)
    g.j['animations'] = [{'name': 'Repos', 'samplers': [{'input': temps, 'output': places}],
                          'channels': [{'sampler': 0, 'target': {'node': 1, 'path': 'translation'}}]}]
    peau = matiere(g, 'essai_peau', image=Image.new('RGB', (64, 64), (90, 60, 40)))
    haut = matiere(g, 'essai_haut', image=Image.new('RGB', (64, 32), (20, 60, 160)), doubleSided=True)
    bas = matiere(g, 'essai_bas', image=Image.new('RGB', (32, 32), (60, 60, 60)), doubleSided=True)
    dents = matiere(g, 'essai_dents', image=Image.new('RGB', (16, 16), (240, 240, 230)))
    ajouter(g, 'essai_corps', peau, peau=0, formes=['clignement', 'sourire'])
    ajouter(g, 'essai_haut', haut, peau=0)
    ajouter(g, 'essai_bas', bas, peau=0)
    ajouter(g, 'essai_teeth_base', dents, peau=0, formes=['clignement', 'sourire'])
    return g


def relire(g):
    return Glb.depuis_octets(g.octets())


def noms(g):
    return {n.get('name') for n in g.j['nodes']}


def points_monde(g):
    """Les trois sommets de chaque triangle, dans le repère du monde."""
    scene, morceaux = Scene(g), []
    for m in lire_morceaux(g, scene, set()):
        w = scene.monde(m.noeud)
        p = m.attributs['POSITION'] @ w[:3, :3].T + w[:3, 3]
        morceaux.append(p[m.triangles].reshape(-1, 9))
    return np.concatenate(morceaux).astype(np.float32)


def ecart_max(a, b):
    """Plus grand écart entre un triangle de `a` et le triangle le plus proche dans `b`."""
    return max(float(np.abs(a[i:i + 64, None] - b[None]).max(2).min(1).max()) for i in range(0, len(a), 64))


class LectureEcriture(unittest.TestCase):
    def test_aller_retour(self):
        g = vehicule()
        avant = points_monde(g)
        h = relire(g)
        self.assertEqual(mesurer(h)['surfaces'], 7)
        np.testing.assert_allclose(points_monde(h), avant)

    def test_accesseur_creux(self):
        g = vide()
        rangs = g._ajouter_vue(np.uint16([1, 3]).tobytes())
        valeurs = g._ajouter_vue(np.float32([[1, 2, 3], [4, 5, 6]]).tobytes())
        g.j['accessors'].append({'componentType': 5126, 'count': 5, 'type': 'VEC3', 'sparse': {
            'count': 2, 'indices': {'bufferView': rangs, 'componentType': 5123}, 'values': {'bufferView': valeurs}}})
        attendu = np.zeros((5, 3))
        attendu[1], attendu[3] = (1, 2, 3), (4, 5, 6)
        np.testing.assert_array_equal(g.accesseur(0), attendu)

    def test_fichier_refuse(self):
        with self.assertRaises(ErreurGlb):
            Glb.depuis_octets(b'pas un modele, juste du texte')
        g = vehicule()
        g.j['extensionsRequired'] = ['KHR_draco_mesh_compression']
        with self.assertRaises(ErreurGlb):
            relire(g)


class VehiculeDePres(unittest.TestCase):
    def setUp(self):
        self.original = vehicule()
        self.pres = relire(alleger(self.original, PROFILS['vehicule'], nom='essai')[0])

    def test_moins_de_surfaces_memes_triangles(self):
        avant, apres = mesurer(self.original), mesurer(self.pres)
        self.assertEqual(avant['triangles'], apres['triangles'])
        # caisse : peinture + matière commune ; pare-brise ; roue et jante réunies.
        self.assertEqual(apres['surfaces'], 4)

    def test_rien_ne_bouge(self):
        avant, apres = points_monde(self.original), points_monde(self.pres)
        self.assertEqual(len(avant), len(apres))
        self.assertLess(ecart_max(avant, apres), 1e-4)
        self.assertLess(ecart_max(apres, avant), 1e-4)

    def test_noms_du_jeu_conserves(self):
        self.assertTrue({'parebrise', 'roue_avant_g', 'caisse'} <= noms(self.pres))
        self.assertTrue({'peinture', 'vitre'} <= {m['name'] for m in self.pres.j['materials']})

    def test_meme_nombre_de_formes_par_surface(self):
        for m in self.pres.j['meshes']:
            self.assertEqual(len({len(p.get('targets', [])) for p in m['primitives']}), 1)

    def test_couleurs_unies_exactes(self):
        commune = next(m for m in self.pres.j['materials'] if m['name'] == 'essai_pres_opaque')
        texture = self.pres.j['textures'][commune['pbrMetallicRoughness']['baseColorTexture']['index']]
        image = Image.open(io.BytesIO(self.pres.vues[self.pres.j['images'][texture['source']]['bufferView']])).convert('RGB')
        roue = next(n for n in self.pres.j['nodes'] if n['name'] == 'roue_avant_g')
        uv = self.pres.accesseur(self.pres.j['meshes'][roue['mesh']]['primitives'][0]['attributes']['TEXCOORD_0'])
        pixels = {image.getpixel((min(int(u * image.width), image.width - 1), min(int(v * image.height), image.height - 1)))
                  for u, v in uv}
        # .01 et .7 en lumière linéaire donnent 25 et 218 en sRGB.
        self.assertEqual(len(pixels), 2)
        for p, attendu in zip(sorted(pixels), (25, 218)):
            self.assertLessEqual(max(abs(c - attendu) for c in p), 1)

    def test_original_intact(self):
        self.assertEqual(mesurer(self.original), mesurer(vehicule()))


class VehiculeDeLoin(unittest.TestCase):
    def setUp(self):
        self.loin, self.rapport = alleger(vehicule(), PROFILS['vehicule'], loin=True, triangles=800, taille=256, nom='essai')
        self.loin = relire(self.loin)

    def test_leger_et_peinture_gardee(self):
        m = mesurer(self.loin)
        self.assertEqual((m['mailles'], m['surfaces']), (1, 2))
        self.assertLessEqual(m['triangles'], 800)
        self.assertGreater(m['triangles'], 200)
        self.assertIn('peinture', {x['name'] for x in self.loin.j['materials']})
        self.assertEqual(self.rapport['retirees'], ['volant'])

    def test_degats_encore_possibles(self):
        self.assertEqual(self.loin.j['meshes'][0]['extras']['targetNames'], ['degat_avant'])


class Personnage(unittest.TestCase):
    def test_de_pres(self):
        g = relire(alleger(personnage(), PROFILS['personnage'], nom='essai')[0])
        m = mesurer(g)
        self.assertEqual(m['triangles'], mesurer(personnage())['triangles'])
        # peau, dents (mêmes formes) et vêtements réunis.
        self.assertEqual(m['surfaces'], 3)
        self.assertEqual(m['animations'], 1)
        cible = g.j['animations'][0]['channels'][0]['target']['node']
        self.assertEqual(g.j['nodes'][cible]['name'], 'os')

    def test_de_loin(self):
        g, rapport = alleger(personnage(), PROFILS['personnage'], loin=True, triangles=600, taille=128, nom='essai')
        g = relire(g)
        m = mesurer(g)
        self.assertEqual((m['surfaces'], m['animations']), (1, 1))
        self.assertLessEqual(m['triangles'], 600)
        self.assertEqual(rapport['retirees'], ['essai_teeth_base'])
        primitive = g.j['meshes'][0]['primitives'][0]
        self.assertNotIn('targets', primitive)
        np.testing.assert_allclose(g.accesseur(primitive['attributes']['WEIGHTS_0']).sum(1), 1)


class Simplification(unittest.TestCase):
    def test_sommets_origine_et_forme(self):
        p, n, uv, tri = sphere(48)
        place, aspect, t = simplifier(p, n, uv, tri, np.zeros(len(p), int), 600)
        self.assertLessEqual(len(t), 600)
        self.assertGreater(len(t), 150)
        self.assertEqual(len(place), len(aspect))
        q = p[place]
        np.testing.assert_allclose(np.linalg.norm(q, axis=1), 1, atol=1e-5)
        # Les faces regardent toujours vers le même côté que dans l'original.
        def dehors(points, faces):
            a, b, c = (points[faces[:, k]] for k in range(3))
            return (np.cross(b - a, c - a) * (a + b + c)).sum(1)
        sens = np.sign(np.median(dehors(p, tri)))
        self.assertGreater(float((dehors(q, t) * sens > 0).mean()), .97)

    def test_modele_deja_leger(self):
        p, n, uv, tri = sphere(6)
        self.assertIs(simplifier(p, n, uv, tri, np.zeros(len(p), int), 10000)[2], tri)


class Commande(unittest.TestCase):
    def test_produire_et_refus_du_dossier_du_jeu(self):
        with tempfile.TemporaryDirectory() as d:
            entree = Path(d) / 'essai.glb'
            entree.write_bytes(vehicule().octets())
            avant = entree.read_bytes()
            self.assertEqual(allegement.main(['produire', str(entree), str(Path(d) / 'sortie'), '--profil', 'vehicule']), 0)
            self.assertEqual({f.name for f in (Path(d) / 'sortie').iterdir()},
                             {'essai_pres.glb', 'essai_loin.glb', 'essai_mesures.json'})
            self.assertEqual(entree.read_bytes(), avant)
            interdit = Path(d) / 'prototypes' / 'ville_3d' / 'modeles'
            self.assertEqual(allegement.main(['produire', str(entree), str(interdit), '--profil', 'vehicule']), 1)
            self.assertFalse(interdit.exists())


if __name__ == '__main__':
    unittest.main()
