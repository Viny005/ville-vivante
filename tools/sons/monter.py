"""Monte les sons du jeu à partir de vrais enregistrements libres (Freesound).

    pip install numpy scipy      (et ffmpeg)
    python tools/sons/monter.py DOSSIER_DES_SOURCES

Le dossier contient les enregistrements nommés par leur numéro Freesound (173153.mp3...).
Chaque extrait évite la musique, les voix d'enfants et les phrases isolées ; les voix
sont superposées pour qu'aucune conversation ne reste compréhensible.
"""
import hashlib
import json
import subprocess
import sys
from pathlib import Path

import numpy as np
from scipy.signal import butter, sosfilt

FE = 44100
RACINE = Path(__file__).resolve().parents[2]
SORTIE = RACINE / "prototypes/ville_3d/sons/fichiers"
REGISTRE = RACINE / "ressources/registre.json"
CC0 = ("CC0-1.0", "https://creativecommons.org/publicdomain/zero/1.0/")
CC_BY = ("CC-BY-4.0", "https://creativecommons.org/licenses/by/4.0/")
SOURCES = {
    "582962": ("SFXAFRIK", "AMBTraf Ambience market hawker traffic near road BY SKY SOUND LIBRARY", CC_BY),
    "173153": ("felix.blume", "Market in Africa, in the small village of Diafarabé (Mali)", CC0),
    "176385": ("felix.blume", "African Town : BAMAKO", CC0),
    "451118": ("kyles", "traffic heavy dense close city big street center throaty mopeds horns Casablanca, Morocco MS", CC0),
    "574322": ("3bagbrew", "Jerry Honda 125 Kickstart & ride off", CC0),
    "432804": ("JanIsAGuy", "Passing motorcycle", CC0),
    "182474": ("keweldog", "car horn", CC0),
    "435506": ("BenjaminNelan", "Rooster Crow 3", CC0),
    "705299": ("felix.blume", "Dogs barking far with echo in a small village at night", CC0),
    "395939": ("felix.blume", "Night in Haiti: crickets, dogs, some sounds of the city far away", CC0),
    "132823": ("Benboncan", "Rain on Corrugated Iron", CC_BY),
}


def lire(numero, debut, duree, canaux=1, vitesse=1.0):
    """Extrait en flottants, (canaux, n), ramené au même niveau moyen."""
    fichier = next(DOSSIER.glob(numero + ".mp3"))
    brut = subprocess.run(["ffmpeg", "-v", "error", "-ss", str(debut), "-t", str(duree * vitesse + .1), "-i", str(fichier),
                           "-af", f"aresample={FE},asetrate={FE * vitesse:.0f},aresample={FE}", "-ac", str(canaux), "-f", "f32le", "-"],
                          capture_output=True, check=True).stdout
    x = np.frombuffer(brut, "<f4").reshape(-1, canaux).T[:, :int(duree * FE)].astype(float)
    assert x.shape[1] >= int(duree * FE) - 200, (numero, "extrait trop court", x.shape[1] / FE)
    return x / np.sqrt((x ** 2).mean())


def boucler(x, fondu=2.0):
    """Fond la fin dans le début, à puissance constante : aucun raccord audible."""
    f = int(fondu * FE)
    pente = np.linspace(0, np.pi / 2, f)
    y = x[:, :-f].copy()
    y[:, :f] = y[:, :f] * np.sin(pente) + x[:, -f:] * np.cos(pente)
    return y


def egaliser(x, pas=2.0):
    """Efface les lentes variations de niveau, pour que la boucle reste régulière."""
    n = int(pas * FE)
    e = np.sqrt(np.convolve(np.pad((x ** 2).mean(0), (n // 2, n - 1 - n // 2), "edge"), np.ones(n) / n, "valid"))
    return x / e


def grillons():
    """Les chiens et les coqs de la nuit sont graves : le filtre ne garde que les insectes."""
    return boucler(sosfilt(butter(4, 2500, "high", fs=FE, output="sos"), lire("395939", 54, 18, 2)))


def bords(x, debut=.01, fin=.15):
    a, b = int(debut * FE), int(fin * FE)
    x[:, :a] *= np.linspace(0, 1, a)
    x[:, -b:] *= np.linspace(1, 0, b) ** 2
    return x


def couches(numero, extraits, duree):
    return sum(g * lire(numero, d, duree, 1, v) for d, v, g in extraits)


def moteur_moto():
    """Honda 125 au ralenti : régime ramené à une valeur fixe, puis bouclé."""
    x = lire("574322", 19.2, 1.75)[0]
    temps = np.arange(len(x)) / FE
    regime = np.interp(temps, [0, .3, .55, .8, 1.05, 1.3, 1.55, 1.75], [33, 33, 32, 30, 29, 27.5, 29, 30.5])
    phase = np.cumsum(regime) / FE
    cycles = np.arange(0, phase[-1], 26 / FE)
    return boucler(np.interp(cycles, phase, x)[None], .35)


# Nom du fichier : numéros des sources, niveau moyen (dBFS), montage.
SONS = {
    "ville": (["451118", "176385"], -24, lambda: boucler(lire("451118", 47, 30, 2) + .75 * lire("176385", 101, 30, 2))),
    "marche": (["582962", "173153"], -22, lambda: boucler(
        couches("582962", [(3, 1, 1), (62, .97, 1), (76, 1.04, 1)], 40) + couches("173153", [(20, 1.03, .7), (62, .97, .7), (104, 1.05, .7), (150, .94, .7)], 40))),
    "foule": (["173153"], -22, lambda: boucler(couches("173153", [(3, 1, 1), (38, .96, 1), (74, 1.04, 1), (110, .98, 1), (146, 1.02, 1), (182, .94, 1), (56, 1.06, 1), (128, .92, 1)], 34))),
    "insectes": (["395939"], -26, grillons),
    "pluie_forte": (["132823"], -19, lambda: boucler(egaliser(lire("132823", 1, 18, 2)))),
    "moteur_moto": (["574322"], -20.5, moteur_moto),
    "moto_passage": (["432804"], -21, lambda: bords(lire("432804", 0, 4.6), .6, 1.0)),
    "klaxon_1": (["182474"], -19, lambda: bords(lire("182474", .85, 2.2), .05, .5)),
    "chien": (["705299"], -21, lambda: bords(lire("705299", 12.8, 4.8), .1, .5)),
    "coq": (["435506"], -18, lambda: bords(lire("435506", 0, 2.1), .01, .2)),
}


def monter(nom):
    _, niveau, montage = SONS[nom]
    x = montage()
    x = x * 10 ** (niveau / 20) / np.sqrt((x ** 2).mean())
    x = np.where(np.abs(x) > .5, np.sign(x) * (.5 + .35 * np.tanh((np.abs(x) - .5) / .35)), x)   # crêtes adoucies
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(FE), "-ac", str(len(x)), "-i", "-", "-map_metadata", "-1",
                    "-fflags", "+bitexact", "-flags:a", "+bitexact", "-c:a", "libvorbis", "-q:a", "4", str(SORTIE / f"{nom}.ogg")],
                   input=x.T.astype("<f4").tobytes(), check=True)
    print(f"{nom:13} {x.shape[1] / FE:5.1f} s  crête {20 * np.log10(np.abs(x).max()):5.1f} dB  {(SORTIE / f'{nom}.ogg').stat().st_size // 1024} Ko")


def inscrire():
    """Une fiche par enregistrement, avec les fichiers du jeu qui en contiennent un extrait."""
    registre = json.loads(REGISTRE.read_text(encoding="utf-8"))
    reels, fiches = set(), []
    for numero, (auteur, titre, (licence, lien)) in SOURCES.items():
        fichiers = [SORTIE / f"{n}.ogg" for n, (s, _, _) in SONS.items() if numero in s]
        reels |= {str(f.relative_to(RACINE)) for f in fichiers}
        page = f"https://freesound.org/people/{auteur}/sounds/{numero}/"
        fiches.append({
            "id": f"freesound:{numero}", "genre": "son", "usage": "ambiance sonore de la ville", "titre": titre,
            "source": page, "auteur": auteur, "licence": licence, "licence_url": lien, "attribution_requise": licence != "CC0-1.0",
            "attribution": f"« {titre} » par {auteur}, {page}, {licence.replace('CC-BY-4.0', 'CC BY 4.0').replace('CC0-1.0', 'CC0 1.0')} ({lien}), modifié",
            "modifications": "extrait de l'écoute publique, mixé, bouclé ou raccourci, niveau ajusté", "date_acces": "2026-12-27", "dans_le_depot": True,
            "fichiers": [{"chemin": str(f.relative_to(RACINE)), "octets": f.stat().st_size, "sha256": hashlib.sha256(f.read_bytes()).hexdigest()}
                         for f in fichiers]})
    autres = [r for r in registre["ressources"] if not r["id"].startswith("freesound:")]
    for r in autres:
        if r["id"] == "ville-vivante:sons":
            r["fichiers"] = [f for f in r["fichiers"] if f["chemin"] not in reels]
    registre["ressources"] = autres + fiches
    REGISTRE.write_text(json.dumps(registre, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


if __name__ == "__main__":
    DOSSIER = Path(sys.argv[1])
    for nom in SONS:
        monter(nom)
    inscrire()
