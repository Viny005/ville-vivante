"""Écriture par comparaison : une version périmée est refusée, puis la règle est rejouée."""
from __future__ import annotations

import base64
import copy
import json
import subprocess
from pathlib import Path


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
        if self.lire()[1] != repere:
            raise Conflit
        self.chemin.write_text(texte(etat), encoding="utf-8")


class GitHub:
    """L'empreinte du fichier sert de repère : GitHub refuse l'écriture si elle a changé."""

    def __init__(self, depot, branche, chemin):
        self.adresse, self.branche = f"repos/{depot}/contents/{chemin}", branche

    @staticmethod
    def api(*arguments, entree=None):
        return subprocess.run(["gh", "api", *arguments], input=entree, capture_output=True, text=True, encoding="utf-8")

    def lire(self):
        r = self.api("-X", "GET", self.adresse, "-f", f"ref={self.branche}")
        if r.returncode:
            raise RuntimeError(r.stderr.strip())
        d = json.loads(r.stdout)
        return json.loads(base64.b64decode(d["content"]).decode("utf-8")), d["sha"]

    def ecrire(self, etat, repere, message):
        corps = {"message": message + "\n\n[skip ci]", "branch": self.branche, "sha": repere,
                 "content": base64.b64encode(texte(etat).encode("utf-8")).decode("ascii")}
        r = self.api("-X", "PUT", self.adresse, "--input", "-", entree=json.dumps(corps))
        if r.returncode:
            if "409" in r.stderr or "does not match" in r.stdout + r.stderr:
                raise Conflit
            raise RuntimeError(r.stderr.strip())


def appliquer(stockage, regle, message, essais=5):
    """Lit, applique `regle(etat)`, écrit. En cas de conflit, tout est revérifié sur le nouvel état."""
    for _ in range(essais):
        etat, repere = stockage.lire()
        avant = copy.deepcopy(etat)
        resultat = regle(etat)
        if etat == avant:
            return etat, resultat
        etat["version"] = avant["version"] + 1
        try:
            stockage.ecrire(etat, repere, message)
            return etat, resultat
        except Conflit:
            continue
    raise RuntimeError("trop d'écritures simultanées, réessayer plus tard")
