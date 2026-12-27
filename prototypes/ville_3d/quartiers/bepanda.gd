extends "res://monde_interface.gd"
## Bépanda, deuxième quartier d'essai, à lancer seul (quartiers/bepanda.tscn).
## Réutilise l'heure, la météo, le rendu, les habitants, l'interface et l'atelier
## F2 de la scène principale. Il n'y a ici ni mission, ni circulation, ni
## chargement de secteurs, ni sauvegarde.
const Quartier = preload("res://quartiers/quartier.gd")
const Habitants = preload("res://quartiers/habitants_quartier.gd")
const Reglages = preload("res://reglages/bepanda.gd")
## Origine de la carte de l'interface, voir interface/carte/carte.json.
const CARTE_ORIGINE := Vector2(9.7,4.045)
const METRES_PAR_DEGRE := Vector2(111042.697,110574)

## Tout le secteur est de l'habitat : mêmes horaires et coupures que « Habitat » dans F2.
class ConditionsHabitat extends "res://city_conditions.gd":
    func sector(_position: Vector3) -> String:
        return "cour"

class SansCirculation extends Node3D:
    var vehicles: Array = []
    func configurer(_reglages: Dictionary) -> void: pass
    func regler(_reglages: Dictionary, _personnes: Array = []) -> void: pass
    func regler_nuit(_nuit: bool) -> void: pass
    func tick(_delta: float, _ici: Vector3, _personnes: Array, _conditions, _minute: int) -> void: pass

var _lieu := ""
var _au_fond := 0.0

func _ready() -> void:
    test_mode = "--verify" in OS.get_cmdline_user_args()
    if not test_mode:
        configuration.load_file()
    quartier = "bepanda"
    secteur_courant = "cour"
    conditions = ConditionsHabitat.new()
    # L'histoire de Béa se passe à Akwa : aucun appel ici.
    mission.stage = "completed"
    configure_encounters()
    setup_inputs()
    environment()
    city = Quartier.new()
    add_child(city)
    city.decor = configuration.data.architecture.duplicate(true)
    city.reglages = _reglages().duplicate(true)
    city.build()
    var o: Dictionary = city.donnees.origine
    origine_carte = Vector2((o.lon-CARTE_ORIGINE.x)*METRES_PAR_DEGRE.x,-(o.lat-CARTE_ORIGINE.y)*METRES_PAR_DEGRE.y)
    rain_visual = RainVisual.new()
    add_child(rain_visual)
    pedestrians = FootTraffic.new()   # vide : les habitants viennent de la simulation
    add_child(pedestrians)
    traffic = SansCirculation.new()
    add_child(traffic)
    var simulation := ResidentSim.new()
    simulation.setup()
    for i in standings.size():
        standings[i].setup(simulation,i)
    residents = Habitants.new()
    residents.ville = city
    residents.district = quartier
    add_child(residents)
    residents.setup(simulation,standing,game_minute(),int(_reglages().habitants))
    _installer_patrouilles()
    _placer_protagonistes()
    camera = Camera3D.new()
    camera.fov = 70
    camera.near = .08
    camera.far = 320
    add_child(camera)
    camera.current = true
    rendu = Rendu.new()
    add_child(rendu)
    rendu.reglages = configuration.data.graphics.duplicate(true)
    rendu.installer(self)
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

func _reglages() -> Dictionary:
    return configuration.data.modules[Reglages.CLE]

## Les patrouilles (residents/patrol.gd) suivent les trottoirs droits d'Akwa. Si ce
## module est présent, il est branché pour que le monde fonctionne, sans agent ici.
func _installer_patrouilles() -> void:
    if "patrol" in self and ResourceLoader.exists("res://residents/patrol.gd"):
        var patrouilles: Node3D = load("res://residents/patrol.gd").new()
        add_child(patrouilles)
        set("patrol",patrouilles)

func _placer_protagonistes() -> void:
    var couleurs := [[Color("#445d79"),Color("#303d4a"),Color("#80533a")],[Color("#cba06c"),Color("#515044"),Color("#543322")],[Color("#879374"),Color("#37433e"),Color("#855e41")]]
    # Au bord du canal, dans une ruelle et près d'un carrefour.
    var lieux := [Vector3(8,0,42),Vector3(-62,0,-20),Vector3(2,0,-52)]
    for i in lieux.size():
        var body := Person.new()
        body.configure(Config.DEFAULT_NAMES[i],couleurs[i][0],couleurs[i][1],couleurs[i][2])
        body.identity = configuration.data.names[i]
        add_child(body)
        body.position = city.reseau.get_point_position(city.reseau.get_closest_point(lieux[i]))+Vector3(0,.25,0)
        characters.append(body)
    characters[0].active = true

func apply_modules() -> void:
    super()
    var patrouilles = get("patrol")
    if patrouilles!=null:
        patrouilles.settings = patrouilles.settings.duplicate(true)
        patrouilles.settings.visibles = 0
    var r := _reglages()
    residents.limit = int(r.habitants)
    _lieu = ""
    _afficher_lieu()
    var reconstruire: bool = Reglages.STRUCTURE.any(func(cle): return city.reglages[cle]!=r[cle])
    city.reglages = r.duplicate(true)
    if reconstruire:
        city.reconstruire()
        lighting_minute = -1
        update_daylight()
    else:
        city.regler(r)

func _afficher_lieu() -> void:
    var ici: Vector3 = actor().position
    var r := _reglages()
    var lieu: String = r.lieu if city.distance_canal(ici.x,ici.z)<8.0 else r.ruelles
    if lieu!=_lieu:
        _lieu = lieu
        ui.etat.definir({"rue":lieu,"quartier":r.nom})

func _physics_process(delta: float) -> void:
    super(delta)
    _afficher_lieu()
    _sortir_du_canal(delta)

## Le canal n'a pas d'échelle : après deux secondes au fond, retour sur la berge.
func _sortir_du_canal(delta: float) -> void:
    if characters.is_empty():
        return
    var corps: CharacterBody3D = actor()
    var p := corps.position
    if city.distance_canal(p.x,p.z)>2.0 or p.y>city.hauteur(p.x,p.z)-.9:
        _au_fond = 0.0
        return
    _au_fond += delta
    if _au_fond<2.0:
        return
    _au_fond = 0.0
    corps.velocity = Vector3.ZERO
    corps.position = city.berge(p)+Vector3(0,.25,0)

func _trajet(minute: int) -> Dictionary:
    var trajet := super(minute)
    trajet["itineraire"] = ""
    trajet["detail"] = "Depuis "+str(_reglages().nom)
    return trajet
