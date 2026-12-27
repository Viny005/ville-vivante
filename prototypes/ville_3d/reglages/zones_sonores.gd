extends RefCounted
## Le son change selon l'endroit. Un profil décrit ce que l'on entend dans un genre
## de zone ; une zone place un profil sur la carte d'un quartier.
## Autre quartier ou autre ville : une ligne dans QUARTIERS, puis ses zones.
const CLE := "zones_sonores"
const TITRE := "Sons selon la zone"
const QUARTIERS := {"akwa":"Douala, Akwa"}
const PROFILS := {"marche":"Marché et commerces","bureaux":"Bureaux","habitations":"Habitations","axe":"Grand axe"}
const FONDS := {"ville":"Rumeur de la ville","fond_axe":"Circulation dense","fond_bureaux":"Ville étouffée par les immeubles","fond_habitations":"Voisinage calme"}

static func defaults() -> Dictionary:
    return {"actif":true,"fondu":14,"profils":[
        _profil("marche","ville",.8,1.0,1.0,1.0,.45,1.0,1.0,.4,[.8,1.0,.85,.5]),
        _profil("bureaux","fond_bureaux",.9,.45,0.0,.55,.5,.7,.5,.1,[1.0,.8,.6,.3]),
        _profil("habitations","fond_habitations",.9,.8,0.0,.9,1.0,.25,.5,1.0,[.8,.6,1.0,.4]),
        _profil("axe","fond_axe",1.0,.5,.4,.7,.2,1.6,1.5,.1,[1.0,.85,1.0,.55])],
        "zones":[
        _zone("akwa_marche","Marché","marche",-35,35,-28,27),
        _zone("akwa_bureaux","Bureaux","bureaux",-35,35,-90,-28),
        _zone("akwa_habitations","Habitations","habitations",-35,35,27,90),
        _zone("akwa_axe","Chaussée du boulevard","axe",-4,4,-90,90),
        _zone("akwa_carrefour_nord","Carrefour nord","axe",-29,29,-89,-81),
        _zone("akwa_carrefour_sud","Carrefour sud","axe",-29,29,81,89)]}

static func _profil(id: String, fond: String, niveau: float, voix: float, marche: float, pluie: float, nature: float, klaxons: float, motos: float, animaux: float, vie: Array) -> Dictionary:
    return {"id":id,"nom":PROFILS[id],"fond":fond,"niveau":niveau,"voix":voix,"marche":marche,"pluie":pluie,"nature":nature,
        "klaxons":klaxons,"motos":motos,"animaux":animaux,"matin":vie[0],"jour":vie[1],"soir":vie[2],"nuit":vie[3]}

static func _zone(id: String, nom: String, profil: String, ouest: int, est: int, nord: int, sud: int) -> Dictionary:
    return {"id":id,"nom":nom,"quartier":id.get_slice("_",0),"profil":profil,"dessus":profil=="axe","ouest":ouest,"est":est,"nord":nord,"sud":sud}

static func schema() -> Array:
    return [
        {"id":"actif","titre":"Un son différent dans chaque zone","type":"bool"},
        {"id":"fondu","titre":"Distance de passage d'une zone à l'autre (m)","type":"nombre","min":2,"max":60,"pas":1},
        {"id":"profils","titre":"Ambiances","type":"liste","nom":"nom","champs":[
            {"id":"nom","titre":"Nom affiché","type":"texte","max":40},
            {"id":"fond","titre":"Fond sonore","type":"choix","choix":FONDS},
            {"id":"niveau","titre":"Volume du fond","type":"pourcent"},
            {"id":"voix","titre":"Volume des voix","type":"pourcent"},
            {"id":"marche","titre":"Volume du marché","type":"pourcent"},
            {"id":"pluie","titre":"Volume de la pluie","type":"pourcent","aide":"Fort sous les tôles, plus faible entre les immeubles"},
            {"id":"nature","titre":"Volume des insectes, grenouilles et oiseaux","type":"pourcent"},
            {"id":"klaxons","titre":"Klaxons, par rapport au réglage général","type":"nombre","min":0.0,"max":3.0,"pas":.05,"entier":false},
            {"id":"motos","titre":"Motos-taxis, par rapport au réglage général","type":"nombre","min":0.0,"max":3.0,"pas":.05,"entier":false},
            {"id":"animaux","titre":"Chiens et coqs gardés","type":"pourcent"},
            {"id":"matin","titre":"Vie de la zone le matin (07:00)","type":"pourcent"},
            {"id":"jour","titre":"Vie de la zone en journée (13:00)","type":"pourcent"},
            {"id":"soir","titre":"Vie de la zone le soir (19:30)","type":"pourcent"},
            {"id":"nuit","titre":"Vie de la zone la nuit (00:00 à 04:30)","type":"pourcent"}]},
        {"id":"zones","titre":"Zones sur la carte","type":"liste","nom":"nom","champs":[
            {"id":"nom","titre":"Nom affiché","type":"texte","max":40},
            {"id":"quartier","titre":"Quartier","type":"choix","choix":QUARTIERS},
            {"id":"profil","titre":"Ambiance","type":"choix","choix":PROFILS},
            {"id":"dessus","titre":"Passe devant les zones qu'elle traverse","type":"bool","aide":"Pour une grande rue au milieu d'un quartier"},
            {"id":"ouest","titre":"Limite ouest (m)","type":"nombre","min":-5000,"max":5000,"pas":1},
            {"id":"est","titre":"Limite est (m)","type":"nombre","min":-5000,"max":5000,"pas":1},
            {"id":"nord","titre":"Limite nord (m)","type":"nombre","min":-5000,"max":5000,"pas":1},
            {"id":"sud","titre":"Limite sud (m)","type":"nombre","min":-5000,"max":5000,"pas":1}]}
    ]

static func coherence(v: Dictionary) -> String:
    for z in v.zones:
        if z.ouest>=z.est or z.nord>=z.sud:
            return "%s : l'ouest doit précéder l'est, et le nord le sud." % z.nom
    return ""
