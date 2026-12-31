extends RefCounted
## Affichage pendant la partie. Les réglages d'accessibilité du joueur restent
## dans le menu Réglages ; ici on règle ce que le jeu montre à tout le monde.
const CLE := "affichage"
const TITRE := "Affichage en jeu"

static func defaults() -> Dictionary:
    return {"mini_carte":true,"zoom_carte":1.05,"rue":"Avenue King Akwa","quartier":"Akwa","afficher_population":true,"afficher_police":true,"afficher_retour":true}

static func schema() -> Array:
    return [
        {"id":"quartier","titre":"Quartier affiché","type":"texte","max":40},
        {"id":"rue","titre":"Rue affichée","type":"texte","max":60},
        {"id":"mini_carte","titre":"Mini-carte","type":"bool"},
        {"id":"zoom_carte","titre":"Zoom de la mini-carte","type":"nombre","min":.4,"max":3.0,"pas":.05,"entier":false},
        {"id":"afficher_population","titre":"Montrer les réactions des gens","type":"bool"},
        {"id":"afficher_police","titre":"Montrer les recherches de police","type":"bool"},
        {"id":"afficher_retour","titre":"Montrer comment revenir au calme","type":"bool"}
    ]
