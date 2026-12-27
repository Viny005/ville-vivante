import hashlib
import json
import unittest
from pathlib import Path

RACINE = Path(__file__).resolve().parents[1]
FONDS = RACINE / "prototypes/ville_3d/ambiances/fichiers"


class TestAmbiances(unittest.TestCase):
    def test_chaque_fond_a_sa_fiche_son_empreinte_et_ses_credits(self):
        registre = json.loads((RACINE / "ressources/registre.json").read_text(encoding="utf-8"))["ressources"]
        guide = (RACINE / "docs/AMBIANCES_PAR_ZONE.md").read_text(encoding="utf-8")
        fiches = [r for r in registre if r["genre"] == "fond_sonore"]
        inscrits = {f["chemin"]: (f["octets"], f["sha256"]) for r in fiches for f in r["fichiers"]}
        presents = {f.relative_to(RACINE).as_posix(): (f.stat().st_size, hashlib.sha256(f.read_bytes()).hexdigest()) for f in FONDS.glob("*.ogg")}
        self.assertTrue(presents)
        self.assertEqual(inscrits, presents)
        for fiche in fiches:
            self.assertEqual(fiche["licence"], "CC0-1.0")
            for credit in fiche["attribution"].split(" ; "):
                self.assertIn(credit, guide)


if __name__ == "__main__":
    unittest.main()
