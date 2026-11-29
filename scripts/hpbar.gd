class_name HpBar
extends Control
## Horizontal HP bar with a colour gradient and a "HP: x / y" caption.

var hp := 0
var max_hp := 1

func _ready() -> void:
	custom_minimum_size = Vector2(0, 22)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func set_values(h: int, m: int) -> void:
	hp = h
	max_hp = maxi(m, 1)
	queue_redraw()

func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(r, Color("1b1e26"))
	var ratio := clampf(float(hp) / float(max_hp), 0.0, 1.0)
	var col := Color("4caf50").lerp(Color("e0524a"), 1.0 - ratio)
	draw_rect(Rect2(1, 1, (size.x - 2) * ratio, size.y - 2), col)
	draw_rect(r, Color(0, 0, 0, 0.5), false, 1.0)
	var f: Font = ThemeDB.fallback_font
	var txt := "HP: %d / %d" % [hp, max_hp]
	var tw := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	draw_string(f, Vector2((size.x - tw) * 0.5, size.y * 0.5 + 5), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)