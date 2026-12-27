"""Monte le fond sonore propre à chaque zone, avec les enregistrements déjà choisis pour les sons.

    python tools/ambiances/monter.py DOSSIER_DES_SOURCES

Mêmes sources, mêmes règles et mêmes dépendances que tools/sons/monter.py.
"""
import hashlib
import json
import sys
from pathlib import Path

from scipy.signal import butter, sosfilt

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "sons"))
import monter as sons  # noqa: E402

SORTIE = sons.RACINE / "prototypes/ville_3d/ambiances/fichiers"


def filtrer(x, genre, frequence, ordre=2):
    return sosfilt(butter(ordre, frequence, genre, fs=sons.FE, output="sos"), x)


def axe():
    """Circulation dense, toute proche."""
    return sons.boucler(sons.lire("451118", 22, 28, 2) + .9 * sons.lire("451118", 77, 28, 2, .98))


def bureaux():
    """La même ville derrière les immeubles : grave et sourde, sans voix."""
    rue = sons.lire("451118", 50, 26, 2) + .6 * sons.lire("451118", 1, 26, 2, .96)
    return sons.boucler(filtrer(rue, "low", 700) + .12 * rue)


def habitations():
    """Rue calme de Bamako ; le voisinage s'entend à travers les murs, sans mot reconnaissable."""
    rue = sons.lire("176385", 47, 26, 2) + .8 * sons.lire("176385", 104, 26, 2, .97) + .8 * sons.lire("176385", 146, 26, 2)
    voisins = sum(sons.lire("173153", debut, 26, 1, vitesse) for debut, vitesse in [(38, .96), (74, 1.04), (110, .98), (146, 1.02)])
    return sons.boucler(filtrer(rue, "high", 120) + .5 * filtrer(voisins, "low", 900))


# Nom du fichier : numéros des sources, niveau moyen (dBFS), montage.
FONDS = {
    "fond_axe": (["451118"], -22, axe),
    "fond_bureaux": (["451118"], -21, bureaux),
    "fond_habitations": (["176385", "173153"], -22, habitations),
}


def inscrire():
    """Une fiche par fond, avec le crédit de chaque enregistrement employé."""
    registre = json.loads(sons.REGISTRE.read_text(encoding="utf-8"))
    credits = {r["id"]: r for r in registre["ressources"]}
    fiches = []
    for nom, (sources, _, montage) in FONDS.items():
        origines = [credits[f"freesound:{n}"] for n in sources]
        assert all(o["licence"] == "CC0-1.0" for o in origines), "une fiche commune suppose une licence commune"
        fichier = SORTIE / f"{nom}.ogg"
        fiches.append({
            "id": f"ambiances:{nom}", "genre": "fond_sonore", "usage": "fond sonore d'une zone", "titre": montage.__doc__,
            "source": " ; ".join(o["source"] for o in origines), "auteur": " ; ".join(dict.fromkeys(o["auteur"] for o in origines)),
            "licence": origines[0]["licence"], "licence_url": origines[0]["licence_url"], "attribution_requise": False,
            "attribution": " ; ".join(o["attribution"] for o in origines),
            "modifications": "extraits de l'écoute publique, superposés, filtrés, bouclés, niveau ajusté",
            "date_acces": "2026-12-27", "dans_le_depot": True,
            "fichiers": [{"chemin": fichier.relative_to(sons.RACINE).as_posix(), "octets": fichier.stat().st_size,
                          "sha256": hashlib.sha256(fichier.read_bytes()).hexdigest()}]})
    registre["ressources"] = [r for r in registre["ressources"] if not r["id"].startswith("ambiances:")] + fiches
    sons.REGISTRE.write_text(json.dumps(registre, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


if __name__ == "__main__":
    sons.DOSSIER = Path(sys.argv[1])
    sons.SORTIE = SORTIE
    sons.SONS = FONDS
    for fond in FONDS:
        sons.monter(fond)
    inscrire()
