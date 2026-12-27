extends RefCounted
## Schéma des réglages « Personnages et véhicules » de l'atelier F2.
## Séparé de game_config.gd pour rester simple à fusionner.
const PROTAGONISTES := ["maya","idriss","nadia"]
const ADULTES := {"maya":"Maya","idriss":"Idriss","nadia":"Nadia","barthelemy_taximan":"Barthélemy",
    "ngo_vendeuse":"Mama Ngo","rodrigue_bendskineur":"Rodrigue","tchoumi_affaires":"M. Tchoumi",
    "eboa_notable":"Papa Eboa","passante_estelle":"Estelle","passante_sandrine":"Sandrine",
    "passante_claudine":"Claudine","passante_nadine":"Nadine","passant_joel":"Joël","passant_armand":"Armand"}
## Hors du choix des protagonistes : tenue fictive réservée aux patrouilles.
const AGENTS := {"patrouille_femme":"Agente de patrouille","patrouille_homme":"Agent de patrouille"}
## Habitants seulement : enfants, adolescents et anciens.
const HABITANTS := {"junior_ecolier":"Junior, écolier","mireille_ecoliere":"Mireille, écolière","lyceen_boris":"Boris, lycéen",
    "lyceenne_aicha":"Aïcha, lycéenne","mami_rose":"Mami Rose, grand-mère"}
const VEHICULES := {"taxi":"Taxi jaune","berline":"Berline","tout_terrain":"4x4","camion":"Camion",
    "moto_taxi":"Moto-taxi","velo":"Vélo"}
## Plaque, peinture, vitesse et solidité : voir reglages/vehicules.gd.

static func defaults() -> Dictionary:
    return {"people":true,"vehicles":true,"drivers":true,"distance":40.0,
        "glass_threshold":.55,"protagonists":PROTAGONISTES.duplicate()}

static func _nombre(valeur: Variant, bas: float, haut: float) -> bool:
    return (valeur is float or valeur is int) and is_finite(float(valeur)) and float(valeur)>=bas and float(valeur)<=haut

static func validate(reglages: Variant) -> String:
    if not (reglages is Dictionary):
        return "Réglages visuels invalides."
    for option in ["people","vehicles","drivers"]:
        if not (reglages.get(option) is bool):
            return "Option de modèle détaillé invalide."
    if not _nombre(reglages.get("distance"),0,150) or not _nombre(reglages.get("glass_threshold"),.1,1):
        return "Distance d'affichage ou seuil de bris des vitres hors limites."
    var modeles: Variant = reglages.get("protagonists")
    if not (modeles is Array) or modeles.size()!=PROTAGONISTES.size():
        return "Trois modèles de protagonistes sont requis."
    for modele in modeles:
        if not (modele is String) or not ADULTES.has(modele):
            return "Modèle de protagoniste inconnu."
    return ""

static func plaque_valide(texte: Variant) -> bool:
    if not (texte is String) or texte.strip_edges().is_empty() or texte.length()>10:
        return false
    for lettre in texte.to_upper():
        if lettre not in "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ ":
            return false
    return true

## Ne recopier que les champs du schéma, déjà validés.
static func normalize(reglages: Dictionary) -> Dictionary:
    var propre := defaults()
    for option in ["people","vehicles","drivers"]:
        propre[option] = reglages[option]
    for champ in ["distance","glass_threshold"]:
        propre[champ] = float(reglages[champ])
    propre.protagonists = reglages.protagonists.duplicate()
    return propre
