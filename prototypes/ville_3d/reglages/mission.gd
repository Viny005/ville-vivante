extends RefCounted
## Mission « Je suis devant ». Les étapes et leur ordre appartiennent au code ;
## textes, lieux, distance et récompense se modifient ici.
const CLE := "mission"
const TITRE := "Mission « Je suis devant »"

static func defaults() -> Dictionary:
    return {"titre":"« Je suis devant. »","contact":"Béa","recompense":1500,"rayon":2.4,
        "appel":"Béa essaie de joindre une cliente. Tu peux répondre quand tu veux.",
        "manque":"Appel manqué de Béa. Rappelle-la quand tu seras disponible.",
        "texte_choix":"La cliente a trouvé l’atelier. Béa veut éviter la même erreur. Que proposes-tu ?",
        "choix_1":"Corriger les tickets","choix_2":"Envoyer une photo",
        "fin_tickets":"Béa a de nouveaux tickets.","fin_photo":"Lise transmet la photo du portail à sa troupe.",
        "lieux":[
        {"id":"tour","nom":"Tour vitrée","but":"Trouver la tour vitrée","texte":"Lise cherche l’immeuble vitré. Vérifie le repère sur le trottoir opposé.","x":-6.7,"z":-30.0},
        {"id":"portail","nom":"Portail noir","but":"Vérifier le portail noir","texte":"La tour bleue est bien celle de Lise. Vérifie l’entrée auprès de Samuel.","x":6.7,"z":12.0},
        {"id":"boutique","nom":"Téléphonie","but":"Passer à la boutique","texte":"Passe à la boutique pour proposer de corriger les tickets.","x":6.7,"z":-18.0}]}

static func schema() -> Array:
    return [
        {"id":"titre","titre":"Titre","type":"texte","max":60},
        {"id":"contact","titre":"Qui appelle","type":"texte","max":40},
        {"id":"recompense","titre":"Récompense (FCFA)","type":"nombre","min":0,"max":100000,"pas":50},
        {"id":"rayon","titre":"Distance pour valider un repère (m)","type":"nombre","min":1.0,"max":6.0,"pas":.1,"entier":false},
        {"id":"appel","titre":"Message à l'appel","type":"texte"},
        {"id":"manque","titre":"Message d'appel manqué","type":"texte"},
        {"id":"texte_choix","titre":"Question finale","type":"texte"},
        {"id":"choix_1","titre":"Réponse 1","type":"texte","max":60},
        {"id":"choix_2","titre":"Réponse 2","type":"texte","max":60},
        {"id":"fin_tickets","titre":"Fin après la réponse 1","type":"texte","max":200},
        {"id":"fin_photo","titre":"Fin après la réponse 2","type":"texte","max":200},
        {"id":"lieux","titre":"Étapes sur place","type":"liste","nom":"nom","champs":[
            {"id":"nom","titre":"Nom du repère","type":"texte","max":40},
            {"id":"but","titre":"Objectif affiché","type":"texte","max":60},
            {"id":"texte","titre":"Message pendant l'étape","type":"texte"},
            {"id":"x","titre":"Position est-ouest (m)","type":"nombre","min":-9.0,"max":9.0,"pas":.1,"entier":false,"aide":"Trottoirs de la rue d'essai : environ -7 et 7"},
            {"id":"z","titre":"Position nord-sud (m)","type":"nombre","min":-55.0,"max":55.0,"pas":.1,"entier":false}]}
    ]
