extends Control

var player: CharacterBody3D
var left_finger := -1
var right_finger := -1
var stick_origin := Vector2.ZERO
var stick_vector := Vector2.ZERO
var last_look := Vector2.ZERO
var shoot_touch := -1
var buttons := {}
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

func bind_player(p: CharacterBody3D) -> void:
    player = p

func set_status(new_hp: int, new_frags: int, new_ammo: int, new_reserve: int, time: float) -> void:
    hp = new_hp
    frags = new_frags
    ammo = new_ammo
    reserve = new_reserve
    elapsed = time
    crosshair_spread = lerp(crosshair_spread, 7.0 + (player.velocity.length() * 2.0), 0.18)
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
    elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
        if event.pressed and event.position.x > screen_size.x * 0.48:
            if player: player.firing = true
        elif player:
            player.firing = false
    elif event is InputEventMouseMotion and not OS.has_feature("mobile"):
        pass

func _touch_begin(index: int, pos: Vector2) -> void:
    if pos.x < screen_size.x * 0.42 and pos.y > screen_size.y * 0.48:
        left_finger = index
        stick_origin = pos
        stick_vector = Vector2.ZERO
        return
    if _handle_button(pos, true):
        return
    right_finger = index
    last_look = pos

func _touch_drag(index: int, pos: Vector2, relative: Vector2) -> void:
    if index == left_finger:
        stick_vector = ((pos - stick_origin) / 72.0).limit_length(1.0)
        if player: player.move_input = Vector2(stick_vector.x, -stick_vector.y)
    elif index == right_finger:
        if player:
            player.look_delta += relative
    elif index == shoot_touch:
        if player:
            player.look_delta += relative

func _touch_end(index: int) -> void:
    if index == left_finger:
        left_finger = -1
        stick_vector = Vector2.ZERO
        if player: player.move_input = Vector2.ZERO
    if index == right_finger:
        right_finger = -1
    if index == shoot_touch:
        shoot_touch = -1
        if player: player.firing = false
    _handle_button(Vector2(-100, -100), false)

func _handle_button(pos: Vector2, pressed: bool) -> bool:
    var w := screen_size.x
    var h := screen_size.y
    var zones := {
        "fire": Rect2(w - 142, h - 166, 116, 116),
        "aim": Rect2(w - 272, h - 164, 92, 76),
        "jump": Rect2(w - 150, h - 292, 82, 70),
        "crouch": Rect2(w - 252, h - 82, 82, 66),
        "reload": Rect2(w - 260, h - 270, 82, 66),
        "switch": Rect2(w - 360, h - 88, 96, 66)
    }
    for key in zones:
        if pressed and zones[key].has_point(pos):
            match key:
                "fire":
                    shoot_touch = left_finger if left_finger >= 0 else right_finger
                    if player: player.firing = true
                "aim":
                    if player: player.aiming = true
                "jump":
                    if player: player.jump_requested = true
                "crouch":
                    if player: player.crouching = not player.crouching
                "reload":
                    if player: player.reload_requested = true
                "switch":
                    if player: player.weapon_index = (player.weapon_index + 1) % 3
            return true
    if not pressed and player:
        player.aiming = false
    return false

func _draw() -> void:
    var w := screen_size.x
    var h := screen_size.y
    draw_rect(Rect2(22, 22, 210, 68), Color(0.02, 0.03, 0.035, 0.58), true)
    draw_string(ThemeDB.fallback_font, Vector2(38, 50), "HP %03d" % hp, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.4, 0.95, 0.68))
    draw_string(ThemeDB.fallback_font, Vector2(38, 78), "KILLS %02d" % frags, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.95, 0.82, 0.52))
    draw_string(ThemeDB.fallback_font, Vector2(w - 178, 48), "%02d / %02d" % [ammo, reserve], HORIZONTAL_ALIGNMENT_RIGHT, -1, 23, Color.WHITE)
    draw_string(ThemeDB.fallback_font, Vector2(w - 178, 70), "DUSTLINE  •  %02d:%02d" % [int(elapsed) / 60, int(elapsed) % 60], HORIZONTAL_ALIGNMENT_RIGHT, -1, 12, Color(0.7, 0.78, 0.82))
    var center := Vector2(w * 0.5, h * 0.5)
    var spread := crosshair_spread
    var c := Color(0.85, 0.95, 0.82, 0.92)
    draw_line(center + Vector2(-spread - 9, 0), center + Vector2(-spread, 0), c, 2)
    draw_line(center + Vector2(spread, 0), center + Vector2(spread + 9, 0), c, 2)
    draw_line(center + Vector2(0, -spread - 9), center + Vector2(0, -spread), c, 2)
    draw_line(center + Vector2(0, spread), center + Vector2(0, spread + 9), c, 2)
    var joy_center := Vector2(105, h - 112)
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
