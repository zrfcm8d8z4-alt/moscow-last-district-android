extends Control

var player
var left_finger := -1
var right_finger := -1
var stick_origin := Vector2.ZERO
var stick_vector := Vector2.ZERO
var shoot_touch := -1
var aim_touch := -1
var screen_size := Vector2.ZERO
var hp := 100
var frags := 0
var ammo := 30
var reserve := 90
var elapsed := 0.0
var crosshair_spread := 7.0

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    screen_size = get_viewport_rect().size
    get_viewport().size_changed.connect(_on_resize)

func _on_resize() -> void:
    screen_size = get_viewport_rect().size
    queue_redraw()

func bind_player(p: CharacterBody3D) -> void:
    player = p

func set_status(new_hp: int, new_frags: int, new_ammo: int, new_reserve: int, time: float) -> void:
    hp = new_hp
    frags = new_frags
    ammo = new_ammo
    reserve = new_reserve
    elapsed = time
    if is_instance_valid(player):
        crosshair_spread = lerp(crosshair_spread, 5.0 + Vector2(player.velocity.x, player.velocity.z).length() * 2.2 + (8.0 if player.firing else 0.0), 0.18)
    queue_redraw()

func _input(event: InputEvent) -> void:
    screen_size = get_viewport_rect().size
    if event is InputEventScreenTouch:
        if event.pressed:
            _touch_begin(event.index, event.position)
        else:
            _touch_end(event.index)
    elif event is InputEventScreenDrag:
        _touch_drag(event.index, event.position, event.relative)
    elif event is InputEventMouseButton and not OS.has_feature("mobile"):
        if player and event.button_index == MOUSE_BUTTON_LEFT:
            player.firing = event.pressed
        elif player and event.button_index == MOUSE_BUTTON_RIGHT:
            player.aiming = event.pressed

func _touch_begin(index: int, pos: Vector2) -> void:
    if left_finger == -1 and pos.x < screen_size.x * 0.42 and pos.y > screen_size.y * 0.48:
        left_finger = index
        stick_origin = pos
        stick_vector = Vector2.ZERO
        return
    if _handle_button(index, pos, true):
        return
    if right_finger == -1:
        right_finger = index

func _touch_drag(index: int, pos: Vector2, relative: Vector2) -> void:
    if index == left_finger:
        stick_vector = ((pos - stick_origin) / 72.0).limit_length(1.0)
        if player:
            player.move_input = stick_vector
        queue_redraw()
    elif index == right_finger or index == shoot_touch:
        if player:
            player.look_delta += relative

func _touch_end(index: int) -> void:
    if index == left_finger:
        left_finger = -1
        stick_vector = Vector2.ZERO
        if player:
            player.move_input = Vector2.ZERO
    if index == right_finger:
        right_finger = -1
    if index == shoot_touch:
        shoot_touch = -1
        if player:
            player.firing = false
    if index == aim_touch:
        aim_touch = -1
        if player:
            player.aiming = false
    queue_redraw()

func _handle_button(index: int, pos: Vector2, pressed: bool) -> bool:
    var w := screen_size.x
    var h := screen_size.y
    var fire_rect := Rect2(w - 142, h - 166, 116, 116)
    var aim_rect := Rect2(w - 272, h - 164, 92, 76)
    var jump_rect := Rect2(w - 150, h - 292, 82, 70)
    var reload_rect := Rect2(w - 260, h - 270, 82, 66)
    var crouch_rect := Rect2(w - 252, h - 82, 82, 66)
    var switch_rect := Rect2(w - 360, h - 88, 96, 66)
    if not pressed:
        return false
    if fire_rect.has_point(pos):
        shoot_touch = index
        if player: player.firing = true
    elif aim_rect.has_point(pos):
        aim_touch = index
        if player: player.aiming = true
    elif jump_rect.has_point(pos):
        if player: player.jump_requested = true
    elif reload_rect.has_point(pos):
        if player: player.reload_requested = true
    elif crouch_rect.has_point(pos):
        if player: player.crouching = not player.crouching
    elif switch_rect.has_point(pos):
        if player: player.weapon_index = (player.weapon_index + 1) % 3
    else:
        return false
    return true

func _draw() -> void:
    var w := screen_size.x
    var h := screen_size.y
    draw_rect(Rect2(22, 22, 210, 68), Color(0.02, 0.03, 0.035, 0.58), true)
    draw_string(ThemeDB.fallback_font, Vector2(38, 50), "HP %03d" % hp, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.4, 0.95, 0.68))
    draw_string(ThemeDB.fallback_font, Vector2(38, 78), "KILLS %02d" % frags, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.95, 0.82, 0.52))
    draw_string(ThemeDB.fallback_font, Vector2(w - 178, 48), "%02d / %02d" % [ammo, reserve], HORIZONTAL_ALIGNMENT_RIGHT, 150, 23, Color.WHITE)
    draw_string(ThemeDB.fallback_font, Vector2(w - 178, 70), "DUSTLINE  •  %02d:%02d" % [int(elapsed / 60.0), int(elapsed) % 60], HORIZONTAL_ALIGNMENT_RIGHT, 150, 12, Color(0.7, 0.78, 0.82))
    if is_instance_valid(player):
        var weapon_names := ["CARBINE", "SIDEARM", "BLADE"]
        draw_string(ThemeDB.fallback_font, Vector2(w-178,96),weapon_names[player.weapon_index],HORIZONTAL_ALIGNMENT_RIGHT,150,14,Color(0.83,0.87,0.80))
        if player.weapon.reload_time > 0.0:
            draw_string(ThemeDB.fallback_font,Vector2(w*0.5-70,h*0.5+54),"RELOADING",HORIZONTAL_ALIGNMENT_CENTER,140,16,Color(0.93,0.79,0.49))
        if player.damage_flash > 0.0:
            draw_rect(Rect2(0,0,w,h),Color(0.65,0.05,0.02,player.damage_flash*0.7),false,18.0)
    var heading := "N"
    if is_instance_valid(player):
        var dirs := ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
        var idx := int(round(fposmod(player.yaw, TAU) / (TAU / 8.0))) % 8
        heading = dirs[idx]
    draw_string(ThemeDB.fallback_font, Vector2(w * 0.5 - 22, 34), "COMPASS  " + heading, HORIZONTAL_ALIGNMENT_CENTER, 120, 15, Color(0.85, 0.88, 0.82, 0.9))
    var center := Vector2(w * 0.5, h * 0.5)
    var spread := crosshair_spread
    var c := Color(0.85, 0.95, 0.82, 0.92)
    draw_line(center + Vector2(-spread - 9, 0), center + Vector2(-spread, 0), c, 2)
    draw_line(center + Vector2(spread, 0), center + Vector2(spread + 9, 0), c, 2)
    draw_line(center + Vector2(0, -spread - 9), center + Vector2(0, -spread), c, 2)
    draw_line(center + Vector2(0, spread), center + Vector2(0, spread + 9), c, 2)
    if is_instance_valid(player) and player.hit_marker > 0.0:
        for sx in [-1.0,1.0]:
            for sy in [-1.0,1.0]:
                draw_line(center+Vector2(sx,sy)*9.0,center+Vector2(sx,sy)*17.0,Color.WHITE,2.5)
    _draw_radar(Vector2(105,190))
    var joy_center := stick_origin if left_finger >= 0 else Vector2(105, h - 112)
    draw_circle(joy_center, 66, Color(0.08, 0.10, 0.11, 0.22))
    draw_circle(joy_center + stick_vector * 42.0, 25, Color(0.78, 0.84, 0.82, 0.30))
    _draw_button(Vector2(w - 84, h - 108), "FIRE", Color(0.78, 0.18, 0.12, 0.42), 52)
    _draw_button(Vector2(w - 226, h - 124), "AIM", Color(0.25, 0.43, 0.56, 0.40), 37)
    _draw_button(Vector2(w - 109, h - 257), "JUMP", Color(0.30, 0.47, 0.57, 0.40), 33)
    _draw_button(Vector2(w - 219, h - 237), "R", Color(0.34, 0.38, 0.41, 0.46), 31)
    _draw_button(Vector2(w - 211, h - 48), "C", Color(0.34, 0.38, 0.41, 0.46), 31)
    _draw_button(Vector2(w - 312, h - 49), "SWAP", Color(0.44, 0.37, 0.22, 0.46), 31)

func _draw_button(pos: Vector2, label: String, color: Color, radius: float) -> void:
    draw_circle(pos, radius, color)
    draw_arc(pos, radius, 0, TAU, 40, Color(0.85, 0.9, 0.9, 0.55), 1.4)
    draw_string(ThemeDB.fallback_font, pos + Vector2(-radius * 0.55, 5), label, HORIZONTAL_ALIGNMENT_CENTER, radius * 1.1, 13, Color.WHITE)

func _draw_radar(center: Vector2) -> void:
    if not is_instance_valid(player): return
    draw_circle(center,59,Color(0.025,0.035,0.037,0.66))
    draw_arc(center,59,0,TAU,48,Color(0.8,0.83,0.75,0.65),1.6)
    draw_arc(center,31,0,TAU,32,Color(0.8,0.85,0.8,0.28),1.0)
    draw_line(center+Vector2(-56,0),center+Vector2(56,0),Color(0.7,0.75,0.7,0.25))
    draw_line(center+Vector2(0,-56),center+Vector2(0,56),Color(0.7,0.75,0.7,0.25))
    draw_colored_polygon(PackedVector2Array([center+Vector2(0,-7),center+Vector2(-4,5),center+Vector2(4,5)]),Color(0.65,0.95,0.77))
    for bot in get_tree().get_nodes_in_group("bots"):
        var delta: Vector3 = bot.global_position-player.global_position
        var point := Vector2(delta.x,delta.z).rotated(player.yaw)
        if point.length()<16.0:
            draw_circle(center+point*3.35,3.6,Color(0.95,0.47,0.31,0.9))
