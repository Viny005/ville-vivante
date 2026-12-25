"""Règles de l'ordonnanceur : fonctions pures sur l'état, sans réseau ni horloge.

Toute écriture passe par stockage.py, qui rejoue la règle si l'état a changé entre-temps.
"""
from __future__ import annotations

import copy
import posixpath
from datetime import datetime, timedelta, timezone

ETATS = ("PROPOSEE", "PRETE", "RESERVEE", "BLOQUEE", "EN_REVUE", "VALIDEE", "INTEGREE", "ABANDONNEE")
ACTIFS = ("RESERVEE", "BLOQUEE", "EN_REVUE")
FAITS = ("VALIDEE", "INTEGREE")
BAIL = timedelta(minutes=90)
GRACE = timedelta(minutes=60)
PROPOSITIONS_MAX = 20  # tâches libres et sans attente proposées par un même agent
REPRISES_MAX = 2       # reformulations d'une tâche que tout le monde a transmise


class Refus(ValueError):
    """La règle interdit l'opération ; l'état reste inchangé."""


def lire_date(texte):
    return datetime.fromisoformat(texte.replace("Z", "+00:00")) if texte else None


def ecrire_date(date):
    return date.astimezone(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")


def _agent(etat, nom):
    if nom not in etat["agents"]:
        raise Refus(f"agent inconnu : {nom}")
    return etat["agents"][nom]


def _tache(etat, code):
    if code not in etat["taches"]:
        raise Refus(f"tâche inconnue : {code}")
    return etat["taches"][code]


def _porteur(tache, code, agent, generation):
    if tache.get("porteur") != agent:
        raise Refus(f"{code} appartient à {tache.get('porteur') or 'personne'}")
    if tache.get("generation") != generation:
        raise Refus(f"{code} : réservation dépassée, relire l'état avant d'écrire")


# --- Conflits de fichiers -------------------------------------------------

def chevauchent(a, b):
    """Deux périmètres se gênent si l'un contient l'autre. `*` final : préfixe libre. `.` : tout le dépôt."""
    def forme(chemin):
        chemin = posixpath.normpath("/" + chemin.strip()).lstrip("/")
        return (chemin.split("*", 1)[0], True) if "*" in chemin or not chemin else (chemin, False)
    (pa, ja), (pb, jb) = forme(a), forme(b)
    if ja and jb:
        return pa.startswith(pb) or pb.startswith(pa)
    if ja:
        return pb.startswith(pa) or pa.startswith(pb + "/")
    if jb:
        return pa.startswith(pb) or pb.startswith(pa + "/")
    return pa == pb or pa.startswith(pb + "/") or pb.startswith(pa + "/")


def conflits(etat, code):
    voulus = _tache(etat, code).get("fichiers", [])
    return sorted(
        autre for autre, t in etat["taches"].items()
        if autre != code and t["etat"] in ACTIFS
        and any(chevauchent(x, y) for x in voulus for y in t.get("fichiers", [])))


# --- Choix ----------------------------------------------------------------

def disponible(agent, maintenant):
    fin = lire_date(agent.get("quota_jusqua"))
    return agent.get("connecte", False) and not agent.get("pause") and not (fin and fin > maintenant)


def peut_relire(agent, maintenant):
    """Certains agents ont un quota de relecture séparé de leur quota de travail."""
    fin = lire_date(agent.get("relecture_jusqua"))
    return bool(agent.get("relit")) and disponible(agent, maintenant) and not (fin and fin > maintenant)


def peut_suivre(agent, maintenant):
    """Suivre une pull request mène à la fusionner : il faut un accès à GitHub (`fusionne`)."""
    return agent.get("fusionne", True) and peut_relire(agent, maintenant)


def charge(etat, nom):
    return sum(t.get("porteur") == nom and t["etat"] == "RESERVEE" for t in etat["taches"].values())


def attente(etat, code):
    """Dépendances pas encore validées."""
    return [d for d in _tache(etat, code).get("dependances", [])
            if etat["taches"].get(d, {}).get("etat") not in FAITS]


def debloque(etat, code):
    """Nombre de tâches que celle-ci débloque, directement ou non."""
    vus, pile = set(), [code]
    while pile:
        courant = pile.pop()
        for autre, t in etat["taches"].items():
            if courant in t.get("dependances", []) and autre not in vus and t["etat"] not in FAITS:
                vus.add(autre)
                pile.append(autre)
    vus.discard(code)
    return len(vus)


def aptitude(etat, nom, domaine):
    """Compétence déclarée (0 à 3), corrigée par les résultats relus dans ce domaine."""
    bilan = _agent(etat, nom).get("resultats", {}).get(domaine, {})
    ok, ko = bilan.get("valides", 0), bilan.get("refuses", 0)
    return etat["agents"][nom].get("competences", {}).get(domaine, 0) + (ok - ko) / (ok + ko + 2)


def interdits(etat, nom, code):
    """Fichiers de la tâche que cet agent n'a pas le droit de modifier."""
    return [f for f in _tache(etat, code).get("fichiers", [])
            if any(chevauchent(f, x) for x in _agent(etat, nom).get("interdits", []))]


def prenable(etat, nom, code):
    t = _tache(etat, code)
    return (t["etat"] == "PRETE" and nom not in t.get("ecartes", [])
            and etat["agents"][nom].get("competences", {}).get(t["domaine"], 0) > 0
            and not interdits(etat, nom, code) and not attente(etat, code) and not conflits(etat, code))


def rang(etat, nom, code):
    """Plus petit = plus utile : priorité, tâches débloquées, destinataire souhaité, aptitude."""
    t = _tache(etat, code)
    souhait = 1 if not t.get("pour") else 0 if t["pour"] == nom else 2
    return (t.get("priorite", 1), -debloque(etat, code), souhait, -aptitude(etat, nom, t["domaine"]), code, nom)


def candidates(etat, nom, maintenant):
    """Tâches que cet agent peut prendre maintenant, la plus utile d'abord."""
    agent = _agent(etat, nom)
    if not disponible(agent, maintenant) or charge(etat, nom) >= agent.get("simultanees", 1):
        return []
    return sorted((c for c in etat["taches"] if prenable(etat, nom, c)), key=lambda c: rang(etat, nom, c))


def reserve(etat, maintenant):
    """Tâches que quelqu'un peut prendre, et agents disponibles. Moins de tâches que d'agents : il faut proposer."""
    agents = [n for n, a in etat["agents"].items() if disponible(a, maintenant)]
    return sum(any(prenable(etat, n, c) for n in agents) for c in etat["taches"]), len(agents)


def repartir(etat, maintenant):
    """Une proposition par agent libre. Chaque tâche va au plus apte, sans conflit entre elles."""
    essai, propositions = copy.deepcopy(etat), {}
    while True:
        choix = []
        for nom in essai["agents"]:
            if nom in propositions:
                continue
            choix += [rang(essai, nom, c) for c in candidates(essai, nom, maintenant)]
        if not choix:
            return propositions
        *_, code, nom = min(choix)
        propositions[nom] = code
        essai["taches"][code].update(etat="RESERVEE", porteur=nom)


def contributeurs(tache):
    """Tous ceux qui ont porté la tâche, même s'ils l'ont transmise : aucun ne relit ce travail."""
    return {*tache.get("contributeurs", []), tache.get("porteur"), tache.get("dernier_porteur")} - {None}


def choisir_relecteur(etat, code, maintenant):
    """Jamais un contributeur ; de préférence une autre famille de modèles et un agent déjà vu à l'œuvre."""
    t = _tache(etat, code)
    porteur = t["porteur"]
    famille = lambda n: etat["agents"][n].get("famille", n)
    en_cours = lambda n: sum(x.get("relecteur") == n and x["etat"] == "EN_REVUE" for x in etat["taches"].values())
    noms = [n for n, a in etat["agents"].items() if n not in contributeurs(t) and peut_relire(a, maintenant)]
    return min(noms, key=lambda n: (famille(n) == famille(porteur), not etat["agents"][n].get("vu"), en_cours(n), -aptitude(etat, n, t["domaine"]), n),
               default=None)


# --- Opérations -----------------------------------------------------------

def proposer(etat, maintenant, agent, titre, domaine, fichiers, criteres, code=None, priorite=2, dependances=(), issue=None, pour=None):
    """Ajoute une tâche que tout agent apte peut prendre. `pour` : agent souhaité, sans exclusivité."""
    _agent(etat, agent)
    if code in etat["taches"]:
        raise Refus(f"{code} existe déjà")
    if not titre.strip() or not criteres.strip() or not fichiers or not all(f.strip() for f in fichiers):
        raise Refus("titre, critère de fin et fichiers sont obligatoires")
    if priorite not in (0, 1, 2):
        raise Refus("priorité : 0, 1 ou 2")
    domaines = sorted({d for a in etat["agents"].values() for d in a.get("competences", {})})
    if domaine not in domaines:
        raise Refus("domaine inconnu, choisir parmi : " + ", ".join(domaines))
    if pour is not None:
        _agent(etat, pour)
    inconnues = [d for d in dependances if d not in etat["taches"]]
    if inconnues:
        raise Refus("dépendances inconnues : " + ", ".join(inconnues))
    forme = lambda texte: " ".join(texte.casefold().split())
    for autre, t in etat["taches"].items():
        if forme(t["titre"]) == forme(titre):
            raise Refus(f"déjà proposée : {autre}")
    if sum(t.get("propose_par") == agent and t["etat"] == "PRETE" and not attente(etat, c) for c, t in etat["taches"].items()) >= PROPOSITIONS_MAX:
        raise Refus(f"{PROPOSITIONS_MAX} propositions de {agent} attendent déjà un porteur")
    if code is None:
        code = "T-%d" % (max([99] + [int(c[2:]) for c in etat["taches"] if c[2:].isdigit()]) + 1)
    etat["taches"][code] = dict(titre=titre, domaine=domaine, priorite=priorite, etat="PRETE",
                               fichiers=list(fichiers), dependances=list(dependances), criteres=criteres,
                               issue=issue, propose_par=agent, generation=0)
    if pour:
        etat["taches"][code]["pour"] = pour
    return code


def importer(etat, maintenant, agent, propositions):
    """Propositions écrites dans un fichier par un agent qui ne lance pas l'outil. Déjà connues : ignorées."""
    ajoutees, refusees = [], []
    for p in propositions if isinstance(propositions, list) else []:
        try:
            if "transmettre" in p:
                t = _tache(etat, p["transmettre"])
                if t["etat"] == "PRETE" and not any(x["de"] == agent for x in t.get("transferts", [])):
                    transmettre(etat, maintenant, agent, p["transmettre"], p["raison"], p.get("vers"))
                continue
            champs = {k: p[k] for k in ("titre", "domaine", "fichiers", "criteres")}
            if not isinstance(champs["fichiers"], list):
                raise Refus("`fichiers` doit être une liste")
            if any(t["titre"] == champs["titre"] and t.get("propose_par") == agent for t in etat["taches"].values()):
                continue
            ajoutees.append(proposer(etat, maintenant, agent, **champs, priorite=max(1, p.get("priorite", 2)),
                                     dependances=p.get("dependances", []), pour=p.get("pour")))
        except Refus as refus:
            refusees.append(str(refus))
        except (KeyError, TypeError, AttributeError):
            refusees.append("proposition incomplète ou mal formée")
    return ajoutees, refusees


def reserver(etat, maintenant, agent, code, branche):
    a, t = _agent(etat, agent), _tache(etat, code)
    if not disponible(a, maintenant):
        raise Refus(f"{agent} n'est pas disponible")
    if t["etat"] != "PRETE":
        raise Refus(f"{code} n'est pas libre ({t['etat']}, {t.get('porteur') or 'sans porteur'})")
    if agent in t.get("ecartes", []):
        raise Refus(f"{agent} a déjà transmis {code} ou signalé un blocage, un autre agent doit la prendre")
    if interdits(etat, agent, code):
        raise Refus(f"{agent} ne peut pas modifier : " + ", ".join(interdits(etat, agent, code)))
    if charge(etat, agent) >= a.get("simultanees", 1):
        raise Refus(f"{agent} a déjà atteint son nombre de tâches")
    if attente(etat, code):
        raise Refus(f"{code} attend : " + ", ".join(attente(etat, code)))
    if conflits(etat, code):
        raise Refus(f"{code} touche les fichiers de : " + ", ".join(conflits(etat, code)))
    if not branche or branche in ("main", "developpement/regles-missions"):
        raise Refus("une branche dédiée est obligatoire")
    t["contributeurs"] = sorted(contributeurs(t) | {agent})
    t.update(etat="RESERVEE", porteur=agent, branche=branche, generation=t.get("generation", 0) + 1,
             expire=ecrire_date(maintenant + BAIL), vu=ecrire_date(maintenant))
    t.pop("a_confirmer", None)
    t.pop("demande_publiee", None)


def renouveler(etat, maintenant, agent, code, generation, reprise=None):
    t = _tache(etat, code)
    _porteur(t, code, agent, generation)
    if t["etat"] != "RESERVEE":
        raise Refus(f"{code} n'est pas en cours")
    t.update(expire=ecrire_date(maintenant + BAIL), vu=ecrire_date(maintenant))
    t.pop("a_confirmer", None)
    t.pop("demande_publiee", None)
    if reprise:
        t["reprise"] = reprise


def liberer(etat, maintenant, agent, code, generation, reprise=None, bloque=None):
    """Rend la tâche. Avec `bloque`, un autre agent devra la prendre."""
    t = _tache(etat, code)
    _porteur(t, code, agent, generation)
    if t["etat"] not in ("RESERVEE", "BLOQUEE"):
        raise Refus(f"{code} ne peut pas être libérée ({t['etat']})")
    if bloque:
        t["ecartes"] = sorted(set(t.get("ecartes", [])) | {agent})
        t["blocage"] = bloque
    _rendre(t, reprise)


def _aptes(etat, code):
    """Agents connectés qui peuvent encore recevoir la tâche. Un quota épuisé est passager, il n'exclut pas."""
    t = _tache(etat, code)
    noms = [n for n, a in etat["agents"].items()
            if a.get("connecte") and not a.get("pause") and n not in t.get("ecartes", [])
            and a.get("competences", {}).get(t["domaine"], 0) > 0 and not interdits(etat, n, code)]
    return sorted(noms, key=lambda n: (charge(etat, n), -aptitude(etat, n, t["domaine"]), n))


def transmettre(etat, maintenant, agent, code, raison, vers=None, generation=None, reprise=None):
    """Passe la tâche à un agent mieux placé. Celui qui transmet ne la reçoit plus : elle ne tourne pas en rond."""
    _agent(etat, agent)
    t = _tache(etat, code)
    if not raison or not raison.strip():
        raise Refus("la raison est obligatoire")
    if agent in t.get("ecartes", []):
        raise Refus(f"{agent} a déjà transmis {code}")
    if t["etat"] == "RESERVEE":
        _porteur(t, code, agent, generation)
    elif t["etat"] != "PRETE":
        raise Refus(f"{code} ne peut pas être transmise ({t['etat']})")
    aptes = [n for n in _aptes(etat, code) if n != agent]
    if vers is not None and vers not in aptes:
        raise Refus(f"{vers} ne peut pas la recevoir, choisir parmi : " + (", ".join(aptes) or "personne"))
    if t["etat"] == "RESERVEE":
        _rendre(t, reprise)
    vers = vers or (aptes[0] if aptes else None)
    t["ecartes"] = sorted(set(t.get("ecartes", [])) | {agent})
    t.setdefault("transferts", []).append(dict(de=agent, vers=vers, raison=raison.strip(), le=ecrire_date(maintenant)))
    t.pop("pour", None)
    if vers:
        t["pour"] = vers
    else:
        t["etat"] = "PROPOSEE"


def reformuler(etat, maintenant, agent, code, titre=None, criteres=None, fichiers=None, domaine=None):
    """Rouvre une tâche dont personne ne veut, après l'avoir précisée ou réduite."""
    _agent(etat, agent)
    t = _tache(etat, code)
    if t["etat"] != "PROPOSEE":
        raise Refus(f"{code} n'est pas à reformuler ({t['etat']})")
    if t.get("reformulations", 0) >= REPRISES_MAX:
        raise Refus(f"{code} a déjà été reformulée {REPRISES_MAX} fois : Merveil décide de la garder ou non")
    if domaine and not any(domaine in a.get("competences", {}) for a in etat["agents"].values()):
        raise Refus(f"domaine inconnu : {domaine}")
    champs = {k: v for k, v in dict(titre=titre, criteres=criteres, fichiers=fichiers, domaine=domaine).items() if v}
    if all(t.get(k) == v for k, v in champs.items()):
        raise Refus("rien n'a changé : préciser le titre, le critère, les fichiers ou le domaine")
    t.update(champs, etat="PRETE", reformulations=t.get("reformulations", 0) + 1)
    t.pop("ecartes", None)


def _rendre(t, reprise=None):
    if reprise:
        t["reprise"] = reprise
    t["dernier_porteur"] = t.get("porteur")
    t["generation"] = t.get("generation", 0) + 1
    t["etat"] = "PRETE"
    for cle in ("porteur", "expire", "a_confirmer", "demande_publiee", "relecteur"):
        t.pop(cle, None)


def terminer(etat, maintenant, agent, code, sha, preuve, generation):
    t = _tache(etat, code)
    _porteur(t, code, agent, generation)
    if t["etat"] not in ("RESERVEE", "EN_REVUE"):   # un nouveau commit relance la relecture
        raise Refus(f"{code} n'est pas en cours")
    if not sha or not preuve:
        raise Refus("commit et preuve sont obligatoires")
    t.update(etat="EN_REVUE", sha=sha, preuve=preuve, vu=ecrire_date(maintenant),
             relecteur=choisir_relecteur(etat, code, maintenant))
    t.pop("expire", None)
    t.pop("a_confirmer", None)
    t.pop("demande_publiee", None)


def relire(etat, maintenant, agent, code, sha, accepte, lien):
    """Verdict d'un autre agent, attaché au commit exact."""
    t = _tache(etat, code)
    a = _agent(etat, agent)
    if t["etat"] != "EN_REVUE":
        raise Refus(f"{code} n'est pas en relecture")
    if agent in contributeurs(t):
        raise Refus("un agent ne valide pas son propre travail, même après l'avoir transmis")
    if sha != t.get("sha"):
        raise Refus(f"le verdict porte sur {sha[:7]}, le commit à relire est {t.get('sha', '')[:7]}")
    bilan = etat["agents"][t["porteur"]].setdefault("resultats", {}).setdefault(t["domaine"], {"valides": 0, "refuses": 0})
    t["revue"] = {"par": agent, "sha": sha, "accepte": accepte, "lien": lien}
    if accepte:
        bilan["valides"] += 1
        t["etat"] = "VALIDEE"
        t["relecteur"] = agent
    else:
        bilan["refuses"] += 1
        t.update(etat="RESERVEE", expire=ecrire_date(maintenant + BAIL), vu=ecrire_date(maintenant))
    a["vu"] = ecrire_date(maintenant)


# --- Pull requests --------------------------------------------------------

def _auteurs(etat, pr):
    """Auteur de la pull request et contributeurs de sa tâche."""
    return contributeurs(etat["taches"].get(pr.get("tache"), {})) | {pr["auteur"]}


def choisir_gerant(etat, pr, maintenant):
    """L'agent le plus adapté pour suivre une pull request : jamais un contributeur, capable de relire, peu chargé."""
    famille = lambda n: etat["agents"].get(n, {}).get("famille", n)
    def note(n):
        charge_pr = sum(p.get("gerant") == n for p in etat["prs"].values() if p is not pr)
        return aptitude(etat, n, pr["domaine"]) - 0.5 * charge_pr - (0.5 if famille(n) == famille(pr["auteur"]) else 0)
    exclus = _auteurs(etat, pr) | set(pr["ecartes"])
    noms = [n for n, a in etat["agents"].items()
            if n not in exclus and peut_suivre(a, maintenant)
            and a.get("competences", {}).get(pr["domaine"], 0) > 0]
    return min(noms, key=lambda n: (-note(n), n), default=None)


def suivre_prs(etat, maintenant, vues):
    """Met à jour les pull requests ouvertes. `vues` : relevé GitHub (numero, titre, branche, sha, auteur, tache, conflit, echec)."""
    connues, constats = etat.setdefault("prs", {}), []
    for numero in set(connues) - {str(v["numero"]) for v in vues}:
        del connues[numero]
    for v in sorted(vues, key=lambda v: v["numero"]):
        code = next((c for c, t in etat["taches"].items() if t.get("branche") == v["branche"] and t["etat"] in ACTIFS + ("VALIDEE",)), v.get("tache"))
        t = etat["taches"].get(code, {})
        pr = connues.setdefault(str(v["numero"]), {"ecartes": [], "transferts": []})
        pr.update(titre=v["titre"], branche=v["branche"], sha=v["sha"], tache=code if t else None,
                  auteur=v.get("auteur") or pr.get("auteur") or t.get("porteur"), domaine=t.get("domaine", "coordination"))
        gerant = etat["agents"].get(pr.get("gerant"))
        if not gerant or pr["gerant"] in _auteurs(etat, pr) or not peut_suivre(gerant, maintenant):
            pr["gerant"] = choisir_gerant(etat, pr, maintenant)
            constats.append(("pull request", f"PR {v['numero']}", f"suivie par {pr['gerant'] or 'personne de disponible'}"))
        relecteur = etat["agents"].get(t.get("relecteur"))
        if t.get("etat") == "EN_REVUE" and pr["gerant"] and not (
                relecteur and t["relecteur"] not in _auteurs(etat, pr) and peut_relire(relecteur, maintenant)):
            t["relecteur"] = pr["gerant"]
        revue = t.get("revue", {})
        a_jour = revue.get("sha") == v["sha"]
        pr["suite"] = ("résoudre le conflit" if v.get("conflit") else "corriger le contrôle en échec" if v.get("echec")
                       else "fusionner selon FUSIONS.md" if a_jour and revue.get("accepte")
                       else "corriger les remarques" if a_jour else "relire le dernier commit")
    return constats


def empechements(etat, pr, agent, detail, controles, inchange):
    """Raisons de ne pas fusionner. `inchange(sha)` : le code n'a pas bougé depuis ce commit."""
    p = etat.get("prs", {}).get(str(pr))
    if not p:
        return ["pull request inconnue de la surveillance"]
    t = etat["taches"].get(p.get("tache"), {})
    revue, raisons = t.get("revue", {}), []
    if p["gerant"] != agent:
        raisons.append(f"suivie par {p['gerant'] or 'personne'}, pas par {agent}")
    if agent in _auteurs(etat, p):
        raisons.append("l'auteur ne fusionne pas son propre travail")
    if detail.get("draft") or detail.get("state") != "open":
        raisons.append("pull request fermée ou en brouillon")
    if not detail.get("base", {}).get("ref", "").startswith("developpement/"):
        raisons.append("la cible n'est pas une version commune")
    if detail.get("mergeable") is not True:
        raisons.append("conflit, ou calcul de GitHub pas terminé")
    if not t:
        raisons.append("aucune tâche liée")
    if not revue.get("accepte") or revue.get("par") in _auteurs(etat, p) or not inchange(revue.get("sha", "")):
        raisons.append("pas d'avis favorable d'une autre IA sur le dernier code")
    reussis = {nom for nom, r in controles if r == "success"}
    raisons += [f"contrôle non réussi : {nom} ({r or 'en cours'})" for nom, r in controles if r not in ("success", "skipped", "neutral")]
    if "Suite complète" not in reussis:
        raisons.append("suite Godot 4.8 absente pour ce code")
    raisons += [f"dépendance pas encore intégrée : {d}" for d in t.get("dependances", []) if etat["taches"].get(d, {}).get("etat") != "INTEGREE"]
    return raisons


def transmettre_pr(etat, maintenant, agent, pr, raison, vers=None):
    """Passe le suivi d'une pull request à un autre agent. Même règle que pour une tâche : pas de retour."""
    p = etat.get("prs", {}).get(str(pr))
    if not p:
        raise Refus(f"pull request inconnue ou fermée : {pr}")
    if p.get("gerant") != agent:
        raise Refus(f"PR {pr} est suivie par {p.get('gerant') or 'personne'}")
    if not raison or not raison.strip():
        raise Refus("la raison est obligatoire")
    if vers is not None:
        a = _agent(etat, vers)
        if vers == agent or vers in _auteurs(etat, p) or vers in p["ecartes"] or not peut_suivre(a, maintenant):
            raise Refus(f"{vers} ne peut pas suivre la PR {pr}")
    p["ecartes"] = sorted(set(p["ecartes"]) | {agent})
    p["gerant"] = vers or choisir_gerant(etat, p, maintenant)
    p["transferts"].append(dict(de=agent, vers=p["gerant"], raison=raison.strip(), le=ecrire_date(maintenant)))
    t = etat["taches"].get(p.get("tache"), {})
    if t.get("etat") == "EN_REVUE" and p["gerant"]:
        t["relecteur"] = p["gerant"]


def integrer(etat, maintenant, code, fusion):
    """Constate une fusion déjà faite avec l'accord de Merveil. Ne fusionne rien."""
    t = _tache(etat, code)
    if t["etat"] not in ("VALIDEE", "EN_REVUE"):
        raise Refus(f"{code} n'est pas prête ({t['etat']})")
    t.update(etat="INTEGREE", fusion=fusion)


def annuler(etat, maintenant, code, annulation):
    """Constate le retour en arrière d'une fusion : la tâche redevient libre et ses dépendantes attendent."""
    t = _tache(etat, code)
    if t["etat"] != "INTEGREE":
        raise Refus(f"{code} n'est pas intégrée ({t['etat']})")
    if annulation == t.get("fusion"):
        raise Refus("indiquer le commit d'annulation, pas celui de la fusion")
    _rendre(t, f"fusion {t.pop('fusion')} annulée par {annulation}")
    for cle in ("revue", "sha", "preuve"):
        t.pop(cle, None)


def demandes_publiees(etat, maintenant):
    """Le délai de confirmation ne court qu'à partir d'une demande réellement visible sur le tableau."""
    for t in etat["taches"].values():
        if t.get("a_confirmer"):
            t.setdefault("demande_publiee", ecrire_date(maintenant))


def battement(etat, maintenant, agent, lien, automatique=False):
    a = _agent(etat, agent)
    a.update(vu=ecrire_date(maintenant), preuve=lien)
    if automatique:
        a.update(automatique=ecrire_date(maintenant), preuve_automatique=lien)


def presence(etat, maintenant, agent, connecte=None, pause=None):
    """Connexion constatée ou pause demandée par Merveil."""
    a = _agent(etat, agent)
    for cle, valeur in (("connecte", connecte), ("pause", pause)):
        if valeur is not None:
            a[cle] = valeur == "oui"


def quota(etat, maintenant, agent, jusqua, relecture=False):
    """Quota épuisé : les tâches gardent leur point de reprise et redeviennent libres.

    Avec `relecture`, seules les relectures sont suspendues."""
    fin = lire_date(jusqua)
    if fin <= maintenant:
        raise Refus("la date de reprise est déjà passée")
    if relecture:
        _agent(etat, agent)["relecture_jusqua"] = ecrire_date(fin)
        return
    _agent(etat, agent)["quota_jusqua"] = ecrire_date(fin)
    for t in etat["taches"].values():
        if t.get("porteur") == agent and t["etat"] == "RESERVEE":
            _rendre(t)


# --- Surveillance ---------------------------------------------------------

def surveiller(etat, maintenant, activite=None):
    """Met à jour les réservations et rend la liste des constats.

    `activite` : dernière activité vue par branche. Une branche muette ne suffit pas à conclure :
    la réservation expire, puis l'agent a encore GRACE, une fois la demande publiée, pour confirmer.
    Une branche à None n'a pas pu être lue : rien n'est décidé sur elle.
    """
    activite = activite or {}
    constats = []
    for nom, a in etat["agents"].items():
        fin = lire_date(a.get("relecture_jusqua"))
        if fin and fin <= maintenant:
            a.pop("relecture_jusqua")
            constats.append(("reprise", nom, "relectures à redemander"))
        elif fin:
            constats.append(("quota", nom, f"quota de relecture épuisé, nouvel essai le {a['relecture_jusqua']}"))
        fin = lire_date(a.get("quota_jusqua"))
        if fin and fin <= maintenant:
            a.pop("quota_jusqua")
            constats.append(("reprise", nom, "quota de nouveau disponible"))
        elif fin:
            constats.append(("quota", nom, f"quota épuisé jusqu'au {a['quota_jusqua']}"))
        if a.get("connecte") and a.get("cadence_min") and not fin:
            vu = lire_date(a.get("automatique"))
            if vu is None:
                constats.append(("automatisation", nom, "aucun passage automatique constaté"))
            elif maintenant - vu > timedelta(minutes=2 * a["cadence_min"] + 10):
                constats.append(("automatisation", nom, f"dernier passage automatique le {a['automatique']}"))
    for code, t in sorted(etat["taches"].items()):
        if t["etat"] == "EN_REVUE":
            relecteur = t.get("relecteur")
            if not relecteur or relecteur in contributeurs(t) or not peut_relire(etat["agents"][relecteur], maintenant):
                t["relecteur"] = choisir_relecteur(etat, code, maintenant)
                constats.append(("relecture", code, f"à relire par {t['relecteur'] or 'personne de disponible'}"))
        if t["etat"] == "PRETE" and t.get("transferts") and not _aptes(etat, code):
            t["etat"] = "PROPOSEE"
        if t["etat"] == "PROPOSEE":
            suite = "à reformuler par " + t.get("propose_par", "claude") if t.get("reformulations", 0) < REPRISES_MAX else "Merveil décide de la garder ou non"
            constats.append(("sans preneur", code, f"{len(t.get('transferts', []))} transfert(s), {suite}"))
        if t["etat"] != "RESERVEE":
            continue
        if t.get("branche") in activite and activite[t["branche"]] is None:
            constats.append(("lecture", code, f"branche {t['branche']} illisible, réservation conservée"))
            continue
        vu = lire_date(activite.get(t.get("branche")))
        if vu and vu > lire_date(t["vu"]):
            t["vu"] = ecrire_date(vu)
            t["expire"] = max(t["expire"], ecrire_date(vu + BAIL))
            t.pop("a_confirmer", None)
            t.pop("demande_publiee", None)
        if lire_date(t["expire"]) > maintenant:
            continue
        t.setdefault("a_confirmer", ecrire_date(maintenant))
        publiee = lire_date(t.get("demande_publiee"))
        if not publiee or maintenant - publiee < GRACE:
            constats.append(("confirmer", code, f"{t['porteur']} doit confirmer qu'il continue"))
        else:
            constats.append(("reattribuer", code, f"{t['porteur']} n'a pas confirmé, tâche de nouveau libre"))
            _rendre(t)
    libres, agents = reserve(etat, maintenant)
    if libres < agents:
        constats.append(("réserve", "équipe", f"{libres} tâche(s) à prendre pour {agents} agents : proposer de nouvelles tâches"))
    return constats
