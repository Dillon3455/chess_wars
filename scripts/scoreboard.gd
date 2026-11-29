class_name Scoreboard
extends Control
## Compact per-team scoreboard under the minimap.
## A filled colour square = king alive; a digit = king eaten (alive players);
## a cross with dimmed name = team eliminated.

var board: Node2D

const BG := Color(0.10, 0.11, 0.14, 0.88)
const ROW_H := 30.0
const FONT_SIZE := 13

func _ready() -> void:
	custom_minimum_size = Vector2(160, ROW_H * 2)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	if board == null:
		return
	draw_rect(Rect2(Vector2.ZERO, size), BG)
	var white_king: bool = board.king_cells["white"].x >= 0
	var white_playing: int = 0
	if board.player_cell.x >= 0 or (board.player != null and board.player.respawn_ticks > 0):
		white_playing = 1
	var white_team: bool = white_king or white_playing > 0
	var black_king: bool = board.black_king_alive()
	var black_playing: int = board.black_pawns_left()
	for a: Actor in board._respawn_queue:
		if a.team == "black":
			black_playing += 1
	var black_team: bool = black_king or black_playing > 0
	_draw_row(0, "Белые", Color("f2efe8"), white_king, white_playing, white_team)
	_draw_row(1, "Чёрные", Color("6b7078"), black_king, black_playing, black_team)

func _draw_row(idx: int, team: String, col: Color, king_alive: bool, alive_count: int, team_alive: bool) -> void:
	var y := idx * ROW_H
	var f: Font = ThemeDB.fallback_font
	var baseline := y + ROW_H * 0.5 + FONT_SIZE * 0.35
	var name_col := Color.WHITE if team_alive else Color(1, 1, 1, 0.35)
	draw_string(f, Vector2(28, baseline), team, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, name_col)
	var sw := Rect2(6, y + 6, 16, ROW_H - 12)
	if king_alive:
		draw_rect(sw, col)
		draw_rect(sw, Color(0, 0, 0, 0.5), false, 1.0)
	elif team_alive:
		draw_rect(sw, Color(0, 0, 0, 0.25))
		draw_string(f, Vector2(8, baseline), str(alive_count), HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, Color("e8eaee"))
	else:
		var red := Color("e0524a")
		draw_line(sw.position + Vector2(2, 2), sw.position + Vector2(sw.size.x - 2, sw.size.y - 2), red, 2.0)
		draw_line(Vector2(sw.position.x + sw.size.x - 2, sw.position.y + 2), Vector2(sw.position.x + 2, sw.position.y + sw.size.y - 2), red, 2.0)