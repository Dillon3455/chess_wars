class_name Hourglass
extends Control
## Small hourglass that flips (rotates 180°) with a Tween on every tick.

const SAND := Color("d9d3c6")
const FRAME := Color(0.85, 0.85, 0.85, 0.6)

var _spinning := false

func _ready() -> void:
	custom_minimum_size = Vector2(56, 56)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func spin() -> void:
	if _spinning:
		return
	_spinning = true
	pivot_offset = size * 0.5
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(self, "rotation", rotation + PI, 0.35)
	tween.finished.connect(_on_spin_finished)

func _on_spin_finished() -> void:
	_spinning = false

func _draw() -> void:
	var c := size * 0.5
	var w := minf(size.x, size.y) * 0.34
	var h := minf(size.x, size.y) * 0.40
	draw_rect(Rect2(c.x - w, c.y - h, w * 2.0, h * 2.0), FRAME, false, 1.5)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-w, -h), c + Vector2(w, -h), c + Vector2(0, 0)]), SAND)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-w, h), c + Vector2(w, h), c + Vector2(0, 0)]), SAND)