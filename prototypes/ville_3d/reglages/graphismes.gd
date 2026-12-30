extends RefCounted

const QUALITES := ["Basse","Moyenne","Élevée","Ultra"]
## Réglages modifiables dans l'atelier F2. La validation, les valeurs par défaut
## et le formulaire se construisent tous depuis cette table : ajouter une ligne
## suffit. « affichage » convertit la valeur stockée en valeur montrée.
const CHAMPS := {
    "qualite":{"titre":"Qualité graphique (0 basse, 1 moyenne, 2 élevée, 3 ultra)","min":0,"max":3,"pas":1,"defaut":1},
    "echelle":{"titre":"Résolution interne (%)","min":0.5,"max":1.0,"pas":1,"defaut":0.77,"affichage":100.0},
    "images_max":{"titre":"Images par seconde maximales (0 = illimité)","min":0,"max":240,"pas":1,"defaut":0},
    "exposition":{"titre":"Exposition (%)","min":0.5,"max":2.0,"pas":1,"defaut":1.0,"affichage":100.0},
    "contraste":{"titre":"Contraste (%)","min":0.7,"max":1.4,"pas":1,"defaut":1.0,"affichage":100.0},
    "saturation":{"titre":"Saturation des couleurs (%)","min":0.0,"max":1.6,"pas":1,"defaut":1.0,"affichage":100.0},
    "halo":{"titre":"Halo autour des lumières (%)","min":0.0,"max":1.0,"pas":1,"defaut":0.3,"affichage":100.0},
    "brume":{"titre":"Voile de chaleur et de poussière (%)","min":0.0,"max":3.0,"pas":1,"defaut":1.0,"affichage":100.0},
    "nuages":{"titre":"Nuages par temps sec (%)","min":0.0,"max":1.0,"pas":1,"defaut":0.42,"affichage":100.0},
    "salissure":{"titre":"Usure, coulures et salissures (%)","min":0.0,"max":1.0,"pas":1,"defaut":0.6,"affichage":100.0},
    "vitres":{"titre":"Fenêtres éclairées la nuit (%)","min":0.0,"max":1.0,"pas":1,"defaut":0.45,"affichage":100.0},
    "lampadaires":{"titre":"Puissance des lampadaires (%)","min":0.0,"max":3.0,"pas":1,"defaut":1.0,"affichage":100.0},
    "feuillage":{"titre":"Densité du feuillage (%)","min":0.2,"max":1.0,"pas":1,"defaut":1.0,"affichage":100.0}
}
const ENTIERS := ["qualite","images_max"]
const OPTIONS := {
    "actif":{"titre":"Rendu réaliste (décocher pour l'ancien aspect)","defaut":true},
    "soleil_reel":{"titre":"Course réelle du soleil à Douala","defaut":true},
    "reflets":{"titre":"Reflets de la rue dans l'eau et les vitres","defaut":true},
    "synchro":{"titre":"Synchronisation verticale","defaut":true}
}

static func defaults() -> Dictionary:
    var valeurs := {}
    for cle in CHAMPS:
        valeurs[cle] = CHAMPS[cle].defaut
    for cle in OPTIONS:
        valeurs[cle] = OPTIONS[cle].defaut
    return valeurs

static func valider(candidat: Variant) -> String:
    if not (candidat is Dictionary):
        return "Section graphique invalide."
    for cle in CHAMPS:
        var valeur: Variant = candidat.get(cle)
        var regle: Dictionary = CHAMPS[cle]
        if not (valeur is int or valeur is float) or not is_finite(float(valeur)) or float(valeur)<float(regle.min)-.0001 or float(valeur)>float(regle.max)+.0001:
            return "Réglage graphique hors limites : %s." % regle.titre
        if cle in ENTIERS and float(valeur)!=floorf(float(valeur)):
            return "Réglage graphique entier attendu : %s." % regle.titre
    for cle in OPTIONS:
        if not (candidat.get(cle) is bool):
            return "Option graphique invalide : %s." % OPTIONS[cle].titre
    return ""

static func normaliser(candidat: Dictionary) -> Dictionary:
    var valeurs := {}
    for cle in CHAMPS:
        valeurs[cle] = int(candidat[cle]) if cle in ENTIERS else float(candidat[cle])
    for cle in OPTIONS:
        valeurs[cle] = candidat[cle]
    return valeurs
