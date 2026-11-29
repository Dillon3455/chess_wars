class_name InvSlot
extends Control
## One inventory slot: a square with a block icon and a keybind number.

var count := 1
var key_label := "1"

func _ready() -> void:
	custom_minimum_size = Vector2(64, 64)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(r, Color("1b1e26"))
	draw_rect(r, Color("3a3f4d"), false, 2.0)
	var c := size * 0.5
	var s: float = size.x * 0.28
	var top := Color("8a8f98")
	var left := Color("5c5c64")
	var right := Color("6e727a")
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s), c + Vector2(s, -s * 0.5), c + Vector2(0, 0), c + Vector2(-s, -s * 0.5)]), top)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-s, -s * 0.5), c + Vector2(0, 0), c + Vector2(0, s), c + Vector2(-s, s * 0.5)]), left)
	draw_colored_polygon(PackedVector2Array([c + Vector2(s, -s * 0.5), c + Vector2(0, 0), c + Vector2(0, s), c + Vector2(s, s * 0.5)]), right)
	var f: Font = ThemeDB.fallback_font
	var txt := key_label
	var tw := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	draw_string(f, Vector2(size.x - tw - 5, 18), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
	if count > 1:
		var ct := str(count)
		var cw := f.get_string_size(ct, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		draw_string(f, Vector2(size.x - cw - 5, size.y - 6), ct, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("ffd257"))
	if count <= 0:
		draw_rect(r, Color(0, 0, 0, 0.45))