extends RefCounted
## Passants et conversations de la rue d'essai. On peut en créer et en supprimer.
## L'identifiant reste stable : les missions et les relations s'y rattachent.
const Visuels = preload("res://reglages_visuels.gd")
const CLE := "passants"
const TITRE := "Passants et conversations"
const COTES := {"facades":"Côté façades","chaussee":"Côté chaussée"}
const TROTTOIRS := {"est":"Trottoir est","ouest":"Trottoir ouest"}
const X := {"facades":7.1,"chaussee":6.2}

static func modeles() -> Dictionary:
    return {"simple":"Silhouette simple"}.merged(Visuels.ADULTES)

static func _p(id: String, nom: String, haut: String, bas: String, peau: String, reponse: String, modele: String, trottoir: String, cote: String, debut: float, fin: float, bassine: bool = false) -> Dictionary:
    return {"id":id,"nom":nom,"haut":haut,"bas":bas,"peau":peau,"reponse":reponse,"modele":modele,"trottoir":trottoir,"cote":cote,"debut":debut,"fin":fin,"bassine":bassine}

static func defaults() -> Dictionary:
    var jour := "Bonjour ! Bonne journée."
    var a := "Bonjour ! Tout va bien ?"
    var b := "Salut ! Prends soin de toi."
    return {"vitesse":1.05,"personnes":[
        _p("joel","Joël","#8d7454","#344658","#794c36",jour,"passant_joel","est","chaussee",-42,-21),
        _p("estelle","Estelle","#c97d58","#333b47","#5d3928",jour,"passante_estelle","est","facades",-29,-7),
        _p("armand","Armand","#548476","#353a32","#68432f",jour,"passant_armand","est","chaussee",23,40),
        _p("claudine","Claudine","#ad8d58","#54433c","#87533b",jour,"passante_claudine","ouest","facades",-40,-21,true),
        _p("isaac","Isaac","#e0c8b1","#233849","#623c2d",jour,"rodrigue_bendskineur","ouest","chaussee",-15,8),
        _p("sandrine","Sandrine","#8d687b","#3d4850","#754936",jour,"passante_sandrine","ouest","facades",33,54),
        _p("sylvie","Sylvie","#b4b085","#44484b","#6a422c",a,"ngo_vendeuse","est","chaussee",18,18),
        _p("marcel","Marcel","#806f5d","#4b413b","#5c3926",b,"tchoumi_affaires","est","facades",19,19),
        _p("paul","Paul","#5d7790","#44484b","#825138",a,"eboa_notable","ouest","chaussee",14,14),
        _p("nadine","Nadine","#b77856","#4b413b","#714631",b,"passante_nadine","ouest","facades",15,15)],
        "conversations":[
        {"id":"boutique","a":"sylvie","b":"marcel","pose":"negocie","trottoir":"est","z":18.0,"ligne_1":"Tu passes à la boutique tout à l'heure ?","ligne_2":"Oui, je termine juste mon rendez-vous.","ligne_3":"On se retrouve ici alors."},
        {"id":"snack","a":"paul","b":"nadine","pose":"assis","trottoir":"ouest","z":14.0,"ligne_1":"Tu connais le snack près du portail ?","ligne_2":"Oui, il est à quelques minutes d'ici.","ligne_3":"Merci, bonne journée !"}]}

static func schema() -> Array:
    return [
        {"id":"vitesse","titre":"Allure des passants (m/s)","type":"nombre","min":.4,"max":2.0,"pas":.05,"entier":false},
        {"id":"personnes","titre":"Passants","type":"liste","nom":"nom","ajout":true,"min_lignes":0,"max_lignes":24,"champs":[
            {"id":"nom","titre":"Nom affiché","type":"texte","max":40,"defaut":"Nouveau passant"},
            {"id":"reponse","titre":"Réponse à un salut","type":"texte","max":160,"defaut":"Bonjour !"},
            {"id":"modele","titre":"Apparence","type":"choix","choix":modeles(),"defaut":"passant_joel"},
            {"id":"haut","titre":"Couleur du haut","type":"couleur","aide":"Visible sur les silhouettes simples","defaut":"#548476"},
            {"id":"bas","titre":"Couleur du bas","type":"couleur","defaut":"#344658"},
            {"id":"peau","titre":"Teint","type":"couleur","defaut":"#68432f"},
            {"id":"bassine","titre":"Porte une bassine sur la tête","type":"bool","aide":"Modèle détaillé, pendant la marche","defaut":false},
            {"id":"trottoir","titre":"Trottoir","type":"choix","choix":TROTTOIRS},
            {"id":"cote","titre":"Bord du trottoir","type":"choix","choix":COTES},
            {"id":"debut","titre":"Trajet, premier bout (m)","type":"nombre","min":-56.0,"max":56.0,"pas":1,"entier":false,"defaut":-10.0,"aide":"Du nord (-56) au sud (56)"},
            {"id":"fin","titre":"Trajet, deuxième bout (m)","type":"nombre","min":-56.0,"max":56.0,"pas":1,"entier":false,"defaut":10.0,"aide":"Deux bouts proches : la personne reste sur place"}]},
        {"id":"conversations","titre":"Conversations entendues","type":"liste","nom":"ligne_1","ajout":true,"min_lignes":0,"max_lignes":8,"champs":[
            {"id":"a","titre":"Première personne","type":"reference","liste":"personnes","options":{"":"À choisir"}},
            {"id":"b","titre":"Deuxième personne","type":"reference","liste":"personnes","options":{"":"À choisir"}},
            {"id":"trottoir","titre":"Trottoir","type":"choix","choix":TROTTOIRS},
            {"id":"z","titre":"Position nord-sud (m)","type":"nombre","min":-55.0,"max":55.0,"pas":1,"entier":false,"defaut":0.0},
            {"id":"pose","titre":"Attitude","type":"choix","choix":{"debout":"Discute debout","negocie":"Négocie","assis":"Assis sur des tabourets"},"defaut":"debout"},
            {"id":"ligne_1","titre":"Première personne dit","type":"texte","max":160},
            {"id":"ligne_2","titre":"Deuxième personne répond","type":"texte","max":160},
            {"id":"ligne_3","titre":"Première personne, ensuite","type":"texte","max":160}]}
    ]

static func coherence(v: Dictionary) -> String:
    var occupes := {}
    for c in v.conversations:
        if c.a.is_empty() or c.b.is_empty():
            return "Conversation « %s » : choisir deux personnes." % c.ligne_1
        for p in [c.a,c.b]:
            if occupes.has(p):
                return "Conversation « %s » : une personne ne peut tenir qu'une place dans une seule conversation." % c.ligne_1
            occupes[p] = true
    return ""

## Position sur la chaussée d'essai, en mètres.
static func x_de(trottoir: String, cote: String) -> float:
    return float(X[cote])*(1.0 if trottoir=="est" else -1.0)
