"""Convertit les données ouvertes Overture Maps en îlot jouable pour Godot.

Entrée : release publique Overture (bâtiments et voies, licence ODbL 1.0).
Sortie : un JSON en mètres, origine au centre demandé, x = est, z = sud,
compatible avec les axes de Godot (le nord est -Z).

    pip install -r tools/requirements.txt
    python tools/importer_douala.py --lon 9.6955 --lat 4.0490 --cote 800 \
        --nom akwa --sortie prototypes/banc_rendu/donnees/akwa.json

Aucun nom de commerce, téléphone ou personne n'est extrait. Seuls les noms de
voies publiques sont conservés. Une hauteur absente de la source est estimée et
signalée par "hauteur_source": "estimee".
"""
from __future__ import annotations

import argparse
import hashlib
import json
import math
from pathlib import Path

import numpy as np
import pyarrow.compute as pc
import pyarrow.dataset as ds
import pyarrow.fs as pafs
import pyarrow.parquet as pq
import shapely
from shapely.geometry import LineString, box
from shapely.ops import unary_union

VERSION = "2026-12-16.0"
SEAU = "overturemaps-us-west-2/release"
HAUTEUR_ETAGE = 3.1
# Largeur de chaussée par défaut (m), par classe. Hypothèses à corriger sur
# photo ou relevé : la source ne donne presque jamais la largeur réelle.
LARGEURS = {
    "trunk": 9.0, "primary": 8.0, "secondary": 7.5, "tertiary": 7.0,
    "unclassified": 6.0, "residential": 5.5, "service": 3.5,
}
TROTTOIRS = {"trunk": 2.5, "primary": 3.2, "secondary": 2.6, "tertiary": 2.2,
             "unclassified": 1.8, "residential": 1.4, "service": 0.0}


def lire(theme: str, genre: str, emprise: tuple, colonnes: list[str], cache: Path | None):
    """Lit seulement les groupes de lignes qui touchent l'emprise."""
    ouest, sud, est, nord = emprise
    filtre = (
        (pc.field("bbox", "xmin") < est) & (pc.field("bbox", "xmax") > ouest)
        & (pc.field("bbox", "ymin") < nord) & (pc.field("bbox", "ymax") > sud)
    )
    if cache and (cache / f"{genre}.parquet").exists():
        return pq.read_table(cache / f"{genre}.parquet", columns=colonnes + ["bbox"],
                             filters=filtre).to_pylist()
    s3 = pafs.S3FileSystem(anonymous=True, region="us-west-2")
    source = ds.dataset(f"{SEAU}/{VERSION}/theme={theme}/type={genre}/",
                        filesystem=s3, format="parquet")
    return source.to_table(columns=colonnes, filter=filtre).to_pylist()


def alea(identifiant: str) -> float:
    """Nombre stable entre 0 et 1, identique à chaque import."""
    return int(hashlib.sha256(identifiant.encode()).hexdigest()[:8], 16) / 0xFFFFFFFF


def estimer_etages(surface: float, distance_axe: float, tirage: float) -> int:
    """Règle de conception, pas une statistique de Douala."""
    if surface < 45:
        return 1
    if distance_axe < 45 and surface > 150:
        return 2 + int(tirage * 6)
    if surface > 200:
        return 1 + int(tirage * 5)
    return 1 + int(tirage * 2.4)


def arrondi(points) -> list[list[float]]:
    return [[round(p[0], 2), round(p[1], 2)] for p in points]


def triangles(geometrie) -> list[float]:
    """Triangulation contrainte à plat : [x1,z1,x2,z2,x3,z3,...]."""
    sortie: list[float] = []
    for t in shapely.constrained_delaunay_triangles(geometrie).geoms:
        anneau = shapely.geometry.polygon.orient(t, 1.0).exterior.coords[:3]
        for x, z in anneau:
            sortie += [round(x, 2), round(z, 2)]
    return sortie


def anneaux(geometrie) -> list[list[list[float]]]:
    sortie = []
    for polygone in getattr(geometrie, "geoms", [geometrie]):
        if polygone.geom_type == "Polygon" and not polygone.is_empty:
            sortie.append(arrondi(polygone.exterior.coords))
            sortie += [arrondi(i.coords) for i in polygone.interiors]
    return sortie


def importer(lon: float, lat: float, cote: float, nom: str, cache: Path | None) -> dict:
    m_lat = 110574.0
    m_lon = 111320.0 * math.cos(math.radians(lat))
    demi = cote / 2
    emprise = (lon - demi / m_lon, lat - demi / m_lat, lon + demi / m_lon, lat + demi / m_lat)
    cadre = box(-demi, -demi, demi, demi)

    def local(wkb):
        geometrie = shapely.from_wkb(wkb)
        return shapely.transform(
            geometrie, lambda c: np.column_stack(
                ((c[:, 0] - lon) * m_lon, -(c[:, 1] - lat) * m_lat)))

    voies = []
    for s in lire("transportation", "segment", emprise,
                  ["id", "names", "subtype", "class", "geometry", "road_surface"], cache):
        if s["subtype"] != "road" or s["class"] not in LARGEURS:
            continue
        decoupe = local(s["geometry"]).intersection(cadre)
        for ligne in getattr(decoupe, "geoms", [decoupe]):
            if ligne.geom_type != "LineString" or ligne.length < 2:
                continue
            revetement = (s["road_surface"] or [{}])[0].get("value")
            voies.append({
                "id": s["id"], "classe": s["class"],
                "nom": (s["names"] or {}).get("primary"),
                "largeur": LARGEURS[s["class"]], "revetement": revetement,
                "axe": arrondi(ligne.simplify(0.15).coords),
            })
    lignes = [(LineString(v["axe"]), v) for v in voies]
    chaussee = unary_union([l.buffer(v["largeur"] / 2, quad_segs=4) for l, v in lignes])
    # Raccords arrondis aux carrefours, comme une bordure réelle.
    chaussee = chaussee.buffer(2.5, quad_segs=3).buffer(-2.5, quad_segs=3).simplify(0.05)
    axes = unary_union([l for l, v in lignes if v["classe"] in ("trunk", "primary", "secondary", "tertiary")])

    batiments, emprises_bati = [], []
    for b in lire("buildings", "building", emprise,
                  ["id", "height", "num_floors", "geometry"], cache):
        geometrie = local(b["geometry"])
        for p in getattr(geometrie, "geoms", [geometrie]):
            if not cadre.contains(p.centroid) or p.area < 12:
                continue
            # Les emprises issues d'images satellites mordent parfois sur la rue.
            p = p.simplify(0.35).difference(chaussee.buffer(0.6))
            p = max(getattr(p, "geoms", [p]), key=lambda g: g.area)
            if p.is_empty or p.area < 12:
                continue
            p = shapely.geometry.polygon.orient(shapely.geometry.Polygon(p.exterior), 1.0)
            distance = p.distance(axes) if not axes.is_empty else 999.0
            tirage = alea(b["id"])
            if b["height"]:
                hauteur, origine = float(b["height"]), "overture"
                etages = max(1, round(hauteur / HAUTEUR_ETAGE))
            elif b["num_floors"]:
                etages, origine = int(b["num_floors"]), "overture"
                hauteur = etages * HAUTEUR_ETAGE + 0.9
            else:
                etages, origine = estimer_etages(p.area, distance, tirage), "estimee"
                hauteur = etages * HAUTEUR_ETAGE + 0.9
            batiments.append({
                "id": b["id"], "contour": arrondi(p.exterior.coords[:-1]),
                "etages": etages, "hauteur": round(hauteur, 2), "hauteur_source": origine,
                "graine": round(tirage, 4), "surface": round(p.area, 1),
                "sur_rue": p.distance(chaussee) < 9.0,
            })
            emprises_bati.append(p)
    trottoir = unary_union([l.buffer(v["largeur"] / 2 + TROTTOIRS[v["classe"]], quad_segs=4)
                            for l, v in lignes if TROTTOIRS[v["classe"]] > 0])
    trottoir = trottoir.difference(chaussee).difference(unary_union(emprises_bati)).intersection(cadre)
    trottoir = unary_union([g for g in getattr(trottoir, "geoms", [trottoir])
                            if g.geom_type == "Polygon" and g.area > 1.0])
    chaussee = chaussee.intersection(cadre)
    return {
        "format": 1, "nom": nom, "centre_wgs84": [lon, lat], "cote_m": cote,
        "licence": "ODbL-1.0",
        "attribution": "© OpenStreetMap contributors, Overture Maps Foundation",
        "source": f"Overture Maps {VERSION}",
        "avertissement": "Hauteurs estimées, largeurs par défaut : à corriger sur relevé.",
        "voies": voies, "batiments": batiments,
        "chaussee_triangles": triangles(chaussee), "chaussee_bords": anneaux(chaussee),
        "trottoir_triangles": triangles(trottoir), "trottoir_bords": anneaux(trottoir),
    }


def main() -> None:
    a = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    a.add_argument("--lon", type=float, required=True)
    a.add_argument("--lat", type=float, required=True)
    a.add_argument("--cote", type=float, default=800)
    a.add_argument("--nom", required=True)
    a.add_argument("--sortie", type=Path, required=True)
    a.add_argument("--cache", type=Path, help="dossier de fichiers building.parquet et segment.parquet")
    o = a.parse_args()
    if not 100 <= o.cote <= 5000:
        a.error("--cote doit être compris entre 100 et 5000 m")
    resultat = importer(o.lon, o.lat, o.cote, o.nom, o.cache)
    if not resultat["voies"]:
        a.error("aucune voie dans cette emprise")
    o.sortie.parent.mkdir(parents=True, exist_ok=True)
    o.sortie.write_text(json.dumps(resultat, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    print(f"{o.nom} : {len(resultat['voies'])} voies, {len(resultat['batiments'])} bâtiments, "
          f"{o.sortie.stat().st_size // 1024} Ko")


if __name__ == "__main__":
    main()
