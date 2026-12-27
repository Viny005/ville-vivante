"""Ordonnanceur et surveillance de l'équipe d'agents. Voir coordination/ORDONNANCEUR.md."""
from __future__ import annotations

import argparse
import base64
import binascii
import json
import os
import re
import sys
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timedelta, timezone
from pathlib import Path
from urllib.parse import urlencode

if __package__ in (None, ""):
    sys.path.insert(0, str(Path(__file__).resolve().parents[2]))
from tools.studio import regles as r
from tools.studio import trace
from tools.studio.stockage import Conflit, Fichier, Git, api, appliquer

CONFIG = json.loads((Path(__file__).resolve().parents[2] / "coordination/studio.json").read_text(encoding="utf-8"))
DEPOT, BRANCHE = CONFIG["depot"], CONFIG["branche_etat"]
CHEMIN = "coordination/etat.json"
NOMS = {"PROPOSEE": "Sans preneur, à reformuler", "PRETE": "Libre", "RESERVEE": "En cours", "EN_REVUE": "À relire", "VALIDEE": "Validée, à fusionner"}
TRACES, JOURNAL = "coordination/traces.json", "coordination/JOURNAL.md"
PROPOSITIONS = "coordination/propositions.json"
LIMITE_CODEX = re.compile(r"(usage|rate) limit|limite d'utilisation", re.I)


def observer(depot, etat, maintenant):
    """Relève les preuves publiques : branches des tâches en cours, commentaires, contrôles."""
    def lire(adresse):
        rep = api(adresse)
        return json.loads(rep.stdout) if rep.returncode == 0 else None
    activite, constats = {}, []   # une branche à None n'a pas pu être lue
    for t in etat["taches"].values():
        if t["etat"] == "RESERVEE" and t.get("branche"):
            rep = api(f"repos/{depot}/branches/{t['branche']}")
            if rep.returncode == 0:
                activite[t["branche"]] = json.loads(rep.stdout)["commit"]["commit"]["committer"]["date"]
            elif "HTTP 404" not in rep.stderr:
                activite[t["branche"]] = None
    for nom, a in etat["agents"].items():
        fichier = lire(f"repos/{depot}/contents/{PROPOSITIONS}?ref={a['branche']}") if a.get("connecte") and r.admission_constatee(a) and a.get("branche") else None
        if fichier:
            try:
                contenu = json.loads(base64.b64decode(fichier["content"]))
            except (KeyError, ValueError, binascii.Error):
                constats.append(("proposition", nom, "fichier illisible"))
                continue
            ajoutees, refusees = r.importer(etat, maintenant, nom, contenu)
            constats += [("proposition", nom, f"{c} ajoutée") for c in ajoutees] + [("proposition", nom, x) for x in refusees]
    comptes = {a["compte"]: n for n, a in etat["agents"].items() if a.get("compte")}
    depuis = r.ecrire_date(maintenant - timedelta(hours=3))
    for c in lire(f"repos/{depot}/issues/comments?since={depuis}&per_page=100") or []:
        nom = None
        if c["user"]["login"] == "chatgpt-codex-connector[bot]":
            nom = "codex"
            if LIMITE_CODEX.search(c["body"]) and c["created_at"] >= depuis:
                constats.append(("quota", "codex", f"limite signalée : {c['html_url']}"))
        elif c["user"]["login"] in comptes:
            nom = comptes[c["user"]["login"]]
            if etat["agents"][nom].pop("a_activer", False):
                etat["agents"][nom]["connecte"] = True
                constats.append(("arrivée", nom, f"première activité : {c['html_url']}"))
        elif c["user"]["login"] == depot.split("/")[0]:
            m = re.match(r"\s*\[DE ([^\]]+)\]", c["body"])
            nom = m.group(1).strip().lower().replace(" ", "-") if m else None
        if nom in etat["agents"] and c["created_at"] > etat["agents"][nom].get("vu", ""):
            etat["agents"][nom].update(vu=c["created_at"], preuve=c["html_url"])
    ouvertes = lire(f"repos/{depot}/pulls?state=open&per_page=100")
    if ouvertes is not None:
        vues = []
        for p in ouvertes:
            if p["draft"] or p["head"]["repo"] is None or p["head"]["repo"]["full_name"].lower() != depot.lower():
                continue
            detail = lire(f"repos/{depot}/pulls/{p['number']}") or {}
            essais = (lire(f"repos/{depot}/commits/{p['head']['sha']}/check-runs?per_page=100") or {}).get("check_runs", [])
            signe = trace.lire_signature(p["body"])
            prefixe = p["head"]["ref"].split("/")[0]
            auteur = next((a for a in signe["Agent"] + [{"fabrice": "claude-fabrice"}.get(prefixe, prefixe)] if a in etat["agents"]), None)
            vues.append(dict(numero=p["number"], titre=p["title"], branche=p["head"]["ref"], sha=p["head"]["sha"], auteur=auteur,
                             tache=next((t for t in signe["Tache"] if t in etat["taches"]), None),
                             conflit=detail.get("mergeable") is False,
                             echec=any(e["conclusion"] in ("failure", "timed_out") for e in essais)))
        constats += r.suivre_prs(etat, maintenant, vues)
    vus = set()
    for run in (lire(f"repos/{depot}/actions/runs?per_page=50") or {}).get("workflow_runs", []):
        cle = (run["name"], run["head_branch"])
        if run["status"] != "completed" or cle in vus:
            continue
        vus.add(cle)
        if run["conclusion"] in ("failure", "timed_out", "startup_failure"):
            constats.append(("controle", run["name"], f"{run['head_branch']} : {run['conclusion']}, {run['html_url']}"))
    return activite, constats


APPLICATIONS = ("github-actions", "github-advanced-security")   # les avis des autres applications ne bloquent pas


def lire_controles(depot, sha):
    """Contrôles d'un commit. Une lecture en échec ou incomplète est une erreur, jamais une liste vide."""
    rep = api(f"repos/{depot}/commits/{sha}/check-runs?per_page=100")
    try:
        lu = json.loads(rep.stdout) if rep.returncode == 0 else {}
        liste = [dict(nom=c["name"], conclusion=c["conclusion"], id=c["id"], app=c["app"]["slug"]) for c in lu["check_runs"]]
        complet = lu["total_count"] == len(liste)
    except (ValueError, KeyError, TypeError):
        complet = False
    if not complet:
        raise r.Refus(f"contrôles de {sha[:7]} illisibles sur GitHub, recommencer plus tard")
    # « controler (18, …) / Suite complète » est un essai demandé pour une autre pull request.
    return [c for c in liste if c["app"] in APPLICATIONS and not c["nom"].startswith("controler (")]


ACCORD = re.compile(r"J['’]accepte l['’]accord de contribution de Ville Vivante")


def essai_demande(depot, pr, inchange, branche_etat=None):
    """Conclusion d'un essai Godot de la branche d'état autorisée, lue dans GitHub.

    Le nom du job ne suffit pas : une branche de travail peut avoir le même workflow.
    Les résultats hérités ne servent pas à valider un nouvel état après la migration.
    """
    branche_etat = branche_etat or BRANCHE
    nom = re.compile(rf"controler \({int(pr)}, ([0-9a-f]{{40}})\) / Suite complète")
    filtre = urlencode(dict(branch=branche_etat, event="push", status="completed", per_page=30))
    rep = api(f"repos/{depot}/actions/workflows/essais-demandes.yml/runs?{filtre}")
    if rep.returncode:
        raise r.Refus("essais illisibles sur GitHub, recommencer plus tard")
    try:
        runs = json.loads(rep.stdout)["workflow_runs"]
        if not isinstance(runs, list):
            raise TypeError("workflow_runs")
        for run in runs:   # du plus récent au plus ancien
            if (run.get("head_branch") != branche_etat or run.get("event") != "push"
                    or run.get("status") != "completed"):
                continue
            travaux = api(f"repos/{depot}/actions/runs/{int(run['id'])}/jobs?per_page=100")
            if travaux.returncode:
                raise r.Refus("essais illisibles sur GitHub, recommencer plus tard")
            lu = json.loads(travaux.stdout)
            if not isinstance(lu["jobs"], list) or lu["total_count"] != len(lu["jobs"]):
                raise r.Refus("liste des travaux GitHub incomplète, recommencer plus tard")
            for t in lu["jobs"]:
                m = nom.fullmatch(t["name"])
                if m and inchange(m.group(1)):
                    return t["conclusion"]
    except r.Refus:
        raise
    except (ValueError, KeyError, TypeError, AttributeError) as exc:
        raise r.Refus("essais illisibles sur GitHub, recommencer plus tard") from exc
    return None


def declaration(depot, detail):
    """Une personne autre que Merveil accepte elle-même l'accord de CONTRIBUTING.md, une IA ne le fait pas pour elle."""
    compte = detail["user"]["login"]
    if compte.lower() == depot.split("/")[0].lower():
        return []
    rep = api(f"repos/{depot}/issues/{detail['number']}/comments?per_page=100")
    if rep.returncode:
        raise r.Refus("commentaires illisibles sur GitHub, recommencer plus tard")
    textes = [detail["body"] or ""] + [c["body"] for c in json.loads(rep.stdout) if c["user"]["login"] == compte]
    if any(ACCORD.search(t) and "Generated by" not in t for t in textes):
        return []
    return [f"déclaration de contribution attendue de {compte}, publiée par la personne elle-même (CONTRIBUTING.md)"]


def chemins(brut):
    return [c for c in brut.split("\0") if c]


def meme_code(lieu, sha, tete):
    """Vrai si `tete` prolonge ce commit exact sans changer autre chose que l'état des tâches."""
    try:
        r.commit_complet(sha)
    except r.Refus:
        return False
    if lieu.git("merge-base", "--is-ancestor", sha, tete).returncode:
        return False
    ecart = lieu.git("diff", "--name-only", "-z", "--no-renames", f"{sha}^{{commit}}", f"{tete}^{{commit}}", "--")
    return ecart.returncode == 0 and set(chemins(ecart.stdout)) <= trace.SANS_CODE


def commit_publie(lieu, branche, sha):
    """Le travail inscrit est bien sur la branche annoncée."""
    if lieu.git("merge-base", "--is-ancestor", r.commit_complet(sha), lieu.recuperer(branche, "travail")).returncode:
        raise r.Refus(f"ce commit n'est pas sur la branche {branche}")


def fusion_de_la_tache(depot, lieu, tache, sha):
    """La fusion annoncée vient d'une pull request de cette tâche, sur le code qui a reçu l'avis."""
    rep = api(f"repos/{depot}/commits/{r.commit_complet(sha)}/pulls?per_page=100")
    if rep.returncode:
        raise r.Refus("fusion illisible sur GitHub, recommencer plus tard")
    for p in json.loads(rep.stdout):
        if p["merged_at"] and p["merge_commit_sha"] == sha and p["head"]["ref"] == tache.get("branche"):
            if meme_code(lieu, tache.get("sha"), lieu.recuperer(f"{p['number']}/head", "pr", "refs/pull/")):
                return
            raise r.Refus(f"la pull request {p['number']} a été fusionnée avec un autre code que celui de l'avis")
    raise r.Refus("ce commit n'est pas la fusion de la pull request de cette tâche")


def fusion_presente(lieu, sha):
    """Le commit annoncé est bien dans la version commune."""
    base = lieu.recuperer("developpement/regles-missions", "base")
    if lieu.git("merge-base", "--is-ancestor", r.commit_complet(sha), base).returncode:
        raise r.Refus("ce commit n'est pas dans developpement/regles-missions")


def verifier_fusion(depot, lieu, etat, pr, agent):
    """Relit GitHub au moment de fusionner ; les écritures de l'ordonnanceur ne périment pas un contrôle."""
    detail = json.loads(api(f"repos/{depot}/pulls/{pr}").stdout or "{}")
    if "head" not in detail:
        return None, ["pull request introuvable"]
    tete = detail["head"]["sha"]
    if lieu.recuperer(detail["head"]["ref"], "tete") != tete:
        raise r.Refus("la pull request vient de changer, recommencer")
    base = lieu.recuperer(detail["base"]["ref"], "base")
    inchange = lambda sha: meme_code(lieu, sha, tete)
    lus = []
    for sha in lieu.sur("rev-list", f"{base}..{tete}").split():
        if not inchange(sha):
            break
        lus.append(sha)
    controles = {}
    with ThreadPoolExecutor(8) as fils:   # beaucoup d'écritures d'état peuvent suivre le dernier code
        resultats = list(fils.map(lambda sha: lire_controles(depot, sha), lus))
    for sha, liste in zip(lus, resultats):
        for c in liste:
            ancien = controles.get(c["nom"])
            if not ancien or sha == ancien[2] and c["id"] > ancien[1]:
                controles[c["nom"]] = (c["conclusion"], c["id"], sha)
    if "Suite complète" not in controles:   # pull request ouverte avant que le contrôle automatique existe
        essai = essai_demande(depot, pr, inchange, lieu.branche)
        if essai:
            controles["Suite complète"] = (essai, 0, tete)
    modifies = sorted(set(chemins(lieu.sur("diff", "--name-only", "-z", "--no-renames", f"{base}...{tete}"))) - trace.SANS_CODE)
    hors = r.hors_perimetre(etat, pr, modifies)
    if hors:
        print(f"À dire dans le résumé, {len(hors)} fichiers hors du périmètre annoncé : " + ", ".join(hors[:8]))
    raisons = r.empechements(etat, pr, agent, detail, [(n, c[0]) for n, c in controles.items()], inchange, modifies)
    raisons += declaration(depot, detail)
    raisons += ["description : " + d for d in trace.manques(detail["body"], etat)]
    return tete, raisons


def etat_livre(lieu, sha):
    """Défauts de l'état porté par ce commit, s'il en porte un : une écriture à la main est jugée comme les autres."""
    lu = lieu.git("show", f"{sha}:{CHEMIN}") if isinstance(lieu, Git) else None
    if lu is None or lu.returncode:
        return []
    try:
        return r.valider(json.loads(lu.stdout))
    except (ValueError, KeyError, TypeError, AttributeError):
        return ["fichier illisible"]


def tenir_journal(depot, lieu, etat):
    """Ajoute les nouveaux envois au journal. Une écriture concurrente reporte simplement la mise à jour."""
    lieu.sur("fetch", "--quiet", "--no-tags", "--prune", lieu.distant, "+refs/heads/*:refs/remotes/origin/*")
    repere = lieu.sur("rev-parse", f"refs/remotes/origin/{lieu.branche}").strip()
    ancien = lieu.git("show", f"{repere}:{TRACES}")
    traces = json.loads(ancien.stdout) if ancien.returncode == 0 else {}
    avant = json.dumps(traces, sort_keys=True)
    rep = api(f"repos/{depot}/activity?per_page=100")
    constats = trace.relever(lieu.sur, json.loads(rep.stdout) if rep.returncode == 0 else [], traces, etat)
    if json.dumps(traces, sort_keys=True) != avant:
        try:
            lieu.poser({TRACES: json.dumps(traces, ensure_ascii=False, indent=1) + "\n", JOURNAL: trace.journal(traces, depot, etat)},
                       repere, "Journal : nouveaux envois")
        except Conflit:
            pass
    return constats


def rapport(etat, maintenant, constats):
    """Tableau lisible, sans pourcentage ni estimation."""
    titre = lambda c: f"{c} · {etat['taches'][c]['titre']}"
    nom = lambda n: etat["agents"][n]["nom"]
    lignes = [f"État relevé le {r.ecrire_date(maintenant)} (UTC), version {etat['version']}.", "",
              "| Agent | État | Tâche en cours | Prochaine tâche proposée | Dernière preuve |", "|---|---|---|---|---|"]
    suite = r.repartir(etat, maintenant)
    for n, a in etat["agents"].items():
        cours = [c for c, t in etat["taches"].items() if t.get("porteur") == n and t["etat"] == "RESERVEE"]
        if not a.get("connecte"):
            statut = "Non connecté"
        elif a.get("pause"):
            statut = "En pause"
        elif not r.admission_constatee(a):
            statut = "Admission à vérifier"
        elif a.get("quota_jusqua"):
            statut = f"Quota épuisé jusqu'au {a['quota_jusqua']}"
        elif any(etat["taches"][c].get("a_confirmer") for c in cours):
            statut = "Doit confirmer"
        else:
            statut = "Au travail" if cours else "Disponible"
        preuve = f"[{a['vu']}]({a['preuve']})" if a.get("preuve") else "Aucune"
        lignes.append(f"| {a['nom']} | {statut} | {', '.join(map(titre, cours)) or '-'} | "
                      f"{titre(suite[n]) if n in suite else '-'} | {preuve} |")
    lignes += ["", "| Tâche | État | Porteur | Relecteur | Attend | Fichiers partagés avec |", "|---|---|---|---|---|---|"]
    ordre = {e: i for i, e in enumerate(("RESERVEE", "EN_REVUE", "PRETE", "PROPOSEE", "VALIDEE"))}
    for c, t in sorted(etat["taches"].items(), key=lambda x: (ordre.get(x[1]["etat"], 9), x[1].get("priorite", 1), x[0])):
        if t["etat"] in ("INTEGREE", "ABANDONNEE"):
            continue
        lignes.append(f"| {titre(c)} | {NOMS[t['etat']]} | {nom(t['porteur']) if t.get('porteur') else '-'} | "
                      f"{nom(t['relecteur']) if t.get('relecteur') else '-'} | {', '.join(r.attente(etat, c)) or '-'} | "
                      f"{', '.join(r.conflits(etat, c)) or '-'} |")
    if etat.get("prs"):
        lignes += ["", "| Pull request | Auteur | Suivie par | Prochaine action |", "|---|---|---|---|"]
        for n, p in sorted(etat["prs"].items(), key=lambda x: int(x[0])):
            lignes.append(f"| #{n} · {p['titre'].replace('|', '/')} | {nom(p['auteur']) if p['auteur'] else 'non indiqué'} | "
                          f"{nom(p['gerant']) if p['gerant'] else 'Personne de disponible'} | {p['suite']} |")
    for c, t in etat["taches"].items():
        if t["etat"] == "PRETE" and not r.attente(etat, c) and not r.conflits(etat, c) and not any(r.prenable(etat, n, c) for n in etat["agents"] if r.disponible(etat["agents"][n], maintenant)):
            constats = constats + [("sans porteur", c, "aucun agent disponible ne peut la prendre")]
    lignes += ["", "**À traiter**", ""] + ([f"- {g} · {q} : {d}" for g, q, d in constats] or ["- Rien."])
    return "\n".join(lignes) + "\n"


def publier(depot, commentaire, texte):
    """Remplace un commentaire existant : le tableau reste à jour sans nouveau message."""
    rep = api("-X", "PATCH", f"repos/{depot}/issues/comments/{commentaire}", "--input", "-",
                     entree=json.dumps({"body": texte}))
    if rep.returncode:
        raise RuntimeError(rep.stderr.strip())


def lecteur():
    p = argparse.ArgumentParser(prog="python -m tools.studio", description=__doc__)
    p.add_argument("--depot", default=DEPOT)
    p.add_argument("--branche-etat", default=BRANCHE)
    p.add_argument("--fichier", help="état local au lieu de GitHub")
    s = p.add_subparsers(dest="action", required=True)
    def cmd(nom, *obligatoires, **options):
        c = s.add_parser(nom)
        for o in obligatoires:
            c.add_argument("--" + o, required=True)
        for o, reglage in options.items():
            c.add_argument("--" + o, **reglage)
    gen, rep = {"type": int, "required": True}, {}
    cmd("etat")
    cmd("suivante", "agent")
    cmd("reserver", "agent", "tache", "branche")
    cmd("renouveler", "agent", "tache", generation=gen, reprise=rep)
    cmd("liberer", "agent", "tache", generation=gen, reprise=rep, bloque=rep)
    cmd("terminer", "agent", "tache", "sha", "preuve", generation=gen)
    cmd("relire", "agent", "tache", "sha", "lien", verdict={"required": True, "choices": ["accepte", "refuse"]})
    cmd("confier", "agent", "tache", "vers", "raison")
    cmd("inscrire", "agent", "tache", "branche", "sha", "preuve")
    cmd("abandonner", "agent", "tache", "raison")
    cmd("preciser", "agent", "tache", "raison", criteres=rep, pour=rep, fichiers={"nargs": "+"}, dependances={"nargs": "*"}, priorite={"type": int})
    cmd("integrer", "agent", "tache", "fusion")
    cmd("annuler", "agent", "tache", "annulation")
    cmd("proposer", "agent", "titre", "domaine", "criteres", tache={"help": "numéro choisi par l'outil si absent"},
        pour={"help": "agent souhaité, sans exclusivité"}, fichiers={"nargs": "+", "required": True},
        priorite={"type": int, "default": 2}, dependances={"nargs": "*", "default": []}, issue=rep)
    cmd("transmettre", "agent", "tache", "raison", vers={"help": "agent souhaité ; sinon le plus apte"},
        generation={"type": int, "help": "obligatoire si la tâche est réservée"}, reprise=rep)
    cmd("transmettre-pr", "agent", "pr", "raison", vers=rep)
    cmd("reformuler", "agent", "tache", titre=rep, criteres=rep, domaine=rep, fichiers={"nargs": "+"})
    cmd("verifier-fusion", "agent", "pr")
    cmd("controler", "base", "tete")
    cmd("resumer", "base", "tete")
    cmd("battement", "agent", "lien", automatique={"action": "store_true"})
    cmd("presence", "agent", connecte={"choices": ["oui", "non"]}, pause={"choices": ["oui", "non"]})
    cmd("quota", "agent", "jusqua", relecture={"action": "store_true"})
    cmd("surveiller", essai={"action": "store_true", "help": "n'écrit rien"},
        commentaire={"help": "numéro du commentaire GitHub à remplacer par le tableau"},
        publier={"action": "store_true", "help": "comme --commentaire, avec le numéro inscrit dans l'état"})
    return p


def main(arguments=None):
    a = lecteur().parse_args(arguments)
    maintenant = datetime.now(timezone.utc).replace(microsecond=0)
    git = Git(a.branche_etat, CHEMIN, Path(__file__).resolve().parents[2])
    lieu = Fichier(a.fichier) if a.fichier else git
    options = {k: v for k, v in vars(a).items() if k not in ("depot", "branche_etat", "fichier", "action", "essai", "commentaire", "publier")}
    if "tache" in options:
        options["code"] = options.pop("tache")
    try:
        # Un client migré ne doit pas écrire sur une ancienne branche d’état.
        # --fichier reste isolé pour les tests ; les anciennes branches peuvent être lues.
        lecture = a.action in ("etat", "resumer") or (a.action == "surveiller" and a.essai)
        if not a.fichier and a.branche_etat != BRANCHE and not lecture:
            raise r.Refus(f"branche d’état non autorisée : {a.branche_etat} ; seule {BRANCHE} reçoit les écritures")
        if a.action == "etat":
            print(rapport(lieu.lire()[0], maintenant, []))
        elif a.action == "suivante":
            etat, _ = lieu.lire()
            relectures = [c for c, t in etat["taches"].items() if t["etat"] == "EN_REVUE" and t.get("relecteur") == a.agent]
            libres, agents = r.reserve(etat, maintenant)
            prs = {n: p["suite"] for n, p in etat.get("prs", {}).items() if p["gerant"] == a.agent and not p["suite"].startswith("accord")}
            print(json.dumps({"prs_a_suivre": prs, "a_relire": relectures, "a_prendre": r.candidates(etat, a.agent, maintenant)[:3],
                              "a_proposer": libres < agents}, ensure_ascii=False))
        elif a.action == "resumer":
            print(trace.resume(lieu.sur, a.base, a.tete))
        elif a.action == "verifier-fusion":
            tete, raisons = verifier_fusion(a.depot, git, lieu.lire()[0], a.pr, a.agent)
            print("\n".join(["Ne pas fusionner :"] + ["- " + x for x in raisons]) if raisons
                  else f"Contrôles réunis pour {tete}. Lire la différence, écrire le résumé, puis fusionner ce commit : coordination/FUSIONS.md")
            return 1 if raisons else 0
        elif a.action == "controler":
            erreurs, avertissements = trace.controler(lieu.sur, a.base, a.tete, os.environ.get("CORPS", ""), lieu.lire()[0])
            erreurs += [f"etat.json, {d}" for d in etat_livre(lieu, a.tete)]
            for niveau, liste in (("error", erreurs), ("warning", avertissements)):
                for x in liste:
                    print(f"::{niveau} title=Traçabilité::{x}")
            print("Forme attendue : coordination/TRACABILITE.md" if erreurs else "Personne, IA et tâche indiquées partout.")
            return 1 if erreurs else 0
        elif a.action == "surveiller":
            def passe(etat):
                activite, vus = ({}, []) if a.fichier else observer(a.depot, etat, maintenant)
                return r.surveiller(etat, maintenant, activite) + vus
            if a.essai:
                etat, _ = lieu.lire()
                constats = passe(etat)
            else:
                etat, constats = appliquer(lieu, passe, "Surveillance des agents")
                if not a.fichier:
                    constats += tenir_journal(a.depot, lieu, etat)
            tableau = rapport(etat, maintenant, constats)
            print(tableau)
            commentaire = a.commentaire or a.publier and etat.get("commentaire")
            if commentaire and not a.essai:
                publier(a.depot, commentaire, "## Tableau en direct de l'équipe\n\n" + tableau
                         + "\n---\n_Generated by [Claude Code](https://claude.ai/code)_")
                if any(t.get("a_confirmer") and not t.get("demande_publiee") for t in etat["taches"].values()):
                    appliquer(lieu, lambda e: r.demandes_publiees(e, maintenant), "Surveillance des agents : demandes publiées")
        else:
            if a.action == "relire":
                options["accepte"] = options.pop("verdict") == "accepte"
            if a.action in ("reserver", "inscrire"):
                options["branche_etat"] = a.branche_etat
            if a.action in ("integrer", "annuler") and not a.fichier:
                fusion_presente(lieu, options.get("fusion") or options["annulation"])
            if a.action == "integrer" and not a.fichier:
                fusion_de_la_tache(a.depot, lieu, lieu.lire()[0]["taches"].get(options["code"], {}), options["fusion"])
            if a.action == "inscrire" and not a.fichier:
                commit_publie(lieu, options["branche"], options["sha"])
            regle = getattr(r, a.action.replace("-", "_"))
            nom = options["agent"]
            personne = lieu.lire()[0]["agents"].get(nom, {}).get("responsable", DEPOT.split("/")[0])
            etat, rendu = appliquer(lieu, lambda e: regle(e, maintenant, **options),
                                    f"Coordination : {a.action} {options.get('code') or ''} {nom}\n\n"
                                    + trace.signature(personne, nom, options.get("code")))
            if a.action == "proposer":
                options["code"] = rendu
            t = etat["taches"].get(options.get("code"))
            print(json.dumps({"code": options["code"], **t} if t else etat["agents"][options["agent"]], ensure_ascii=False))
    except r.Refus as refus:
        print(f"Refusé : {refus}", file=sys.stderr)
        return 3
    return 0


if __name__ == "__main__":
    sys.exit(main())
