extends RefCounted
## Réglages F2 de la conduite jouable d'une voiture (VV-03).
## Respecte le contrat res://reglages/schema.gd et res://reglages/registre.gd.
const Visuels = preload("res://reglages_visuels.gd")
const CLE := "conduite"
const TITRE := "Conduite de voiture"

static func defaults() -> Dictionary:
    return {
        "autoriser_voiture_stationnee": true,
        "plaque": "VV 0100",
        "couleur": "#2f6c78",
        "taxi": false,
        "vitesse_max": 54.0,
        "vitesse_marche_arriere": 18.0,
        "acceleration": 5.5,
        "freinage": 11.0,
        "frein_main": 14.5,
        "angle_braquage": 34.0,
        "sensibilite_direction": 1.0,
        "adherence_pluie": 0.72,
        "distance_entree": 3.2,
        "vitesse_max_entree": 5.0,
        "vitesse_max_sortie": 12.0,
        "delai_blocage": 2.5,
        "recharge_deblocage": 3.0,
        "reprise_automatique": true,
        "zone_morte_manette": 0.15,
        "camera_distance": 5.8,
        "camera_hauteur": 2.1,
        "camera_suivi": 6.0,
        "solidite": 100,
    }

static func schema() -> Array:
    return [
        {"id": "autoriser_voiture_stationnee", "titre": "Voiture jouable dans la rue", "type": "bool"},
        {"id": "plaque", "titre": "Plaque fictive", "type": "texte", "max": 10, "majuscules": true,
            "aide": "Lettres sans accent, chiffres et espaces"},
        {"id": "couleur", "titre": "Peinture de la voiture", "type": "couleur",
            "aide": "Le taxi détaillé reste jaune"},
        {"id": "taxi", "titre": "Habillage taxi", "type": "bool"},
        {"id": "vitesse_max", "titre": "Vitesse maximale (km/h)", "type": "nombre",
            "min": 20.0, "max": 120.0, "pas": 1.0, "entier": false},
        {"id": "vitesse_marche_arriere", "titre": "Vitesse en marche arrière (km/h)", "type": "nombre",
            "min": 5.0, "max": 40.0, "pas": 1.0, "entier": false},
        {"id": "acceleration", "titre": "Accélération (m/s²)", "type": "nombre",
            "min": 1.5, "max": 14.0, "pas": 0.1, "entier": false},
        {"id": "freinage", "titre": "Freinage (m/s²)", "type": "nombre",
            "min": 3.0, "max": 22.0, "pas": 0.5, "entier": false},
        {"id": "frein_main", "titre": "Frein à main (m/s²)", "type": "nombre",
            "min": 4.0, "max": 25.0, "pas": 0.5, "entier": false},
        {"id": "angle_braquage", "titre": "Angle maximal de braquage (°)", "type": "nombre",
            "min": 15.0, "max": 50.0, "pas": 1.0, "entier": false},
        {"id": "sensibilite_direction", "titre": "Réactivité de la direction", "type": "nombre",
            "min": 0.3, "max": 2.5, "pas": 0.05, "entier": false},
        {"id": "adherence_pluie", "titre": "Adhérence restante sous la pluie", "type": "pourcent"},
        {"id": "distance_entree", "titre": "Distance pour monter (m)", "type": "nombre",
            "min": 1.5, "max": 6.0, "pas": 0.1, "entier": false},
        {"id": "vitesse_max_entree", "titre": "Vitesse maximale pour monter (km/h)", "type": "nombre",
            "min": 0.5, "max": 15.0, "pas": 0.5, "entier": false},
        {"id": "vitesse_max_sortie", "titre": "Vitesse maximale pour descendre (km/h)", "type": "nombre",
            "min": 1.0, "max": 35.0, "pas": 0.5, "entier": false},
        {"id": "delai_blocage", "titre": "Délai avant détection de blocage (s)", "type": "nombre",
            "min": 0.5, "max": 10.0, "pas": 0.5, "entier": false},
        {"id": "recharge_deblocage", "titre": "Délai entre deux reprises (s)", "type": "nombre",
            "min": 0.5, "max": 15.0, "pas": 0.5, "entier": false},
        {"id": "reprise_automatique", "titre": "Reprise automatique après blocage", "type": "bool"},
        {"id": "zone_morte_manette", "titre": "Zone morte manette", "type": "pourcent"},
        {"id": "camera_distance", "titre": "Distance de la caméra conduite (m)", "type": "nombre",
            "min": 3.0, "max": 12.0, "pas": 0.1, "entier": false},
        {"id": "camera_hauteur", "titre": "Hauteur de la caméra conduite (m)", "type": "nombre",
            "min": 1.0, "max": 4.5, "pas": 0.1, "entier": false},
        {"id": "camera_suivi", "titre": "Recentrage de la caméra", "type": "nombre",
            "min": 1.0, "max": 15.0, "pas": 0.5, "entier": false},
        {"id": "solidite", "titre": "Solidité de la carrosserie (%)", "type": "nombre",
            "min": 25, "max": 400, "pas": 5, "entier": true,
            "aide": "200 % : deux fois moins de dégâts"},
    ]

static func coherence(v: Dictionary) -> String:
    if not Visuels.plaque_valide(v.get("plaque")):
        return "Plaque %s : lettres sans accent, chiffres ou espaces." % str(v.get("plaque", ""))
    if float(v.get("vitesse_marche_arriere", 18.0)) > float(v.get("vitesse_max", 54.0)):
        return "La marche arrière ne peut pas dépasser la vitesse maximale."
    if float(v.get("adherence_pluie", 0.72)) < 0.25:
        return "L'adhérence sous la pluie doit être d'au moins 25 %."
    if float(v.get("zone_morte_manette", 0.15)) > 0.50:
        return "La zone morte manette doit rester inférieure ou égale à 50 %."
    return ""
