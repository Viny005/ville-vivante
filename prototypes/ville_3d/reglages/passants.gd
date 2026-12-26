extends RefCounted
## Passants et conversations de la rue d'essai. Les identifiants désignent le
## corps et son trajet ; le nom affiché, les tenues et les phrases sont libres.
const CLE := "passants"
const TITRE := "Passants et conversations"

static func _p(id: String, nom: String, haut: String, bas: String, peau: String, reponse: String, bassine: bool = false) -> Dictionary:
    return {"id":id,"nom":nom,"haut":haut,"bas":bas,"peau":peau,"reponse":reponse,"bassine":bassine}

static func defaults() -> Dictionary:
    var jour := "Bonjour ! Bonne journée."
    var a := "Bonjour ! Tout va bien ?"
    var b := "Salut ! Prends soin de toi."
    return {"vitesse":1.05,"personnes":[
        _p("joel","Joël","#8d7454","#344658","#794c36",jour),
        _p("estelle","Estelle","#c97d58","#333b47","#5d3928",jour),
        _p("armand","Armand","#548476","#353a32","#68432f",jour),
        _p("claudine","Claudine","#ad8d58","#54433c","#87533b",jour,true),
        _p("isaac","Isaac","#e0c8b1","#233849","#623c2d",jour),
        _p("sandrine","Sandrine","#8d687b","#3d4850","#754936",jour),
        _p("sylvie","Sylvie","#b4b085","#44484b","#6a422c",a),
        _p("marcel","Marcel","#806f5d","#4b413b","#5c3926",b),
        _p("paul","Paul","#5d7790","#44484b","#825138",a),
        _p("nadine","Nadine","#b77856","#4b413b","#714631",b)],
        "conversations":[
        {"id":"boutique","pose":"negocie","ligne_1":"Tu passes à la boutique tout à l'heure ?","ligne_2":"Oui, je termine juste mon rendez-vous.","ligne_3":"On se retrouve ici alors."},
        {"id":"snack","pose":"assis","ligne_1":"Tu connais le snack près du portail ?","ligne_2":"Oui, il est à quelques minutes d'ici.","ligne_3":"Merci, bonne journée !"}]}

static func schema() -> Array:
    return [
        {"id":"vitesse","titre":"Allure des passants (m/s)","type":"nombre","min":.4,"max":2.0,"pas":.05,"entier":false},
        {"id":"personnes","titre":"Passants","type":"liste","nom":"nom","champs":[
            {"id":"nom","titre":"Nom affiché","type":"texte","max":40},
            {"id":"reponse","titre":"Réponse à un salut","type":"texte","max":160},
            {"id":"haut","titre":"Couleur du haut","type":"couleur","aide":"Visible sur les silhouettes simples"},
            {"id":"bas","titre":"Couleur du bas","type":"couleur"},
            {"id":"peau","titre":"Teint","type":"couleur"},
            {"id":"bassine","titre":"Porte une bassine sur la tête","type":"bool","aide":"Modèle détaillé, pendant la marche"}]},
        {"id":"conversations","titre":"Conversations entendues","type":"liste","nom":"ligne_1","champs":[
            {"id":"pose","titre":"Attitude","type":"choix","choix":{"debout":"Discute debout","negocie":"Négocie","assis":"Assis sur des tabourets"},"defaut":"debout"},
            {"id":"ligne_1","titre":"Première personne","type":"texte","max":160},
            {"id":"ligne_2","titre":"Deuxième personne","type":"texte","max":160},
            {"id":"ligne_3","titre":"Première personne, ensuite","type":"texte","max":160}]}
    ]
