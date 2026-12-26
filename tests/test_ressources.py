import hashlib
import json
import tempfile
import unittest
from pathlib import Path

from tools import telecharger_ressources as t


def description(nom, contenu, hote="https://dl.polyhaven.org/"):
    return {"url": f"{hote}{nom}", "size": len(contenu), "md5": hashlib.md5(contenu).hexdigest()}


class TestTelechargement(unittest.TestCase):
    def setUp(self):
        self._dossier = tempfile.TemporaryDirectory()
        self.sortie = Path(self._dossier.name)
        self.appels = []
        self.fichiers = {
            "Diffuse": {"2k": {"jpg": description("a_diff.jpg", b"couleur")}},
            "nor_gl": {"2k": {"jpg": description("a_nor.jpg", b"normale")}},
            "arm": {"2k": {"jpg": description("a_arm.jpg", b"arm")}},
        }
        self.contenus = {"a_diff.jpg": b"couleur", "a_nor.jpg": b"normale", "a_arm.jpg": b"arm"}

    def tearDown(self):
        self._dossier.cleanup()

    def lire(self, url, limite=None):
        self.appels.append(url)
        if "/files/" in url:
            return json.dumps(self.fichiers).encode()
        return self.contenus[url.rsplit("/", 1)[1]]

    def test_texture_inscrite_avec_licence_et_empreintes(self):
        fiche = t.telecharger({"id": "a", "genre": "texture"}, self.sortie, self.lire)
        self.assertEqual(fiche["licence"], "CC0-1.0")
        self.assertEqual(len(fiche["fichiers"]), 3)
        for f in fiche["fichiers"]:
            self.assertEqual(hashlib.sha256((self.sortie / f["chemin"]).read_bytes()).hexdigest(), f["sha256"])

    def test_fichier_conforme_non_repris(self):
        t.telecharger({"id": "a", "genre": "texture"}, self.sortie, self.lire)
        self.appels.clear()
        t.telecharger({"id": "a", "genre": "texture"}, self.sortie, self.lire)
        self.assertEqual(len(self.appels), 1)

    def test_empreinte_incorrecte_refusee(self):
        self.contenus["a_arm.jpg"] = b"xxx"
        with self.assertRaisesRegex(ValueError, "empreinte"):
            t.telecharger({"id": "a", "genre": "texture"}, self.sortie, self.lire)

    def test_hote_et_chemin_inattendus_refuses(self):
        self.fichiers["Diffuse"]["2k"]["jpg"] = description("a_diff.jpg", b"couleur", "https://exemple.org/")
        with self.assertRaisesRegex(ValueError, "hôte"):
            t.telecharger({"id": "a", "genre": "texture"}, self.sortie, self.lire)
        with self.assertRaisesRegex(ValueError, "chemin"):
            t.destination_sure(self.sortie, "../../ailleurs")
        with self.assertRaisesRegex(ValueError, "identifiant"):
            t.telecharger({"id": "../a", "genre": "texture"}, self.sortie, self.lire)


class TestRegistre(unittest.TestCase):
    def test_registre_du_depot_conforme(self):
        problemes = t.verifier(t.RACINE / "prototypes" / "banc_rendu" / "tiers")
        # Les fichiers tiers ne sont pas versionnés : leur absence est normale ici.
        self.assertEqual([p for p in problemes if not p.startswith("à télécharger")], [])

    def test_ilot_porte_sa_licence(self):
        ilot = json.loads((t.RACINE / "prototypes/banc_rendu/donnees/akwa.json").read_text(encoding="utf-8"))
        self.assertEqual(ilot["licence"], "ODbL-1.0")
        self.assertIn("OpenStreetMap", ilot["attribution"])
        self.assertTrue(all(b["hauteur_source"] in ("overture", "estimee") for b in ilot["batiments"]))


if __name__ == "__main__":
    unittest.main()
