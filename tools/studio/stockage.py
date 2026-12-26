"""Écriture par comparaison : une version périmée est refusée, puis la règle est rejouée."""
from __future__ import annotations

import copy
import json
import os
import random
import subprocess
import tempfile
import threading
import time
from pathlib import Path

from tools.studio.regles import Refus, valider
from tools.studio.trace import condensat


class Conflit(Exception):
    """Quelqu'un a écrit entre la lecture et l'écriture."""


def texte(etat):
    return json.dumps(etat, ensure_ascii=False, indent=2) + "\n"


class Fichier:
    """Stockage local, pour les essais et la lecture hors ligne."""

    def __init__(self, chemin):
        self.chemin = Path(chemin)

    def lire(self):
        etat = json.loads(self.chemin.read_text(encoding="utf-8"))
        return etat, etat["version"]

    def ecrire(self, etat, repere, message):
        verrou, neuf = (self.chemin.with_name(self.chemin.name + s) for s in (".verrou", ".neuf"))
        try:
            os.close(os.open(verrou, os.O_CREAT | os.O_EXCL))
        except FileExistsError:
            raise Conflit from None
        try:
            if self.lire()[1] != repere:
                raise Conflit
            neuf.write_text(texte(etat), encoding="utf-8")
            os.replace(neuf, self.chemin)
        finally:
            verrou.unlink()


def api(*arguments, entree=None):
    return subprocess.run(["gh", "api", *arguments], input=entree, capture_output=True, text=True, encoding="utf-8")


class Git:
    """Chaque écriture est un commit posé sur la version lue. Sans force, le serveur refuse
    l'envoi si la branche a avancé : c'est cette règle qui empêche deux réservations.
    Le répertoire de travail et l'index de l'agent ne sont jamais touchés.
    """

    def __init__(self, branche, chemin, depot_local=".", distant="origin"):
        self.branche, self.chemin, self.local, self.distant = branche, chemin, depot_local, distant

    def git(self, *arguments, entree=None, **environnement):
        return subprocess.run(["git", "-C", str(self.local), *arguments], input=entree, capture_output=True, text=True,
                              encoding="utf-8", env={**os.environ, "LC_ALL": "C", **environnement})

    def sur(self, *arguments, **options):
        r = self.git(*arguments, **options)
        if r.returncode:
            raise RuntimeError(f"git {arguments[0]} : {r.stderr.strip()}")
        return r.stdout

    def recuperer(self, branche, nom, espace="refs/heads/"):
        """Rend le commit d'une branche du serveur, ou d'une pull request avec un autre espace. FETCH_HEAD, partagé par tout le clone, n'est ni lu ni écrit."""
        prive = f"refs/studio/{nom}-{os.getpid()}-{threading.get_ident()}"
        try:
            self.sur("fetch", "--quiet", "--no-tags", "--no-write-fetch-head", self.distant, f"+{espace}{branche}:{prive}")
            return self.sur("rev-parse", "--verify", prive).strip()
        finally:
            self.git("update-ref", "-d", prive)

    def lire(self):
        repere = self.recuperer(self.branche, "etat")
        return json.loads(self.sur("show", f"{repere}:{self.chemin}")), repere

    def ecrire(self, etat, repere, message):
        self.poser({self.chemin: texte(etat)}, repere, message)

    def poser(self, fichiers, repere, message):
        with tempfile.TemporaryDirectory() as dossier:
            index = {"GIT_INDEX_FILE": str(Path(dossier) / "index")}
            self.sur("read-tree", repere, **index)
            for chemin, contenu in fichiers.items():
                objet = self.sur("hash-object", "-w", "--stdin", entree=contenu).strip()
                self.sur("update-index", "--add", "--cacheinfo", f"100644,{objet},{chemin}", **index)
            arbre = self.sur("write-tree", **index).strip()
        auteur = {}
        if self.git("config", "user.email").returncode:
            auteur = {f"GIT_{r}_{c}": v for r in ("AUTHOR", "COMMITTER")
                      for c, v in (("NAME", "studio"), ("EMAIL", "studio@users.noreply.github.com"))}
        titre, _, trace = message.partition("\n\n")
        pied = "\n".join(x for x in (trace, f"Etat: {condensat(self.sur, arbre)}", os.environ.get("STUDIO_SIGNATURE", "")) if x)
        commit = self.sur("commit-tree", arbre, "-p", repere, entree=f"{titre}\n\n[skip ci]\n\n{pied}".strip() + "\n",
                          **auteur).strip()
        r = self.git("push", "--quiet", self.distant, f"{commit}:refs/heads/{self.branche}")
        if r.returncode:
            if any(m in r.stderr for m in ("fetch first", "non-fast-forward", "cannot lock ref", "incorrect old value")):
                raise Conflit
            raise RuntimeError(f"git push : {r.stderr.strip()}")


def appliquer(stockage, regle, message, essais=5):
    """Lit, applique `regle(etat)`, écrit. En cas de conflit, tout est revérifié sur le nouvel état."""
    for _ in range(essais):
        etat, repere = stockage.lire()
        avant = copy.deepcopy(etat)
        resultat = regle(etat)
        if etat == avant:
            return etat, resultat
        neufs = [d for d in valider(etat) if d not in valider(avant)]   # un défaut ancien n'empêche pas de le réparer
        if neufs:
            raise Refus("état incohérent, rien n'est écrit : " + " ; ".join(neufs))
        etat["version"] = avant["version"] + 1
        try:
            stockage.ecrire(etat, repere, message)
            return etat, resultat
        except Conflit:
            time.sleep(random.uniform(0.01, 0.1))
    raise RuntimeError("trop d'écritures simultanées, réessayer plus tard")
