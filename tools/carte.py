"""Carte du code GDScript : trouver le bon fichier sans tout relire.

  python3 -m tools.carte                 une ligne par script (lignes, rôle)
  python3 -m tools.carte pluie caméra    seulement les scripts qui parlent de ces mots, avec leurs fonctions
  python3 -m tools.carte --ref origin/claude/tenues-douala tenues    sur une autre branche, sans la récupérer

Lit git directement : rien à régénérer, la carte est toujours à jour.
"""
import argparse
import re
import subprocess
import unicodedata

SYMBOLE = re.compile(r"^(?:static )?(func|signal|class_name|class)\s+(\w+)")


def simple(texte):
    texte = unicodedata.normalize("NFD", texte.lower())
    return "".join(c for c in texte if unicodedata.category(c) != "Mn")


def role(lignes):
    """Premier commentaire du fichier, sinon la classe étendue."""
    for ligne in lignes[:15]:
        if ligne.startswith("#") and ligne.strip("# \n"):
            return ligne.strip("# \n")[:110]
    return next((l.strip() for l in lignes[:5] if l.startswith("extends")), "")


def symboles(lignes):
    for numero, ligne in enumerate(lignes, 1):
        trouve = SYMBOLE.match(ligne)
        if trouve:
            yield numero, trouve.group(1), trouve.group(2)


def scripts(ref):
    noms = subprocess.run(["git", "ls-tree", "-r", "--name-only", "-z", ref], capture_output=True, check=True, text=True)
    for nom in noms.stdout.split("\0"):
        if nom.endswith(".gd"):
            texte = subprocess.run(["git", "show", f"{ref}:{nom}"], capture_output=True, check=True, text=True).stdout
            yield nom, texte.splitlines()


def carte(fichiers, mots=()):
    mots = [simple(m) for m in mots]
    for nom, lignes in fichiers:
        tete = f"{nom} ({len(lignes)}) {role(lignes)}"
        if not mots:
            yield tete
            continue
        trouves = [f"  {n}: {genre} {s}" for n, genre, s in symboles(lignes) if any(m in simple(s) for m in mots)]
        if trouves or any(m in simple(tete) for m in mots):
            yield "\n".join([tete, *trouves])


if __name__ == "__main__":
    options = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    options.add_argument("mots", nargs="*")
    options.add_argument("--ref", default="HEAD")
    choix = options.parse_args()
    print("\n".join(carte(scripts(choix.ref), choix.mots)))
