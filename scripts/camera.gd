extends Camera2D
## Dota-style free camera: WASD/arrows + screen-edge pan + wheel zoom to cursor.

@export var pan_speed: float = 800.0
@export var edge_margin: float = 20.0
@export var zoom_step: float = 0.1
@export var min_zoom: float = 0.5
@export var max_zoom: float = 2.5

const LIMIT_LEFT := -512.0
const LIMIT_TOP := -512.0
const LIMIT_RIGHT := 1536.0
const LIMIT_BOTTOM := 1536.0

var _keys: Dictionary = {}
var _shake_time := 0.0
var _shake_intensity := 0.0
var follow := false
var follow_target: Node2D

func _ready() -> void:
	pan_speed = Settings.pan_speed
	zoom_step = Settings.zoom_step
	edge_margin = Settings.edge_margin

func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		_keys[event.keycode] = event.pressed
	if event is InputEventKey and event.pressed and event.keycode == KEY_F:
		follow = not follow

func _process(delta: float) -> void:
	if get_viewport().gui_get_focus_owner() is LineEdit:
		return
	if follow and is_instance_valid(follow_target):
		position = follow_target.global_position
		_clamp_to_limits()
		_update_shake(delta)
		return
	var dir := Vector2.ZERO
	if _keys.get(KEY_W, false) or _keys.get(KEY_UP, false):
		dir.y -= 1.0
	if _keys.get(KEY_S, false) or _keys.get(KEY_DOWN, false):
		dir.y += 1.0
	if _keys.get(KEY_A, false) or _keys.get(KEY_LEFT, false):
		dir.x -= 1.0
	if _keys.get(KEY_D, false) or _keys.get(KEY_RIGHT, false):
		dir.x += 1.0
	var vp := get_viewport_rect().size
	var mp := get_viewport().get_mouse_position()
	if mp.x >= 0.0 and mp.x < edge_margin:
		dir.x -= 1.0
	elif mp.x > vp.x - edge_margin and mp.x <= vp.x:
		dir.x += 1.0
	if mp.y >= 0.0 and mp.y < edge_margin:
		dir.y -= 1.0
	elif mp.y > vp.y - edge_margin and mp.y <= vp.y:
		dir.y += 1.0
	if dir != Vector2.ZERO:
		position += dir.normalized() * pan_speed * delta
	_clamp_to_limits()
	_update_shake(delta)

func _update_shake(delta: float) -> void:
	if _shake_time > 0.0:
		_shake_time -= delta
		offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _shake_intensity
	else:
		offset = Vector2.ZERO

func shake(intensity: float, duration: float) -> void:
	_shake_intensity = intensity
	_shake_time = duration

func _clamp_to_limits() -> void:
	var vp := get_viewport_rect().size
	var half := vp / (2.0 * zoom)
	var l := LIMIT_LEFT + half.x
	var r := LIMIT_RIGHT - half.x
	var t := LIMIT_TOP + half.y
	var b := LIMIT_BOTTOM - half.y
	if l > r:
		position.x = (LIMIT_LEFT + LIMIT_RIGHT) * 0.5
	else:
		position.x = clampf(position.x, l, r)
	if t > b:
		position.y = (LIMIT_TOP + LIMIT_BOTTOM) * 0.5
	else:
		position.y = clampf(position.y, t, b)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		var target := zoom
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			target *= 1.0 + zoom_step
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			target /= 1.0 + zoom_step
		else:
			return
		target.x = clampf(target.x, min_zoom, max_zoom)
		target.y = clampf(target.y, min_zoom, max_zoom)
		if target == zoom:
			return
		var vp := get_viewport_rect().size
		var mouse := get_viewport().get_mouse_position()
		var world_before := get_canvas_transform().affine_inverse() * mouse
		zoom = target
		position = world_before - (mouse - vp * 0.5) / zoom
		_clamp_to_limits()
