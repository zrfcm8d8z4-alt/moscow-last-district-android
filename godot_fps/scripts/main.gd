extends Node3D

const PLAYER_SCENE_HUD = preload("res://scenes/hud.tscn")
const PlayerScript = preload("res://scripts/player.gd")
const BotScript = preload("res://scripts/bot_ai.gd")

var player: CharacterBody3D
var hud: CanvasLayer
var frags := 0
var round_time := 0.0
var spawn_points := [Vector3(-12, 0, -9), Vector3(12, 0, -9), Vector3(-12, 0, 10), Vector3(12, 0, 10), Vector3(0, 0, 14)]

func _ready() -> void:
    _build_environment()
    _build_arena()
    player = PlayerScript.new()
    player.name = "Player"
    player.position = Vector3(0, 0.1, 8)
    add_child(player)
    player.frag_scored.connect(_on_frag)
    hud = PLAYER_SCENE_HUD.instantiate()
    add_child(hud)
    hud.get_node("TouchControls").bind_player(player)
    for i in range(5):
        _spawn_bot(i)

func _process(delta: float) -> void:
    round_time += delta
    if hud:
        hud.get_node("TouchControls").set_status(player.health, frags, player.current_ammo, player.reserve_ammo, round_time)

func _build_environment() -> void:
    var world := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    var sky := Sky.new()
    var sky_mat := ProceduralSkyMaterial.new()
    sky_mat.sky_top_color = Color(0.12, 0.23, 0.34)
    sky_mat.sky_horizon_color = Color(0.72, 0.72, 0.65)
    sky_mat.ground_bottom_color = Color(0.12, 0.12, 0.11)
    sky_mat.ground_horizon_color = Color(0.48, 0.47, 0.42)
    sky.sky_material = sky_mat
    env.sky = sky
    env.tonemap_mode = Environment.TONE_MAPPER_ACES
    env.tonemap_exposure = 1.12
    env.glow_enabled = true
    env.glow_intensity = 0.18
    env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
    env.ambient_light_energy = 0.65
    world.environment = env
    add_child(world)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48, -32, 0)
    sun.light_energy = 1.65
    sun.shadow_enabled = true
    sun.directional_shadow_max_distance = 70.0
    add_child(sun)

func _noise_texture(seed_value: int, frequency: float, normal_map := false) -> NoiseTexture2D:
    var noise := FastNoiseLite.new()
    noise.seed = seed_value
    noise.frequency = frequency
    noise.fractal_octaves = 4
    noise.fractal_gain = 0.48
    var texture := NoiseTexture2D.new()
    texture.width = 256
    texture.height = 256
    texture.noise = noise
    texture.seamless = true
    texture.as_normal_map = normal_map
    texture.bump_strength = 0.22
    return texture

func _material(color: Color, rough := 0.8, metal := 0.0, seed_value := 11) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.albedo_texture = _noise_texture(seed_value, 0.075)
    m.normal_enabled = true
    m.normal_texture = _noise_texture(seed_value + 1, 0.12, true)
    m.normal_scale = 0.32
    m.roughness = rough
    m.roughness_texture = _noise_texture(seed_value + 2, 0.09)
    m.metallic = metal
    if metal > 0.0:
        m.metallic_texture = _noise_texture(seed_value + 3, 0.055)
    return m

func _box(parent: Node3D, pos: Vector3, size: Vector3, mat: Material, collision := true) -> MeshInstance3D:
    var mesh := BoxMesh.new()
    mesh.size = size
    var instance := MeshInstance3D.new()
    instance.mesh = mesh
    instance.material_override = mat
    instance.position = pos
    instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
    parent.add_child(instance)
    if collision:
        var body := StaticBody3D.new()
        body.position = pos
        var shape := CollisionShape3D.new()
        var box_shape := BoxShape3D.new()
        box_shape.size = size
        shape.shape = box_shape
        body.add_child(shape)
        parent.add_child(body)
    return instance

func _build_arena() -> void:
    var concrete := _material(Color(0.43, 0.43, 0.39), 0.92, 0.0, 101)
    var metal := _material(Color(0.20, 0.25, 0.27), 0.34, 0.82, 211)
    var rust := _material(Color(0.38, 0.19, 0.10), 0.72, 0.55, 307)
    var wood := _material(Color(0.34, 0.22, 0.12), 0.88, 0.0, 401)
    _box(self, Vector3(0, -0.5, 0), Vector3(42, 1, 42), concrete)
    for x in [-21.0, 21.0]:
        _box(self, Vector3(x, 3.0, 0), Vector3(1, 7, 42), concrete)
    for z in [-21.0, 21.0]:
        _box(self, Vector3(0, 3.0, z), Vector3(42, 7, 1), concrete)
    _box(self, Vector3(0, 1.5, -13), Vector3(12, 3, 0.8), concrete)
    _box(self, Vector3(-8, 1.0, 0), Vector3(0.8, 2, 13), concrete)
    _box(self, Vector3(8, 1.0, 1), Vector3(0.8, 2, 11), concrete)
    _box(self, Vector3(-5, 0.65, -5), Vector3(3.0, 1.3, 2.5), wood)
    _box(self, Vector3(-5, 1.95, -5), Vector3(3.0, 1.3, 2.5), wood)
    _box(self, Vector3(5, 0.8, 5), Vector3(4.8, 1.6, 2.2), metal)
    _box(self, Vector3(5, 0.8, -7), Vector3(4.5, 1.6, 2.3), rust)
    _box(self, Vector3(-13, 0.9, 8), Vector3(2.8, 1.8, 2.4), metal)
    _box(self, Vector3(12, 0.65, -3), Vector3(2.5, 1.3, 2.5), wood)
    _box(self, Vector3(0, 0.15, 0), Vector3(2.2, 0.3, 2.2), rust, false)
    var probe := ReflectionProbe.new()
    probe.position = Vector3(0, 2.2, 0)
    probe.size = Vector3(18, 6, 18)
    probe.update_mode = ReflectionProbe.UPDATE_ONCE
    add_child(probe)
    for x in [-15.0, 15.0]:
        _box(self, Vector3(x, 4.5, 0), Vector3(0.18, 9, 0.18), metal)
        var lamp := OmniLight3D.new()
        lamp.position = Vector3(x, 5.2, 0)
        lamp.light_energy = 0.7
        lamp.omni_range = 9
        add_child(lamp)

func _spawn_bot(index: int) -> void:
    var bot := BotScript.new()
    bot.position = spawn_points[index % spawn_points.size()]
    bot.player = player
    bot.died.connect(_on_bot_died)
    add_child(bot)

func _on_bot_died(bot: Node3D) -> void:
    frags += 1
    if is_instance_valid(bot):
        bot.queue_free()
    await get_tree().create_timer(2.0).timeout
    _spawn_bot(randi() % spawn_points.size())

func _on_frag() -> void:
    pass
