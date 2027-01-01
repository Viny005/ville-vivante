extends RefCounted
## Configuration modifiable en jeu, indépendante des sauvegardes de progression.
## Les slots et IDs de rencontre restent stables. Aucun code n'est exécuté
## depuis le fichier. Toute valeur est validée avant écriture/application.
const Director = preload("res://encounters.gd")
const Conditions = preload("res://city_conditions.gd")
const Weather = preload("res://weather.gd")
const Graphismes = preload("res://reglages/graphismes.gd")
const Visuels = preload("res://reglages_visuels.gd")
const Registre = preload("res://reglages/registre.gd")
const Vehicules = preload("res://reglages/vehicules.gd")
const VERSION := 3
const MAX_BYTES := 256000
const FILE := "user://ville_vivante_config.json"
## Enseignes fictives de la rue, dans l'ordre des lots. Chacune est modifiable.
const DEFAULT_SIGNS := ["IMMEUBLE K.", "SNACK DU COIN", "SERVICES", "TÉLÉPHONIE", "PAPETERIE", "AUDIO PHOTO", "ATELIER BÉA", "LIBRAIRIE", "CAFÉ", "PRESSING", "BUREAUX", "TOUR BLEUE", "BOULANGERIE", "PIÈCES ET SERVICES", "CHEZ LOUISE", "OPTICIEN", "ALIMENTATION"]
const DEFAULT_NAMES := ["Maya","Idriss","Nadia"]
var data: Dictionary
var last_error := ""
var last_error_path: Array = []   ## [module, champ, ...] quand la faute vient d'un module

func _init() -> void:
    data = defaults()

static func defaults() -> Dictionary:
    var events: Array = Director.CATALOG.duplicate(true)
    for event in events:
        event["days"] = event.get("days",[0,1,2,3,4,5,6])
        for option in ["dark","open","unique"]:
            event[option] = event.get(option,false)
        event["enabled"] = true
    return {"version":VERSION,"names":DEFAULT_NAMES.duplicate(),"day_minutes":60,
        "probe_gap":Director.PROBE_GAP,"global_gap":Director.GLOBAL_GAP,
        "speaker_gap":Director.SPEAKER_GAP,"events":events,"weather":Weather.defaults(),
        "graphics":Graphismes.defaults(),
        "architecture":{"detailed":true,"grime":.55,"signs":DEFAULT_SIGNS.duplicate()},
        "visuals":Visuels.defaults(),"modules":Registre.defaults()}

func _number(value: Variant, lo: float, hi: float, integer: bool = true) -> bool:
    return (value is int or value is float) and is_finite(float(value)) and float(value)>=lo and float(value)<=hi and (not integer or float(value)==floorf(float(value)))

func _word(value: Variant, max_length: int) -> bool:
    if not (value is String) or value.strip_edges().is_empty() or value.length()>max_length:
        return false
    for i in value.length():
        if value.unicode_at(i)<32 or value.unicode_at(i)==127:
            return false
    return true

func _upgrade(candidate: Dictionary) -> Dictionary:
    var upgraded := candidate.duplicate(true)
    if upgraded.get("version")==1:
        upgraded["weather"] = Weather.defaults()
        upgraded["version"] = 2
    # Section ajoutée sans changer de version : un ancien fichier reçoit les
    # valeurs par défaut, y compris pour les réglages apparus depuis.
    if not upgraded.has("graphics"):
        upgraded["graphics"] = {}
    if upgraded.graphics is Dictionary:
        upgraded.graphics.merge(Graphismes.defaults())
    # Ajouts compatibles : un profil plus ancien reçoit les valeurs par défaut.
    if not upgraded.has("architecture"):
        upgraded["architecture"] = defaults().architecture
    if upgraded.get("weather") is Dictionary:
        for key in ["start_day","season"]:
            if not upgraded.weather.has(key):
                upgraded.weather[key] = Weather.defaults()[key]
    # Ajout compatible : un profil antérieur reçoit les valeurs par défaut.
    if not upgraded.has("visuals"):
        upgraded["visuals"] = Visuels.defaults()
    if upgraded.get("version")==2:
        # Les réglages de la version 2 sont gardés ; les modules partent des
        # valeurs auparavant écrites dans le code. La flotte et le champ de
        # vision, déjà réglables dans certains profils version 2, sont transférés.
        upgraded["modules"] = Registre.defaults()
        upgraded.modules.vehicules = Vehicules.reprendre(candidate.get("visuals"))
        var graphiques: Variant = candidate.get("graphics")
        if graphiques is Dictionary and _number(graphiques.get("champ"),50,100):
            upgraded.modules.joueur.champ = int(graphiques.champ)
        upgraded["version"] = 3
    return upgraded

func validate(candidate: Dictionary) -> String:
    last_error_path = []
    candidate = _upgrade(candidate)
    if candidate.get("version")!=VERSION:
        return "Version de configuration inconnue."
    var names: Variant = candidate.get("names")
    if not (names is Array) or names.size()!=DEFAULT_NAMES.size():
        return "Trois noms de protagonistes sont requis."
    for name in names:
        if not _word(name,40):
            return "Chaque nom doit contenir 1 à 40 caractères, sans retour à la ligne."
    if not _number(candidate.get("day_minutes"),15,240) or not _number(candidate.get("probe_gap"),1,1440) or not _number(candidate.get("global_gap"),0,10080) or not _number(candidate.get("speaker_gap"),0,10080):
        return "Les durées sont hors limites."
    var weather: Variant = candidate.get("weather")
    if not (weather is Dictionary) or weather.get("mode") not in Weather.MODES:
        return "Mode météo invalide."
    if not _number(weather.get("seed"),0,1000000) or not _number(weather.get("episode_minutes"),30,720) or not _number(weather.get("max_drops"),0,800):
        return "Graine, durée de l'épisode ou nombre de gouttes invalides."
    for field in ["rain_chance","storm_chance","intensity","wetness","wind"]:
        if not _number(weather.get(field),0,1,false):
            return "Les intensités météo doivent être comprises entre 0 et 100 %."
    if not _number(weather.get("fog"),0,.03,false) or not _number(weather.get("traffic_factor"),.4,1,false):
        return "Le brouillard ou le ralentissement est hors limites."
    if not _number(weather.get("start_day"),1,365):
        return "Le jour de départ doit être compris entre 1 et 365."
    for flag in ["rain_visible","puddles","season"]:
        if not (weather.get(flag) is bool):
            return "Option visuelle météo invalide."
    var erreur_graphique := Graphismes.valider(candidate.get("graphics"))
    if not erreur_graphique.is_empty():
        return erreur_graphique
    var architecture: Variant = candidate.get("architecture")
    if not (architecture is Dictionary) or not (architecture.get("detailed") is bool) or not _number(architecture.get("grime"),0,1,false):
        return "Réglages d'architecture invalides."
    var signs: Variant = architecture.get("signs")
    if not (signs is Array) or signs.size()!=DEFAULT_SIGNS.size():
        return "Une enseigne est requise pour chaque immeuble."
    for sign_text in signs:
        if not _word(sign_text,32):
            return "Chaque enseigne doit contenir 1 à 32 caractères."
    var visual_error := Visuels.validate(candidate.get("visuals"))
    if not visual_error.is_empty():
        return visual_error
    var events: Variant = candidate.get("events")
    if not (events is Array) or events.size()!=Director.CATALOG.size():
        return "Le catalogue des rencontres doit conserver ses identifiants."
    for i in events.size():
        var event: Variant = events[i]
        if not (event is Dictionary) or event.get("id")!=Director.CATALOG[i].id or not Conditions.PROFILES.has(event.get("zone")):
            return "Identifiant ou zone de rencontre invalide."
        if not _number(event.get("start"),0,1439) or not _number(event.get("end"),0,1439) or not _number(event.get("gap"),0,525600) or not _number(event.get("chance"),0,1,false):
            return "Horaires, fréquence ou probabilité de rencontre invalides."
        var days: Variant = event.get("days")
        if not (days is Array) or days.is_empty() or days.size()>7:
            return "Sélectionner au moins un jour par rencontre."
        var seen := {}
        for day in days:
            if not _number(day,0,6) or seen.has(int(day)):
                return "Les jours doivent être uniques, de 0 à 6."
            seen[int(day)] = true
        for option in ["dark","open","unique","enabled"]:
            if not (event.get(option) is bool):
                return "Option de rencontre invalide."
        for field in ["line","accept","decline"]:
            if not _word(event.get(field),280):
                return "Chaque réplique doit contenir 1 à 280 caractères."
    return Registre.valider(candidate.get("modules",{}),last_error_path)

func apply(candidate: Dictionary) -> bool:
    candidate = _upgrade(candidate)
    last_error = validate(candidate)
    if not last_error.is_empty():
        return false
    var normalized := defaults()
    # Seuls les champs du schéma entrent dans la configuration active.
    normalized.names = candidate.names.map(func(value): return value.strip_edges())
    for key in ["day_minutes","probe_gap","global_gap","speaker_gap"]:
        normalized[key] = int(candidate[key])
    for i in normalized.events.size():
        for key in normalized.events[i]:
            normalized.events[i][key] = candidate.events[i][key]
        for key in ["start","end","gap"]:
            normalized.events[i][key] = int(normalized.events[i][key])
        normalized.events[i].days = normalized.events[i].days.map(func(day): return int(day))
        normalized.events[i].chance = float(normalized.events[i].chance)
    for key in normalized.weather:
        normalized.weather[key] = candidate.weather[key]
        if key in ["seed","episode_minutes","max_drops","start_day"]:
            normalized.weather[key] = int(normalized.weather[key])
        elif key in ["rain_chance","storm_chance","intensity","wetness","wind","fog","traffic_factor"]:
            normalized.weather[key] = float(normalized.weather[key])
    normalized.graphics = Graphismes.normaliser(candidate.graphics)
    normalized.architecture = {"detailed":candidate.architecture.detailed,"grime":float(candidate.architecture.grime),
        "signs":candidate.architecture.signs.map(func(value): return value.strip_edges())}
    normalized.visuals = Visuels.normalize(candidate.visuals)
    normalized.modules = Registre.normaliser(candidate.get("modules",{}))
    data = normalized.duplicate(true)
    return true

func load_file(path: String = FILE) -> bool:
    if not FileAccess.file_exists(path):
        return true
    var candidate: Variant = _read_profile(path)
    return candidate != null and apply(candidate)

func _read_profile(path: String) -> Variant:
    var stream := FileAccess.open(path,FileAccess.READ)
    if stream==null or stream.get_length()>MAX_BYTES:
        last_error = "Fichier de configuration inaccessible ou trop volumineux."
        return null
    var candidate: Variant = JSON.parse_string(stream.get_as_text())
    stream.close()
    if not (candidate is Dictionary):
        last_error = "Fichier de configuration illisible."
        return null
    return candidate

# Les rencontres et les lignes des modules peuvent changer de place.
# Ne jamais recréer une ligne supprimée ni transférer ses options à une autre.
func _keep_unknown(output: Variant, previous: Variant) -> void:
    if output is Dictionary and previous is Dictionary:
        for key in previous:
            if not output.has(key):
                output[key] = previous[key]
            else:
                _keep_unknown(output[key], previous[key])
    elif output is Array and previous is Array:
        var by_id := {}
        for row in previous:
            if row is Dictionary and row.get("id") is String:
                by_id[row.id] = row
        for row in output:
            if row is Dictionary and by_id.has(row.get("id")):
                _keep_unknown(row, by_id[row.id])

func save_file(path: String = FILE) -> bool:
    # F2 enregistre depuis une nouvelle instance. Le profil cible est la
    # seule source des options inconnues, même après réinitialisation de F2.
    var output := data.duplicate(true)
    if FileAccess.file_exists(path):
        var previous: Variant = _read_profile(path)
        if previous == null:
            return false
        _keep_unknown(output, previous)
    var content := JSON.stringify(output,"  ")
    if content.to_utf8_buffer().size() > MAX_BYTES:
        content = JSON.stringify(output)
        if content.to_utf8_buffer().size() > MAX_BYTES:
            last_error = "Configuration trop volumineuse ; ancien fichier conservé."
            return false
    # Ne pas effacer l'ancien fichier si l'écriture ou le remplacement échoue.
    var temporary := path+".tmp"
    var stream := FileAccess.open(temporary,FileAccess.WRITE)
    if stream==null:
        last_error = "Impossible d'écrire la configuration."
        return false
    stream.store_string(content)
    stream.flush()
    var error := stream.get_error()
    stream.close()
    if error!=OK or DirAccess.rename_absolute(temporary,path)!=OK:
        DirAccess.remove_absolute(temporary)
        last_error = "Échec de l'enregistrement ; ancien fichier conservé."
        return false
    last_error = ""
    return true
