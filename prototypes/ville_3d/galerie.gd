extends Node3D
## Galerie des modèles : ouvrir galerie.tscn puis F6 dans l'éditeur Godot.
## Souris (bouton gauche) : tourner autour. Molette : distance.
const Personnage = preload("res://personnage_realiste.gd")
const Vehicule = preload("res://vehicule_realiste.gd")
const Visuels = preload("res://reglages_visuels.gd")
var modele: Node3D
var camera := Camera3D.new()
var panneau := VBoxContainer.new()
var options := VBoxContainer.new()
var angle := .5
var hauteur := .12
var recul := 3.2
var cible := 1.0

func _ready() -> void:
    var ciel := Sky.new()
    ciel.sky_material = ProceduralSkyMaterial.new()
    var ambiance := WorldEnvironment.new()
    ambiance.environment = Environment.new()
    ambiance.environment.background_mode = Environment.BG_SKY
    ambiance.environment.sky = ciel
    ambiance.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    ambiance.environment.tonemap_exposure = .72
    add_child(ambiance)
    var soleil := DirectionalLight3D.new()
    soleil.rotation_degrees = Vector3(-42,150,0)
    soleil.shadow_enabled = true
    add_child(soleil)
    var sol := MeshInstance3D.new()
    var plan := PlaneMesh.new()
    plan.size = Vector2(30,30)
    var beton := StandardMaterial3D.new()
    beton.albedo_color = Color("#77736b")
    beton.roughness = .9
    plan.material = beton
    sol.mesh = plan
    add_child(sol)
    camera.fov = 40
    add_child(camera)
    var couche := CanvasLayer.new()
    add_child(couche)
    var fond := PanelContainer.new()
    fond.custom_minimum_size = Vector2(300,0)
    fond.position = Vector2(16,16)
    couche.add_child(fond)
    fond.add_child(panneau)
    var choix := OptionButton.new()
    for id: String in Visuels.ADULTES:
        choix.add_item(Visuels.ADULTES[id])
        choix.set_item_metadata(choix.item_count-1,["personne",id])
    for id: String in Visuels.HABITANTS:
        choix.add_item(Visuels.HABITANTS[id])
        choix.set_item_metadata(choix.item_count-1,["personne",id])
    for id: String in Visuels.AGENTS:
        choix.add_item(Visuels.AGENTS[id])
        choix.set_item_metadata(choix.item_count-1,["personne",id])
    for id: String in Visuels.VEHICULES:
        choix.add_item(Visuels.VEHICULES[id])
        choix.set_item_metadata(choix.item_count-1,["vehicule",id])
    choix.item_selected.connect(func(i: int): montrer(choix.get_item_metadata(i)))
    panneau.add_child(choix)
    panneau.add_child(options)
    montrer(["personne","maya"])

func montrer(quoi: Array) -> void:
    if modele!=null:
        modele.queue_free()
    for enfant in options.get_children():
        enfant.queue_free()
    match quoi[0]:
        "personne":
            modele = Personnage.new()
            add_child(modele)
            modele.installer(quoi[1])
            angle = PI+.4
            recul = 3.2
            cible = .95
            var noms: Array = Array(modele.lecteur.get_animation_list())
            _liste("Animation",noms,func(nom): modele.jouer(StringName(nom)),noms.find("Repos"))
            var visages := ["neutre"]+Personnage.EXPRESSIONS.map(func(nom): return String(nom))
            _liste("Expression",visages,func(nom): modele.exprimer(&"" if nom=="neutre" else StringName(nom)),0)
        "vehicule":
            modele = Vehicule.new()
            add_child(modele)
            modele.installer(quoi[1],Color("#7a1f2b"),"VV 0007")
            var deux_roues: bool = modele.genre in ["moto_taxi","velo"]
            modele.asseoir({"moto_taxi":"rodrigue_bendskineur","velo":"passant_joel","camion":"passant_armand"}.get(modele.genre,"barthelemy_taximan"))
            angle = 1.0 if deux_roues else .6
            recul = 4.2 if deux_roues else 9.0 if modele.genre=="camion" else 6.5
            cible = .8 if deux_roues else 1.1 if modele.genre=="camion" else .75
            _curseur("Faire rouler",func(v): modele.rouler(v*.12))
            if deux_roues:
                _curseur("Feux de nuit",func(v): modele.regler_feux(false,v>.5))
                _placer()
                return
            for zone in [["avant",&"front"],["arrière",&"rear"],["côté conducteur",&"right"],["côté passager",&"left"]]:
                _curseur("Dégâts : "+zone[0],func(v): modele.appliquer_degats(zone[1],v))
            for nom in ["porte_avant_g","porte_avant_d","porte_arriere_g","porte_arriere_d","capot","coffre","hayon"]:
                if modele.piece(nom)==null:
                    continue
                _curseur("Ouvrir : "+nom.replace("_"," "),func(v): modele.ouvrir(nom,v))
            _curseur("Feux de nuit",func(v): modele.regler_feux(false,v>.5))
    _placer()

func _titre(texte: String) -> void:
    var titre := Label.new()
    titre.text = texte
    options.add_child(titre)

func _liste(texte: String, valeurs: Array, action: Callable, choisi: int) -> void:
    _titre(texte)
    var liste := OptionButton.new()
    for valeur in valeurs:
        liste.add_item(String(valeur).replace("_"," "))
    liste.select(choisi)
    liste.item_selected.connect(func(i: int): action.call(valeurs[i]))
    options.add_child(liste)

func _curseur(texte: String, action: Callable) -> void:
    _titre(texte)
    var curseur := HSlider.new()
    curseur.max_value = 1.0
    curseur.step = .01
    curseur.value_changed.connect(action)
    options.add_child(curseur)

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseMotion and event.button_mask&MOUSE_BUTTON_MASK_LEFT:
        angle -= event.relative.x*.008
        hauteur = clampf(hauteur+event.relative.y*.005,-.1,1.3)
    elif event is InputEventMouseButton and event.pressed:
        if event.button_index==MOUSE_BUTTON_WHEEL_UP:
            recul = maxf(.7,recul*.9)
        elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN:
            recul = minf(12.0,recul*1.1)
    _placer()

func _placer() -> void:
    var centre := Vector3(0,cible,0)
    camera.position = centre+Vector3(sin(angle)*cos(hauteur),sin(hauteur),cos(angle)*cos(hauteur))*recul
    camera.look_at(centre)
