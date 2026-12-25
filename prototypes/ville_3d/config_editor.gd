extends PanelContainer
## Atelier de réglages local, ouvert volontairement par F2.
signal apply_requested(draft: Dictionary)
signal close_requested
const Config = preload("res://game_config.gd")
const Rendu = preload("res://rendu.gd")
const Visuels = preload("res://reglages_visuels.gd")
const EVENT_TITLES := ["Indication dans le quartier d'affaires","Service de jour","Invitation en soirée","Retour de nuit","Rue sombre","Livraison du week-end","Rencontre unique"]
var name_fields: Array[LineEdit] = []
var duration_fields: Dictionary = {}
var weather_fields: Dictionary = {}
var graphics_fields: Dictionary = {}
var architecture_fields: Dictionary = {}
var sign_fields: Array[LineEdit] = []
var event_fields: Array[Dictionary] = []
var visual_fields: Dictionary = {}
var form: VBoxContainer
var feedback: Label
var draft: Dictionary
var closing: Button

func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    offset_left = 100
    offset_top = 30
    offset_right = -100
    offset_bottom = -30
    var style := StyleBoxFlat.new()
    style.bg_color = Color("#192525")
    style.set_corner_radius_all(12)
    style.content_margin_left = 18
    style.content_margin_right = 18
    style.content_margin_top = 14
    style.content_margin_bottom = 14
    add_theme_stylebox_override("panel",style)
    var stack := VBoxContainer.new()
    add_child(stack)
    var title := Label.new()
    title.text = "Atelier de configuration • Ville Vivante"
    title.add_theme_font_size_override("font_size",24)
    stack.add_child(title)
    var info := Label.new()
    info.text = "Réglages locaux. Les identifiants, les missions et les personnages existants restent inchangés."
    info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    stack.add_child(info)
    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    stack.add_child(scroll)
    form = VBoxContainer.new()
    form.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    form.add_theme_constant_override("separation",8)
    scroll.add_child(form)
    feedback = Label.new()
    feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    stack.add_child(feedback)
    var actions := HBoxContainer.new()
    stack.add_child(actions)
    var save := Button.new()
    save.text = "Enregistrer"
    save.pressed.connect(_submit)
    actions.add_child(save)
    closing = Button.new()
    closing.text = "Fermer sans appliquer"
    closing.pressed.connect(func(): close_requested.emit())
    actions.add_child(closing)
    var reset := Button.new()
    reset.text = "Rétablir les réglages par défaut"
    reset.pressed.connect(func(): populate(Config.defaults()))
    actions.add_child(reset)
    hide()

func _label(parent: Control, message: String, size: int = 16) -> Label:
    var node := Label.new()
    node.text = message
    node.add_theme_font_size_override("font_size",size)
    node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    parent.add_child(node)
    return node

func _field(parent: Control, title: String, value: String, limit: int = 280) -> LineEdit:
    _label(parent,title)
    var control := LineEdit.new()
    control.text = value
    control.max_length = limit
    control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    parent.add_child(control)
    return control

func _number(parent: Control, title: String, value: float, lo: float, hi: float, step: float = 1.0) -> SpinBox:
    _label(parent,title)
    var control := SpinBox.new()
    control.min_value = lo
    control.max_value = hi
    control.step = step
    control.value = value
    control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    parent.add_child(control)
    return control

func _flag(parent: Control, title: String, checked: bool) -> CheckBox:
    var control := CheckBox.new()
    control.text = title
    control.button_pressed = checked
    parent.add_child(control)
    return control

func _time_string(minute: int) -> String:
    return "%02d:%02d" % [int(minute/60),minute%60]

func _parse_time(value: String) -> int:
    var parts := value.strip_edges().split(":")
    if parts.size()!=2 or not parts[0].is_valid_int() or not parts[1].is_valid_int():
        return -1
    var hour := int(parts[0])
    var minute := int(parts[1])
    return hour*60+minute if hour>=0 and hour<=23 and minute>=0 and minute<=59 else -1

func populate(data: Dictionary) -> void:
    draft = data.duplicate(true)
    for child in form.get_children():
        form.remove_child(child)
        child.queue_free()
    name_fields.clear()
    duration_fields.clear()
    weather_fields.clear()
    graphics_fields.clear()
    architecture_fields.clear()
    sign_fields.clear()
    event_fields.clear()
    visual_fields.clear()
    feedback.text = ""
    _label(form,"Personnages principaux",20)
    for i in draft.names.size():
        name_fields.append(_field(form,"Protagoniste %d" % (i+1),draft.names[i],40))
    _label(form,"Temps et rythme des rencontres",20)
    duration_fields["day_minutes"] = _number(form,"Durée réelle d'une journée (minutes)",draft.day_minutes,15,240)
    duration_fields["probe_gap"] = _number(form,"Intervalle de tirage (minutes du jeu)",draft.probe_gap,1,1440)
    duration_fields["global_gap"] = _number(form,"Repos global entre rencontres (minutes du jeu)",draft.global_gap,0,10080)
    duration_fields["speaker_gap"] = _number(form,"Repos d'un même passant (minutes du jeu)",draft.speaker_gap,0,10080)
    _label(form,"Météo et ambiance",20)
    var modes := OptionButton.new()
    for key in ["auto","clear","rain","storm"]:
        modes.add_item({"auto":"Automatique","clear":"Ciel dégagé","rain":"Pluie","storm":"Orage"}[key])
        modes.set_item_metadata(modes.item_count-1,key)
        if key==draft.weather.mode:
            modes.select(modes.item_count-1)
    _label(form,"Météo du monde")
    form.add_child(modes)
    weather_fields["mode"] = modes
    weather_fields["seed"] = _number(form,"Graine de génération",draft.weather.seed,0,1000000)
    weather_fields["episode_minutes"] = _number(form,"Durée d'un épisode (minutes du jeu)",draft.weather.episode_minutes,30,720)
    for field in ["rain_chance","storm_chance","intensity","wetness","wind","traffic_factor"]:
        var captions := {"rain_chance":"Chance de pluie par épisode (%)","storm_chance":"Chance d'orage si pluie (%)","intensity":"Intensité maximale (%)","wetness":"Humidité du sol (%)","wind":"Vent (%)","traffic_factor":"Vitesse relative des voitures sous forte pluie (%)"}
        weather_fields[field] = _number(form,captions[field],draft.weather[field]*100.0,40 if field=="traffic_factor" else 0,100,.1)
    weather_fields["fog"] = _number(form,"Brouillard supplémentaire (×1000)",draft.weather.fog*1000.0,0,30,.1)
    weather_fields["max_drops"] = _number(form,"Budget maximal de gouttes",draft.weather.max_drops,0,800)
    weather_fields["rain_visible"] = _flag(form,"Afficher les gouttes",draft.weather.rain_visible)
    weather_fields["puddles"] = _flag(form,"Afficher les flaques",draft.weather.puddles)
    _label(form,"Graphismes",20)
    for key in Rendu.OPTIONS:
        graphics_fields[key] = _flag(form,Rendu.OPTIONS[key].titre,draft.graphics[key])
    for key in Rendu.CHAMPS:
        var champ: Dictionary = Rendu.CHAMPS[key]
        var facteur: float = champ.get("affichage",1.0)
        graphics_fields[key] = _number(form,champ.titre,draft.graphics[key]*facteur,champ.min*facteur,champ.max*facteur,champ.pas)
    weather_fields["start_day"] = _number(form,"Jour de l'année au départ (1 à 365)",draft.weather.start_day,1,365)
    weather_fields["season"] = _flag(form,"Pluies selon les saisons de Douala (remplace la chance de pluie)",draft.weather.season)
    _label(form,"Rue et architecture",20)
    architecture_fields["detailed"] = _flag(form,"Bâtiments et arbres détaillés (au prochain lancement)",draft.architecture.detailed)
    architecture_fields["grime"] = _number(form,"Usure des façades (%)",draft.architecture.grime*100.0,0,100,1)
    for i in draft.architecture.signs.size():
        sign_fields.append(_field(form,"Enseigne %d" % (i+1),draft.architecture.signs[i],32))
    _populate_visuals()
    _label(form,"Rencontres spontanées",20)
    _label(form,"Jours : 0 = lundi, 6 = dimanche. Des heures identiques signifient toute la journée. Les probabilités s'appliquent uniquement aux tirages éligibles.")
    for i in draft.events.size():
        var event: Dictionary = draft.events[i]
        form.add_child(HSeparator.new())
        _label(form,EVENT_TITLES[i],18)
        var controls := {}
        controls["enabled"] = _flag(form,"Activer cette rencontre",event.enabled)
        var zone := OptionButton.new()
        for key in ["bureaux","commerces","cour"]:
            zone.add_item({"bureaux":"Bureaux","commerces":"Commerces","cour":"Habitat"}[key])
            zone.set_item_metadata(zone.item_count-1,key)
            if key==event.zone:
                zone.select(zone.item_count-1)
        _label(form,"Secteur")
        form.add_child(zone)
        controls["zone"] = zone
        controls["start"] = _field(form,"Début (HH:MM)",_time_string(event.start),5)
        controls["end"] = _field(form,"Fin (HH:MM)",_time_string(event.end),5)
        controls["days"] = _field(form,"Jours séparés par des virgules",",".join(event.days.map(func(day): return str(day))),20)
        controls["gap"] = _number(form,"Délai de répétition (minutes du jeu)",event.gap,0,525600)
        controls["chance"] = _number(form,"Probabilité par tirage (%)",event.chance*100.0,0,100,.1)
        controls["unique"] = _flag(form,"Une seule fois dans la partie",event.unique)
        controls["dark"] = _flag(form,"Seulement dans une zone sombre la nuit",event.dark)
        controls["open"] = _flag(form,"Seulement si le secteur est ouvert",event.open)
        controls["line"] = _field(form,"Interpellation",event.line)
        controls["accept"] = _field(form,"Réponse après acceptation",event.accept)
        controls["decline"] = _field(form,"Réponse après refus",event.decline)
        event_fields.append(controls)

func _choice(parent: Control, title: String, options: Dictionary, selected: String) -> OptionButton:
    _label(parent,title)
    var control := OptionButton.new()
    for key in options:
        control.add_item(options[key])
        control.set_item_metadata(control.item_count-1,key)
        if key==selected:
            control.select(control.item_count-1)
    parent.add_child(control)
    return control

func _populate_visuals() -> void:
    var visuals: Dictionary = draft.visuals
    _label(form,"Personnages et véhicules",20)
    visual_fields["people"] = _flag(form,"Personnages détaillés",visuals.people)
    visual_fields["vehicles"] = _flag(form,"Véhicules détaillés",visuals.vehicles)
    visual_fields["drivers"] = _flag(form,"Conducteurs visibles",visuals.drivers)
    visual_fields["distance"] = _number(form,"Distance d'affichage des modèles détaillés (mètres)",visuals.distance,0,150)
    visual_fields["max_speed"] = _number(form,"Vitesse maximale des véhicules (km/h)",visuals.max_speed*3.6,7.2,72,.1)
    visual_fields["damage_factor"] = _number(form,"Fragilité des véhicules (%)",visuals.damage_factor*100.0,0,300)
    visual_fields["glass_threshold"] = _number(form,"Dégâts avant bris des vitres (%)",visuals.glass_threshold*100.0,10,100)
    var people := []
    for i in visuals.protagonists.size():
        people.append(_choice(form,"Apparence du protagoniste %d" % (i+1),Visuels.ADULTES,visuals.protagonists[i]))
    visual_fields["protagonists"] = people
    var cars := []
    for i in visuals.cars.size():
        var car: Dictionary = visuals.cars[i]
        _label(form,"Véhicule %d" % (i+1),18)
        var controls := {"plate":_field(form,"Plaque fictive",car.plate,10),"model":_choice(form,"Modèle",Visuels.VEHICULES,car.model)}
        _label(form,"Couleur de la carrosserie (le taxi détaillé reste jaune)")
        var picker := ColorPickerButton.new()
        picker.color = Color(car.color)
        picker.edit_alpha = false
        picker.custom_minimum_size = Vector2(120,32)
        form.add_child(picker)
        controls["color"] = picker
        cars.append(controls)
    visual_fields["cars"] = cars

func _collect_visuals() -> Dictionary:
    return {"people":visual_fields.people.button_pressed,"vehicles":visual_fields.vehicles.button_pressed,
        "drivers":visual_fields.drivers.button_pressed,"distance":visual_fields.distance.value,
        "max_speed":visual_fields.max_speed.value/3.6,"damage_factor":visual_fields.damage_factor.value/100.0,
        "glass_threshold":visual_fields.glass_threshold.value/100.0,
        "protagonists":visual_fields.protagonists.map(func(control): return control.get_selected_metadata()),
        "cars":visual_fields.cars.map(func(controls): return {"plate":controls.plate.text,
            "model":controls.model.get_selected_metadata(),"color":controls.color.color.to_html(false)})}

func collect() -> Dictionary:
    var result := draft.duplicate(true)
    for i in name_fields.size():
        result.names[i] = name_fields[i].text
    for key in duration_fields:
        result[key] = int(duration_fields[key].value)
    result.weather.mode = weather_fields.mode.get_selected_metadata()
    for field in ["seed","episode_minutes","max_drops"]:
        result.weather[field] = int(weather_fields[field].value)
    for field in ["rain_chance","storm_chance","intensity","wetness","wind","traffic_factor"]:
        result.weather[field] = weather_fields[field].value/100.0
    result.weather.fog = weather_fields.fog.value/1000.0
    result.weather.start_day = int(weather_fields.start_day.value)
    result.architecture.detailed = architecture_fields.detailed.button_pressed
    result.architecture.grime = architecture_fields.grime.value/100.0
    for i in sign_fields.size():
        result.architecture.signs[i] = sign_fields[i].text
    for field in ["rain_visible","puddles","season"]:
        result.weather[field] = weather_fields[field].button_pressed
    for key in Rendu.OPTIONS:
        result.graphics[key] = graphics_fields[key].button_pressed
    for key in Rendu.CHAMPS:
        result.graphics[key] = graphics_fields[key].value/float(Rendu.CHAMPS[key].get("affichage",1.0))
    result.visuals = _collect_visuals()
    for i in event_fields.size():
        var controls: Dictionary = event_fields[i]
        var event: Dictionary = result.events[i]
        event.zone = controls.zone.get_selected_metadata()
        event.start = _parse_time(controls.start.text)
        event.end = _parse_time(controls.end.text)
        event.days = []
        for raw in controls.days.text.split(","):
            var day: String = raw.strip_edges()
            event.days.append(int(day) if day.is_valid_int() else -1)
        event.gap = int(controls.gap.value)
        event.chance = controls.chance.value/100.0
        for flag in ["enabled","unique","dark","open"]:
            event[flag] = controls[flag].button_pressed
        for field in ["line","accept","decline"]:
            event[field] = controls[field].text
    return result

func _submit() -> void:
    apply_requested.emit(collect())

func error(message: String) -> void:
    feedback.text = message
