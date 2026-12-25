"""Contrôle structurel hors ligne du catalogue Douala, schéma documentaire v1.

Ne géocode rien, ne construit aucune arête routable et ne vérifie pas les
pages citées. La seule géométrie autorisée dans ce contrat est null : une
future phase géographique nécessitera un schéma et une provenance explicites.
"""
from __future__ import annotations

import argparse
import datetime as dt
import json
import re
import sys
import unicodedata
from pathlib import Path
from urllib.parse import urlsplit

DEFAULT_PATH = Path(__file__).resolve().parent.parent / "douala_sectors.json"
SOURCE_ID = re.compile(r"[a-z][a-z0-9_]*\Z")
SLUG = r"[a-z0-9]+(?:_[a-z0-9]+)*"
ADMIN_IDS = {f"dla.admin.{n}" for n in range(1, 7)}
DOCUMENTARY_KINDS = {
    "institutionnel", "rapport_institutionnel", "marché_public", "planification"
}
SOURCE_KINDS = DOCUMENTARY_KINDS | {
    "licence", "politique_technique", "source_geodata_candidate"
}
REFERENCE_KINDS = {
    "quartier", "carrefour", "repere_public", "cours_eau", "pont",
    "repere_toponymique", "repere_pk", "lieu"
}
TOP_LEVEL = {
    "schema_version", "catalog_state", "city_id", "scope", "provenance",
    "reference_locations", "corridor_candidates", "unresolved_requests",
    "fictional_game_locations", "streaming_contract"
}
LIMITATIONS = [
    "Les URL, titres et qualifications sont contrôlés structurellement seulement : les documents distants n'ont pas été relus.",
    "Aucune limite administrative géoréférencée, aucune coordonnée, aucun système de coordonnées importé.",
    "Les corridors sont des références documentaires à examiner, pas des adjacences topographiques, ni un graphe routable.",
    "La ville est limitée à Douala ; les groupes ne sont pas administratifs, PK30 et autres demandes restent non résolus.",
    "Le contrat de streaming est une proposition technique non exécutée ; la fiction est distincte des lieux documentés.",
]


def read_catalog(path: Path) -> object:
    def object_pairs(pairs: list[tuple[str, object]]) -> dict[str, object]:
        result: dict[str, object] = {}
        for key, value in pairs:
            if key in result:
                raise ValueError(f"Clé JSON dupliquée : {key!r}")
            result[key] = value
        return result

    def constant(token: str) -> object:
        raise ValueError(f"Constante JSON non finie : {token}")

    with path.open(encoding="utf-8") as stream:
        return json.load(stream, object_pairs_hook=object_pairs, parse_constant=constant)


def validate_catalog(data: object, baseline: object | None = None) -> dict:
    errors: list[str] = []
    summary = {"arrondissements": 0, "references_documentaires": 0,
               "corridors_candidats": 0, "demandes_non_resolues": 0,
               "lieux_fictifs": 0, "sources_declarees": 0,
               "geometries_importees": 0, "aretes_routables": 0}

    def err(path: str, message: str) -> None:
        errors.append(f"{path}: {message}")

    def mapping(value: object, path: str, keys: set[str]) -> dict:
        if not isinstance(value, dict):
            err(path, "objet attendu")
            return {}
        missing = keys - value.keys()
        if missing:
            err(path, "clés manquantes : " + ", ".join(sorted(missing)))
        extra = value.keys() - keys
        if extra:
            err(path, "clés non prévues dans le schéma v1 : " + ", ".join(sorted(extra)))
        return value

    def array(value: object, path: str, minimum: int = 0) -> list:
        if not isinstance(value, list):
            err(path, "liste attendue")
            return []
        if len(value) < minimum:
            err(path, f"au moins {minimum} élément(s) attendu(s)")
        return value

    def text(value: object, path: str) -> bool:
        if not isinstance(value, str) or not value.strip() or any(
            unicodedata.category(char) == "Cc" for char in value
        ):
            err(path, "texte non vide sans caractère de contrôle attendu")
            return False
        return True

    def one_of(value: object, path: str, options: set[str]) -> bool:
        if not isinstance(value, str) or value not in options:
            err(path, f"valeur attendue parmi {', '.join(sorted(options))}")
            return False
        return True

    def literal(value: object, path: str, expected: object) -> None:
        if type(value) is not type(expected) or value != expected:
            err(path, f"doit être {expected!r} dans le contrat documentaire v1")

    def integer(value: object, path: str, minimum: int) -> bool:
        if type(value) is not int or value < minimum:
            err(path, f"entier >= {minimum} attendu")
            return False
        return True

    all_ids: set[str] = set()
    ref_ids: set[str] = set()
    admin_ids: set[str] = set()
    source_kinds: dict[str, str] = {}

    def identifier(value: object, path: str, pattern: str) -> bool:
        if not isinstance(value, str) or not re.fullmatch(pattern, value):
            err(path, "identifiant stable ASCII invalide")
            return False
        if value in all_ids:
            err(path, f"identifiant dupliqué : {value}")
            return False
        all_ids.add(value)
        return True

    def unique_strings(value: object, path: str, minimum: int = 0) -> list[str]:
        entries = array(value, path, minimum)
        seen: set[str] = set()
        result = []
        for i, member in enumerate(entries):
            if text(member, f"{path}[{i}]"):
                if member in seen:
                    err(path, f"entrée dupliquée : {member}")
                seen.add(member)
                result.append(member)
        return result

    def source_ids(value: object, path: str, minimum: int = 1,
                   allowed: set[str] = DOCUMENTARY_KINDS) -> list[str]:
        ids = unique_strings(value, path, minimum)
        for key in ids:
            if key not in source_kinds:
                err(path, f"source absente ou invalide : {key}")
            elif source_kinds[key] not in allowed:
                err(path, f"qualification de source incompatible : {key} ({source_kinds[key]})")
        return ids

    def documented_geometry(obj: dict, path: str, navigable: bool = True) -> None:
        # Même une coordonnée dans les bornes WGS84 serait non attestée ici.
        # N'attribuer ni CRS fictif ni limites inventées à des noms documentés.
        literal(obj.get("geometry"), f"{path}.geometry", None)
        if navigable:
            literal(obj.get("navigable"), f"{path}.navigable", False)

    root = mapping(data, "$", TOP_LEVEL)
    literal(root.get("schema_version"), "$.schema_version", 1)
    literal(root.get("catalog_state"), "$.catalog_state", "documentation_only")
    literal(root.get("city_id"), "$.city_id", "dla")

    prov_path = "$.provenance"
    prov = mapping(root.get("provenance"), prov_path, {
        "review_date", "geometry_imported", "osm_data_imported",
        "coordinate_reference_system", "sources"
    })
    date = prov.get("review_date")
    try:
        if not isinstance(date, str) or dt.date.fromisoformat(date).isoformat() != date:
            raise ValueError
    except ValueError:
        err(f"{prov_path}.review_date", "date ISO YYYY-MM-DD attendue")
    literal(prov.get("geometry_imported"), f"{prov_path}.geometry_imported", False)
    literal(prov.get("osm_data_imported"), f"{prov_path}.osm_data_imported", False)
    literal(prov.get("coordinate_reference_system"), f"{prov_path}.coordinate_reference_system", None)
    sources = prov.get("sources")
    if not isinstance(sources, dict) or not sources:
        err(f"{prov_path}.sources", "registre de sources non vide attendu")
        sources = {}
    summary["sources_declarees"] = len(sources)
    for source_id, value in sources.items():
        p = f"{prov_path}.sources.{source_id}"
        valid_id = identifier(source_id, p, SOURCE_ID.pattern)
        source = mapping(value, p, {"url", "title", "date", "kind", "evidence"})
        for key in ("title", "date", "evidence"):
            text(source.get(key), f"{p}.{key}")
        kind = source.get("kind")
        if one_of(kind, f"{p}.kind", SOURCE_KINDS) and valid_id:
            source_kinds[source_id] = kind
        url = source.get("url")
        if text(url, f"{p}.url"):
            try:
                parsed = urlsplit(url)
                if (parsed.scheme != "https" or not parsed.hostname
                    or parsed.username is not None or parsed.password is not None
                    or any(char.isspace() for char in url)):
                    raise ValueError
                _ = parsed.port
            except ValueError:
                err(f"{p}.url", "URL HTTPS publique bien formée attendue (non vérifiée en ligne)")

    scope_path = "$.scope"
    scope = mapping(root.get("scope"), scope_path, {
        "country", "city", "arrondissements", "boundary_source",
        "other_cities_enabled", "groups_are_administrative"
    })
    literal(scope.get("country"), f"{scope_path}.country", "CM")
    literal(scope.get("city"), f"{scope_path}.city", "Douala")
    literal(scope.get("boundary_source"), f"{scope_path}.boundary_source", "not_imported")
    literal(scope.get("other_cities_enabled"), f"{scope_path}.other_cities_enabled", False)
    literal(scope.get("groups_are_administrative"), f"{scope_path}.groups_are_administrative", False)
    admins = array(scope.get("arrondissements"), f"{scope_path}.arrondissements", 1)
    summary["arrondissements"] = len(admins)
    for i, value in enumerate(admins):
        p = f"{scope_path}.arrondissements[{i}]"
        admin = mapping(value, p, {"id", "label", "source_ids", "geometry"})
        key = admin.get("id")
        if identifier(key, f"{p}.id", r"dla\.admin\.[1-6]"):
            admin_ids.add(key)
        text(admin.get("label"), f"{p}.label")
        source_ids(admin.get("source_ids"), f"{p}.source_ids")
        documented_geometry(admin, p, navigable=False)
    if admin_ids != ADMIN_IDS:
        err(f"{scope_path}.arrondissements", "les six ID administratifs stables dla.admin.1 à dla.admin.6 sont attendus")

    refs = array(root.get("reference_locations"), "$.reference_locations", 1)
    summary["references_documentaires"] = len(refs)
    for i, value in enumerate(refs):
        p = f"$.reference_locations[{i}]"
        ref = mapping(value, p, {
            "id", "label", "kind", "status", "group", "scope",
            "source_ids", "aliases", "geometry", "navigable", "tile_ids"
        })
        key = ref.get("id")
        if identifier(key, f"{p}.id", rf"dla\.ref\.{SLUG}"):
            ref_ids.add(key)
        text(ref.get("label"), f"{p}.label")
        one_of(ref.get("kind"), f"{p}.kind", REFERENCE_KINDS)
        literal(ref.get("status"), f"{p}.status", "nom_documente")
        group = ref.get("group")
        if not isinstance(group, str) or not re.fullmatch(SLUG, group):
            err(f"{p}.group", "groupe de classement stable attendu (pas d'administration)")
        one_of(ref.get("scope"), f"{p}.scope", {
            "priorite_apres_prototype", "nouveau_catalogue"
        })
        source_ids(ref.get("source_ids"), f"{p}.source_ids")
        unique_strings(ref.get("aliases"), f"{p}.aliases")
        documented_geometry(ref, p)
        literal(ref.get("tile_ids"), f"{p}.tile_ids", [])

    corridors = array(root.get("corridor_candidates"), "$.corridor_candidates")
    summary["corridors_candidats"] = len(corridors)
    for i, value in enumerate(corridors):
        p = f"$.corridor_candidates[{i}]"
        corridor = mapping(value, p, {
            "id", "label", "evidence_type", "reference_ids", "source_ids",
            "geometry", "navigable", "note"
        })
        identifier(corridor.get("id"), f"{p}.id", rf"dla\.corridor\.{SLUG}")
        text(corridor.get("label"), f"{p}.label")
        text(corridor.get("note"), f"{p}.note")
        mode = corridor.get("evidence_type")
        one_of(mode, f"{p}.evidence_type", {
            "documented_infrastructure", "documented_procurement"
        })
        refs_used = unique_strings(corridor.get("reference_ids"), f"{p}.reference_ids", 2)
        for key in refs_used:
            if key not in ref_ids:
                err(f"{p}.reference_ids", f"référence documentaire inconnue : {key}")
        source_refs = source_ids(corridor.get("source_ids"), f"{p}.source_ids")
        expected_kinds = {"marché_public"} if mode == "documented_procurement" else {
            "institutionnel", "rapport_institutionnel"
        }
        if not any(source_kinds.get(key) in expected_kinds for key in source_refs):
            err(f"{p}.source_ids", "aucune source correspondant à la qualification déclarée du corridor")
        documented_geometry(corridor, p)

    unresolved = array(root.get("unresolved_requests"), "$.unresolved_requests")
    summary["demandes_non_resolues"] = len(unresolved)
    for i, value in enumerate(unresolved):
        p = f"$.unresolved_requests[{i}]"
        pending = mapping(value, p, {"id", "label", "issue", "status", "source_ids", "geometry", "navigable"})
        identifier(pending.get("id"), f"{p}.id", rf"dla\.pending\.{SLUG}")
        text(pending.get("label"), f"{p}.label")
        text(pending.get("issue"), f"{p}.issue")
        one_of(pending.get("status"), f"{p}.status", {
            "limite_a_verifier", "identification_a_confirmer", "inventaire_a_completer"
        })
        source_ids(pending.get("source_ids"), f"{p}.source_ids", minimum=0)
        documented_geometry(pending, p)

    fictional = array(root.get("fictional_game_locations"), "$.fictional_game_locations")
    summary["lieux_fictifs"] = len(fictional)
    for i, value in enumerate(fictional):
        p = f"$.fictional_game_locations[{i}]"
        place = mapping(value, p, {"id", "label", "notes", "reference_hint", "status", "georeferenced"})
        identifier(place.get("id"), f"{p}.id", rf"vv\.test\.{SLUG}")
        text(place.get("label"), f"{p}.label")
        text(place.get("notes"), f"{p}.notes")
        hint = place.get("reference_hint")
        if not isinstance(hint, str) or hint not in ref_ids:
            err(f"{p}.reference_hint", "référence documentaire inconnue")
        literal(place.get("status"), f"{p}.status", "fiction")
        literal(place.get("georeferenced"), f"{p}.georeferenced", False)

    sp = "$.streaming_contract"
    streaming = mapping(root.get("streaming_contract"), sp, {
        "status", "anchor", "coordinate_system", "tile_id_format", "tile_size_m",
        "simulation_ring_cells", "preload_ring_cells", "retain_ring_cells",
        "enable_origin_shift_only_after_benchmark", "runtime_tiles",
        "runtime_nodes", "runtime_edges"
    })
    literal(streaming.get("status"), f"{sp}.status", "proposal_not_runtime")
    literal(streaming.get("anchor"), f"{sp}.anchor", None)
    literal(streaming.get("coordinate_system"), f"{sp}.coordinate_system", None)
    literal(streaming.get("tile_id_format"), f"{sp}.tile_id_format", "dla/tile/v1/{ix}/{iz}")
    literal(streaming.get("enable_origin_shift_only_after_benchmark"),
            f"{sp}.enable_origin_shift_only_after_benchmark", True)
    integer(streaming.get("tile_size_m"), f"{sp}.tile_size_m", 1)
    ring_names = ("simulation_ring_cells", "preload_ring_cells", "retain_ring_cells")
    rings = [streaming.get(key) for key in ring_names]
    valid_rings = [integer(value, f"{sp}.{key}", 0) for key, value in zip(ring_names, rings)]
    if all(valid_rings) and not rings[0] <= rings[1] <= rings[2]:
        err(sp, "anneaux attendus dans l'ordre simulation <= préchargement <= rétention")
    for key in ("runtime_tiles", "runtime_nodes", "runtime_edges"):
        literal(streaming.get(key), f"{sp}.{key}", [])

    if baseline is not None:
        previous = validate_catalog(baseline)
        if not previous["valid"]:
            err("$.baseline", "catalogue de référence invalide : migration non attestable")
        else:
            removed = previous_ids(baseline) - all_ids
            if removed:
                err("$.baseline", "ID stables supprimés/renommés sans migration : " + ", ".join(sorted(removed)))

    return {"valid": not errors, "runtime_ready": False, "summary": summary,
            "errors": errors, "limitations": LIMITATIONS.copy()}


def previous_ids(data: dict) -> set[str]:
    result = set(data["provenance"]["sources"])
    for row in data["scope"]["arrondissements"]:
        result.add(row["id"])
    for key in ("reference_locations", "corridor_candidates", "unresolved_requests", "fictional_game_locations"):
        result.update(row["id"] for row in data[key])
    return result


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("catalog", nargs="?", type=Path, default=DEFAULT_PATH)
    parser.add_argument("--baseline", type=Path, help="version documentaire précédente (interdit les suppressions/renommages d'ID)")
    parser.add_argument("--require-runtime", action="store_true", help="échoue si non routable, même si le catalogue documentaire est valide")
    args = parser.parse_args(argv)
    try:
        data = read_catalog(args.catalog)
        baseline = read_catalog(args.baseline) if args.baseline else None
        report = validate_catalog(data, baseline)
    except (OSError, ValueError, UnicodeError) as exc:
        report = {"valid": False, "runtime_ready": False, "errors": [str(exc)]}
    print(json.dumps(report, ensure_ascii=False, indent=2))
    if not report["valid"]:
        return 1
    return 2 if args.require_runtime else 0


if __name__ == "__main__":
    sys.exit(main())
