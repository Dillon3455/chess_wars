class_name Minimap
extends Control
## Top-down overview of the board (drawn from live state).

var board: Node2D
var camera: Camera2D

const BG := Color("2a2a2e")
const VISION := 6

func _cheb(a: Vector2i, b: Vector2i) -> int:
	return Util.cheb(a, b)

func _visible(cell: Vector2i) -> bool:
	var centers: Array[Vector2i] = []
	if board.player_cell.x >= 0:
		centers.append(board.player_cell)
	var wk: Vector2i = board.king_cells["white"]
	if wk.x >= 0:
		centers.append(wk)
	if centers.is_empty():
		return true
	for cc in centers:
		if _cheb(cell, cc) <= VISION:
			return true
	return false

func _ready() -> void:
	custom_minimum_size = Vector2(160, 160)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	if board == null:
		return
	var n: int = board.SIZE
	var cs: float = size.x / float(n)
	draw_rect(Rect2(Vector2.ZERO, size), BG)
	for y in n:
		for x in n:
			var col: Color
			if board.platform[y][x]:
				col = board.LIGHT if (x + y) % 2 == 0 else board.DARK
			else:
				col = Color("0d0f14")
			draw_rect(Rect2(x * cs, y * cs, cs, cs), col)
	for cell in board.farm_cells:
		draw_rect(Rect2(cell.x * cs, cell.y * cs, cs, cs), Color(0.58, 0.70, 0.52, 0.5))
	for y in n:
		for x in n:
			var p = board.grid[y][x]
			if p != null and _visible(Vector2i(x, y)):
				var t: String = p.kind if p is Actor else p.get("type", "")
				var c: String = p.team if p is Actor else p.get("color", "white")
				var col := Color("3c3c3c")
				if t == "block":
					col = Color("5c5c64")
				elif c == "black":
					col = Color("3c3c3c")
				else:
					col = Color("f2efe8")
				draw_rect(Rect2(x * cs, y * cs, cs, cs), col)
	draw_rect(Rect2(board.player_cell.x * cs, board.player_cell.y * cs, cs, cs), Color(0.35, 0.55, 0.75, 0.95))
	if camera != null:
		_draw_viewport(cs)

func _draw_viewport(cs: float) -> void:
	var center: Vector2 = camera.get_screen_center_position()
	var half: Vector2 = camera.get_viewport_rect().size / (2.0 * camera.zoom)
	var tl: Vector2 = (center - half) / board.CELL
	var br: Vector2 = (center + half) / board.CELL
	var rect := Rect2(tl.x * cs, tl.y * cs, (br.x - tl.x) * cs, (br.y - tl.y) * cs)
	draw_rect(rect, Color(1, 1, 1, 0.55), false, 1.5)