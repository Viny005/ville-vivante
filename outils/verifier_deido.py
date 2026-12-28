"""Contrôle manuel de Deïdo : python outils/verifier_deido.py DOSSIER SHA
DOSSIER/SHA contient un PNG Godot par lot et son compte rendu .txt.
Vérifier à l'œil le lieu et la version. Le script contrôle les pièces uniquement.
"""
import argparse
import re
from pathlib import Path
from hashlib import sha256
from struct import unpack

LOTS = {
    "voirie": "Faire le tour du rond-point à pied et en voiture, tester chaque sortie.",
    "batiments": "Vérifier façades, accès aux commerces et collisions des habitations.",
    "vie": "Observer trafic et piétons le jour puis activité nocturne.",
    "missions": "Tester acceptation, refus, fin et reprise après sauvegarde.",
    "performance": "Rejouer le parcours, relever FPS, matériel et erreurs Godot.",
}


def verifier(dossier):
    vus = set()
    manquants = []
    for lot, consigne in LOTS.items():
        try:
            image = (dossier / (lot + ".png")).read_bytes()
            rapport = (dossier / (lot + ".txt")).read_text(encoding="utf8").strip()
            if (image.startswith(b"\x89PNG\r\n\x1a\n") and len(image) > 32
                    and min(unpack(">II", image[16:24])) > 0
                    and image.endswith(b"IEND\xaeB\x60\x82")
                    and rapport and sha256(image).digest() not in vus):
                vus.add(sha256(image).digest())
                continue
        except (OSError, UnicodeError):
            pass
        manquants.append(lot)
        print(lot, consigne)
    return manquants


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("dossier", type=Path)
    p.add_argument("sha")
    a = p.parse_args()
    if not re.fullmatch("[0-9a-f]{40}", a.sha):
        p.error("SHA Git complet requis")
    if verifier(a.dossier / a.sha):
        raise SystemExit(1)
    print("Pièces présentes. Relecture humaine requise.")
