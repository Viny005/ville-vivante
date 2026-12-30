extends RefCounted

const CLE := "directions"
const TITRE := "Demander son chemin"
const PHRASES := {
    "demande": "Où est {lieu} ?",
    "gauche": "Garde la chaussée à gauche et longe les boutiques jusqu’à {lieu}.",
    "droite": "Garde la chaussée à droite et longe les boutiques jusqu’à {lieu}.",
    "precision": "Compte environ {m} mètres.",
    "avant": "Tu passeras devant {repere}.",
    "ici": "Tu y es ! Regarde l’enseigne {lieu}.",
    "refus": "Demande à quelqu’un d’autre, s’il te plaît.",
    "presse": "Désolé, je file !",
    "arrivee": "Te voilà devant {lieu}.",
    "annuler": "Arrêter le trajet"
}

static func inscrire() -> void:
    var modules := preload("res://reglages/registre.gd").modules()
    for module in modules:
        if module.CLE == CLE:
            return
    modules.append(load("res://reglages/directions.gd"))

static func defaults() -> Dictionary:
    var valeurs := PHRASES.duplicate()
    valeurs.seuil = 12
    return valeurs

static func schema() -> Array:
    var champs := [{"id":"seuil","titre":"Opinion pour les détails","type":"nombre",
        "min":1,"max":100,"pas":1,"entier":true}]
    for cle in PHRASES:
        champs.append({"id":cle,"titre":cle.capitalize(),"type":"texte","max":100})
    return champs

static func coherence(valeurs: Dictionary) -> String:
    for cle in PHRASES:
        for variable in ["{lieu}", "{m}", "{repere}"]:
            if variable in PHRASES[cle] and variable not in valeurs[cle]:
                return "Conserver %s dans le champ %s." % [variable, cle]
    return ""
