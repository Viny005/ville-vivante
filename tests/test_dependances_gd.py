import contextlib
import io
import json
import re
import tempfile
import unittest
from pathlib import Path

from tools.dependances_gd import CONNUES, PROJET, RACINE, aretes, calcules, comparer, cycles, declarer, developper, ecarts, genre, lire, lire_affichage, lire_connues, main


class DependancesTests(unittest.TestCase):
    def projet(self, fichiers):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        for nom, texte in fichiers.items():
            chemin = Path(tmp.name) / nom
            chemin.parent.mkdir(parents=True, exist_ok=True)
            chemin.write_text(texte, encoding="utf-8")
        self.dossier = tmp.name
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
        self.assertEqual(s["a/regle.gd"]["calculees"], [])                                  # user:// : ignoré, pas listé

    def test_chargement_calcule_compte_a_part(self):
        s = self.projet({"registre.gd": 'func m(nom):\n\treturn load("res://reglages/%s.gd" % nom)\nfunc n(c):\n\treturn load(c)\n'})
        self.assertEqual(s["registre.gd"]["charge"], [])
        self.assertEqual(s["registre.gd"]["calculees"], [(2, 'load("res://reglages/%s.gd" % nom)'), (4, "load(c)")])
        self.assertEqual(calcules(s, ("regle",)), [("registre.gd", 'load("res://reglages/%s.gd" % nom)', 2), ("registre.gd", "load(c)", 4)])
        self.assertEqual(calcules(s, ("scene",)), [])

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

    def test_constante_du_meme_script(self):
        s = self.projet({
            "prix.gd": 'extends RefCounted\nconst CHEMIN := "res://rue.gd"\nconst DOSSIER = "res://modeles/"\nconst MODELE: String = DOSSIER + "taxi.glb"\n'
                       'func f():\n\treturn [load(CHEMIN), preload(MODELE), load(DOSSIER + "moto.glb"), load(INCONNUE)]\n',
            "rue.gd": 'extends Node3D\nconst Prix = preload("res://prix.gd")\n',
        })
        self.assertEqual(s["prix.gd"]["charge"], ["rue.gd", "modeles/taxi.glb", "modeles/moto.glb"])
        self.assertEqual(s["prix.gd"]["calculees"], [(6, "load(INCONNUE)")])
        self.assertEqual([(a, b) for a, b, _ in ecarts(s)], [("prix.gd", "modeles/moto.glb"), ("prix.gd", "modeles/taxi.glb"), ("prix.gd", "rue.gd")])
        self.assertEqual(cycles(s), [["prix.gd", "rue.gd"]])

    def test_nom_reaffecte_ou_hors_de_sa_fonction_non_suivi(self):
        s = self.projet({
            "a.gd": 'var chemin := "res://b.gd"\nfunc f():\n\tchemin = autre()\n\treturn load(chemin)\n',
            "c.gd": 'func f():\n\tvar chemin := "res://b.gd"\n\treturn load(chemin)\nfunc g(chemin):\n\treturn load(chemin)\n',
            "b.gd": "",
        })
        self.assertEqual((s["a.gd"]["charge"], s["a.gd"]["calculees"]), ([], [(4, "load(chemin)")]))
        self.assertEqual((s["c.gd"]["charge"], s["c.gd"]["calculees"]), (["b.gd"], [(5, "load(chemin)")]))

    def test_var_declaree_deux_fois_masquee_ou_reaffectee_par_self(self):
        s = self.projet({
            "a.gd": 'var chemin := "res://b.gd"\nfunc f():\n\tself.chemin = "res://c.gd"\n\treturn load(chemin)\n',
            "d.gd": 'func f():\n\tvar c := "res://b.gd"\n\treturn c\nfunc g(x):\n\tvar c := "res://c.gd"\n\tc = x\n\treturn load(c)\n',
            "e.gd": 'var chemin := "res://b.gd"\nconst AUTRE := "res://b.gd"\nfunc f(n, chemin):\n\treturn load(chemin)\n'
                    'func g():\n\tfor AUTRE in h():\n\t\tload(AUTRE)\n',
            "b.gd": "", "c.gd": "extends Node3D\n",
        })
        self.assertEqual((s["a.gd"]["charge"], s["a.gd"]["calculees"]), ([], [(4, "load(chemin)")]))
        self.assertEqual((s["d.gd"]["charge"], s["d.gd"]["calculees"]), ([], [(7, "load(c)")]))
        self.assertEqual((s["e.gd"]["charge"], s["e.gd"]["calculees"]), ([], [(4, "load(chemin)"), (7, "load(AUTRE)")]))

    def test_constante_qui_cite_une_constante_declaree_apres(self):
        s = self.projet({"a.gd": 'const MODELE := DOSSIER + "taxi.glb"\nconst DOSSIER := "res://modeles/"\nconst T = preload(MODELE)\n'})
        self.assertEqual((s["a.gd"]["charge"], s["a.gd"]["calculees"]), (["modeles/taxi.glb"], []))

    def test_autres_fonctions_de_chargement(self):
        s = self.projet({
            "prix.gd": 'func f(c):\n\tResourceLoader.load_threaded_request("res://rue.tscn")\n\tResourceLoader.load_threaded_request(c)\n'
                       '\tget_tree().change_scene_to_file("res://ville.tscn")\n\tarbre.change_scene_to_file(c)\n'
                       'func change_scene_to_file(c):\n\tpass\n',
        })
        self.assertEqual(s["prix.gd"]["charge"], ["rue.tscn", "ville.tscn"])
        self.assertEqual(s["prix.gd"]["calculees"], [(3, "load_threaded_request(c)"), (5, "change_scene_to_file(c)")])
        self.assertEqual([(a, b) for a, b, _ in ecarts(s)], [("prix.gd", "rue.tscn"), ("prix.gd", "ville.tscn")])

    def test_motif_reduit_a_une_liste_seulement_dans_la_boucle(self):
        dossier = {"reglages/joueur.gd": "", "reglages/scene.gd": "extends Node3D\n"}
        tout, charge = ["reglages/joueur.gd", "reglages/scene.gd"], 'load("res://reglages/%s.gd" % d)'
        cas = {
            "hors_boucle.gd": f'const D := ["joueur"]\nstatic func module(d):\n\treturn {charge}\nstatic func noms():\n\tfor d in D:\n\t\tprint(d)\n',
            "apres_boucle.gd": f'const D := ["joueur"]\nfunc m(d):\n\tif d:\n\t\tfor d in D:\n\t\t\tprint(d)\n\t\t{charge}\n',
            "liste_var.gd": f'var D := ["joueur"]\nfunc _init():\n\tD.append("scene")\nfunc m():\n\tfor d in D:\n\t\t{charge}\n',
            "liste_var_seule.gd": f'var D := ["joueur"]\nfunc m():\n\tfor d in D:\n\t\t{charge}\n',
            "liste_lue_ailleurs.gd": f'const D := ["joueur"]\nfunc m(D):\n\tfor d in D:\n\t\t{charge}\n',
            "liste_double.gd": f'func m():\n\tconst D := ["joueur"]\n\tfor d in D:\n\t\t{charge}\nfunc n():\n\tconst D := ["scene"]\n\treturn D\n',
            "boucle_reaffectee.gd": f'const D := ["joueur"]\nfunc m(x):\n\tfor d in D:\n\t\td = x\n\t\t{charge}\n',
            "autre_iterable.gd": f'const D := ["joueur"]\nfunc m(x):\n\tfor d in D:\n\t\tfor d in x.keys():\n\t\t\t{charge}\n',
        }
        reduits = {
            "dans_boucle.gd": f'const D := ["joueur", "absent"]\nfunc m(x):\n\tfor d in D:\n\t\tif x:\n\n\t\t\t{charge}\n\tfor e in D:\n\t\tprint(e)\n',
            "en_tete.gd": f'func m():\n\tfor d: String in ["joueur"]:\n\t\t{charge}\n',
            "une_ligne.gd": f'func m():\n\tfor d in ["joueur"]: {charge}\n',
        }
        s = self.projet({**dossier, **cas, **reduits})
        for nom in cas:                                    # dans le doute : tout le dossier, donc l'écart est vu
            self.assertEqual((nom, s[nom]["charge"], s[nom]["calculees"]), (nom, tout, []))
            self.assertIn((nom, "reglages/scene.gd"), [e[:2] for e in ecarts(s)])
        for nom in reduits:
            self.assertEqual((nom, s[nom]["charge"]), (nom, ["reglages/joueur.gd"]))

    def test_pourcent_double_et_motif_a_deux_formats(self):
        fichiers = ["a%/x.gd", "ab/x.gd", "a/x/x.gd", "a/x/y.gd", "a/z/y.gd"]
        self.assertEqual(developper("a%%/%s.gd", fichiers), ["a%/x.gd"])                     # « %% » est un « % », pas un joker
        self.assertEqual(developper("a%%/%s.gd", fichiers, ["x"]), ["a%/x.gd"])
        self.assertEqual(developper("a/%s/%s.gd", fichiers, ["x"]), ["a/x/x.gd", "a/x/y.gd", "a/z/y.gd"])    # deux formats : borne haute

    def test_motif_developpe_en_fichiers_existants(self):
        s = self.projet({
            "reglages/registre.gd": 'const DOMAINES := ["joueur","tarifs","absent"]\nfunc m():\n\tfor domaine in DOMAINES:\n'
                                    '\t\tvar chemin := "res://reglages/%s.gd" % domaine\n\t\tif ResourceLoader.exists(chemin):\n\t\t\tload(chemin)\n',
            "reglages/joueur.gd": "", "reglages/tarifs.gd": "", "reglages/schema.gd": "", "reglages/sous/autre.gd": "",
            "taxi.gd": 'extends Node3D\nconst DOSSIER := "res://modeles/%s.glb"\nfunc f(n):\n\treturn [load(DOSSIER % n), load("res://rien/%s.glb" % n)]\n',
            "modeles/taxi.glb": "", "modeles/moto.glb": "", "modeles/moto.glb.import": "", "modeles/roues/roue.glb": "",
        })
        self.assertEqual(s["reglages/registre.gd"]["charge"], ["reglages/joueur.gd", "reglages/tarifs.gd"])    # la liste écrite, pas tout le dossier
        self.assertEqual(s["reglages/registre.gd"]["calculees"], [])
        self.assertEqual(s["taxi.gd"]["charge"], ["modeles/moto.glb", "modeles/taxi.glb"])                    # borne haute, sans les sous-dossiers
        self.assertEqual(s["taxi.gd"]["motifs"], ["modeles/moto.glb", "modeles/taxi.glb"])
        self.assertEqual(s["taxi.gd"]["calculees"], [(4, 'load("res://rien/%s.glb" % n)')])                   # rien ne correspond : non suivi

    def test_cycle_par_un_motif(self):
        s = self.projet({
            "registre.gd": 'func m(nom):\n\treturn load("res://reglages/%s.gd" % nom)\n',
            "reglages/tarifs.gd": 'const R = preload("res://registre.gd")\n',
        })
        self.assertEqual(cycles(s), [["registre.gd", "reglages/tarifs.gd"]])

    def test_resource_loader(self):
        s = self.projet({
            "prix.gd": 'func f(c):\n\treturn [ResourceLoader.load("res://rue.gd"), ResourceLoader.load("res://taxi.glb", "PackedScene", 0), ResourceLoader.load(c)]\n'
                       'func g(c):\n\treturn [charger.load("res://x.gd"), ResourceLoader.exists("res://y.gd"), load("uid://abc")]\nfunc load(c):\n\tpass\n',
            "rue.gd": "extends Node3D\n",
        })
        self.assertEqual(s["prix.gd"]["charge"], ["rue.gd", "taxi.glb"])
        self.assertEqual(s["prix.gd"]["calculees"], [(2, "load(c)"), (4, 'load("uid://abc")')])
        self.assertEqual([(a, b) for a, b, _ in ecarts(s)], [("prix.gd", "rue.gd"), ("prix.gd", "taxi.glb")])

    def test_class_name(self):
        s = self.projet({
            "prix.gd": "class_name Prix\nextends RefCounted\n",
            "tarif.gd": 'extends Prix\nconst Rue = preload("res://rue.gd")\nconst Taxi = preload("res://taxi.glb")\n',
            "rue.gd": "class_name Rue extends Node3D\n",
            "trottoir.gd": "extends Rue\n",
            "course.gd": 'func f():\n\treturn [Prix.new(), "Rue", autre.Rue]\n',
            "depart.gd": "func f():\n\treturn Rue.new()\n",
        })
        self.assertEqual([genre(s, n) for n in ("prix.gd", "tarif.gd", "rue.gd", "trottoir.gd")], ["regle", "regle", "scene", "scene"])
        self.assertEqual([(a, b) for a, b, _ in ecarts(s)], [("depart.gd", "rue.gd"), ("tarif.gd", "rue.gd"), ("tarif.gd", "taxi.glb")])
        self.assertIn(("tarif.gd", "prix.gd"), aretes(s))
        self.assertEqual(s["course.gd"]["charge"], ["prix.gd"])

    def test_diese_dans_une_chaine_et_chaine_sur_plusieurs_lignes(self):
        s = self.projet({
            "prix.gd": 'extends RefCounted\nfunc f(n):\n\tvar s := "#%s" % n; var R = load("res://rue.gd")\n'
                       '\treturn Color(\'#fff\') if n else preload("res://taxi.glb")  # preload("res://non.gd")\n'
                       'const AIDE := """\n\tload("res://faux.gd")  # pas du code\n"""\nconst E := "a\\"#"; const S = preload("res://suite.gd")\n'
                       'func g():\n\treturn preload("res://a" + "b.glb")\n',
            "rue.gd": "extends Node3D\n",
        })
        self.assertEqual(s["prix.gd"]["charge"], ["rue.gd", "taxi.glb", "suite.gd", "ab.glb"])
        self.assertEqual(s["prix.gd"]["calculees"], [])

    def test_chaine_triple_qui_contient_un_guillemet(self):
        s = self.projet({"prix.gd": 'const A := """ "\nload("res://faux.glb") """\nconst B := \'\'\' \'\nload(x) \'\'\'\n'})
        self.assertEqual((s["prix.gd"]["charge"], s["prix.gd"]["calculees"]), ([], []))

    def test_extends_sur_deux_lignes(self):
        s = self.projet({"rue.gd": "extends \\\n\tNode3D\n", "carte.gd": 'extends \\\n\t"rue.gd"\n', "prix.gd": "# extends Node3D\nvar x := 1\n"})
        self.assertEqual([s[n]["base"] for n in ("rue.gd", "carte.gd", "prix.gd")], ["Node3D", "rue.gd", "RefCounted"])
        self.assertEqual([genre(s, n) for n in ("rue.gd", "carte.gd", "prix.gd")], ["scene", "scene", "regle"])

    def test_scenes_et_ressources_dans_le_graphe(self):
        s = self.projet({
            "a.gd": 'extends Node3D\nconst S = preload("res://b.tscn")\n',
            "b.gd": 'extends Node3D\nconst A = preload("res://a.gd")\n',
            "b.tscn": '[gd_scene load_steps=4 format=3]\n\n[ext_resource type="Script" path="res://b.gd" id="1"]\n'
                      '[ext_resource type="PackedScene" uid="uid://x" path="res://c.tscn" id="2"]\n[ext_resource type="Texture2D" path="res://t.png" id="3"]\n',
            "c.tscn": "[gd_scene format=3]\n",
            "d.tres": '[gd_resource type="Resource" format=3]\n[ext_resource type="Script" path="res://prix.gd" id="1"]\n',
            "prix.gd": 'const D = preload("res://d.tres")\nconst S = preload("res://c.tscn")\n',
        })
        self.assertEqual(s["b.tscn"]["charge"], ["b.gd", "c.tscn"])
        self.assertEqual([genre(s, n) for n in ("b.tscn", "d.tres", "a.gd")], ["ressource", "ressource", "scene"])
        self.assertEqual(cycles(s), [["a.gd", "b.gd", "b.tscn"], ["d.tres", "prix.gd"]])
        self.assertEqual(ecarts(s), [("prix.gd", "c.tscn", "ressource d'affichage")])

    def test_ext_resource_sans_path_ignore(self):
        s = self.projet({"a/b.tscn": '[gd_scene format=3]\n[ext_resource type="Script" uid="uid://abc" id="1"]\n'
                                     '[ext_resource type="Script" path="c.gd" id="2"]\n', "a/c.gd": ""})
        self.assertEqual(s["a/b.tscn"]["charge"], ["a/c.gd"])
        self.assertEqual(aretes(s), [("a/b.tscn", "a/c.gd")])

    def test_script_sans_scene_qui_fabrique_des_noeuds(self):
        s = self.projet({
            "objets.gd": "extends RefCounted\nstatic func pied():\n\tvar m := BoxMesh.new()\n\tvar n := Node3D.new()\n\treturn MeshInstance3D.new()\n",
            "lampe.gd": 'extends "objets.gd"\n',
            "matiere.gd": "extends RefCounted\nfunc f():\n\treturn [StandardMaterial3D.new(), autre.Node3D.new()]\n",
            "prix.gd": 'const Objets = preload("res://objets.gd")\nconst Matiere = preload("res://matiere.gd")\n',
            "test_objets.gd": "extends SceneTree\nfunc f():\n\treturn Node.new()\n",
        })
        self.assertEqual([genre(s, n) for n in ("objets.gd", "lampe.gd", "matiere.gd", "prix.gd", "test_objets.gd")], ["scene", "scene", "regle", "regle", "outil"])
        self.assertEqual(ecarts(s), [("prix.gd", "objets.gd", "fabrique des nœuds (MeshInstance3D, Node3D)")])

    def test_liste_connue_en_deux_parties_et_cliquet(self):
        s = self.projet({"style.gd": 'func r(c):\n\treturn load(dossier().path_join(c))\n', "prix.gd": 'const T = preload("res://t.png")\n',
                         "rue.gd": "extends Node3D\nfunc r(c):\n\treturn load(c)\n"})
        self.assertEqual(calcules(s, ("regle",)), [("style.gd", "load(dossier().path_join(c))", 2)])
        connues = Path(self.dossier) / "connues.json"

        def controle(donnees):
            connues.write_text(json.dumps(donnees), encoding="utf-8")
            with contextlib.redirect_stdout(io.StringIO()) as sortie:
                code = main(["--projet", self.dossier, "--connues", str(connues)])
            return code, sortie.getvalue()

        ecart = {"de": "prix.gd", "vers": "t.png", "raison": "r"}
        calcule = {"de": "style.gd", "expression": "load(dossier().path_join(c))", "raison": "r"}
        self.assertEqual(lire_connues(connues), ([], []))                                   # fichier absent
        self.assertEqual(controle({"ecarts": [ecart], "calcules": [calcule]})[0], 0)
        code, sortie = controle([ecart])                                                    # ancien format : une liste d'écarts
        self.assertEqual(code, 1)
        self.assertEqual(lire_connues(connues), ([ecart], []))                              # ses écarts sont gardés
        self.assertIn("dont 0 hors liste connue.\n  prix.gd -> t.png", sortie)
        self.assertIn("NOUVEAU style.gd:2 : load(dossier().path_join(c))", sortie)
        self.assertIn("  rue.gd:3 (scene) : load(c)", sortie)                               # listé, mais hors du cliquet
        code, sortie = controle({"ecarts": [ecart], "calcules": [calcule, {"de": "prix.gd", "expression": "load(x)", "raison": "r"}]})
        self.assertEqual(code, 1)
        self.assertIn("CORRIGÉ prix.gd : load(x)", sortie)
        self.assertEqual(controle({"ecarts": [], "calcules": [calcule]})[0], 1)

    def test_script_d_affichage_declare(self):
        fichiers = {"apparence/matieres.gd": 'extends RefCounted\nconst PEAU = preload("res://apparence/peau.gdshader")\n',
                    "apparence/peau.gdshader": "", "rue.gd": 'extends Node3D\nconst M = preload("res://apparence/matieres.gd")\n'}
        connues = Path(tempfile.mkdtemp()) / "connues.json"
        self.addCleanup(lambda: (connues.unlink(missing_ok=True), connues.parent.rmdir()))

        def controle(fichiers, affichage):
            self.projet(fichiers)
            connues.write_text(json.dumps({"ecarts": [], "calcules": [], "affichage": affichage}), encoding="utf-8")
            with contextlib.redirect_stdout(io.StringIO()) as sortie:
                code = main(["--projet", self.dossier, "--connues", str(connues)])
            return code, sortie.getvalue()

        declare = [{"script": "apparence/matieres.gd", "raison": "pose des shaders"}]
        code, sortie = controle(fichiers, [])                                               # sans déclaration : un écart
        self.assertEqual(code, 1)
        self.assertIn("NOUVEAU apparence/matieres.gd -> apparence/peau.gdshader", sortie)
        code, sortie = controle(fichiers, declare)                                          # déclaré : compté avec les scènes
        self.assertEqual(code, 0)
        self.assertIn("  apparence/matieres.gd : présent", sortie)
        self.assertEqual(genre(declarer(self.projet(fichiers), declare), "apparence/matieres.gd"), "scene")
        code, sortie = controle({"rue.gd": "extends Node3D\n"}, declare)                    # pas encore là : pas d'échec
        self.assertEqual(code, 0)
        self.assertIn("  apparence/matieres.gd : pas encore dans le projet", sortie)
        self.assertEqual(controle(fichiers, [{"script": "apparence/matieres.gd", "raison": " "}])[0], 1)   # sans raison : refusé
        code, sortie = controle({**fichiers, "prix.gd": 'const M = preload("res://apparence/matieres.gd")\n'}, declare)
        self.assertEqual(code, 1)                                                           # une règle qui le charge reste un écart
        self.assertIn("NOUVEAU prix.gd -> apparence/matieres.gd : script d'affichage déclaré", sortie)
        code, sortie = controle({**fichiers, "prix.gd": 'const T = preload("res://apparence/peau.gdshader")\n'}, declare)
        self.assertEqual(code, 1)                                                           # la déclaration ne couvre que son script
        self.assertIn("NOUVEAU prix.gd -> apparence/peau.gdshader", sortie)
        connues.write_text(json.dumps([]), encoding="utf-8")
        self.assertEqual(lire_affichage(connues), [])                                       # ancien format : aucune déclaration

    def test_comparaison_avec_la_liste_connue(self):
        trouves = [("a.gd", "b.gd", ""), ("c.gd", "d.gd", "")]
        connus = [{"de": "a.gd", "vers": "b.gd"}, {"de": "e.gd", "vers": "f.gd"}]
        self.assertEqual(comparer(trouves, connus), ([("c.gd", "d.gd")], [("e.gd", "f.gd")]))


class JeuTests(unittest.TestCase):
    """Le jeu lui-même : aucun cycle, aucun écart ni chargement calculé dans une règle hors de la liste connue."""

    @classmethod
    def setUpClass(cls):
        cls.declares = lire_affichage(CONNUES)
        cls.scripts = declarer(lire(RACINE / PROJET), cls.declares)
        cls.ecarts_connus, cls.calcules_connus = lire_connues(CONNUES)

    def test_le_jeu_est_lu(self):
        self.assertGreater(len(self.scripts), 50)
        self.assertIn("world.gd", self.scripts)
        self.assertEqual(self.scripts["main.tscn"]["charge"], ["monde_interface.gd"])

    def test_aucun_cycle(self):
        self.assertEqual(cycles(self.scripts), [])

    def test_le_registre_des_reglages_charge_les_domaines_de_sa_liste(self):
        """La liste n'est pas figée ici : ajouter une page de réglages est normal. Elle est lue dans registre.gd."""
        source = (RACINE / PROJET / "reglages/registre.gd").read_text(encoding="utf-8")
        domaines = re.findall(r'"(\w+)"', re.search(r"^const DOMAINES\b[^=]*=\s*\[(.*?)\]", source, re.M | re.S).group(1))
        for actuel in ("affichage", "consequences", "joueur", "mission", "passants", "secteurs", "tarifs", "vehicules"):
            self.assertIn(actuel, domaines)
        registre = self.scripts["reglages/registre.gd"]
        self.assertEqual(sorted(registre["motifs"]), sorted(f"reglages/{d}.gd" for d in domaines))
        self.assertEqual(sorted(set(registre["charge"]) - {"reglages/schema.gd"}), sorted(f"reglages/{d}.gd" for d in domaines))

    def test_classement_de_l_interface(self):
        self.assertEqual(genre(self.scripts, "interface/composants/objets.gd"), "scene")    # RefCounted, mais fabrique des nœuds 3D
        self.assertEqual(genre(self.scripts, "interface/style.gd"), "regle")                # son chargement calculé est dans la liste connue
        self.assertIn(("interface/style.gd", "load(dossier().path_join(chemin))"), [c[:2] for c in calcules(self.scripts, ("regle",))])

    def test_aucune_regle_ne_charge_d_affichage_hors_liste(self):
        nouveaux, disparus = comparer(ecarts(self.scripts), self.ecarts_connus)
        self.assertEqual(nouveaux, [], "une règle charge de l'affichage : la corriger, ou l'ajouter à tools/dependances_connues.json avec sa raison")
        self.assertEqual(disparus, [], "écart corrigé : le retirer de tools/dependances_connues.json")

    def test_aucun_chargement_calcule_dans_une_regle_hors_liste(self):
        nouveaux, disparus = comparer(calcules(self.scripts, ("regle",)), self.calcules_connus, "expression")
        self.assertEqual(nouveaux, [], "une règle charge par un chemin calculé : l'écrire en toutes lettres, ou l'ajouter à tools/dependances_connues.json avec sa raison")
        self.assertEqual(disparus, [], "chargement corrigé : le retirer de tools/dependances_connues.json")

    def test_chaque_ecart_connu_a_une_raison(self):
        for e in self.ecarts_connus + self.calcules_connus + self.declares:
            self.assertTrue(e.get("raison", "").strip(), e)

    def test_le_controle_reussit_sur_le_jeu(self):
        with contextlib.redirect_stdout(io.StringIO()):
            self.assertEqual(main([]), 0)


if __name__ == "__main__":
    unittest.main()
