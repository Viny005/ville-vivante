"""Régressions du catalogue documentaire, sans dépendance ni requête réseau."""
import copy
import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

from validate_sectors import DEFAULT_PATH, read_catalog, validate_catalog

SCRIPT = Path(__file__).with_name("validate_sectors.py")


class CatalogueTests(unittest.TestCase):
    def setUp(self):
        self.data = read_catalog(DEFAULT_PATH)

    def rejected(self, fragment):
        report = validate_catalog(self.data)
        self.assertFalse(report["valid"])
        self.assertFalse(report["runtime_ready"])
        self.assertTrue(any(fragment in text for text in report["errors"]), report["errors"])

    def test_catalogue_reel_documentaire_pas_routable(self):
        original = copy.deepcopy(self.data)
        report = validate_catalog(self.data)
        self.assertTrue(report["valid"], report["errors"])
        self.assertFalse(report["runtime_ready"])
        self.assertEqual(self.data, original)
        self.assertEqual(report["summary"], {
            "arrondissements": 6, "references_documentaires": 38,
            "corridors_candidats": 9, "demandes_non_resolues": 3,
            "lieux_fictifs": 1, "sources_declarees": 19,
            "geometries_importees": 0, "aretes_routables": 0
        })

    def test_schema_version_bool_rejete(self):
        self.data["schema_version"] = True
        self.rejected("$.schema_version")

    def test_cle_racine_manquante(self):
        del self.data["provenance"]
        self.rejected("clés manquantes : provenance")

    def test_champ_runtime_ajoute_hors_contrat(self):
        self.data["reference_locations"][0]["lat"] = 4.05
        self.rejected("clés non prévues dans le schéma v1 : lat")

    def test_id_duplique(self):
        self.data["reference_locations"][1]["id"] = self.data["reference_locations"][0]["id"]
        self.rejected("identifiant dupliqué")

    def test_id_hors_namespace(self):
        self.data["reference_locations"][0]["id"] = "dla.pending.akwa"
        self.rejected("$.reference_locations[0].id")

    def test_id_avec_espaces_ou_accents(self):
        self.data["reference_locations"][0]["id"] = "dla.ref.Akwà "
        self.rejected("identifiant stable ASCII invalide")

    def test_id_ancien_supprime_avec_baseline(self):
        before = copy.deepcopy(self.data)
        self.data["reference_locations"][0]["id"] = "dla.ref.akwa_renamed"
        # Réécriture cohérente de la seule référence de fiction.
        self.data["fictional_game_locations"][0]["reference_hint"] = "dla.ref.akwa_renamed"
        self.assertTrue(validate_catalog(self.data)["valid"])
        report = validate_catalog(self.data, before)
        self.assertFalse(report["valid"])
        self.assertIn("dla.ref.akwa", " ".join(report["errors"]))

    def test_baseline_identique_acceptee(self):
        self.assertTrue(validate_catalog(self.data, copy.deepcopy(self.data))["valid"])

    def test_arrondissement_manquant(self):
        self.data["scope"]["arrondissements"].pop()
        self.rejected("les six ID administratifs")

    def test_scope_autres_villes_interdit(self):
        self.data["scope"]["other_cities_enabled"] = True
        self.rejected("$.scope.other_cities_enabled")

    def test_groupes_ne_sont_pas_administratifs(self):
        self.data["scope"]["groups_are_administrative"] = True
        self.rejected("$.scope.groups_are_administrative")

    def test_limite_polygone_non_documentee(self):
        self.data["scope"]["arrondissements"][0]["geometry"] = {
            "type": "Polygon", "coordinates": [[[9.6, 4], [9.8, 4], [9.6, 4.1], [9.6, 4]]]
        }
        self.rejected("$.scope.arrondissements[0].geometry")

    def test_point_valide_mondialement_mais_non_atteste(self):
        self.data["reference_locations"][0]["geometry"] = {"type": "Point", "coordinates": [9.7, 4.05]}
        self.rejected("$.reference_locations[0].geometry")

    def test_point_mondialement_impossible_aussi_refuse(self):
        self.data["reference_locations"][0]["geometry"] = {"type": "Point", "coordinates": [999, 999]}
        self.rejected("$.reference_locations[0].geometry")

    def test_repere_non_navigable(self):
        self.data["reference_locations"][0]["navigable"] = True
        self.rejected("$.reference_locations[0].navigable")

    def test_tuiles_a_zero(self):
        self.data["reference_locations"][0]["tile_ids"] = ["dla/tile/v1/0/0"]
        self.rejected("$.reference_locations[0].tile_ids")

    def test_pas_de_crs_sans_import(self):
        self.data["provenance"]["coordinate_reference_system"] = "EPSG:4326"
        self.rejected("$.provenance.coordinate_reference_system")

    def test_pas_de_fausse_declaration_import_osm(self):
        self.data["provenance"]["osm_data_imported"] = True
        self.rejected("$.provenance.osm_data_imported")

    def test_source_reference_absente(self):
        self.data["reference_locations"][0]["source_ids"] = ["unknown_source"]
        self.rejected("source absente ou invalide : unknown_source")

    def test_nom_documente_sans_source(self):
        self.data["reference_locations"][0]["source_ids"] = []
        self.rejected("$.reference_locations[0].source_ids")

    def test_licence_n_est_pas_evidence_toponymique(self):
        self.data["reference_locations"][0]["source_ids"] = ["osm_licence"]
        self.rejected("qualification de source incompatible")

    def test_source_id_duplique_dans_liste(self):
        self.data["reference_locations"][0]["source_ids"] = ["cud_voirie_2021"] * 2
        self.rejected("entrée dupliquée")

    def test_url_non_https_ou_identifiants(self):
        self.data["provenance"]["sources"]["minat_littoral"]["url"] = "https://name:password@minat.gov.cm"
        self.rejected("URL HTTPS publique bien formée")

    def test_date_consultation_iso(self):
        self.data["provenance"]["review_date"] = "2026-02-31"
        self.rejected("$.provenance.review_date")

    def test_corridor_reference_inconnue(self):
        self.data["corridor_candidates"][0]["reference_ids"][0] = "dla.pending.pk30"
        self.rejected("référence documentaire inconnue : dla.pending.pk30")

    def test_corridor_extremites_distinctes(self):
        self.data["corridor_candidates"][0]["reference_ids"] = ["dla.ref.akwa"] * 2
        self.rejected("$.corridor_candidates[0].reference_ids")

    def test_corridor_au_moins_deux_references(self):
        self.data["corridor_candidates"][0]["reference_ids"] = ["dla.ref.akwa"]
        self.rejected("$.corridor_candidates[0].reference_ids")

    def test_source_inadaptee_a_la_qualification_corridor(self):
        self.data["corridor_candidates"][1]["source_ids"] = ["minat_littoral"]
        self.rejected("aucune source correspondant à la qualification déclarée")

    def test_corridor_ne_peut_devenir_routable(self):
        self.data["corridor_candidates"][0]["navigable"] = True
        self.rejected("$.corridor_candidates[0].navigable")

    def test_demande_pending_source_facultative_mais_jamais_routable(self):
        self.assertEqual(self.data["unresolved_requests"][1]["source_ids"], [])
        self.data["unresolved_requests"][1]["navigable"] = True
        self.rejected("$.unresolved_requests[1].navigable")

    def test_fiction_separee_georeferencee_interdite(self):
        self.data["fictional_game_locations"][0]["georeferenced"] = True
        self.rejected("$.fictional_game_locations[0].georeferenced")

    def test_fiction_reference_inconnue(self):
        self.data["fictional_game_locations"][0]["reference_hint"] = "dla.ref.fake"
        self.rejected("$.fictional_game_locations[0].reference_hint")

    def test_streaming_pas_de_noeud_ni_arete_runtime(self):
        self.data["streaming_contract"]["runtime_edges"] = [{"from": "a", "to": "b"}]
        self.data["streaming_contract"]["runtime_nodes"] = [{"id": "a"}]
        result = validate_catalog(self.data)
        self.assertFalse(result["valid"])
        self.assertFalse(result["runtime_ready"])
        self.assertTrue(any("runtime_edges" in m for m in result["errors"]))
        self.assertTrue(any("runtime_nodes" in m for m in result["errors"]))

    def test_streaming_pas_de_tuile_ni_ancre_geographique(self):
        self.data["streaming_contract"]["anchor"] = [9.7, 4.05]
        self.data["streaming_contract"]["runtime_tiles"] = ["dla/tile/v1/0/0"]
        result = validate_catalog(self.data)
        self.assertFalse(result["valid"])
        self.assertTrue(any("runtime_tiles" in m for m in result["errors"]))
        self.assertTrue(any(".anchor" in m for m in result["errors"]))

    def test_streaming_anneaux_non_monotones(self):
        self.data["streaming_contract"]["simulation_ring_cells"] = 4
        self.rejected("anneaux attendus dans l'ordre")

    def test_streaming_taille_booleenne(self):
        self.data["streaming_contract"]["tile_size_m"] = True
        self.rejected("$.streaming_contract.tile_size_m")

    def test_structure_liste_malformee_sans_crash(self):
        self.data["reference_locations"] = "incorrect"
        self.rejected("$.reference_locations: liste attendue")

    def test_cle_json_dupliquee_refusee_avant_validation(self):
        with tempfile.TemporaryDirectory() as root:
            file = Path(root) / "duplicate.json"
            file.write_text('{"a":1,"a":2}', encoding="utf-8")
            with self.assertRaisesRegex(ValueError, "Clé JSON dupliquée"):
                read_catalog(file)

    def test_nan_et_infinis_refuses(self):
        with tempfile.TemporaryDirectory() as root:
            path = Path(root) / "nonfinite.json"
            for token in ("NaN", "Infinity", "-Infinity"):
                with self.subTest(token=token):
                    path.write_text('{"coordinate":'+token+'}', encoding="utf-8")
                    with self.assertRaisesRegex(ValueError, "Constante JSON non finie"):
                        read_catalog(path)

    def test_cli_contrat_documentaire_et_runtime(self):
        documented = subprocess.run([sys.executable, str(SCRIPT)], capture_output=True, text=True)
        runtime = subprocess.run([sys.executable, str(SCRIPT), "--require-runtime"], capture_output=True, text=True)
        self.assertEqual(documented.returncode, 0)
        self.assertEqual(runtime.returncode, 2)
        self.assertFalse(json.loads(runtime.stdout)["runtime_ready"])

    def test_cli_fichier_invalide(self):
        with tempfile.TemporaryDirectory() as root:
            missing = Path(root) / "unknown.json"
            run = subprocess.run([sys.executable, str(SCRIPT), str(missing)], capture_output=True, text=True)
            self.assertEqual(run.returncode, 1)
            self.assertFalse(json.loads(run.stdout)["valid"])


if __name__ == "__main__":
    unittest.main(verbosity=2)
