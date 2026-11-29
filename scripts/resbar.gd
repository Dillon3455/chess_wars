class_name ResBar
extends Control
## Compact resource chips: icon on top, count below (four columns).

var iron := 0
var gold := 0
var diamond := 0
var emerald := 0

func _ready() -> void:
	custom_minimum_size = Vector2(0, 30)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func set_values(v: Dictionary) -> void:
	iron = int(v.get("iron", 0))
	gold = int(v.get("gold", 0))
	diamond = int(v.get("diamond", 0))
	emerald = int(v.get("emerald", 0))
	queue_redraw()

func _draw() -> void:
	var w := size.x / 4.0
	_chip(0, w, iron, 0)
	_chip(1, w, gold, 1)
	_chip(2, w, diamond, 2)
	_chip(3, w, emerald, 3)

func _chip(idx: int, w: float, val: int, kind: int) -> void:
	var cx := idx * w + w * 0.5
	var iy := 10.0
	var s := 7.0
	match kind:
		0:
			draw_rect(Rect2(cx - s, iy - s * 0.55, s * 2.0, s * 1.1), Color("9aa0a8"))
		1:
			draw_circle(Vector2(cx, iy), s, Color("ffd257"))
		2:
			draw_colored_polygon(PackedVector2Array([Vector2(cx, iy - s), Vector2(cx + s, iy), Vector2(cx, iy + s), Vector2(cx - s, iy)]), Color("6fd3e0"))
		3:
			draw_rect(Rect2(cx - s, iy - s * 0.7, s * 2.0, s * 1.4), Color("4caf50"))
	var f: Font = ThemeDB.fallback_font
	var txt := str(val)
	var tw := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	draw_string(f, Vector2(cx - tw * 0.5, size.y - 3), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)