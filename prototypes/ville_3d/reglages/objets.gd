extends RefCounted
## Objets que l'on porte. Chaque objet est une chose précise, à un seul endroit
## par protagoniste. Le poids décide si l'on peut encore courir.
const Passants = preload("res://reglages/passants.gd")
const CLE := "objets"
const TITRE := "Sac et objets"
const FORMES := {"telephone":"Téléphone","carnet":"Carnet","cles":"Clés","torche":"Torche","batterie":"Batterie","bouteille":"Bouteille","radio":"Radio","avocats":"Avocats","poisson":"Poisson","tickets":"Tickets","enveloppe":"Enveloppe","colis":"Colis"}

static func _o(id: String, nom: String, forme: String, etat: String, texte: String, poids: float, depart: String, donner: bool, z: float = 0.0) -> Dictionary:
    return {"id":id,"nom":nom,"forme":forme,"etat":etat,"texte":texte,"poids":poids,"depart":depart,"donner":donner,"trottoir":"est","cote":"facades","z":z}

static func defaults() -> Dictionary:
    return {"places":11,"poids_course":12.0,"poids_max":25.0,"objets":[
        _o("telephone","Téléphone","telephone","Écran fêlé","",.2,"tous",false),
        _o("carnet","Carnet","carnet","Missions et comptes","",.2,"tous",false),
        _o("cles","Clés","cles","Chambre et cour","",.05,"tous",false),
        _o("eau","Eau","bouteille","Bouteille d'un demi-litre","",.5,"tous",true),
        _o("radio","Petite radio","radio","Capte la FM","",.9,"0",true),
        _o("torche","Torche","torche","Pour les délestages","",.25,"1",true),
        _o("batterie","Batterie de secours","batterie","Chargée ce matin","",.3,"2",true),
        _o("enveloppe","Enveloppe","enveloppe","Des attestations, un nom au dos","Quelqu'un doit la chercher.",.1,"nulle_part",false),
        _o("colis","Colis oublié","colis","Fermé, sans adresse","Il attend devant une façade. Personne ne le réclame.",3.5,"sol",true,-4.0)]}

static func schema() -> Array:
    return [
        {"id":"places","titre":"Objets dans un sac, au plus","type":"nombre","min":1,"max":11},
        {"id":"poids_course","titre":"Poids au-delà duquel on ne court plus (kg)","type":"nombre","min":0.0,"max":100.0,"pas":.5,"entier":false},
        {"id":"poids_max","titre":"Poids maximal du sac (kg)","type":"nombre","min":1.0,"max":100.0,"pas":.5,"entier":false},
        {"id":"objets","titre":"Objets","type":"liste","nom":"nom","ajout":true,"min_lignes":0,"max_lignes":40,"champs":[
            {"id":"nom","titre":"Nom","type":"texte","max":32,"defaut":"Nouvel objet"},
            {"id":"forme","titre":"Forme","type":"choix","choix":FORMES,"defaut":"colis"},
            {"id":"etat","titre":"Description courte","type":"texte","max":60,"vide":true},
            {"id":"texte","titre":"Détail","type":"texte","max":200,"vide":true},
            {"id":"poids","titre":"Poids (kg)","type":"nombre","min":0.0,"max":25.0,"pas":.1,"entier":false,"defaut":.5},
            {"id":"depart","titre":"Au début de la partie","type":"choix","choix":{"nulle_part":"Nulle part, donné par une mission","tous":"Dans le sac de chacun","0":"Sac du protagoniste 1","1":"Sac du protagoniste 2","2":"Sac du protagoniste 3","sol":"Posé dans la rue"}},
            {"id":"trottoir","titre":"Posé dans la rue, trottoir","type":"choix","choix":Passants.TROTTOIRS},
            {"id":"cote","titre":"Posé dans la rue, bord","type":"choix","choix":Passants.COTES},
            {"id":"z","titre":"Posé dans la rue, position nord-sud (m)","type":"nombre","min":-55.0,"max":55.0,"pas":1,"entier":false,"defaut":0.0},
            {"id":"donner","titre":"Peut être offert à un passant","type":"bool","defaut":true}]}
    ]

static func coherence(v: Dictionary) -> String:
    for qui in ["0","1","2"]:
        var siens: Array = v.objets.filter(func(o): return o.depart in ["tous",qui])
        var poids := 0.0
        for o in siens:
            poids += o.poids
        if siens.size()>v.places or poids>v.poids_max:
            return "Le sac du protagoniste %d est trop plein au début de la partie." % (int(qui)+1)
    return ""
