extends CharacterBody3D

signal died(bot: Node3D)
const Parts = preload("res://scripts/model_parts.gd")
var player
var health := 100
var fire_timer := 0.0
var burst_left := 0
var state_timer := 0.0
var strafe_timer := 0.0
var strafe_dir := 1.0
var patrol_target := Vector3.ZERO
var investigate := Vector3.ZERO
var hearing_timer := 0.0
var body_root: Node3D
var agent: NavigationAgent3D
var cover_points: Array[Vector3] = []
var legs: Array[Node3D] = []
var walk_cycle := 0.0
var route_refresh := 0.0
var last_hit_time := 0.0
var cover_timer := 0.0
var muzzle: Node3D
var tracer_mat: StandardMaterial3D
var helmet: StandardMaterial3D
var gear: StandardMaterial3D
var cloth: StandardMaterial3D
var dark: StandardMaterial3D

func _ready() -> void:
    add_to_group("bots")
    collision_layer=2
    collision_mask=3
    var capsule := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius=0.35
    shape.height=1.72
    capsule.shape=shape
    capsule.position.y=0.86
    add_child(capsule)
    agent=NavigationAgent3D.new()
    agent.path_desired_distance=0.45
    agent.target_desired_distance=0.75
    add_child(agent)
    _build_character()
    patrol_target=global_position+Vector3(randf_range(-7,7),0,randf_range(-7,7))
    state_timer=randf_range(2,7)

func _hitbox(pos: Vector3,size: Vector3,multiplier: float) -> void:
    var area := Area3D.new()
    area.collision_layer=4
    area.collision_mask=0
    area.monitoring=false
    area.monitorable=true
    area.set_meta("damage_multiplier",multiplier)
    var shape := CollisionShape3D.new()
    var bs := BoxShape3D.new()
    bs.size=size
    shape.shape=bs
    shape.position=pos
    area.add_child(shape)
    body_root.add_child(area)

func _limb(parent: Node3D,a: Vector3,b: Vector3,r: float,mat: Material) -> void:
    Parts.cylinder(parent,(a+b)*0.5,r,a.distance_to(b),mat,b-a,r*0.8)
    Parts.rounded(parent,a,Vector3.ONE*r*2.0,mat)
    Parts.rounded(parent,b,Vector3.ONE*r*1.65,mat)

func _build_character() -> void:
    body_root=Node3D.new()
    add_child(body_root)
    cloth=Parts.material(Color(0.26,0.30,0.24),0.92)
    gear=Parts.material(Color(0.35,0.30,0.20),0.86)
    dark=Parts.material(Color(0.075,0.085,0.075),0.7)
    helmet=Parts.material(Color(0.24,0.26,0.21),0.55,0.08)
    var skin := Parts.material(Color(0.51,0.37,0.28),0.94)
    var glass := Parts.material(Color(0.09,0.14,0.16),0.18,0.35)
    var metal := Parts.material(Color(0.13,0.15,0.16),0.37,0.7)
    tracer_mat=Parts.material(Color(1,0.60,0.20),0.4)
    tracer_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    Parts.rounded(body_root,Vector3(0,1.12,0),Vector3(0.53,0.65,0.35),cloth)
    Parts.bevel(body_root,Vector3(0,1.12,-0.065),Vector3(0.50,0.53,0.28),gear,0.045)
    Parts.bevel(body_root,Vector3(0,0.82,0),Vector3(0.50,0.19,0.35),dark,0.032)
    Parts.rounded(body_root,Vector3(0,1.51,0),Vector3(0.27,0.34,0.28),skin)
    Parts.rounded(body_root,Vector3(0,1.50,-0.075),Vector3(0.25,0.17,0.20),dark)
    Parts.rounded(body_root,Vector3(0,1.66,0.015),Vector3(0.34,0.25,0.33),helmet)
    Parts.bevel(body_root,Vector3(0,1.57,-0.135),Vector3(0.28,0.085,0.08),glass,0.025)
    Parts.rounded(body_root,Vector3(0,1.46,-0.138),Vector3(0.17,0.090,0.07),dark)
    Parts.bevel(body_root,Vector3(0,1.12,0.19),Vector3(0.36,0.44,0.14),gear,0.034)
    for side in [-1.0,1.0]:
        Parts.bevel(body_root,Vector3(side*0.155,1.22,-0.225),Vector3(0.13,0.20,0.09),dark,0.012)
        Parts.bevel(body_root,Vector3(side*0.15,0.97,-0.225),Vector3(0.13,0.19,0.10),gear,0.014)
        Parts.rounded(body_root,Vector3(side*0.29,1.35,0),Vector3(0.22,0.24,0.23),helmet)
        var elbow := Vector3(side*0.34,1.09,-0.12)
        var hand := Vector3(side*0.10,1.20,-0.39 if side<0 else -0.28)
        _limb(body_root,Vector3(side*0.27,1.32,-0.01),elbow,0.10,cloth)
        _limb(body_root,elbow,hand,0.082,cloth)
        Parts.rounded(body_root,hand,Vector3(0.13,0.12,0.17),dark)
        var leg := Node3D.new()
        leg.position=Vector3(side*0.14,0.83,0)
        body_root.add_child(leg)
        legs.append(leg)
        _limb(leg,Vector3.ZERO,Vector3(0,-0.37,0),0.13,cloth)
        _limb(leg,Vector3(0,-0.37,0),Vector3(0,-0.69,0),0.105,cloth)
        Parts.bevel(leg,Vector3(0,-0.38,-0.085),Vector3(0.22,0.20,0.13),gear,0.027)
        Parts.bevel(leg,Vector3(0,-0.735,-0.065),Vector3(0.23,0.16,0.33),dark,0.043)
        _hitbox(Vector3(side*0.32,1.18,-0.08),Vector3(0.23,0.43,0.30),0.75)
        _hitbox(Vector3(side*0.14,0.44,0),Vector3(0.25,0.76,0.31),0.75)
    _hitbox(Vector3(0,1.58,0),Vector3(0.31,0.34,0.33),4.0)
    _hitbox(Vector3(0,1.12,0),Vector3(0.51,0.55,0.43),1.0)
    _hitbox(Vector3(0,0.86,0),Vector3(0.48,0.18,0.34),1.0)
    Parts.bevel(body_root,Vector3(0,1.23,-0.37),Vector3(0.11,0.13,0.42),metal,0.018)
    Parts.bevel(body_root,Vector3(0,1.08,-0.42),Vector3(0.085,0.19,0.125),dark,0.01)
    Parts.cylinder(body_root,Vector3(0,1.23,-0.66),0.028,0.27,metal,Vector3.FORWARD)
    muzzle=Node3D.new()
    muzzle.position=Vector3(0,1.23,-0.80)
    body_root.add_child(muzzle)

func hear_shot(origin: Vector3) -> void:
    if global_position.distance_to(origin)<26.0:
        investigate=origin
        hearing_timer=5.0

func receive_hit(_position: Vector3,_normal: Vector3,damage: int,_collider: Object=null) -> void:
    if health<=0:return
    health-=damage
    last_hit_time=1.0
    if health<=0:
        health=0
        set_physics_process(false)
        died.emit(self)
    else:
        cover_timer=randf_range(1.0,2.0)

func _is_visible(distance: float) -> bool:
    if distance>27.0:return false
    var query := PhysicsRayQueryParameters3D.create(global_position+Vector3.UP*1.48,player.camera.global_position,1,[get_rid()])
    var hit := get_world_3d().direct_space_state.intersect_ray(query)
    return hit.is_empty() or hit.get("collider")==player

func _nav_direction(goal: Vector3) -> Vector3:
    if NavigationServer3D.map_get_iteration_id(agent.get_navigation_map())==0:
        return Vector3.ZERO
    if route_refresh<=0.0 or agent.is_navigation_finished():
        agent.target_position=goal
        route_refresh=0.35
    var step := agent.get_next_path_position()
    var direction := step-global_position
    direction.y=0
    return direction.normalized()

func _cover_target() -> Vector3:
    var best := global_position
    var best_score := 10000.0
    for candidate in cover_points:
        var distance := candidate.distance_to(global_position)
        if distance<2.0 or distance>14.0:continue
        var q := PhysicsRayQueryParameters3D.create(candidate+Vector3.UP*1.2,player.camera.global_position,1,[get_rid()])
        var hit := get_world_3d().direct_space_state.intersect_ray(q)
        if not hit.is_empty() and hit.get("collider")!=player and distance<best_score:
            best=candidate
            best_score=distance
    return best

func _physics_process(delta: float) -> void:
    if not is_instance_valid(player):return
    fire_timer=maxf(0.0,fire_timer-delta)
    strafe_timer-=delta
    hearing_timer-=delta
    state_timer-=delta
    route_refresh-=delta
    cover_timer-=delta
    last_hit_time-=delta
    var to_player: Vector3=player.global_position-global_position
    var distance := to_player.length()
    var visible := _is_visible(distance)
    var direction := Vector3.ZERO
    var move_speed := 2.1
    if visible:
        var flat := Vector3(to_player.x,0,to_player.z).normalized()
        if strafe_timer<=0:
            strafe_dir= -1.0 if randf()<0.5 else 1.0
            strafe_timer=randf_range(0.7,1.5)
        if cover_timer>0.0:
            direction=_nav_direction(_cover_target())
            move_speed=3.15
        else:
            direction=(flat*(0.6 if distance>9.0 else -0.35)+Vector3(flat.z,0,-flat.x)*strafe_dir*0.8).limit_length(1.0)
        if distance>0.2:
            look_at(Vector3(player.global_position.x,global_position.y,player.global_position.z),Vector3.UP)
        if fire_timer<=0.0 and distance<24.0:
            if burst_left<=0:burst_left=randi_range(2,4)
            _fire(distance)
            burst_left-=1
            fire_timer=randf_range(0.75,1.3) if burst_left==0 else 0.19
    else:
        if hearing_timer>0.0:
            patrol_target=investigate
        elif state_timer<=0.0 or global_position.distance_to(patrol_target)<1.3:
            patrol_target=Vector3(randf_range(-18,18),0,randf_range(-18,18))
            state_timer=randf_range(5,11)
            route_refresh=0.0
        direction=_nav_direction(patrol_target)
        if direction.length()>0.1:
            look_at(global_position+direction,Vector3.UP)
    velocity.x=move_toward(velocity.x,direction.x*move_speed,delta*8.0)
    velocity.z=move_toward(velocity.z,direction.z*move_speed,delta*8.0)
    if not is_on_floor():velocity.y-=19.0*delta
    move_and_slide()
    var speed := Vector2(velocity.x,velocity.z).length()
    walk_cycle+=delta*speed*3.5
    for i in range(legs.size()):
        legs[i].rotation.x=sin(walk_cycle+i*PI)*minf(speed*0.16,0.38)

func _fire(distance: float) -> void:
    var aim: Vector3=player.camera.global_position
    var spread := 0.06+distance*0.028
    aim+=Vector3(randf_range(-spread,spread),randf_range(-spread,spread),randf_range(-spread,spread))
    var start := muzzle.global_position
    var q := PhysicsRayQueryParameters3D.create(start,aim,1,[get_rid()])
    var hit := get_world_3d().direct_space_state.intersect_ray(q)
    var end := aim
    if not hit.is_empty():
        end=hit.get("position")
        if hit.get("collider")==player:
            player.apply_damage(6)
    var axis := end-start
    if axis.length()>0.06:
        var trail := Parts.cylinder(get_tree().current_scene,(start+end)*0.5,0.008,axis.length(),tracer_mat,axis)
        trail.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        get_tree().create_timer(0.055).timeout.connect(trail.queue_free)
