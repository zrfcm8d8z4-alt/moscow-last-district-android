extends CharacterBody3D

signal died(bot: Node3D)

var player: Node3D
var health := 100
var fire_timer := 0.0
var strafe_timer := 0.0
var strafe_dir := 1.0
var patrol_target := Vector3.ZERO
var state_time := 0.0
var body_root: Node3D

func _ready() -> void:
    collision_layer = 0
    collision_mask = 1
    var capsule := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.36
    shape.height = 1.72
    capsule.shape = shape
    capsule.position.y = 0.86
    add_child(capsule)
    _build_character()
    patrol_target = global_position + Vector3(randf_range(-7, 7), 0, randf_range(-7, 7))

func _mat(c: Color, rough := 0.8, metal := 0.0) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = c
    m.roughness = rough
    m.metallic = metal
    return m

func _piece(parent: Node3D, pos: Vector3, scale: Vector3, mat: Material, sphere := false) -> MeshInstance3D:
    var node := MeshInstance3D.new()
    if sphere:
        var sm := SphereMesh.new()
        sm.radius = scale.x * 0.5
        sm.height = scale.y
        node.mesh = sm
    else:
        var bm := BoxMesh.new()
        bm.size = scale
        node.mesh = bm
    node.material_override = mat
    node.position = pos
    parent.add_child(node)
    return node

func _build_character() -> void:
    body_root = Node3D.new()
    add_child(body_root)
    var cloth := _mat(Color(0.13, 0.17, 0.15))
    var vest := _mat(Color(0.22, 0.20, 0.15))
    var dark := _mat(Color(0.055, 0.065, 0.06), 0.45)
    var skin := _mat(Color(0.48, 0.34, 0.25))
    _piece(body_root, Vector3(0, 1.05, 0), Vector3(0.62, 0.76, 0.34), vest)
    _piece(body_root, Vector3(0, 1.52, 0), Vector3(0.29, 0.34, 0.29), skin, true)
    _piece(body_root, Vector3(0, 1.72, 0), Vector3(0.36, 0.20, 0.34), dark, true)
    for side in [-1.0, 1.0]:
        _piece(body_root, Vector3(side * 0.43, 1.13, 0), Vector3(0.22, 0.67, 0.24), cloth)
        _piece(body_root, Vector3(side * 0.16, 0.40, 0), Vector3(0.25, 0.72, 0.29), dark)
        _piece(body_root, Vector3(side * 0.16, 0.05, -0.08), Vector3(0.30, 0.14, 0.48), dark)
    var head_hit := Area3D.new()
    head_hit.name = "HeadHitbox"
    head_hit.collision_layer = 4
    head_hit.set_meta("damage_multiplier", 4.0)
    var head_shape := CollisionShape3D.new()
    var head_sphere := SphereShape3D.new()
    head_sphere.radius = 0.19
    head_shape.shape = head_sphere
    head_shape.position = Vector3(0, 1.54, 0)
    head_hit.add_child(head_shape)
    body_root.add_child(head_hit)
    for spec in [{"n":"TorsoHitbox","p":Vector3(0,1.08,0),"s":Vector3(0.38,0.48,0.25),"m":1.0},{"n":"LimbHitbox","p":Vector3(0.43,1.12,0),"s":Vector3(0.17,0.62,0.18),"m":0.75}]:
        var area := Area3D.new()
        area.name = spec.n
        area.collision_layer = 4
        area.set_meta("damage_multiplier", spec.m)
        var cs := CollisionShape3D.new()
        var bs := BoxShape3D.new()
        bs.size = spec.s
        cs.shape = bs
        cs.position = spec.p
        area.add_child(cs)
        body_root.add_child(area)

func receive_hit(_position: Vector3, _normal: Vector3, damage: int, _collider: Object = null) -> void:
    if health <= 0:
        return
    health -= damage
    if health <= 0:
        health = 0
        set_physics_process(false)
        died.emit(self)

func _physics_process(delta: float) -> void:
    if not is_instance_valid(player):
        return
    state_time += delta
    fire_timer = max(0.0, fire_timer - delta)
    strafe_timer -= delta
    var to_player := player.global_position - global_position
    var distance := to_player.length()
    var visible := false
    if distance < 28.0:
        var query := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 1.45, player.global_position + Vector3.UP * 1.3)
        query.exclude = [get_rid()]
        query.collision_mask = 1
        var hit := get_world_3d().direct_space_state.intersect_ray(query)
        visible = hit.is_empty() or hit.get("collider") == player
    if visible:
        var flat := Vector3(to_player.x, 0, to_player.z).normalized()
        if strafe_timer <= 0.0:
            strafe_dir = -1.0 if randf() < 0.5 else 1.0
            strafe_timer = randf_range(0.8, 1.6)
        var move := flat * (1.0 if distance > 9.0 else -0.45) + Vector3(flat.z, 0, -flat.x) * strafe_dir * 0.8
        velocity.x = move.x * 2.5
        velocity.z = move.z * 2.5
        look_at(Vector3(player.global_position.x, global_position.y, player.global_position.z), Vector3.UP)
        if fire_timer <= 0.0 and distance < 24.0:
            fire_timer = randf_range(0.45, 0.9)
            if randf() < 0.42:
                player.apply_damage(8)
    else:
        if global_position.distance_to(patrol_target) < 1.4 or state_time > 12.0:
            patrol_target = Vector3(randf_range(-16, 16), 0, randf_range(-16, 16))
            state_time = 0.0
        var direction := (patrol_target - global_position).normalized()
        velocity.x = direction.x * 1.6
        velocity.z = direction.z * 1.6
        if direction.length() > 0.1:
            look_at(Vector3(patrol_target.x, global_position.y, patrol_target.z), Vector3.UP)
    if not is_on_floor():
        velocity.y -= 22.0 * delta
    move_and_slide()
