"""Télécharge des ressources CC0 de Poly Haven et tient le registre des licences.

    python tools/telecharger_ressources.py --liste tools/ressources_akwa.json
    python tools/telecharger_ressources.py --verifier

Chaque fichier est contrôlé par la taille et l'empreinte MD5 publiées par
Poly Haven : ce contrôle détecte une erreur de transfert, pas un fichier
remplacé sur le site. Le fichier est donc aussi comparé à l'empreinte SHA-256
déjà inscrite au registre ; un écart est refusé, sauf avec l'option
--remplacer-empreinte. Il en va de même d'un fichier inscrit que le site ne
propose plus ou propose sous un autre nom : son empreinte ne quitte pas le
registre sans cette option. Rien n'est acheté, aucun compte n'est utilisé. Un
fichier déjà conforme n'est pas repris.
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
# Seules adresses lues, au départ comme après une redirection.
AUTORISEES = (API + "/",) + HOTES
TAILLE_MAX = 512 * 1024 * 1024
AGENT = "VilleVivante-outil-ressources/1.0"
RACINE = Path(__file__).resolve().parent.parent
REGISTRE = RACINE / "ressources" / "registre.json"
# Godot attend la convention OpenGL pour les normales. "arm" = AO, rugosité, métal.
CARTES = {"Diffuse": "jpg", "nor_gl": "jpg", "arm": "jpg"}
RESOLUTIONS = ("1k", "2k", "4k")


def adresse_sure(url: str) -> str:
    if not url.startswith(AUTORISEES):
        raise ValueError(f"hôte inattendu : {url}")
    return url


class Redirection(urllib.request.HTTPRedirectHandler):
    """Refuse toute redirection vers une adresse non autorisée."""

    def redirect_request(self, req, fp, code, msg, headers, newurl):
        return super().redirect_request(req, fp, code, msg, headers, adresse_sure(newurl))


def ouvrir(url: str, limite: int = TAILLE_MAX) -> bytes:
    """Lit une adresse autorisée, sans dépasser `limite` octets."""
    requete = urllib.request.Request(adresse_sure(url), headers={"User-Agent": AGENT})
    with urllib.request.build_opener(Redirection).open(requete, timeout=120) as reponse:
        adresse_sure(reponse.geturl())
        contenu = reponse.read(limite + 1)
    if len(contenu) > limite:
        raise ValueError(f"réponse trop volumineuse : {url}")
    return contenu


def choisir(fichiers: dict, genre: str, resolution: str) -> list[tuple[str, dict]]:
    """Retourne [(chemin relatif, description)] pour une ressource."""
    if genre == "texture":
        choix = []
        for carte, extension in CARTES.items():
            description = fichiers.get(carte, {}).get(resolution, {}).get(extension)
            if description:
                choix.append((Path(description["url"]).name, description))
        if "Diffuse" not in fichiers:
            raise ValueError("carte de couleur absente")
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


def empreintes_inscrites(registre: dict, identifiant: str) -> dict[str, str]:
    """Retourne {chemin: SHA-256} pour une ressource déjà inscrite au registre."""
    return {f["chemin"]: f["sha256"] for r in registre["ressources"]
            if r["id"] == f"polyhaven:{identifiant}" for f in r.get("fichiers", [])}


def telecharger(article: dict, sortie: Path, lire=ouvrir, inscrites: dict | None = None,
                remplacer: bool = False) -> dict:
    """`inscrites` : empreintes SHA-256 du registre, que seul `remplacer` permet de changer."""
    identifiant, genre = article["id"], article["genre"]
    resolution = article.get("resolution", "2k")
    if resolution not in RESOLUTIONS:
        raise ValueError(f"résolution refusée : {resolution}")
    if not identifiant.replace("_", "").replace("-", "").isalnum():
        raise ValueError(f"identifiant refusé : {identifiant}")
    fichiers = json.loads(lire(f"{API}/files/{identifiant}"))
    dossier = sortie / genre / identifiant
    choix = [(destination_sure(dossier, relatif), relatif, description)
             for relatif, description in choisir(fichiers, genre, resolution)]
    # Avant toute lecture ou écriture : un chemin inscrit ne quitte pas le registre en silence,
    # sinon un contenu remplacé, resservi plus tard sous ce nom, n'aurait plus rien à quoi être comparé.
    proposes = {cible.relative_to(sortie).as_posix() for cible, _, _ in choix}
    for chemin in sorted(set(inscrites or {}) - proposes):
        if not remplacer:
            raise ValueError(f"fichier inscrit au registre mais absent du site : {chemin} "
                             "(--remplacer-empreinte pour l'accepter)")
        print(f"ALERTE empreinte retirée du registre : {chemin}", file=sys.stderr)
    inscrits = []
    for cible, relatif, description in choix:
        chemin = cible.relative_to(sortie).as_posix()
        present = cible.exists() and conforme(cible.read_bytes(), description)
        if present:
            contenu = cible.read_bytes()
        else:
            if not description["url"].startswith(HOTES):
                raise ValueError(f"hôte inattendu : {description['url']}")
            if description["size"] > TAILLE_MAX:
                raise ValueError(f"taille annoncée refusée : {relatif}")
            # Borne de lecture : la taille annoncée, pas seulement le plafond fixe.
            contenu = lire(description["url"], description["size"])
            if not conforme(contenu, description):
                raise ValueError(f"empreinte incorrecte : {relatif}")
        sha256 = hashlib.sha256(contenu).hexdigest()
        if (inscrites or {}).get(chemin, sha256) != sha256:
            if not remplacer:
                raise ValueError(f"empreinte différente du registre : {chemin} "
                                 "(--remplacer-empreinte pour l'accepter)")
            print(f"ALERTE empreinte du registre remplacée : {chemin}", file=sys.stderr)
        if not present:
            cible.parent.mkdir(parents=True, exist_ok=True)
            cible.write_bytes(contenu)
        inscrits.append({"chemin": chemin, "url": description["url"],
                         "octets": len(contenu), "sha256": sha256})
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
    for ressource in lire_registre()["ressources"]:
        if not ressource.get("licence"):
            problemes.append(f"licence absente : {ressource.get('id')}")
        base = RACINE if ressource.get("dans_le_depot") else sortie
        for fichier in ressource.get("fichiers", []):
            chemin = base / fichier["chemin"]
            connus.add(chemin.resolve())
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
    a.add_argument("--remplacer-empreinte", action="store_true",
                   help="accepte un fichier dont l'empreinte SHA-256 diffère de celle du registre, "
                        "ou qu'une empreinte inscrite quitte le registre")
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
            fiche = telecharger(article, o.sortie, ouvrir,
                                empreintes_inscrites(registre, str(article.get("id"))),
                                o.remplacer_empreinte)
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
