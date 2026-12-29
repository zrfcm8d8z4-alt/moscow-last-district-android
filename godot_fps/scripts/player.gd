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
var weapon
var camera: Camera3D
var capsule: CollisionShape3D
var capsule_shape: CapsuleShape3D
var pitch := 0.0
var yaw := 0.0
var bob_time := 0.0
var jump_requested := false
var reload_requested := false
var weapon_index := 0
var hit_marker := 0.0
var damage_flash := 0.0
var deaths := 0
var step_timer := 0.0
var look_remaining := Vector2.ZERO

func _ready() -> void:
    add_to_group("player")
    collision_layer = 1
    collision_mask = 1
    capsule = CollisionShape3D.new()
    capsule_shape = CapsuleShape3D.new()
    capsule_shape.radius = 0.34
    capsule_shape.height = 1.70
    capsule.shape = capsule_shape
    capsule.position.y = 0.85
    add_child(capsule)
    camera = Camera3D.new()
    camera.position = Vector3(0,1.55,0)
    camera.current = true
    camera.fov = 79.0
    camera.near = 0.045
    add_child(camera)
    var weapon_script = load("res://scripts/weapon_system.gd")
    weapon = weapon_script.new()
    weapon.player = self
    camera.add_child(weapon)
    weapon.position = Vector3(0.34,-0.31,-0.46)
    if not OS.has_feature("mobile"):
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseMotion and not OS.has_feature("mobile"):
        look_delta += event.relative
    elif event is InputEventKey and event.pressed and not event.echo:
        match event.keycode:
            KEY_SPACE: jump_requested = true
            KEY_R: reload_requested = true
            KEY_C: crouching = not crouching
            KEY_1: weapon_index = 0
            KEY_2: weapon_index = 1
            KEY_3: weapon_index = 2
            KEY_ESCAPE: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _physics_process(delta: float) -> void:
    look_remaining += look_delta
    look_delta = Vector2.ZERO
    var applied := look_remaining * minf(1.0,delta*28.0)
    look_remaining -= applied
    var sense := sensitivity*(0.60 if aiming else 1.0)
    yaw -= applied.x*sense
    pitch = clampf(pitch-applied.y*sense,-1.25,1.25)
    rotation.y = yaw-recoil.x
    camera.rotation.x = clampf(pitch+recoil.y,-1.30,1.30)
    recoil = recoil.lerp(Vector2.ZERO,minf(1.0,4.6*delta))
    weapon.sway += applied*0.007
    var keys := Vector2(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W)))
    var input_vector := move_input if move_input.length()>0.05 else keys.limit_length(1.0)
    var wish := global_transform.basis*Vector3(input_vector.x,0,input_vector.y)
    var speed := 2.55 if crouching else (3.6 if aiming else 5.45)
    velocity.x = move_toward(velocity.x,wish.x*speed,26.0*delta)
    velocity.z = move_toward(velocity.z,wish.z*speed,26.0*delta)
    if not is_on_floor():
        velocity.y -= 19.0*delta
    elif jump_requested and not crouching:
        velocity.y=6.2
    jump_requested = false
    var h := 1.06 if crouching else 1.70
    if h>capsule_shape.height:
        var up := PhysicsRayQueryParameters3D.create(global_position+Vector3.UP*capsule_shape.height,global_position+Vector3.UP*1.78,1,[get_rid()])
        if not get_world_3d().direct_space_state.intersect_ray(up).is_empty():
            h=capsule_shape.height
    capsule_shape.height=move_toward(capsule_shape.height,h,delta*4.0)
    capsule.position.y=capsule_shape.height*0.5
    move_and_slide()
    if weapon.current_index!=weapon_index:
        weapon.switch_to(weapon_index)
    if firing:
        weapon.fire()
    if reload_requested:
        weapon.reload()
        reload_requested=false
    var target_fov := 55.0 if aiming and weapon_index!=2 else 79.0
    camera.fov=lerpf(camera.fov,target_fov,8.0*delta)
    camera.position.y=lerpf(camera.position.y,capsule_shape.height-0.15,9.0*delta)
    var horizontal_speed := Vector2(velocity.x,velocity.z).length()
    bob_time+=delta*horizontal_speed*2.25
    var move_amount := minf(horizontal_speed/4.5,1.0)
    var ads := aiming and weapon_index!=2
    var target_pos := Vector3(0.0,-0.225,-0.46) if ads else Vector3(0.31,-0.27,-0.46)
    if weapon_index==1 and ads: target_pos.y=-0.08
    target_pos.x+=cos(bob_time*0.5)*0.011*move_amount
    target_pos.y+=sin(bob_time)*0.012*move_amount
    weapon.position=weapon.position.lerp(target_pos,minf(1.0,delta*10.0))
    step_timer-=delta
    if is_on_floor() and horizontal_speed>1.25 and step_timer<=0.0:
        step_timer=0.34 if horizontal_speed>4.0 else 0.52
        weapon.footstep()
    hit_marker=maxf(0.0,hit_marker-delta)
    damage_flash=maxf(0.0,damage_flash-delta)

func apply_damage(amount: int) -> void:
    health=maxi(0,health-amount)
    damage_flash=0.28
    if health==0:
        deaths+=1
        health=100
        global_position=Vector3(0,0.2,11)
        velocity=Vector3.ZERO
        recoil=Vector2.ZERO
