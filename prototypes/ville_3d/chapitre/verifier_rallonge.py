"""Depuis la racine du dépôt, sur les objets locaux de la PR 66 uniquement."""
import os
from pathlib import Path
import subprocess
import sys
import tempfile

HERE = Path(__file__).resolve().parent
REV = "16856306ccc755b0a66a3934f5aecd129d9f271e"


def verifier(projet):
    for nom in ("mission", "mission_libre", "inventaire", "chapitre/akwa",
                "chapitre/suite", "city_conditions", "reglages/chapitre",
                "reglages/mission", "reglages/passants", "reglages/objets", "reglages_visuels"):
        cible = projet / (nom + ".gd")
        cible.parent.mkdir(parents=True, exist_ok=True)
        cible.write_bytes(subprocess.check_output([
            "git", "--no-lazy-fetch", "cat-file", "blob",
            f"{REV}:prototypes/ville_3d/{nom}.gd"]))
    (projet / "project.godot").write_text("config_version=5\n")
    essai = projet / "essai_rallonge.gd"
    essai.write_bytes((HERE / "essai_rallonge.gd.in").read_bytes())
    subprocess.run(["git", "apply", "--no-index", "-p3", "--directory", projet.relative_to(Path.cwd()).as_posix(), HERE / "rallonge.patch"],
                   check=True)
    if b'possede(owner,"rallonge")' not in (projet / "mission_libre.gd").read_bytes():
        raise RuntimeError("Correctif non appliqué")
    subprocess.run([sys.executable, ".agent/skills/godot-gdscript/scripts/gd_check.py",
                    "--project", projet, essai, projet / "mission_libre.gd"], check=True)
    for phase in ("depot", "livraison", "epilogue"):
        sortie = subprocess.check_output([
            os.environ["GODOT"], "--headless", "--path", projet,
            "--quit-after", "120", "--script", essai, "--", phase
        ], timeout=160)
        sys.stdout.buffer.write(sortie)
        if ("OK " + phase).encode() not in sortie.splitlines():
            raise RuntimeError(f"Phase inachevée : {phase}")


if __name__ == "__main__":
    with tempfile.TemporaryDirectory(dir=HERE) as dossier:
        verifier(Path(dossier))

