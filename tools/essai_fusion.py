"""Essai de fusion combinée : rejoue plusieurs fusions sans rien écrire dans les branches.

    python -m tools.essai_fusion 5 7 19                 # dans cet ordre, sur developpement/regles-missions
    python -m tools.essai_fusion --methode squash 5 7 19
    python -m tools.essai_fusion --paires 5 7 9 15 18 19
    python -m tools.essai_fusion --suite 5 7 19         # puis scripts/verifier-ville.sh sur le résultat

Un nombre désigne toujours une pull request ; un nom commençant par refs/ est
pris tel quel (refs/heads/7 pour une branche nommée « 7 ») ; tout autre mot est
une branche ou un commit. Chaque nom est lu sur le dépôt distant : si celui-ci ne
répond pas, l'essai s'arrête. origin/nom et refs/remotes/origin/nom y désignent la
branche « nom » du distant, jamais la branche de suivi locale (pour une branche
réellement nommée « origin/nom » : refs/heads/origin/nom). Un nom que le distant
n'a pas est cherché en local, avec un avertissement : un commit ou une branche
jamais envoyée conviennent, une branche de suivi est refusée. Avec --sans-fetch,
seules les références locales servent, la branche de suivi avant la branche locale.
Chaque référence est un nom Git valide : la syntaxe des refspecs et des
expressions de révision n'est pas acceptée.

Les fusions sont calculées en mémoire (git merge-tree). Avec --suite, le résultat
est posé dans un dossier temporaire, contrôlé, puis effacé. Aucune branche, locale
ou de suivi, n'est créée, déplacée ni envoyée. Seuls changent dans .git : FETCH_HEAD,
réécrit à chaque lecture du distant, et des objets sans référence (commits d'essai).
Un nom de fichier qui n'est pas en UTF-8 s'affiche avec « � » à la place des octets illisibles.

Codes de sortie : 0 tout fusionne (et la suite réussit), 1 conflit, 2 erreur de
l'outil ou de ses arguments, 3 suite en échec.
"""
import argparse
import os
import re
import shutil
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
        self.avis = []  # ce que le rapport doit signaler sur l'origine des commits

    def git(self, *args, verifier=True):
        r = subprocess.run(["git", *args], cwd=self.chemin, env={**os.environ, **IDENTITE},
                           capture_output=True, encoding="utf-8", errors="replace")
        if verifier and r.returncode:
            raise RuntimeError(f"git {' '.join(args)} : {r.stderr.strip() or r.stdout.strip()}")
        return r

    def locale(self, *refs):
        """Rend le commit de la première référence locale qui existe, ou None."""
        for ref in refs:
            r = self.git("rev-parse", "--verify", "--quiet", "--end-of-options", f"{ref}^{{commit}}", verifier=False)
            if r.returncode == 0:
                return r.stdout.strip()
        return None

    def resoudre(self, nom, recuperer=True):
        """Rend le commit d'une pull request (« 5 », « #5 »), d'une branche ou d'un commit.

        Un nombre n'est jamais lu comme un début de SHA : sans pull request, c'est une erreur.
        """
        numero = nom.lstrip("#")
        pr = numero.isdigit()
        suivi = f"refs/remotes/{self.distant}/" if self.distant else None
        traduit = False  # nom d'une branche de suivi, lu sur le distant comme la branche qu'elle suit
        if pr:
            source = f"refs/pull/{numero}/head"
            locales = [source] + ([f"{suivi}pull/{numero}/head", f"{suivi}pr/{numero}"] if suivi else [])
        elif nom.startswith("refs/"):
            source, locales = nom, [nom]
            if recuperer and suivi and nom.startswith(suivi):
                source, traduit = "refs/heads/" + nom[len(suivi):], True
        elif recuperer and suivi and nom.startswith(self.distant + "/"):
            source, locales, traduit = "refs/heads/" + nom[len(self.distant) + 1:], [], True
        else:
            source = f"refs/heads/{nom}"
            locales = ([suivi + nom] if suivi else []) + [nom]
        quoi = f"pull request {numero}" if pr else f"« {nom} »"

        # Le fetch doit recevoir exactement un nom de source, jamais une refspec.
        if self.git("check-ref-format", source, verifier=False).returncode:
            raise RuntimeError(f"{quoi} : nom de référence invalide")

        if not (recuperer and self.distant):
            sha = self.locale(*locales)
            if sha is None:
                raise RuntimeError(f"{quoi} introuvable dans les références locales")
            return sha
        # --refmap= : seul FETCH_HEAD est écrit, aucune branche de suivi ne bouge.
        r = self.git("-c", f"remote.{self.distant}.followRemoteHEAD=never", "fetch", "--quiet", "--no-tags",
                     "--no-prune", "--no-prune-tags", "--no-recurse-submodules",
                     "--refmap=", self.distant, source, verifier=False)
        if r.returncode == 0:
            return self.git("rev-parse", "--verify", "FETCH_HEAD^{commit}").stdout.strip()
        # Référence absente du distant (code 2), ou distant qui n'a pas répondu ?
        v = self.git("ls-remote", "--exit-code", self.distant, source, verifier=False)
        if v.returncode != 2:
            cause = (v.stderr if v.returncode else r.stderr).strip().splitlines()
            raise RuntimeError(f"{quoi} : le distant « {self.distant} » n'a pas pu être lu"
                               f" ({cause[0] if cause else 'sans message'}) ;"
                               " --sans-fetch pour s'en tenir aux références locales")
        # Le distant a répondu : reste un commit ou une branche jamais envoyée, jamais une branche de suivi.
        sha = None if pr or traduit else self.locale(nom)
        if sha is None:
            raise RuntimeError(f"{quoi} introuvable sur « {self.distant} »" + (f" (cherché : {source})" if traduit else ""))
        complet = self.git("rev-parse", "--verify", "--symbolic-full-name", "--end-of-options", nom, verifier=False).stdout.strip()
        if complet.startswith("refs/remotes/"):
            raise RuntimeError(f"{quoi} est une branche de suivi ({complet}), que « {self.distant} » ne peut pas"
                               " confirmer ; --sans-fetch pour s'en tenir aux références locales")
        self.avis.append(f"« {nom} » est absent de « {self.distant} » : référence locale `{court(sha)}`")
        return sha

    def fusionner(self, base, tete):
        """Fusion en mémoire. Rend (arbre, fichiers en conflit)."""
        # -z : noms séparés par NUL, sans guillemets ni échappements pour les accents.
        r = self.git("merge-tree", "--write-tree", "--name-only", "--no-messages", "-z", base, tete, verifier=False)
        # Ne jamais normaliser un nom de fichier : les espaces peuvent être le nom entier.
        champs = r.stdout.split("\0")
        if r.returncode not in (0, 1):
            raise RuntimeError(f"git merge-tree : {r.stderr.strip()}")
        if not champs or not re.fullmatch(r"[0-9a-f]{40}|[0-9a-f]{64}", champs[0]):
            raise RuntimeError("git merge-tree : arbre du résultat invalide")
        conflits = [c for c in champs[1:] if c != ""]
        # En cas de sortie inattendue, échouer plutôt que fabriquer un commit propre.
        if r.returncode == 1 and not conflits:
            raise RuntimeError("git merge-tree : conflit signalé sans liste de fichiers")
        if r.returncode == 0 and conflits:
            raise RuntimeError("git merge-tree : liste de conflits inattendue")
        return champs[0], conflits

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


def trouver_godot(godot):
    """Rend le chemin absolu de Godot : la suite tourne dans un autre dossier."""
    godot = godot or "godot"
    if os.sep in godot or "/" in godot:
        trouve = godot if os.path.isfile(godot) and os.access(godot, os.X_OK) else None
    else:
        trouve = shutil.which(godot)
    if not trouve:
        raise RuntimeError(f"Godot introuvable ou non exécutable : « {godot} » (--godot ou GODOT)")
    return os.path.abspath(trouve)


def lancer_suite(depot, commit, godot):
    """Pose le commit dans un dossier temporaire, lance la suite, efface. Rend le code de sortie."""
    godot = trouver_godot(godot)
    with tempfile.TemporaryDirectory(prefix="essai-fusion-") as tmp:
        copie = Path(tmp) / "depot"
        # Sans les hooks du dépôt : post-checkout n'a rien à faire d'un dossier d'essai.
        depot.git("-c", f"core.hooksPath={os.devnull}", "worktree", "add", "--quiet", "--detach", str(copie), commit)
        fiche = Path((copie / ".git").read_text(encoding="utf-8").partition("gitdir:")[2].strip())
        try:
            return subprocess.run(["bash", "scripts/verifier-ville.sh"], cwd=copie,
                                  env={**os.environ, "GODOT": godot}).returncode
        finally:
            # Pas de « worktree prune » : il effacerait aussi les autres dossiers de travail absents.
            r = depot.git("worktree", "remove", "--force", str(copie), verifier=False)
            if r.returncode and fiche.parent.name == "worktrees":
                shutil.rmtree(fiche, ignore_errors=True)


def nom_lisible(nom):
    return f"#{nom.lstrip('#')}" if nom.lstrip("#").isdigit() else nom


def main(argv=None, depot=None):
    p = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    p.add_argument("tetes", nargs="+", help="pull requests (numéros), branches ou commits, dans l'ordre de fusion")
    p.add_argument("--base", help=f"branche de départ (défaut : {BASE})")
    p.add_argument("--methode", choices=("merge", "squash"),
                   help="merge (défaut) : commit de fusion ; squash : un seul commit par fusion, comme merge_method=squash")
    p.add_argument("--paires", action="store_true",
                   help="essayer les têtes deux à deux au lieu de les enchaîner (sans --base, --methode ni --suite)")
    p.add_argument("--suite", action="store_true", help="si tout fusionne, lancer scripts/verifier-ville.sh sur le résultat")
    p.add_argument("--godot", default=os.environ.get("GODOT"), help="chemin de Godot 4.8 pour --suite")
    p.add_argument("--sans-fetch", action="store_true", help="ne pas interroger le dépôt distant")
    a = p.parse_args(argv)
    if a.paires and (a.suite or a.methode or a.base):
        p.error("--paires compare les têtes deux à deux : --base, --methode et --suite n'y ont pas de sens")
    base_nom, methode = a.base or BASE, a.methode or "merge"

    depot = depot or Depot()
    try:
        godot = trouver_godot(a.godot) if a.suite else None
        try:
            tetes = [(nom_lisible(n), depot.resoudre(n, not a.sans_fetch)) for n in a.tetes]
            base = None if a.paires else depot.resoudre(base_nom, not a.sans_fetch)
        finally:
            for avis in depot.avis:
                print(f"Attention : {avis}", file=sys.stderr)
        if a.paires:
            en_conflit = paires(depot, tetes)
            print(rapport_paires(tetes, en_conflit))
            return 1 if en_conflit else 0
        etapes, final = rejouer(depot, base, tetes, methode)
        print(rapport_ordre(base_nom, base, etapes, methode), flush=True)
        if final is None:
            return 1
        if not a.suite:
            return 0
        code = lancer_suite(depot, final, godot)
    except (RuntimeError, OSError) as e:
        print(f"Erreur : {e}", file=sys.stderr)
        return 2
    print(f"\nSuite complète sur le résultat : {'réussie' if code == 0 else f'en échec (code {code})'}.")
    return 3 if code else 0


if __name__ == "__main__":
    sys.exit(main())
