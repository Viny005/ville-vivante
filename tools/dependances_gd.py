"""Dépendances réelles entre les scripts du jeu : qui charge qui, cycles, règles qui chargent de l'affichage.

    python -m tools.dependances_gd                  # résumé, cycles et écarts
    python -m tools.dependances_gd --graphe         # toutes les arêtes, une par ligne
    python -m tools.dependances_gd --projet prototypes/ville_3d

Une dépendance est lue dans le code, pas devinée : `extends "x.gd"`, `preload("…")`
et `load("…")` avec un chemin écrit en toutes lettres. Un `load` dont le chemin est
calculé ne peut pas être suivi : il est compté à part.

Une « règle » est un script sans scène : sa classe de base, en remontant les
`extends`, est RefCounted, Resource ou Object. Elle peut se tester sans moteur
graphique. Un écart est une règle qui charge un script de scène (Node, Control…)
ou une ressource d'affichage (modèle, texture, shader, scène).
Les écarts connus et leur raison sont dans tools/dependances_connues.json :
le contrôle échoue seulement si un écart nouveau apparaît, ou si un écart
connu a disparu sans être retiré de la liste.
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

EXTENDS = re.compile(r'^\s*extends\s+(?:"([^"]+)"|\'([^\']+)\'|([A-Za-z_][A-Za-z0-9_.]*))', re.M)
CHARGE = re.compile(r'(?<![\w.])(preload|load)\s*\(\s*(?:"([^"]*)"|\'([^\']*)\')\s*\)')
TOUT_CHARGEMENT = re.compile(r'(?<![\w.])(?:preload|load)\s*\(')
COMMENTAIRE = re.compile(r'#.*$', re.M)


def sans_commentaires(texte):
    """Retire les commentaires. Un « # » dans une chaîne est rare dans ces scripts ; les chemins n'en contiennent pas."""
    return COMMENTAIRE.sub("", texte)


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
    """Rend {script: {"base": classe ou chemin, "charge": [chemins], "calculees": n}} pour tous les .gd du projet."""
    projet = Path(projet)
    scripts = {}
    for fichier in sorted(projet.rglob("*.gd")):
        if ".godot" in fichier.parts:
            continue
        rel = fichier.relative_to(projet)
        texte = sans_commentaires(fichier.read_text(encoding="utf-8"))
        m = EXTENDS.search(texte)
        base = "RefCounted"
        if m:
            chemin = m.group(1) or m.group(2)
            base = resoudre(chemin, rel, projet) if chemin else m.group(3)
        charge = []
        litteraux = CHARGE.findall(texte)
        for _, a, b in litteraux:
            cible = resoudre(a or b, rel, projet)
            if cible and cible not in charge:
                charge.append(cible)
        scripts[rel.as_posix()] = dict(base=base, charge=charge, calculees=len(TOUT_CHARGEMENT.findall(texte)) - len(litteraux))
    return scripts


def classe_native(scripts, nom, vus=()):
    """Remonte les extends jusqu'à une classe du moteur."""
    base = scripts[nom]["base"]
    if base in scripts and base not in vus:
        return classe_native(scripts, base, (*vus, nom))
    return base


def genre(scripts, nom):
    native = classe_native(scripts, nom)
    if native in SANS_SCENE:
        return "regle"
    if native in HORS_JEU:
        return "outil"
    return "scene"


def aretes(scripts):
    """Toutes les dépendances (de, vers), héritage par script compris."""
    liste = []
    for nom, s in scripts.items():
        cibles = list(s["charge"])
        if s["base"] in scripts and s["base"] not in cibles:
            cibles.append(s["base"])
        liste += [(nom, c) for c in cibles]
    return liste


def cycles(scripts):
    """Groupes de scripts qui se chargent en rond (composantes fortement connexes de plus d'un script)."""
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
        if b in scripts:
            if genre(scripts, b) == "scene":
                liste.append((a, b, f"script de scène ({classe_native(scripts, b)})"))
        elif Path(b).suffix.lower() in AFFICHAGE:
            liste.append((a, b, "ressource d'affichage"))
    return sorted(liste)


def comparer(trouves, connus):
    """Rend (nouveaux, disparus) entre les écarts trouvés et ceux de la liste connue."""
    vus = {(a, b) for a, b, _ in trouves}
    attendus = {(e["de"], e["vers"]) for e in connus}
    return sorted(vus - attendus), sorted(attendus - vus)


def main(argv=None):
    p = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    p.add_argument("--projet", default=str(RACINE / PROJET))
    p.add_argument("--connues", default=str(CONNUES))
    p.add_argument("--graphe", action="store_true", help="afficher toutes les dépendances")
    a = p.parse_args(argv)
    scripts = lire(a.projet)
    if a.graphe:
        for de, vers in sorted(aretes(scripts)):
            print(f"{de} -> {vers}")
        return 0
    genres = {g: sorted(n for n in scripts if genre(scripts, n) == g) for g in ("regle", "scene", "outil")}
    trouves, ronds = ecarts(scripts), cycles(scripts)
    connus = json.loads(Path(a.connues).read_text(encoding="utf-8")) if Path(a.connues).exists() else []
    nouveaux, disparus = comparer(trouves, connus)
    print(f"{len(scripts)} scripts : {len(genres['regle'])} règles, {len(genres['scene'])} scènes, {len(genres['outil'])} tests et outils.")
    print(f"{len(aretes(scripts))} dépendances lues, {sum(s['calculees'] for s in scripts.values())} chargement(s) au chemin calculé, non suivis.")
    print(f"{len(ronds)} cycle(s).")
    for groupe in ronds:
        print("  " + " <-> ".join(groupe))
    print(f"{len(trouves)} règle(s) qui charge(nt) de l'affichage, dont {len(nouveaux)} hors liste connue.")
    for de, vers, raison in trouves:
        marque = "NOUVEAU " if (de, vers) in nouveaux else ""
        print(f"  {marque}{de} -> {vers} : {raison}")
    for de, vers in disparus:
        print(f"  CORRIGÉ {de} -> {vers} : à retirer de {Path(a.connues).name}")
    return 1 if nouveaux or disparus else 0


if __name__ == "__main__":
    sys.exit(main())
