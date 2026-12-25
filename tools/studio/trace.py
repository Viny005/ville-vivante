"""Traçabilité : quelle personne et quelle IA ont fait quoi. Règle dans coordination/TRACABILITE.md."""
from __future__ import annotations

import re
import subprocess
from datetime import timezone
from zoneinfo import ZoneInfo

from tools.studio.regles import ecrire_date, lire_date

DEPUIS = "2026-12-25T21:00:00Z"  # les commits antérieurs ne sont ni réécrits ni signalés
CHAMPS = ("Responsable", "Agent", "Tache")
LIGNE = re.compile(r"^(responsable|agent|t[aâ]che)[ \t]*:[ \t]*(.+?)[ \t]*$", re.I | re.M)
OUTIL = re.compile(r"^(Coordination|Journal) : |^Surveillance des agents")
NEUTRE = re.compile(r"(@users\.noreply\.github\.com|^noreply@(github|anthropic)\.com)$", re.I)
HORS_REGISTRE = ("humain", "dependabot", "github-actions")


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
    brut = git("log", "--source", "--format=%x1e%H%x1f%cI%x1f%an%x1f%ae%x1f%S%x1f%P%x1f%B", *selection)
    for bloc in brut.split("\x1e")[1:]:
        sha, date, auteur, adresse, source, parents, message = bloc.split("\x1f", 6)
        titre = message.strip().split("\n", 1)[0]
        if " " in parents and not titre.startswith("Merge pull request"):
            continue
        yield dict(sha=sha, date=ecrire_date(lire_date(date)), auteur=auteur, neutre=bool(NEUTRE.search(adresse)),
                   branche=re.sub(r"^(refs/remotes/|refs/heads/)?(origin/)?", "", source), titre=titre, message=message)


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
    for c in commits(git, "--remotes=origin", "--since=2026-12-24T00:00:00Z"):
        if OUTIL.match(c["titre"]) or c["sha"] in traces:
            continue
        t = traces[c["sha"]] = ligne(c, pousse.get(c["sha"]))
        if c["date"] < DEPUIS or c["titre"].startswith("Merge pull request") or c["auteur"].endswith("[bot]"):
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
    for c in commits(git, f"{base}..{tete}"):
        if c["date"] < DEPUIS or OUTIL.match(c["titre"]) or c["auteur"].endswith("[bot]"):
            continue
        erreurs += [f"{c['sha'][:7]} : {d}" for d in manques(c["message"], etat)]
        if not c["neutre"]:
            avertissements.append(f"{c['sha'][:7]} : adresse e-mail visible, utiliser l'adresse « noreply » de GitHub")
    return erreurs, avertissements


def resume(git, base, tete):
    """Signature d'une fusion en un seul commit : toutes les personnes, IA et tâches, sans ligne d'auteur."""
    s = {c: [] for c in CHAMPS}
    for c in commits(git, "--reverse", f"{base}..{tete}"):
        if OUTIL.match(c["titre"]):
            continue
        t, lu = ligne(c), lire_signature(c["message"])
        for champ, valeurs in (("Responsable", lu["Responsable"]), ("Agent", lu["Agent"] or t["agent"].split()), ("Tache", lu["Tache"])):
            s[champ] += [v for v in valeurs if v not in s[champ]]
    return "\n".join(f"{c}: {', '.join(v)}" for c, v in s.items() if v)
