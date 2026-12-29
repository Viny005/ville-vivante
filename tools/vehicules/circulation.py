"""Banc de circulation local ou sur la PR 59."""
import argparse
import hashlib
import os
import shutil
import subprocess
import sys
import tarfile
import tempfile
from pathlib import Path

from familles import ICI, RACINE, godot
from comparer import PR, FLOTTE
from motos import MOTOS


def verifier(projet, pr59, loin, correctif=False, motos=False, captures=False):
    source = RACINE / "prototypes/ville_3d"
    (projet / "project.godot").write_text("config_version=5\n")
    shutil.copyfile(ICI / "circulation.gd", projet / "circulation.gd")
    fichiers = [
        "traffic.gd", "traffic_vehicle.gd", "vehicle_damage.gd",
        "reglages/vehicules.gd", "reglages_visuels.gd", "vehicule_realiste.gd",
        "personnage_realiste.gd", "geste_telephone.gd",
        "modeles/personnages/barthelemy_taximan.glb",
        "modeles/personnages/tchoumi_affaires.glb",
        "modeles/vehicules/taxi.glb", "modeles/vehicules/berline.glb",
        "modeles/vehicules/vitre_brisee.png", "modeles/vehicules/plaque_caracteres.png",
    ]
    if loin:
        fichiers.extend([
            "aleas_route.gd", "gabarits.gd", "regard.gd", "rayures.gdshader",
            "reglages/modeles_vehicules.gd", "vehicules_loin",
            "modeles/personnages/passante_sandrine.glb", "modeles/personnages/passant_armand.glb",
            "modeles/vehicules/citadine.glb", "modeles/vehicules/monospace.glb",
        ])
        if motos:
            fichiers.extend([*(f"modeles/motos/moto_{genre}_125.{ext}" for genre in ("taxi", "route") for ext in ("res", "glb")), "modeles/personnages/rodrigue_bendskineur.glb",
                             "modeles/personnages/passant_joel.glb", "modeles/personnages/passante_estelle.glb",
                             "modeles/personnages/passante_nadine.glb"])
        archive = projet / "sources.tar"
        subprocess.run(["git", "archive", "-o", str(archive), (MOTOS if motos else PR) + ":prototypes/ville_3d",
                        *fichiers], cwd=RACINE, check=True, env=dict(os.environ, GIT_NO_LAZY_FETCH="1"))
        with tarfile.open(archive) as contenu:
            contenu.extractall(projet, filter="data")
        # Banc autonome sans éditeur. Garder les PNG exacts de la révision.
        script = projet / "vehicule_realiste.gd"
        code = script.read_text(encoding="utf8")
        for constante in ("VITRE_BRISEE", "CARACTERES"):
            ligne = next(s for s in code.splitlines() if s.startswith(f"const {constante} = preload("))
            chemin = ligne.split('"')[1]
            code = code.replace(ligne, f'static var {constante} := ImageTexture.create_from_image('
                                       f'Image.load_from_file("{chemin}"))')
        if correctif:
            # Transposer le freinage local dans la copie temporaire uniquement.
            trafic = projet / "traffic.gd"
            for cible, avant, apres in [
                (script, "var _nuit := false", "var _nuit := false\nvar _freinage := false"),
                (script, "    _nuit = nuit", "    _freinage = freinage\n    _nuit = nuit"),
                (script, "        figure.degats(niveaux,FORMES,seuil_vitre)",
                 "        figure.degats(niveaux,FORMES,seuil_vitre)\n    regler_feux(_freinage,_nuit)"),
                (trafic, "car.realiste.regler_feux(false,nuit)",
                 "car.realiste.regler_feux(car.realiste._freinage,nuit)"),
            ]:
                texte = code if cible == script else trafic.read_text(encoding="utf8")
                if texte.count(avant) != 1:
                    raise ValueError(avant)
                if cible == script:
                    code = texte.replace(avant, apres)
                else:
                    trafic.write_text(texte.replace(avant, apres), encoding="utf8")
        script.write_text(code, encoding="utf8")
    else:
        fichiers.append("vehicules_loin/minibus.gd")
        if not pr59:
            fichiers.extend(["modeles/vehicules/car.glb", "modeles/vehicules/car_loin.glb"])
        for nom in fichiers:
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
    importer = False
    for asset in ([] if loin else list((projet / "modeles").rglob("*.*"))):
        meta = source / (str(asset.relative_to(projet)) + ".import")
        fichiers = list(cache.glob(asset.name + "-*"))
        empreinte = hashlib.md5(asset.read_bytes()).hexdigest()
        if not meta.exists() or not any(
            p.suffix == ".md5" and f'source_md5="{empreinte}"' in p.read_text()
            for p in fichiers
        ):
            importer = True
            continue
        shutil.copyfile(meta, asset.with_name(meta.name))
        for fichier in fichiers:
            shutil.copyfile(fichier, destination / fichier.name)
    if importer:
        godot(projet, "--headless", "--import", "--quit-after", "1000")
    subprocess.run([sys.executable, ".agent/skills/godot-gdscript/scripts/gd_check.py",
                    "--project", str(projet), "--no-import",
                    *([] if loin else [str(projet / "vehicules_loin/minibus.gd")]),
                    *(str(projet / nom) for nom in ("traffic.gd", "vehicule_realiste.gd", "circulation.gd"))],
                   cwd=RACINE, check=True, timeout=160)
    affichage = ["--resolution", "1280x720"] if captures else ["--headless"]
    mode = "motos" if motos else "loin" if loin else "pr59" if pr59 else "local"
    godot(projet, *affichage, "--quit-after", "180", "--fixed-fps", "60",
          "--script", "res://circulation.gd", "--", mode, *(["captures"] if captures else []))
    journal = (projet / "banc.log").read_text(encoding="utf8")
    if "SCRIPT ERROR:" in journal or "Animation not found:" in journal or "CIRCULATION_OK" not in journal:
        raise RuntimeError("Contrôle de circulation incomplet")
    if captures:
        modeles = ["moto_taxi_125", "moto_route_125"] if motos else FLOTTE if loin else ["car"]
        for modele in modeles:
            for vue in ("avant_6", "avant_25", "arriere_6", "arriere_25"):
                nom = f"circulation_{modele}_{vue}m.jpg"
                shutil.copyfile(projet / nom, RACINE / "docs/visuels/vehicules-cameroun" / nom)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    modes = parser.add_mutually_exclusive_group()
    modes.add_argument("--loin", action="store_true", help="Tester le trafic et les figures de bfedfbf")
    modes.add_argument("--correctif", action="store_true", help="Comme --loin avec le freinage local")
    modes.add_argument("--pr59", action="store_true", help="Tester les quatre GLB de bfedfbf")
    modes.add_argument("--motos", action="store_true", help="Tester les 125 de T-219 avec le freinage local")
    parser.add_argument("--captures", action="store_true", help="Enregistrer les vues avant et arrière à 6 et 25 m")
    args = parser.parse_args()
    if args.captures and args.pr59:
        parser.error("--captures sans autre option pour le minibus, avec --motos, --correctif ou --loin pour les autres modèles")
    with tempfile.TemporaryDirectory(dir=ICI) as tmp:
        verifier(Path(tmp), args.pr59, args.loin or args.correctif or args.motos,
                 args.correctif or args.motos, args.motos, args.captures)

