extends SceneTree

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var scene = load("res://scenes/main.tscn").instantiate()
    root.add_child(scene)
    current_scene=scene
    for i in range(25):
        await physics_frame
    if scene.arena.navigation_mesh.get_polygon_count()<=0:
        push_error("Smoke: navigation mesh empty")
        quit(1)
        return
    var player = scene.player
    if get_nodes_in_group("bots").size()!=5:
        push_error("Smoke: bot count")
        quit(1)
        return
    player.firing=true
    for i in range(18):
        await physics_frame
    player.firing=false
    if player.current_ammo>=30:
        push_error("Smoke: rifle did not fire")
        quit(1)
        return
    player.weapon_index=1
    for i in range(3):
        await physics_frame
    if player.current_ammo!=12:
        push_error("Smoke: pistol selection failed")
        quit(1)
        return
    player.weapon_index=2
    for i in range(3):
        await physics_frame
    if player.current_ammo!=0:
        push_error("Smoke: blade selection failed")
        quit(1)
        return
    var bot = get_nodes_in_group("bots")[0]
    bot.receive_hit(Vector3.ZERO,Vector3.UP,100)
    await process_frame
    if scene.frags!=1:
        push_error("Smoke: kill counter failed")
        quit(1)
        return
    print("SMOKE_OK: scene, navigation, bots, fire, switch, frags")
    quit()
