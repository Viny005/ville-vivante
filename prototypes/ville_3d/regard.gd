extends SkeletonModifier3D
## Regard vivant : la tête et les yeux se tournent vers un point proche, et les
## yeux bougent par petites saccades. S'ajoute à l'animation en cours.
const YEUX := ["eye_l","eye_r"]
const LACET_MAX := 1.15
const TANGAGE_MAX := .42
## Au-delà de cet angle, la personne regardée est derrière : on l'ignore.
const CHAMP := 1.75
var cible: Variant = null   ## Vector3 du monde, ou null
var poids := 0.0
var acquiesce := 0.0   ## 0 à 1 : hochements de tête de celui qui écoute
var _temps := 0.0
var _lacet := 0.0
var _tangage := 0.0
var _saccade := Vector2.ZERO
var _attente := 0.0
var _cou := -1
var _tete := -1
var _yeux: Array[int] = []

func _ready() -> void:
    var squelette := get_skeleton()
    if squelette==null:
        return
    _cou = squelette.find_bone("neck_01")
    _tete = squelette.find_bone("head")
    for nom: String in YEUX:
        var os := squelette.find_bone(nom)
        if os>=0:
            _yeux.append(os)

func _process_modification_with_delta(delta: float) -> void:
    var squelette := get_skeleton()
    if squelette==null or _tete<0 or _cou<0:
        return
    var but := 0.0
    if cible!=null:
        var vers: Vector3 = squelette.global_transform.affine_inverse()*(cible as Vector3)-squelette.get_bone_global_pose(_tete).origin
        var lacet := atan2(-vers.x,-vers.z)
        if absf(lacet)<CHAMP and vers.length()>.2:
            but = 1.0
            _lacet = lerpf(_lacet,clampf(lacet,-LACET_MAX,LACET_MAX),minf(1.0,delta*5.0))
            _tangage = lerpf(_tangage,clampf(atan2(vers.y,Vector2(vers.x,vers.z).length()),-TANGAGE_MAX,TANGAGE_MAX),minf(1.0,delta*5.0))
    poids = move_toward(poids,but,delta*2.2)
    _attente -= delta
    if _attente<=0.0:
        _attente = randf_range(.4,2.6)
        _saccade = Vector2(randf_range(-.09,.09),randf_range(-.04,.04))
    var part := smoothstep(0.0,1.0,poids)
    if part>0.0:
        _tourner(squelette,_cou,_lacet*.25*part,_tangage*.25*part)
        _tourner(squelette,_tete,_lacet*.50*part,_tangage*.50*part)
    _temps += delta
    # Deux ou trois petits hochements, puis une pause.
    var hoche := acquiesce*maxf(0.0,sin(_temps*1.1))*sin(_temps*7.5)*.045
    if absf(hoche)>.0005:
        _tourner(squelette,_tete,0.0,hoche)
    for os in _yeux:
        _tourner(squelette,os,_lacet*.25*part+_saccade.x,_tangage*.25*part+_saccade.y)

## Rotation ajoutée dans le repère du personnage (avant -Z), sans déplacer l'os.
func _tourner(squelette: Skeleton3D, os: int, lacet: float, tangage: float) -> void:
    var pose := squelette.get_bone_global_pose(os)
    pose.basis = Basis(Vector3.UP,lacet)*Basis(Vector3.RIGHT,tangage)*pose.basis
    squelette.set_bone_global_pose(os,pose)
