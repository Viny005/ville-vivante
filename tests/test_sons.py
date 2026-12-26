import hashlib
import json
import unittest
from pathlib import Path

RACINE = Path(__file__).resolve().parents[1]
SONS = RACINE / "prototypes/ville_3d/sons/fichiers"


class TestSons(unittest.TestCase):
    def test_chaque_son_a_sa_fiche_et_son_empreinte(self):
        registre = json.loads((RACINE / "ressources/registre.json").read_text(encoding="utf-8"))
        inscrits = {f["chemin"]: (f["octets"], f["sha256"]) for r in registre["ressources"] if r["genre"] == "son" for f in r["fichiers"]}
        presents = {f.relative_to(RACINE).as_posix(): (f.stat().st_size, hashlib.sha256(f.read_bytes()).hexdigest()) for f in SONS.iterdir() if f.suffix != ".import"}
        self.assertTrue(presents)
        self.assertEqual(inscrits, presents)

    def test_provenance_renseignee(self):
        registre = json.loads((RACINE / "ressources/registre.json").read_text(encoding="utf-8"))
        for fiche in (r for r in registre["ressources"] if r["genre"] == "son"):
            for champ in ("auteur", "source", "licence"):
                self.assertTrue(fiche[champ].strip(), f"{fiche['id']} : {champ} vide")
            if fiche["licence"].startswith("projet"):
                self.assertIn("LICENSE", fiche["licence"])
                self.assertTrue((RACINE / "LICENSE").is_file())
                self.assertTrue((RACINE / fiche["source"]).is_file())
