class_name BoardView
extends Node2D
## View layer: draws the board from the model (parent Board). No game logic here.

var board: Node2D

var tex_pawn_fill: Texture2D
var tex_pawn_outline: Texture2D
var tex_king_fill: Texture2D
var tex_king_outline: Texture2D
var tex_merchant_fill: Texture2D
var tex_merchant_outline: Texture2D

func _ready() -> void:
	board = get_parent()
	z_index = -1
	tex_pawn_fill = load("res://tests/pawn_fill.svg")
	tex_pawn_outline = load("res://tests/pawn_outline.svg")
	tex_king_fill = load("res://tests/king_fill.svg")
	tex_king_outline = load("res://tests/king_outline.svg")
	tex_merchant_fill = load("res://tests/merchant_fill.svg")
	tex_merchant_outline = load("res://tests/merchant_outline.svg")

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	if board == null:
		return
	var CELL: float = board.CELL
	var SIZE: int = board.SIZE
	draw_rect(Rect2(Vector2.ZERO, Vector2(SIZE, SIZE) * CELL), board.VOID_COLOR)
	for y in SIZE:
		for x in SIZE:
			if not board.platform[y][x]:
				continue
			var rect := Rect2(x * CELL, y * CELL, CELL, CELL)
			if board.placed.has(Vector2i(x, y)):
				draw_rect(rect, board.BLOCK_COLOR)
				draw_rect(Rect2(x * CELL, y * CELL, CELL, CELL * 0.35), board.BLOCK_TOP)
			else:
				draw_rect(rect, board.LIGHT if (x + y) % 2 == 0 else board.DARK)
			_draw_edges(Vector2i(x, y), rect)
	_draw_farm()
	_draw_zone(board.WHITE["respawn"], board.ZONE_RESPAWN_COLOR, board.ZONE_RESPAWN_BORDER)
	_draw_zone(board.black_respawn, board.ZONE_RESPAWN_COLOR, board.ZONE_RESPAWN_BORDER)
	_draw_zone(board.black_farm, board.FARM_COLOR, board.FARM_BORDER)
	_draw_shop(board.WHITE["shop_cell"], "white")
	_draw_shop(board.black_shop_cell, "black")
	_draw_action_area()
	if board._selected.x >= 0:
		draw_rect(Rect2(board._selected.x * CELL, board._selected.y * CELL, CELL, CELL), board.SELECT_COLOR)
	for m in board._legal_moves:
		draw_circle(board.cell_center(m), CELL * 0.15, board.MOVE_DOT)
	for m in board._capture_moves:
		draw_circle(board.cell_center(m), CELL * 0.22, board.CAPTURE_DOT)
	if board.hover_cell.x >= 0:
		_draw_hover(board.hover_cell)
	for cell in board._pending_blocks:
		draw_rect(Rect2(cell.x * CELL, cell.y * CELL, CELL, CELL), Color(board.BLOCK_COLOR.r, board.BLOCK_COLOR.g, board.BLOCK_COLOR.b, 0.5))
	for y in SIZE:
		for x in SIZE:
			var o = board.grid[y][x]
			if o != null and Vector2i(x, y) != board.player_cell:
				var pos: Vector2 = board.cell_center(Vector2i(x, y))
				if o is Actor:
					pos = o.visual
				_draw_piece_at(pos, board._pcolor(o), board._ptype(o))
	_draw_fog()
	for cell in board._path:
		draw_circle(board.cell_center(cell), CELL * 0.08, Color(0.30, 0.60, 0.40, 0.55))
	if board._pending_move.x >= 0 and board._player_node != null:
		_draw_move_arrow(board._player_node.position, board.cell_center(board._pending_move))

func _draw_fog() -> void:
	var CELL: float = board.CELL
	var SIZE: int = board.SIZE
	var centers: Array[Vector2i] = []
	if board.player_cell.x >= 0:
		centers.append(board.player_cell)
	var wk: Vector2i = board.king_cells["white"]
	if wk.x >= 0:
		centers.append(wk)
	if centers.is_empty():
		return
	for y in SIZE:
		for x in SIZE:
			var c := Vector2i(x, y)
			var seen := false
			for cc in centers:
				if board._cheb(c, cc) <= board.VISION:
					seen = true
					break
			if not seen:
				draw_rect(Rect2(x * CELL, y * CELL, CELL, CELL), board.FOG_COLOR)

func _draw_zone(rect: Rect2i, fill: Color, border: Color) -> void:
	var CELL: float = board.CELL
	for y in range(rect.position.y, rect.position.y + rect.size.y):
		for x in range(rect.position.x, rect.position.x + rect.size.x):
			draw_rect(Rect2(x * CELL, y * CELL, CELL, CELL), fill)
	draw_rect(Rect2(rect.position.x * CELL, rect.position.y * CELL, rect.size.x * CELL, rect.size.y * CELL), border, false, 3.0)

func _draw_shop(cell: Vector2i, color: String) -> void:
	var c: Vector2 = board.cell_center(cell)
	var s: float = board.CELL
	var r := Rect2(c - Vector2(s, s) * 0.5, Vector2(s, s))
	var tint := Color(0.22, 0.22, 0.24) if color == "black" else Color(1, 1, 1)
	if tex_merchant_fill != null:
		draw_texture_rect(tex_merchant_fill, r, false, tint)
	if tex_merchant_outline != null:
		draw_texture_rect(tex_merchant_outline, r, false)

func _draw_action_area() -> void:
	var CELL: float = board.CELL
	var SIZE: int = board.SIZE
	var player_cell: Vector2i = board.player_cell
	var action_radius: int = board.action_radius
	var min_x := maxi(player_cell.x - action_radius, 0)
	var min_y := maxi(player_cell.y - action_radius, 0)
	var max_x := mini(player_cell.x + action_radius, SIZE - 1)
	var max_y := mini(player_cell.y + action_radius, SIZE - 1)
	for y in range(min_y, max_y + 1):
		for x in range(min_x, max_x + 1):
			draw_rect(Rect2(x * CELL, y * CELL, CELL, CELL), board.AREA_COLOR)
	var region := Rect2(min_x * CELL, min_y * CELL, (max_x - min_x + 1) * CELL, (max_y - min_y + 1) * CELL)
	draw_rect(region, board.AREA_BORDER, false, 2.0)

func _draw_move_arrow(from: Vector2, to: Vector2) -> void:
	var diff := to - from
	if diff.length() < 1.0:
		return
	var dir := diff.normalized()
	draw_line(from, to, board.ARROW_TAIL, 6.0)
	draw_line(from, to, board.ARROW_COLOR, 3.0)
	var side := dir.orthogonal() * 7.0
	var back := to - dir * 13.0
	draw_colored_polygon(PackedVector2Array([to, back + side, back - side]), board.ARROW_COLOR)

func _draw_edges(c: Vector2i, rect: Rect2) -> void:
	var CELL: float = board.CELL
	var SIZE: int = board.SIZE
	var col := Color("7f8a99")
	if c.x == 0 or not board.platform[c.y][c.x - 1]:
		draw_line(rect.position, rect.position + Vector2(0, CELL), col, 2.0)
	if c.x == SIZE - 1 or not board.platform[c.y][c.x + 1]:
		draw_line(rect.position + Vector2(CELL, 0), rect.position + Vector2(CELL, CELL), col, 2.0)
	if c.y == 0 or not board.platform[c.y - 1][c.x]:
		draw_line(rect.position, rect.position + Vector2(0, CELL), col, 2.0)
	if c.y == SIZE - 1 or not board.platform[c.y + 1][c.x]:
		draw_line(rect.position + Vector2(0, CELL), rect.position + Vector2(CELL, CELL), col, 2.0)

func _draw_farm() -> void:
	var CELL: float = board.CELL
	if board.farm_cells.is_empty():
		return
	var min_x := 99999
	var min_y := 99999
	var max_x := -1
	var max_y := -1
	for cell in board.farm_cells:
		draw_rect(Rect2(cell.x * CELL, cell.y * CELL, CELL, CELL), board.FARM_COLOR)
		min_x = mini(min_x, cell.x)
		min_y = mini(min_y, cell.y)
		max_x = maxi(max_x, cell.x)
		max_y = maxi(max_y, cell.y)
	var region := Rect2(min_x * CELL, min_y * CELL, (max_x - min_x + 1) * CELL, (max_y - min_y + 1) * CELL)
	draw_rect(region, board.FARM_BORDER, false, 3.0)

func _draw_hover(cell: Vector2i) -> void:
	var CELL: float = board.CELL
	var rect := Rect2(cell.x * CELL, cell.y * CELL, CELL, CELL)
	var pulse := 0.24 + 0.10 * sin(Time.get_ticks_msec() * 0.006)
	if board.build_mode:
		draw_rect(rect, Color(board.BUILD_COLOR.r, board.BUILD_COLOR.g, board.BUILD_COLOR.b, pulse + 0.15))
		draw_rect(rect, board.BUILD_BORDER, false, 2.0)
	else:
		draw_rect(rect, Color(board.HOVER_COLOR.r, board.HOVER_COLOR.g, board.HOVER_COLOR.b, pulse))
		draw_rect(rect, board.HOVER_BORDER, false, 2.0)

func _draw_piece_at(c: Vector2, color: String, t: String) -> void:
	var s: float = board.CELL * 0.95
	var r := Rect2(c - Vector2(s, s) * 0.5, Vector2(s, s))
	var fill: Texture2D = null
	var outline: Texture2D = null
	match t:
		"p":
			fill = tex_pawn_fill
			outline = tex_pawn_outline
		"k":
			fill = tex_king_fill
			outline = tex_king_outline
	if fill != null:
		var tint := Color(0.22, 0.22, 0.24) if color == "black" else Color(1, 1, 1)
		draw_texture_rect(fill, r, false, tint)
		if outline != null:
			draw_texture_rect(outline, r, false)
		return
	# fallback (unused piece types)
	var col: Color = Color("3c3c3c") if color == "black" else Color("f2efe8")
	var ss: float = board.CELL * 0.62
	match t:
		"block":
			draw_rect(Rect2(c + Vector2(-ss * 0.5, -ss * 0.5), Vector2(ss, ss)), board.BLOCK_COLOR)
		"r":
			draw_rect(Rect2(c + Vector2(-ss * 0.35, -ss * 0.4), Vector2(ss * 0.7, ss * 0.8)), col)
		"n":
			draw_circle(c + Vector2(0, -ss * 0.15), ss * 0.35, col)
		"b":
			draw_circle(c, ss * 0.3, col)
		"q":
			draw_circle(c, ss * 0.38, col)