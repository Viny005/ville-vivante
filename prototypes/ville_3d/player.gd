extends CharacterBody3D
## Capsule physique, personnage articulé et animation procédurale de marche.

var identity := ""
var active := false
var direction := 0.0
var figure: Node3D
var hips: Node3D
var left_leg: Node3D
var right_leg: Node3D
var left_arm: Node3D
var right_arm: Node3D
var phase := 0.0
var phone: MeshInstance3D
const SKIN := Color("#6a422d")

func configure(display_name: String, shirt: Color, pants: Color, skin: Color) -> void:
    identity = display_name
    name = display_name
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.30
    capsule.height = 1.76
    var collider := CollisionShape3D.new()
    collider.shape = capsule
    collider.position.y = .88
    add_child(collider)
    collision_layer = 2
    collision_mask = 1
    floor_snap_length = .25
    floor_max_angle = deg_to_rad(48)
    figure = Node3D.new()
    add_child(figure)
    hips = Node3D.new()
    hips.position.y = .91
    figure.add_child(hips)
    part(hips, Vector3(0,.04,0), Vector3(.35,.25,.24), pants)
    rounded(hips,Vector3(0,.34,0),Vector3(.44,.55,.27),shirt)
    part(hips,Vector3(0,.62,0),Vector3(.12,.15,.13),skin)
    rounded(hips,Vector3(0,.77,0),Vector3(.25,.33,.23),skin)
    rounded(hips,Vector3(0,.89,-.01),Vector3(.255,.12,.23),Color("#211b17"))
    left_leg = limb(hips,Vector3(-.12,0,0),.84,.17,pants,skin,true)
    right_leg = limb(hips,Vector3(.12,0,0),.84,.17,pants,skin,true)
    left_arm = limb(hips,Vector3(-.26,.49,0),.62,.12,shirt,skin,false)
    right_arm = limb(hips,Vector3(.26,.49,0),.62,.12,shirt,skin,false)
    phone = part(right_arm,Vector3(0,-.52,.11),Vector3(.08,.15,.024),Color("#202731"))
    phone.visible = false

func part(parent: Node3D, at: Vector3, size: Vector3, tint: Color) -> MeshInstance3D:
    var instance := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    instance.mesh = mesh
    var material := StandardMaterial3D.new()
    material.albedo_color = tint
    material.roughness = .86
    instance.material_override = material
    instance.position = at
    parent.add_child(instance)
    return instance

func rounded(parent: Node3D, at: Vector3, size: Vector3, tint: Color) -> void:
    var instance := MeshInstance3D.new()
    var mesh := SphereMesh.new()
    mesh.radial_segments = 12
    mesh.rings = 8
    instance.mesh = mesh
    instance.scale = size
    instance.position = at
    var mat := StandardMaterial3D.new()
    mat.albedo_color = tint
    mat.roughness = .84
    instance.material_override = mat
    parent.add_child(instance)

func limb(parent: Node3D, at: Vector3, length: float, width: float, cloth: Color, skin: Color, leg: bool) -> Node3D:
    var joint := Node3D.new()
    parent.add_child(joint)
    joint.position = at
    rounded(joint, Vector3(0,-length*.26,0),Vector3(width,length*.58,width),cloth)
    rounded(joint, Vector3(0,-length*.68,0),Vector3(width*.88,length*.49,width*.9),cloth if leg else skin)
    if leg:
        rounded(joint,Vector3(0,-length+.04,-.055),Vector3(.17,.13,.29),Color("#2b2926"))
    else:
        rounded(joint,Vector3(0,-length+.035,0),Vector3(.105,.15,.105),skin)
    return joint

func drive(input: Vector2, camera_yaw: float, running: bool, delta: float, phone_open: bool) -> void:
    if active:
        var movement := Vector3(input.x,0,input.y).rotated(Vector3.UP,camera_yaw)
        var speed := 5.6 if running else 3.2
        velocity.x = move_toward(velocity.x,movement.x*speed,delta*24)
        velocity.z = move_toward(velocity.z,movement.z*speed,delta*24)
        if movement.length() > .1:
            direction = atan2(-movement.x,-movement.z)
        figure.rotation.y = lerp_angle(figure.rotation.y,direction,1.0-exp(-14.0*delta))
    else:
        velocity.x = 0
        velocity.z = 0
    velocity.y = 0 if is_on_floor() else maxf(velocity.y - delta*22,-25)
    move_and_slide()
    var pace := Vector2(velocity.x,velocity.z).length()
    phase = fmod(phase+delta*(4.0+pace*1.6),TAU)
    var swing := sin(phase)*minf(.65,pace*.14)
    left_leg.rotation.x = swing
    right_leg.rotation.x = -swing
    left_arm.rotation.x = -swing*.66
    right_arm.rotation.x = 1.18 if active and phone_open else swing*.66
    phone.visible = active and phone_open
    hips.position.y = .91 + absf(sin(phase))*minf(.03,pace*.006)
