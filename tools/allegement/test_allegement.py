"""Controle des deux essais apres generation."""
from pathlib import Path
import unittest

from allegement import Modele

BASE = Path(__file__).resolve().parent


class Essai(unittest.TestCase):
    def verifier(self, relatif):
        source = BASE.parents[1] / "prototypes/ville_3d/modeles" / relatif
        original = Modele(source)
        surfaces, triangles = original.bilan()
        for version in ("proche", "loin"):
            with self.subTest(version=version):
                m = Modele(BASE / "essai/glb" / f"{source.stem}_{version}.glb")
                s, t = m.bilan()
                self.assertLess(s, surfaces)
                if version == "proche":
                    self.assertEqual(t, triangles)
                else:
                    self.assertLess(t, triangles)
                self.assertEqual(len(m.data), m.d["buffers"][0]["byteLength"] + (-m.d["buffers"][0]["byteLength"]) % 4)
                for mesh in m.d["meshes"]:
                    for p in mesh["primitives"]:
                        count = len(m.lire(p["attributes"]["POSITION"]))
                        self.assertLess(int(m.lire(p["indices"]).max()), count)
                        self.assertEqual(len(p.get("targets", [])), len(mesh.get("weights", [])))
                        for attrs in [p["attributes"], *p.get("targets", [])]:
                            for i in attrs.values():
                                self.assertEqual(len(m.lire(i)), count)
                for node, ref in zip(m.d["nodes"], original.d["nodes"], strict=True):
                    self.assertEqual({k:v for k,v in node.items() if k != "mesh"},
                                     {k:v for k,v in ref.items() if k != "mesh"})
                for anim, ref in zip(m.d.get("animations", []), original.d.get("animations", []), strict=True):
                    self.assertEqual(anim["channels"], ref["channels"])
                    for a, b in zip(anim["samplers"], ref["samplers"], strict=True):
                        for key in ("input", "output"):
                            self.assertEqual(m.lire(a[key]).tobytes(), original.lire(b[key]).tobytes())

    def test_armand(self):
        self.verifier("personnages/passant_armand.glb")

    def test_moto(self):
        self.verifier("vehicules/moto_taxi.glb")


if __name__ == "__main__":
    unittest.main()
