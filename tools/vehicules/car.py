"""Construit deux maillages originaux de minibus et photographie leur rendu."""
import json
import math
import shutil
import struct
import subprocess
import sys
import tempfile
from pathlib import Path

from familles import ICI, RACINE, godot

IVOIRE, VERT, NOIR, VITRE = "fff1cb", "09877b", "202331", "36566a"


def construire(chemin, loin):
    points, couleurs, indices = [], [], []

    def anneau(y, x, avant, arriere, coin):
        return [(s * a, y, z) for s, a, z in [
            (1, x-coin, avant), (1, x, avant+coin), (1, x, arriere-coin),
            (1, x-coin, arriere), (-1, x-coin, arriere), (-1, x, arriere-coin),
            (-1, x, avant+coin), (-1, x-coin, avant)]]

    def volume(sections, teintes):
        def face(sommets, teinte):
            debut = len(points)
            points.extend(sommets)
            couleurs.extend([bytes.fromhex(teinte + "ff")] * len(sommets))
            for i in range(1, len(sommets)-1):
                indices.extend((debut, debut+i, debut+i+1))

        face(sections[0], teintes[0])
        for bas, haut, couleur in zip(sections, sections[1:], teintes, strict=False):
            for i in range(len(bas)):
                face([bas[i-1], haut[i-1], haut[i], bas[i]], couleur)
        face(sections[-1][::-1], teintes[-1])

    def boite(x, y, z, largeur, hauteur, longueur, couleur):
        volume([[(x+i*largeur/2, y+k*hauteur/2, z+j*longueur/2)
                 for i, j in [(-1,-1), (1,-1), (1,1), (-1,1)]]
                for k in (-1, 1)], [couleur])

    volume([anneau(*r) for r in [
        (.36,.94,-2.62,2.64,.16), (.56,1,-2.72,2.71,.14),
        (1.04,1,-2.69,2.71,.14), (1.12,1,-2.66,2.71,.14),
        (1.24,1,-2.57,2.71,.14), (2.05,.94,-2.13,2.64,.13),
        (2.23,.92,-2.08,2.61,.14), (2.31,.81,-1.98,2.51,.16)]],
        [NOIR, VERT, "ffb334", IVOIRE, VITRE, IVOIRE, IVOIRE])
    for s in (-1, 1):
        for z in (-1.52, 1.72):
            n = 12 if loin else 32
            for rayon, largeur, couleur in [(.355, .26, NOIR), (.21, .27, "bfc6c9"),
                                            (.10, .28, NOIR)]:
                if loin and rayon == .10:
                    continue
                volume([[(s*.93+k*largeur/2, .355+rayon*math.cos(i*math.tau/n),
                          z-rayon*math.sin(i*math.tau/n)) for i in range(n)]
                        for k in (-1, 1)], [couleur])
        for z in (-1.12, .13, 1.38, 2.45):
            boite(s*.94, 1.645, z, .14, .82, .095, NOIR)
        boite(s*.73,.82,-2.705,.39,.19,.06,"fff8db")
        boite(s*.86,.87,2.717,.16,.43,.045,"d13225")
        if not loin:
            boite(s*.99,1.53,-2.08,.32,.045,.055,NOIR)
            boite(s*1.14,1.61,-2.08,.105,.25,.17,NOIR)
            for z in (-1.12, .13, 1.38):
                boite(s*1.007,1.165,z+.2,.025,.04,.18,NOIR)
                boite(s*1.001,.82,z,.008,.83,.012,NOIR)
    boite(0,.82,-2.71,.95,.23,.05,NOIR)
    if not loin:
        for y in (.76,.82,.88):
            boite(0,y,-2.74,.91,.015,.02,"adb4b7")
    for z in (-2.73,2.73):
        boite(0,.47,z,1.8,.15,.12,NOIR)
        boite(0,.585,z,.48,.12,.045,"ef7635")

    # Une primitive par version, couleurs de sommets en espace linéaire.
    rgb = bytes(round(255*(v/255)**2.2) for c in couleurs for v in c)
    blocs = [b"".join(struct.pack("<3f", *p) for p in points), rgb,
             struct.pack(f"<{len(indices)}H", *indices)]
    donnees = b"".join(blocs)
    doc = dict(asset={"version":"2.0"}, scene=0, scenes=[dict(nodes=[0])],
               nodes=[dict(mesh=0, name="Car")],
               meshes=[dict(primitives=[dict(attributes=dict(POSITION=0, COLOR_0=1),
                                            indices=2, material=0)])],
               materials=[dict(pbrMetallicRoughness=dict(metallicFactor=0))],
               buffers=[dict(byteLength=len(donnees))],
               bufferViews=[dict(buffer=0, byteLength=len(b), byteOffset=sum(map(len, blocs[:i])))
                            for i,b in enumerate(blocs)],
               accessors=[dict(bufferView=0, componentType=5126, count=len(points), type="VEC3",
                               min=list(map(min,zip(*points))), max=list(map(max,zip(*points)))),
                          dict(bufferView=1, componentType=5121, normalized=True,
                               count=len(points), type="VEC4"),
                          dict(bufferView=2, componentType=5123, count=len(indices), type="SCALAR")])
    meta = json.dumps(doc).encode()
    meta += b" " * (-len(meta)%4)
    donnees += bytes(-len(donnees)%4)
    chemin.write_bytes(struct.pack("<4sIII4s", b"glTF", 2, 28+len(meta)+len(donnees),
                                   len(meta), b"JSON") + meta +
                       struct.pack("<I4s", len(donnees), b"BIN\0") + donnees)


def produire(projet):
    (projet/"project.godot").write_text("config_version=5\n")
    script = projet/"car.gd"
    shutil.copyfile(ICI/script.name, script)
    for nom in ("car", "car_loin"):
        construire(projet/(nom+".glb"), nom == "car_loin")
    subprocess.run([sys.executable, ".agent/skills/godot-gdscript/scripts/gd_check.py",
                    "--project", str(projet), str(script), "--no-import"],
                   cwd=RACINE, check=True, timeout=160)
    godot(projet, "--resolution", "1600x900", "--quit-after", "180", "--script", "res://car.gd")
    if "CAR_OK" not in (projet/"banc.log").read_text(encoding="utf8"):
        raise RuntimeError("Rendu incomplet")
    for nom in ("car", "car_loin"):
        for ext, dossier in [(".glb", "prototypes/ville_3d/modeles/vehicules"),
                             (".jpg", "docs/visuels/vehicules-cameroun")]:
            shutil.copyfile(projet/(nom+ext), RACINE/dossier/(nom+ext))


if __name__ == "__main__":
    with tempfile.TemporaryDirectory(dir=ICI) as tmp:
        produire(Path(tmp))
