"""Exporte les repères de Douala et les axes nommés d'Akwa en JSON UTF-8."""

import json
import sys
from collections import defaultdict
from pathlib import Path


PROTOTYPES = Path(__file__).resolve().parents[1] / "prototypes"


def extraire(carte, akwa):
    voies = []
    sommets = defaultdict(set)
    for voie in akwa["voies"]:
        nom = voie["nom"]
        if not nom or not nom.strip():
            continue
        voies.append({cle: voie[cle] for cle in ("id", "nom", "classe", "axe")})
        for x, z in voie["axe"]:
            sommets[x, z].add(nom)

    return {
        "unites": "mètres, x vers l’est, z vers le sud, origines en longitude/latitude",
        "carte": {
            "fichier": "ville_3d/interface/carte/carte.json",
            "attribution": "Overture Maps 2026-12-16.0, © contributeurs OpenStreetMap",
            "licence_osm": "ODbL-1.0",
            "origine": carte["origine"],
            "metres_par_degre": carte["metres_par_degre"],
            "divisions": carte["noms"],
            "rues": [
                {"classe": None, **rue} for rue in carte["rues"]
                if (rue["nom"] or "").strip()
            ],
            "itineraires": {
                nom: {"metres": trajet["metres"], "etapes": trajet["etapes"]}
                for nom, trajet in carte["itineraires"].items()
            },
        },
        "akwa": {
            "fichier": "banc_rendu/donnees/akwa.json",
            "source": akwa["source"],
            "attribution": akwa["attribution"],
            "licence": akwa["licence"],
            "origine": akwa["centre_wgs84"],
            "troncons": voies,
            "carrefours": [
                {"x": x, "z": z, "rues": sorted(noms)}
                for (x, z), noms in sorted(sommets.items()) if len(noms) > 1
            ],
        },
    }


if __name__ == "__main__":
    carte = PROTOTYPES / "ville_3d/interface/carte/carte.json"
    akwa = PROTOTYPES / "banc_rendu/donnees/akwa.json"
    resultat = extraire(
        json.loads(carte.read_text(encoding="utf-8")),
        json.loads(akwa.read_text(encoding="utf-8")),
    )
    sys.stdout.buffer.write((json.dumps(resultat, ensure_ascii=False, indent=2) + "\n").encode())
