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
    pieces = {}

    def choisir(nom="caisse", mat="carrosserie", centre=(0, 0, 0)):
        return pieces.setdefault(nom, (mat, centre, [], [], [], []))

    piece = choisir()

    def anneau(y, x, avant, arriere, coin):
        return [(s * a, y, z) for s, a, z in [
            (1, x-coin, avant), (1, x, avant+coin), (1, x, arriere-coin),
            (1, x-coin, arriere), (-1, x-coin, arriere), (-1, x, arriere-coin),
            (-1, x, avant+coin), (-1, x-coin, avant)]]

    def volume(sections, teintes):
        def face(sommets, teinte, cible=None):
            if teinte == VERT:
                cible = choisir("bande", "peinture")
                teinte = "ffffff"
            mat, centre, points, couleurs, indices, uv = cible or piece
            debut = len(points)
            for x, y, z in sommets:
                # Demi-tour vers +Z, coordonnées locales autour du moyeu.
                points.append((-x-centre[0], y-centre[1], -z-centre[2]))
                if mat.startswith("plaque"):
                    uv.append((.5 + math.copysign(1, z)*x/.48, .5-(y-.615)/.12))
            couleurs.extend([bytes.fromhex(teinte + "ff")] * len(sommets))
            for i in range(1, len(sommets)-1):
                indices.extend((debut, debut+i, debut+i+1))

        face(sections[0], teintes[0])
        for bas, haut, couleur in zip(sections, sections[1:], teintes, strict=False):
            for i in range(len(bas)):
                cible = None
                if couleur == VITRE:
                    nom = ["parebrise", "parebrise", "porte_avant_d_vitre",
                           "lunette", "lunette", "lunette", "porte_avant_g_vitre", "parebrise"][i]
                    cible = choisir(nom, "verre")
                    if i in (2, 6):
                        def couper(a, b):
                            t = (-1.12-a[2])/(b[2]-a[2])
                            return tuple(u+t*(v-u) for u, v in zip(a, b))
                        p, q = couper(bas[i-1], bas[i]), couper(haut[i-1], haut[i])
                        dos = choisir(nom.replace("avant", "arriere"), "verre")
                        face([bas[i-1], haut[i-1], q, p], couleur, cible if i == 2 else dos)
                        face([p, q, haut[i], bas[i]], couleur, dos if i == 2 else cible)
                        continue
                face([bas[i-1], haut[i-1], haut[i], bas[i]], couleur, cible)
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
    # Habitacle solidaire de la caisse, visible à travers les deux flancs.
    boite(0,.71,0,1.87,.08,5.12,NOIR)
    boite(0,1.13,-2.31,1.86,.27,.39,NOIR)
    for z in (-1.30, -.28, .76, 1.80):
        for x in (-.46,.46):
            boite(x,1.31,z,.69,.78,.13,"394751")
            if not loin:
                boite(x,.96,z-.25,.69,.16,.51,"263842")
                boite(x,1.76,z,.35,.19,.15,NOIR)
    if not loin:
        boite(-.46,1.22,-2.05,.08,.08,.29,NOIR)
        boite(-.46,1.22,-1.92,.38,.04,.05,NOIR)
        for i in range(16):
            a = math.tau*i/16
            boite(-.46+.185*math.cos(a),1.22+.185*math.sin(a),
                  -1.92-.07*math.sin(a),.075,.075,.05,NOIR)
    for s in (-1, 1):
        for z in (-1.52, 1.72):
            nom = "roue_" + ("avant" if z < 0 else "arriere") + ("_g" if s < 0 else "_d")
            piece = choisir(nom, centre=(-s*.93, .355, -z))
            n = 12 if loin else 32
            for rayon, largeur, couleur in [(.355, .26, NOIR), (.21, .27, "bfc6c9"),
                                            (.10, .28, NOIR)]:
                if loin and rayon == .10:
                    continue
                volume([[(s*.93+k*largeur/2, .355+rayon*math.cos(i*math.tau/n),
                          z-rayon*math.sin(i*math.tau/n)) for i in range(n)]
                        for k in (-1, 1)], [couleur])
        piece = choisir()
        for z in (-1.12, .13, 1.38, 2.45):
            boite(s*.94, 1.645, z, .14, .82, .095, NOIR)
        piece = choisir("phares", "ampoule")
        boite(s*.73,.82,-2.705,.39,.19,.06,"fff8db")
        piece = choisir("stops", "feu_rouge")
        boite(s*.86,.87,2.717,.16,.43,.045,"d13225")
        piece = choisir()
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
        # Une surface pour les deux faces.
        piece = choisir("plaques", "plaque_avant")
        boite(0,.615,z,.48,.12,.045,"ffffff")
        piece = choisir()

    if loin:
        # Silhouette assise en une surface, activée par asseoir().
        piece = choisir("conducteur_loin", centre=(.46, .61, 1.53))
        peau, chemise = "754330", "e4bf76"

        def profil(lignes, tons):
            volume([[(-.46 + rx*math.cos(i*math.tau/8), y,
                      -1.53 + rz*math.sin(i*math.tau/8)) for i in range(8)]
                    for y, rx, rz in lignes], tons)

        profil([(1,.17,.12), (1.45,.23,.13), (1.53,.09,.08)], [chemise]*2)
        profil([(1.51,.06,.07), (1.6,.105,.115), (1.73,.1,.11),
                (1.79,.065,.075)], [peau, peau, NOIR])
        for s in (-1, 1):
            boite(-.46+s*.215,1.365,-1.55,.105,.22,.14,chemise)
            boite(-.46+s*.205,1.29,-1.74,.085,.085,.39,peau)

    donnees = bytearray()
    vues, acces, noeuds, mailles, matieres = [], [], [], [], []
    noms = list(dict.fromkeys(p[0] for p in pieces.values()))
    for nom in noms:
        mat = dict(name=nom, pbrMetallicRoughness=dict(metallicFactor=0))
        if nom == "peinture":
            mat["pbrMetallicRoughness"]["baseColorFactor"] = [
                (v/255)**2.2 for v in bytes.fromhex(VERT)] + [1]
        if nom == "verre":
            mat.update(alphaMode="BLEND", doubleSided=True)
            mat["pbrMetallicRoughness"]["baseColorFactor"] = [1, 1, 1, .32]
        matieres.append(mat)

    def ajouter(valeurs, fmt, type_gl, composante, **options):
        donnees.extend(bytes(-len(donnees) % 4))
        debut = len(donnees)
        for valeur in valeurs:
            donnees.extend(struct.pack("<"+fmt, *valeur))
        vues.append(dict(buffer=0, byteLength=len(donnees)-debut, byteOffset=debut))
        acces.append(dict(bufferView=len(vues)-1, componentType=composante,
                          count=len(valeurs), type=type_gl, **options))
        return len(acces)-1

    def positions(points):
        return ajouter(points, "3f", "VEC3", 5126, min=list(map(min, zip(*points))),
                       max=list(map(max, zip(*points))))

    for nom, (mat, centre, points, couleurs, indices, uv) in pieces.items():
        rgb = [[round(255*(v/255)**2.2) for v in c] for c in couleurs]
        attributs = dict(POSITION=positions(points),
                         COLOR_0=ajouter(rgb, "4B", "VEC4", 5121, normalized=True))
        if uv:
            attributs["TEXCOORD_0"] = ajouter(uv, "2f", "VEC2", 5126)
        primitive = dict(attributes=attributs, material=noms.index(mat),
                         indices=ajouter([(i,) for i in indices], "H", "SCALAR", 5123))
        maille = dict(name=nom, primitives=[primitive])
        if not nom.startswith("roue") and nom != "conducteur_loin":
            formes = ["degat_avant", "degat_arriere", "degat_droite", "degat_gauche"]
            maille.update(weights=[0]*4, extras=dict(targetNames=formes))
            primitive["targets"] = []
            for axe, sens in [(2, 1), (2, -1), (0, -1), (0, 1)]:
                deltas = []
                for p in points:
                    delta = [0., 0., 0.]
                    seuil = 1.95 if axe == 2 else .65
                    delta[axe] = -sens*.42*max(0., sens*p[axe]-seuil)
                    deltas.append(delta)
                primitive["targets"].append(dict(POSITION=positions(deltas)))
        noeuds.append(dict(name=nom, mesh=len(mailles), translation=centre))
        mailles.append(maille)
    doc = dict(asset={"version":"2.0"}, scene=0, scenes=[dict(nodes=list(range(len(noeuds))))],
               nodes=noeuds, meshes=mailles, materials=matieres,
               buffers=[dict(byteLength=len(donnees))], bufferViews=vues, accessors=acces)
    meta = json.dumps(doc).encode()
    meta += b" " * (-len(meta)%4)
    donnees += bytes(-len(donnees)%4)
    chemin.write_bytes(struct.pack("<4sIII4s", b"glTF", 2, 28+len(meta)+len(donnees),
                                   len(meta), b"JSON") + meta +
                       struct.pack("<I4s", len(donnees), b"BIN\0") + donnees)


def produire(projet, verifier=False, chocs=False):
    (projet/"project.godot").write_text("config_version=5\n")
    script = projet/"car.gd"
    shutil.copyfile(ICI/script.name, script)
    source = RACINE/"prototypes/ville_3d"
    modeles = projet/"modeles/vehicules"
    modeles.mkdir(parents=True)
    for fichier in ["vehicules_loin/minibus.gd", "vehicule_realiste.gd", "personnage_realiste.gd", "geste_telephone.gd",
                    "modeles/personnages/barthelemy_taximan.glb",
                    "modeles/vehicules/vitre_brisee.png", "modeles/vehicules/plaque_caracteres.png"]:
        (projet/fichier).parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(source/fichier, projet/fichier)
    for nom in ("car", "car_loin"):
        cible = modeles / (nom + ".glb")
        construire(cible, nom == "car_loin")
        if verifier:
            genere = cible.read_bytes()
            shutil.copyfile(source / "modeles/vehicules" / cible.name, cible)
            if cible.read_bytes() != genere:
                raise RuntimeError(f"{cible.name} diffère du modèle généré")
            print(cible.name, "identique au modèle généré", flush=True)
    godot(projet, "--headless", "--import", "--quit-after", "1000")
    subprocess.run([sys.executable, ".agent/skills/godot-gdscript/scripts/gd_check.py",
                    "--project", str(projet), str(script), str(projet/"vehicule_realiste.gd"),
                    str(projet/"vehicules_loin/minibus.gd"), "--no-import"],
                   cwd=RACINE, check=True, timeout=160)
    godot(projet, "--resolution", "1600x900", "--quit-after", "300", "--script", "res://car.gd")
    journal = (projet/"banc.log").read_text(encoding="utf8")
    if "CAR_OK" not in journal or "SCRIPT ERROR:" in journal:
        raise RuntimeError("Rendu incomplet")
    if chocs:
        for image in ("car_choc.jpg", "car_loin_choc.jpg"):
            shutil.copyfile(projet/image, RACINE/"docs/visuels/vehicules-cameroun"/image)
    if verifier:
        return
    for nom in ("car", "car_loin"):
        arriere = nom + "_arriere.jpg"
        shutil.copyfile(projet/arriere, RACINE/"docs/visuels/vehicules-cameroun"/arriere)
        for ext, dossier in [(".glb", "prototypes/ville_3d/modeles/vehicules"),
                             (".jpg", "docs/visuels/vehicules-cameroun")]:
            origine = modeles if ext == ".glb" else projet
            shutil.copyfile(origine/(nom+ext), RACINE/dossier/(nom+ext))


if __name__ == "__main__":
    with tempfile.TemporaryDirectory(dir=ICI) as tmp:
        produire(Path(tmp), "--verifier" in sys.argv or "--chocs" in sys.argv,
                 "--chocs" in sys.argv)
