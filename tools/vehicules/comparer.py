"""Comparaison hors ligne des GLB de T-200. Ajouter --rendu pour Godot 4.8."""
import argparse
import hashlib
import json
import os
import shutil
from pathlib import Path
import struct
import subprocess
import sys
import tempfile

ICI = Path(__file__).resolve().parent
BASE = "ece8d4b8dc676317afc7acce0cc82ab50af92a35"
PR = "bfedfbf1f0b80a9df59ed1e089862ed3ca4a5943"
FLOTTE = ("taxi", "berline", "citadine", "monospace")
CAR = "94a67694f17d35a03879258f609eccd6b2fb6b01"
MOTOS = "7fac51b8837201761258fd346ab5461734fcea37"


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


def comparer(dossier, rendu, complete=False, car_local=False):
    (dossier / "project.godot").write_text("config_version=5\n")
    flotte = FLOTTE
    if car_local:
        complete = True
    if complete:
        flotte += ("moto_taxi_125", "moto_route_125", "car")
    if rendu:
        script = dossier / "mesurer.gd"
        shutil.copyfile(ICI / script.name, script)
        subprocess.run([sys.executable, ".agent/skills/godot-gdscript/scripts/gd_check.py",
                        "--project", str(dossier), str(script), "--no-import"],
                       cwd=ICI.parents[1], check=True, timeout=160)
    for rev in (BASE, PR):
        total = 0
        for place, genre in enumerate(flotte):
            source, famille, nom = rev, "vehicules", genre
            if rev == BASE:
                nom = ("taxi", "berline", "berline", "berline",
                       "moto_taxi", "moto_taxi", "camion")[place]
            elif genre.startswith("moto_"):
                source, famille = MOTOS, "motos"
            elif genre == "car":
                source = CAR
            chemin = f"prototypes/ville_3d/modeles/{famille}/{nom}.glb"
            if car_local and genre == "car" and rev == PR:
                glb = (ICI.parents[1] / chemin).read_bytes()
                source = hashlib.sha256(glb).hexdigest()
                print("Minibus local SHA-256", source, flush=True)
            else:
                glb = subprocess.check_output(
                    ["git", "cat-file", "blob", f"{source}:{chemin}"], cwd=ICI,
                    env=dict(os.environ, GIT_NO_LAZY_FETCH="1"))
            n = triangles(glb)
            print(source[:7], genre, nom, n, flush=True)
            total += n
            (dossier / f"{place}.glb").write_bytes(glb)
        print("Total GLB", total, flush=True)
        if rendu:
            sortie = ICI.parents[1] / "docs/visuels/vehicules-cameroun"
            sortie.mkdir(parents=True, exist_ok=True)
            nom_vue = f"flotte-{rev[:7]}"
            if complete:
                nom_vue = "sept-base" if rev == BASE else "sept-assemblage"
            if car_local:
                nom_vue += "-car-local"
            resultat = subprocess.run([
                os.environ["GODOT"], "--path", str(dossier), "--log-file",
                str(dossier / "godot.log"), "--audio-driver", "Dummy",
                "--rendering-method", "gl_compatibility", "--resolution", "1600x900",
                "--fixed-fps", "60", "--quit-after", "100", "--script",
                "res://mesurer.gd", "--", str(sortie / f"{nom_vue}.jpg"),
                str(len(flotte)), str(total)
            ], timeout=120, check=True, stdout=subprocess.PIPE, text=True)
            print(resultat.stdout)
            if "MESURE_OK" not in resultat.stdout:
                raise RuntimeError("Mesure incomplète")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--rendu", action="store_true")
    parser.add_argument("--complete", action="store_true")
    parser.add_argument("--car-local", action="store_true",
                        help="Comparer les sept véhicules avec le minibus du dossier de travail")
    args = parser.parse_args()
    with tempfile.TemporaryDirectory(dir=ICI) as tmp:
        comparer(Path(tmp), args.rendu, args.complete, args.car_local)
