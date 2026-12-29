extends Node3D

var player
var fire_cooldown := 0.0
var reload_time := 0.0
var shot_index := 0
var muzzle_light: OmniLight3D
var audio_player: AudioStreamPlayer
var playback: AudioStreamGeneratorPlayback
var rifle_root: Node3D

func _ready() -> void:
    _build_viewmodel()
    audio_player = AudioStreamPlayer.new()
    var stream := AudioStreamGenerator.new()
    stream.mix_rate = 22050
    stream.buffer_length = 0.12
    audio_player.stream = stream
    add_child(audio_player)
    audio_player.play()
    playback = audio_player.get_stream_playback() as AudioStreamGeneratorPlayback

func _mat(color: Color, rough: float, metal: float) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = rough
    m.metallic = metal
    return m

func _part(parent: Node3D, pos: Vector3, size: Vector3, material: Material) -> void:
    var mesh := BoxMesh.new()
    mesh.size = size
    var node := MeshInstance3D.new()
    node.mesh = mesh
    node.material_override = material
    node.position = pos
    parent.add_child(node)

func _build_viewmodel() -> void:
    rifle_root = Node3D.new()
    add_child(rifle_root)
    var steel := _mat(Color(0.12, 0.15, 0.17), 0.24, 0.88)
    var polymer := _mat(Color(0.19, 0.16, 0.12), 0.72, 0.05)
    var grip := _mat(Color(0.055, 0.06, 0.06), 0.86, 0.0)
    var sleeve := _mat(Color(0.10, 0.13, 0.12), 0.9, 0.0)
    var glove := _mat(Color(0.07, 0.08, 0.075), 0.82, 0.0)
    _part(rifle_root, Vector3(0, 0, -0.10), Vector3(0.15, 0.16, 0.62), steel)
    _part(rifle_root, Vector3(0, -0.015, -0.49), Vector3(0.13, 0.13, 0.72), steel)
    _part(rifle_root, Vector3(0, -0.035, -1.05), Vector3(0.09, 0.11, 0.48), steel)
    _part(rifle_root, Vector3(0, -0.11, -0.12), Vector3(0.12, 0.28, 0.23), polymer)
    _part(rifle_root, Vector3(0, -0.24, -0.42), Vector3(0.13, 0.32, 0.18), polymer)
    _part(rifle_root, Vector3(0, 0.11, 0.18), Vector3(0.12, 0.13, 0.26), steel)
    _part(rifle_root, Vector3(0, 0.19, 0.18), Vector3(0.2, 0.055, 0.16), grip)
    _part(rifle_root, Vector3(-0.12, -0.16, -0.32), Vector3(0.18, 0.12, 0.22), grip)
    _part(rifle_root, Vector3(0.10, -0.17, -0.76), Vector3(0.16, 0.12, 0.18), grip)
    # First-person sleeves and padded tactical gloves.
    _part(rifle_root, Vector3(-0.25, -0.34, -0.40), Vector3(0.19, 0.18, 0.48), sleeve)
    _part(rifle_root, Vector3(-0.17, -0.27, -0.70), Vector3(0.20, 0.13, 0.22), glove)
    _part(rifle_root, Vector3(0.25, -0.35, -0.22), Vector3(0.18, 0.17, 0.42), sleeve)
    _part(rifle_root, Vector3(0.18, -0.27, -0.51), Vector3(0.19, 0.13, 0.22), glove)
    var optic := MeshInstance3D.new()
    var ring := TorusMesh.new()
    ring.inner_radius = 0.045
    ring.outer_radius = 0.062
    optic.mesh = ring
    optic.material_override = steel
    optic.position = Vector3(0, 0.22, -0.18)
    rifle_root.add_child(optic)
    var muzzle := OmniLight3D.new()
    muzzle.light_color = Color(1.0, 0.58, 0.19)
    muzzle.light_energy = 0.0
    muzzle.omni_range = 4.0
    muzzle.position = Vector3(0, 0, -1.34)
    rifle_root.add_child(muzzle)
    muzzle_light = muzzle

func _process(delta: float) -> void:
    fire_cooldown = max(0.0, fire_cooldown - delta)
    reload_time = max(0.0, reload_time - delta)
    rifle_root.position.z = move_toward(rifle_root.position.z, 0.0, delta * 0.8)
    if muzzle_light:
        muzzle_light.light_energy = move_toward(muzzle_light.light_energy, 0.0, delta * 18.0)

func fire() -> void:
    if fire_cooldown > 0.0 or reload_time > 0.0 or player.current_ammo <= 0:
        return
    fire_cooldown = 0.095
    player.current_ammo -= 1
    shot_index += 1
    var spray := Vector2(sin(float(shot_index) * 1.71) * 0.006, 0.012 + float(shot_index) * 0.0007)
    player.recoil += spray
    rifle_root.position.z = 0.075
    muzzle_light.light_energy = 3.2
    _synthesize_shot()
    var origin := player.camera.global_position
    var direction := -player.camera.global_transform.basis.z
    direction += Vector3(randf_range(-0.012, 0.012), randf_range(-0.01, 0.01), 0)
    var query := PhysicsRayQueryParameters3D.create(origin, origin + direction.normalized() * 100.0)
    query.exclude = [player.get_rid()]
    query.collide_with_areas = true
    var hit := player.get_world_3d().direct_space_state.intersect_ray(query)
    if not hit.is_empty():
        var collider = hit.get("collider")
        var damage := 34
        var target = collider
        if collider is Area3D:
            damage = int(float(damage) * float(collider.get_meta("damage_multiplier", 1.0)))
            target = collider.get_parent().get_parent()
        if target and target.has_method("receive_hit"):
            target.receive_hit(hit.get("position"), hit.get("normal"), damage, collider)
        _impact(hit.get("position"), hit.get("normal"))

func reload() -> void:
    if reload_time > 0.0 or player.current_ammo >= 30 or player.reserve_ammo <= 0:
        return
    reload_time = 1.45
    await get_tree().create_timer(1.45).timeout
    var needed := 30 - player.current_ammo
    var loaded := min(needed, player.reserve_ammo)
    player.current_ammo += loaded
    player.reserve_ammo -= loaded
    shot_index = 0

func _impact(pos: Vector3, normal: Vector3) -> void:
    var mark := MeshInstance3D.new()
    var sphere := SphereMesh.new()
    sphere.radius = 0.035
    sphere.height = 0.07
    mark.mesh = sphere
    mark.material_override = _mat(Color(0.035, 0.03, 0.025), 1.0, 0.0)
    player.get_tree().current_scene.add_child(mark)
    mark.global_position = pos + normal * 0.012
    mark.look_at(mark.global_position + normal, Vector3.UP)
    get_tree().create_timer(12.0).timeout.connect(mark.queue_free)

func _synthesize_shot() -> void:
    if playback == null:
        return
    var frames := PackedVector2Array()
    for i in range(900):
        var t := float(i) / 22050.0
        var envelope := exp(-t * 34.0)
        var noise := randf_range(-1.0, 1.0)
        var sample := (sin(t * TAU * 92.0) * 0.52 + noise * 0.48) * envelope * 0.65
        frames.append(Vector2(sample, sample))
    playback.push_buffer(frames)
