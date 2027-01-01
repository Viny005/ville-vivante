extends RefCounted
## Tout ce que l'interface affiche. Le jeu écrit ici, l'interface lit : elle ne calcule aucune règle.
## Exemple : etat.definir({"police": {"niveau": 2, "motif": "Un témoin t'a décrit."}})

signal change(cles: Array)
const FUSIONNES := ["argent","reputation","population","police"]

var valeurs := {
    "heure":"11:42", "jour":"jeudi", "meteo":"Couvert", "quartier":"Akwa", "rue":"Avenue King Akwa",
    "courant":true, "eau":true, "retour_courant":"", "sante":"",
    "position":Vector2(-277,-553), "cap":0.0, "itineraire":[], "zoom":1.05,
    "objectif":{}, "actions":[], "variation":{}, "sous_titre":{}, "arrivee":0.0,
    "argent":{"poche":0,"mobile":0,"banque":0},
    ## Trois systèmes distincts, au format de standings[i].etat(quartier, minute)
    "reputation":{"valeur":0,"libelle":"","motif":"","retour":"","reste_min":-1},
    "population":{"niveau":0,"nom":"","rue":"","motif":"","retour":"","reste_min":-1},
    "police":{"niveau":0,"nom":"","rue":"","motif":"","retour":"","reste_min":-1,"alerte_dans_min":-1,"zone":null,"rayon":180.0},
    "reputations":{},   ## quartier -> valeur, pour le carnet
    "demarches":[],    ## [{id, nom, cout, duree, possible, raison}] : ce qui ferait redescendre
    "annonce":{},       ## {titre, detail, bien} : changement de réputation, quelques secondes
    "montrer_retour":true, "photos":{},   ## photos prises dans le jeu : nom -> Texture2D
    ## Écrans : vides tant que le système correspondant n'existe pas dans le jeu
    "onglets":["Carte","Carnet","Réglages"],
    "carnet":{"missions":[],"suivie":{},"comptes":[],"dettes":[],"njangi":{}},
    ## Commandes de menu réellement reliées au jeu ; les autres ne sont pas proposées
    "commandes":["demarche"],
    "gens":[], "liens":{},
    "sac":{"objets":[],"poids_course":12.0,"pres":""},   ## objets : [{id, nom, etat, texte, poids, forme, donner, usages}]
    "trajet":{}, "en_ce_moment":[],
    "taxi":{}, "vehicule":{}, "gps":{}, "appel":{},
    "indications":true, "nom":"",
    ## Choix du joueur, écrits par l'écran Réglages et lus par le jeu
    "reglages":{"reperes":0,"texte":0,"fond":0,"sous_titres":0,"carnet":0,"secousses":0,"clavier":0,"langue":0}
}

func definir(nouveau: Dictionary) -> void:
    var cles := []
    for cle in nouveau:
        if not valeurs.has(cle):
            push_warning("Interface : donnée inconnue « %s »" % cle)
            continue
        if cle in FUSIONNES and nouveau[cle] is Dictionary:
            valeurs[cle] = valeurs[cle].merged(nouveau[cle],true)
            if valeurs[cle].has("niveau"):
                valeurs[cle].niveau = clampi(int(valeurs[cle].niveau),0,5)
            if valeurs[cle].has("valeur"):
                valeurs[cle].valeur = clampf(float(valeurs[cle].valeur),-100,100)
        else:
            valeurs[cle] = nouveau[cle]
        cles.append(cle)
    if not cles.is_empty():
        change.emit(cles)

func lire(cle: String) -> Variant:
    return valeurs.get(cle)
