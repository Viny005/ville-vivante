extends RefCounted
## Patrouilles à pied. Le nombre d'agents par niveau est dans consequences.gd.
## Règles fictives : personne n'est blessé et aucune procédure réelle n'est décrite.
const CLE := "patrouilles"
const TITRE := "Patrouilles"

static func defaults() -> Dictionary:
    return {
        "equipe":"mixte", "visibles":3, "ronde_intervalle":40, "ronde_duree":18, "vue":18, "angle":120, "nuit":.55, "pluie":.4,
        "reconnaitre":3.0, "controle":7, "apaise":2, "repit":60, "poursuite":12,
        "phrases":[
            _p("calme", "Bonjour. Tout va bien par ici ?"),
            _p("controle", "Bonjour. Contrôle, reste là une minute."),
            _p("regle", "C'est en ordre. Pas de désordre, on se comprend ?"),
            _p("convoque", "Ton nom circule. Va te présenter au poste, ça s'arrangera."),
            _p("fuite", "Eh ! Arrête-toi !"),
            _p("rattrape", "Doucement. On va parler tranquillement."),
            _p("perdu", "On l'a perdu. On continue la ronde.")
        ]
    }

static func _p(id: String, words: String) -> Dictionary:
    return {"id":id, "texte":words}

static func schema() -> Array:
    return [
        {"id":"equipe", "titre":"Agents en patrouille", "type":"choix", "choix":{"mixte":"Femmes et hommes", "femmes":"Femmes", "hommes":"Hommes"}},
        _n("visibles", "Agents visibles au plus", 0, 6), _n("ronde_intervalle", "Une ronde toutes les (minutes de jeu)", 5, 1440),
        _n("ronde_duree", "Durée d'une ronde (minutes de jeu)", 1, 1440), _n("vue", "Distance de vue (mètres)", 3, 60),
        _n("angle", "Angle de vue (degrés)", 30, 360),
        {"id":"nuit", "titre":"Vue restante la nuit hors des lampadaires", "type":"pourcent"},
        {"id":"pluie", "titre":"Vue perdue sous forte pluie", "type":"pourcent"},
        {"id":"reconnaitre", "titre":"Temps pour te reconnaître (secondes)", "type":"nombre", "min":.5, "max":30, "pas":.5, "entier":false},
        _n("controle", "Durée d'un contrôle (secondes)", 2, 60), _n("apaise", "Niveau le plus haut réglé par un contrôle accepté", 0, 5),
        _n("repit", "Répit après un contrôle (minutes de jeu)", 0, 1440), _n("poursuite", "Durée d'une poursuite (secondes)", 0, 120),
        {"id":"phrases", "titre":"Phrases des agents", "type":"liste", "nom":"id", "champs":[{"id":"texte", "titre":"Phrase", "type":"texte", "max":200}]}
    ]

static func _n(id: String, title: String, low: int, high: int) -> Dictionary:
    return {"id":id, "titre":title, "type":"nombre", "min":low, "max":high, "pas":1}

static func coherence(v: Dictionary) -> String:
    # Sans pause entre deux rondes, le calme ne ferait plus jamais retomber les recherches.
    return "La durée d'une ronde doit être plus courte que son intervalle." if v.ronde_duree >= v.ronde_intervalle else ""
