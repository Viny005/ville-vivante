extends RefCounted
## Pluie, loisirs et relations visibles dans la rue. Les horaires, dépenses et
## proportions sont des réglages de jeu, pas des statistiques sur Douala.
const CLE := "vie_rue"
const TITRE := "Vie de la rue"

static func defaults() -> Dictionary:
    return {
        "parapluies":.25, "pluie_seuil":.30, "pluie_ecart":.25, "etals":true,
        "amis_saluent":.6, "amis_duree":7, "amis_attente":90, "paroles_attente":20, "nouvelles_jours":5,
        "loisirs":[
            _loisir("boire_un_verre", "Prendre un verre", 960, 60, 1500),
            _loisir("manger_poisson", "Manger du poisson braisé", 1080, 0, 3000),
            _loisir("football", "Football", 930, 1110, 0),
            _loisir("courir", "Courir", 330, 1200, 0),
            _loisir("discuter_dehors", "Discuter devant la maison", 420, 1320, 0),
            _loisir("regarder_match", "Regarder un match", 900, 1380, 700),
            _loisir("jouer_ludo", "Jouer au ludo", 840, 1260, 0),
            _loisir("promenade", "Se promener au bord de l'eau", 900, 1140, 300),
            _loisir("repetition_chorale", "Répéter avec la chorale", 1020, 1230, 0)
        ],
        "confidences":[
            _texte("rendez_vous", "Vers {heure}, je retrouve {prenom} {lieu}."),
            _texte("couple", "{prenom} et moi, maintenant c'est sérieux."),
            _texte("rupture", "{prenom} et moi, c'est fini. On se salue, c'est tout."),
            _texte("amitie", "Avec {prenom}, on ne se quitte plus."),
            _texte("dispute", "Avec {prenom}, ça chauffe un peu en ce moment.")
        ],
        "paroles":[
            _echange("salut", "{prenom} ! On dit quoi ?", "On est là. La famille va bien ?"),
            _echange("pluie", "Viens sous l'abri, ça tombe fort.", "Et moi qui viens de laver mes habits !"),
            _echange("boire_un_verre", "On prend encore une ?", "La dernière. Demain je travaille."),
            _echange("manger_poisson", "Le piment-là, c'est pour tuer qui ?", "Mange avec le miondo, ça passe."),
            _echange("regarder_match", "L'arbitre-là a vu quoi ?", "Calme-toi, il reste du temps."),
            _echange("jouer_ludo", "Tu as compté six, j'ai vu cinq.", "Regarde bien le dé avant de parler."),
            _echange("discuter_dehors", "Tu as appris pour le voisin ?", "Raconte d'abord, doucement."),
            _echange("dispute", "Tu m'avais promis, {prenom}.", "On en reparle quand tu seras calme.")
        ]
    }

static func _loisir(id: String, title: String, opens: int, closes: int, cost: int) -> Dictionary:
    return {"id":id, "nom":title, "de":opens, "a":closes, "cout":cost, "actif":true}

static func _texte(id: String, words: String) -> Dictionary:
    return {"id":id, "texte":words}

static func _echange(id: String, first: String, second: String) -> Dictionary:
    return {"id":id, "ligne_1":first, "ligne_2":second}

static func schema() -> Array:
    return [
        {"id":"parapluies", "titre":"Habitants qui ont un parapluie", "type":"pourcent"},
        {"id":"pluie_seuil", "titre":"Pluie qui fait réagir les plus prudents", "type":"pourcent"},
        {"id":"pluie_ecart", "titre":"Pluie en plus avant que les derniers réagissent", "type":"pourcent"},
        {"id":"etals", "titre":"Montrer les étals et leurs bâches", "type":"bool"},
        {"id":"amis_saluent", "titre":"Chance que deux proches s'arrêtent en se croisant", "type":"pourcent"},
        {"id":"amis_duree", "titre":"Durée de cet arrêt (secondes)", "type":"nombre", "min":2, "max":60, "pas":1},
        {"id":"amis_attente", "titre":"Attente avant un nouvel arrêt (secondes)", "type":"nombre", "min":10, "max":3600, "pas":10},
        {"id":"paroles_attente", "titre":"Attente entre deux échanges entendus (secondes)", "type":"nombre", "min":5, "max":600, "pas":5},
        {"id":"nouvelles_jours", "titre":"Un habitant reparle d'une nouvelle pendant (jours)", "type":"nombre", "min":1, "max":30, "pas":1},
        {"id":"loisirs", "titre":"Loisirs", "type":"liste", "nom":"nom", "champs":[
            {"id":"nom", "titre":"Nom", "type":"texte", "max":60}, {"id":"de", "titre":"Début", "type":"heure"}, {"id":"a", "titre":"Fin", "type":"heure"},
            {"id":"cout", "titre":"Dépense qui freine l'envie (FCFA)", "type":"nombre", "min":0, "max":100000, "pas":100},
            {"id":"actif", "titre":"Pratiqué", "type":"bool"}]},
        {"id":"confidences", "titre":"Ce qu'un habitant raconte ({prenom}, {lieu}, {heure})", "type":"liste", "nom":"id", "champs":[
            {"id":"texte", "titre":"Phrase", "type":"texte", "max":200}]},
        {"id":"paroles", "titre":"Échanges entendus ({prenom})", "type":"liste", "nom":"id", "champs":[
            {"id":"ligne_1", "titre":"Première personne", "type":"texte", "max":160}, {"id":"ligne_2", "titre":"Réponse", "type":"texte", "max":160}]}
    ]
