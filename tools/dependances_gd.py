"""Dépendances réelles entre les scripts du jeu : qui charge qui, cycles, règles qui chargent de l'affichage.

    python -m tools.dependances_gd                  # résumé, chargements non suivis, cycles et écarts
    python -m tools.dependances_gd --graphe         # toutes les arêtes, une par ligne
    python -m tools.dependances_gd --projet prototypes/ville_3d

Une dépendance est lue dans le code, pas devinée :
- `extends "x.gd"`, ou `extends Nom` quand Nom est le `class_name` d'un script du projet ;
- l'usage d'un `class_name` d'un autre script (`Prix.new()`), qui se passe de preload ;
- `preload(…)`, `load(…)`, `ResourceLoader.load(…)`, `ResourceLoader.load_threaded_request(…)`
  et `….change_scene_to_file(…)` dont le chemin est une chaîne, une constante du même script,
  ou une somme des deux (`DOSSIER + "taches.png"`). Une constante est un `const`, ou un `var`
  déclaré une seule fois et jamais réaffecté dans le script (`x = …`, `self.x = …`) ; un nom
  du script qui est aussi un paramètre ou une variable de boucle n'est pas retenu ;
- un chemin à motif (`"res://reglages/%s.gd" % nom`) : une arête vers chaque fichier existant
  qui correspond, un « %s » ne traversant pas un dossier. C'est une borne haute, le script
  peut n'en charger qu'une partie. Elle n'est réduite aux valeurs d'une liste que si le motif
  est écrit dans le corps d'une boucle `for nom in LISTE:` (lu à l'indentation), que nom n'y
  est pas réaffecté, et que LISTE est une liste de chaînes écrite dans l'en-tête ou un `const`
  qui ne sert qu'à des boucles (un `const` ne se modifie pas ; un `var`, si) ;
- dans un .tscn ou un .tres, chaque `ext_resource` de type Script ou PackedScene qui a un
  `path`. Ces fichiers sont des nœuds du graphe : un cycle peut passer par une scène.
Tout autre chargement par ces fonctions a un chemin calculé qui ne peut pas être suivi : il est
listé script par script, avec sa ligne. `user://` est ignoré, `uid://` est listé comme non suivi.
En cas de doute, l'outil surestime ou liste. Il reste aveugle à un `var` réaffecté depuis un
autre script (`objet.x = …`) et à un nom masqué par une variable locale d'un autre bloc.

Une « règle » est un script sans scène : sa classe de base, en remontant les `extends`, est
RefCounted, Resource ou Object, et il ne fabrique aucun nœud (`Node3D.new()`…, liste NOEUDS,
qui ne couvre que les classes courantes du moteur). Un script RefCounted qui fabrique des
nœuds est compté avec les scènes.
Un écart est une règle qui charge un script de scène ou une ressource d'affichage (modèle,
texture, shader, scène). Un chargement calculé dans une règle est signalé à part : l'outil
ne sait pas ce qu'il charge. Le contrôle ne prouve donc pas qu'une règle se teste sans
moteur graphique : il ne voit ni ce que charge un chemin calculé, ni les classes du moteur
qu'une règle utilise (polices, textures, dessin sur un CanvasItem reçu en argument).
Les écarts et les chargements calculés connus sont dans tools/dependances_connues.json, avec
leur raison : le contrôle échoue seulement si un nouveau apparaît, ou si un connu a disparu
sans être retiré de la liste.
Le même fichier a une partie « affichage » : des scripts sans scène qui n'existent que pour
l'affichage (poser des shaders, des textures), chacun avec sa raison. Un script déclaré est
compté avec les scènes : ce qu'il charge n'est plus un écart, mais une règle qui le charge
en est un. Déclarer un script qui n'existe pas encore ne fait pas échouer le contrôle, pour
ne pas dépendre de l'ordre des fusions ; une déclaration sans raison le fait échouer.
"""
import argparse
import json
import re
import sys
from pathlib import Path

RACINE = Path(__file__).resolve().parents[1]
PROJET = "prototypes/ville_3d"
CONNUES = Path(__file__).with_name("dependances_connues.json")
SANS_SCENE = {"RefCounted", "Resource", "Object"}
HORS_JEU = {"SceneTree", "MainLoop", "EditorScript"}       # tests et outils lancés par --script
AFFICHAGE = {".tscn", ".scn", ".glb", ".gltf", ".gdshader", ".png", ".jpg", ".jpeg", ".webp", ".svg",
             ".exr", ".hdr", ".ttf", ".otf", ".material", ".mesh"}
SCENES = {".tscn", ".tres"}                                # lus comme nœuds du graphe
NOEUDS = set("""Node Node2D Node3D CanvasItem CanvasLayer Control Container Viewport SubViewport SubViewportContainer Window
    Label RichTextLabel Button CheckBox CheckButton OptionButton TextureButton LinkButton LineEdit TextEdit Panel PanelContainer
    MarginContainer BoxContainer HBoxContainer VBoxContainer GridContainer CenterContainer ScrollContainer TabContainer
    FlowContainer AspectRatioContainer ColorRect TextureRect NinePatchRect ProgressBar Slider HSlider VSlider SpinBox
    ItemList Tree Popup PopupMenu PopupPanel Sprite2D AnimatedSprite2D Camera2D Line2D Polygon2D TileMap Area2D
    CharacterBody2D RigidBody2D StaticBody2D CollisionShape2D GPUParticles2D CPUParticles2D ParallaxBackground
    MeshInstance3D MultiMeshInstance3D Camera3D Light3D DirectionalLight3D OmniLight3D SpotLight3D WorldEnvironment
    Sprite3D Label3D Decal Area3D CharacterBody3D RigidBody3D StaticBody3D AnimatableBody3D VehicleBody3D VehicleWheel3D
    CollisionShape3D CollisionPolygon3D RayCast3D ShapeCast3D Path3D PathFollow3D Skeleton3D BoneAttachment3D Marker3D
    GPUParticles3D CPUParticles3D CSGBox3D CSGCylinder3D CSGSphere3D CSGMesh3D CSGPolygon3D CSGCombiner3D GridMap
    NavigationRegion3D NavigationAgent3D ReflectionProbe VoxelGI LightmapGI FogVolume VisibleOnScreenNotifier3D
    AnimationPlayer AnimationTree AudioStreamPlayer AudioStreamPlayer2D AudioStreamPlayer3D Timer HTTPRequest
    ResourcePreloader""".split())

NOM = r'[A-Za-z_]\w*'
TERME = rf'(?:"\d+"|{NOM})'
LISTE = r'\[\s*"\d+"(?:\s*,\s*"\d+")*\s*,?\s*\]'
EXTENDS = re.compile(rf'^[ \t]*(?:class_name[ \t]+{NOM}[ \t]+)?extends(?:[ \t]+|\s*\\\s*\n\s*)(?:"(\d+)"|([A-Za-z_][\w.]*))', re.M)
CLASSE = re.compile(rf'^[ \t]*class_name[ \t]+({NOM})', re.M)
CHARGE = re.compile(r'(?:(?:(?<![\w.])(?<!func )|\bResourceLoader\s*\.\s*)(preload|load)'
                    r'|\bResourceLoader\s*\.\s*(load_threaded_request)|(?<!\w)(?<!func )(change_scene_to_file))\s*\(')
AFFECTE = r'\s*(?::|[-+*/%&|^]|\*\*|<<|>>)?=(?!=)'           # nom = …, nom += …, pas nom == …
PARAMETRES = re.compile(r'\bfunc\b[ \t]*\w*[ \t]*\(([^)]*)\)')
DECLARATION = re.compile(rf'^([ \t]*)(?:static[ \t]+)?(?:const|var)[ \t]+({NOM})[ \t]*(?::[ \t]*\w*[ \t]*)?=(?!=)[ \t]*(.+)$', re.M)
FONCTION = re.compile(r'^[ \t]*(?:static[ \t]+)?func\b', re.M)
EXPRESSION = re.compile(rf'\s*({TERME}(?:\s*\+\s*{TERME})*)\s*(%(?!\s*$).*)?$', re.S)
FORMAT = re.compile(r'%(?:%|[-+ 0]*\d*(?:\.\d+)?[sdifxXc])')
FABRIQUE = re.compile(r'(?<![\w.])([A-Z]\w*)\s*\.\s*new\s*\(')
EXT_RESOURCE = re.compile(r'^\[ext_resource\b([^\]]*)\]', re.M)
ATTRIBUT = re.compile(r'(\w+)="([^"]*)"')


def decouper(texte):
    """Rend (code, chaines) : le code sans commentaires, chaque chaîne remplacée par "n", son rang dans chaines.

    Un « # » dans une chaîne n'est pas un commentaire, et le texte d'une chaîne (même sur
    plusieurs lignes) n'est pas lu comme du code. Les retours à la ligne sont gardés.
    """
    code, chaines, i, n = [], [], 0, len(texte)
    while i < n:
        c = texte[i]
        if c == "#":
            while i < n and texte[i] != "\n":
                i += 1
        elif c in "\"'":
            q = c * 3 if texte.startswith(c * 3, i) else c
            j = i + len(q)
            while j < n and not texte.startswith(q, j):
                j += 2 if texte[j] == "\\" else 1
            contenu = texte[i + len(q):j]
            code.append(f'"{len(chaines)}"' + "\n" * contenu.count("\n"))
            chaines.append(contenu)
            i = j + len(q)
        else:
            code.append(c)
            i += 1
    return "".join(code), chaines


def argument(code, debut):
    """Premier argument de l'appel dont la parenthèse ouvrante précède debut."""
    niveau, i = 0, debut
    while i < len(code):
        c = code[i]
        if c in "([{":
            niveau += 1
        elif c in ")]}":
            if niveau == 0:
                break
            niveau -= 1
        elif c == "," and niveau == 0:
            break
        i += 1
    return code[debut:i]


def evaluer(expression, noms, chaines, position=None):
    """Rend (valeur, motif, origine) pour une somme de chaînes et de constantes connues, None sinon.

    motif est None, ou l'argument de l'opérateur de format quand la valeur y passe : ses « %s » sont à développer.
    origine est la position où ce format est écrit : ici, ou à la déclaration de la constante qui le porte.
    """
    m = EXPRESSION.match(expression.strip())
    if not m:
        return None
    valeur, motif, origine = "", m.group(2)[1:].strip() if m.group(2) else None, position
    for terme in re.findall(TERME, m.group(1)):
        if terme[0] == '"':
            valeur += chaines[int(terme[1:-1])]
            continue
        connu = noms.get(terme)
        if not connu or (position is not None and not connu[2] <= position < connu[3]):
            return None
        valeur += connu[0]
        if motif is None and connu[1] is not None:
            motif, origine = connu[1], connu[4]
    return valeur, motif, origine


def constantes(code, chaines):
    """Rend {nom: (valeur, motif, début, fin de portée, origine du motif)} pour les const et var qui valent une chaîne connue.

    Un nom déclaré deux fois ou réaffecté ailleurs (`self.nom = …` compris) n'est pas retenu,
    ni un nom du script qu'un paramètre ou une variable de boucle masque quelque part.
    Une déclaration indentée ne vaut que jusqu'à la fonction suivante.
    """
    declarations = DECLARATION.findall(code)
    fonctions = [m.start() for m in FONCTION.finditer(code)]
    masques = {n for p in PARAMETRES.findall(code) for n in re.findall(rf'(?:^|,)\s*({NOM})', p)}
    masques |= set(re.findall(rf'\bfor[ \t]+({NOM})', code))
    noms = {}
    for _ in range(2):                                     # une constante peut en citer une autre, déclarée après
        for m in DECLARATION.finditer(code):
            retrait, nom, valeur = m.groups()
            if sum(1 for d in declarations if d[1] == nom) > 1:
                continue
            if re.search(rf'(?<![\w.])(?:self\s*\.\s*)?(?<!var )(?<!const ){nom}{AFFECTE}', code) or (not retrait and nom in masques):
                continue
            v = evaluer(valeur, noms, chaines, m.start())
            if v:
                fin = next((f for f in fonctions if f > m.start()), len(code)) if retrait else len(code)
                noms[nom] = (v[0], v[1], m.start() if retrait else 0, fin, v[2])
    return noms


def retrait(ligne):
    """Largeur de l'indentation d'une ligne, None si elle est vide."""
    return len(ligne) - len(ligne.lstrip()) if ligne.strip() else None


def valeurs(nom, code, chaines, position):
    """Valeurs que prend nom à position, dans le corps d'une boucle `for nom in LISTE:` sur une liste de chaînes sûre. None sinon.

    La boucle est la plus proche qui contient position : chaque ligne entre son en-tête et
    position est plus indentée que lui. nom n'est pas réaffecté dans son corps. LISTE est
    écrite dans l'en-tête, ou un `const` déclaré une fois qui ne sert qu'à des boucles.
    """
    if not re.fullmatch(NOM, nom):
        return None
    for m in reversed(list(re.finditer(rf'^([ \t]*)for[ \t]+{nom}\b', code[:position], re.M))):
        marge = len(m.group(1))
        tete = re.compile(rf'[ \t]*for[ \t]+{nom}(?:[ \t]*:[ \t]*[\w.\[\]]+)?[ \t]+in[ \t]+(?:({NOM})|({LISTE}))[ \t]*:').match(code, m.start())
        debut = tete.end() if tete else m.end()
        suite = code.find("\n", debut) + 1 or len(code)       # première ligne après l'en-tête
        fin = suite
        for ligne in code[suite:].splitlines(keepends=True):
            if retrait(ligne) is not None and retrait(ligne) <= marge:
                break
            fin += len(ligne)
        if not (debut <= position < suite or suite <= position < fin):
            continue                                       # boucle déjà finie : voir la précédente
        corps = code[debut:fin]
        if not tete or re.search(rf'(?<![\w.]){nom}{AFFECTE}|\bfor[ \t]+{nom}\b', corps):
            return None
        texte, liste = tete.group(2), tete.group(1)
        if liste:
            declarations = re.findall(rf'^[ \t]*(?:static[ \t]+)?(const|var)[ \t]+{liste}[ \t]*(?::[^=\n]*)?=\s*({LISTE})[ \t]*$', code, re.M)
            usages = len(re.findall(rf'(?<!\w){liste}(?!\w)', code))
            boucles = len(re.findall(rf'(?<![\w.])in[ \t]+{liste}[ \t]*:', code))
            if len(declarations) != 1 or declarations[0][0] != "const" or usages != 1 + boucles:
                return None
            texte = declarations[0][1]
        return [chaines[int(n)] for n in re.findall(r'"(\d+)"', texte)]
    return None


def developper(motif, fichiers, connues=None):
    """Fichiers existants qui correspondent à un chemin à « %s ».

    Avec les valeurs connues de l'argument, seulement ces fichiers-là. Sinon tous ceux
    qui correspondent, un « %s » ne traversant pas un dossier : c'est une borne haute.
    """
    morceaux = [p for p in re.split(f"({FORMAT.pattern})", motif) if p]
    if connues is not None and sum(1 for p in morceaux if FORMAT.fullmatch(p) and p != "%%") == 1:
        voulus = {"".join("%" if p == "%%" else v if FORMAT.fullmatch(p) else p for p in morceaux) for v in connues}
        return [f for f in fichiers if f in voulus]
    regle = "".join("%" if p == "%%" else "[^/]*" if FORMAT.fullmatch(p) else re.escape(p) for p in morceaux)
    return [f for f in fichiers if re.fullmatch(regle, f)]


def restaurer(expression, chaines):
    """Texte lisible d'une expression : les chaînes remises, les espaces resserrés."""
    return " ".join(re.sub(r'"(\d+)"', lambda m: '"' + chaines[int(m.group(1))] + '"', expression).split())


def resoudre(cible, script, projet):
    """Chemin relatif au projet pour « res://x », « x.gd » ou « ../x.gd » ; None hors du projet."""
    if cible.startswith("res://"):
        chemin = Path(cible[6:])
    elif "://" in cible:
        return None
    else:
        chemin = script.parent / cible
    parties = []
    for p in chemin.parts:
        if p == "..":
            if not parties:
                return None
            parties.pop()
        elif p != ".":
            parties.append(p)
    return "/".join(parties)


def lire(projet):
    """Rend {fichier: {"base", "charge", "motifs", "calculees", "fabrique"}} pour les .gd, .tscn et .tres du projet.

    base : classe ou chemin du script de base (None pour une scène). charge : chemins chargés.
    motifs : ceux de charge qui viennent d'un chemin à « %s ». calculees : [(ligne, expression)]
    des chargements non suivis. fabrique : classes de nœuds créées par `.new()`.
    """
    projet = Path(projet)
    fichiers = sorted(f.relative_to(projet).as_posix() for f in projet.rglob("*")
                      if f.is_file() and ".godot" not in f.parts)
    scripts, codes, classes = {}, {}, {}
    for nom in fichiers:
        rel, texte = Path(nom), None
        if rel.suffix in SCENES:
            texte = (projet / nom).read_text(encoding="utf-8")
            charge = []
            for m in EXT_RESOURCE.finditer(texte):
                attributs = dict(ATTRIBUT.findall(m.group(1)))
                suivi = attributs.get("type") in ("Script", "PackedScene") and attributs.get("path")    # sans path (uid seul) : ignoré
                cible = resoudre(attributs["path"], rel, projet) if suivi else None
                if cible and cible not in charge:
                    charge.append(cible)
            scripts[nom] = dict(base=None, charge=charge, motifs=[], calculees=[], fabrique=[])
        if rel.suffix != ".gd":
            continue
        code, chaines = decouper((projet / nom).read_text(encoding="utf-8"))
        codes[nom] = code
        for classe in CLASSE.findall(code):
            classes[classe] = nom
        m = EXTENDS.search(code)
        base = "RefCounted"
        if m:
            base = resoudre(chaines[int(m.group(1))], rel, projet) if m.group(1) else m.group(2)
        noms = constantes(code, chaines)
        charge, motifs, calculees = [], [], []
        for m in CHARGE.finditer(code):
            expression = argument(code, m.end())
            v = evaluer(expression, noms, chaines, m.start())
            cibles = None
            if v and v[0].startswith("user://"):
                continue
            if v and not v[0].startswith("uid://"):
                cible = resoudre(v[0], rel, projet)
                if cible and v[1] is not None:
                    cibles = [c for c in developper(cible, fichiers, valeurs(v[1], code, chaines, v[2])) if c != nom]
                else:
                    cibles = [cible] if cible else []
                if v[1] is not None:
                    motifs += [c for c in cibles if c not in motifs]
            if not cibles:
                calculees.append((code.count("\n", 0, m.start()) + 1, f"{m.group(m.lastindex)}({restaurer(expression, chaines)})"))
            charge += [c for c in cibles or [] if c not in charge]
        fabrique = sorted({c for c in FABRIQUE.findall(code) if c in NOEUDS})
        scripts[nom] = dict(base=base, charge=charge, motifs=motifs, calculees=calculees, fabrique=fabrique)
    for nom, code in codes.items():
        s = scripts[nom]
        s["base"] = classes.get(s["base"], s["base"])
        for classe, cible in classes.items():              # une classe globale s'utilise sans preload
            if cible != nom and cible not in s["charge"] and re.search(rf'(?<![\w.]){classe}\b', code):
                s["charge"].append(cible)
    return scripts


def lignee(scripts, nom):
    """Le script et ses scripts de base, du plus proche au plus lointain."""
    liste = [nom]
    while scripts[liste[-1]]["base"] in scripts and scripts[liste[-1]]["base"] not in liste:
        liste.append(scripts[liste[-1]]["base"])
    return liste


def classe_native(scripts, nom):
    """Remonte les extends jusqu'à une classe du moteur."""
    return scripts[lignee(scripts, nom)[-1]]["base"]


def fabrique(scripts, nom):
    """Classes de nœuds que le script ou un de ses scripts de base crée par `.new()`."""
    return sorted({c for n in lignee(scripts, nom) for c in scripts[n]["fabrique"]})


def genre(scripts, nom):
    """« regle », « scene », « outil », ou « ressource » pour un .tscn ou un .tres."""
    if not nom.endswith(".gd"):
        return "ressource"
    native = classe_native(scripts, nom)
    if native in HORS_JEU:
        return "outil"
    if scripts[nom].get("affichage"):
        return "scene"
    if native in SANS_SCENE and not fabrique(scripts, nom):
        return "regle"
    return "scene"


def aretes(scripts):
    """Toutes les dépendances (de, vers), héritage par script et scènes compris."""
    liste = []
    for nom, s in scripts.items():
        cibles = list(s["charge"])
        if s["base"] in scripts and s["base"] not in cibles:
            cibles.append(s["base"])
        liste += [(nom, c) for c in cibles]
    return liste


def cycles(scripts):
    """Groupes de scripts et de scènes qui se chargent en rond (composantes fortement connexes de plus d'un fichier)."""
    voisins = {n: [] for n in scripts}
    for a, b in aretes(scripts):
        if b in scripts and b != a:
            voisins[a].append(b)
    index, bas, pile, sur_pile, groupes, compteur = {}, {}, [], set(), [], [0]

    def visiter(n):
        index[n] = bas[n] = compteur[0]
        compteur[0] += 1
        pile.append(n)
        sur_pile.add(n)
        for v in voisins[n]:
            if v not in index:
                visiter(v)
                bas[n] = min(bas[n], bas[v])
            elif v in sur_pile:
                bas[n] = min(bas[n], index[v])
        if bas[n] == index[n]:
            groupe = []
            while True:
                v = pile.pop()
                sur_pile.discard(v)
                groupe.append(v)
                if v == n:
                    break
            if len(groupe) > 1:
                groupes.append(sorted(groupe))

    for n in sorted(scripts):
        if n not in index:
            visiter(n)
    return sorted(groupes)


def ecarts(scripts):
    """Règles qui chargent de l'affichage : liste triée de (règle, cible, raison)."""
    liste = []
    for a, b in aretes(scripts):
        if genre(scripts, a) != "regle":
            continue
        if b in scripts and b.endswith(".gd"):
            if genre(scripts, b) == "scene":
                native, noeuds = classe_native(scripts, b), fabrique(scripts, b)
                liste.append((a, b, "script d'affichage déclaré" if scripts[b].get("affichage")
                              else f"fabrique des nœuds ({', '.join(noeuds)})" if native in SANS_SCENE else f"script de scène ({native})"))
        elif Path(b).suffix.lower() in AFFICHAGE:
            liste.append((a, b, "ressource d'affichage"))
    return sorted(liste)


def calcules(scripts, genres=("regle", "scene", "outil")):
    """Chargements au chemin calculé : liste de (script, expression, ligne), par script puis par ligne."""
    return [(n, e, ligne) for n, s in sorted(scripts.items()) if genre(scripts, n) in genres for ligne, e in s["calculees"]]


def comparer(trouves, connus, cle="vers"):
    """Rend (nouveaux, disparus) entre ce qui est trouvé (de, vers ou expression, …) et la liste connue."""
    vus = {(t[0], t[1]) for t in trouves}
    attendus = {(e["de"], e[cle]) for e in connus}
    return sorted(vus - attendus), sorted(attendus - vus)


def lire_connues(chemin):
    """Rend (écarts connus, chargements calculés connus dans une règle). L'ancien format, une liste, ne contient que des écarts."""
    chemin = Path(chemin)
    donnees = json.loads(chemin.read_text(encoding="utf-8")) if chemin.exists() else {}
    if isinstance(donnees, list):
        return donnees, []
    return donnees.get("ecarts", []), donnees.get("calcules", [])


def lire_affichage(chemin):
    """Rend les scripts d'affichage déclarés : liste de {"script", "raison"}. L'ancien format, une liste, n'en contient pas."""
    chemin = Path(chemin)
    donnees = json.loads(chemin.read_text(encoding="utf-8")) if chemin.exists() else {}
    return [] if isinstance(donnees, list) else donnees.get("affichage", [])


def declarer(scripts, declares):
    """Marque les scripts d'affichage déclarés qui existent : genre() les compte alors avec les scènes. Rend scripts."""
    for d in declares:
        if d["script"] in scripts and d["script"].endswith(".gd") and d.get("raison", "").strip():
            scripts[d["script"]]["affichage"] = True
    return scripts


def main(argv=None):
    p = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    p.add_argument("--projet", default=str(RACINE / PROJET))
    p.add_argument("--connues", default=str(CONNUES))
    p.add_argument("--graphe", action="store_true", help="afficher toutes les dépendances")
    a = p.parse_args(argv)
    declares = lire_affichage(a.connues)
    scripts = declarer(lire(a.projet), declares)
    if a.graphe:
        for de, vers in sorted(aretes(scripts)):
            print(f"{de} -> {vers}")
        return 0
    genres = {g: sorted(n for n in scripts if genre(scripts, n) == g) for g in ("regle", "scene", "outil", "ressource")}
    trouves, ronds, non_suivis, en_regle = ecarts(scripts), cycles(scripts), calcules(scripts), calcules(scripts, ("regle",))
    ecarts_connus, calcules_connus = lire_connues(a.connues)
    nouveaux, disparus = comparer(trouves, ecarts_connus)
    calcules_nouveaux, calcules_disparus = comparer(en_regle, calcules_connus, "expression")
    liste = Path(a.connues).name
    print(f"{len(scripts) - len(genres['ressource'])} scripts : {len(genres['regle'])} règles, {len(genres['scene'])} scènes, "
          f"{len(genres['outil'])} tests et outils. {len(genres['ressource'])} fichier(s) de scène ou de ressource (.tscn, .tres).")
    print(f"{len(aretes(scripts))} dépendances lues, dont {sum(len(s['motifs']) for s in scripts.values())} par un chemin à motif "
          f"et {sum(len(scripts[n]['charge']) for n in genres['ressource'])} depuis un .tscn ou un .tres.")
    print(f"{len(non_suivis)} chargement(s) au chemin calculé, non suivis, dans {len({n for n, _, _ in non_suivis})} script(s).")
    for nom, expression, ligne in non_suivis:
        print(f"  {nom}:{ligne} ({genre(scripts, nom)}) : {expression}")
    sans_raison = [d["script"] for d in declares if not d.get("raison", "").strip()]
    print(f"{len(declares)} script(s) d'affichage déclaré(s) dans {liste}, compté(s) avec les scènes.")
    for d in declares:
        etat = "SANS RAISON, déclaration ignorée" if d["script"] in sans_raison else "présent" if d["script"] in scripts else "pas encore dans le projet"
        print(f"  {d['script']} : {etat}")
    print(f"{len(ronds)} cycle(s).")
    for groupe in ronds:
        print("  " + " <-> ".join(groupe))
    print(f"{len(trouves)} règle(s) qui charge(nt) de l'affichage, dont {len(nouveaux)} hors liste connue.")
    for de, vers, raison in trouves:
        marque = "NOUVEAU " if (de, vers) in nouveaux else ""
        print(f"  {marque}{de} -> {vers} : {raison}")
    for de, vers in disparus:
        print(f"  CORRIGÉ {de} -> {vers} : à retirer de {liste}")
    print(f"{len(en_regle)} chargement(s) au chemin calculé dans une règle, dont {len(calcules_nouveaux)} hors liste connue.")
    for de, expression, ligne in en_regle:
        marque = "NOUVEAU " if (de, expression) in calcules_nouveaux else ""
        print(f"  {marque}{de}:{ligne} : {expression}")
    for de, expression in calcules_disparus:
        print(f"  CORRIGÉ {de} : {expression} : à retirer de {liste}")
    return 1 if nouveaux or disparus or calcules_nouveaux or calcules_disparus or sans_raison else 0


if __name__ == "__main__":
    sys.exit(main())
