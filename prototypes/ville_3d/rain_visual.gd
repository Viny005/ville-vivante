extends MultiMeshInstance3D
## Pluie originale : volume extérieur autour du joueur. Un seul MultiMesh,
## budget borné et réutilisé ; pas de corps physiques ni d'objets par goutte.
const CAPACITY := 800
const RADIUS := 12.0
const HEIGHT := 11.0
var drops: Array[Vector3] = []
var ages: Array[float] = []
## Volumes couverts, dans le monde : la pluie se voit dehors mais n'y tombe pas.
var abris: Array[AABB] = []
var elapsed := 0.0
var accumulated := 0.0
var current_count := 0
var last_transforms: Array[Transform3D] = []

func _ready() -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = 52838
    var streak := BoxMesh.new()
    streak.size = Vector3(.012,.30,.012)
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(.77,.85,.96,.29)
    mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    streak.material = mat
    var batch := MultiMesh.new()
    batch.transform_format = MultiMesh.TRANSFORM_3D
    batch.mesh = streak
    batch.instance_count = CAPACITY
    batch.visible_instance_count = 0
    multimesh = batch
    cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    custom_aabb = AABB(Vector3(-RADIUS,-.5,-RADIUS),Vector3(RADIUS*2,HEIGHT+1.0,RADIUS*2))
    for i in CAPACITY:
        drops.append(Vector3(rng.randf_range(-RADIUS,RADIUS),rng.randf_range(0,HEIGHT),rng.randf_range(-RADIUS,RADIUS)))
        ages.append(rng.randf_range(.72,1.3))
        last_transforms.append(Transform3D.IDENTITY)
    visible = false

func update_rain(delta: float, center: Vector3, intensity: float, wind: float, maximum: int, enabled: bool) -> void:
    var count := clampi(roundi(float(maximum)*clampf(intensity,0,1)),0,CAPACITY) if enabled else 0
    var previous_count := current_count
    current_count = count
    multimesh.visible_instance_count = count
    visible = count>0
    if not visible:
        accumulated = 0.0
        return
    global_position = Vector3(center.x,center.y,center.z)
    accumulated += maxf(delta,0.0)
    if accumulated<1.0/30.0 and delta>0.0 and previous_count==count:
        return
    elapsed = fmod(elapsed+accumulated,2400.0)
    accumulated = 0.0
    var lean := Basis(Vector3.FORWARD,clampf(wind,0,1)*.20)
    for i in count:
        var start := drops[i]
        var phase := elapsed*ages[i]
        var point := Vector3(fposmod(start.x+RADIUS+phase*wind*1.8,RADIUS*2)-RADIUS,
            fposmod(start.y-phase*(7.8+intensity*3.0),HEIGHT),start.z)
        for abri in abris:
            if abri.has_point(global_position+point):
                point.y = -60.0
        # Le renderer headless ne restitue pas toujours les matrices du GPU ;
        # garder le tampon CPU effectivement envoyé au MultiMesh.
        last_transforms[i] = Transform3D(lean.scaled_local(Vector3(1,.75+ages[i]*.32,1)),point)
        multimesh.set_instance_transform(i,last_transforms[i])
