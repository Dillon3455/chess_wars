extends Node2D
## Visual player pawn (white) with a marker ring. Position is driven by the board.

const RING := Color(0.25, 0.65, 1.0, 0.55)
const CELL := 32.0

var tex_fill: Texture2D
var tex_outline: Texture2D

func _ready() -> void:
	tex_fill = load("res://tests/pawn_fill.svg")
	tex_outline = load("res://tests/pawn_outline.svg")

func _draw() -> void:
	var s := CELL * 0.95
	var r := Rect2(-Vector2(s, s) * 0.5, Vector2(s, s))
	draw_circle(Vector2.ZERO, CELL * 0.48, RING)
	if tex_fill != null:
		draw_texture_rect(tex_fill, r, false)
	if tex_outline != null:
		draw_texture_rect(tex_outline, r, false)