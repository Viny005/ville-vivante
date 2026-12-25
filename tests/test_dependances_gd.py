import json
import tempfile
import unittest
from pathlib import Path

from tools.dependances_gd import CONNUES, PROJET, RACINE, aretes, comparer, cycles, ecarts, genre, lire


class DependancesTests(unittest.TestCase):
    def projet(self, fichiers):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        for nom, texte in fichiers.items():
            chemin = Path(tmp.name) / nom
            chemin.parent.mkdir(parents=True, exist_ok=True)
            chemin.write_text(texte, encoding="utf-8")
        return lire(tmp.name)

    def test_genres_par_classe_de_base(self):
        s = self.projet({
            "prix.gd": "extends RefCounted\n",
            "sans_extends.gd": "var x := 1\n",
            "rue.gd": "extends Node3D\n",
            "ecrans/base.gd": "extends Control\n",
            "ecrans/carte.gd": 'extends "base.gd"\n',
            "test_prix.gd": "extends SceneTree\n",
        })
        self.assertEqual([genre(s, n) for n in ("prix.gd", "sans_extends.gd", "rue.gd", "ecrans/carte.gd", "test_prix.gd")],
                         ["regle", "regle", "scene", "scene", "outil"])

    def test_chemins_relatifs_absolus_et_commentaires(self):
        s = self.projet({
            "a/regle.gd": 'const B = preload("../b.gd")\nconst C = preload("res://a/c.gd")\n# const D = preload("res://d.gd")\n'
                          'func f():\n\treturn load("user://sauvegarde.json")\n',
            "b.gd": "", "a/c.gd": "", "d.gd": "",
        })
        self.assertEqual(s["a/regle.gd"]["charge"], ["b.gd", "a/c.gd"])

    def test_chargement_calcule_compte_a_part(self):
        s = self.projet({"registre.gd": 'func m(nom):\n\treturn load("res://reglages/%s.gd" % nom)\nfunc n(c):\n\treturn load(c)\n'})
        self.assertEqual(s["registre.gd"]["charge"], [])
        self.assertEqual(s["registre.gd"]["calculees"], 2)

    def test_regle_qui_charge_une_scene_ou_un_modele(self):
        s = self.projet({
            "prix.gd": 'const Rue = preload("res://rue.gd")\nconst Taxi = preload("res://modeles/taxi.glb")\nconst D = preload("res://prix.json")\n',
            "rue.gd": 'extends Node3D\nconst Prix = preload("res://prix.gd")\n',
        })
        self.assertEqual([(a, b) for a, b, _ in ecarts(s)], [("prix.gd", "modeles/taxi.glb"), ("prix.gd", "rue.gd")])
        self.assertEqual(cycles(s), [["prix.gd", "rue.gd"]])

    def test_scene_peut_charger_une_regle(self):
        s = self.projet({"prix.gd": "", "rue.gd": 'extends Node3D\nconst Prix = preload("prix.gd")\n'})
        self.assertEqual(ecarts(s), [])
        self.assertEqual(cycles(s), [])
        self.assertEqual(aretes(s), [("rue.gd", "prix.gd")])

    def test_comparaison_avec_la_liste_connue(self):
        trouves = [("a.gd", "b.gd", ""), ("c.gd", "d.gd", "")]
        connus = [{"de": "a.gd", "vers": "b.gd"}, {"de": "e.gd", "vers": "f.gd"}]
        self.assertEqual(comparer(trouves, connus), ([("c.gd", "d.gd")], [("e.gd", "f.gd")]))


class JeuTests(unittest.TestCase):
    """Le jeu lui-même : aucun cycle, aucun écart hors de la liste connue."""

    def setUp(self):
        self.scripts = lire(RACINE / PROJET)
        self.connus = json.loads(CONNUES.read_text(encoding="utf-8"))

    def test_le_jeu_est_lu(self):
        self.assertGreater(len(self.scripts), 50)
        self.assertIn("world.gd", self.scripts)

    def test_aucun_cycle(self):
        self.assertEqual(cycles(self.scripts), [])

    def test_aucune_regle_ne_charge_d_affichage_hors_liste(self):
        nouveaux, disparus = comparer(ecarts(self.scripts), self.connus)
        self.assertEqual(nouveaux, [], "une règle charge de l'affichage : la corriger, ou l'ajouter à tools/dependances_connues.json avec sa raison")
        self.assertEqual(disparus, [], "écart corrigé : le retirer de tools/dependances_connues.json")

    def test_chaque_ecart_connu_a_une_raison(self):
        for e in self.connus:
            self.assertTrue(e.get("raison", "").strip(), e)


if __name__ == "__main__":
    unittest.main()
