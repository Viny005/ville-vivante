extends RefCounted
## Missions créées dans l'atelier, sans code. Les étapes se suivent dans l'ordre
## de la liste ; une étape ou un choix peut continuer, sauter à une étape ou terminer.
const Passants = preload("res://reglages/passants.gd")
const CLE := "missions"
const TITRE := "Missions créées"

static func defaults() -> Dictionary:
    return {"missions":[{"id":"objet_egare","titre":"L'objet égaré","active":true,"contact":"Nadine","qui":"tous","apres":"origine","jours":[0,1,2,3,4,5,6],"debut":420,"fin":1200,
        "appel":"C'est Nadine. J'ai perdu une enveloppe avec mes attestations, sur le trottoir d'en face. Tu peux regarder ?","manque":"Appel manqué de Nadine. Rappelle-la quand tu seras disponible.",
        "recompense":1000,"rayon":2.4,"texte_fin":"Nadine a retrouvé ses attestations.",
        "etapes":[
            {"id":"chercher","but":"Chercher l'enveloppe","message":"Je suis passée côté est, un peu après le portail noir.","personne":"","trottoir":"est","cote":"chaussee","z":24.0,"recoit":"enveloppe","donne":"","exige":"","replique":"","question":"","suite":"suivante","choix":[]},
            {"id":"demander","but":"Demander à Armand","message":"Une enveloppe ? Il y en a peut-être deux. Demande à Armand, il marche souvent par là.","personne":"armand","trottoir":"est","cote":"chaussee","z":30.0,"recoit":"","donne":"","exige":"","replique":"Une dame cherchait justement ses papiers. Le nom est écrit au dos, non ?","question":"Alors, tu l'as trouvée ?","suite":"suivante","choix":[
                {"id":"lire","texte":"C'est bien ton nom au dos","resultat":"Oui, c'est la mienne ! Je suis devant le snack, côté ouest.","suite":"rendre","bonus":0},
                {"id":"poste","texte":"Je la dépose à la boutique","resultat":"D'accord, laisse-la à la boutique, Sylvie me connaît.","suite":"deposer","bonus":-500}]},
            {"id":"rendre","but":"Rendre l'enveloppe à Nadine","message":"Je suis devant le snack, côté ouest.","personne":"nadine","trottoir":"ouest","cote":"facades","z":15.0,"recoit":"","donne":"enveloppe","exige":"","replique":"Merci ! Sans ces papiers, je refaisais toute la queue.","question":"","suite":"fin","choix":[]},
            {"id":"deposer","but":"Déposer l'enveloppe chez Sylvie","message":"Laisse-la à la boutique, Sylvie me connaît.","personne":"sylvie","trottoir":"est","cote":"chaussee","z":18.0,"recoit":"","donne":"enveloppe","exige":"","replique":"Nadine ? Je la lui donne tout à l'heure.","question":"","suite":"fin","choix":[]}]}]}

static func schema() -> Array:
    return [{"id":"missions","titre":"Missions","type":"liste","nom":"titre","ajout":true,"min_lignes":0,"max_lignes":24,"champs":[
        {"id":"titre","titre":"Titre","type":"texte","max":60,"defaut":"Nouvelle mission"},
        {"id":"active","titre":"Proposée dans le jeu","type":"bool","defaut":true},
        {"id":"contact","titre":"Qui appelle","type":"texte","max":40,"defaut":"Un voisin"},
        {"id":"qui","titre":"Pour quel protagoniste","type":"choix","choix":{"tous":"N'importe lequel","0":"Protagoniste 1","1":"Protagoniste 2","2":"Protagoniste 3"}},
        {"id":"apres","titre":"Seulement après","type":"reference","liste":"missions","nom":"titre","options":{"":"Aucune condition","origine":"« Je suis devant. »"}},
        {"id":"jours","titre":"Jours","type":"jours"},
        {"id":"debut","titre":"Appel possible à partir de","type":"heure","defaut":420},
        {"id":"fin","titre":"Appel possible jusqu'à","type":"heure","defaut":1200,"aide":"Deux heures identiques : toute la journée"},
        {"id":"appel","titre":"Message à l'appel","type":"texte","defaut":"J'aurais besoin de toi. Tu peux passer ?"},
        {"id":"manque","titre":"Message d'appel manqué","type":"texte","defaut":"Rappelle-moi quand tu peux."},
        {"id":"recompense","titre":"Récompense (FCFA)","type":"nombre","min":0,"max":100000,"pas":50,"defaut":500},
        {"id":"rayon","titre":"Distance pour valider une étape (m)","type":"nombre","min":1.0,"max":6.0,"pas":.1,"entier":false,"defaut":2.4},
        {"id":"texte_fin","titre":"Message de fin","type":"texte","max":200,"defaut":"Merci pour ton aide."},
        {"id":"etapes","titre":"Étapes","type":"liste","nom":"but","ajout":true,"min_lignes":0,"max_lignes":10,"champs":[
            {"id":"but","titre":"Objectif affiché","type":"texte","max":60,"defaut":"Aller voir"},
            {"id":"message","titre":"Message pendant l'étape","type":"texte","defaut":"Je t'attends."},
            {"id":"personne","titre":"Parler à","type":"reference","module":"passants","liste":"personnes","options":{"":"Personne : aller à un endroit"}},
            {"id":"trottoir","titre":"Endroit, trottoir","type":"choix","choix":Passants.TROTTOIRS,"aide":"Ignoré si on parle à quelqu'un"},
            {"id":"cote","titre":"Endroit, bord du trottoir","type":"choix","choix":Passants.COTES},
            {"id":"z","titre":"Endroit, position nord-sud (m)","type":"nombre","min":-55.0,"max":55.0,"pas":1,"entier":false,"defaut":0.0},
            {"id":"recoit","titre":"Objet reçu","type":"reference","module":"objets","liste":"objets","options":{"":"Aucun"}},
            {"id":"donne","titre":"Objet à remettre","type":"reference","module":"objets","liste":"objets","options":{"":"Aucun"},"aide":"Doit être dans le sac"},
            {"id":"exige","titre":"Objet à avoir sur soi, sans le remettre","type":"reference","module":"objets","liste":"objets","options":{"":"Aucun"},"aide":"Par exemple un outil qui sert sur place"},
            {"id":"replique","titre":"Ce que dit la personne","type":"texte","max":200,"vide":true},
            {"id":"suite","titre":"Ensuite, s'il n'y a pas de réponse à choisir","type":"reference","liste":"etapes","nom":"but","options":{"suivante":"Étape suivante de la liste","fin":"Terminer la mission"}},
            {"id":"question","titre":"Message qui accompagne les réponses","type":"texte","max":200,"vide":true,"aide":"Envoyé par la personne qui a appelé"},
            {"id":"choix","titre":"Réponses du joueur","type":"liste","nom":"texte","ajout":true,"min_lignes":0,"max_lignes":3,"champs":[
                {"id":"texte","titre":"Réponse","type":"texte","max":60,"defaut":"D'accord"},
                {"id":"resultat","titre":"Message en retour","type":"texte","max":200,"vide":true},
                {"id":"suite","titre":"Ensuite","type":"reference","liste":"etapes","nom":"but","options":{"suivante":"Étape suivante de la liste","fin":"Terminer la mission"}},
                {"id":"bonus","titre":"Supplément ou retenue (FCFA)","type":"nombre","min":-100000,"max":100000,"pas":50,"defaut":0}]}]}]}]

static func coherence(v: Dictionary) -> String:
    var suivante := {}
    for m in v.missions:
        if m.id=="origine":
            return "Identifiant réservé."
        suivante[m.id] = m.apres
        if m.active and m.etapes.is_empty():
            return "« %s » : ajouter une étape, ou ne pas la proposer." % m.titre
        var bloquee := sans_issue(m.etapes)
        if not bloquee.is_empty():
            return "« %s » : après l'étape « %s », la mission tourne en rond sans jamais finir. Choisir une suite qui mène à la fin." % [m.titre,bloquee.but]
    for m in v.missions:
        var vus := {}
        var id: String = m.id
        while suivante.has(id):
            if vus.has(id):
                return "« %s » : ces missions s'attendent l'une l'autre." % m.titre
            vus[id] = true
            id = suivante[id]
    return ""

## Première étape d'où aucune suite ne mène à la fin, sinon {}. Toutes les étapes
## comptent, même hors du chemin : modifier une mission en cours peut y reprendre.
static func sans_issue(etapes: Array) -> Dictionary:
    var ids: Array = etapes.map(func(e): return e.id)
    var finit := {"fin":true}
    var avance := true
    while avance:   # remonter depuis la fin, d'étape en étape
        avance = false
        for i in etapes.size():
            if finit.has(ids[i]):
                continue
            var suites: Array = [etapes[i].suite] if etapes[i].choix.is_empty() else etapes[i].choix.map(func(c): return c.suite)
            for s in suites:
                if finit.has((ids[i+1] if i+1<ids.size() else "fin") if s=="suivante" else s):
                    finit[ids[i]] = true
                    avance = true
                    break
    for e in etapes:
        if not finit.has(e.id):
            return e
    return {}
