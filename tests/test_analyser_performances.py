import copy
import io
import json
import tempfile
import unittest
from contextlib import redirect_stderr, redirect_stdout
from pathlib import Path

from tools.analyser_performances import (
    charger_rapport,
    comparer_rapports,
    formater_comparaison,
    formater_markdown,
    main,
    valider_rapport,
)


def _exemple_rapport(*, headless: bool = False, p95: float = 18.0, mem: float = 920.0, draw: int = 3100) -> dict:
    return {
        "schema_version": 1,
        "horodatage_utc": "2026-12-25T20:00:00",
        "scene": "res://main.tscn",
        "environnement": {
            "godot_version": "4.8.stable.official",
            "os": "Windows",
            "display_driver": "headless" if headless else "windows",
            "headless": headless,
            "rendu_valide_gpu": not headless,
            "rendering_method": "forward_plus",
            "gpu_nom": "" if headless else "Carte de test",
            "gpu_vendeur": "" if headless else "Vendeur",
            "gpu_api": "" if headless else "Vulkan 1.3",
            "cpu_nom": "CPU Test",
            "cpu_coeurs": 8,
            "resolution": [0, 0] if headless else [1920, 1080],
            "vsync": -1 if headless else 0,
            "engine_max_fps": 0,
            "profil_f2_source": "defaut_reproductible",
        },
        "parametres_protocole": {
            "warmup": 10,
            "chauffe_min_s": 1.5,
            "phase_marche_s": 1.0,
            "phase_rotation_s": 0.75,
            "frames": 60,
            "duree_s": 10.0,
            "qualites": [1],
            "scenarios": ["jour_clair"],
            "rendu_realiste": True,
            "synchro": False,
        },
        "demarrage_ms": 1450.5,
        "orphelins_debut": 0,
        "orphelins_fin": 0,
        "cibles_reference": {
            "demarrage_max_ms": 30000.0,
            "frame_p95_min_30fps_ms": 33.33,
            "frame_p95_souhaite_60fps_ms": 16.67,
            "memoire_pic_max_mo": 8192.0,
        },
        "verdict": {
            "demarrage": "OK",
            "memoire_pic": "OK",
            "fluidite_gpu": "NON_MESURE_HEADLESS" if headless else "OK_30FPS",
            "pire_frame_p95_ms": p95,
            "pic_memoire_mo": mem,
            "par_qualite": {
                "Moyenne": {
                    "qualite": 1,
                    "fluidite_gpu": "NON_MESURE_HEADLESS" if headless else "OK_30FPS",
                    "memoire_pic": "OK",
                    "pire_frame_p95_ms": p95,
                    "pic_memoire_mo": mem,
                }
            },
        },
        "avertissements": ["Mode headless."] if headless else [],
        "mesures": [
            {
                "scenario": "jour_clair",
                "titre": "Jour clair",
                "qualite": 1,
                "qualite_nom": "Moyenne",
                "reglages_f2": {"rendu_realiste": True, "echelle": 0.77},
                "meteo": "clear",
                "heure_virtuelle": "12:30",
                "heure_virtuelle_fin": "12:34",
                "trames_chauffe": 10,
                "duree_chauffe_reelle_s": 1.52,
                "trames_mesurees": 60,
                "duree_reelle_s": 1.0,
                "fps_moyen": round(1000.0 / (p95 * 0.85), 1),
                "fps_1_pourcent_bas": round(1000.0 / (p95 * 1.1), 1),
                "frame_ms": {
                    "echantillons": 60,
                    "min": round(p95 * 0.6, 3),
                    "moyenne": round(p95 * 0.85, 3),
                    "p50": round(p95 * 0.84, 3),
                    "p95": p95,
                    "p99": round(p95 * 1.1, 3),
                    "max": round(p95 * 1.2, 3),
                },
                "cpu_process_ms": {
                    "echantillons": 3,
                    "min": 1.0,
                    "moyenne": 2.0,
                    "p50": 2.0,
                    "p95": 3.0,
                    "p99": 3.5,
                    "max": 4.0,
                },
                "cpu_physics_ms": {
                    "echantillons": 3,
                    "min": 0.5,
                    "moyenne": 1.2,
                    "p50": 1.1,
                    "p95": 2.0,
                    "p99": 2.2,
                    "max": 2.5,
                },
                "rendu": {
                    "appels_dessin_moyen": float(draw - 50),
                    "appels_dessin_max": draw,
                    "primitives_moyen": 120000.0,
                    "primitives_max": 125000,
                    "objets_moyen": 210.0,
                    "objets_max": 220,
                },
                "memoire": {
                    "statique_moyenne_mo": mem - 20.0,
                    "statique_max_mo": mem - 10.0,
                    "pic_max_mo": mem,
                    "video_max_mo": 0.0 if headless else 410.0,
                },
                "scene": {"noeuds_max": 640},
            }
        ],
    }


class AnalyserPerformancesTests(unittest.TestCase):
    def test_validation_rapports_gpu_et_headless(self):
        self.assertEqual(valider_rapport(_exemple_rapport(headless=False)), [])
        self.assertEqual(valider_rapport(_exemple_rapport(headless=True)), [])

    def test_rejet_headless_faussement_valide_gpu(self):
        rapport = _exemple_rapport(headless=True)
        rapport["environnement"]["rendu_valide_gpu"] = True
        rapport["verdict"]["fluidite_gpu"] = "OK_60FPS"
        erreurs = valider_rapport(rapport)
        self.assertTrue(any("rendu_valide_gpu=true" in e for e in erreurs))
        self.assertTrue(any("NON_MESURE_HEADLESS" in e for e in erreurs))

    def test_rejet_logiciel_faussement_valide_et_doublon_mesure(self):
        rapport = _exemple_rapport(headless=False)
        rapport["environnement"]["rendu_valide_gpu"] = False
        rapport["verdict"]["fluidite_gpu"] = "OK_30FPS"
        rapport["mesures"].append(copy.deepcopy(rapport["mesures"][0]))
        erreurs = valider_rapport(rapport)
        self.assertTrue(any("NON_MESURE_LOGICIEL" in e for e in erreurs))
        self.assertTrue(any("duplique" in e for e in erreurs))

        logiciel_valide = _exemple_rapport(headless=False)
        logiciel_valide["environnement"]["rendu_valide_gpu"] = False
        logiciel_valide["verdict"]["fluidite_gpu"] = "NON_MESURE_LOGICIEL"
        logiciel_valide["verdict"]["par_qualite"]["Moyenne"]["fluidite_gpu"] = "NON_MESURE_LOGICIEL"
        self.assertEqual(valider_rapport(logiciel_valide), [])
        with self.assertRaisesRegex(ValueError, "Comparaison refusée"):
            comparer_rapports(_exemple_rapport(headless=True), logiciel_valide)

    def test_rejet_percentiles_non_monotones_et_schema_invalide(self):
        rapport = _exemple_rapport(headless=False)
        rapport["schema_version"] = 99
        rapport["mesures"][0]["frame_ms"]["p95"] = 99.0
        rapport["mesures"][0]["frame_ms"]["p99"] = 12.0
        erreurs = valider_rapport(rapport)
        self.assertTrue(any("schema_version" in e for e in erreurs))
        self.assertTrue(any("non monotone" in e for e in erreurs))

    def test_validation_cpu_non_mesure_et_rejets(self):
        non_mesure_0 = {
            "echantillons": 0,
            "min": "non mesuré",
            "moyenne": "non mesuré",
            "p50": "non mesuré",
            "p95": "non mesuré",
            "p99": "non mesuré",
            "max": "non mesuré",
        }
        non_mesure_1 = dict(non_mesure_0, echantillons=1)

        rapport = _exemple_rapport(headless=True)
        rapport["mesures"][0]["cpu_process_ms"] = non_mesure_0
        rapport["mesures"][0]["cpu_physics_ms"] = non_mesure_1
        self.assertEqual(valider_rapport(rapport), [])
        md = formater_markdown(rapport)
        self.assertIn("non mesuré", md)

        # Un seul relevé CPU ne doit pas prétendre à des percentiles chiffrés.
        invalide_1 = _exemple_rapport(headless=True)
        invalide_1["mesures"][0]["cpu_process_ms"] = {
            "echantillons": 1,
            "min": 2.0,
            "moyenne": 2.0,
            "p50": 2.0,
            "p95": 2.0,
            "p99": 2.0,
            "max": 2.0,
        }
        erreurs_1 = valider_rapport(invalide_1)
        self.assertTrue(any("non mesuré" in e for e in erreurs_1))

        # frame_ms ne peut pas être "non mesuré".
        invalide_frame = _exemple_rapport(headless=True)
        invalide_frame["mesures"][0]["frame_ms"] = non_mesure_0
        erreurs_frame = valider_rapport(invalide_frame)
        self.assertTrue(any("frame_ms.echantillons" in e for e in erreurs_frame))

        # Plus de relevés CPU que de trames mesurées : incohérent.
        invalide_trop = _exemple_rapport(headless=True)
        invalide_trop["mesures"][0]["cpu_physics_ms"]["echantillons"] = 61
        erreurs_trop = valider_rapport(invalide_trop)
        self.assertTrue(any("dépasse trames_mesurees" in e for e in erreurs_trop))

    def test_markdown_avertit_en_headless(self):
        md = formater_markdown(_exemple_rapport(headless=True))
        self.assertIn("hors GPU réel", md)
        self.assertIn("NON_MESURE_HEADLESS", md)
        self.assertIn("`jour_clair`", md)

    def test_comparaison_detecte_regressions_et_refuse_mixte(self):
        base = _exemple_rapport(headless=False, p95=18.0, mem=900.0, draw=3000)
        identique = copy.deepcopy(base)
        comp_ok = comparer_rapports(base, identique)
        self.assertTrue(comp_ok["ok"])
        self.assertEqual(comp_ok["regressions"], [])

        degrade = _exemple_rapport(headless=False, p95=24.0, mem=1200.0, draw=3500)
        degrade["orphelins_fin"] = 3
        comp_ko = comparer_rapports(base, degrade)
        self.assertFalse(comp_ko["ok"])
        self.assertEqual(len(comp_ko["regressions"]), 4)
        texte = formater_comparaison(comp_ko)
        self.assertIn("RÉGRESSION DÉTECTÉE", texte)

        headless = _exemple_rapport(headless=True)
        with self.assertRaisesRegex(ValueError, "Comparaison refusée"):
            comparer_rapports(base, headless)
        comp_mixte = comparer_rapports(base, headless, forcer_mixte=True)
        self.assertIn("details", comp_mixte)
        self.assertTrue(comp_mixte["avertissements"])

    def test_comparaison_refuse_resolution_differente(self):
        base = _exemple_rapport(headless=False, p95=18.0)
        basse_res = _exemple_rapport(headless=False, p95=12.0)
        basse_res["environnement"]["resolution"] = [1280, 720]

        with self.assertRaisesRegex(ValueError, "résolutions différentes"):
            comparer_rapports(base, basse_res)

        comp = comparer_rapports(base, basse_res, forcer_mixte=True)
        self.assertTrue(any("1280×720" in a for a in comp["avertissements"]))
        self.assertIn("Avertissements", formater_comparaison(comp))

    def test_comparaison_refuse_parametres_et_reglages_differents(self):
        base = _exemple_rapport(headless=False, p95=18.0)

        # Durée différente
        autre_duree = copy.deepcopy(base)
        autre_duree["parametres_protocole"]["duree_s"] = 30.0
        with self.assertRaisesRegex(ValueError, "durées cibles différentes"):
            comparer_rapports(base, autre_duree)

        # Mode durée vs mode trames
        mode_trames = copy.deepcopy(base)
        mode_trames["parametres_protocole"]["duree_s"] = 0.0
        with self.assertRaisesRegex(ValueError, "mode de durée différent"):
            comparer_rapports(base, mode_trames)

        # Nombre de trames différent en mode trames
        mode_trames_2 = copy.deepcopy(mode_trames)
        mode_trames_2["parametres_protocole"]["frames"] = 180
        with self.assertRaisesRegex(ValueError, "nombres de trames différents"):
            comparer_rapports(mode_trames, mode_trames_2)

        # Paramètre de rendu / synchro différent
        autre_synchro = copy.deepcopy(base)
        autre_synchro["parametres_protocole"]["synchro"] = True
        with self.assertRaisesRegex(ValueError, "synchro"):
            comparer_rapports(base, autre_synchro)

        # Réglages F2 différents pour un scénario
        autre_f2 = copy.deepcopy(base)
        autre_f2["mesures"][0]["reglages_f2"]["echelle"] = 0.5
        with self.assertRaisesRegex(ValueError, "réglages F2 différents"):
            comparer_rapports(base, autre_f2)

        # Profil F2 source différent
        autre_profil = copy.deepcopy(base)
        autre_profil["environnement"]["profil_f2_source"] = "profil_utilisateur"
        with self.assertRaisesRegex(ValueError, "sources de profil F2 différentes"):
            comparer_rapports(base, autre_profil)

        # Option explicite --forcer-mixte autorise avec avertissement
        comp = comparer_rapports(base, autre_duree, forcer_mixte=True)
        self.assertTrue(any("durées cibles différentes" in a for a in comp["avertissements"]))

    def test_comparaison_signale_carte_graphique_differente(self):
        base = _exemple_rapport(headless=False, p95=18.0)
        autre_gpu = _exemple_rapport(headless=False, p95=16.0)
        autre_gpu["environnement"]["gpu_nom"] = "Autre GPU RTX"

        comp = comparer_rapports(base, autre_gpu)
        self.assertTrue(comp["ok"])
        self.assertTrue(any("Carte graphique différente" in a for a in comp["avertissements"]))
        texte = formater_comparaison(comp)
        self.assertIn("Carte graphique différente", texte)
        self.assertIn("Autre GPU RTX", texte)

    def test_comparaison_refuse_et_liste_scenarios_absents(self):
        base = _exemple_rapport(headless=False, p95=18.0)
        second = copy.deepcopy(base["mesures"][0])
        second["scenario"] = "marche_rue"
        base["mesures"].append(second)
        base["parametres_protocole"]["scenarios"] = ["jour_clair", "marche_rue"]

        partiel = _exemple_rapport(headless=False, p95=18.0)

        with self.assertRaisesRegex(ValueError, "Moyenne/marche_rue"):
            comparer_rapports(base, partiel)

        comp = comparer_rapports(base, partiel, forcer_mixte=True)
        self.assertFalse(comp["complet"])
        self.assertEqual(comp["scenarios_manquants"], ["Moyenne/marche_rue"])
        texte = formater_comparaison(comp)
        self.assertIn("PARTIEL", texte)
        self.assertIn("Scénarios absents du nouveau rapport", texte)
        self.assertIn("Moyenne/marche_rue", texte)

    def test_verdict_par_qualite_et_heure_fin_et_sortie_cp1252(self):
        rapport = _exemple_rapport(headless=False, p95=18.0)
        ultra = copy.deepcopy(rapport["mesures"][0])
        ultra["qualite"] = 3
        ultra["qualite_nom"] = "Ultra"
        ultra["heure_virtuelle"] = "17:30"
        ultra["heure_virtuelle_fin"] = "18:30"
        ultra["frame_ms"]["p95"] = 45.0
        ultra["frame_ms"]["p99"] = 48.0
        ultra["frame_ms"]["max"] = 50.0
        rapport["mesures"].append(ultra)
        rapport["verdict"]["fluidite_gpu"] = "HORS_CIBLE"
        rapport["verdict"]["pire_frame_p95_ms"] = 45.0
        rapport["verdict"]["par_qualite"]["Ultra"] = {
            "qualite": 3,
            "fluidite_gpu": "HORS_CIBLE",
            "memoire_pic": "OK",
            "pire_frame_p95_ms": 45.0,
            "pic_memoire_mo": 920.0,
        }
        self.assertEqual(valider_rapport(rapport), [])
        md = formater_markdown(rapport)
        self.assertIn("Verdict par qualité F2", md)
        self.assertIn("Moyenne: `OK_30FPS`", md)
        self.assertIn("Ultra: `HORS_CIBLE`", md)
        self.assertIn("17:30 → 18:30", md)

        # Incohérence dans verdict.par_qualite rejetée.
        invalide_pq = copy.deepcopy(rapport)
        invalide_pq["verdict"]["par_qualite"]["Ultra"]["fluidite_gpu"] = "NON_MESURE_HEADLESS"
        self.assertTrue(any("par_qualite" in e for e in valider_rapport(invalide_pq)))

        # Sortie redirigée avec encodage cp1252 (Windows) ne doit pas échouer sur → et Δ.
        with tempfile.TemporaryDirectory() as dossier:
            p_base = Path(dossier) / "base.json"
            p_base.write_text(json.dumps(rapport), encoding="utf-8")
            tampon = io.BytesIO()
            wrapper = io.TextIOWrapper(tampon, encoding="cp1252", errors="strict")
            with redirect_stdout(wrapper):
                code = main([str(p_base), "--comparer", str(p_base)])
            wrapper.flush()
            self.assertEqual(code, 0)
            sortie_utf8 = tampon.getvalue().decode("utf-8")
            self.assertIn("Δ p95", sortie_utf8)
            self.assertIn("→", sortie_utf8)

    def test_cli_validation_et_codes_retour(self):
        with tempfile.TemporaryDirectory() as dossier:
            p_base = Path(dossier) / "base.json"
            p_ok = Path(dossier) / "ok.json"
            p_ko = Path(dossier) / "ko.json"
            p_base.write_text(json.dumps(_exemple_rapport(headless=False, p95=18.0)), encoding="utf-8")
            p_ok.write_text(json.dumps(_exemple_rapport(headless=False, p95=18.5)), encoding="utf-8")
            p_ko.write_text(json.dumps(_exemple_rapport(headless=False, p95=30.0)), encoding="utf-8")

            self.assertEqual(charger_rapport(p_base)["schema_version"], 1)

            out = io.StringIO()
            with redirect_stdout(out):
                code = main([str(p_base)])
            self.assertEqual(code, 0)
            self.assertIn("Rapport de performances", out.getvalue())

            out = io.StringIO()
            with redirect_stdout(out):
                code = main([str(p_base), "--comparer", str(p_ok)])
            self.assertEqual(code, 0)

            out = io.StringIO()
            with redirect_stdout(out):
                code = main([str(p_base), "--comparer", str(p_ko)])
            self.assertEqual(code, 1)

            err = io.StringIO()
            with redirect_stderr(err):
                code = main([str(Path(dossier) / "absent.json")])
            self.assertEqual(code, 2)


if __name__ == "__main__":
    unittest.main()
