import unittest

from tools.carte import carte

FICHIERS = [
    ("a/meteo.gd", ["extends Node", "## Pluie et caméra", "func _eteindre_éclair():", "static func pluie_forte():"]),
    ("b/taxi.gd", ["extends Node", "func monter():"]),
]


class Carte(unittest.TestCase):
    def test_sans_mot_une_ligne_par_script(self):
        self.assertEqual(list(carte(FICHIERS)), ["a/meteo.gd (4) Pluie et caméra", "b/taxi.gd (2) extends Node"])

    def test_mot_sans_accent_et_numero_de_ligne(self):
        self.assertEqual(list(carte(FICHIERS, ["camera", "PLUIE"])), ["a/meteo.gd (4) Pluie et caméra\n  4: func pluie_forte"])


if __name__ == "__main__":
    unittest.main()
