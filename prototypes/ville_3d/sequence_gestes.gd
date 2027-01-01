extends SceneTree
## Scène continue dans la vraie rue : marche, arrêt, regards, conversation,
## téléphone, départ. Sert à juger les gestes et les expressions en mouvement.
## Compatibility : ajouter --rendering-driver opengl3.
## godot --path prototypes/ville_3d --fixed-fps 24 --write-movie sortie.avi --script res://sequence_gestes.gd
const DUREE := 25.0
const LIEU := Vector3(5.6,.12,24.0)
var monde: Node3D
var camera := Camera3D.new()
var arrivante: CharacterBody3D
var attend: CharacterBody3D
var temps := 0.0
var pret := false
var _salue := {}
var exposition := .8

func _initialize() -> void:
    seed(11)
    monde = load("res://main.tscn").instantiate()
    root.add_child(monde)
    preparer.call_deferred()

func preparer() -> void:
    for _i in 4:
        await physics_frame
    monde.set_physics_process(false)
    monde.set_process(false)
    for couche in monde.find_children("*","CanvasLayer",true,false):
        couche.visible = false
    if RenderingServer.get_current_rendering_method()=="gl_compatibility":
        # Même réduction que pour les autres captures de ce mode.
        exposition = .45
    arrivante = monde.pedestrians.par_id["estelle"]
    attend = monde.pedestrians.par_id["joel"]
    for personne in monde.everyone():
        if personne!=arrivante and personne!=attend and personne.global_position.distance_to(LIEU)<14.0:
            personne.visible = false
            personne.collision_layer = 0
    for personne in [arrivante,attend]:
        personne.geste_continu = &"Repos"
        personne.active = true
        personne.montrer_detail(true)
    arrivante.interlocuteur = attend
    attend.interlocuteur = arrivante
    arrivante.position = LIEU+Vector3(0,0,8.2)
    attend.position = LIEU
    attend.direction = PI*.62
    root.add_child(camera)
    camera.near = .05
    camera.make_current()
    pret = true

func _physics_process(delta: float) -> bool:
    if not pret:
        return false
    temps += delta
    jouer(delta)
    cadrer()
    return temps>=DUREE

func jouer(delta: float) -> void:
    var pas := Vector2.ZERO
    if arrivante.position.z>LIEU.z+1.25 and temps<14.0:
        pas = Vector2(0,-.42)
    elif temps>21.0:
        pas = Vector2(-.12,-.42) if arrivante.position.z>LIEU.z-.6 else Vector2(0,-.42)
    var parle: bool = pas==Vector2.ZERO and temps>7.0 and temps<19.6
    for personne in [arrivante,attend]:
        personne.geste_continu = &"Conversation" if parle else &"Repos"
    if pas==Vector2.ZERO and not _salue.has("bonjour"):
        _salue.bonjour = true
        arrivante.faire_geste(&"Salut",1.6)
    if temps>19.6 and not _salue.has("au_revoir"):
        _salue.au_revoir = true
        arrivante.faire_geste(&"Salut",1.6)
        attend.faire_geste(&"Salut",1.6)
    arrivante.drive(pas,0.0,false,delta,false)
    # Joël lit son téléphone, le range en la voyant approcher, puis le reprend.
    attend.drive(Vector2.ZERO,0.0,false,delta,temps<4.6 or temps>22.0)
    if temps>4.6 and temps<22.0:
        attend.direction = lerp_angle(attend.direction,PI,1.0-exp(-delta*4.0))
    monde.croiser_regards()

func cadrer() -> void:
    var a: Vector3 = arrivante.realiste.hauteur_yeux()
    var b: Vector3 = attend.realiste.hauteur_yeux()
    var milieu := LIEU+Vector3(0,1.25,.6)
    exposer(1.7 if temps>=9.5 and temps<13.5 else 1.0)   # visage à contre-jour
    if temps<2.6:
        var devant := Vector3(-sin(attend.direction),0,-cos(attend.direction))
        voir(b+devant*1.9+Vector3(0,.05,-.55),b+Vector3(0,-.22,0),32.0)
    elif temps<5.2:
        voir(LIEU+Vector3(-3.0,1.55,-2.6),LIEU+Vector3(0,1.05,2.2),44.0)
    elif temps<9.5:
        voir(milieu+Vector3(-3.1,.25,0),milieu,34.0)
    elif temps<13.5:
        voir(b+Vector3(-.42,.10,-.75),a+Vector3(0,-.05,0),26.0)
    elif temps<17.5:
        voir(a+Vector3(-.42,.10,.75),b+Vector3(0,-.05,0),26.0)
    else:
        voir(LIEU+Vector3(-3.4,1.5,-3.0),LIEU+Vector3(0,1.05,.3),42.0)

func exposer(part: float) -> void:
    for ambiance in monde.find_children("*","WorldEnvironment",true,false):
        ambiance.environment.tonemap_exposure = exposition*part

func voir(depuis: Vector3, vers: Vector3, champ: float) -> void:
    camera.fov = champ
    camera.global_position = depuis
    camera.look_at(vers)
