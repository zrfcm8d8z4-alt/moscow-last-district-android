extends CharacterBody3D

signal frag_scored

var health := 100
var current_ammo := 30
var reserve_ammo := 90
var move_input := Vector2.ZERO
var look_delta := Vector2.ZERO
var firing := false
var aiming := false
var crouching := false
var sensitivity := 0.0022
var recoil := Vector2.ZERO
var weapon: Node3D
var camera: Camera3D
var pitch := 0.0
var yaw := 0.0
var bob_time := 0.0
var jump_requested := false
var reload_requested := false
var weapon_index := 0

func _ready() -> void:
    add_to_group("player")
    collision_layer = 1
    collision_mask = 1
    var capsule := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.38
    shape.height = 1.75
    capsule.shape = shape
    capsule.position.y = 0.88
    add_child(capsule)
    camera = Camera3D.new()
    camera.position = Vector3(0, 1.52, 0)
    camera.current = true
    camera.fov = 78.0
    add_child(camera)
    var WeaponScript = load("res://scripts/weapon_system.gd")
    weapon = WeaponScript.new()
    camera.add_child(weapon)
    weapon.position = Vector3(0.34, -0.28, -0.62)
    weapon.player = self
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseMotion and not OS.has_feature("mobile"):
        look_delta += event.relative

func _physics_process(delta: float) -> void:
    yaw -= look_delta.x * sensitivity
    pitch = clamp(pitch - look_delta.y * sensitivity, -1.25, 1.25)
    look_delta = Vector2.ZERO
    rotation.y = yaw - recoil.x
    camera.rotation.x = pitch - recoil.y
    recoil = recoil.lerp(Vector2.ZERO, 5.5 * delta)

    var keys := Vector2.ZERO
    keys.x = float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A))
    keys.y = float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W))
    var input_vector := move_input if move_input.length() > 0.01 else keys
    var wish := Vector3(input_vector.x, 0, input_vector.y)
    wish = (global_transform.basis * wish).normalized()
    var speed := 3.2 if crouching else 5.6
    velocity.x = move_toward(velocity.x, wish.x * speed, 24.0 * delta)
    velocity.z = move_toward(velocity.z, wish.z * speed, 24.0 * delta)
    if not is_on_floor():
        velocity.y -= 22.0 * delta
    elif jump_requested:
        velocity.y = 7.0
    jump_requested = false
    move_and_slide()

    if firing:
        weapon.fire()
    if reload_requested:
        weapon.reload()
        reload_requested = false
    var target_fov := 54.0 if aiming else 78.0
    camera.fov = lerp(camera.fov, target_fov, 8.0 * delta)
    camera.position.y = lerp(camera.position.y, 1.05 if crouching else 1.52, 9.0 * delta)
    bob_time += delta * Vector2(velocity.x, velocity.z).length() * 1.8
    weapon.position.y = -0.28 + sin(bob_time) * 0.012
    weapon.position.x = 0.34 + cos(bob_time * 0.5) * 0.009

func apply_damage(amount: int) -> void:
    health = max(0, health - amount)
    if health == 0:
        health = 100
        global_position = Vector3(0, 0.2, 8)
