"""Mesure hors ligne des silhouettes au repos dans Godot 4.8."""
import os
import shutil
import tarfile
import subprocess
import sys
import tempfile
from pathlib import Path

from familles import ICI, RACINE, REV, FICHIERS, godot


def mesurer(projet):
    archive = projet / "sources.tar"
    subprocess.run(["git", "archive", "-o", str(archive),
                    REV + ":prototypes/ville_3d", *FICHIERS], check=True,
                   cwd=RACINE, env=dict(os.environ, GIT_NO_LAZY_FETCH="1"))
    with tarfile.open(archive) as source:
        source.extractall(projet, filter="data")
    for nom in ("car.glb", "car_loin.glb"):
        shutil.copyfile(RACINE / "prototypes/ville_3d/modeles/vehicules" / nom, projet / nom)
    (projet / "project.godot").write_text("config_version=5\n")
    script = projet / "proportions.gd"
    shutil.copyfile(ICI / script.name, script)
    subprocess.run([sys.executable, ".agent/skills/godot-gdscript/scripts/gd_check.py",
                    "--project", str(projet), str(script), "--no-import"],
                   cwd=RACINE, check=True, timeout=160)
    godot(projet, "--headless", "--quit-after", "100", "--script", "res://proportions.gd")
    journal = (projet / "banc.log").read_text(encoding="utf8")
    erreurs = [ligne for ligne in journal.splitlines() if "ERROR:" in ligne
               and ligne.strip() != "ERROR: Failed to read the root certificate store."]
    if erreurs or journal.count("MESURE ") != 7:
        raise RuntimeError("Relevé incomplet ou erreur moteur")


if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as dossier:
        mesurer(Path(dossier))

