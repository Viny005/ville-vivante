extends RefCounted
## Qui parle quoi, et dans quelle langue se tient une conversation. Le profil
## d'un habitant vient de la graine de la ville et des parts choisies dans F2,
## jamais de son prénom, de son quartier, de son métier ou de son origine.
const Settings = preload("res://reglages/langues.gd")
const Population = preload("res://residents/population.gd")
const FRENCH := "francais"
const HERO_IDS := ["maya", "idriss", "nadia"]
const LEVELS := {"non":0, "un_peu":1, "bien":2}
const LISTS := ["aborder", "reactions", "vente", "articles", "recits", "paroles"]
## À aisance égale, la situation choisit : du plus au moins attendu.
const HABITS := {
    "amis":["camfranglais", "francais", "pidgin", "anglais"],
    "etal":["pidgin", "francais", "camfranglais", "anglais"],
    "":["francais", "camfranglais", "pidgin", "anglais"]
}

signal configured

var settings: Dictionary
var seed_value := 0
var _lines := {}              # "liste/id" -> traductions

func _init() -> void:
    setup(0, Settings.defaults())

func setup(seed_number: int, values: Dictionary) -> void:
    seed_value = seed_number
    settings = values
    _lines.clear()
    for list in LISTS:
        for item in values[list]:
            _lines[list+"/"+item.id] = item
    configured.emit()

func profile(id: int) -> Dictionary:
    var total := 0.0
    for item in settings.profils:
        total += float(item.part)
    var draw := Population.roll(seed_value, id, 91)*total
    for item in settings.profils:
        draw -= float(item.part)
        if draw < 0.0:
            return item
    return settings.profils[0]

## Protagoniste joué : 0 Maya, 1 Idriss, 2 Nadia.
func hero(who: int) -> Dictionary:
    var id: String = HERO_IDS[clampi(who, 0, HERO_IDS.size()-1)]
    for candidate in settings.protagonistes:
        if candidate.id == id:
            return candidate
    # Profil absent : aucune langue connue, la scène continue par gestes.
    return {}

static func level(person: Dictionary, language: String) -> int:
    return LEVELS.get(person.get(language, "non"), 0)

## Langue que les deux comprennent, d'abord celle où ils sont le plus à l'aise ;
## à égalité, celle de la personne qui parle, puis celle de la situation.
## "" sans langue commune.
static func common(speaker: Dictionary, listener: Dictionary, place: String = "") -> String:
    var best := ""
    var score := 0
    for language in HABITS[place]:
        var mine := level(speaker, language)
        var yours := level(listener, language)
        var value := mini(mine, yours)*100+(mine+yours)*10+mine
        if mini(mine, yours) > 0 and value > score:
            score = value
            best = language
    return best

## Langue du cri ou de la réaction, quand personne n'est visé.
static func own(person: Dictionary) -> String:
    return common(person, person)

## Celui qui répond passe parfois à une autre langue que les deux parlent bien.
func reply_language(language: String, speaker: Dictionary, listener: Dictionary, chance: float) -> String:
    if chance < float(settings.alternance):
        for other in HABITS.amis:
            if other != language and level(speaker, other) == 2 and level(listener, other) == 2:
                return other
    return language

## Deux paroles de vie de rue. La seconde peut être mise en attente telle quelle.
## Une traduction manquante ne change pas la langue commune de l'échange.
func exchange(scene: Dictionary, speaker: Dictionary, listener: Dictionary, chance: float) -> Array[Dictionary]:
    var language := common(speaker.langues, listener.langues, "amis")
    var reply := reply_language(language, listener.langues, speaker.langues, chance)
    var key := "paroles/"+str(scene.id)
    var first := render(key+"_1", scene.ligne_1, language, {"prenom":listener.prenom})
    var second := render(key+"_2", scene.ligne_2, reply, {"prenom":speaker.prenom})
    first.id = speaker.id
    second.id = listener.id
    return [first, second]

func translated(key: String, french: String, language: String) -> String:
    var text := str(_lines.get(key, {}).get(language, ""))
    return french if text.strip_edges().is_empty() else text

## Réplique complète, suivie de sa version française si l'atelier le demande.
## values : ce que remplacent les accolades, dans la langue parlée.
func say(key: String, french: String, language: String, values: Dictionary = {}, french_values: Dictionary = values) -> String:
    return render(key, french, language, values, french_values).replique

## Conserver ce dictionnaire jusque dans la file des réponses différées.
## La langue vide désigne un geste, même si sa description est en français.
func render(key: String, french: String, language: String, values: Dictionary = {}, french_values: Dictionary = values) -> Dictionary:
    if language.is_empty():
        return {"langue":"", "replique":settings.gestes}
    var original := _first_upper(french.format(french_values))
    var translation := translated(key, "", language)
    if language == FRENCH or translation.is_empty() or original.is_empty():
        return {"langue":FRENCH, "replique":original}
    var words := _first_upper(translation.format(values))
    var shown: bool = settings.traduction == "toutes" or (settings.traduction == "anglais_pidgin" and language != "camfranglais")
    if shown and words != original:
        words = "%s (%s)" % [words, original]
    return {"langue":language, "replique":words}

static func _first_upper(text: String) -> String:
    return text.left(1).to_upper()+text.substr(1)
