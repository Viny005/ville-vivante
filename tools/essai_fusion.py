"""Essai de fusion combinée : rejoue plusieurs fusions sans rien écrire dans les branches.

    python -m tools.essai_fusion 5 7 19                 # dans cet ordre, sur developpement/regles-missions
    python -m tools.essai_fusion --methode squash 5 7 19
    python -m tools.essai_fusion --paires 5 7 9 15 18 19
    python -m tools.essai_fusion --suite 5 7 19         # puis scripts/verifier-ville.sh sur le résultat

Un nombre désigne une pull request ; tout autre mot, une branche ou un commit.
Les fusions sont calculées en mémoire (git merge-tree). Avec --suite, le résultat
est posé dans un dossier temporaire, contrôlé, puis effacé. Aucune branche n'est
créée, déplacée ni envoyée.
"""
import argparse
import os
import subprocess
import sys
import tempfile
from itertools import combinations
from pathlib import Path

BASE = "developpement/regles-missions"
RACINE = Path(__file__).resolve().parents[1]
# Les commits d'essai ne sont jamais envoyés : identité neutre, sans signature.
IDENTITE = {
    "GIT_AUTHOR_NAME": "essai", "GIT_AUTHOR_EMAIL": "essai@invalid",
    "GIT_COMMITTER_NAME": "essai", "GIT_COMMITTER_EMAIL": "essai@invalid",
}


class Depot:
    def __init__(self, chemin=RACINE, distant="origin"):
        self.chemin, self.distant = Path(chemin), distant

    def git(self, *args, verifier=True):
        r = subprocess.run(["git", *args], cwd=self.chemin, env={**os.environ, **IDENTITE},
                           capture_output=True, text=True)
        if verifier and r.returncode:
            raise RuntimeError(f"git {' '.join(args)} : {r.stderr.strip() or r.stdout.strip()}")
        return r

    def resoudre(self, nom, recuperer=True):
        """Rend le commit d'une pull request (« 5 », « #5 »), d'une branche ou d'un commit."""
        numero = nom.lstrip("#")
        if numero.isdigit():
            source = f"refs/pull/{numero}/head"
        else:
            source = f"refs/heads/{nom}"
        if recuperer and self.distant:
            r = self.git("fetch", "--quiet", "--no-tags", self.distant, source, verifier=False)
            if r.returncode == 0:
                return self.git("rev-parse", "FETCH_HEAD").stdout.strip()
        for ref in (nom, f"{self.distant}/{nom}"):
            r = self.git("rev-parse", "--verify", "--quiet", f"{ref}^{{commit}}", verifier=False)
            if r.returncode == 0:
                return r.stdout.strip()
        raise RuntimeError(f"« {nom} » introuvable : ni pull request, ni branche, ni commit")

    def fusionner(self, base, tete):
        """Fusion en mémoire. Rend (arbre, fichiers en conflit)."""
        r = self.git("merge-tree", "--write-tree", "--name-only", "--no-messages", base, tete, verifier=False)
        lignes = r.stdout.splitlines()
        if r.returncode not in (0, 1) or not lignes:
            raise RuntimeError(f"git merge-tree : {r.stderr.strip()}")
        return lignes[0], lignes[1:] if r.returncode else []

    def commit(self, arbre, parents, message):
        args = ["commit-tree", arbre, "-m", message]
        for p in parents:
            args += ["-p", p]
        return self.git(*args).stdout.strip()


def rejouer(depot, base, tetes, methode="merge"):
    """Fusionne les têtes dans l'ordre. Rend (étapes, commit final ou None).

    Une étape : dict nom, sha, conflits. Après un conflit, la suite n'a plus de
    sens : les étapes suivantes sont marquées « non essayée ».
    """
    etapes, tronc, bloque = [], base, False
    for nom, sha in tetes:
        if bloque:
            etapes.append(dict(nom=nom, sha=sha, conflits=None))
            continue
        arbre, conflits = depot.fusionner(tronc, sha)
        etapes.append(dict(nom=nom, sha=sha, conflits=conflits))
        if conflits:
            bloque = True
            continue
        parents = [tronc, sha] if methode == "merge" else [tronc]
        tronc = depot.commit(arbre, parents, f"essai : {nom}")
    return etapes, None if bloque else tronc


def paires(depot, tetes):
    """Fusionne les têtes deux à deux. Rend la liste (nom a, nom b, conflits) des paires en conflit."""
    resultat = []
    for (na, sa), (nb, sb) in combinations(tetes, 2):
        _, conflits = depot.fusionner(sa, sb)
        if conflits:
            resultat.append((na, nb, conflits))
    return resultat


def court(sha):
    return sha[:7]


def rapport_ordre(base_nom, base, etapes, methode):
    lignes = [f"Essai de fusion sur `{base_nom}` (`{court(base)}`), méthode `{methode}`.", "",
              "| Ordre | Fusion | Commit | Résultat |", "|---:|---|---|---|"]
    for i, e in enumerate(etapes, 1):
        if e["conflits"] is None:
            resultat = "non essayée"
        elif e["conflits"]:
            resultat = f"**conflit** sur {len(e['conflits'])} fichier(s) : " + ", ".join(f"`{f}`" for f in e["conflits"][:8])
            if len(e["conflits"]) > 8:
                resultat += f", et {len(e['conflits']) - 8} autre(s)"
        else:
            resultat = "sans conflit"
        lignes.append(f"| {i} | {e['nom']} | `{court(e['sha'])}` | {resultat} |")
    return "\n".join(lignes)


def rapport_paires(tetes, en_conflit):
    total = len(tetes) * (len(tetes) - 1) // 2
    lignes = [f"{len(en_conflit)} paire(s) en conflit sur {total}.", ""]
    if en_conflit:
        lignes += ["| Paire | Fichiers |", "|---|---|"]
        lignes += [f"| {a} et {b} | " + ", ".join(f"`{f}`" for f in c) + " |" for a, b, c in en_conflit]
    return "\n".join(lignes)


def lancer_suite(depot, commit, godot):
    """Pose le commit dans un dossier temporaire, lance la suite, efface. Rend le code de sortie."""
    with tempfile.TemporaryDirectory(prefix="essai-fusion-") as tmp:
        copie = Path(tmp) / "depot"
        depot.git("worktree", "add", "--quiet", "--detach", str(copie), commit)
        try:
            env = {**os.environ, **({"GODOT": godot} if godot else {})}
            return subprocess.run(["bash", "scripts/verifier-ville.sh"], cwd=copie, env=env).returncode
        finally:
            depot.git("worktree", "remove", "--force", str(copie), verifier=False)
            depot.git("worktree", "prune", verifier=False)


def nom_lisible(nom):
    return f"#{nom.lstrip('#')}" if nom.lstrip("#").isdigit() else nom


def main(argv=None):
    p = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    p.add_argument("tetes", nargs="+", help="pull requests (numéros), branches ou commits, dans l'ordre de fusion")
    p.add_argument("--base", default=BASE, help=f"branche de départ (défaut : {BASE})")
    p.add_argument("--methode", choices=("merge", "squash"), default="merge",
                   help="merge : commit de fusion ; squash : un seul commit par fusion, comme merge_method=squash")
    p.add_argument("--paires", action="store_true", help="essayer les têtes deux à deux au lieu de les enchaîner")
    p.add_argument("--suite", action="store_true", help="si tout fusionne, lancer scripts/verifier-ville.sh sur le résultat")
    p.add_argument("--godot", default=os.environ.get("GODOT"), help="chemin de Godot 4.8 pour --suite")
    p.add_argument("--sans-fetch", action="store_true", help="ne pas interroger le dépôt distant")
    a = p.parse_args(argv)

    depot = Depot()
    try:
        tetes = [(nom_lisible(n), depot.resoudre(n, not a.sans_fetch)) for n in a.tetes]
        if a.paires:
            en_conflit = paires(depot, tetes)
            print(rapport_paires(tetes, en_conflit))
            return 1 if en_conflit else 0
        base = depot.resoudre(a.base, not a.sans_fetch)
        etapes, final = rejouer(depot, base, tetes, a.methode)
    except RuntimeError as e:
        print(f"Erreur : {e}", file=sys.stderr)
        return 2
    print(rapport_ordre(a.base, base, etapes, a.methode))
    if final is None:
        return 1
    if a.suite:
        code = lancer_suite(depot, final, a.godot)
        print(f"\nSuite complète sur le résultat : {'réussie' if code == 0 else f'en échec (code {code})'}.")
        return code
    return 0


if __name__ == "__main__":
    sys.exit(main())
