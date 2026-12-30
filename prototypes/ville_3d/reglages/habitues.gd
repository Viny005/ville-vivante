extends RefCounted

const CLE := "habitues"
const TITRE := "Les habitués d’Akwa"
const PERIODES := ["Matin", "Après-midi", "Soir"]
# Les clés restent les mêmes si une réplique est réécrite.
const RECITS := {
    "radio": ["Je cherche un vieux poste.", "Papa passait à la radio.", "Sa voix est sur la cassette !"],
    "maillot": ["Je recouds un maillot.", "Le neuf porte le numéro 8.", "Ma fille reprend mon numéro."],
    "pirogue": ["Je taille du bois léger.", "J’ai peint la coque en bleu.", "Ma pirogue tient dans la main."],
    "photo": ["Je trie les photos de maman.", "Tiens, le vieux cinéma !", "Elle y vendait les billets."],
    "pain": ["Je garde deux pains de côté.", "Le car de Bafang a du retard.", "Mes jumeaux sont rentrés !"],
    "craie": ["On m’a donné de la craie.", "On a repeint le mur en noir.", "Le cours du soir commence."],
    "mangue": ["Je garde les noyaux.", "Les pots sont sur le balcon.", "Un manguier pour chaque cour !"],
    "filet": ["J’ai trouvé de la ficelle.", "On répare le filet troué.", "Enfin un but sans dispute !"],
    "cle": ["Une clé traîne à mon étal.", "Un ruban vert y est noué.", "Le tailleur a rouvert !"],
    "pagne": ["Il reste un bout de pagne.", "Ma sœur prend les mesures.", "La poupée a sa robe de fête."],
    "velo": ["Je regonfle deux pneus.", "La selle est encore trop haute.", "Mon petit roule sans aide !"],
    "carte": ["Je dessine le pont du Wouri.", "Un timbre pour Libreville.", "Mon frère va revoir Douala."]
}

static func inscrire() -> void:
    var modules := preload("res://reglages/registre.gd").modules()
    for module in modules:
        if module.CLE == CLE:
            return
    modules.append(load("res://reglages/habitues.gd"))

static func defaults() -> Dictionary:
    var valeurs := {"appel":"Appeler", "retour":"Retour", "fini":"Récit complet"}
    for nom in RECITS:
        for i in PERIODES.size():
            valeurs[nom + str(i)] = RECITS[nom][i]
    return valeurs

static func schema() -> Array:
    var champs := []
    for cle in ["appel", "retour", "fini"]:
        champs.append({"id":cle, "titre":cle.capitalize(), "type":"texte", "max":20})
    for nom in RECITS:
        for i in PERIODES.size():
            champs.append({"id":nom + str(i), "titre":nom.capitalize() + " · " + PERIODES[i],
                "type":"texte", "max":32})
    return champs

static func coherence(valeurs: Dictionary) -> String:
    var vus := {}
    for nom in RECITS:
        for i in PERIODES.size():
            var texte: String = valeurs[nom + str(i)].strip_edges()
            if texte.is_empty() or vus.has(texte):
                return "Chaque indice doit avoir un texte distinct."
            vus[texte] = true
    return ""
