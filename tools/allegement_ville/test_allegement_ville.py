"""Tests unitaires pour tools/allegement_ville/verifier.py (T-223)."""

from __future__ import annotations

import json
import tempfile
import unittest
from pathlib import Path

from PIL import Image

from tools.allegement_ville.verifier import comparer_images, verifier_dossier


class TestAllegementVille(unittest.TestCase):
    def _ecrire_image(self, path: Path, color: tuple[int, int, int]) -> None:
        Image.new("RGB", (64, 48), color).save(path, format="PNG")

    def _rapport_valide(self, dossier: Path) -> dict:
        self._ecrire_image(dossier / "avant_basse_v0.png", (120, 125, 130))
        self._ecrire_image(dossier / "apres_basse_v0.png", (121, 125, 130))
        return {
            "environnement": {
                "godot": "4.8-stable",
                "rendu": "forward_plus",
                "gpu": "TestGPU",
                "resolution": "1280x720",
                "headless": False,
            },
            "inventaire_avant": {
                "facades": {"surfaces_couleur": 360, "surfaces_ombre": 360},
                "sol": {"surfaces_couleur": 14, "surfaces_ombre": 14},
                "etals": {"surfaces_couleur": 0, "surfaces_ombre": 0},
                "arbres": {"surfaces_couleur": 50, "surfaces_ombre": 50},
                "cables": {"surfaces_couleur": 10, "surfaces_ombre": 10},
                "pietons": {"surfaces_couleur": 700, "surfaces_ombre": 700},
                "vehicules": {"surfaces_couleur": 800, "surfaces_ombre": 800},
            },
            "inventaire_apres": {
                "facades": {"surfaces_couleur": 190, "surfaces_ombre": 2},
                "sol": {"surfaces_couleur": 10, "surfaces_ombre": 1},
                "etals": {"surfaces_couleur": 0, "surfaces_ombre": 0},
                "arbres": {"surfaces_couleur": 14, "surfaces_ombre": 10},
                "cables": {"surfaces_couleur": 11, "surfaces_ombre": 8},
                "pietons": {"surfaces_couleur": 700, "surfaces_ombre": 700},
                "vehicules": {"surfaces_couleur": 800, "surfaces_ombre": 800},
            },
            "comparaison_vues": {
                "Basse": {
                    "v0": {
                        "appels": 2400,
                        "triangles": 1600000,
                        "rs_cpu_ms": 8.0,
                        "gpu_ms": 20.0,
                        "capture": "avant_basse_v0.png",
                    }
                }
            },
            "parcours_20_vues": {
                "Basse": {
                    "avant": {"nombre_vues": 20, "appels_moy": 2200.0, "rs_cpu_moy_ms": 8.0, "gpu_moy_ms": 20.0},
                    "apres": {"nombre_vues": 20, "appels_moy": 1650.0, "rs_cpu_moy_ms": 6.2, "gpu_moy_ms": 17.5},
                },
                "Moyenne": {
                    "avant": {"nombre_vues": 20, "appels_moy": 2800.0, "rs_cpu_moy_ms": 11.0, "gpu_moy_ms": 30.0},
                    "apres": {"nombre_vues": 20, "appels_moy": 1850.0, "rs_cpu_moy_ms": 7.5, "gpu_moy_ms": 25.0},
                },
            },
        }

    def test_comparer_images_identiques_et_ecart(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            d = Path(tmp)
            a = d / "a.png"
            b = d / "b.png"
            c = d / "c.png"
            self._ecrire_image(a, (100, 100, 100))
            self._ecrire_image(b, (100, 100, 100))
            self._ecrire_image(c, (130, 100, 100))

            s_id = comparer_images(a, b)
            self.assertEqual(s_id["mae_255"], 0.0)
            self.assertEqual(s_id["psnr_db"], 99.99)
            self.assertEqual(s_id["pct_gt_15"], 0.0)

            s_diff = comparer_images(a, c)
            self.assertAlmostEqual(s_diff["mae_255"], 10.0, places=3)
            self.assertEqual(s_diff["max_diff"], 30)
            self.assertEqual(s_diff["pct_gt_15"], 100.0)

    def test_verifier_dossier_valide_et_planche(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            d = Path(tmp)
            data = self._rapport_valide(d)
            data["comparaison_vues"] = {
                "avant": data["comparaison_vues"],
                "apres": {
                    "Basse": {
                        "v0": {
                            "appels": 1700,
                            "triangles": 1520000,
                            "rs_cpu_ms": 6.1,
                            "gpu_ms": 17.8,
                            "capture": "apres_basse_v0.png",
                        }
                    }
                },
            }
            (d / "mesures.json").write_text(json.dumps(data), encoding="utf-8")
            ok, res = verifier_dossier(d, generer_planches=True)
            self.assertTrue(ok, res)
            self.assertEqual(len(res["planches"]), 1)
            self.assertTrue((d / res["planches"][0]).is_file())

    def test_refuse_headless_et_degradation_visuelle(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            d = Path(tmp)
            data = self._rapport_valide(d)
            self._ecrire_image(d / "apres_basse_v0.png", (200, 200, 200))
            data["environnement"]["headless"] = True
            data["comparaison_vues"] = {
                "avant": data["comparaison_vues"],
                "apres": {
                    "Basse": {
                        "v0": {
                            "appels": 1700,
                            "triangles": 1520000,
                            "rs_cpu_ms": 6.1,
                            "gpu_ms": 17.8,
                            "capture": "apres_basse_v0.png",
                        }
                    }
                },
            }
            (d / "mesures.json").write_text(json.dumps(data), encoding="utf-8")
            ok, res = verifier_dossier(d, generer_planches=False)
            self.assertFalse(ok)
            joined = "\n".join(res["erreurs"])
            self.assertIn("headless", joined)
            self.assertIn("MAE", joined)


if __name__ == "__main__":
    unittest.main()
