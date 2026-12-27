"""Chaque modèle d'animal livré a sa fiche de provenance et la bonne empreinte."""
import hashlib
import json
import unittest
from pathlib import Path

RACINE = Path(__file__).resolve().parents[1]
MODELES = RACINE / "prototypes/ville_3d/animaux/modeles"


class RegistreDesAnimaux(unittest.TestCase):
    def test_chaque_modele_a_sa_fiche_et_son_empreinte(self):
        registre = json.loads((RACINE / "ressources/registre.json").read_text(encoding="utf-8"))
        fiches = [r for r in registre["ressources"] if r["id"].startswith("ville-vivante:animal-")]
        inscrits = {f["chemin"]: (f["octets"], f["sha256"]) for r in fiches for f in r["fichiers"]}
        livres = {str(f.relative_to(RACINE).as_posix()): (f.stat().st_size, hashlib.sha256(f.read_bytes()).hexdigest())
                  for f in MODELES.glob("*.scn")}
        self.assertEqual(4, len(livres))
        self.assertEqual(livres, inscrits)
        for fiche in fiches:
            self.assertTrue((RACINE / fiche["source"]).is_file())
            self.assertTrue(fiche["auteur"] and fiche["licence"] and fiche["modifications"])


if __name__ == "__main__":
    unittest.main()
