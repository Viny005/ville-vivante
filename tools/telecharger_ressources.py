"""Télécharge des ressources CC0 de Poly Haven et tient le registre des licences.

    python tools/telecharger_ressources.py --liste tools/ressources_akwa.json
    python tools/telecharger_ressources.py --verifier

Chaque fichier est contrôlé par la taille et l'empreinte MD5 publiées par
Poly Haven, puis inscrit au registre avec son empreinte SHA-256. Rien n'est
acheté, aucun compte n'est utilisé. Un fichier déjà conforme n'est pas repris.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import sys
import urllib.request
from datetime import date
from pathlib import Path

API = "https://api.polyhaven.com"
HOTES = ("https://dl.polyhaven.org/", "https://dl.polyhaven.com/")
AGENT = "VilleVivante-outil-ressources/1.0"
RACINE = Path(__file__).resolve().parent.parent
REGISTRE = RACINE / "ressources" / "registre.json"
# Godot attend la convention OpenGL pour les normales. "arm" = AO, rugosité, métal.
CARTES = {"Diffuse": "jpg", "nor_gl": "jpg", "arm": "jpg"}
RESOLUTIONS = ("1k", "2k", "4k")


def ouvrir(url: str) -> bytes:
    requete = urllib.request.Request(url, headers={"User-Agent": AGENT})
    with urllib.request.urlopen(requete, timeout=120) as reponse:
        return reponse.read()


def choisir(fichiers: dict, genre: str, resolution: str) -> list[tuple[str, dict]]:
    """Retourne [(chemin relatif, description)] pour une ressource.

    >>> choisir({"Diffuse": {"1k": {"jpg": {"url": "a.jpg"}}}}, "texture", "2k")
    Traceback (most recent call last):
    ...
    ValueError: carte de couleur absente en 2k (Diffuse jpg)
    """
    if genre == "texture":
        choix = []
        for carte, extension in CARTES.items():
            description = fichiers.get(carte, {}).get(resolution, {}).get(extension)
            if description:
                choix.append((Path(description["url"]).name, description))
            elif carte == "Diffuse":
                raise ValueError(f"carte de couleur absente en {resolution} (Diffuse {extension})")
        return choix
    if genre == "hdri":
        description = fichiers["hdri"][resolution]["hdr"]
        return [(Path(description["url"]).name, description)]
    if genre == "modele":
        description = fichiers["gltf"][resolution]["gltf"]
        choix = [(Path(description["url"]).name, description)]
        choix += list(description.get("include", {}).items())
        return choix
    raise ValueError(f"genre inconnu : {genre}")


def destination_sure(dossier: Path, relatif: str) -> Path:
    cible = (dossier / relatif).resolve()
    if not cible.is_relative_to(dossier.resolve()):
        raise ValueError(f"chemin refusé : {relatif}")
    return cible


def conforme(contenu: bytes, description: dict) -> bool:
    return (len(contenu) == description["size"]
            and hashlib.md5(contenu).hexdigest() == description["md5"])


def telecharger(article: dict, sortie: Path, lire=ouvrir) -> dict:
    """Contrôle toutes les destinations avant de récupérer les fichiers.

    >>> modele = {"url": "a.gltf", "include": {"textures/../a.gltf": {}}}
    >>> reponse = json.dumps({"gltf": {"2k": {"gltf": modele}}})
    >>> telecharger({"id": "a", "genre": "modele"}, Path.cwd(), lambda url: reponse)
    Traceback (most recent call last):
    ...
    ValueError: chemin en double : textures/../a.gltf
    """
    identifiant, genre = article["id"], article["genre"]
    resolution = article.get("resolution", "2k")
    if resolution not in RESOLUTIONS:
        raise ValueError(f"résolution refusée : {resolution}")
    if not identifiant.replace("_", "").replace("-", "").isalnum():
        raise ValueError(f"identifiant refusé : {identifiant}")
    fichiers = json.loads(lire(f"{API}/files/{identifiant}"))
    dossier = sortie / genre / identifiant
    destinations = {}
    for relatif, description in choisir(fichiers, genre, resolution):
        cible = destination_sure(dossier, relatif)
        if cible in destinations:
            raise ValueError(f"chemin en double : {relatif}")
        destinations[cible] = (relatif, description)

    inscrits = []
    for cible, (relatif, description) in destinations.items():
        if cible.exists() and conforme(cible.read_bytes(), description):
            contenu = cible.read_bytes()
        else:
            if not description["url"].startswith(HOTES):
                raise ValueError(f"hôte inattendu : {description['url']}")
            contenu = lire(description["url"])
            if not conforme(contenu, description):
                raise ValueError(f"empreinte incorrecte : {relatif}")
            cible.parent.mkdir(parents=True, exist_ok=True)
            cible.write_bytes(contenu)
        inscrits.append({"chemin": cible.relative_to(sortie).as_posix(), "url": description["url"],
                         "octets": len(contenu), "sha256": hashlib.sha256(contenu).hexdigest()})
    return {
        "id": f"polyhaven:{identifiant}", "genre": genre, "resolution": resolution,
        "usage": article.get("usage", ""), "source": f"https://polyhaven.com/a/{identifiant}",
        "licence": "CC0-1.0", "licence_url": "https://polyhaven.com/license",
        "attribution_requise": False, "modifications": "aucune",
        "date_acces": date.today().isoformat(), "fichiers": inscrits,
    }


def lire_registre() -> dict:
    return json.loads(REGISTRE.read_text(encoding="utf-8"))


def verifier(sortie: Path) -> list[str]:
    """Signale tout fichier manquant, modifié ou non inscrit."""
    problemes, connus = [], set()
    telecharges = set()
    for ressource in lire_registre()["ressources"]:
        if not ressource.get("licence"):
            problemes.append(f"licence absente : {ressource.get('id')}")
        # Un son mixé du dépôt peut créditer plusieurs sources sur des fiches distinctes.
        dans_depot = ressource.get("dans_le_depot")
        base = RACINE if dans_depot else sortie
        destinations = set() if dans_depot else telecharges
        for fichier in ressource.get("fichiers", []):
            chemin = base / fichier["chemin"]
            cible = chemin.resolve()
            if cible in destinations:
                problemes.append(f"chemin en double : {fichier['chemin']}")
            destinations.add(cible)
            connus.add(cible)
            if not chemin.exists():
                etat = "absent" if ressource.get("dans_le_depot") else "à télécharger"
                problemes.append(f"{etat} : {fichier['chemin']}")
            elif hashlib.sha256(chemin.read_bytes()).hexdigest() != fichier["sha256"]:
                problemes.append(f"modifié : {fichier['chemin']}")
    if sortie.exists():
        for chemin in sortie.rglob("*"):
            if chemin.is_file() and chemin.suffix not in (".import", ".uid") and chemin.name != ".gdignore" \
                    and chemin.resolve() not in connus:
                problemes.append(f"non inscrit au registre : {chemin.relative_to(sortie)}")
    return problemes


def main() -> int:
    a = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    a.add_argument("--liste", type=Path)
    a.add_argument("--sortie", type=Path, default=RACINE / "prototypes" / "banc_rendu" / "tiers")
    a.add_argument("--verifier", action="store_true")
    o = a.parse_args()
    if o.verifier:
        problemes = verifier(o.sortie)
        print("\n".join(problemes) or "Registre conforme.")
        return 1 if problemes else 0
    if not o.liste:
        a.error("--liste ou --verifier est requis")
    registre, echecs = lire_registre(), 0
    for article in json.loads(o.liste.read_text(encoding="utf-8")):
        try:
            fiche = telecharger(article, o.sortie)
        except Exception as erreur:  # une ressource retirée ne doit pas bloquer les autres
            print(f"ÉCHEC {article.get('id')} : {erreur}", file=sys.stderr)
            echecs += 1
            continue
        registre["ressources"] = [r for r in registre["ressources"] if r["id"] != fiche["id"]] + [fiche]
        REGISTRE.write_text(json.dumps(registre, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
        print(f"OK {article['id']} : {sum(f['octets'] for f in fiche['fichiers']) / 1e6:.1f} Mo")
    return 1 if echecs else 0


if __name__ == "__main__":
    raise SystemExit(main())
