"""Contrôle hors ligne des véhicules de T-200 et T-219, depuis la racine."""
import argparse
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tarfile
import tempfile

ICI = Path(__file__).resolve().parent
RACINE = ICI.parents[1]
REV = "7fac51b8837201761258fd346ab5461734fcea37"
FICHIERS = [
    "gabarits.gd", "rayures.gdshader", "vehicules_loin", "modeles/motos", "modeles/vehicules",
]


def godot(projet, *options):
    subprocess.run([os.environ["GODOT"], "--path", str(projet),
                    "--log-file", str(projet / "banc.log"), "--audio-driver", "Dummy",
                    "--rendering-method", "gl_compatibility", *options],
                   check=True, timeout=160)


def verifier(projet, copier):
    archive = projet / "sources.tar"
    subprocess.run(["git", "archive", "-o", str(archive),
                    REV + ":prototypes/ville_3d", *FICHIERS], check=True,
                   cwd=RACINE, env=dict(os.environ, GIT_NO_LAZY_FETCH="1"))
    with tarfile.open(archive) as source:
        source.extractall(projet, filter="data")
    (projet / "project.godot").write_text("config_version=5\n")
    # Variante expérimentale du matériau distant, inactive sur les vues témoins.
    shader = projet / "vehicules_loin/carrosserie.gdshader"
    code = shader.read_text(encoding="utf8")
    for marque, ajout in [
        ("varying flat int role;", "uniform float usure_diffuse = 0.0;"),
        ("float coeur = arrachee", "nue = max(nue, usure_diffuse * force);"),
    ]:
        if code.count(marque) != 1:
            raise RuntimeError("Shader inattendu : " + marque)
        code = code.replace(marque, ajout + "\n" + marque)
    shader.write_text(code, encoding="utf8")

    script = projet / "familles.gd"
    shutil.copyfile(ICI / script.name, script)
    subprocess.run([sys.executable, ".agent/skills/godot-gdscript/scripts/gd_check.py",
                    "--project", str(projet), str(script), "--no-import"], cwd=RACINE, check=True, timeout=160)
    godot(projet, "--resolution", "1600x900", "--fixed-fps", "60",
          "--quit-after", "1600", "--script", "res://familles.gd")
    journal = (projet / "banc.log").read_text(encoding="utf8")
    if "SCRIPT ERROR:" in journal or "FAMILLES_OK" not in journal or journal.count("BASCULE ") != 6:
        raise RuntimeError("Contrôle incomplet")
    images = list(projet.glob("controle-*.jpg"))
    if len(images) != 12:
        raise RuntimeError("Captures manquantes")
    if copier:
        for image in images:
            shutil.copyfile(image, RACINE / "docs/visuels/vehicules-cameroun" / image.name)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--verifier", action="store_true", help="Ne pas remplacer les captures du dépôt")
    options = parser.parse_args()
    with tempfile.TemporaryDirectory(dir=ICI) as tmp:
        verifier(Path(tmp), not options.verifier)
