extends Node3D
## Un animal : son corps, ses couleurs, sa finesse d'affichage et ses gestes.
## Aucune décision ici : faune.gd choisit où il va. Avant local +Z.
const SHADER = preload("res://animaux/animal.gdshader")
const ORDRE := ["chien","chevre","poule","milan"]
## Demi-encombrement (m), distance de garde aux gens (m), vitesse de rotation (rad/s).
const CORPS := {"chien":{"rayon":.42,"garde":.9,"tour":3.2},"chevre":{"rayon":.42,"garde":1.2,"tour":2.6},
    "poule":{"rayon":.19,"garde":1.3,"tour":5.0},"milan":{"rayon":.7,"garde":0.0,"tour":1.0}}
const COUCHES := ["couche","dort"]
var espece := ""
var rayon := .4
var garde := 1.0
var tour := 3.0
var geste := ""
var finesse := -1
var allure := 0.0   ## vitesse réelle au sol, m/s
var mailles: Array[MeshInstance3D] = []
var ombre: MeshInstance3D
var lecteur: AnimationPlayer
var matiere := ShaderMaterial.new()
var _retard := 0.0
var _rang := 0

func naitre(quoi: String, robe: Dictionary, graine: int) -> void:
    espece = quoi
    rayon = CORPS[quoi].rayon
    garde = CORPS[quoi].garde
    tour = CORPS[quoi].tour
    _rang = graine
    var corps: Node3D = load("res://animaux/modeles/%s.scn" % quoi).instantiate()
    add_child(corps)
    lecteur = corps.get_node("gestes")
    lecteur.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
    matiere.shader = SHADER
    matiere.set_shader_parameter("espece",ORDRE.find(quoi))
    matiere.set_shader_parameter("graine",float(graine))
    vetir(robe)
    for enfant in corps.get_node("squelette").get_children():
        var maille := enfant as MeshInstance3D
        maille.material_override = matiere
        maille.visible = false
        mailles.append(maille)
    if quoi!="milan":
        # Les poils du modèle complet ne servent pas à l'ombre : le modèle moyen la porte.
        mailles[0].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        ombre = mailles[1].duplicate()
        ombre.name = "ombre"
        ombre.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
        mailles[1].get_parent().add_child(ombre)
    else:
        for maille in mailles:
            maille.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    # Deux animaux voisins ne sont ni de même taille ni en cadence.
    corps.scale = Vector3.ONE*(1.0+.05*sin(graine*2.4))

func vetir(robe: Dictionary) -> void:
    for cle in ["dos","dessous","masque","tache"]:
        var c := Color(robe[cle])
        matiere.set_shader_parameter(cle,Vector3(c.r,c.g,c.b))
    matiere.set_shader_parameter("taches",float(robe.taches))

func mouiller(valeur: float) -> void:
    matiere.set_shader_parameter("mouille",valeur)

## -1 : caché. 0 : poils ou plumes complets. Ensuite, de plus en plus léger.
func montrer(niveau: int, avec_ombre: bool = true) -> void:
    niveau = mini(niveau,mailles.size()-1)
    if niveau!=finesse:
        finesse = niveau
        visible = niveau>=0
        for i in mailles.size():
            mailles[i].visible = i==niveau
    if ombre!=null:
        ombre.visible = niveau==0 and avec_ombre
        for i in range(1,mailles.size()):
            mailles[i].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if avec_ombre else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func jouer(nom: String) -> void:
    if nom==geste:
        return
    var pose := nom in COUCHES or geste in COUCHES
    lecteur.play(nom,0.0 if geste.is_empty() else .9 if pose else .3)
    if geste.is_empty():
        lecteur.seek(fposmod(_rang*1.37,lecteur.current_animation_length),false)
    geste = nom

func vitesse_du(nom: String) -> float:
    return float(lecteur.get_animation(nom).get_meta("vitesse",0.0))

## Les pieds suivent le sol : la cadence vient de la vitesse réelle. Loin ou hors
## de vue, l'animation avance par à-coups moins fréquents, puis plus du tout.
func animer(delta: float, periode: float) -> void:
    if periode<0:
        return
    var normale := vitesse_du(geste)
    lecteur.speed_scale = clampf(allure/normale,.35,1.6) if normale>.01 and espece!="milan" else 1.0
    _retard += delta
    if _retard>=periode:
        lecteur.advance(_retard)
        _retard = 0.0
