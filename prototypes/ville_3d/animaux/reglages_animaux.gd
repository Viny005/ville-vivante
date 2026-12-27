extends RefCounted
## Animaux de rue, au format commun des réglages F2. Le module reste ici tant que
## registre.gd n'est pas relié : voir docs/ANIMAUX_DE_RUE.md, « Branchement ».
const CLE := "animaux"
const TITRE := "Animaux de rue et oiseaux"
const ESPECES := {"chien":"Chien","chevre":"Chèvre","poule":"Poule","milan":"Milan noir"}

static func _r(id: String, nom: String, espece: String, dos: String, dessous: String, masque: String, tache: String, taches := 0.0) -> Dictionary:
    return {"id":id,"nom":nom,"espece":espece,"dos":dos,"dessous":dessous,"masque":masque,"tache":tache,"taches":taches}

static func defaults() -> Dictionary:
    return {"chiens":3,"chevres":3,"poules":5,"milans":2,"matin":345,"soir":1110,
        "crainte":1.0,"nuit_chiens":.65,"distance_fine":6.0,"distance_visible":90.0,
        "robes":[
        _r("fauve","Fauve","chien","#8a6440","#bfa27c","#2a201a","#e2dccf"),
        _r("noir_blanc","Noir et blanc","chien","#1c1917","#6b4a30","#120f0e","#e6e0d4",.42),
        _r("sable","Sable et blanc","chien","#b98a55","#dcc6a2","#6a4a30","#efe8da",.35),
        _r("brune","Brune","chevre","#5e4330","#2a1f18","#17110e","#ddd5c6"),
        _r("pie","Pie noire","chevre","#1b1816","#2a2420","#100e0d","#e8e2d6",.45),
        _r("claire","Claire","chevre","#b8a78c","#d8cbb4","#3a2a1e","#efe9de"),
        _r("rousse","Rousse","poule","#7a4a2a","#93683f","#1c1613","#a07238"),
        _r("noire","Noire","poule","#211d1f","#2b2526","#0c0b0e","#2c2420"),
        _r("blanche","Blanche","poule","#d8cfc0","#e8e2d6","#4a3a30","#e0cfae"),
        _r("milan_brun","Brun","milan","#4a3423","#8a6a4a","#1a1310","#c9b79a")]}

static func schema() -> Array:
    return [
        {"id":"chiens","titre":"Chiens dans la rue","type":"nombre","min":0,"max":8,"pas":1},
        {"id":"chevres","titre":"Chèvres","type":"nombre","min":0,"max":8,"pas":1},
        {"id":"poules","titre":"Poules","type":"nombre","min":0,"max":14,"pas":1},
        {"id":"milans","titre":"Milans noirs dans le ciel","type":"nombre","min":0,"max":6,"pas":1},
        {"id":"matin","titre":"Réveil des animaux","type":"heure"},
        {"id":"soir","titre":"Coucher des animaux","type":"heure"},
        {"id":"crainte","titre":"Crainte des gens (1 = normale)","type":"nombre","min":.3,"max":2.5,"pas":.1,"entier":false,"aide":"Plus haut : les animaux s'écartent de plus loin"},
        {"id":"nuit_chiens","titre":"Chiens actifs la nuit","type":"pourcent"},
        {"id":"distance_fine","titre":"Détail complet jusqu'à (m)","type":"nombre","min":2.0,"max":15.0,"pas":.5,"entier":false,"aide":"Baisser pour alléger l'affichage"},
        {"id":"distance_visible","titre":"Animaux visibles jusqu'à (m)","type":"nombre","min":30.0,"max":160.0,"pas":5.0,"entier":false},
        {"id":"robes","titre":"Pelages et plumages","type":"liste","nom":"nom","ajout":true,"min_lignes":1,"max_lignes":30,"champs":[
            {"id":"nom","titre":"Nom","type":"texte","max":40},
            {"id":"espece","titre":"Espèce","type":"choix","choix":ESPECES,"defaut":"chien"},
            {"id":"dos","titre":"Dos","type":"couleur"},
            {"id":"dessous","titre":"Ventre et pattes","type":"couleur"},
            {"id":"masque","titre":"Museau, queue ou bout des ailes","type":"couleur"},
            {"id":"tache","titre":"Taches ou collier","type":"couleur"},
            {"id":"taches","titre":"Part du corps tachetée","type":"pourcent"}]}
    ]

static func coherence(v: Dictionary) -> String:
    if int(v.soir)-int(v.matin)<120:
        return "Le coucher doit suivre le réveil d'au moins deux heures."
    return ""
