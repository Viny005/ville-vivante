"""Traçabilité : quelle personne et quelle IA ont fait quoi. Règle dans coordination/TRACABILITE.md."""
from __future__ import annotations

import hashlib
import re
import subprocess
from datetime import timezone
from zoneinfo import ZoneInfo

from tools.studio.regles import ecrire_date, lire_date

DEPUIS = "2026-12-25T21:00:00Z"  # les commits antérieurs ne sont ni réécrits ni signalés
CHAMPS = ("Responsable", "Agent", "Tache")
LIGNE = re.compile(r"^(responsable|agent|t[aâ]che)[ \t]*:[ \t]*(.+?)[ \t]*$", re.I | re.M)
ACTIONS = ("reserver", "renouveler", "liberer", "terminer", "relire", "confier", "integrer", "annuler", "proposer", "preciser", "abandonner",
           "inscrire", "transmettre", "transmettre-pr", "reformuler", "battement", "presence", "quota")
OUTIL = re.compile(rf"^(Coordination : ({'|'.join(ACTIONS)})( +T-\w+)? +[a-z-]+|Journal : nouveaux envois|Surveillance des agents( : demandes publiées)?)$")
NEUTRE = re.compile(r"(@users\.noreply\.github\.com|^noreply@(github|anthropic)\.com)$", re.I)
FICHIERS_ETAT = {"coordination/etat.json", "coordination/traces.json", "coordination/JOURNAL.md"}
SANS_CODE = FICHIERS_ETAT | {"coordination/essais.json", "coordination/propositions.json"}   # demander ou proposer ne change pas le code relu
CONDENSAT = re.compile(r"^Etat: ([0-9a-f]{64})$", re.M)
CONDENSATS_DEPUIS = "2026-12-26T03:00:00Z"   # l'outil l'écrit depuis cette version
ACQUITTE = re.compile(r"^signe-pour[ \t]*:[ \t]*([0-9a-f]{40})[ \t]*$", re.I | re.M)
A_LA_MAIN = "fichiers d'état modifiés sans l'ordonnanceur"
HORS_REGISTRE = ("humain", "dependabot", "github-actions")


def condensat(git, arbre):
    """Empreinte des fichiers d'état d'un commit ou d'un arbre."""
    return hashlib.sha256(git("ls-tree", arbre, "--", *sorted(FICHIERS_ETAT)).encode()).hexdigest()


def signature(personne, agent, tache):
    return f"Responsable: {personne}\nAgent: {agent}\nTache: {tache or 'aucune'}"


def lire_signature(message):
    """Valeurs par champ, dans l'ordre et sans répétition. Une fusion en un seul commit peut en porter plusieurs."""
    trouve = {c: [] for c in CHAMPS}
    for nom, valeurs in LIGNE.findall(message or ""):
        champ = "Tache" if nom.lower().startswith("t") else nom.capitalize()
        for v in valeurs.split(","):
            if v.strip() and v.strip() not in trouve[champ]:
                trouve[champ].append(v.strip())
    return trouve


def manques(message, etat):
    """Ce qui empêche de savoir qui a fait quoi. Liste vide : tout est là."""
    s, defauts = lire_signature(message), []
    defauts += [f"ligne « {c}: » absente" for c in CHAMPS if not s[c]]
    personnes = {a.get("responsable") for a in etat["agents"].values()} - {None}
    defauts += ["responsable inconnu : compte GitHub autorisé attendu" for p in s["Responsable"] if p not in personnes]
    for a in s["Agent"]:
        connu = etat["agents"].get(a)
        if not connu and a not in HORS_REGISTRE:
            defauts.append(f"agent inconnu : {a}")
        elif connu and s["Responsable"] and connu.get("responsable") not in s["Responsable"]:
            defauts.append(f"{a} dépend de {connu.get('responsable')}, pas de {', '.join(s['Responsable'])}")
    defauts += [f"tâche inconnue : {t}" for t in s["Tache"] if t.lower() != "aucune" and t not in etat["taches"]]
    return defauts


def commits(git, *selection):
    """`git` : fonction qui lance git et rend sa sortie. Les fusions de branches sans contenu propre sont écartées."""
    brut = git("log", "--source", "--name-only", "--no-renames", "--format=%x1e%H%x1f%cI%x1f%an%x1f%ae%x1f%S%x1f%P%x1f%B%x1f", *selection)
    for bloc in brut.split("\x1e")[1:]:
        sha, date, auteur, adresse, source, parents, message, fichiers = bloc.split("\x1f", 7)
        titre = message.strip().split("\n", 1)[0]
        date = ecrire_date(lire_date(date))
        # Une résolution de conflit ou un ajout pendant la fusion est un travail à signer.
        vide = " " in parents and (date < DEPUIS or not git("show", "--remerge-diff", "--format=", sha).strip())
        if vide and not titre.startswith("Merge pull request"):
            continue
        yield dict(sha=sha, date=date, vide=vide, fichiers=set(fichiers.split("\n")) - {""}, auteur=auteur, parents=parents, neutre=bool(NEUTRE.search(adresse)),
                   branche=re.sub(r"^(refs/remotes/|refs/heads/)?(origin/)?", "", source), titre=titre, message=message,
                   main=date >= CONDENSATS_DEPUIS and bool(set(fichiers.split("\n")) & FICHIERS_ETAT)
                   and CONDENSAT.findall(message) != [condensat(git, sha)])


def ecriture_outil(c):
    """Écriture de l'ordonnanceur : titre exact, fichiers d'état seulement, condensat juste. Une écriture à la main se signe."""
    return not c.get("main") and bool(OUTIL.match(c["titre"])) and c["fichiers"] <= FICHIERS_ETAT and " " not in c["parents"]


def dispense(c):
    """Commits qu'on ne demande pas de signer : fusion sans contenu propre et mise à jour de Dependabot."""
    return c["vide"] or (c["auteur"] == "dependabot[bot]" and bool(c["fichiers"])
                         and all(f.startswith(".github/workflows/") for f in c["fichiers"]))


def acquittes(liste, etat):
    """Commits mal signés, repris par un commit suivant bien signé : `Signe-Pour: <commit complet>`."""
    return {sha: c for c in liste if not manques(c["message"], etat) for sha in ACQUITTE.findall(c["message"])}


def ligne(commit, pousse_par=None):
    """Ce que le journal retient d'un commit, sans aucune adresse."""
    s = lire_signature(commit["message"])
    agent, deduit = ", ".join(s["Agent"]), False
    if not agent:
        crochet = re.match(r"\[([a-z-]+)\]", commit["titre"])
        robot = re.match(r"(.+)\[bot\]$", commit["auteur"])
        agent = crochet.group(1) if crochet else robot.group(1) if robot else "claude" if commit["auteur"] == "Claude" else ""
        deduit = bool(agent)
    return dict(date=commit["date"], personne=pousse_par or ", ".join(s["Responsable"]), verifie=bool(pousse_par),
                agent=agent, deduit=deduit, tache=", ".join(s["Tache"]), titre=commit["titre"], branche=commit["branche"])


def journal(traces, depot, etat):
    """Tableau par jour, heure de Paris, le plus récent d'abord."""
    net = lambda t: re.sub(r"([|\\<>\[\]`*_])", r"\\\1", t).replace("@", "@\u200b")
    paris = ZoneInfo("Europe/Paris")
    lignes = ["# Journal des envois", "",
              "Qui a fait quoi, mis à jour chaque heure par la surveillance. Ne pas modifier à la main.", "",
              "- **Personne** : ✓ signale le compte GitHub qui a réellement poussé ; sinon, la personne est celle déclarée dans le commit.",
              "- **IA** : déclarée dans le commit. « déduit » : retrouvée d'après l'auteur ou le titre, pour les anciens envois.",
              "- Les écritures automatiques de l'ordonnanceur ne figurent pas ici : elles restent dans l'historique de `etat.json`."]
    jour = None
    for sha, t in sorted(traces.items(), key=lambda x: (x[1]["date"], x[0]), reverse=True):
        d = lire_date(t["date"]).astimezone(paris)
        if d.strftime("%d/%m/%Y") != jour:
            jour = d.strftime("%d/%m/%Y")
            lignes += ["", f"## {jour}", "", "| Heure | Personne | IA | Tâche | Ce qui a été fait | Branche |", "|---|---|---|---|---|---|"]
        nom = ", ".join(etat["agents"].get(a, {}).get("nom", a) for a in t["agent"].split(", ")) if t["agent"] else "non indiquée"
        lignes.append(f"| {d:%H:%M} | {net(t['personne']) or 'non indiquée'}{' ✓' if t['verifie'] else ''} | "
                      f"{net(nom)}{' (déduit)' if t['deduit'] else ''} | {net(t['tache']) or '-'} | "
                      f"[{net(t['titre'])}](https://github.com/{depot}/commit/{sha}) | {net(t['branche'])} |")
    return "\n".join(lignes) + "\n"


def relever(git, activite, traces, etat):
    """Ajoute les nouveaux commits aux traces et rend les constats. `activite` : envois vus par GitHub."""
    pousse = {}
    for a in reversed(activite):
        zero = set(a["before"]) == {"0"}
        try:
            liste = git("rev-list", "--max-count=200", a["after"], *(["--not", "--exclude=" + a["ref"].replace("refs/heads/", "origin/"), "--remotes=origin"] if zero else ["^" + a["before"]]))
        except RuntimeError:
            continue  # branche supprimée depuis
        for sha in liste.split():
            pousse.setdefault(sha, a["actor"]["login"])
    constats = []
    liste = list(commits(git, "--remotes=origin", "--since=2026-12-24T00:00:00Z"))
    repris = acquittes(liste, etat)
    for c in liste:
        if ecriture_outil(c):
            continue
        connue, personne = traces.get(c["sha"]), pousse.get(c["sha"])
        if connue:
            if personne and not connue["verifie"]:   # GitHub n'avait pas répondu au premier passage
                declares = lire_signature(c["message"])["Responsable"]
                if c["date"] >= DEPUIS and declares and personne not in declares:
                    constats.append(("traçabilité", c["branche"], f"{c['sha'][:7]} : envoyé par {personne}, déclaré {', '.join(declares)}"))
                connue.update(personne=personne, verifie=True)
            if c["sha"] in repris and (not connue["agent"] or connue["deduit"]):
                connue.update({k: v for k, v in ligne(repris[c["sha"]]).items() if k in ("agent", "deduit", "tache")})
            continue
        t = traces[c["sha"]] = ligne(c, pousse.get(c["sha"]))
        if c["main"]:
            constats.append(("état", c["branche"], f"{c['sha'][:7]} : {A_LA_MAIN}"))
        if c["date"] < DEPUIS or dispense(c) or c["sha"] in repris:
            continue
        defauts = manques(c["message"], etat)
        declares = lire_signature(c["message"])["Responsable"]
        if t["verifie"] and declares and t["personne"] not in declares:
            defauts.append(f"envoyé par {t['personne']}, déclaré {', '.join(declares)}")
        constats += [("traçabilité", c["branche"], f"{c['sha'][:7]} : {d}") for d in defauts]
    return constats


def controler(git, base, tete, corps, etat):
    """Contrôle d'une pull request : erreurs à corriger, puis simples avertissements."""
    erreurs, avertissements = [f"description : {d}" for d in manques(corps, etat)], []
    liste = list(commits(git, f"{base}..{tete}"))
    repris = acquittes(liste, etat)
    for c in liste:
        if c["date"] < DEPUIS or ecriture_outil(c) or dispense(c):
            continue
        if c["main"]:
            avertissements.append(f"{c['sha'][:7]} : {A_LA_MAIN}")
        if c["sha"] not in repris:
            erreurs += [f"{c['sha'][:7]} : {d}" for d in manques(c["message"], etat)]
        if not c["neutre"]:
            avertissements.append(f"{c['sha'][:7]} : adresse e-mail visible, utiliser l'adresse « noreply » de GitHub")
    return erreurs, avertissements


def resume(git, base, tete):
    """Signature d'une fusion en un seul commit : toutes les personnes, IA et tâches, sans ligne d'auteur."""
    s = {c: [] for c in CHAMPS}
    for c in commits(git, "--reverse", f"{base}..{tete}"):
        if ecriture_outil(c):
            continue
        t, lu = ligne(c), lire_signature(c["message"])
        for champ, valeurs in (("Responsable", lu["Responsable"]), ("Agent", lu["Agent"] or t["agent"].split()), ("Tache", lu["Tache"])):
            s[champ] += [v for v in valeurs if v not in s[champ]]
    return "\n".join(f"{c}: {', '.join(v)}" for c, v in s.items() if v)
