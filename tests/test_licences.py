import re
import unittest
from pathlib import Path

RACINE = Path(__file__).resolve().parents[1]
DOCUMENTS = ("LICENSE", "RESSOURCES_TIERCES.md", "CONTRIBUTING.md")


def lire(nom):
    return (RACINE / nom).read_text(encoding="utf-8")


class TestLicences(unittest.TestCase):
    def test_titulaire_et_exclusion_des_tiers(self):
        licence = lire("LICENSE")
        self.assertIn("Copyright (c) 2026 Merveil Kamadjou", licence)
        self.assertIn("ne couvre pas les ressources de tiers", licence)

    def test_chemins_cites_existent(self):
        for nom in DOCUMENTS[1:]:
            texte = lire(nom)
            liens = re.findall(r"\]\((?!https?:)([^)#]+)\)", texte)
            chemins = re.findall(r"`((?:prototypes|docs|ressources|scripts)/[^`]+)`", texte)
            self.assertTrue(liens)
            for chemin in liens + chemins:
                with self.subTest(document=nom, chemin=chemin):
                    self.assertTrue(any(RACINE.glob(chemin.rstrip("/"))))

    def test_chaque_police_est_declaree(self):
        texte = lire("RESSOURCES_TIERCES.md")
        for police in (RACINE / "prototypes/ville_3d/interface/polices").glob("*.ttf"):
            self.assertIn(police.name, texte)

    def test_aucune_adresse_electronique(self):
        for nom in DOCUMENTS:
            self.assertNotRegex(lire(nom), r"[\w.+-]+@[\w-]+\.\w+")


if __name__ == "__main__":
    unittest.main()
