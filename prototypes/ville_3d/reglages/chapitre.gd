extends RefCounted
## Règles propres au chapitre d'Akwa. Ses missions, passants et objets se
## modifient dans leurs pages ; leur contenu livré est dans chapitre/akwa.gd.
const CLE := "chapitre"
const TITRE := "Chapitre d'Akwa"

static func defaults() -> Dictionary:
    return {"actif":true,"coupure":true,"couture":20}

static func schema() -> Array:
    return [
        {"id":"actif","titre":"Proposer les missions du chapitre","type":"bool","aide":"Une mission déjà commencée peut toujours être finie"},
        {"id":"coupure","titre":"Couper le courant pendant « Avant la nuit »","type":"bool","aide":"Il revient quand la mission est finie"},
        {"id":"couture","titre":"Durée de la couture (minutes du jeu)","type":"nombre","min":0,"max":180,"pas":5}]
