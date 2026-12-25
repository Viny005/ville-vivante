extends PanelContainer
## Atelier de réglages local, ouvert volontairement par F2.
signal apply_requested(draft: Dictionary)
signal close_requested
const Config = preload("res://game_config.gd")
const EVENT_TITLES := ["Indication dans le quartier d'affaires","Service de jour","Invitation en soirée","Retour de nuit","Rue sombre","Livraison du week-end","Rencontre unique"]
var name_fields: Array[LineEdit] = []
var duration_fields: Dictionary = {}
var weather_fields: Dictionary = {}
var economy_fields: Array[Dictionary] = []
var mission_reward_field: SpinBox
var event_fields: Array[Dictionary] = []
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
    economy_fields.clear()
    event_fields.clear()
    feedback.text = ""
    _label(form,"Personnages principaux",20)
    for i in draft.names.size():
        name_fields.append(_field(form,"Protagoniste %d" % (i+1),draft.names[i],40))
    _label(form,"Économie • paramètres d'une nouvelle partie",20)
    _label(form,"Modifier un solde de départ n'altère pas les portefeuilles de la partie en cours. Les chiffres ci-dessous sont provisoires et non des tarifs réels.")
    for i in draft.starting_wallets.size():
        _label(form,"Protagoniste %d" % (i+1),17)
        var controls := {}
        for account in ["cash","bank","mobile"]:
            controls[account] = _number(form,{"cash":"Cash (FCFA)","bank":"Banque (FCFA)","mobile":"MoMo (FCFA)"}[account],draft.starting_wallets[i][account],0,100000000)
        economy_fields.append(controls)
    mission_reward_field = _number(form,"Récompense de la mission de Béa (FCFA, avant acceptation)",draft.mission_reward,0,100000000)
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

func collect() -> Dictionary:
    var result := draft.duplicate(true)
    for i in name_fields.size():
        result.names[i] = name_fields[i].text
    for key in duration_fields:
        result[key] = int(duration_fields[key].value)
    for i in economy_fields.size():
        for account in economy_fields[i]:
            result.starting_wallets[i][account] = int(economy_fields[i][account].value)
    result.mission_reward = int(mission_reward_field.value)
    result.weather.mode = weather_fields.mode.get_selected_metadata()
    for field in ["seed","episode_minutes","max_drops"]:
        result.weather[field] = int(weather_fields[field].value)
    for field in ["rain_chance","storm_chance","intensity","wetness","wind","traffic_factor"]:
        result.weather[field] = weather_fields[field].value/100.0
    result.weather.fog = weather_fields.fog.value/1000.0
    for field in ["rain_visible","puddles"]:
        result.weather[field] = weather_fields[field].button_pressed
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
