extends Node3D

# First rendering/performance test. Geometry is deliberately procedural so the
# project has no paid dependencies or missing external assets.
var world := Node3D.new()

func _ready() -> void:
    add_child(world)
    _make_environment()
    _make_ground()
    _make_factory()
    _make_pipes()
    _make_cover()
    _make_weapon_mockup()
    _make_lighting()
    _make_camera()

func _mat(color: Color, roughness := 0.82, metallic := 0.0) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = roughness
    m.metallic = metallic
    return m

func _box(parent: Node3D, size: Vector3, pos: Vector3, material: Material) -> MeshInstance3D:
    var mesh := BoxMesh.new()
    mesh.size = size
    var node := MeshInstance3D.new()
    node.mesh = mesh
    node.position = pos
    node.material_override = material
    parent.add_child(node)
    return node

func _cylinder(parent: Node3D, radius: float, height: float, pos: Vector3, material: Material) -> MeshInstance3D:
    var mesh := CylinderMesh.new()
    mesh.top_radius = radius
    mesh.bottom_radius = radius
    mesh.height = height
    var node := MeshInstance3D.new()
    node.mesh = mesh
    node.position = pos
    node.material_override = material
    parent.add_child(node)
    return node

func _make_environment() -> void:
    var env := WorldEnvironment.new()
    var e := Environment.new()
    e.background_mode = Environment.BG_SKY
    e.sky = Sky.new()
    var sky_mat := ProceduralSkyMaterial.new()
    sky_mat.sky_top_color = Color(0.12, 0.2, 0.31)
    sky_mat.sky_horizon_color = Color(0.63, 0.66, 0.66)
    sky_mat.ground_bottom_color = Color(0.12, 0.13, 0.12)
    sky_mat.ground_horizon_color = Color(0.43, 0.42, 0.37)
    e.sky.sky_material = sky_mat
    e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
    e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    e.tonemap_exposure = 1.0
    e.glow_enabled = true
    env.environment = e
    add_child(env)

func _make_ground() -> void:
    var ground := _box(world, Vector3(90, 1, 90), Vector3(0, -0.55, -12), _mat(Color(0.17,0.18,0.17), 0.98))
    ground.name = "Asphalt"
    for i in range(18):
        var x := randf_range(-18, 18)
        var z := randf_range(-32, 7)
        var puddle := _box(world, Vector3(randf_range(1.0,4.0),0.012,randf_range(0.5,2.0)), Vector3(x,-0.035,z), _mat(Color(0.12,0.17,0.19,0.82),0.12,0.25))
        puddle.name = "Puddle"

func _make_factory() -> void:
    var brick := _mat(Color(0.31,0.25,0.21))
    var concrete := _mat(Color(0.34,0.36,0.35))
    var dark := _mat(Color(0.095,0.11,0.12),0.5,0.6)
    _box(world, Vector3(25,12,2), Vector3(0,5,-27), brick)
    _box(world, Vector3(24,7,2.4), Vector3(0,14,-27), concrete)
    for x in range(-10,11,4):
        _box(world, Vector3(1.8,2.8,0.12), Vector3(x,7,-25.9), dark)
        _box(world, Vector3(1.8,2.8,0.12), Vector3(x,13,-25.7), dark)
    _box(world, Vector3(2,20,2), Vector3(-14,9,-20), concrete)
    _box(world, Vector3(2,20,2), Vector3(14,9,-20), concrete)
    _box(world, Vector3(32,1,18), Vector3(0,20,-27), dark)
    _cylinder(world, 1.05, 17, Vector3(18,8,-30), _mat(Color(0.42,0.31,0.24),0.65,0.45))

func _make_pipes() -> void:
    var metal := _mat(Color(0.27,0.3,0.31),0.38,0.72)
    var pipe := _cylinder(world,0.55,36,Vector3(-1,7,-13),metal)
    pipe.rotation.z = PI/2
    for x in [-12.0, 10.0]:
        _box(world,Vector3(0.35,7,0.35),Vector3(x,3.2,-13),metal)
    _box(world,Vector3(0.3,0.3,35),Vector3(-18,0.15,-15),_mat(Color(0.26,0.27,0.24)))

func _make_cover() -> void:
    var concrete := _mat(Color(0.38,0.39,0.36))
    _box(world,Vector3(4,1.4,1.1),Vector3(7,0.2,-4),concrete)
    _box(world,Vector3(1.1,1.4,3.8),Vector3(9,0.2,-5.2),concrete)
    var rust := _mat(Color(0.34,0.16,0.09),0.75,0.25)
    _cylinder(world,0.55,1.2,Vector3(-8,0.1,-7),rust)
    var bus := _mat(Color(0.26,0.29,0.28),0.55,0.35)
    _box(world,Vector3(7,2.7,2.5),Vector3(12,1,-14),bus)
    for x in [9.5,11.5,13.5]:
        _box(world,Vector3(1.4,0.8,0.06),Vector3(x,1.5,-12.72),_mat(Color(0.055,0.075,0.085),0.2,0.2))

func _make_weapon_mockup() -> void:
    # Temporary silhouette only; replace with a properly licensed first-person
    # weapon/arms asset before judging final visual quality.
    var gun := Node3D.new()
    gun.name = "WeaponPlaceholder"
    gun.position = Vector3(0.52,-0.43,-1.15)
    add_child(gun)
    var black := _mat(Color(0.045,0.052,0.055),0.42,0.72)
    _box(gun,Vector3(0.22,0.2,0.95),Vector3(0,0,0),black)
    _box(gun,Vector3(0.28,0.11,0.28),Vector3(0,0.14,-0.18),black)
    _box(gun,Vector3(0.1,0.12,0.2),Vector3(0,0.24,-0.18),_mat(Color(0.025,0.03,0.03),0.2,0.3))
    _box(gun,Vector3(0.14,0.28,0.18),Vector3(0,-0.2,0.2),black)

func _make_lighting() -> void:
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48,-28,0)
    sun.light_energy = 1.35
    sun.shadow_enabled = true
    sun.directional_shadow_max_distance = 55
    add_child(sun)

func _make_camera() -> void:
    var camera := Camera3D.new()
    camera.position = Vector3(0,1.65,4.5)
    camera.rotation_degrees = Vector3(-2,0,0)
    camera.fov = 78
    camera.current = true
    add_child(camera)
