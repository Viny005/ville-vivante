"""Vérifie les relevés du parcours et résume les écarts par éclairage."""
from pathlib import Path


def verifier(texte, lots=False):
    lignes = iter(texte.splitlines())
    for ligne in lignes:
        if ligne.startswith("triangles "):
            break
    for angle in (-48, -12):
        mesures = {"temoin": [], "sol": [], ("lots" if lots else "sol_arbres"): []}
        for vue in range(2):
            for avance in range(-4, 5, 2):
                position = f"vue {vue} angle {angle} avance {avance}"
                if next(lignes, "") != position:
                    raise ValueError(position)
                nom, visible, ombres, primitives = next(lignes).split()
                if nom != "reference" or min(map(int, (visible, ombres, primitives))) <= 0:
                    raise ValueError(position)
                for mode, serie in mesures.items():
                    if mode != "temoin":
                        retrait = next(lignes).split()
                        if retrait[:2] != ["emetteurs", "retires"] or int(retrait[2]) <= 0:
                            raise ValueError(position)
                    nom, appels, cout, triangles = next(lignes).split()
                    gain_visible = int(visible) - int(appels)
                    if (nom, triangles) != (mode, primitives) or int(appels) <= 0 or (
                        gain_visible <= 0 if mode == "lots" else gain_visible != 0
                    ):
                        raise ValueError(f"{position} : géométrie ou appels visibles modifiés")
                    gain = int(ombres) - int(cout)
                    if int(cout) <= 0 or (gain != 0 if mode == "temoin" else gain <= 0):
                        raise ValueError(f"{position} : ombres inattendues pour {mode}")
                    p, pixels, m, maximum = next(lignes).split()
                    if (p, m) != ("pixels", "max") or not 0 <= int(maximum) <= 255:
                        raise ValueError(position)
                    if mode == "lots" and gain != mesures["sol"][-1][0]:
                        raise ValueError(f"{position} : ombres différentes du sol seul")
                    if not 0 <= int(pixels) <= 1280 * 720 or (int(pixels) > 0) != (int(maximum) > 10):
                        raise ValueError(f"{position} : différence de pixels incohérente")
                    serie.append((gain, int(pixels), int(maximum), gain_visible))
        for mode, serie in mesures.items():
            gains, pixels, maxima, visibles = zip(*serie)
            print(angle, mode, min(gains), max(gains), max(pixels), max(maxima),
                  "visibles", min(visibles), max(visibles))
    if list(lignes) != ["FIN"]:
        raise ValueError("Fin de parcours invalide")


if __name__ == "__main__":
    verifier(Path(__file__).with_name("parcours.txt").read_text(encoding="utf-8").strip())
    verifier(Path(__file__).with_name("lots.txt").read_text(encoding="utf-8").strip(), lots=True)
