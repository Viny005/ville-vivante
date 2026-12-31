extends SkeletonModifier3D
## Superpose le bras droit qui tient le téléphone à la marche en cours.
## Les os sont lus dans l'animation « Telephone_main_droite » du modèle.
const MEMBRES := ["clavicle_r","upperarm_r","lowerarm_r","hand_r","thumb_01_r","thumb_02_r","thumb_03_r",
    "index_01_r","index_02_r","index_03_r","middle_01_r","middle_02_r","middle_03_r",
    "ring_01_r","ring_02_r","ring_03_r","pinky_01_r","pinky_02_r","pinky_03_r","head"]
var source: Animation
var cible := 0.0
var melange := 0.0
var _poses: Dictionary = {}

func _ready() -> void:
    var squelette := get_skeleton()
    if source==null or squelette==null:
        return
    for piste in source.get_track_count():
        if source.track_get_type(piste)!=Animation.TYPE_ROTATION_3D:
            continue
        var nom := source.track_get_path(piste).get_concatenated_subnames()
        if String(nom) in MEMBRES:
            _poses[squelette.find_bone(nom)] = source.rotation_track_interpolate(piste,0.0)

func _process(delta: float) -> void:
    melange = move_toward(melange,cible,delta*4.0)
    active = melange>0.0

func _process_modification_with_delta(_delta: float) -> void:
    var squelette := get_skeleton()
    var part := smoothstep(0.0,1.0,melange)
    for os: int in _poses:
        squelette.set_bone_pose_rotation(os,squelette.get_bone_pose_rotation(os).slerp(_poses[os],part))
