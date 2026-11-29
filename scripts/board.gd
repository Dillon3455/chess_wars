extends Node2D
## ChessWars board: symmetric 1v1 chess-bedwars, tick-based (1 tick / second).
##
## The player (white pawn) and the enemy (black pawn) are the same Actor class.
## Both move on ticks with smooth visual interpolation, build block-platforms over
## the void, and respawn in their zone. Kings are static; capturing a king disables
## that team's respawn. A 3x3 farm generates resources while stood on.

signal moved
signal hover_changed(cell: Vector2i)
signal build_mode_changed(enabled: bool)
signal king_captured(team: String)
signal last_chance(team: String)
signal resources_changed(values: Dictionary)
signal hp_changed(hp: int, max_hp: int)
signal ticked(tick_index: int)
signal game_over(winner: String)
signal player_damaged(amount: int)
signal respawn_countdown(ticks: int)
signal blocks_changed(count: int)

const SIZE := 32
const CELL := 32.0
const TICK_RATE := 1.0
const ACTION_RADIUS := 2
const MOVE_SPEED := 2
const FARM_RATE := 10
const ENEMY_DAMAGE := 10
const RESPAWN_TICKS := 5
const BLOCKS_PER_BUY := 4
const IRON_PER_BUY := 4
const RADIUS_COST := 30
const HP_COST := 30
const SPEED_COST := 40
const VISION := 6

# --- data-driven, symmetric map (white config; black is mirrored) ---
const ISLANDS: Array[Rect2i] = [Rect2i(11, 3, 9, 9), Rect2i(11, 20, 9, 9)]
const WHITE := {
	"king": Vector2i(18, 21),
	"spawn": Vector2i(13, 22),
	"respawn": Rect2i(12, 21, 3, 3),
	"shop": Rect2i(12, 26, 2, 2),
	"shop_cell": Vector2i(12, 27),
	"farm": Rect2i(16, 25, 3, 3),
}

const LIGHT := Color("d9d3c6")
const DARK := Color("a9b2a6")
const VOID_COLOR := Color("05060a")
const SELECT_COLOR := Color("e7c98f")
const AREA_COLOR := Color(1, 1, 1, 0.10)
const AREA_BORDER := Color(0.95, 0.95, 0.9, 0.45)
const HOVER_COLOR := Color(0.35, 0.55, 0.75, 0.20)
const HOVER_BORDER := Color(0.40, 0.58, 0.75, 0.65)
const BUILD_COLOR := Color(0.85, 0.62, 0.35, 0.26)
const BUILD_BORDER := Color(0.85, 0.62, 0.35, 0.75)
const MOVE_DOT := Color(0.20, 0.20, 0.20, 0.28)
const CAPTURE_DOT := Color(0.75, 0.38, 0.38, 0.42)
const BLOCK_COLOR := Color("5c5c64")
const BLOCK_TOP := Color("7c7c86")
const FARM_COLOR := Color(0.45, 0.80, 0.35, 0.45)
const FARM_BORDER := Color(0.60, 1.0, 0.45, 0.95)
const ARROW_COLOR := Color(0.32, 0.62, 0.45, 0.85)
const ARROW_TAIL := Color(0.32, 0.62, 0.45, 0.20)
const FOG_COLOR := Color(0.02, 0.03, 0.06, 0.62)
const ZONE_RESPAWN_COLOR := Color(0.35, 0.55, 0.85, 0.30)
const ZONE_RESPAWN_BORDER := Color(0.45, 0.65, 0.95, 0.9)

# --- state ---
var grid: Array = []
var platform: Array = []
var placed: Dictionary = {}
var farm_cells: Dictionary = {}

var player: Actor
var player_hp: int:
	get:
		return player.hp if player != null else 0
var player_max_hp: int:
	get:
		return player.max_hp if player != null else 100
var player_cell := Vector2i(13, 22)
var king_cells := {"white": Vector2i(-1, -1), "black": Vector2i(-1, -1)}
var can_respawn := {"white": true, "black": true}
var last_stand := false

var iron := 100
var gold := 0
var diamond := 0
var emerald := 0
var blocks := 0
var tick_index := 0
var game_active := true
var player_eaten := 0

var build_mode := false
var action_radius := ACTION_RADIUS
var move_speed := MOVE_SPEED
var hover_cell := Vector2i(-1, -1)

# black (mirrored) layout, filled in _build
var black_king_cell := Vector2i(-1, -1)
var black_spawn := Vector2i(-1, -1)
var black_respawn := Rect2i()
var black_shop_cell := Vector2i(-1, -1)
var black_farm := Rect2i()

var _selected := Vector2i(-1, -1)
var _legal_moves: Array[Vector2i] = []
var _capture_moves: Array[Vector2i] = []
var _dragging := false
var _pending_move := Vector2i(-1, -1)
var _path: Array[Vector2i] = []
var _pending_blocks: Array[Vector2i] = []
var _respawn_queue: Array[Actor] = []
var _tick_timer := 0.0
var _player_node: Node2D

func _ready() -> void:
	_build()

func _build() -> void:
	grid.clear()
	platform.clear()
	placed.clear()
	farm_cells.clear()
	_respawn_queue.clear()
	last_stand = false
	for y in SIZE:
		var row: Array = []
		row.resize(SIZE)
		grid.append(row)
		var prow: Array = []
		prow.resize(SIZE)
		prow.fill(false)
		platform.append(prow)
	for y in SIZE:
		for x in SIZE:
			for isl in ISLANDS:
				if isl.has_point(Vector2i(x, y)):
					platform[y][x] = true
	# mirrored black layout
	black_king_cell = _mirror(WHITE["king"])
	black_spawn = _mirror(WHITE["spawn"])
	black_respawn = _mirror_rect(WHITE["respawn"])
	black_shop_cell = _mirror(WHITE["shop_cell"])
	black_farm = _mirror_rect(WHITE["farm"])
	_spawn_king("white", WHITE["king"])
	_spawn_king("black", black_king_cell)
	# player
	player = Actor.new(WHITE["spawn"], "white", "p", 100)
	player.visual = cell_center(player.cell)
	grid[player.cell.y][player.cell.x] = player
	player_cell = player.cell
	# initial enemy at black spawn
	_spawn_enemy_at(black_spawn)
	_build_farm(WHITE["farm"])
	var view := BoardView.new()
	view.name = "BoardView"
	add_child(view)
	# player visual node
	_player_node = Node2D.new()
	_player_node.name = "PlayerNode"
	_player_node.set_script(load("res://scripts/player.gd"))
	add_child(_player_node)
	_player_node.position = player.visual
	_player_node.visible = true
	queue_redraw()

func _mirror(c: Vector2i) -> Vector2i:
	return Vector2i(30 - c.x, 31 - c.y)

func _mirror_rect(r: Rect2i) -> Rect2i:
	return Rect2i(30 - (r.position.x + r.size.x - 1), 31 - (r.position.y + r.size.y - 1), r.size.x, r.size.y)

func _build_farm(rect: Rect2i) -> void:
	for y in range(rect.position.y, rect.position.y + rect.size.y):
		for x in range(rect.position.x, rect.position.x + rect.size.x):
			farm_cells[Vector2i(x, y)] = true

func _spawn_king(team: String, cell: Vector2i) -> void:
	var king := Actor.new(cell, team, "k", 100)
	king.visual = cell_center(cell)
	grid[cell.y][cell.x] = king
	king_cells[team] = cell

func _spawn_enemy_at(cell: Vector2i) -> void:
	if not in_bounds(cell) or grid[cell.y][cell.x] != null:
		return
	var e := Actor.new(cell, "black", "p", 100)
	e.visual = cell_center(cell)
	grid[cell.y][cell.x] = e

func cell_center(cell: Vector2i) -> Vector2:
	return Vector2(cell.x * CELL + CELL * 0.5, cell.y * CELL + CELL * 0.5)

func in_bounds(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < SIZE and cell.y < SIZE

func cell_at(cell: Vector2i):
	if not in_bounds(cell):
		return null
	return grid[cell.y][cell.x]

func is_empty(cell: Vector2i) -> bool:
	return in_bounds(cell) and grid[cell.y][cell.x] == null

func _ptype(o) -> String:
	if o is Actor:
		return o.kind
	if o is Dictionary:
		return o.get("type", "")
	return ""

func _pcolor(o) -> String:
	if o is Actor:
		return o.team
	if o is Dictionary:
		return o.get("color", "")
	return ""

func _has_adjacent_platform(cell: Vector2i, extra: Array = []) -> bool:
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var n: Vector2i = cell + d
		if not in_bounds(n):
			continue
		if platform[n.y][n.x]:
			return true
		if _pending_blocks.has(n) or extra.has(n):
			return true
	return false

func in_action_area(cell: Vector2i) -> bool:
	return absi(cell.x - player_cell.x) <= action_radius and absi(cell.y - player_cell.y) <= action_radius

func can_respawn_team(team: String) -> bool:
	return can_respawn.get(team, false)

func screen_to_cell(screen_pos: Vector2) -> Vector2i:
	var world := get_canvas_transform().affine_inverse() * screen_pos
	return Vector2i(int(floor(world.x / CELL)), int(floor(world.y / CELL)))

func set_build_mode(enabled: bool) -> void:
	build_mode = enabled
	build_mode_changed.emit(build_mode)
	queue_redraw()

func take_damage(amount: int) -> void:
	player.hp = maxi(player.hp - amount, 0)
	hp_changed.emit(player.hp, player.max_hp)
	player_damaged.emit(amount)
	_shake_camera(6.0, 0.2)
	if player.hp <= 0:
		_handle_player_death()

func _shake_camera(intensity: float, duration: float) -> void:
	var cam := get_node_or_null("../Camera2D")
	if cam != null and cam.has_method("shake"):
		cam.shake(intensity, duration)

func _process(delta: float) -> void:
	if hover_cell.x >= 0 and get_viewport().gui_get_hovered_control() != null:
		_set_hover(Vector2i(-1, -1))
	_tick_timer += delta
	while _tick_timer >= TICK_RATE:
		_tick_timer -= TICK_RATE
		_do_tick()
	if player != null and player.cell.x >= 0:
		player.visual = player.visual.lerp(cell_center(player.cell), minf(delta * 12.0, 1.0))
	for e in _all_enemies():
		e.visual = e.visual.lerp(cell_center(e.cell), minf(delta * 12.0, 1.0))
	_update_visual()

func _do_tick() -> void:
	if not game_active:
		return
	tick_index += 1
	_resolve_pending_blocks()
	_step_player()
	_update_enemies()
	_check_win()
	if not game_active:
		return
	if player.respawn_ticks > 0:
		player.respawn_ticks -= 1
		if player.respawn_ticks <= 0:
			_respawn_player()
		respawn_countdown.emit(player.respawn_ticks)
	if farm_cells.has(player_cell):
		iron += FARM_RATE
		gold += 1
	if tick_index % 2 == 0:
		diamond += 1
	if tick_index % 3 == 0:
		emerald += 1
	_emit_resources()
	for i in range(_respawn_queue.size() - 1, -1, -1):
		var e = _respawn_queue[i]
		e.respawn_ticks -= 1
		if e.respawn_ticks <= 0:
			_respawn_queue.remove_at(i)
			_respawn_enemy(e)
	ticked.emit(tick_index)
	queue_redraw()

func _all_enemies() -> Array[Actor]:
	var r: Array[Actor] = []
	for y in SIZE:
		for x in SIZE:
			var o = grid[y][x]
			if o is Actor and o.team == "black" and o.kind == "p":
				r.append(o)
	return r

func _step_player() -> void:
	if player == null or player.cell.x < 0:
		return
	if _path.is_empty():
		_pending_move = Vector2i(-1, -1)
		return
	var steps := 0
	while steps < move_speed and not _path.is_empty():
		var next := _path[0]
		var occ = grid[next.y][next.x]
		if occ != null and (_ptype(occ) == "block" or _pcolor(occ) == "white"):
			_path.clear()
			_pending_move = Vector2i(-1, -1)
			return
		grid[player.cell.y][player.cell.x] = null
		player.cell = next
		player_cell = player.cell
		grid[player.cell.y][player.cell.x] = player
		if _pending_blocks.has(next):
			_pending_blocks.erase(next)
			if blocks > 0:
				blocks -= 1
				blocks_changed.emit(blocks)
			platform[next.y][next.x] = true
			placed[next] = true
		_path.remove_at(0)
		if occ != null:
			if _ptype(occ) == "k":
				_on_king_captured(_pcolor(occ))
			elif occ is Actor and occ.team == "black":
				player_eaten += 1
				_schedule_enemy_respawn(occ)
		moved.emit()
		steps += 1
	if _path.is_empty():
		_pending_move = Vector2i(-1, -1)

func _update_enemies() -> void:
	if player == null or player.cell.x < 0:
		return
	var white_king: Vector2i = king_cells["white"]
	var king_alive := white_king.x >= 0
	var target: Vector2i = white_king if king_alive else player.cell
	for e in _all_enemies():
		if not in_bounds(e.cell) or grid[e.cell.y][e.cell.x] == null:
			continue
		if _cheb(e.cell, player.cell) <= 1:
			_enemy_attack()
			if player.cell.x < 0:
				return
			continue
		if king_alive and _cheb(e.cell, white_king) <= 1:
			_enemy_eat_king()
			king_alive = false
			continue
		var nxt := _enemy_next_step(e.cell, target)
		if nxt.x < 0:
			nxt = _enemy_build_step(e.cell, target)
		if nxt.x >= 0:
			grid[e.cell.y][e.cell.x] = null
			e.cell = nxt
			grid[nxt.y][nxt.x] = e

func _enemy_eat_king() -> void:
	var wk: Vector2i = king_cells["white"]
	if wk.x < 0:
		return
	grid[wk.y][wk.x] = null
	_on_king_captured("white")

func _enemy_build_step(enemy: Vector2i, target: Vector2i) -> Vector2i:
	var dx := signi(target.x - enemy.x)
	var dy := signi(target.y - enemy.y)
	var cands: Array[Vector2i] = []
	if dx != 0:
		cands.append(enemy + Vector2i(dx, 0))
	if dy != 0:
		cands.append(enemy + Vector2i(0, dy))
	for c in cands:
		if in_bounds(c) and not platform[c.y][c.x] and grid[c.y][c.x] == null:
			platform[c.y][c.x] = true
			placed[c] = true
			return c
	return Vector2i(-1, -1)

func _enemy_next_step(enemy: Vector2i, target: Vector2i) -> Vector2i:
	return Nav.next_step(grid, platform, SIZE, enemy, target)

func _enemy_attack() -> void:
	take_damage(ENEMY_DAMAGE)

func _handle_player_death() -> void:
	if player == null or player.cell.x < 0:
		return
	grid[player.cell.y][player.cell.x] = null
	player.cell = Vector2i(-1, -1)
	player_cell = player.cell
	_path.clear()
	if can_respawn_team("white"):
		player.respawn_ticks = RESPAWN_TICKS
		hp_changed.emit(0, player.max_hp)
		respawn_countdown.emit(player.respawn_ticks)
	else:
		game_active = false
		game_over.emit("black")
	queue_redraw()

func _respawn_player() -> void:
	player.cell = WHITE["spawn"]
	player_cell = player.cell
	player.hp = player.max_hp
	hp_changed.emit(player.hp, player.max_hp)
	grid[player.cell.y][player.cell.x] = player
	player.visual = cell_center(player.cell)
	_player_node.position = player.visual
	_player_node.visible = true
	queue_redraw()

func _schedule_enemy_respawn(e: Actor) -> void:
	if can_respawn_team("black"):
		e.respawn_ticks = RESPAWN_TICKS
		_respawn_queue.append(e)

func _respawn_enemy(e: Actor) -> void:
	var cell := _find_spawn_cell(black_respawn)
	if cell.x < 0:
		return
	e.cell = cell
	e.visual = cell_center(cell)
	grid[cell.y][cell.x] = e

func _find_spawn_cell(rect: Rect2i) -> Vector2i:
	for i in 24:
		var c := Vector2i(randi_range(rect.position.x, rect.position.x + rect.size.x - 1), randi_range(rect.position.y, rect.position.y + rect.size.y - 1))
		if is_empty(c):
			return c
	return Vector2i(-1, -1)

func _check_win() -> void:
	if not game_active:
		return
	if king_cells["black"].x < 0 and _count_black_pawns() == 0 and _respawn_queue.is_empty():
		game_active = false
		game_over.emit("white")

func _count_black_pawns() -> int:
	return _all_enemies().size()

func _passable(cell: Vector2i) -> bool:
	return Nav.passable(grid, platform, SIZE, cell, _pending_blocks)

func _find_path(start: Vector2i, goal: Vector2i) -> Array[Vector2i]:
	return Nav.find_path(grid, platform, SIZE, start, goal, _pending_blocks)

func _dir_to(from: Vector2i, to: Vector2i) -> Vector2i:
	return Nav.dir_to(from, to)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_1:
			_queue_block(hover_cell)
			return
		if event.keycode == KEY_E:
			_set_target(hover_cell)
			return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_MIDDLE and event.pressed:
		_focus_camera_on_player()
		return
	if event is InputEventMouseMotion:
		_set_hover(screen_to_cell(event.position))
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			var cell := screen_to_cell(event.position)
			if build_mode:
				_queue_block(cell)
			else:
				_begin_drag(cell)
		else:
			_end_drag()

func _set_target(cell: Vector2i) -> void:
	_path = _find_path(player_cell, cell)
	if _path.is_empty() and cell != player_cell:
		_path = _greedy_path(player_cell, cell)
	_pending_move = cell if not _path.is_empty() else Vector2i(-1, -1)
	queue_redraw()

func _greedy_path(start: Vector2i, goal: Vector2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var cur := start
	var visited := {start: true}
	var dirs := [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]
	for i in 64:
		var best := Vector2i(-1, -1)
		var best_d := _cheb(cur, goal)
		for d: Vector2i in dirs:
			var nxt := cur + d
			if visited.has(nxt) or not _passable(nxt):
				continue
			var dd := _cheb(nxt, goal)
			if dd < best_d:
				best_d = dd
				best = nxt
		if best.x < 0:
			break
		result.append(best)
		visited[best] = true
		cur = best
		if cur == goal:
			break
	return result

func _focus_camera_on_player() -> void:
	var cam := get_node_or_null("../Camera2D")
	if cam == null:
		return
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(cam, "position", cell_center(player_cell), 0.25)

func _queue_block(cell: Vector2i) -> void:
	if not in_action_area(cell) or cell == player_cell or not is_empty(cell) or platform[cell.y][cell.x] or not _has_adjacent_platform(cell):
		return
	if blocks <= 0:
		return
	if _pending_blocks.size() >= 32:
		return
	_pending_blocks.append(cell)
	queue_redraw()

func _resolve_pending_blocks() -> void:
	if _pending_blocks.is_empty():
		return
	var queued := _pending_blocks
	_pending_blocks = []
	for cell in queued:
		if in_action_area(cell) and cell != player_cell and is_empty(cell) and blocks > 0 and _has_adjacent_platform(cell, queued):
			blocks -= 1
			blocks_changed.emit(blocks)
			platform[cell.y][cell.x] = true
			placed[cell] = true
	queue_redraw()

func _set_hover(cell: Vector2i) -> void:
	if not in_bounds(cell):
		cell = Vector2i(-1, -1)
	if cell != hover_cell:
		hover_cell = cell
		hover_changed.emit(hover_cell)
		queue_redraw()

func _begin_drag(cell: Vector2i) -> void:
	if not in_bounds(cell) or cell != player_cell:
		return
	_dragging = true
	_selected = player_cell
	_legal_moves.clear()
	_capture_moves.clear()
	for m in _compute_legal_moves(player_cell, "white", action_radius):
		if grid[m.y][m.x] == null:
			_legal_moves.append(m)
		else:
			_capture_moves.append(m)
	queue_redraw()

func _end_drag() -> void:
	if not _dragging:
		return
	_dragging = false
	_set_target(hover_cell)
	_selected = Vector2i(-1, -1)
	_legal_moves.clear()
	_capture_moves.clear()
	queue_redraw()

func _on_king_captured(team: String) -> void:
	if not can_respawn.has(team):
		return
	can_respawn[team] = false
	king_cells[team] = Vector2i(-1, -1)
	king_captured.emit(team)
	if team == "white" and player != null and player.respawn_ticks > 0:
		last_stand = true
		last_chance.emit(team)
	_shake_camera(10.0, 0.35)

func place_block(cell: Vector2i) -> bool:
	if not is_empty(cell) or cell == player_cell or platform[cell.y][cell.x] or not _has_adjacent_platform(cell):
		return false
	if not in_action_area(cell):
		return false
	if blocks <= 0:
		return false
	blocks -= 1
	blocks_changed.emit(blocks)
	platform[cell.y][cell.x] = true
	placed[cell] = true
	queue_redraw()
	return true

func _compute_legal_moves(from: Vector2i, by_color: String, max_steps: int) -> Array[Vector2i]:
	var moves: Array[Vector2i] = []
	var dirs := [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]
	for d: Vector2i in dirs:
		var cur := from
		var steps := 0
		while steps < max_steps:
			cur += d
			if not in_bounds(cur):
				break
			var occ = grid[cur.y][cur.x]
			if occ == null:
				moves.append(cur)
			else:
				if _ptype(occ) != "block" and _pcolor(occ) != by_color:
					moves.append(cur)
				break
			steps += 1
	return moves

func _cheb(a: Vector2i, b: Vector2i) -> int:
	return Util.cheb(a, b)

func black_pawns_left() -> int:
	return _count_black_pawns()

func black_king_alive() -> bool:
	return king_cells["black"].x >= 0

func upgrade_radius() -> bool:
	if gold < RADIUS_COST:
		return false
	gold -= RADIUS_COST
	_emit_resources()
	action_radius += 1
	queue_redraw()
	return true

func upgrade_hp() -> bool:
	if diamond < HP_COST:
		return false
	diamond -= HP_COST
	_emit_resources()
	player.max_hp += 20
	player.hp = player.max_hp
	hp_changed.emit(player.hp, player.max_hp)
	return true

func upgrade_speed() -> bool:
	if emerald < SPEED_COST:
		return false
	emerald -= SPEED_COST
	_emit_resources()
	move_speed += 1
	return true

func res_dict() -> Dictionary:
	return {"iron": iron, "gold": gold, "diamond": diamond, "emerald": emerald}

func _emit_resources() -> void:
	resources_changed.emit(res_dict())

func buy_block() -> bool:
	if iron < IRON_PER_BUY:
		return false
	iron -= IRON_PER_BUY
	blocks += BLOCKS_PER_BUY
	_emit_resources()
	blocks_changed.emit(blocks)
	return true

func near_shop() -> bool:
	return player_cell.x >= 0 and _cheb(player_cell, WHITE["shop_cell"]) <= 1

func _update_visual() -> void:
	if _player_node == null:
		return
	_player_node.visible = player != null and player.cell.x >= 0
	_player_node.position = player.visual if player != null else _player_node.position
