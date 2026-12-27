extends Node3D
## Prototype de gameplay continu, sans dépendance de rendu pour les tests physiques.

const Person = preload("res://player.gd")
const Errand = preload("res://mission.gd")
const Missions = preload("res://missions.gd")
const Chapitre = preload("res://chapitre/suite.gd")
var chapitre = Chapitre.new()
const Inventaire = preload("res://inventaire.gd")
const Relations = preload("res://relations.gd")
const FootTraffic = preload("res://pedestrians.gd")
const Conditions = preload("res://city_conditions.gd")
const Traffic = preload("res://traffic.gd")
const Encounters = preload("res://encounters.gd")
const Weather = preload("res://weather.gd")
const Soleil = preload("res://soleil.gd")
const RainVisual = preload("res://rain_visual.gd")
const Rendu = preload("res://rendu.gd")
var rendu: Node3D
const Ambiance = preload("res://ambiances/ambiance_zones.gd")
var ambiance: Node3D
const Commerce = preload("res://interieurs/commerce.gd")
## Commerce où l'on entre. Absent de la ville simple et des autres quartiers.
var commerce: Node3D
var weather_model = Weather.new()
var weather_state: Dictionary = {}
var rain_visual: MultiMeshInstance3D
const Config = preload("res://game_config.gd")
const Editor = preload("res://config_editor.gd")
var configuration = Config.new()
var config_editor: PanelContainer
var clock_anchor_minute := 702
var clock_anchor_elapsed := 0.0
var encounters = Encounters.new()
var encounter_speaker: CharacterBody3D
var city: Node3D
var sun: DirectionalLight3D
var sky_material: ProceduralSkyMaterial
var scene_environment: Environment
var lighting_minute := -1
const Residents = preload("res://residents/street_cast.gd")
const ResidentSim = preload("res://residents/resident_sim.gd")
const Standing = preload("res://residents/standing.gd")
const ConsequenceSettings = preload("res://reglages/consequences.gd")
const LifeSettings = preload("res://reglages/vie_rue.gd")
const Matieres = preload("res://apparence/matieres.gd")
const PatrolSettings = preload("res://reglages/patrouilles.gd")
const Patrol = preload("res://residents/patrol.gd")
const PriceSettings = preload("res://reglages/tarifs.gd")
const LanguageSettings = preload("res://reglages/langues.gd")
var residents: Node3D
var patrol: Node3D
## Réputation, population et police, propres à chaque protagoniste.
var standings := [Standing.new(),Standing.new(),Standing.new()]
var standing = standings[0]
var traffic: Node3D
var characters: Array[CharacterBody3D] = []
var pedestrians
var conditions = Conditions.new()
var district_label: Label
var social_label: Label
var social_reply := ""
var social_time := 0.0
var player_index := 0
var missions = Missions.new()          ## toutes les missions ; « mission » est celle du téléphone
var mission = missions.liste[0]
var inventaire = Inventaire.new()
var relations = Relations.new()
var camera: Camera3D
var heading := 0.0
var pitch := -0.18
var phone_open := false
var menu_open := false   ## un écran plein cadre lit les touches : le monde continue, le personnage attend
var look_speed := 1.0
var look_invert := false
var camera_offset := Vector3(.32,.68,4.0)
var test_mode := false
var hud: CanvasLayer
var phone_panel: PanelContainer
var contact_label: Label
var message_label: Label
var controls_label: Label
var status_label: Label
var objective_label: Label
var balance_label: Label
var marker: MeshInstance3D
var hint_label: Label
var phone_title: Label
var time_elapsed := 0.0
var last_signature := ""

func _ready() -> void:
    test_mode = "--verify" in OS.get_cmdline_user_args()
    if not test_mode:
        configuration.load_file()
    configure_encounters()
    setup_inputs()
    environment()
    var city_script = load("res://city.gd")
    city = city_script.new()
    add_child(city)
    city.decor = configuration.data.architecture.duplicate(true)
    city.decor["default_signs"] = Config.DEFAULT_SIGNS
    city.build()
    rain_visual = RainVisual.new()
    add_child(rain_visual)
    pedestrians = FootTraffic.new()
    add_child(pedestrians)
    pedestrians.setup()
    traffic = Traffic.new()
    add_child(traffic)
    traffic.setup()
    var simulation := ResidentSim.new()
    simulation.town.jobs = configuration.data.modules.metiers.metiers
    simulation.setup()
    residents = Residents.new()
    add_child(residents)
    for i in standings.size():
        standings[i].setup(simulation,i)
    residents.setup(simulation,standing,game_minute())
    patrol = Patrol.new()
    add_child(patrol)
    # Les coupures programmées viennent des réglages F2 (reglages/secteurs.gd).
    var names := Config.DEFAULT_NAMES
    var colors := [Color("#445d79"),Color("#cba06c"),Color("#879374")]
    var trousers := [Color("#303d4a"),Color("#515044"),Color("#37433e")]
    var skins := [Color("#80533a"),Color("#543322"),Color("#855e41")]
    for i in names.size():
        var body = Person.new()
        # Le nom provisoire original choisit seulement le modèle morphologique.
        # L'identité affichée est distincte du slot et ne change pas les missions.
        body.configure(names[i],colors[i],trousers[i],skins[i])
        body.identity = configuration.data.names[i]
        add_child(body)
        body.position = Vector3(6.5,.12,0) if i == 0 else Vector3(-6.5,.12,(-9 if i==1 else 28))
        characters.append(body)
    characters[0].active = true
    if city.commerce_largeur>0.0:
        commerce = Commerce.new()
        add_child(commerce)
        commerce.installer(conditions,city.commerce_place,city.commerce_largeur)
        rain_visual.abris.append(commerce.volume())
    camera = Camera3D.new()
    camera.fov = 70
    camera.near = .08
    camera.far = 260
    add_child(camera)
    camera.current = true
    # L'export de géométrie lit les matériaux d'origine : pas d'habillage.
    if not "--export-geometry" in OS.get_cmdline_user_args():
        rendu = Rendu.new()
        add_child(rendu)
        rendu.reglages = configuration.data.graphics.duplicate(true)
        rendu.installer(self)
        add_child(preload("res://maquis/maquis.gd").new())
    setup_marker()
    setup_hud()
    ambiance = Ambiance.new()
    add_child(ambiance)
    ambiance.installer(self)
    apply_modules()
    update_camera(0)
    update_daylight()
    update_rain(0.0)
    if not test_mode:
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    update_hud()

## Modèles détaillés et caractéristiques des véhicules, réglables avec F2.
func apply_visuals() -> void:
    var visuals: Dictionary = configuration.data.visuals
    for i in characters.size():
        characters[i].habiller(visuals.protagonists[i] if visuals.people else "")
    pedestrians.habiller(visuals.people)
    residents.habiller(visuals.people)
    patrol.habiller(visuals.people)
    if commerce!=null:
        commerce.habiller(visuals.people)
    traffic.configurer(visuals)

## Au-delà de la distance choisie, revenir aux silhouettes simples. La marge
## évite un va-et-vient à la limite.
func update_detail() -> void:
    var limit: float = configuration.data.visuals.distance
    for body in everyone()+traffic.vehicles:
        if body.realiste==null:
            continue
        var distance: float = body.global_position.distance_to(actor().global_position)
        body.montrer_detail(distance<limit+(3.0 if body.realiste.visible else 0.0))
    croiser_regards()

const PORTEE_REGARD := 3.6

## Chaque personne regarde son interlocuteur, sinon la plus proche des autres : le protagoniste
## croise ainsi le regard des passants. Aucune décision sociale n'en dépend.
func croiser_regards() -> void:
    var presents: Array = []
    var portee_utile: float = configuration.data.visuals.distance
    for body in everyone():
        if body.realiste!=null and body.realiste.visible and body.visible and body.global_position.distance_to(actor().global_position)<portee_utile:
            presents.append(body)
    for body in presents:
        var proche: Node3D = null
        var portee := PORTEE_REGARD
        for autre in presents:
            var ecart: float = body.global_position.distance_to(autre.global_position)
            if autre!=body and ecart<portee:
                portee = ecart
                proche = autre
        if is_instance_valid(body.interlocuteur) and body.interlocuteur in presents and body.global_position.distance_to(body.interlocuteur.global_position)<PORTEE_REGARD:
            proche = body.interlocuteur
        body.realiste.regarder(proche.realiste.hauteur_yeux() if proche!=null else null)

func setup_inputs() -> void:
    var bindings := {
        "walk_forward":[KEY_W,KEY_Z,KEY_UP], "walk_back":[KEY_S,KEY_DOWN],
        "walk_left":[KEY_A,KEY_Q,KEY_LEFT], "walk_right":[KEY_D,KEY_RIGHT],
        "run":[KEY_SHIFT], "phone":[KEY_TAB], "interact":[KEY_E],
        "later":[KEY_R], "greet":[KEY_G], "encounter_accept":[KEY_H], "encounter_decline":[KEY_N], "choice_one":[KEY_1], "choice_two":[KEY_2], "choice_three":[KEY_3],
        "switch_person":[KEY_C], "configure_game":[KEY_F2], "look_left":[KEY_J], "look_right":[KEY_L],
        "orbit_up":[KEY_I], "orbit_down":[KEY_K]
    }
    for action in bindings:
        if InputMap.has_action(action):
            InputMap.erase_action(action)
        InputMap.add_action(action)
        for key in bindings[action]:
            var event := InputEventKey.new()
            event.keycode = key
            InputMap.action_add_event(action,event)

func environment() -> void:
    var env := Environment.new()
    var sky := Sky.new()
    var sky_mat := ProceduralSkyMaterial.new()
    sky_material = sky_mat
    scene_environment = env
    sky_mat.sky_top_color = Color("#98aeba")
    sky_mat.sky_horizon_color = Color("#d6d7ce")
    sky_mat.ground_horizon_color = Color("#b0ada2")
    sky_mat.ground_bottom_color = Color("#777368")
    sky.sky_material = sky_mat
    env.background_mode = Environment.BG_SKY
    env.sky = sky
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color("#d5d9d3")
    env.ambient_light_energy = .66
    # Évite les blancs brûlés sur les façades en plein soleil.
    env.tonemap_mode = Environment.TONE_MAPPER_AGX
    env.tonemap_exposure = 1.12
    env.fog_enabled = true
    env.fog_light_color = Color("#b6c1bd")
    env.fog_density = .0025
    var world_env := WorldEnvironment.new()
    world_env.environment = env
    add_child(world_env)
    sun = DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48,-34,0)
    sun.light_color = Color("#fff1da")
    sun.light_energy = 1.05
    sun.shadow_enabled = true
    sun.directional_shadow_max_distance = 90
    sun.directional_shadow_blend_splits = true
    sun.shadow_bias = .06
    sun.shadow_blur = 1.6
    add_child(sun)

func setup_marker() -> void:
    marker = MeshInstance3D.new()
    var ring := TorusMesh.new()
    ring.inner_radius = .50
    ring.outer_radius = 1.08
    ring.rings = 32
    marker.mesh = ring
    var material := StandardMaterial3D.new()
    material.albedo_color = Color("#f4cd63")
    material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    marker.material_override = material
    marker.visible = false
    add_child(marker)

func actor() -> CharacterBody3D:
    return characters[player_index]

## Tous les corps à pied : la circulation doit les connaître, en roulant comme
## au moment de placer une nouvelle flotte.
func everyone() -> Array:
    return characters+pedestrians.people+residents.people+patrol.people

func switch_person() -> void:
    if not encounters.pending.is_empty():
        encounters.settle("ignored")
        end_encounter()
    characters[player_index].active = false
    player_index = (player_index + 1) % characters.size()
    characters[player_index].active = true
    standing = standings[player_index]
    residents.play_as(player_index,standing)
    patrol.reset()
    heading = characters[player_index].direction
    pitch = -.18
    update_camera(0)
    update_hud()

## Personne la plus proche à portée de salut, tous groupes confondus. L'invite
## affichée et la touche G s'en servent toutes les deux.
func person_nearby() -> CharacterBody3D:
    var at := actor().global_position
    var found: CharacterBody3D
    for group in [pedestrians,residents,patrol]:
        var body: CharacterBody3D = group.nearest(at)
        if body!=null and (found==null or _flat_gap(at,body)<_flat_gap(at,found)):
            found = body
    return found

static func _flat_gap(at: Vector3, body: CharacterBody3D) -> float:
    return Vector2(at.x-body.global_position.x,at.z-body.global_position.z).length()

func greet_nearby() -> String:
    var body := person_nearby()
    if body==null:
        return ""
    var at := actor().global_position
    if patrol.people.has(body):
        return patrol.greet(at,standing)
    return pedestrians.greet(at) if pedestrians.people.has(body) else residents.greet(at)

func action_use() -> void:
    if mission.stage == "incoming" and phone_open:
        mission.accept(player_index)
    elif not mission.interact(player_index,actor().global_position) and commerce!=null and not phone_open:
        var action: Dictionary = commerce.interagir(actor().global_position)
        if action.fait:
            social_reply = action.texte
            social_time = 4.0
    update_hud()

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        heading -= event.relative.x*.003*look_speed
        pitch = clampf(pitch - event.relative.y*.0025*look_speed*(-1.0 if look_invert else 1.0),-.88,.18)
    if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
        if is_instance_valid(config_editor) and config_editor.visible:
            close_config_editor()
            return
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED

func read_actions() -> void:
    if Input.is_action_just_pressed("phone"):
        phone_open = not phone_open
    # Aucune mise en pause lorsque le téléphone est ouvert.
    if Input.is_action_just_pressed("switch_person"):
        switch_person()
    if Input.is_action_just_pressed("interact"):
        action_use()
    if Input.is_action_just_pressed("encounter_accept"):
        answer_encounter("accepted")
    if Input.is_action_just_pressed("encounter_decline"):
        answer_encounter("declined")
    if Input.is_action_just_pressed("greet"):
        var reply := greet_nearby()
        if not reply.is_empty():
            social_reply = reply
            social_time = 4.0
            actor().faire_geste(&"Salut",2.6)
    if Input.is_action_just_pressed("later"):
        if mission.stage == "incoming" and phone_open:
            mission.later()
        phone_open = false
    if phone_open and Input.is_action_just_pressed("choice_one"):
        mission.choose(player_index,1)
    if phone_open and Input.is_action_just_pressed("choice_two"):
        mission.choose(player_index,2)
    if phone_open and Input.is_action_just_pressed("choice_three"):
        mission.choose(player_index,3)

func _physics_process(delta: float) -> void:
    if characters.is_empty():
        return
    if Input.is_action_just_pressed("configure_game"):
        toggle_config_editor()
    if config_editor.visible:
        return
    if not menu_open:
        read_actions()
    var movement := Vector2.ZERO
    if not menu_open:
        heading += Input.get_axis("look_right","look_left") * delta * 1.8
        pitch = clampf(pitch+Input.get_axis("orbit_down","orbit_up")*delta,-.88,.18)
        movement = Input.get_vector("walk_left","walk_right","walk_forward","walk_back")
    for body in characters:
        body.drive(movement,heading,Input.is_action_pressed("run") and inventaire.peut_courir(player_index),delta,phone_open)
    update_detail()
    pedestrians.tick(delta)
    # Le secteur des commerces représente Akwa dans la simulation des habitants.
    residents.sim.set_power("akwa",conditions.conditions("commerces",game_minute()).power)
    residents.sim.set_rain(weather_state.get("rain",0.0))
    for item in standings:
        item.tick(game_minute(),"akwa")
    residents.tick(delta,game_minute(),actor())
    if commerce!=null:
        commerce.tick(delta,game_minute(),actor(),characters)
    var clock := game_minute()%1440
    var dark: bool = (clock>=1140 or clock<360) and not city.lit_at(actor().global_position)
    patrol.tick(delta,game_minute(),actor(),standing,weather_state.get("rain",0.0),dark)
    var heard_line: String = patrol.last_line if not patrol.last_line.is_empty() else residents.last_line
    if not heard_line.is_empty():
        social_reply = heard_line
        social_time = maxf(social_time,.5)
    traffic.tick(delta,actor().global_position,everyone(),conditions,game_minute())
    social_time = maxf(0.0,social_time-delta)
    time_elapsed += delta
    update_daylight()
    update_rain(delta)
    var chaud := chaleur()
    for body in everyone():
        body.transpirer(delta,chaud,weather_state.rain)
    if not test_mode:
        update_encounters()
    update_camera(delta)
    update_hud()

## Chaleur ressentie à Douala, de .35 la nuit à 1 vers 14 h par ciel dégagé.
func chaleur() -> float:
    var heure := float(game_minute()%1440)/60.0
    var jour := maxf(0.0,cos((heure-14.0)/8.0*PI*.5)) if absf(heure-14.0)<8.0 else 0.0
    return .35+.65*jour*(1.0-.6*float(weather_state.get("cloud",0.0)))

func update_daylight() -> void:
    var minute := game_minute()
    if lighting_minute==minute:
        return
    lighting_minute = minute
    var t := minute % 1440
    var daylight := smoothstep(330.0,420.0,float(t))*(1.0-smoothstep(1080.0,1170.0,float(t)))
    weather_state = weather_model.sample(minute,configuration.data.weather)
    var cloud: float = weather_state.cloud
    var rain: float = weather_state.rain
    # Direction et teinte réelles du soleil ; l'intensité suit toujours la météo.
    var astre := Soleil.position((int(configuration.data.weather.start_day)-1+int(minute/1440.0))%365+1,t)
    var dore: float = Soleil.crepuscule(astre.hauteur)*(1.0-cloud)
    sun.rotation_degrees = Soleil.rotation(astre)
    sun.light_color = Soleil.couleur(astre.hauteur)
    sun.light_energy = lerpf(.04,1.05,daylight)*(1.0-.70*cloud)
    scene_environment.ambient_light_energy = lerpf(.20,.66,daylight)*(1.0-.30*cloud)
    sky_material.sky_top_color = Color("#111c30").lerp(Color("#98aeba").lerp(Color("#535f69"),cloud),daylight)
    sky_material.sky_horizon_color = Color("#303847").lerp(Color("#d6d7ce").lerp(Color("#818c91"),cloud),daylight)
    # Matin et soir : horizon chaud et zénith plus profond, sauf par temps couvert.
    sky_material.sky_horizon_color = sky_material.sky_horizon_color.lerp(Color("#eea468"),dore*.8)
    sky_material.sky_top_color = sky_material.sky_top_color.lerp(Color("#3f5f8c"),dore*.7)
    sky_material.ground_horizon_color = Color("#252b32").lerp(Color("#b0ada2").lerp(Color("#697478"),cloud),daylight)
    scene_environment.fog_light_color = Color("#262f3e").lerp(Color("#b6c1bd").lerp(Color("#85949c"),cloud),daylight)
    scene_environment.fog_light_color = scene_environment.fog_light_color.lerp(Color("#d9a27a"),dore*.5)
    scene_environment.fog_sky_affect = .25
    scene_environment.fog_density = .0025+float(configuration.data.weather.fog)*rain
    city.update_street_lighting(t>=1080 or t<420,conditions,minute)
    traffic.regler_nuit(t>=1080 or t<420)
    city.set_wetness(weather_state.wetness,configuration.data.weather.puddles)
    conditions.weather = weather_state
    if rendu!=null:
        rendu.actualiser(minute)

func update_rain(delta: float) -> void:
    if rain_visual==null or weather_state.is_empty() or characters.is_empty():
        return
    var settings: Dictionary = configuration.data.weather
    rain_visual.update_rain(delta,actor().global_position,weather_state.rain,weather_state.wind,settings.max_drops,settings.rain_visible)

func near_encounter() -> bool:
    if not is_instance_valid(encounter_speaker) or encounter_speaker.condition.mobility()==0.0:
        return false
    var offset := encounter_speaker.global_position-actor().global_position
    return absf(offset.y)<1.5 and Vector2(offset.x,offset.z).length()<=5.0 and actor().condition.mobility()>0.0

func end_encounter() -> void:
    pedestrians.end_callout(encounter_speaker)
    encounter_speaker = null

func update_encounters() -> void:
    var minute := game_minute()
    if not encounters.pending.is_empty():
        if encounters.expire(minute,player_index,near_encounter()):
            end_encounter()
        return
    if phone_open or actor().condition.mobility()==0.0 or not encounters.probe_due(minute):
        return
    var body: CharacterBody3D = pedestrians.encounter_candidate(actor().global_position)
    var zone: String = conditions.sector(actor().global_position)
    var local: Dictionary = conditions.conditions(zone,minute)
    var t := minute%1440
    var context := {"open":local.get("open",false),"dark":(t>=1200 or t<330) and not city.lit_at(actor().global_position)}
    var speaker_id: String = "" if body==null or conditions.sector(body.global_position)!=zone else body.identity
    var offer: Dictionary = encounters.consider(minute,zone,context,speaker_id,player_index)
    if not offer.is_empty():
        encounter_speaker = body
        pedestrians.begin_callout(body,actor().global_position,15.0)

func answer_encounter(outcome: String) -> void:
    if encounters.pending.is_empty() or phone_open:
        return
    var result: Dictionary = encounters.respond(outcome,game_minute(),player_index,near_encounter())
    if not result.is_empty():
        social_reply = str(result.speaker)+" : "+str(result.reply)
        social_time = 5.0
    if encounters.pending.is_empty():
        end_encounter()

func update_camera(delta: float) -> void:
    if camera == null or characters.is_empty():
        return
    var center := actor().global_position + Vector3(0,1.53,0)
    var offset := Basis.from_euler(Vector3(pitch,heading,0))*camera_offset
    var desired := center+offset
    var query := PhysicsRayQueryParameters3D.create(center,desired,1,[actor().get_rid()])
    var hit := get_world_3d().direct_space_state.intersect_ray(query)
    if not hit.is_empty():
        desired = hit.position + (center-hit.position).normalized()*.22
    # Collision immédiate ; pas de lissage à travers les murs.
    camera.global_position = desired
    camera.look_at(center+Vector3(0,.12,0),Vector3.UP)

func label(text: String, size: int, color: Color = Color.WHITE) -> Label:
    var node := Label.new()
    node.text = text
    node.add_theme_font_size_override("font_size",size)
    node.add_theme_color_override("font_color",color)
    node.mouse_filter = Control.MOUSE_FILTER_IGNORE
    return node

func panel_style(color: Color, radius: int) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = color
    style.set_corner_radius_all(radius)
    style.content_margin_left = 15
    style.content_margin_right = 15
    style.content_margin_top = 12
    style.content_margin_bottom = 12
    style.set_border_width_all(1)
    style.border_color = Color(1,1,1,.20)
    return style

func setup_hud() -> void:
    hud = CanvasLayer.new()
    add_child(hud)
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hud.add_child(root)
    var top := PanelContainer.new()
    root.add_child(top)
    top.position = Vector2(18,18)
    top.add_theme_stylebox_override("panel",panel_style(Color(.05,.08,.08,.86),8))
    top.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var stack := VBoxContainer.new()
    top.add_child(stack)
    var street_name := label("AKWA   /   DOUALA",17,Color("#edcf75"))
    stack.add_child(street_name)
    status_label = label("",18)
    stack.add_child(status_label)
    objective_label = label("",15,Color("#dce2dc"))
    objective_label.custom_minimum_size.x = 275
    objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    stack.add_child(objective_label)
    district_label = label("",13,Color("#aebbb4"))
    stack.add_child(district_label)
    var cash := PanelContainer.new()
    root.add_child(cash)
    cash.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
    cash.offset_left = -192
    cash.offset_right = -18
    cash.offset_top = 18
    cash.add_theme_stylebox_override("panel",panel_style(Color(.05,.08,.08,.86),8))
    balance_label = label("0 FCFA",22,Color("#cce8b3"))
    cash.add_child(balance_label)
    phone_panel = PanelContainer.new()
    root.add_child(phone_panel)
    phone_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
    phone_panel.offset_right = -22
    phone_panel.offset_left = -294
    phone_panel.offset_bottom = -27
    phone_panel.offset_top = -383
    var style := panel_style(Color("#152021"),24)
    style.set_border_width_all(5)
    style.border_color = Color("#303737")
    phone_panel.add_theme_stylebox_override("panel",style)
    phone_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var phone_stack := VBoxContainer.new()
    phone_stack.add_theme_constant_override("separation",12)
    phone_panel.add_child(phone_stack)
    phone_title = label("11:42   •   Messages",13,Color("#cbd3cf"))
    phone_stack.add_child(phone_title)
    contact_label = label("Béa",25,Color("#edcf75"))
    phone_stack.add_child(contact_label)
    message_label = label("",17)
    message_label.custom_minimum_size = Vector2(210,126)
    message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    phone_stack.add_child(message_label)
    controls_label = label("",15,Color("#b7daca"))
    controls_label.custom_minimum_size.x = 210
    controls_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    phone_stack.add_child(controls_label)
    phone_stack.add_child(label("TAB   Ranger le téléphone",12,Color("#cbd3cf")))
    hint_label = label("",18,Color("#f9e3a9"))
    hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    root.add_child(hint_label)
    hint_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
    hint_label.offset_left = -230
    hint_label.offset_right = 230
    hint_label.offset_top = -88
    hint_label.offset_bottom = -50
    var social_panel := PanelContainer.new()
    root.add_child(social_panel)
    social_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
    social_panel.offset_left = 18
    social_panel.offset_right = 470
    social_panel.offset_bottom = -53
    social_panel.offset_top = -126
    social_panel.add_theme_stylebox_override("panel",panel_style(Color(.05,.08,.08,.86),8))
    social_label = label("",15,Color("#e6ebe2"))
    social_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    social_panel.add_child(social_label)
    var permanent := label("ZQSD / WASD  Marcher   •   Souris  Caméra   •   G  Saluer   •   C  Personnage   •   TAB  Téléphone   •   F2  Réglages",13,Color("#e9e9de"))
    root.add_child(permanent)
    permanent.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
    permanent.offset_left = 18
    permanent.offset_top = -38
    permanent.offset_bottom = -15
    config_editor = Editor.new()
    root.add_child(config_editor)
    config_editor.apply_requested.connect(apply_configuration)
    config_editor.close_requested.connect(close_config_editor)

func configure_encounters() -> void:
    encounters.catalog = configuration.data.events.duplicate(true)
    encounters.probe_gap = configuration.data.probe_gap
    encounters.global_gap = configuration.data.global_gap
    encounters.speaker_gap = configuration.data.speaker_gap

## Lit les modules de l'atelier s'ils existent, sinon leurs valeurs par défaut.
func configure_residents() -> void:
    var modules: Dictionary = configuration.data.get("modules",{})
    var rules: Dictionary = modules.get(ConsequenceSettings.CLE,ConsequenceSettings.defaults())
    residents.sim.configure(rules)
    for item in standings:
        item.configure(rules)
    residents.pricing.setup(residents.sim,modules.get(PriceSettings.CLE,PriceSettings.defaults()))
    residents.pricing.tongues.setup(residents.sim.town.seed_value,modules.get(LanguageSettings.CLE,LanguageSettings.defaults()))
    residents.sim.configure_life(modules.get(LifeSettings.CLE,LifeSettings.defaults()))
    patrol.regler(modules.get(PatrolSettings.CLE,PatrolSettings.defaults()))
    Matieres.regler(modules.get(Matieres.Reglages.CLE,Matieres.Reglages.defaults()),get_tree())
    residents.minutes_per_second = 1440.0/(configuration.data.day_minutes*60.0)

## Transmet à chaque système ses réglages F2, au lancement et à l'enregistrement.
func apply_modules() -> void:
    var m: Dictionary = configuration.data.modules
    conditions.regler(m.secteurs)
    if commerce!=null:
        commerce.regler(m.get(Commerce.Reglages.CLE,Commerce.Reglages.defaults()))
    pedestrians.regler(m.passants)
    inventaire.regler(m.objets)
    relations.regler(m.relations)
    chapitre.regler(m.chapitre)
    missions.regler(m.mission,chapitre.proposer(m.missions))
    if not missions.liste.has(mission):
        mission = missions.liste[0]
    traffic.regler_modeles(m.modeles_vehicules)
    traffic.regler(m.vehicules,everyone())
    for body in characters:
        body.marche = m.joueur.marche
        body.course = m.joueur.course
    camera_offset = Vector3(m.joueur.camera_epaule,m.joueur.camera_hauteur,m.joueur.camera_distance)
    camera.fov = m.joueur.champ
    look_speed = m.joueur.souris/100.0
    look_invert = m.joueur.inverser
    configure_residents()
    apply_visuals()
    ambiance.regler(m.get(Ambiance.Reglages.CLE,Ambiance.Reglages.defaults()))

func toggle_config_editor() -> void:
    if config_editor.visible:
        close_config_editor()
        return
    config_editor.populate(configuration.data)
    if not configuration.last_error.is_empty():
        config_editor.error(configuration.last_error)
    phone_open = false
    phone_panel.visible = false
    config_editor.show()
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func close_config_editor() -> void:
    config_editor.hide()
    if not test_mode:
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    update_hud()

func apply_configuration(candidate: Dictionary) -> void:
    var proposed := Config.new()
    if not proposed.apply(candidate):
        config_editor.error(proposed.last_error,proposed.last_error_path)
        return
    # Mode vérification : pas de modification du profil utilisateur réel.
    if not test_mode and not proposed.save_file():
        config_editor.error(proposed.last_error,proposed.last_error_path)
        return
    if configuration.data.day_minutes!=proposed.data.day_minutes:
        clock_anchor_minute = game_minute()
        clock_anchor_elapsed = time_elapsed
    configuration = proposed
    for i in characters.size():
        characters[i].identity = configuration.data.names[i]
    if not encounters.pending.is_empty():
        encounters.settle("ignored")
        end_encounter()
    configure_encounters()
    if rendu!=null:
        rendu.regler(configuration.data.graphics)
    if city.architecture!=null:
        city.architecture.regler(configuration.data.architecture)
    apply_modules()
    lighting_minute = -1
    update_daylight()
    update_rain(0.0)
    close_config_editor()

func game_minute() -> int:
    # Valeur par défaut : 1 heure réelle de jeu actif = 24 heures virtuelles.
    # Modifier la durée d'une journée ne fait pas sauter l'horloge en cours.
    return clock_anchor_minute+int((time_elapsed-clock_anchor_elapsed)*1440.0/(configuration.data.day_minutes*60.0))

func update_hud() -> void:
    if phone_panel == null:
        return
    var owner_name: String = characters[mission.owner].identity if mission.owner>=0 else ""
    status_label.text = actor().identity + ("  •  Mission de "+owner_name if mission.owner>=0 and mission.owner!=player_index and mission.stage!="completed" else "")
    if not actor().condition.status_text().is_empty():
        status_label.text += "  •  "+actor().condition.status_text()
    phone_panel.visible = phone_open
    balance_label.text = str(mission.reward if mission.owner==player_index else 0)+" FCFA"
    var visible_goal: bool = mission.owner==player_index and mission.target_position().is_finite()
    marker.visible = visible_goal
    if visible_goal:
        marker.position = mission.target_position()+Vector3(0,.18,0)
        var distance := Vector2(actor().position.x-marker.position.x,actor().position.z-marker.position.z).length()
        objective_label.text = str(mission.lieux[mission.stage].nom)+"  ·  "+str(roundi(distance))+" m"
        hint_label.text = "E   Examiner le repère" if distance<=float(mission.textes.rayon) else ""
    else:
        objective_label.text = "Appel de "+str(mission.textes.contact)+"  •  TAB" if mission.stage=="incoming" else "Mission terminée" if mission.stage=="completed" else "Décision sur le téléphone" if mission.stage=="choice" else "Exploration libre"
        hint_label.text = ""
    var mins := game_minute()
    phone_title.text = "%02d:%02d   •   Messages" % [int(mins/60)%24,mins%60]
    var local := conditions.conditions(conditions.sector(actor().global_position),mins)
    var weekday: String = ["Lun","Mar","Mer","Jeu","Ven","Sam","Dim"][int(mins/1440)%7]
    var alerts: Array[String] = [local.sector,"%s %02d:%02d" % [weekday,int(mins/60)%24,mins%60],str(weather_state.get("label",""))]
    if not local.power:
        alerts.append("Coupure électrique")
    if not local.water:
        alerts.append("Eau indisponible")
    if standing.population.level("akwa")>0:
        alerts.append("Population : "+str(standing.population.info("akwa").nom))
    if standing.police.level>0:
        alerts.append("Police %d/5 : %s" % [standing.police.level,standing.police.info().nom])
    district_label.text = " · ".join(alerts)
    contact_label.text = mission.textes.contact
    message_label.text = mission.note
    var nearby := person_nearby()
    if not encounters.pending.is_empty() and not phone_open:
        social_label.text = str(encounters.pending.speaker)+" : "+str(encounters.pending.line)+ "\nH  Répondre   •   N  Décliner   •   Continuer librement"
    elif social_time > 0.0:
        social_label.text = social_reply
    elif nearby != null:
        social_label.text = "G   Saluer "+str(nearby.identity)
        var heard: String = pedestrians.overheard(actor().global_position)
        if not heard.is_empty():
            social_label.text += "\n"+heard
    else:
        social_label.text = pedestrians.overheard(actor().global_position)
    social_label.get_parent().visible = not social_label.text.is_empty()
    if mission.stage=="incoming":
        controls_label.text = "E  Décrocher\nR  Plus tard"
    elif mission.stage=="choice":
        controls_label.text = "1  "+str(mission.textes.choix_1)+"\n2  "+str(mission.textes.choix_2) if player_index==mission.owner else "C  Revenir à "+owner_name
    else:
        controls_label.text = "R  Ranger le téléphone" if mission.stage=="completed" else "Tu peux continuer à te déplacer."
