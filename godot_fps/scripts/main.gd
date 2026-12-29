extends Node3D

const HUD_SCENE = preload("res://scenes/hud.tscn")
const PlayerScript = preload("res://scripts/player.gd")
const BotScript = preload("res://scripts/bot_ai.gd")
const Parts = preload("res://scripts/model_parts.gd")
var player
var hud: CanvasLayer
var arena: NavigationRegion3D
var frags := 0
var round_time := 0.0
var spawn_points: Array[Vector3] = [Vector3(-15,0.1,-12), Vector3(15,0.1,-12), Vector3(-15,0.1,10), Vector3(15,0.1,13), Vector3(0,0.1,-17), Vector3(0,0.1,17)]
var cover_points: Array[Vector3] = []
var concrete: StandardMaterial3D
var trim: StandardMaterial3D
var floor_mat: StandardMaterial3D
var iron: StandardMaterial3D
var rust: StandardMaterial3D
var wood: StandardMaterial3D
var dark: StandardMaterial3D
var sand: StandardMaterial3D

func _ready() -> void:
    _build_environment()
    _build_arena()
    player = PlayerScript.new()
    player.name = "Player"
    player.position = Vector3(0, 0.1, 11)
    add_child(player)
    hud = HUD_SCENE.instantiate()
    add_child(hud)
    hud.get_node("TouchControls").bind_player(player)
    # Bake once from static collision geometry. Decorative mesh details do not enlarge the bake.
    arena.bake_navigation_mesh(false)
    await get_tree().physics_frame
    for i in range(5):
        _spawn_bot(i)

func _process(delta: float) -> void:
    round_time += delta
    if is_instance_valid(hud):
        hud.get_node("TouchControls").set_status(player.health, frags, player.current_ammo, player.reserve_ammo, round_time)

func _build_environment() -> void:
    var world := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    var sky := Sky.new()
    var sm := ProceduralSkyMaterial.new()
    sm.sky_top_color = Color(0.21,0.39,0.59)
    sm.sky_horizon_color = Color(0.78,0.81,0.81)
    sm.ground_bottom_color = Color(0.23,0.20,0.16)
    sm.ground_horizon_color = Color(0.65,0.59,0.49)
    sky.sky_material = sm
    env.sky = sky
    env.tonemap_mode = Environment.TONE_MAPPER_ACES
    env.tonemap_exposure = 1.0
    env.glow_enabled = true
    env.glow_intensity = 0.12
    env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
    env.ambient_light_energy = 0.68
    env.adjustment_enabled = true
    env.adjustment_contrast = 1.07
    env.adjustment_saturation = 0.88
    world.environment = env
    add_child(world)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-43,-36,0)
    sun.light_color = Color(1.0,0.91,0.77)
    sun.light_energy = 2.15
    sun.shadow_enabled = true
    sun.directional_shadow_max_distance = 65.0
    sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
    sun.shadow_blur = 1.6
    add_child(sun)

func _noise(seed_value: int, freq: float, normal_map: bool = false, tinted: bool = false) -> NoiseTexture2D:
    var noise := FastNoiseLite.new()
    noise.seed = seed_value
    noise.frequency = freq
    noise.fractal_octaves = 4
    noise.fractal_gain = 0.48
    var tex := NoiseTexture2D.new()
    tex.width = 256
    tex.height = 256
    tex.noise = noise
    tex.seamless = true
    tex.as_normal_map = normal_map
    tex.bump_strength = 0.40
    if tinted:
        var gradient := Gradient.new()
        gradient.colors = PackedColorArray([Color(0.54,0.51,0.47),Color(1,1,0.97)])
        tex.color_ramp = gradient
    return tex

func _material(color: Color, rough: float, metal: float, seed_value: int, uv: Vector3 = Vector3(2.5,2.5,2.5)) -> StandardMaterial3D:
    var mat := Parts.material(color,rough,metal)
    mat.albedo_texture = _noise(seed_value,0.055,false,true)
    mat.normal_enabled = true
    mat.normal_texture = _noise(seed_value+1,0.16,true)
    mat.normal_scale = 0.46
    mat.roughness_texture = _noise(seed_value+2,0.08)
    if metal > 0.0:
        mat.metallic_texture = _noise(seed_value+3,0.11)
    mat.uv1_scale = uv
    mat.uv1_triplanar = true
    mat.uv1_world_triplanar = true
    return mat

func _box(pos: Vector3, size: Vector3, mat: Material, solid: bool = true, rotation_y: float = 0.0) -> MeshInstance3D:
    var item := Parts.box(arena,pos,size,mat)
    item.rotation.y = rotation_y
    if solid:
        var body := StaticBody3D.new()
        body.position = pos
        body.rotation.y = rotation_y
        var shape := CollisionShape3D.new()
        var bs := BoxShape3D.new()
        bs.size = size
        shape.shape = bs
        body.add_child(shape)
        arena.add_child(body)
    return item

func _wall(center: Vector3, length: float, height: float, across_x: bool) -> void:
    var sz := Vector3(length,height,0.8) if across_x else Vector3(0.8,height,length)
    _box(center+Vector3.UP*height*0.5,sz,concrete)
    var cap := sz
    cap.y = 0.22
    if across_x: cap.z += 0.18
    else: cap.x += 0.18
    _box(center+Vector3.UP*(height+0.11),cap,trim,false)
    cap.y = 0.28
    _box(center+Vector3.UP*0.14,cap,trim,false)
    var count := int(ceil(length/3.5))
    for i in range(count+1):
        var t := -length*0.5+length*float(i)/float(count)
        var v := Vector3(t,0,0) if across_x else Vector3(0,0,t)
        var ps := Vector3(0.37,height,1.04) if across_x else Vector3(1.04,height,0.37)
        _box(center+v+Vector3.UP*height*0.5,ps,trim,false)

func _crate(center: Vector3, size: Vector3) -> void:
    _box(center,size,wood)
    var sx := size.x*0.5
    var sy := size.y*0.5
    var sz := size.z*0.5
    for side in [-1.0,1.0]:
        _box(center+Vector3(side*sx,0,0),Vector3(0.10,size.y+0.12,size.z+0.10),wood,false)
        for level in [-1.0,1.0]:
            _box(center+Vector3(0,level*sy,side*sz),Vector3(size.x+0.14,0.12,0.13),trim,false)
        for i in range(1,6):
            _box(center+Vector3(-sx+size.x*i/6.0,0,side*(sz+0.008)),Vector3(0.025,size.y,0.03),dark,false)
        var brace := _box(center+Vector3(0,0,side*(sz+0.065)),Vector3(size.x*1.1,0.14,0.12),trim,false)
        brace.rotation.z = side*atan2(size.y*0.8,size.x)
    cover_points.append(center+Vector3(0,-center.y,size.z*0.5+1.3))

func _container(center: Vector3, size: Vector3, mat: Material) -> void:
    _box(center,size,mat)
    var hx := size.x*0.5
    var hy := size.y*0.5
    var hz := size.z*0.5
    for side in [-1.0,1.0]:
        for i in range(1,int(size.x/0.31)):
            var x := -hx+float(i)*0.31
            _box(center+Vector3(x,0,side*(hz+0.03)),Vector3(0.075,size.y*0.91,0.09),mat,false)
        for y in [-hy,hy]:
            _box(center+Vector3(0,y,side*hz),Vector3(size.x+0.14,0.12,0.13),iron,false)
        for x in [-hx,hx]:
            _box(center+Vector3(x,0,side*hz),Vector3(0.17,size.y+0.12,0.17),iron,false)
    for z in [-hz*0.53,hz*0.53]:
        _box(center+Vector3(hx+0.07,0,z),Vector3(0.10,size.y*0.84,0.07),iron,false)
        _box(center+Vector3(hx+0.14,0,z),Vector3(0.18,0.055,0.26),iron,false)
    for side in [-1.0,1.0]:
        cover_points.append(center+Vector3(0,-center.y,side*(hz+1.4)))

func _sign(pos: Vector3, words: String, rotation_y: float) -> void:
    var plate := _box(pos,Vector3(1.62,0.50,0.10),dark,false,rotation_y)
    var label := Label3D.new()
    label.text = words
    label.font_size = 64
    label.pixel_size = 0.006
    label.modulate = Color(0.9,0.84,0.65)
    label.outline_size = 2
    label.position = Vector3(0,0,0.057)
    plate.add_child(label)

func _build_arena() -> void:
    arena = NavigationRegion3D.new()
    var nav := NavigationMesh.new()
    nav.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
    nav.geometry_collision_mask = 1
    nav.cell_size = 0.25
    nav.cell_height = 0.25
    nav.agent_height = 2.0
    nav.agent_radius = 0.50
    nav.agent_max_climb = 0.25
    arena.navigation_mesh = nav
    add_child(arena)
    concrete = _material(Color(0.67,0.60,0.49),0.94,0.0,101)
    trim = _material(Color(0.43,0.40,0.35),0.87,0.0,205)
    floor_mat = _material(Color(0.54,0.51,0.43),0.94,0.0,331,Vector3(1.2,1.2,1.2))
    iron = _material(Color(0.26,0.32,0.34),0.45,0.74,211)
    rust = _material(Color(0.52,0.29,0.16),0.68,0.45,312)
    wood = _material(Color(0.52,0.38,0.24),0.85,0.0,401,Vector3(6,0.65,6))
    dark = Parts.material(Color(0.12,0.14,0.14),0.8,0.1)
    sand = Parts.material(Color(0.72,0.62,0.43),0.78)
    _box(Vector3(0,-0.5,0),Vector3(44,1,44),floor_mat)
    for x in [-22.0,22.0]:
        _wall(Vector3(x,0,0),44.0,6.4,false)
    for z in [-22.0,22.0]:
        _wall(Vector3(0,0,z),44.0,6.4,true)
    # Original three-lane depot layout. No map is copied from another game.
    _wall(Vector3(-7.8,0,-5.4),13.2,2.65,false)
    _wall(Vector3(7.8,0,5.5),12.0,2.65,false)
    _wall(Vector3(0,0,-14.5),12.0,3.6,true)
    _wall(Vector3(-15,0,3),8.0,2.8,true)
    _wall(Vector3(15,0,-2),8.0,3.25,true)
    _container(Vector3(4.0,1.25,-6.0),Vector3(5.7,2.5,2.45),rust)
    _container(Vector3(-4.5,1.25,6.0),Vector3(5.7,2.5,2.45),iron)
    _container(Vector3(-16.0,1.25,-6.0),Vector3(5.7,2.5,2.45),iron)
    _crate(Vector3(-12.3,0.72,14.5),Vector3(2.4,1.44,2.2))
    _crate(Vector3(12.4,0.72,-10),Vector3(2.8,1.44,2.2))
    _crate(Vector3(12.4,2.06,-10),Vector3(2.05,1.24,1.8))
    _crate(Vector3(4.6,0.66,15.0),Vector3(2.0,1.32,1.8))
    _crate(Vector3(-3.5,0.65,-5),Vector3(2.1,1.3,2.0))
    # Raised loading dock with approach steps and a non-detailed collision surface.
    _box(Vector3(-17,0.32,-17.6),Vector3(7.5,0.64,4.0),trim)
    for i in range(3):
        _box(Vector3(-17,0.10+0.10*i,-14.75-0.52*i),Vector3(3.8,0.20+0.20*i,0.56),trim)
    # Steel canopy, cross-beams and loading gates.
    for x in [-19.8,-12.2]:
        for z in [-19.6,-15.6]:
            _box(Vector3(x,2.04,z),Vector3(0.23,4.08,0.23),iron)
        _box(Vector3(x,4.14,-17.6),Vector3(0.24,0.20,4.6),iron,false)
    _box(Vector3(-16,4.32,-17.6),Vector3(8.0,0.18,4.9),iron,false)
    for i in range(12):
        _box(Vector3(-19.7+i*0.67,4.45,-17.6),Vector3(0.07,0.09,4.9),rust,false)
    for i in range(21):
        _box(Vector3(-19.5+i*1.95,0.013,19.0),Vector3(0.92,0.026,0.12),sand,false)
    for x in [-20.7,20.7]:
        for z in [-18.0,18.0]:
            _box(Vector3(x,4.1,z),Vector3(0.16,8.2,0.16),iron,false)
            _box(Vector3(x,6.9,z-0.65),Vector3(0.36,0.13,0.80),dark,false)
    _sign(Vector3(0,2.78,-14.04),"LOADING  /  A",0)
    _sign(Vector3(-7.28,2.05,-8.0),"SERVICE  B",PI/2)
    _sign(Vector3(7.28,2.05,8.0),"SECTOR C",-PI/2)
    # Dusty industrial yard: curb seams, drainage strips and warm daylight reflections.
    for x in [-19.0,19.0]:
        for i in range(10):
            _box(Vector3(x,0.08,-19.0+i*4.0),Vector3(0.30,0.16,3.94),trim)
    for z in [-12.0,0.0,12.0]:
        _box(Vector3(0,0.008,z),Vector3(3.1,0.015,0.31),dark,false)
        for i in range(11):
            _box(Vector3(-1.45+i*0.29,0.022,z),Vector3(0.11,0.015,0.29),iron,false)
    _batch_arena_meshes()
    var probe := ReflectionProbe.new()
    probe.position = Vector3(0,2.8,0)
    probe.size = Vector3(42,10,42)
    probe.update_mode = ReflectionProbe.UPDATE_ONCE
    add_child(probe)

func _batch_arena_meshes() -> void:
    # Merge static visual geometry by material and spatial cell while keeping all collision bodies.
    var groups: Dictionary = {}
    for node in arena.get_children():
        if not node is MeshInstance3D or node.get_child_count()>0:
            continue
        var visual := node as MeshInstance3D
        var mat := visual.material_override
        if mat == null: continue
        var cell := Vector2i(floori(visual.position.x/11.0),floori(visual.position.z/11.0))
        var key := str(mat.get_instance_id())+":"+str(cell)
        if not groups.has(key):
            var surf := SurfaceTool.new()
            surf.begin(Mesh.PRIMITIVE_TRIANGLES)
            groups[key] = {"surface":surf,"material":mat,"nodes":[]}
        var bucket: Dictionary = groups[key]
        var surf: SurfaceTool = bucket.surface
        surf.append_from(visual.mesh,0,visual.transform)
        bucket.nodes.append(visual)
    for key in groups:
        var bucket: Dictionary = groups[key]
        var surf: SurfaceTool = bucket.surface
        var combined := MeshInstance3D.new()
        combined.mesh = surf.commit()
        combined.material_override = bucket.material
        arena.add_child(combined)
        for old in bucket.nodes:
            arena.remove_child(old)
            old.queue_free()

func _spawn_bot(index: int) -> void:
    var bot := BotScript.new()
    bot.position = spawn_points[index % spawn_points.size()]
    bot.player = player
    bot.cover_points = cover_points
    bot.died.connect(_on_bot_died)
    add_child(bot)

func _on_bot_died(bot: Node3D) -> void:
    frags += 1
    if is_instance_valid(bot):
        bot.queue_free()
    await get_tree().create_timer(2.0).timeout
    _spawn_bot(randi() % spawn_points.size())
