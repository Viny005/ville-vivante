"""Contrôle du trafic du jeu sur les deux premières fiches F2."""
import argparse
import hashlib
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

from familles import ICI, RACINE, godot
from comparer import PR, FLOTTE


def verifier(projet, pr59):
    source = RACINE / "prototypes/ville_3d"
    (projet / "project.godot").write_text("config_version=5\n")
    shutil.copyfile(ICI / "circulation.gd", projet / "circulation.gd")
    for nom in [
        "traffic.gd", "traffic_vehicle.gd", "vehicle_damage.gd",
        "reglages/vehicules.gd", "reglages_visuels.gd", "vehicule_realiste.gd",
        "personnage_realiste.gd", "geste_telephone.gd",
        "modeles/personnages/barthelemy_taximan.glb",
        "modeles/personnages/tchoumi_affaires.glb",
        "modeles/vehicules/taxi.glb", "modeles/vehicules/berline.glb",
        "modeles/vehicules/vitre_brisee.png", "modeles/vehicules/plaque_caracteres.png",
    ]:
        (projet / nom).parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(source / nom, projet / nom)
    if pr59:
        for modele in FLOTTE:
            nom = f"modeles/vehicules/{modele}.glb"
            (projet / nom).write_bytes(subprocess.check_output(
                ["git", "cat-file", "blob", f"{PR}:prototypes/ville_3d/{nom}"],
                cwd=RACINE, env=dict(os.environ, GIT_NO_LAZY_FETCH="1")))
    # Réutiliser les imports locaux seulement si les sources correspondent.
    cache = source / ".godot/imported"
    destination = projet / ".godot/imported"
    destination.mkdir(parents=True)
    for asset in list((projet / "modeles").rglob("*.*")):
        meta = source / (str(asset.relative_to(projet)) + ".import")
        fichiers = list(cache.glob(asset.name + "-*"))
        empreinte = hashlib.md5(asset.read_bytes()).hexdigest()
        if not meta.exists() or not any(
            p.suffix == ".md5" and f'source_md5="{empreinte}"' in p.read_text()
            for p in fichiers
        ):
            godot(projet, "--headless", "--import", "--quit-after", "1000")
            break
        shutil.copyfile(meta, asset.with_name(meta.name))
        for fichier in fichiers:
            shutil.copyfile(fichier, destination / fichier.name)
    subprocess.run([sys.executable, ".agent/skills/godot-gdscript/scripts/gd_check.py",
                    "--project", str(projet), "--no-import",
                    *(str(projet / nom) for nom in ("traffic.gd", "vehicule_realiste.gd", "circulation.gd"))],
                   cwd=RACINE, check=True, timeout=160)
    godot(projet, "--headless", "--quit-after", "180", "--fixed-fps", "60",
          "--script", "res://circulation.gd", "--", *(["pr59"] if pr59 else []))
    journal = (projet / "banc.log").read_text(encoding="utf8")
    if "SCRIPT ERROR:" in journal or "CIRCULATION_OK" not in journal:
        raise RuntimeError("Contrôle de circulation incomplet")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--pr59", action="store_true", help="Tester les quatre GLB de bfedfbf")
    args = parser.parse_args()
    with tempfile.TemporaryDirectory(dir=ICI) as tmp:
        verifier(Path(tmp), args.pr59)

