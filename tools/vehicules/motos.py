"""Coût des modèles nus des motos avant et après T-219, sans import éditeur."""
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

from comparer import BASE, ICI, triangles

MOTOS = "7fac51b8837201761258fd346ab5461734fcea37"


def mesurer(projet):
    (projet / "project.godot").write_text("config_version=5\n")
    shutil.copyfile(ICI / "motos.gd", projet / "motos.gd")
    shaders = projet / "vehicules_loin"
    shaders.mkdir()
    for fichier in ("carrosserie.gdshader", "vitrage.gdshader", "figure.gdshaderinc"):
        (shaders / fichier).write_bytes(subprocess.check_output([
            "git", "cat-file", "blob", f"{BASE}:prototypes/ville_3d/vehicules_loin/{fichier}"
        ], cwd=ICI, env=dict(os.environ, GIT_NO_LAZY_FETCH="1")))
    for nom in ("base", "taxi", "route"):
        revision = BASE if nom == "base" else MOTOS
        for extension in ("glb", "res"):
            chemin = f"modeles/motos/moto_{nom}_125"
            if nom == "base":
                chemin = ("modeles/vehicules/moto_taxi" if extension == "glb"
                          else "vehicules_loin/figures/moto_taxi")
            contenu = subprocess.check_output([
                "git", "cat-file", "blob",
                f"{revision}:prototypes/ville_3d/{chemin}.{extension}"
            ], cwd=ICI, env=dict(os.environ, GIT_NO_LAZY_FETCH="1"))
            (projet / f"{nom}.{extension}").write_bytes(contenu)
            if extension == "glb":
                print(nom, triangles(contenu), "triangles GLB", flush=True)
    subprocess.run([sys.executable, ".agent/skills/godot-gdscript/scripts/gd_check.py",
                    "--project", str(projet), "--no-import", str(projet / "motos.gd")],
                   cwd=ICI.parents[1], check=True, timeout=160)
    journal = projet / "mesure.log"
    subprocess.run([os.environ["GODOT"], "--path", str(projet), "--log-file", str(journal),
                    "--audio-driver", "Dummy", "--rendering-method", "gl_compatibility",
                    "--resolution", "1600x900", "--fixed-fps", "60", "--quit-after", "100",
                    "--script", "res://motos.gd"], check=True, timeout=120)
    texte = journal.read_text(encoding="utf8")
    if "MOTOS_OK" not in texte or "ERROR:" in texte.replace("ERROR: Can't create shader cache folder", "").replace("ERROR: Failed to read the root certificate store.", ""):
        raise RuntimeError("Mesures incomplètes")
    sortie = ICI.parents[1] / "docs/visuels/vehicules-cameroun"
    sortie.mkdir(parents=True, exist_ok=True)
    for image in projet.glob("*.jpg"):
        shutil.copyfile(image, sortie / ("moto-" + image.name))


if __name__ == "__main__":
    with tempfile.TemporaryDirectory(dir=ICI) as tmp:
        mesurer(Path(tmp))
