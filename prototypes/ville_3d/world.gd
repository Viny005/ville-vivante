extends Node3D
## Prototype de gameplay continu, sans dépendance de rendu pour les tests physiques.

const Person = preload("res://player.gd")
const Errand = preload("res://mission.gd")
const FootTraffic = preload("res://pedestrians.gd")
const Conditions = preload("res://city_conditions.gd")
const Traffic = preload("res://traffic.gd")
var traffic: Node3D
var characters: Array[CharacterBody3D] = []
var pedestrians
var conditions = Conditions.new()
var district_label: Label
var social_label: Label
var social_reply := ""
var social_time := 0.0
var player_index := 0
var mission = Errand.new()
var camera: Camera3D
var heading := 0.0
var pitch := -0.18
var phone_open := false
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
    setup_inputs()
    environment()
    var city_script = load("res://city.gd")
    var city: Node3D = city_script.new()
    add_child(city)
    city.build()
    pedestrians = FootTraffic.new()
    add_child(pedestrians)
    pedestrians.setup()
    traffic = Traffic.new()
    add_child(traffic)
    traffic.setup()
    # Événements de test scénarisés, jamais une fréquence réelle estimée.
    conditions.schedule_event("commerces","power",12*60,35)
    conditions.schedule_event("cour","water",13*60,90)
    var names := ["Maya", "Idriss", "Nadia"]
    var colors := [Color("#445d79"),Color("#cba06c"),Color("#879374")]
    var trousers := [Color("#303d4a"),Color("#515044"),Color("#37433e")]
    var skins := [Color("#80533a"),Color("#543322"),Color("#855e41")]
    for i in names.size():
        var body = Person.new()
        body.configure(names[i],colors[i],trousers[i],skins[i])
        add_child(body)
        body.position = Vector3(6.5,.12,0) if i == 0 else Vector3(-6.5,.12,(-9 if i==1 else 28))
        characters.append(body)
    characters[0].active = true
    camera = Camera3D.new()
    camera.fov = 70
    camera.near = .08
    camera.far = 260
    add_child(camera)
    camera.current = true
    setup_marker()
    setup_hud()
    update_camera(0)
    if not test_mode:
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    update_hud()

func setup_inputs() -> void:
    var bindings := {
        "walk_forward":[KEY_W,KEY_Z,KEY_UP], "walk_back":[KEY_S,KEY_DOWN],
        "walk_left":[KEY_A,KEY_Q,KEY_LEFT], "walk_right":[KEY_D,KEY_RIGHT],
        "run":[KEY_SHIFT], "phone":[KEY_TAB], "interact":[KEY_E],
        "later":[KEY_R], "greet":[KEY_G], "choice_one":[KEY_1], "choice_two":[KEY_2],
        "switch_person":[KEY_C], "look_left":[KEY_J], "look_right":[KEY_L],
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
    env.fog_enabled = true
    env.fog_light_color = Color("#b6c1bd")
    env.fog_density = .0025
    var world_env := WorldEnvironment.new()
    world_env.environment = env
    add_child(world_env)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48,-34,0)
    sun.light_color = Color("#fff1da")
    sun.light_energy = 1.05
    sun.shadow_enabled = true
    sun.directional_shadow_max_distance = 90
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

func switch_person() -> void:
    characters[player_index].active = false
    player_index = (player_index + 1) % characters.size()
    characters[player_index].active = true
    heading = characters[player_index].direction
    pitch = -.18
    update_camera(0)
    update_hud()

func action_use() -> void:
    if mission.stage == "incoming" and phone_open:
        mission.accept(player_index)
    else:
        mission.interact(player_index,actor().global_position)
    update_hud()

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        heading -= event.relative.x*.003
        pitch = clampf(pitch - event.relative.y*.0025,-.88,.18)
    if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED

func _physics_process(delta: float) -> void:
    if characters.is_empty():
        return
    if Input.is_action_just_pressed("phone"):
        phone_open = not phone_open
    # Aucune mise en pause lorsque le téléphone est ouvert.
    if Input.is_action_just_pressed("switch_person"):
        switch_person()
    if Input.is_action_just_pressed("interact"):
        action_use()
    if Input.is_action_just_pressed("greet"):
        var reply: String = pedestrians.greet(actor().global_position)
        if not reply.is_empty():
            social_reply = reply
            social_time = 4.0
    if Input.is_action_just_pressed("later"):
        if mission.stage == "incoming" and phone_open:
            mission.later()
        phone_open = false
    if phone_open and Input.is_action_just_pressed("choice_one"):
        mission.choose(player_index,1)
    if phone_open and Input.is_action_just_pressed("choice_two"):
        mission.choose(player_index,2)
    heading += Input.get_axis("look_right","look_left") * delta * 1.8
    pitch = clampf(pitch+Input.get_axis("orbit_down","orbit_up")*delta,-.88,.18)
    var movement := Input.get_vector("walk_left","walk_right","walk_forward","walk_back")
    for body in characters:
        body.drive(movement,heading,Input.is_action_pressed("run"),delta,phone_open)
    pedestrians.tick(delta)
    traffic.tick(delta,actor().global_position,characters+pedestrians.people,conditions,game_minute())
    social_time = maxf(0.0,social_time-delta)
    time_elapsed += delta
    update_camera(delta)
    update_hud()

func update_camera(delta: float) -> void:
    if camera == null or characters.is_empty():
        return
    var center := actor().global_position + Vector3(0,1.53,0)
    var offset := Basis.from_euler(Vector3(pitch,heading,0))*Vector3(.32,.68,4.0)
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
    contact_label = label("BÉA",25,Color("#edcf75"))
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
    social_panel.offset_right = 430
    social_panel.offset_bottom = -53
    social_panel.offset_top = -126
    social_panel.add_theme_stylebox_override("panel",panel_style(Color(.05,.08,.08,.86),8))
    social_label = label("",15,Color("#e6ebe2"))
    social_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    social_panel.add_child(social_label)
    var permanent := label("ZQSD / WASD  Marcher   •   Souris  Caméra   •   G  Saluer   •   C  Personnage   •   TAB  Téléphone",13,Color("#e9e9de"))
    root.add_child(permanent)
    permanent.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
    permanent.offset_left = 18
    permanent.offset_top = -38
    permanent.offset_bottom = -15

func game_minute() -> int:
    # 1 heure réelle de jeu actif = 24 heures virtuelles.
    return 11*60+42+int(time_elapsed*.4)

func update_hud() -> void:
    if phone_panel == null:
        return
    var owner_name: String = characters[mission.owner].identity if mission.owner>=0 else ""
    status_label.text = actor().identity + ("  •  Mission de "+owner_name if mission.owner>=0 and mission.owner!=player_index and mission.stage!="completed" else "")
    if not actor().condition.status_text().is_empty():
        status_label.text += "  •  "+actor().condition.status_text()
    phone_panel.visible = phone_open
    balance_label.text = str(mission.reward if mission.owner==player_index else 0)+" FCFA"
    var visible_goal: bool = mission.owner==player_index and Errand.TARGETS.has(mission.stage)
    marker.visible = visible_goal
    if visible_goal:
        marker.position = mission.target_position()+Vector3(0,.18,0)
        var distance := Vector2(actor().position.x-marker.position.x,actor().position.z-marker.position.z).length()
        objective_label.text = ("Tour vitrée" if mission.stage=="tour" else "Portail noir" if mission.stage=="portail" else "Téléphonie")+"  ·  "+str(roundi(distance))+" m"
        hint_label.text = "E   Examiner le repère" if distance<=2.4 else ""
    else:
        objective_label.text = "Appel de Béa  •  TAB" if mission.stage=="incoming" else "Mission terminée" if mission.stage=="completed" else "Décision sur le téléphone" if mission.stage=="choice" else "Exploration libre"
        hint_label.text = ""
    var mins := game_minute()
    phone_title.text = "%02d:%02d   •   Messages" % [int(mins/60)%24,mins%60]
    var local := conditions.conditions(conditions.sector(actor().global_position),mins)
    var alerts: Array[String] = [local.sector]
    if not local.power:
        alerts.append("Coupure électrique")
    if not local.water:
        alerts.append("Eau indisponible")
    district_label.text = " · ".join(alerts)
    message_label.text = mission.note
    var nearby = pedestrians.nearest(actor().global_position,2.2)
    if social_time > 0.0:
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
        controls_label.text = "1  Corriger les tickets\n2  Envoyer une photo" if player_index==mission.owner else "C  Revenir à "+owner_name
    else:
        controls_label.text = "R  Ranger le téléphone" if mission.stage=="completed" else "Tu peux continuer à te déplacer."
