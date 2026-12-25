extends RefCounted
## Boutons nommés d'après leur place. Les menus gardent des boutons fixes, et la
## croix vers la gauche, le haut et la droite sert à répondre au téléphone.
const CLE := "manette"
const TITRE := "Manette"
const BOUTONS := {"bas":"Bouton du bas (A, croix)","droite":"Bouton de droite (B, rond)","gauche":"Bouton de gauche (X, carré)","haut":"Bouton du haut (Y, triangle)",
    "lb":"Bouton arrière gauche (LB, L1)","rb":"Bouton arrière droit (RB, R1)","lt":"Gâchette gauche (LT, L2)","rt":"Gâchette droite (RT, R2)","l3":"Clic du stick gauche","r3":"Clic du stick droit",
    "croix_bas":"Croix vers le bas","start":"Menu (Start, Options)","select":"Affichage (Select, Partage)","aucun":"Aucun"}
## réglage -> [titre, bouton livré]
const ACTIONS := {"interact":["Examiner, parler, ramasser","bas"],"greet":["Saluer","gauche"],"phone":["Téléphone","haut"],"later":["Plus tard, ranger","droite"],
    "run":["Courir","rt"],"switch_person":["Changer de personnage","croix_bas"],"encounter_accept":["Répondre à une interpellation","rb"],"encounter_decline":["Décliner une interpellation","lb"],
    "carte":["Ouvrir la carte","start"],"carnet":["Ouvrir le carnet","select"],"configure_game":["Ouvrir l'atelier","aucun"]}

static func defaults() -> Dictionary:
    var d := {"active":true,"zone_morte":.2,"camera":100,"inverser":false,"vibrations":true}
    for a in ACTIONS:
        d[a] = ACTIONS[a][1]
    return d

static func schema() -> Array:
    var s: Array = [
        {"id":"active","titre":"Utiliser la manette","type":"bool"},
        {"id":"zone_morte","titre":"Zone neutre des sticks","type":"pourcent"},
        {"id":"camera","titre":"Vitesse de la caméra au stick (%)","type":"nombre","min":20,"max":300,"pas":5},
        {"id":"inverser","titre":"Inverser la caméra verticale au stick","type":"bool"},
        {"id":"vibrations","titre":"Vibrations","type":"bool"}]
    for a in ACTIONS:
        s.append({"id":a,"titre":ACTIONS[a][0],"type":"choix","choix":BOUTONS})
    return s

static func coherence(v: Dictionary) -> String:
    if v.zone_morte>.8:
        return "Zone neutre des sticks : 80 % au plus."
    var pris := {}
    for a in ACTIONS:
        if v[a]=="aucun":
            continue
        if pris.has(v[a]):
            return "« %s » et « %s » utilisent le même bouton." % [ACTIONS[pris[v[a]]][0],ACTIONS[a][0]]
        pris[v[a]] = a
    return ""
