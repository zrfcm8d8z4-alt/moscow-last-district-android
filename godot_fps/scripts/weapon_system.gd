extends Node3D

const Parts = preload("res://scripts/model_parts.gd")
const CAPACITY := [30,12,0]
const LABELS := ["CARBINE","SIDEARM","BLADE"]
const RATE := [0.10,0.27,0.58]
const DAMAGE := [34,27,48]
var player
var fire_cooldown := 0.0
var reload_time := 0.0
var shot_index := 0
var current_index := 0
var magazines: Array[int] = [30,12,0]
var reserves: Array[int] = [90,48,0]
var muzzle: Node3D
var muzzle_light: OmniLight3D
var flash: MeshInstance3D
var audio_player: AudioStreamPlayer
var playback: AudioStreamGeneratorPlayback
var rifle_root: Node3D
var sound_frames := PackedFloat32Array()
var sound_cursor := 0
var kick := 0.0
var sway := Vector2.ZERO
var steel: StandardMaterial3D
var polymer: StandardMaterial3D
var glove: StandardMaterial3D
var sleeve: StandardMaterial3D
var accents: StandardMaterial3D
var flash_material: StandardMaterial3D
var tracer_material: StandardMaterial3D
var impact_material: StandardMaterial3D

func _ready() -> void:
    steel = Parts.material(Color(0.19,0.22,0.24),0.32,0.90)
    polymer = Parts.material(Color(0.09,0.102,0.10),0.8,0.0)
    glove = Parts.material(Color(0.11,0.13,0.12),0.9)
    sleeve = Parts.material(Color(0.28,0.29,0.22),0.96)
    accents = Parts.material(Color(0.43,0.40,0.30),0.64,0.1)
    flash_material = Parts.material(Color(1,0.74,0.26),0.3)
    flash_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    flash_material.emission_enabled = true
    flash_material.emission = Color(1,0.48,0.08)
    flash_material.emission_energy_multiplier = 2.6
    tracer_material = Parts.material(Color(1,0.76,0.38),0.4)
    tracer_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    impact_material = Parts.material(Color(0.035,0.032,0.028),1.0)
    _build_viewmodel()
    audio_player = AudioStreamPlayer.new()
    var stream := AudioStreamGenerator.new()
    stream.mix_rate = 22050
    stream.buffer_length = 0.085
    audio_player.stream = stream
    audio_player.volume_db = -9.0
    add_child(audio_player)
    audio_player.play()
    playback = audio_player.get_stream_playback() as AudioStreamGeneratorPlayback

func _box(pos: Vector3,size: Vector3,mat: Material) -> MeshInstance3D:
    return Parts.bevel(rifle_root,pos,size,mat,0.016)

func _tube(pos: Vector3,r: float,length: float,mat: Material) -> MeshInstance3D:
    return Parts.cylinder(rifle_root,pos,r,length,mat,Vector3.FORWARD)

func _arm(a: Vector3,b: Vector3,left: bool) -> void:
    var axis := b-a
    Parts.cylinder(rifle_root,(a+b)*0.5,0.085,axis.length(),sleeve,axis,0.105)
    var wrist := Parts.rounded(rifle_root,b,Vector3(0.17,0.14,0.21),glove)
    wrist.rotation.z = -0.35 if left else 0.28
    Parts.bevel(rifle_root,b+Vector3(0,0.045,0.012),Vector3(0.13,0.045,0.12),polymer,0.012)
    for i in range(4):
        var direction := -1.0 if left else 1.0
        var finger_pos := b+Vector3(direction*(0.035+0.029*i),0.025,-0.048-0.020*i)
        var finger := Parts.rounded(rifle_root,finger_pos,Vector3(0.045,0.072,0.105),glove)
        finger.rotation.x = -0.38
    Parts.rounded(rifle_root,b+Vector3((-0.08 if left else 0.08),0.035,0.035),Vector3(0.065,0.085,0.10),glove)

func _build_viewmodel() -> void:
    if is_instance_valid(rifle_root):
        remove_child(rifle_root)
        rifle_root.queue_free()
    rifle_root = Node3D.new()
    add_child(rifle_root)
    if current_index == 0:
        # Original composite carbine, with chamfered receiver and rounded mechanical forms.
        _box(Vector3(0,0,-0.10),Vector3(0.15,0.15,0.49),steel)
        _box(Vector3(0,0.062,-0.10),Vector3(0.145,0.075,0.51),polymer)
        _box(Vector3(0,0,-0.41),Vector3(0.145,0.13,0.32),polymer)
        _tube(Vector3(0,0.018,-0.72),0.033,0.35,steel)
        _tube(Vector3(0,0.018,-0.89),0.052,0.14,steel)
        _tube(Vector3(0,0.018,-0.95),0.047,0.035,polymer)
        for i in range(10):
            _box(Vector3(0,0.089,-0.14-i*0.04),Vector3(0.15,0.022,0.024),steel)
        for side in [-1.0,1.0]:
            for i in range(6):
                _box(Vector3(side*0.077,-0.010,-0.30-i*0.036),Vector3(0.020,0.028,0.022),steel)
        _box(Vector3(0.077,0.018,-0.02),Vector3(0.018,0.046,0.135),polymer)
        _box(Vector3(0,0.018,0.28),Vector3(0.09,0.095,0.27),steel)
        _box(Vector3(0,0.018,0.43),Vector3(0.15,0.19,0.13),polymer)
        var handle := _box(Vector3(0,-0.13,0.04),Vector3(0.09,0.23,0.14),polymer)
        handle.rotation.x = -0.27
        var mag := _box(Vector3(0,-0.15,-0.19),Vector3(0.104,0.23,0.16),steel)
        mag.rotation.x = 0.12
        var mag_bottom := _box(Vector3(0,-0.28,-0.16),Vector3(0.11,0.12,0.16),steel)
        mag_bottom.rotation.x = 0.34
        _box(Vector3(0,-0.34,-0.14),Vector3(0.122,0.027,0.18),polymer)
        for i in range(3):
            _box(Vector3(0.057,-0.14-i*0.042,-0.18),Vector3(0.015,0.017,0.13),polymer)
        _box(Vector3(0,0.13,-0.06),Vector3(0.15,0.065,0.15),steel)
        _tube(Vector3(0,0.225,-0.06),0.075,0.19,polymer)
        _tube(Vector3(0,0.225,-0.165),0.081,0.034,steel)
        var lens := Parts.material(Color(0.17,0.32,0.27),0.10,0.5)
        _tube(Vector3(0,0.225,-0.182),0.056,0.007,lens)
        _arm(Vector3(0.30,-0.45,0.43),Vector3(0.02,-0.13,0.05),false)
        _arm(Vector3(-0.44,-0.45,0.17),Vector3(-0.07,-0.09,-0.42),true)
        _make_muzzle(Vector3(0,0.018,-0.99))
    elif current_index == 1:
        _box(Vector3(0,0,-0.14),Vector3(0.12,0.12,0.38),steel)
        _box(Vector3(0,-0.05,-0.06),Vector3(0.125,0.06,0.24),polymer)
        var handle := _box(Vector3(0,-0.17,0.02),Vector3(0.105,0.25,0.15),polymer)
        handle.rotation.x = -0.23
        _tube(Vector3(0,0,-0.33),0.035,0.075,steel)
        for i in range(6):
            _box(Vector3(0.063,0.016,-0.035-i*0.020),Vector3(0.014,0.042,0.008),polymer)
        _box(Vector3(0,0.077,-0.27),Vector3(0.027,0.031,0.04),steel)
        _box(Vector3(0,0.07,0.026),Vector3(0.10,0.035,0.040),steel)
        _arm(Vector3(0.31,-0.43,0.42),Vector3(0.015,-0.17,0.04),false)
        _arm(Vector3(-0.33,-0.42,0.4),Vector3(-0.06,-0.145,-0.03),true)
        _make_muzzle(Vector3(0,0,-0.37))
    else:
        _box(Vector3(0,-0.015,-0.06),Vector3(0.085,0.088,0.22),polymer)
        _box(Vector3(0,0,-0.21),Vector3(0.13,0.03,0.055),steel)
        var blade := Parts.bevel(rifle_root,Vector3(0,0,-0.39),Vector3(0.074,0.021,0.33),steel,0.008)
        blade.rotation.y = -0.08
        _arm(Vector3(0.3,-0.42,0.38),Vector3(0.012,-0.03,0.0),false)
        _arm(Vector3(-0.45,-0.47,0.28),Vector3(-0.27,-0.10,-0.23),true)
        _make_muzzle(Vector3(0,0,-0.55))
    for node in rifle_root.get_children():
        if node is MeshInstance3D:
            node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _make_muzzle(pos: Vector3) -> void:
    muzzle = Node3D.new()
    muzzle.position = pos
    rifle_root.add_child(muzzle)
    muzzle_light = OmniLight3D.new()
    muzzle_light.light_color = Color(1,0.56,0.19)
    muzzle_light.light_energy = 0.0
    muzzle_light.omni_range = 3.5
    muzzle.add_child(muzzle_light)
    flash = Parts.rounded(muzzle,Vector3(0,0,-0.03),Vector3(0.15,0.14,0.30),flash_material)
    flash.visible = false

func switch_to(index: int) -> void:
    if index == current_index: return
    magazines[current_index] = player.current_ammo
    reserves[current_index] = player.reserve_ammo
    current_index = index
    player.current_ammo = magazines[index]
    player.reserve_ammo = reserves[index]
    reload_time = 0.0
    fire_cooldown = 0.32
    shot_index = 0
    kick = 0.12
    _build_viewmodel()
    _effect_sound(0.10,320,0.19)

func _process(delta: float) -> void:
    fire_cooldown = maxf(0.0,fire_cooldown-delta)
    if reload_time > 0.0:
        reload_time -= delta
        if reload_time <= 0.0 and is_instance_valid(player):
            var needed: int = CAPACITY[current_index]-player.current_ammo
            var loaded: int = mini(needed,player.reserve_ammo)
            player.current_ammo += loaded
            player.reserve_ammo -= loaded
            reload_time = 0.0
            shot_index = 0
            _effect_sound(0.095,230,0.33)
    if fire_cooldown <= 0.0 and is_instance_valid(player) and not player.firing:
        shot_index = 0
    kick = move_toward(kick,0.0,delta*0.72)
    sway = sway.lerp(Vector2.ZERO,minf(1.0,delta*10.0))
    rifle_root.position.z = kick
    rifle_root.rotation = Vector3(-kick*1.7+sway.y*0.024,sway.x*0.026,0.22*sin(reload_time*PI/1.55) if reload_time>0.0 else 0.0)
    muzzle_light.light_energy = move_toward(muzzle_light.light_energy,0.0,delta*42)
    flash.visible = muzzle_light.light_energy > 1.2 and current_index!=2
    _push_audio()

func fire() -> void:
    if fire_cooldown>0.0 or reload_time>0.0: return
    if current_index!=2 and player.current_ammo<=0:
        reload()
        return
    fire_cooldown = RATE[current_index]
    if current_index!=2:
        player.current_ammo -= 1
        shot_index += 1
        var spread_recoil := Vector2(sin(float(shot_index)*1.55)*0.0038,0.010+minf(float(shot_index)*0.0007,0.016))
        player.recoil += spread_recoil
        kick = 0.065
        muzzle_light.light_energy = 2.9
        flash.visible = true
        _effect_sound(0.13,96,0.98)
        _eject_casing()
        get_tree().call_group("bots","hear_shot",player.global_position)
    else:
        kick = 0.18
        _effect_sound(0.12,400,0.23)
    var origin: Vector3 = player.camera.global_position
    var direction: Vector3 = -player.camera.global_transform.basis.z
    var speed: float = Vector2(player.velocity.x,player.velocity.z).length()
    var spread := (0.0024 if player.aiming else 0.006)+speed*0.002+minf(shot_index*0.0005,0.012)
    direction += player.camera.global_transform.basis.x * randf_range(-spread,spread)
    direction += player.camera.global_transform.basis.y * randf_range(-spread,spread)
    var reach := 2.2 if current_index==2 else 95.0
    var query := PhysicsRayQueryParameters3D.create(origin,origin+direction.normalized()*reach,5,[player.get_rid()])
    query.collide_with_areas = true
    var hit: Dictionary = player.get_world_3d().direct_space_state.intersect_ray(query)
    var end := origin+direction.normalized()*reach
    if not hit.is_empty():
        var collider = hit.get("collider")
        var damage: int = DAMAGE[current_index]
        var target = collider
        if collider is Area3D:
            damage = int(float(damage)*float(collider.get_meta("damage_multiplier",1.0)))
            target = collider.get_parent().get_parent()
        if target and target.has_method("receive_hit"):
            target.receive_hit(hit.get("position"),hit.get("normal"),damage,collider)
            player.hit_marker = 0.22
            _effect_sound(0.045,620,0.16)
        else:
            _impact(hit.get("position"),hit.get("normal"))
        end = hit.get("position")
    if current_index!=2:
        _trace(muzzle.global_position,end)

func reload() -> void:
    if current_index==2 or reload_time>0.0 or player.current_ammo>=CAPACITY[current_index] or player.reserve_ammo<=0:
        return
    reload_time = 1.55 if current_index==0 else 1.10
    _effect_sound(0.16,210,0.4)

func _trace(a: Vector3,b: Vector3) -> void:
    var axis := b-a
    var length := minf(axis.length(),15.0)
    if length<0.05:return
    var end := b-axis.normalized()*minf(length,2.0)
    var scene := get_tree().current_scene
    var trail := Parts.cylinder(scene,(end+b)*0.5,0.009,end.distance_to(b),tracer_material,axis)
    trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    get_tree().create_timer(0.045).timeout.connect(trail.queue_free)

func _impact(pos: Vector3,normal: Vector3) -> void:
    var scene := get_tree().current_scene
    var mark := Parts.cylinder(scene,pos+normal*0.008,0.027,0.009,impact_material,normal)
    mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    get_tree().create_timer(14.0).timeout.connect(mark.queue_free)
    for i in range(3):
        var spark := Parts.rounded(scene,pos+normal*0.03,Vector3(0.018,0.018,0.018),flash_material)
        var tween := get_tree().create_tween()
        tween.tween_property(spark,"position",spark.position+normal*0.25+Vector3(randf_range(-0.2,0.2),randf_range(0.05,0.23),randf_range(-0.2,0.2)),0.14)
        tween.tween_callback(spark.queue_free)

func _eject_casing() -> void:
    var scene := get_tree().current_scene
    var axis: Vector3 = player.camera.global_transform.basis.x
    var start: Vector3 = global_position+axis*0.10
    var casing := Parts.cylinder(scene,start,0.014,0.065,accents,Vector3.UP)
    var tween := get_tree().create_tween()
    tween.set_parallel(true)
    tween.tween_property(casing,"position",start+axis*0.8+Vector3.UP*0.32,0.18)
    tween.tween_property(casing,"rotation",Vector3(2,3,4),0.18)
    tween.chain().tween_property(casing,"position",start+axis*1.2-Vector3.UP*1.65,0.40)
    tween.chain().tween_callback(casing.queue_free)

func _effect_sound(duration: float,freq: float,volume: float) -> void:
    var count := int(duration*22050.0)
    # Keep the existing unplayed tail while mixing the new event.
    var remaining := sound_frames.slice(sound_cursor)
    remaining.resize(maxi(remaining.size(),count))
    for i in range(count):
        var t := float(i)/22050.0
        var env := exp(-t/maxf(duration*0.23,0.006))
        var wave := sin(t*TAU*freq)*0.33+randf_range(-1.0,1.0)*0.67
        remaining[i] = clampf(remaining[i]+wave*env*volume,-1.0,1.0)
    sound_frames = remaining
    sound_cursor = 0

func footstep() -> void:
    _effect_sound(0.1,65,0.20)

func _push_audio() -> void:
    if playback==null: return
    var available := playback.get_frames_available()
    if available<=0: return
    var frames := PackedVector2Array()
    frames.resize(available)
    for i in range(available):
        var sample := 0.0
        if sound_cursor<sound_frames.size():
            sample = sound_frames[sound_cursor]
            sound_cursor += 1
        frames[i] = Vector2(sample,sample)
    playback.push_buffer(frames)
