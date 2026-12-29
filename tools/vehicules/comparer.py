"""Comparaison hors ligne des GLB de T-200. Ajouter --rendu pour Godot 4.8."""
import json
import os
from pathlib import Path
import struct
import subprocess
import sys
import tempfile

ICI = Path(__file__).resolve().parent
BASE = "ece8d4b8dc676317afc7acce0cc82ab50af92a35"
PR = "bfedfbf1f0b80a9df59ed1e089862ed3ca4a5943"
FLOTTE = ("taxi", "berline", "citadine", "monospace")


def triangles(glb):
    magic, version, taille, longueur, chunk = struct.unpack_from("<4sIII4s", glb)
    if (magic, version, taille, chunk) != (b"glTF", 2, len(glb), b"JSON"):
        raise ValueError("En-tête GLB invalide")
    doc = json.loads(glb[20:20 + longueur])

    def compter(i):
        noeud = doc["nodes"][i]
        total = sum(compter(j) for j in noeud.get("children", []))
        if "mesh" in noeud:
            for p in doc["meshes"][noeud["mesh"]]["primitives"]:
                if p.get("mode", 4) != 4:
                    raise ValueError("Primitive autre que triangles")
                index = p.get("indices", p["attributes"]["POSITION"])
                n = doc["accessors"][index]["count"]
                if n % 3:
                    raise ValueError("Triangle incomplet")
                total += n // 3
        return total

    return sum(compter(i) for i in doc["scenes"][doc.get("scene", 0)]["nodes"])


def comparer(dossier, rendu):
    (dossier / "project.godot").write_text("config_version=5\n")
    for rev in (BASE, PR):
        total = 0
        for place, genre in enumerate(FLOTTE):
            nom = "berline" if rev == BASE and place >= 2 else genre
            chemin = f"prototypes/ville_3d/modeles/vehicules/{nom}.glb"
            glb = subprocess.check_output(
                ["git", "cat-file", "blob", f"{rev}:{chemin}"], cwd=ICI,
                env=dict(os.environ, GIT_NO_LAZY_FETCH="1"))
            n = triangles(glb)
            print(rev[:7], genre, nom, n, flush=True)
            total += n
            (dossier / f"{place}.glb").write_bytes(glb)
        print("Total GLB", total, flush=True)
        if rendu:
            sortie = ICI.parents[1] / "docs/visuels/vehicules-cameroun"
            sortie.mkdir(parents=True, exist_ok=True)
            resultat = subprocess.run([
                os.environ["GODOT"], "--path", str(dossier), "--log-file",
                str(dossier / "godot.log"), "--audio-driver", "Dummy",
                "--rendering-method", "gl_compatibility", "--resolution", "1600x900",
                "--fixed-fps", "60", "--quit-after", "100", "--script",
                str(ICI / "mesurer.gd"), "--", str(sortie / f"flotte-{rev[:7]}.jpg")
            ], timeout=120, check=True, stdout=subprocess.PIPE, text=True)
            print(resultat.stdout)
            if "MESURE_OK" not in resultat.stdout:
                raise RuntimeError("Mesure incomplète")


if __name__ == "__main__":
    with tempfile.TemporaryDirectory(dir=ICI) as tmp:
        comparer(Path(tmp), "--rendu" in sys.argv)
